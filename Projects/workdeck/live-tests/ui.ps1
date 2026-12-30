# Live UI Automation verification for WorkDeck.exe on an isolated synthetic workspace.
# Run: powershell -ExecutionPolicy Bypass -File live-tests/ui.ps1
. (Join-Path $PSScriptRoot 'helpers.ps1')
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes

Write-Host "=== WorkDeck Live UI Tests ===" -ForegroundColor Cyan
$ws = New-TestWorkspace
$proc = $null
try {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $script:ExePath
    $psi.UseShellExecute = $false
    $psi.EnvironmentVariables['WORKDECK_DIR'] = $ws.Data
    $psi.EnvironmentVariables['WORKDECK_ROOT'] = $ws.Root
    $psi.EnvironmentVariables['WORKDECK_RUN_KEY'] = $ws.RunKey
    $proc = [System.Diagnostics.Process]::Start($psi)

    $root = [System.Windows.Automation.AutomationElement]::RootElement
    $win = $null
    for ($i = 0; $i -lt 50; $i++) {
        $cond = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ProcessIdProperty, $proc.Id)
        $win = $root.FindFirst([System.Windows.Automation.TreeScope]::Children, $cond)
        if ($null -ne $win) { break }
        Start-Sleep -Milliseconds 150
    }
    Assert-Check ($null -ne $win) "WorkDeck window opens"

    # Wait briefly for incremental scan (5 folders) to complete
    Start-Sleep -Seconds 3

    $all = $win.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)
    $names = @()
    foreach ($el in $all) {
        if (-not [string]::IsNullOrWhiteSpace($el.Current.Name)) { $names += $el.Current.Name }
    }
    $joined = $names -join " | "
    Assert-Check ($joined -match "WorkDeck") "Window renders WorkDeck header"
    Assert-Check ($joined -match "apex-compass") "Window renders discovered project apex-compass"
    Assert-Check ($joined -match "Waiting on Me") "Window renders Waiting on Me navigation tab"
    Assert-Check ($joined -match "Safety Radar") "Window renders Safety Radar navigation tab"

    # Click Quit WorkDeck button to verify clean exit
    $quitCond = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty, "Quit WorkDeck")
    $quitBtn = $win.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $quitCond)
    Assert-Check ($null -ne $quitBtn) "Quit WorkDeck button is accessible via UI Automation"
    if ($null -ne $quitBtn) {
        $pat = $quitBtn.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern)
        $pat.Invoke()
        $exited = $proc.WaitForExit(5000)
        Assert-Check ($exited -and $proc.ExitCode -eq 0) "Clicking Quit WorkDeck exits cleanly with code 0"
    }
} finally {
    if ($null -ne $proc -and -not $proc.HasExited) {
        try { $proc.Kill() } catch {}
    }
    Remove-TestWorkspace $ws
}

Write-Host "UI Tests: $script:Passed passed, $script:Failed failed" -ForegroundColor Cyan
if ($script:Failed -gt 0) { exit 1 }
