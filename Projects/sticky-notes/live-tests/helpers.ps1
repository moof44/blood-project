# Loaded by the other scripts. Input goes only to the app's own windows, and notes go to $Work\data.
$ErrorActionPreference='Stop'
Add-Type -AssemblyName UIAutomationClient,UIAutomationTypes,System.Drawing
Add-Type @'
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public static class W {
 public delegate bool P(IntPtr h, IntPtr l);
 [DllImport("user32.dll")] static extern bool EnumWindows(P p, IntPtr l);
 [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
 [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int w, int hh, uint f);
 [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int i);
 [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
 [DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr h);
 [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
 [DllImport("user32.dll")] static extern uint MapVirtualKey(uint c, uint t);
 public static void Key(IntPtr h, int vk){ long sc=(long)MapVirtualKey((uint)vk,0)<<16; PostMessage(h,0x100,(IntPtr)vk,(IntPtr)(sc|1)); PostMessage(h,0x101,(IntPtr)vk,(IntPtr)(sc|0xC0000001L)); }
 [DllImport("user32.dll")] static extern bool AttachThreadInput(uint a, uint b, bool on);
 [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId();
 [DllImport("user32.dll")] static extern bool SetKeyboardState(byte[] s);
 // Ctrl (and Shift) held in the app's own key state only, not on the real keyboard.
 public static void Ctrl(IntPtr h, int vk, bool shift){ uint p; uint t=GetWindowThreadProcessId(h,out p); uint me=GetCurrentThreadId(); AttachThreadInput(me,t,true); var k=new byte[256]; k[0x11]=0x80;k[0xA2]=0x80; if(shift){k[0x10]=0x80;k[0xA0]=0x80;} SetKeyboardState(k); Key(h,vk); System.Threading.Thread.Sleep(250); SetKeyboardState(new byte[256]); AttachThreadInput(me,t,false); System.Threading.Thread.Sleep(150);}
 [StructLayout(LayoutKind.Sequential)] struct NI { public uint cb; public IntPtr h; public uint id; public Guid g; }
 [DllImport("shell32.dll")] static extern int Shell_NotifyIconGetRect(ref NI i, out R r);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] static extern IntPtr FindWindowEx(IntPtr p, IntPtr a, string c, string t);
 [DllImport("user32.dll")] static extern bool ScreenToClient(IntPtr h, ref R p);
 // Whether this process shows an icon near the clock.
 public static bool HasIcon(int pid){ IntPtr h=IntPtr.Zero; while((h=FindWindowEx(IntPtr.Zero,h,"Static","StickyPadTray"))!=IntPtr.Zero){ uint p; GetWindowThreadProcessId(h,out p); if(p!=pid) continue; var i=new NI(); i.cb=(uint)Marshal.SizeOf(typeof(NI)); i.h=h; i.id=1; R r; return Shell_NotifyIconGetRect(ref i,out r)>=0; } return false; }
 public static R Client(IntPtr h, int x, int y){ var r=new R(); r.L=x; r.T=y; ScreenToClient(h,ref r); return r; }
 public struct R { public int L,T,Rt,B; }
 public static string Title(IntPtr h){var s=new StringBuilder(300);GetWindowText(h,s,300);return s.ToString();}
 public static List<IntPtr> Of(uint pid){var o=new List<IntPtr>();EnumWindows((h,l)=>{uint p;GetWindowThreadProcessId(h,out p);if(p==pid&&IsWindowVisible(h)&&Title(h)!="")o.Add(h);return true;},IntPtr.Zero);return o;}
}
'@
[void][W]::SetProcessDPIAware()
$A=[Windows.Automation.AutomationElement]
$env:STICKYPAD_DIR="$Work\data"
# A key only the tests use, so the real startup list is never touched.
$env:STICKYPAD_RUN_KEY="Software\StickyPadTest-$PID"
$script:fails=0
function Check($n,$ok){ if($ok){"ok   $n"}else{$script:fails++;"FAIL $n"} }
function Launch { $p=Start-Process $Exe -PassThru; $null=$p.Handle; $script:started+=$p; for($i=0;$i -lt 40 -and !$p.HasExited -and [W]::Of($p.Id).Count -eq 0;$i++){Start-Sleep -Milliseconds 200}; Start-Sleep -Milliseconds 700; $p }
function Win($p,$like){ [W]::Of($p.Id) | ?{ [W]::Title($_) -like $like } | select -First 1 }
function Send-Text($h,$t){ foreach($c in $t.ToCharArray()){ if($c -eq "`n"){[W]::Key($h,13)}elseif($c -eq ' '){[W]::Key($h,32)}elseif($c -cmatch '[a-z]'){[W]::Key($h,[int][char]::ToUpper($c))}else{[void][W]::PostMessage($h,0x102,[IntPtr][int]$c,[IntPtr]1)}; Start-Sleep -Milliseconds 25 } }
function Btn($h,$name){ $e=$A::FromHandle($h).FindAll('Descendants',[Windows.Automation.Condition]::TrueCondition)|?{$_.Current.Name -like $name}|select -First 1; if(!$e){"FAIL no control $name";$script:fails++;return}; $e.GetCurrentPattern([Windows.Automation.InvokePattern]::Pattern).Invoke(); Start-Sleep -Milliseconds 500 }
function Click($h,$x,$y){ $k=[W]::GetDpiForWindow($h)/96; $l=[IntPtr](([int]($y*$k) -shl 16) -bor [int]($x*$k)); [void][W]::PostMessage($h,0x200,[IntPtr]0,$l);[void][W]::PostMessage($h,0x201,[IntPtr]1,$l);Start-Sleep -Milliseconds 60;[void][W]::PostMessage($h,0x202,[IntPtr]0,$l);Start-Sleep -Milliseconds 400 }
function Shot($h,$f){ $r=New-Object W+R;[void][W]::GetWindowRect($h,[ref]$r);$b=New-Object Drawing.Bitmap(($r.Rt-$r.L),($r.B-$r.T));$g=[Drawing.Graphics]::FromImage($b);$d=$g.GetHdc();[void][W]::PrintWindow($h,$d,2);$g.ReleaseHdc($d);$b.Save("$Work\$f.png") }
function Notes { [IO.File]::ReadAllText("$env:STICKYPAD_DIR\notes.json")|ConvertFrom-Json }
function Titles($p){ ([W]::Of($p.Id)|%{[W]::Title($_)}) -join ' | ' }
# Only one script at a time may use the clipboard. Release with $clip.ReleaseMutex().
$clip=New-Object Threading.Mutex($false,'StickyPadTestClipboard')
$script:started=@()
