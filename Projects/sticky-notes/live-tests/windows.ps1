# Typing, checkboxes, windows, restart and damaged-file recovery in the real app.
# Run: powershell -NoProfile -Sta -ExecutionPolicy Bypass -File <this file> -Exe <StickyPad.exe> -Work <empty folder>
param([Parameter(Mandatory)]$Exe,[Parameter(Mandatory)]$Work)
if(Test-Path "$Work\data"){throw 'Use an empty -Work folder'}
. "$PSScriptRoot\helpers.ps1"
try {
 $p=Launch
 $n=Win $p 'New note'; Check 'first run opens an empty note' ($n)
 Send-Text $n "# Groceries`n[ ] milk`neggs`nRemember the long shopping list wraps nicely #home"; Start-Sleep 2
 $d=Notes; "text=" + ($d.notes[0].text -replace "`n",'\n')
 Check 'typed text is saved, list continues' ($d.notes[0].text -eq "# Groceries`n[ ] milk`n[ ] eggs`n[ ] Remember the long shopping list wraps nicely #home")
 Check 'window title follows the note' ([W]::Title($n) -eq 'Groceries')
 Click $n 24 53; Start-Sleep 1; $d=Notes; Check 'clicking a checkbox ticks it' ($d.notes[0].text -like "*``[x``] milk*")
 Btn $n 'Keep on top*'; Start-Sleep -Milliseconds 1200; Check 'keep on top sets the native flag' (([W]::GetWindowLong($n,-20) -band 8) -ne 0)
 Shot $n 'note'
 Btn $n 'Colour'; Shot $n 'palette'; Btn $n 'Charcoal'; Start-Sleep 1; Shot $n 'dark'
 Btn $n 'New note*'; $m=Win $p 'New note'; Check 'second note opens' ($m); Send-Text $m "Call the bank #work"; Start-Sleep 1
 [void][W]::SetWindowPos($n,[IntPtr]::Zero,300,200,420,380,0x14); Start-Sleep 2
 $r1=New-Object W+R;[void][W]::GetWindowRect($n,[ref]$r1)
 Btn $n 'All notes*'; Start-Sleep -Milliseconds 700; $l=Win $p 'StickyPad'; Check 'list window opens' ($l); Shot $l 'list'
 Btn $l '#work'; Shot $l 'filtered'; Btn $l '#work'
 Btn $l 'Export'; Check 'export writes Markdown' (Test-Path "$env:STICKYPAD_DIR\notes-export.md")
 "windows: $(Titles $p)"
 $q=Start-Process $Exe -PassThru; $null=$q.Handle; $script:started+=$q; Check 'second launch exits by itself' ($q.WaitForExit(5000) -and $q.ExitCode -eq 0)
 Btn $m 'Move to trash*'; Start-Sleep 1; $d=Notes; Check 'deleted note is in the trash' (($d.notes|?{$_.trashed}).text -eq 'Call the bank #work')
 Btn $l 'Quit'; Check 'quit exits cleanly' ($p.WaitForExit(5000) -and $p.ExitCode -eq 0)
 $p=Launch; "after restart: $(Titles $p)"; $n=Win $p 'Groceries'; Check 'open note returns after restart' ($n)
 Start-Sleep -Milliseconds 800; $r2=New-Object W+R;[void][W]::GetWindowRect($n,[ref]$r2)
 "rect before $($r1.L),$($r1.T),$($r1.Rt),$($r1.B) after $($r2.L),$($r2.T),$($r2.Rt),$($r2.B)"
 Check 'same place and size' ($r1.L -eq $r2.L -and $r1.T -eq $r2.T -and $r1.Rt -eq $r2.Rt -and $r1.B -eq $r2.B)
 Check 'still on top after restart' (([W]::GetWindowLong($n,-20) -band 8) -ne 0)
 [void]$p.CloseMainWindow(); Check 'closing the last window exits' ($p.WaitForExit(5000))
 $d=Notes; Check 'closed note is kept' ($d.notes[0].text -like '# Groceries*')
 [IO.File]::WriteAllText("$env:STICKYPAD_DIR\notes.json",'{ broken')
 $p=Launch; "after damage: $(Titles $p)"; $l=Win $p 'StickyPad'; if($l){Shot $l 'recovered'}
 Check 'damaged file is kept' (Test-Path "$env:STICKYPAD_DIR\notes.damaged-*.json")
 $names=$A::FromHandle($l).FindAll('Descendants',[Windows.Automation.Condition]::TrueCondition)|%{$_.Current.Name}
 Check 'notes come back from the backup' (($names -join '|') -like '*Groceries*')
 Btn $l 'Quit'; Check 'exits after recovery' ($p.WaitForExit(5000))
} finally { foreach($x in $script:started){ if(!$x.HasExited){"killed $($x.Id)";$x.Kill()} }; "failures: $script:fails" }
exit $script:fails
