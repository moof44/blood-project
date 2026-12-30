# Shortcuts, clipboard, search and trash in the real app. Puts text from your clipboard back afterwards.
# Run: powershell -NoProfile -Sta -ExecutionPolicy Bypass -File <this file> -Exe <StickyPad.exe> -Work <empty folder>
param([Parameter(Mandatory)]$Exe,[Parameter(Mandatory)]$Work)
if(Test-Path "$Work\data"){throw 'Use an empty -Work folder'}
. "$PSScriptRoot\helpers.ps1"
try {
 $p=Launch; $n=Win $p 'New note'
 Send-Text $n "one two"; [W]::Ctrl($n,0x5A,$false); Start-Sleep 1; $d=Notes; "after undo: '$($d.notes[0].text)'"; Check 'Ctrl+Z undoes a word' ($d.notes[0].text -eq 'one ')
 [W]::Ctrl($n,0x59,$false); Start-Sleep 1; $d=Notes; Check 'Ctrl+Y redoes' ($d.notes[0].text -eq 'one two')
 [W]::Ctrl($n,0x54,$false); Start-Sleep 1; $d=Notes; Check 'Ctrl+T makes a checklist' ($d.notes[0].text -eq '[ ] one two')
 [W]::Key($n,13); [W]::Key($n,8); [W]::Ctrl($n,0x4C,$true); Send-Text $n "dot"; Start-Sleep 1; $d=Notes; Check 'Backspace clears a checkbox, Ctrl+Shift+L makes a bullet' ($d.notes[0].text -eq "[ ] one two`n- dot")
 Add-Type -AssemblyName System.Windows.Forms
 [void]$clip.WaitOne()
 $o=[Windows.Forms.Clipboard]::GetDataObject(); $fmt=@(if($o){$o.GetFormats()})
 if($fmt.Count -eq 0 -or ($fmt|?{$_ -notmatch 'Text|String|Locale'}).Count -eq 0){
  $had=if($fmt.Count){[Windows.Forms.Clipboard]::GetText()}else{$null}
  [W]::Ctrl($n,0x41,$false);[W]::Ctrl($n,0x43,$false);Start-Sleep -Milliseconds 1200; $c=[Windows.Forms.Clipboard]::GetText()
  Check 'Ctrl+A, Ctrl+C copies' (($c -replace "`r",'') -like "*one two`n- dot")
  [W]::Key($n,0x28);[W]::Key($n,0x23);[W]::Ctrl($n,0x56,$false);Start-Sleep 2;$d=Notes; Check 'Ctrl+V pastes' (([regex]::Matches($d.notes[0].text,'one two')).Count -eq 2)
  if($had){[Windows.Forms.Clipboard]::SetText($had)}else{[Windows.Forms.Clipboard]::Clear()}
 } else {"SKIP clipboard: it holds something that is not plain text"}
 $clip.ReleaseMutex()
 1..30|%{Send-Text $n "`nrow $_"}; Start-Sleep 1; Shot $n 'long'
 Btn $n 'All notes*'; $l=Win $p 'StickyPad'; Btn $n 'Move to trash*'
 Click $l 150 72; Send-Text $l "zzz"; Start-Sleep -Milliseconds 500; Shot $l 'search'
 $names={ $A::FromHandle($l).FindAll('Descendants',[Windows.Automation.Condition]::TrueCondition)|%{$_.Current.Name} }
 Check 'search with no match says so' ((& $names) -contains 'No notes match.')
 1..3|%{[W]::Key($l,8)}; Start-Sleep -Milliseconds 400
 Btn $l 'Trash'; Shot $l 'trash'; Btn $l 'Restore'; Start-Sleep 1; $d=Notes; Check 'restore works' (-not $d.notes[0].trashed)
 Btn $l 'Back to notes'; $e=$A::FromHandle($l).FindAll('Descendants',[Windows.Automation.Condition]::TrueCondition)|?{$_.Current.Name -like '*one two*'}|select -First 1
 $r=$e.Current.BoundingRectangle; $w=New-Object W+R;[void][W]::GetWindowRect($l,[ref]$w)
 Click $l 150 150; Start-Sleep -Milliseconds 600; $n=Win $p '*one two*'; Check 'clicking a card opens the note' ($n)
 if($n){Btn $n 'Move to trash*'}; Btn $l 'Trash'; Btn $l 'Delete forever'; $d=Notes; Check 'one click does not delete' ($d.notes.Count -eq 1)
 Btn $l 'Click again*'; Start-Sleep 1; $d=Notes; Check 'second click deletes' (@($d.notes).Count -eq 0)
 Btn $l 'Quit'; Check 'quits' ($p.WaitForExit(5000))
} finally { foreach($x in $script:started){ if(!$x.HasExited){"killed $($x.Id)";$x.Kill()} }; "failures: $script:fails" }
exit $script:fails
