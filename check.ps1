$ErrorActionPreference = 'Stop'
Start-Process dist/Control-P-Tools-Setup.exe -ArgumentList '/S' -Wait; Start-Sleep 5
foreach ($k in 'ControlP.PDF\shell\open\command', 'SystemFileAssociations\.pdf\shell\ControlP.Edit\command', 'SystemFileAssociations\.pdf\shell\ControlP.Combine\command') { (Get-ItemProperty "HKCU:\Software\Classes\$k").'(default)' | Tee-Object -Append test/result.txt }
Add-Type -ReferencedAssemblies System.Drawing.Common, System.Drawing.Primitives -TypeDefinition @'
using System; using System.IO; using System.Runtime.InteropServices; using System.Runtime.InteropServices.ComTypes;
[ComImport, Guid("e357fccd-a995-4576-b01f-234630154e96"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)] public interface ITP { void GetThumbnail(uint cx, out IntPtr h, out int a); }
[ComImport, Guid("b824b49d-22ac-4161-ac8a-9916e8fa3f7f"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)] public interface IWS { void Initialize(IStream s, uint m); }
public static class T { [DllImport("shlwapi.dll", CharSet = CharSet.Unicode, PreserveSig = false)] static extern void SHCreateStreamOnFileEx(string f, uint m, uint a, bool c, IStream t, out IStream s);
  public static string Go(string f, string o) { SHCreateStreamOnFileEx(f, 0, 0, false, null, out var s); var x = Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid("6E0F3B52-9C1D-4B7A-A0C4-5D2F7E18C3A9"), true)); ((IWS)x).Initialize(s, 0); ((ITP)x).GetThumbnail(256, out var h, out _); using var b = System.Drawing.Image.FromHbitmap(h); b.Save(o); return b.Width + "x" + b.Height; } }
'@
"preview " + [T]::Go("$pwd\test\sample.pdf", "$pwd\test\preview.png") | Tee-Object -Append test/result.txt
