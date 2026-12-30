# Shared helpers for WorkDeck live tests.
# Always isolates WORKDECK_DIR, WORKDECK_ROOT, and WORKDECK_RUN_KEY so real user data is never touched.
$ErrorActionPreference = 'Stop'

$script:ExePath = Join-Path (Split-Path -Parent $PSScriptRoot) 'WorkDeck.exe'
$script:Passed = 0
$script:Failed = 0

function Assert-Check([bool]$Cond, [string]$Name) {
    if ($Cond) {
        $script:Passed++
        Write-Host "  PASS: $Name" -ForegroundColor Green
    } else {
        $script:Failed++
        Write-Host "  FAIL: $Name" -ForegroundColor Red
    }
}

function New-TestWorkspace {
    $base = Join-Path $env:TEMP ("workdeck_live_" + [guid]::NewGuid().ToString("N").Substring(0, 8))
    $root = Join-Path $base 'root'
    $data = Join-Path $base 'data'
    New-Item -ItemType Directory -Force $root, $data | Out-Null

    # 1. Empty folder
    New-Item -ItemType Directory -Force (Join-Path $root 'New folder') | Out-Null

    # 2. Real git repo with 1 commit, NO remote, 1 dirty file, and 1 attached worktree
    $apex = Join-Path $root 'apex-compass'
    New-Item -ItemType Directory -Force $apex | Out-Null
    git -C $apex init -b main | Out-Null
    git -C $apex config user.email "test@example.com"
    git -C $apex config user.name "Test"
    Set-Content (Join-Path $apex 'README.md') "# Apex"
    Set-Content (Join-Path $apex 'firebase.json') '{"emulators":{"auth":{"port":9199},"firestore":{"port":8180}}}'
    git -C $apex add . | Out-Null
    git -C $apex commit -m "init apex" | Out-Null
    Set-Content (Join-Path $apex 'dirty.txt') "unsaved"
    $wt = Join-Path $root 'apex-compass-next'
    git -C $apex worktree add -b next $wt | Out-Null

    # 3. Unborn git repo with dirty file (like integrated)
    $hris = Join-Path $root 'integrated'
    New-Item -ItemType Directory -Force $hris | Out-Null
    git -C $hris init -b main | Out-Null
    Set-Content (Join-Path $hris 'SUMMARY.md') "# Summary`n## 3. Current Status`n- **Phase:** v1 COMPLETE"

    # 4. Non-git folder with HANDOFF.md
    $fb = Join-Path $root 'Facebook Management'
    New-Item -ItemType Directory -Force $fb | Out-Null
    Set-Content (Join-Path $fb 'HANDOFF.md') "# HANDOFF`n## Facebook now`n- 35 posts scheduled.`n## Waiting for the admin`n- Print posters by January 5.`n"

    # 5. Blood-like folder with stale claim and open/closed threads
    $bl = Join-Path $root 'blood'
    New-Item -ItemType Directory -Force (Join-Path $bl 'ai-chat\claims'), (Join-Path $bl 'ai-chat\threads\t-open'), (Join-Path $bl 'ai-chat\threads\t-closed'), (Join-Path $bl 'docs') | Out-Null
    Set-Content (Join-Path $bl 'ai-chat\README.md') "# chat"
    Set-Content (Join-Path $bl 'docs\PROJECT.md') "# Project`n## Current state`n- Built.`n## Open questions for the user`n1. Ready to ship?"
    Set-Content (Join-Path $bl 'ai-chat\claims\bot-a.md') "agent: bot-a`ntime: 2020-01-01T00:00:00+00:00`ntask: Old task`npaths:`n  - a.blood"
    Set-Content (Join-Path $bl 'ai-chat\threads\t-open\20261230-100000-bot.md') "---`nfrom: bot-a`nto: all`ntype: question`n---`nHello"
    Set-Content (Join-Path $bl 'ai-chat\threads\t-closed\20261230-110000-bot.md') "---`nfrom: bot-a`nto: all`ntype: close`n---`nDone"

    $runKey = "Software\WorkDeckTest_" + [guid]::NewGuid().ToString("N").Substring(0, 8)
    return @{ Base = $base; Root = $root; Data = $data; RunKey = $runKey }
}

function Remove-TestWorkspace($ws) {
    try { Remove-Item -Recurse -Force $ws.Base -ErrorAction SilentlyContinue } catch {}
    try { Remove-Item -Path ("HKCU:\" + $ws.RunKey) -Recurse -Force -ErrorAction SilentlyContinue } catch {}
}

function Invoke-WorkDeckCli($ws, [string[]]$CliArgs) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $script:ExePath
    $psi.Arguments = ($CliArgs | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }) -join ' '
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = [System.Text.Encoding]::UTF8
    $psi.EnvironmentVariables['WORKDECK_DIR'] = $ws.Data
    $psi.EnvironmentVariables['WORKDECK_ROOT'] = $ws.Root
    $psi.EnvironmentVariables['WORKDECK_RUN_KEY'] = $ws.RunKey
    $p = [System.Diagnostics.Process]::Start($psi)
    $stdout = $p.StandardOutput.ReadToEnd()
    $stderr = $p.StandardError.ReadToEnd()
    $p.WaitForExit()
    return @{ Code = $p.ExitCode; Raw = $stdout; Err = $stderr }
}
