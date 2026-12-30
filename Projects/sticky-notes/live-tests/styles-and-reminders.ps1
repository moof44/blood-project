# Text styles, reminders, and running in the background, in the real app.
# Run: powershell -NoProfile -Sta -ExecutionPolicy Bypass -File <this file> -Exe <StickyPad.exe> -Work <empty folder>
param([Parameter(Mandatory)]$Exe,[Parameter(Mandatory)]$Work)
if(Test-Path "$Work\data"){throw 'Use an empty -Work folder'}
. "$PSScriptRoot\helpers.ps1"
function Now { [DateTimeOffset]::UtcNow.ToUnixTimeSeconds() }
function Spans($n){ (@($n.styles)|%{"$($_.from)-$($_.to):$($_.style)"}) -join ' ' }
try {
 $p=Launch; $n=Win $p 'New note'
 Send-Text $n "plain "; [W]::Ctrl($n,0x42,$false); Send-Text $n "bold"; [W]::Ctrl($n,0x42,$false); Send-Text $n " "
 [W]::Ctrl($n,0x49,$false); Send-Text $n "italic"; [W]::Ctrl($n,0x49,$false); Send-Text $n "`n"
 [W]::Ctrl($n,0x55,$false); Send-Text $n "under"; [W]::Ctrl($n,0x55,$false); Send-Text $n " "
 [W]::Ctrl($n,0x58,$true); Send-Text $n "strike"; [W]::Ctrl($n,0x58,$true); Start-Sleep 1
 $d=Notes; "text='$($d.notes[0].text -replace "`n",'\n')' styles=$(Spans $d.notes[0])"
 Check 'Ctrl+B, I, U and Ctrl+Shift+X style typed text' ($d.notes[0].text -eq "plain bold italic`nunder strike" -and (Spans $d.notes[0]) -eq '6-10:1 11-17:2 18-23:4 24-30:8')
 Btn $n 'Text style'; Shot $n 'format'
 [W]::Ctrl($n,0x41,$false); Btn $n 'Bold (Ctrl+B)'; Start-Sleep 1; $d=Notes
 Check 'the B button styles the selection' (@($d.notes[0].styles|?{-not ($_.style -band 1)}).Count -eq 0)
 Btn $n 'Colour'; Btn $n 'Charcoal'; Btn $n 'Text style'; Shot $n 'format'; [W]::Ctrl($n,0x41,$false)
 Send-Text $n "x"; Start-Sleep 1; $d=Notes; Check 'typing still goes to the note after a button' ($d.notes[0].text -eq 'x')
 [W]::Ctrl($n,0x5A,$false); [W]::Ctrl($n,0x5A,$false); Start-Sleep 1; $d=Notes
 Check 'undo brings text and styles back' ((Spans $d.notes[0]) -eq '6-10:1 11-17:2 18-23:4 24-30:8')
 Btn $n 'Remind me'; Shot $n 'remind'
 $k=[Windows.Automation.AutomationElement]::FromHandle($n).FindAll('Descendants',[Windows.Automation.Condition]::TrueCondition)|?{$_.Current.Name -like '16:30, fri*'}|select -First 1
 $r=New-Object W+R;[void][W]::GetWindowRect($n,[ref]$r)
 if($k){ $q=$k.Current.BoundingRectangle; $pt=[W]::Client($n,[int]($q.X+40),[int]($q.Y+$q.Height/2)); $s=[W]::GetDpiForWindow($n)/96; Click $n ($pt.L/$s) ($pt.T/$s) }
 Send-Text $n "soon`n"; Start-Sleep -Milliseconds 300; Shot $n 'badtime'
 1..4|%{[W]::Key($n,8)}; Send-Text $n "20 min`n"; Start-Sleep 1; $d=Notes; $left=$d.notes[0].remind_s-(Now)
 Check 'typing "20 min" sets a reminder' ($left -gt 1180 -and $left -le 1200)
 $wall=[DateTimeOffset]::FromUnixTimeSeconds($d.notes[0].remind_s).LocalDateTime; $shown=[DateTimeOffset]::FromUnixTimeSeconds($d.notes[0].remind_local_s).UtcDateTime
 Check 'the time shown matches the clock on this PC' ($wall -eq $shown)
 Check 'the box did not type into the note' ($d.notes[0].text -like 'plain bold*strike')
 Check 'a waiting reminder shows an icon near the clock' ([W]::HasIcon($p.Id))
 [void][W]::PostMessage($n,0x10,[IntPtr]0,[IntPtr]0); Start-Sleep 2
 Check 'with a reminder waiting it runs on without windows' (!$p.HasExited -and [W]::Of($p.Id).Count -eq 0)
 $q=Start-Process $Exe -PassThru; $null=$q.Handle; $script:started+=$q; Start-Sleep 3; $l=Win $p 'StickyPad'; Check 'opening it again shows the list' ($l)
 Shot $l 'listed'; Btn $l 'Quit'; Check 'Quit really quits' ($p.WaitForExit(5000))
 $f="$env:STICKYPAD_DIR\notes.json"; $j=[IO.File]::ReadAllText($f) -replace '("remind_s": )\d+',('${1}'+((Now)+7)); [IO.File]::WriteAllText($f,$j)
 $p=Launch; $l=Win $p 'StickyPad'; Check 'the reminded note starts closed' (!(Win $p 'plain bold*')); [void][W]::PostMessage($l,0x10,[IntPtr]0,[IntPtr]0)
 for($i=0;$i -lt 60 -and !($n=Win $p 'plain bold*');$i++){Start-Sleep -Milliseconds 200}; Check 'when due, the note opens by itself' ($n)
 Start-Sleep -Milliseconds 1200; Check 'on top until answered' (([W]::GetWindowLong($n,-20) -band 8) -ne 0); Shot $n 'due'
 Btn $n 'Done'; Start-Sleep 2; $d=Notes; Check 'Done answers it' (-not $d.notes[0].ringing -and $d.notes[0].remind_s -eq 0)
 Check 'no longer on top' (([W]::GetWindowLong($n,-20) -band 8) -eq 0)
 Check 'the icon goes away' (![W]::HasIcon($p.Id))
 [void][W]::PostMessage($n,0x10,[IntPtr]0,[IntPtr]0); Check 'closing the last window exits again' ($p.WaitForExit(5000))
} finally { foreach($x in $script:started){ if(!$x.HasExited){"killed $($x.Id)";$x.Kill()} }; "failures: $script:fails" }
exit $script:fails
