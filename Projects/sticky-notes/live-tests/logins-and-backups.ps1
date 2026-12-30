# Copying and hiding login values, and hourly backups, in the real app. All logins here are invented.
# Puts text from your clipboard back afterwards.
# Run: powershell -NoProfile -Sta -ExecutionPolicy Bypass -File <this file> -Exe <StickyPad.exe> -Work <empty folder>
param([Parameter(Mandatory)]$Exe,[Parameter(Mandatory)]$Work)
if(Test-Path "$Work\data"){throw 'Use an empty -Work folder'}
. "$PSScriptRoot\helpers.ps1"
Add-Type -AssemblyName System.Windows.Forms
$env:STICKYPAD_BACKUP_S='4'
$dir=$env:STICKYPAD_DIR; $file="$dir\notes.json"; $dots=([string][char]0x2022)*8
$secrets='Zebra','Mango','Kiwi'
# Everything a screen reader can get from a window: names, values, help and document text.
function Heard($h){
 $o=@([W]::Title($h))
 foreach($e in $A::FromHandle($h).FindAll('Subtree',[Windows.Automation.Condition]::TrueCondition)){
  $o+=$e.Current.Name; $o+=$e.Current.HelpText; $x=$null
  if($e.TryGetCurrentPattern([Windows.Automation.ValuePattern]::Pattern,[ref]$x)){$o+=$x.Current.Value}
  if($e.TryGetCurrentPattern([Windows.Automation.TextPattern]::Pattern,[ref]$x)){$o+=$x.DocumentRange.GetText(-1)}
 }
 $o -join '|'
}
function Leaks($h){ $t=Heard $h; @($secrets|?{$t -like "*$_*"}).Count -gt 0 }
function Hourly { @(Get-ChildItem $dir | ?{$_.Name -match '^notes\.backup-\d{8}-\d{6}\.json$'} | sort LastWriteTime -Descending) }
function Lib($first,$second){ @{version=1;next_id=3;notes=@(@{id=1;text=$first;w=340;h=260;edited_s=20},@{id=2;text=$second;color=6;w=340;h=260;edited_s=10})}|ConvertTo-Json -Depth 5 }
$one="Reyes Trading`nUsername: ana.reyes`nPASSWORD: Zebra!4 2`n2nd password: Mango#77`nTIN: 000-111-222`nOpen on Mondays"
$two="Password: Kiwi~9`nUsername: ben"
$locked=$false
try {
 $null=New-Item -ItemType Directory $dir
 [IO.File]::WriteAllText($file,(Lib $one $two))
 # Older copies made by the app, and files that only look similar.
 1..10|%{ $f="$dir\notes.backup-202601{0:00}-090000.json" -f $_; [IO.File]::WriteAllText($f,(Lib "Old copy $_" 'x')); (Get-Item $f).LastWriteTime=([datetime]"2025-12-31 09:00").AddDays($_) }
 'notes.before-import.json','notes.backup-mine.json'|%{ [IO.File]::WriteAllText("$dir\$_",'keep me') }
 $p=Launch; $n=Win $p 'Reyes*'; $m=Win $p 'Password*'
 Check 'both notes open' ($n -and $m)
 Check 'a window title shows dots' ([W]::Title($m) -eq "Password: $dots")
 Check 'screen readers get no password' (!(Leaks $n) -and !(Leaks $m)); Shot $n 'light'; Shot $m 'dark'
 Check 'but do get the rest' ((Heard $n) -like '*ana.reyes*000-111-222*')

 [void]$clip.WaitOne(); $locked=$true
 $o=[Windows.Forms.Clipboard]::GetDataObject(); $fmt=@(if($o){$o.GetFormats()})
 if($fmt.Count -eq 0 -or ($fmt|?{$_ -notmatch 'Text|String|Locale'}).Count -eq 0){
  $had=if($fmt.Count){[Windows.Forms.Clipboard]::GetText()}else{$null}
  try {
   Btn $n 'Copy Username'; Check 'one click copies only the value' ([Windows.Forms.Clipboard]::GetText() -eq 'ana.reyes')
   Shot $n 'copied'; $e=$A::FromHandle($n).FindAll('Descendants',[Windows.Automation.Condition]::TrueCondition)|?{$_.Current.Name -eq 'Copied'}|select -First 1
   Check 'it says Copied' ($e -and $e.Current.BoundingRectangle.Width -gt 30)
   Btn $n 'Copy PASSWORD'; Check 'a hidden password copies in full' ([Windows.Forms.Clipboard]::GetText() -eq 'Zebra!4 2')
   Btn $m 'Copy Password'; Check 'and from the dark note' ([Windows.Forms.Clipboard]::GetText() -eq 'Kiwi~9'); Shot $m 'dark-copied'
   Check 'copying does not reveal it' (!(Leaks $n) -and !(Leaks $m))
   Start-Sleep 4; Check 'the message goes away' ((Heard $n) -notlike '*Copied*')
   [W]::Ctrl($n,0x41,$false);[W]::Ctrl($n,0x43,$false);Start-Sleep -Milliseconds 700
   Check 'Ctrl+A, Ctrl+C copies the real text' (([Windows.Forms.Clipboard]::GetText() -replace "`r",'') -eq $one)
   Check 'and says it holds passwords' ((Heard $n) -like '*Copied with passwords*'); Shot $n 'copied-all'
  } finally { if($had){[Windows.Forms.Clipboard]::SetText($had)}else{[Windows.Forms.Clipboard]::Clear()} }
 } else {"SKIP clipboard: it holds something that is not plain text"}
 $clip.ReleaseMutex(); $locked=$false

 Btn $n 'Show 2nd password'; $t=Heard $n; Check 'Show reveals only that password' ($t -like '*Mango#77*' -and $t -notlike '*Zebra*'); Shot $n 'shown'
 Btn $n 'Hide 2nd password'; Check 'Hide hides it again' (!(Leaks $n))
 Btn $m 'Show Password'; Shot $m 'dark-shown'; Check 'the title stays hidden while it shows' ([W]::Title($m) -eq "Password: $dots"); Btn $m 'Hide Password'
 Check 'none of this changed the notes' ((Notes).notes[0].text -eq $one -and (Notes).notes[1].text -eq $two)
 Start-Sleep 2; Check 'no hourly copy without a change' (!(Hourly|?{$_.Name -notlike '*-202601*'}))

 [W]::Key($n,0x23); Send-Text $n " ok"; Start-Sleep 1; Check 'typing still edits the note' ((Notes).notes[0].text -eq "$one ok")
 for($i=0;$i -lt 40 -and !($new=Hourly|?{$_.Name -notlike '*-202601*'});$i++){Start-Sleep -Milliseconds 250}
 Check 'a change makes an hourly copy' ($new -and [IO.File]::ReadAllText(@($new)[0].FullName) -like '*Mondays ok*')
 $all=Hourly; Check 'only the last 8 are kept, oldest deleted' ($all.Count -eq 8 -and !(Test-Path "$dir\notes.backup-20260103-090000.json") -and (Test-Path "$dir\notes.backup-20260104-090000.json"))
 Check 'other files are never deleted' ((Get-Content "$dir\notes.before-import.json") -eq 'keep me' -and (Get-Content "$dir\notes.backup-mine.json") -eq 'keep me')
 Start-Sleep 6; Check 'no second copy without a new change' (@(Hourly|?{$_.Name -notlike '*-202601*'}).Count -eq 1)

 Btn $n 'All notes*'; Start-Sleep -Milliseconds 700; $l=Win $p 'StickyPad'; Check 'the list shows no password' ($l -and !(Leaks $l)); Shot $l 'list'
 $e=$A::FromHandle($l).FindAll('Descendants',[Windows.Automation.Condition]::TrueCondition)|?{$_.Current.Name -like 'Search*'}|select -First 1
 $q=$e.Current.BoundingRectangle; $pt=[W]::Client($l,[int]($q.X+40),[int]($q.Y+$q.Height/2)); $s=[W]::GetDpiForWindow($l)/96; Click $l ($pt.L/$s) ($pt.T/$s)
 Send-Text $l 'mango'; Start-Sleep -Milliseconds 500; Check 'search does not look inside passwords' ((Heard $l) -like '*No notes match*')
 1..5|%{[W]::Key($l,8)}; Send-Text $l 'ana'; Start-Sleep -Milliseconds 500; $t=Heard $l; Check 'search still finds usernames' ($t -like '*Reyes Trading*' -and $t -notlike '*No notes match*')
 Btn $l 'Export'; $x=[IO.File]::ReadAllText("$dir\notes-export.md"); Check 'export leaves passwords out' ($x -like '*ana.reyes*' -and !($secrets|?{$x -like "*$_*"}))
 Check 'and says so' ((Heard $l) -like '*Passwords are left out*')
 Btn $l 'Quit'; Check 'quits' ($p.WaitForExit(5000))

 # Damage the notes and the newest copy: the next newest must be used.
 $good=(Hourly)[0].Name; $bad="$dir\notes.backup-20991231-090000.json"
 [IO.File]::WriteAllText($file,''); [IO.File]::WriteAllText($bad,'{ broken')
 $start=[IO.File]::ReadAllText("$dir\notes.backup.json")
 $p=Launch; $l=Win $p 'StickyPad'; $t=Heard $l; Shot $l 'recovered'
 Check 'recovery uses the newest copy that loads' ($t -like "*Restored $good*" -and (Win $p 'Reyes*'))
 Check 'recovered notes include the last change' ((Heard (Win $p 'Reyes*')) -like '*Mondays ok*')
 Check 'the start-up copy was not replaced by the damaged file' ([IO.File]::ReadAllText("$dir\notes.backup.json") -eq $start)
 Btn $l 'Quit'; Check 'quits after recovery' ($p.WaitForExit(5000))
} finally { if($locked){$clip.ReleaseMutex()}; foreach($x in $script:started){ if(!$x.HasExited){"killed $($x.Id)";$x.Kill()} }; "failures: $script:fails" }
exit $script:fails
