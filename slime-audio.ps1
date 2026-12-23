# Reação ao volume e ao mudo do Windows. Só lê o volume mestre e o estado de mudo; não ouve nem grava áudio.
# Se a API de áudio não estiver disponível, o recurso se desliga sozinho.
$audioOk = $false
try {
    Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices;
public static class SlimeAudio {
  [ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")] class MMDeviceEnumeratorCom {}
  [ComImport, Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IMMDeviceEnumerator { int EnumAudioEndpoints(int flow, int mask, out IntPtr devices); int GetDefaultAudioEndpoint(int flow, int role, out IMMDevice device); }
  [ComImport, Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IMMDevice { int Activate(ref Guid iid, int ctx, IntPtr p, [MarshalAs(UnmanagedType.IUnknown)] out object iface); }
  [ComImport, Guid("5CDF2C82-841E-4546-9722-0CF74078229A"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IAudioEndpointVolume {
    int RegisterControlChangeNotify(IntPtr p); int UnregisterControlChangeNotify(IntPtr p); int GetChannelCount(out uint n);
    int SetMasterVolumeLevel(float l, ref Guid c); int SetMasterVolumeLevelScalar(float l, ref Guid c);
    int GetMasterVolumeLevel(out float l); int GetMasterVolumeLevelScalar(out float l);
    int SetChannelVolumeLevel(uint ch, float l, ref Guid c); int SetChannelVolumeLevelScalar(uint ch, float l, ref Guid c);
    int GetChannelVolumeLevel(uint ch, out float l); int GetChannelVolumeLevelScalar(uint ch, out float l);
    int SetMute([MarshalAs(UnmanagedType.Bool)] bool m, ref Guid c); int GetMute([MarshalAs(UnmanagedType.Bool)] out bool m); }
  // volume 0..1 e mudo; devolve false se não houver dispositivo de saída.
  public static bool Read(out float volume, out bool muted) {
    volume = 0; muted = false;
    IMMDeviceEnumerator en = (IMMDeviceEnumerator)(new MMDeviceEnumeratorCom());
    IMMDevice dev; if (en.GetDefaultAudioEndpoint(0, 1, out dev) != 0 || dev == null) return false;
    Guid iid = typeof(IAudioEndpointVolume).GUID; object o; if (dev.Activate(ref iid, 23, IntPtr.Zero, out o) != 0) return false;
    IAudioEndpointVolume v = (IAudioEndpointVolume)o; v.GetMasterVolumeLevelScalar(out volume); v.GetMute(out muted);
    Marshal.ReleaseComObject(v); Marshal.ReleaseComObject(dev); Marshal.ReleaseComObject(en); return true; }
}
'@
    $audioOk = $true
} catch { $audioOk = $false }

$audioPrev = $null; $audioFails = 0
function Check-Volume {
    if (-not $audioOk) { return }
    $v = [single]0; $m = $false
    # falha (sem dispositivo, troca de fones): esquece o valor anterior e só desiste depois de 10 falhas seguidas
    try { if (-not [SlimeAudio]::Read([ref]$v, [ref]$m)) { throw 'sem dispositivo' }; $script:audioFails = 0 }
    catch { $script:audioPrev = $null; if (++$script:audioFails -ge 10) { $script:audioOk = $false; Log-Err 'Check-Volume' $_ }; return }
    $prev = $script:audioPrev; $script:audioPrev = @{ v = $v; m = $m }
    if (-not $prev -or $q.quiet) { return }
    if ($m -and -not $prev.m) { Say 'Mudo. Finalmente um pouco de paz.' 110 1; Main-React 'yawn' }
    elseif (-not $m -and $prev.m) { Say 'O som voltou. Eu estava gostando do silêncio.' 110 1 }
    elseif (-not $m -and ($v - $prev.v) -ge .35 -and $v -ge .8) { Say 'Esse volume está agressivo.' 110 1; Main-React 'startle' }
    elseif (-not $m -and ($prev.v - $v) -ge .35 -and $v -le .1) { Say 'Quase mudo. Tudo bem, eu respeito.' 100 1 }
}
