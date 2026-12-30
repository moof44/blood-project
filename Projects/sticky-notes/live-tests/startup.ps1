# The "Start with Windows" option, using a test key instead of the real startup list.
# Run: powershell -NoProfile -Sta -ExecutionPolicy Bypass -File <this file> -Exe <StickyPad.exe> -Work <empty folder>
param([Parameter(Mandatory)]$Exe,[Parameter(Mandatory)]$Work)
if(Test-Path "$Work\data"){throw 'Use an empty -Work folder'}
. "$PSScriptRoot\helpers.ps1"
$key="HKCU:\$env:STICKYPAD_RUN_KEY"
function Listed { (Get-ItemProperty $key -ErrorAction SilentlyContinue).StickyPad }
# Starts the program with the command saved for Windows.
function SignIn { $c=Listed; if($c -notmatch '^"([^"]+)" (.+)$'){throw "odd command: $c"}; $p=Start-Process $Matches[1] $Matches[2] -PassThru; $null=$p.Handle; $script:started+=$p; Start-Sleep 2; $p }
function Close($h){ [void][W]::PostMessage($h,0x10,[IntPtr]0,[IntPtr]0) }
function Labels($h){ ($A::FromHandle($h).FindAll('Descendants',[Windows.Automation.Condition]::TrueCondition)|%{$_.Current.Name}) -join '|' }
try {
 $p=Launch; $n=Win $p 'New note'; Send-Text $n 'hello'; Btn $n 'All notes*'; Start-Sleep 1; $l=Win $p 'StickyPad'
 Check 'off by default: nothing is listed' (!(Test-Path $key)); Shot $l 'off'
 Btn $l 'Start with Windows*'; Start-Sleep 1; "command: $(Listed)"
 Check 'ticking lists this program' ((Listed) -eq "`"$((Get-Item $Exe).FullName)`" --startup"); Shot $l 'on'
 Btn $l 'Start with Windows*'; Start-Sleep 1; Check 'unticking removes it' (!(Listed))
 Btn $l 'Start with Windows*'; Start-Sleep 1; Check 'ticking again works' (Listed)
 $q=SignIn; Check 'at sign-in, a second copy exits quietly' ($q.HasExited -and $q.ExitCode -eq 0)
 Btn $l 'Quit'; [void]$p.WaitForExit(5000)
 $p=SignIn; Check 'at sign-in, open notes return without the list' ((Titles $p) -eq 'hello')
 Close (Win $p 'hello'); Check 'and closing them exits' ($p.WaitForExit(5000))
 $p=SignIn; Check 'at sign-in with no open notes, the list opens right away' ((Titles $p) -eq 'StickyPad')
 Close (Win $p 'StickyPad'); Check 'closing the list exits' ($p.WaitForExit(5000))
 $f="$env:STICKYPAD_DIR\notes.json"; $t=[IO.File]::ReadAllText($f); $now=[DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
 [IO.File]::WriteAllText($f,($t -replace '("remind_s": )\d+',('${1}'+($now+3600))))
 $p=SignIn; $l=Win $p 'StickyPad'; Check 'at sign-in with a reminder waiting, list opens and tray icon shows' ($l -and [W]::HasIcon($p.Id))
 Close $l; Start-Sleep 1; Check 'closing the list keeps running in tray for waiting reminder' (!$p.HasExited -and [W]::Of($p.Id).Count -eq 0 -and [W]::HasIcon($p.Id))
 $q=Launch; Start-Sleep 2; $l=Win $p 'StickyPad'; Check 'opening it then shows the list' ($l); Btn $l 'Quit'; [void]$p.WaitForExit(5000)
 [IO.File]::WriteAllText($f,($t -replace '("remind_s": )\d+',('${1}'+($now-600))))
 $p=SignIn; Start-Sleep 1; $n=Win $p 'hello'; Check 'a reminder missed while the PC was off rings at sign-in' ($n -and (Notes).notes[0].ringing)
 Btn $n 'All notes*'; Start-Sleep 1; $l=Win $p 'StickyPad'
 # What Task Manager writes when the user turns an entry off.
 $null=New-Item "${key}Approved" -Force; Set-ItemProperty "${key}Approved" StickyPad ([byte[]](3,0,0,0,0,0,0,0,0,0,0,0)) -Type Binary; Start-Sleep 3
 Check 'turned off in Windows: the app says so' ((Labels $l) -like '*turned off in Windows Settings*')
 Btn $l 'Start with Windows*'; Start-Sleep 1; Shot $l 'blocked'
 Check 'and leaves the Windows choice alone' ((Listed) -and (Get-ItemProperty "${key}Approved").StickyPad[0] -eq 3)
 Btn $l 'Quit'; Check 'quits' ($p.WaitForExit(5000))
} finally { foreach($x in $script:started){ if(!$x.HasExited){"killed $($x.Id)";$x.Kill()} }; foreach($k in $key,"${key}Approved"){ if(Test-Path $k){Remove-Item $k} }; "failures: $script:fails" }
exit $script:fails
