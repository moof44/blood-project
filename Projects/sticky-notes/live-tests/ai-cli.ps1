# AI CLI and live inbox tests (both offline and while StickyPad is running).
# Run: powershell -NoProfile -Sta -ExecutionPolicy Bypass -File <this file> -Exe <StickyPad.exe> -Work <empty folder>
param([Parameter(Mandatory)]$Exe,[Parameter(Mandatory)]$Work)
if(Test-Path "$Work\data"){throw 'Use an empty -Work folder'}
. "$PSScriptRoot\helpers.ps1"
function Ai {
    param([string[]]$ArgsList)
    $raw = (& $Exe ai @ArgsList | Out-String).Trim()
    if (-not $raw) { throw "Empty output from: ai $($ArgsList -join ' ')" }
    $raw | ConvertFrom-Json
}
try {
    # 1. Offline mode (StickyPad not running)
    $r = Ai @('add','--text',"Client account #work`nUsername: ana`nPassword: supersecret",'--color','blue')
    Check 'offline add succeeds' ($r.ok -and $r.note.id -eq 1 -and $r.note.color -eq 4)
    Check 'offline add masks password in response' (($r.note.text -notlike '*supersecret*') -and ($r.note.text -like '*Username: ana*'))

    $r = Ai @('list','--query','#work')
    Check 'offline list finds by tag' ($r.ok -and $r.notes.Count -eq 1 -and $r.notes[0].id -eq 1)
    Check 'offline list masks password in preview' ($r.notes[0].preview -notlike '*supersecret*')

    $r = Ai @('list','--query','supersecret')
    Check 'offline search never matches hidden password' ($r.ok -and $r.notes.Count -eq 0)

    $r = Ai @('edit','--id','1','--append','[ ] Follow up')
    Check 'offline edit appends text' ($r.ok -and ($r.note.text -like '*Follow up*'))

    # 2. Live mode (StickyPad GUI running)
    $p = Launch
    $n1 = Win $p 'Client account #work'
    Check 'note created offline opens when app launches' ($n1)

    $r = Ai @('add','--text','Live AI reminder #urgent','--remind','in 2 hours','--on-top')
    Check 'live add via inbox succeeds' ($r.ok -and $r.note.id -eq 2 -and $r.note.remind_s -gt 0 -and $r.note.remind_at)
    Start-Sleep 1
    $n2 = Win $p 'Live AI reminder #urgent'
    Check 'live add opens note window in running app' ($n2)

    $r = Ai @('edit','--id','2','--append','Bring documents','--clear-remind')
    Check 'live edit via inbox succeeds' ($r.ok -and $r.note.remind_s -eq 0 -and ($r.note.text -like '*Bring documents*'))

    $r = Ai @('get','--id','2')
    Check 'live get returns updated text' ($r.ok -and ($r.note.text -like '*Bring documents*'))

    $r = Ai @('trash','--id','2')
    Check 'live trash moves note to trash' ($r.ok -and $r.note.trashed)
    Start-Sleep 1
    Check 'trashed note window closes' ((Titles $p) -notcontains 'Live AI reminder #urgent')

    $r = Ai @('restore','--id','2')
    Check 'live restore restores note' ($r.ok -and !$r.note.trashed)

    Btn $n1 'All notes*'; Start-Sleep 1
    $l = Win $p 'StickyPad'
    Btn $l 'Quit'
    Check 'app quits cleanly after live AI commands' ($p.WaitForExit(5000))
} finally {
    foreach($x in $script:started){ if(!$x.HasExited){ "killed $($x.Id)"; $x.Kill() } }
    "failures: $script:fails"
}
exit $script:fails
