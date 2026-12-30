# Live v2 verification for WorkDeck.exe:
#   - Live Port Map (ephemeral localhost TCP listener -> listening=true, then closed -> listening=false)
#   - Rotating Local Backups via CLI (verifying .env/secrets excluded)
#   - Live AI Inbox IPC with running GUI: ai services, ai start (dummy child), ai logs, ai stop
#   - UI Automation: Services and Ports & Backups tabs + clean Quit
# Run: powershell -ExecutionPolicy Bypass -File live-tests/v2.ps1
. (Join-Path $PSScriptRoot 'helpers.ps1')
Add-Type -AssemblyName UIAutomationClient
Add-Type -AssemblyName UIAutomationTypes

Write-Host "=== WorkDeck Live v2 Tests ===" -ForegroundColor Cyan
$ws = New-TestWorkspace
$proc = $null
$listener = $null
try {
    # 1. Start an ephemeral TCP listener on 127.0.0.1:0
    $listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, 0)
    $listener.Start()
    $epPort = ($listener.LocalEndpoint).Port

    # Configure services.json with 1 managed dummy service using that ephemeral health port
    $svcCfg = @{
        version = 1
        services = @(
            @{
                id = "dummy-svc"
                name = "Dummy Service"
                project = "apex-compass"
                mode = "managed"
                cwd = $ws.Root
                start_program = "powershell.exe"
                start_args = @("-NoProfile", "-Command", "Write-Output 'V2_LIVE_LOG_OK'; Start-Sleep -Seconds 30")
                stop_program = ""
                stop_args = @()
                health_ports = @($epPort)
                open_url = ""
                auto_restart = $false
                oneshot = $false
            }
        )
    }
    Set-Content (Join-Path $ws.Data 'services.json') ($svcCfg | ConvertTo-Json -Depth 5)

    # Configure backups.json with a synthetic source containing both good data and secrets
    $bkpSrc = Join-Path $ws.Base 'bkp-src'
    $bkpDst = Join-Path $ws.Base 'bkp-dst'
    New-Item -ItemType Directory -Force (Join-Path $bkpSrc 'secrets') | Out-Null
    Set-Content (Join-Path $bkpSrc 'notes.txt') "keep me"
    Set-Content (Join-Path $bkpSrc '.env') "TOP_SECRET=1"
    Set-Content (Join-Path $bkpSrc 'secrets\key.pem') "PRIVATE"
    $bkpCfg = @{
        version = 1
        dest_dir = $bkpDst
        targets = @(
            @{
                id = "sim-notes"
                name = "Sim Notes"
                source_dir = $bkpSrc
                every_s = 86400
                keep = 2
                enabled = $true
            }
        )
    }
    Set-Content (Join-Path $ws.Data 'backups.json') ($bkpCfg | ConvertTo-Json -Depth 5)

    # 2. Offline CLI: ai ports detects ephemeral port as listening=true
    $rPorts = Invoke-WorkDeckCli $ws @('ai', 'ports')
    $jPorts = $rPorts.Raw | ConvertFrom-Json
    Assert-Check ($rPorts.Code -eq 0 -and $jPorts.ok) "ai ports succeeds"
    $epRow = $jPorts.ports | Where-Object { $_.port -eq $epPort } | Select-Object -First 1
    Assert-Check ($null -ne $epRow -and $epRow.listening -eq $true) "ephemeral port $epPort detected as listening=true"

    # Stop listener -> listening=false
    $listener.Stop()
    $listener = $null
    $rPorts2 = Invoke-WorkDeckCli $ws @('ai', 'ports')
    $jPorts2 = $rPorts2.Raw | ConvertFrom-Json
    $epRow2 = $jPorts2.ports | Where-Object { $_.port -eq $epPort } | Select-Object -First 1
    Assert-Check ($null -ne $epRow2 -and $epRow2.listening -eq $false) "closed port $epPort detected as listening=false"

    # 3. Offline CLI: ai backup excludes .env and secrets/
    $rBkp = Invoke-WorkDeckCli $ws @('ai', 'backup', '--id', 'sim-notes')
    $jBkp = $rBkp.Raw | ConvertFrom-Json
    Assert-Check ($rBkp.Code -eq 0 -and $jBkp.ok -and $jBkp.backups.Count -eq 1) "ai backup sim-notes succeeds"
    $bPath = $jBkp.backups[0].backup_path
    Assert-Check (Test-Path (Join-Path $bPath 'notes.txt')) "backup copied notes.txt"
    Assert-Check (-not (Test-Path (Join-Path $bPath '.env'))) "backup excluded .env"
    Assert-Check (-not (Test-Path (Join-Path $bPath 'secrets'))) "backup excluded secrets/"

    # 4. Launch real WorkDeck GUI and test Live AI Inbox (start -> logs -> services -> stop)
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $script:ExePath
    $psi.UseShellExecute = $false
    $psi.EnvironmentVariables['WORKDECK_DIR'] = $ws.Data
    $psi.EnvironmentVariables['WORKDECK_ROOT'] = $ws.Root
    $psi.EnvironmentVariables['WORKDECK_RUN_KEY'] = $ws.RunKey
    $psi.EnvironmentVariables['WORKDECK_MUTE'] = '1'
    $proc = [System.Diagnostics.Process]::Start($psi)

    $root = [System.Windows.Automation.AutomationElement]::RootElement
    $win = $null
    for ($i = 0; $i -lt 50; $i++) {
        $cond = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::ProcessIdProperty, $proc.Id)
        $win = $root.FindFirst([System.Windows.Automation.TreeScope]::Children, $cond)
        if ($null -ne $win) { break }
        Start-Sleep -Milliseconds 150
    }
    Assert-Check ($null -ne $win) "WorkDeck v2 GUI opens"
    Start-Sleep -Seconds 2

    # Start managed service via live inbox
    $rStart = Invoke-WorkDeckCli $ws @('ai', 'start', '--id', 'dummy-svc')
    $jStart = $rStart.Raw | ConvertFrom-Json
    Assert-Check ($rStart.Code -eq 0 -and $jStart.ok) "live inbox ai start dummy-svc succeeds"

    # Wait briefly for stdout drain into log file
    $gotLog = $false
    for ($i = 0; $i -lt 20; $i++) {
        Start-Sleep -Milliseconds 250
        $rLog = Invoke-WorkDeckCli $ws @('ai', 'logs', '--id', 'dummy-svc')
        $jLog = $rLog.Raw | ConvertFrom-Json
        if ($jLog.ok -and ($jLog.log_lines -join "`n") -match 'V2_LIVE_LOG_OK') { $gotLog = $true; break }
    }
    Assert-Check $gotLog "ai logs captured V2_LIVE_LOG_OK from managed child"

    # Verify live services reports dummy-svc as Running
    $rSvc = Invoke-WorkDeckCli $ws @('ai', 'services')
    $jSvc = $rSvc.Raw | ConvertFrom-Json
    $dSvc = $jSvc.services | Where-Object { $_.id -eq 'dummy-svc' } | Select-Object -First 1
    Assert-Check ($null -ne $dSvc -and $dSvc.state -eq 'Running') "live inbox ai services reports dummy-svc Running"

    # Stop managed service via live inbox
    $rStop = Invoke-WorkDeckCli $ws @('ai', 'stop', '--id', 'dummy-svc')
    $jStop = $rStop.Raw | ConvertFrom-Json
    Assert-Check ($rStop.Code -eq 0 -and $jStop.ok) "live inbox ai stop dummy-svc succeeds"

    # Verify UI renders Services & Ports tabs and exits cleanly
    $all = $win.FindAll([System.Windows.Automation.TreeScope]::Descendants, [System.Windows.Automation.Condition]::TrueCondition)
    $joined = ($all | ForEach-Object { $_.Current.Name } | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }) -join " | "
    Assert-Check ($joined -match "Services") "UI renders Services navigation tab"
    Assert-Check ($joined -match "Ports & Backups") "UI renders Ports & Backups navigation tab"

    $quitCond = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::NameProperty, "Quit WorkDeck")
    $quitBtn = $win.FindFirst([System.Windows.Automation.TreeScope]::Descendants, $quitCond)
    Assert-Check ($null -ne $quitBtn) "Quit WorkDeck button found"
    if ($null -ne $quitBtn) {
        $quitBtn.GetCurrentPattern([System.Windows.Automation.InvokePattern]::Pattern).Invoke()
        $exited = $proc.WaitForExit(5000)
        Assert-Check ($exited -and $proc.ExitCode -eq 0) "WorkDeck v2 exits cleanly with code 0"
    }
} finally {
    if ($null -ne $listener) { try { $listener.Stop() } catch {} }
    if ($null -ne $proc -and -not $proc.HasExited) { try { $proc.Kill() } catch {} }
    Remove-TestWorkspace $ws
}

Write-Host "v2 Tests: $script:Passed passed, $script:Failed failed" -ForegroundColor Cyan
if ($script:Failed -gt 0) { exit 1 }
