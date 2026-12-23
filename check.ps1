# runs in Windows' own PowerShell, whose picture library is complete
if ($PSVersionTable.PSEdition -eq 'Core') { powershell -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath; exit $LASTEXITCODE }
$ErrorActionPreference = 'Stop'
# installed several times in a row, as an update does: a crash that comes only now and then shows here
$bad = 0; foreach ($n in 1..8) { $w = [Diagnostics.Stopwatch]::StartNew(); $i = Start-Process dist/PageDock-Setup.exe -ArgumentList '/S' -PassThru -Wait; "install ${n}: code " + $i.ExitCode + ", " + [int]$w.Elapsed.TotalSeconds + " s, program there: " + (Test-Path "$env:LOCALAPPDATA\Programs\control-p-tools\PageDock.exe"); if ($i.ExitCode -ne 0) { $bad++; Get-WinEvent -FilterHashtable @{ LogName = 'Application'; Id = 1000 } -MaxEvents 1 -ErrorAction SilentlyContinue | ForEach-Object { $_.Message } }; Start-Sleep 3 }
"crashes: $bad of 8"; $w = [Diagnostics.Stopwatch]::StartNew()
$last = 'HKCU:\Software\Classes\SystemFileAssociations\.pdf\shell\ControlP.Combine\command'
while (-not (Test-Path $last) -and $w.Elapsed.TotalSeconds -lt 90) { Start-Sleep 1 }
"entries there: " + (Test-Path $last) + ", " + [int]$w.Elapsed.TotalSeconds + " s"; "program there: " + (Test-Path "$env:LOCALAPPDATA\Programs\control-p-tools\PageDock.exe"); Start-Sleep 3
foreach ($k in 'ControlP.PDF\shell\open\command', 'SystemFileAssociations\.pdf\shell\ControlP.Edit\command', 'SystemFileAssociations\.pdf\shell\ControlP.Combine\command') { (Get-ItemProperty "HKCU:\Software\Classes\$k").'(default)' }
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.IO; using System.Text; using System.Runtime.InteropServices; using System.Runtime.InteropServices.ComTypes;
[ComImport, Guid("e357fccd-a995-4576-b01f-234630154e96"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)] public interface ITP { void GetThumbnail(uint cx, out IntPtr h, out int a); }
[ComImport, Guid("b824b49d-22ac-4161-ac8a-9916e8fa3f7f"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)] public interface IWS { void Initialize(IStream s, uint m); }
public static class T { [DllImport("shlwapi.dll", CharSet = CharSet.Unicode, PreserveSig = false)] static extern void SHCreateStreamOnFileEx(string f, uint m, uint a, bool c, IStream t, out IStream s);
  public static string Go(string f, string o) { IStream s; IntPtr h; int a; SHCreateStreamOnFileEx(f, 0, 0, false, null, out s); object x = Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid("6E0F3B52-9C1D-4B7A-A0C4-5D2F7E18C3A9"), true)); ((IWS)x).Initialize(s, 0); ((ITP)x).GetThumbnail(256, out h, out a);
    using (var b = System.Drawing.Image.FromHbitmap(h)) { b.Save(o); var t = new StringBuilder(b.Width + "x" + b.Height + "\n"); for (int y = 4; y < b.Height; y += 8) { for (int c = 2; c < b.Width; c += 4) { int m = 255; for (int j = 0; j < 8 && y + j < b.Height; j++) for (int i = 0; i < 4 && c + i < b.Width; i++) m = Math.Min(m, (int)(b.GetPixel(c + i, y + j).GetBrightness() * 255)); t.Append(m > 235 ? '.' : m > 150 ? '+' : '#'); } t.Append("\n"); } return t.ToString(); } } }
'@
"preview " + [T]::Go("$pwd\test\sample.pdf", "$pwd\test\preview.png")
$exe = "$env:LOCALAPPDATA\Programs\control-p-tools\PageDock.exe"; $p = Start-Process $exe -ArgumentList "`"$pwd\test\sample.pdf`"" -PassThru; Start-Sleep 12; "running: " + (-not $p.HasExited) + ", window: " + (Get-Process 'PageDock' | Where-Object MainWindowTitle | Select-Object -First 1).MainWindowTitle; Get-Process 'PageDock' | Stop-Process -Force
if ($bad) { exit 1 }
