# Live CLI verification for WorkDeck.exe ai ... on an isolated synthetic workspace.
# Run: powershell -ExecutionPolicy Bypass -File live-tests/cli.ps1
. (Join-Path $PSScriptRoot 'helpers.ps1')

Write-Host "=== WorkDeck Live CLI Tests ===" -ForegroundColor Cyan
Assert-Check (Test-Path $script:ExePath) "WorkDeck.exe exists"

$ws = New-TestWorkspace
try {
    # 1. status --fresh
    $r = Invoke-WorkDeckCli $ws @('ai', 'status', '--fresh')
    Assert-Check ($r.Code -eq 0) "ai status exits 0"
    $j = $r.Raw | ConvertFrom-Json
    Assert-Check ($j.ok -eq $true) "ai status ok=true"
    Assert-Check ($j.summary.active -eq 4) "4 active projects (worktree collapsed under apex-compass)"
    Assert-Check ($j.summary.empty -eq 1) "1 empty project (New folder)"
    Assert-Check ($j.summary.waiting_count -eq 2) "2 waiting items (Facebook + blood)"
    Assert-Check ($j.summary.claim_count -eq 1) "1 active claim"
    Assert-Check ($j.summary.open_thread_count -eq 1) "1 open thread (closed thread excluded)"
    Assert-Check ($j.summary.critical_count -ge 3) "Critical risks flagged (NO_REMOTE, UNBORN_DIRTY, NO_GIT_NO_BACKUP)"

    # 2. project --name apex-compass (worktree collapsed + ports detected)
    $r2 = Invoke-WorkDeckCli $ws @('ai', 'project', '--name', 'apex-compass')
    $j2 = $r2.Raw | ConvertFrom-Json
    Assert-Check ($r2.Code -eq 0 -and $j2.ok) "ai project apex-compass succeeds"
    Assert-Check ($j2.project.worktrees.Count -eq 1) "apex-compass-next collapsed as 1 worktree"
    Assert-Check ($j2.project.worktrees[0].branch -eq 'next') "worktree branch is 'next'"
    Assert-Check ($j2.project.ports.Count -eq 2) "firebase.json emulator ports detected (9199, 8180)"

    # 3. waiting
    $r3 = Invoke-WorkDeckCli $ws @('ai', 'waiting')
    $j3 = $r3.Raw | ConvertFrom-Json
    Assert-Check ($r3.Code -eq 0 -and $j3.items.Count -eq 2) "ai waiting returns 2 items"

    # 4. risks (Critical first)
    $r4 = Invoke-WorkDeckCli $ws @('ai', 'risks')
    $j4 = $r4.Raw | ConvertFrom-Json
    Assert-Check ($r4.Code -eq 0 -and $j4.risks.Count -ge 4) "ai risks returns all risks"
    Assert-Check ($j4.risks[0].level -eq 'Critical') "Critical risks sorted first"

    # 5. claims
    $r5 = Invoke-WorkDeckCli $ws @('ai', 'claims')
    $j5 = $r5.Raw | ConvertFrom-Json
    Assert-Check ($r5.Code -eq 0 -and $j5.claims.Count -eq 1 -and $j5.claims[0].stale -eq $true) "ai claims detects stale claim"
    Assert-Check ($j5.threads.Count -eq 1 -and $j5.threads[0].topic -eq 't-open') "ai claims returns only open thread"

    # 6. startup on / status / off (isolated registry key)
    $r6 = Invoke-WorkDeckCli $ws @('ai', 'startup', 'on')
    $j6 = $r6.Raw | ConvertFrom-Json
    Assert-Check ($r6.Code -eq 0 -and $j6.startup -eq 'on') "ai startup on works in test registry key"
    $r7 = Invoke-WorkDeckCli $ws @('ai', 'startup', 'off')
    $j7 = $r7.Raw | ConvertFrom-Json
    Assert-Check ($r7.Code -eq 0 -and $j7.startup -eq 'off') "ai startup off works in test registry key"

    # 7. invalid subcommand
    $r8 = Invoke-WorkDeckCli $ws @('ai', 'bogus')
    $j8 = $r8.Raw | ConvertFrom-Json
    Assert-Check ($r8.Code -eq 1 -and $j8.ok -eq $false) "invalid subcommand returns exit 1 and ok=false"
} finally {
    Remove-TestWorkspace $ws
}

Write-Host "CLI Tests: $script:Passed passed, $script:Failed failed" -ForegroundColor Cyan
if ($script:Failed -gt 0) { exit 1 }
