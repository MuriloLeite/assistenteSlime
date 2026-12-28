# Supervisor temporário. O Slime continua sendo o único escritor do placar e do CSV.
param([switch]$CheckOnly,[switch]$Resume,[switch]$InstallResume,[switch]$RemoveResume)
$ErrorActionPreference='Stop'
$root=$PSScriptRoot
$scriptPath=Join-Path $root 'slime.ps1'
$data=Join-Path $root 'cerebro\dados'
$health=Join-Path $data 'estabilidade.csv'
$review=Join-Path $data 'redes\revisao.txt'
$log=Join-Path $data 'monitor.log'
$report=Join-Path $data 'monitor.json'
$stop=Join-Path $data 'monitor.parar'
$utf8=[Text.UTF8Encoding]::new($false)
$start=[datetime]::ParseExact((Get-Content -LiteralPath $review -TotalCount 1),'yyyy-MM-dd',[Globalization.CultureInfo]::InvariantCulture)
$finish=[datetime]::SpecifyKind($start.AddDays(21),[DateTimeKind]::Utc)
# O atalho temporário pertence apenas a esta pasta e a este usuário.
$startup=[Environment]::GetFolderPath('Startup')
$link=Join-Path $startup 'Slime - acompanhamento temporário.lnk'
$arguments='-NoProfile -File "'+$PSCommandPath+'" -Resume'
$shellPath=Join-Path $PSHOME 'powershell.exe'
function Set-ResumeLink([bool]$install) {
    $exists=[IO.File]::Exists($link)
    if (-not $install -and -not $exists) { return }
    $shortcut=(New-Object -ComObject WScript.Shell).CreateShortcut($link)
    if ($exists -and ($shortcut.TargetPath -ne $shellPath -or $shortcut.Arguments -ne $arguments)) {
        throw 'Já existe um atalho diferente com o mesmo nome.'
    }
    if (-not $install) { [IO.File]::Delete($link); return }
    $shortcut.TargetPath=$shellPath
    $shortcut.Arguments=$arguments
    $shortcut.WorkingDirectory=$root
    $shortcut.Description='Retomar o Slime até concluir 48 horas contínuas e os 21 dias do Instinto.'
    $shortcut.WindowStyle=7
    $shortcut.Save()
}
if ($RemoveResume) { Set-ResumeLink $false; return }
if ($InstallResume) {
    if ([IO.File]::Exists($stop)) { throw 'O monitor está em pausa.' }
    Set-ResumeLink $true
    return
}
if ($Resume -and [IO.File]::Exists($stop)) { Set-ResumeLink $false; return }
# A janela do mascote fica fora da barra de tarefas. MainWindowHandle pode ser zero.
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class SlimeMonitorWindow {
    delegate bool Callback(IntPtr h, IntPtr data);
    [DllImport("user32.dll")] static extern bool EnumWindows(Callback callback, IntPtr data);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint id);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out Rect rect);
    [DllImport("user32.dll")] static extern IntPtr SendMessageTimeout(IntPtr h, uint m, IntPtr w, IntPtr l, uint flags, uint timeout, out IntPtr result);
    [DllImport("user32.dll")] static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
    [StructLayout(LayoutKind.Sequential)] struct Rect { public int left,top,right,bottom; }
    static IntPtr Window(uint pid) {
        IntPtr target=IntPtr.Zero;
        long largest=0;
        EnumWindows(delegate(IntPtr h, IntPtr data) {
            uint id;
            GetWindowThreadProcessId(h,out id);
            Rect r;
            if (id==pid && GetWindowRect(h,out r)) {
                long area=(long)(r.right-r.left)*(r.bottom-r.top);
                if (area>largest) { largest=area; target=h; }
            }
            return true;
        },IntPtr.Zero);
        return target;
    }
    public static bool Responds(uint pid) {
        IntPtr window=Window(pid), result;
        return window!=IntPtr.Zero && SendMessageTimeout(window,0,IntPtr.Zero,IntPtr.Zero,2,2000,out result)!=IntPtr.Zero;
    }
    public static void Close(uint pid) {
        IntPtr window=Window(pid);
        if (window!=IntPtr.Zero) PostMessage(window,16,IntPtr.Zero,IntPtr.Zero);
    }
}
'@
function Log-Monitor([string]$text) {
    [IO.File]::AppendAllText($log,[datetime]::UtcNow.ToString('o')+' '+$text+[Environment]::NewLine,$utf8)
}
function Get-MonitoredSlime {
    $pattern='(?i)(?:^|\s)-File\s+"?'+[regex]::Escape($scriptPath)+'"?(?:\s|$)'
    $matchesFound=@(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match $pattern })
    if ($matchesFound.Count -gt 1) { throw 'Há mais de uma instância. Aguardando a trava.' }
    if ($matchesFound.Count) { Get-Process -Id $matchesFound[0].ProcessId -ErrorAction SilentlyContinue }
}
function Start-MonitoredSlime {
    $lock=[IO.File]::Open((Join-Path $root 'slime.lock'),'OpenOrCreate','ReadWrite','None')
    $lock.Dispose()
    $p=Start-Process powershell.exe -WindowStyle Hidden -WorkingDirectory $root -ArgumentList ('-STA -NoProfile -ExecutionPolicy Bypass -File "'+$scriptPath+'"') -PassThru
    Log-Monitor "Iniciado PID $($p.Id)."
}
function Backup-Measurement {
    if (-not [IO.File]::Exists($health)) { return }
    $stamp=[IO.File]::GetLastWriteTimeUtc($health).ToString('yyyyMMdd-HHmmss')
    foreach ($file in $health,$report) {
        $archive=Join-Path $data ("sessao-$stamp-"+[IO.Path]::GetFileName($file))
        if ([IO.File]::Exists($file) -and -not [IO.File]::Exists($archive)) {
            [IO.File]::Copy($file,$archive,$false)
        }
    }
}
function Get-MonitorStatus {
    $rows=@(Import-Csv -LiteralPath $health)
    if (-not $rows.Count) { throw 'Aguardando amostras.' }
    $last=$rows[-1]
    $days=@(Get-Content -LiteralPath $review | Select-Object -Skip 1 | Where-Object { $_ -match '^\d+\|' -and [int]($_.Split('|')[0]) -lt 21 })
    $body=$rows | Measure-Object -Property slime_mib -Minimum -Maximum
    $brain=$rows | Measure-Object -Property cerebro_mib -Minimum -Maximum
    $coverage=[int]$last.segundos
    $gap=$false
    for ($index=1;$index -lt $rows.Count;$index++) {
        $interval=[int]$rows[$index].segundos-[int]$rows[$index-1].segundos
        if ($interval -le 0 -or $interval -gt 330) { $gap=$true; break }
    }
    $status=[ordered]@{
        utc=[datetime]::UtcNow.ToString('o');inicio=$rows[0].utc;ultima=$last.utc
        segundos=$coverage;amostras=$rows.Count;lacuna=$gap
        corpoMinMiB=$body.Minimum;corpoMaxMiB=$body.Maximum
        cerebroMinMiB=$brain.Minimum;cerebroMaxMiB=$brain.Maximum
        variacaoCorpoMiB=[math]::Round([double]$last.slime_mib-[double]$rows[0].slime_mib,2)
        variacaoCerebroMiB=[math]::Round([double]$last.cerebro_mib-[double]$rows[0].cerebro_mib,2)
        bytesErros=[long]$last.bytes_erros;reiniciosCerebro=[int]$last.reinicios_cerebro
        diasComRegistro=$days.Count;diasComRede=@($days | Where-Object { $_.Split('|')[1] -eq '1' }).Count
        fimInstintoUTC=$finish.ToString('yyyy-MM-dd');fim48h=($coverage -ge 172800 -and -not $gap)
    }
    $status
}
function Save-MonitorStatus($status) {
    $temp=$report+'.tmp'
    [IO.File]::WriteAllText($temp,($status | ConvertTo-Json),$utf8)
    if ([IO.File]::Exists($report)) { [IO.File]::Replace($temp,$report,[NullString]::Value) }
    else { [IO.File]::Move($temp,$report) }
}
if ($CheckOnly) {
    $app=Get-MonitoredSlime
    $result=Get-MonitorStatus
    $result.processo=$app.Id
    $result.janelaResponde=if ($app) { [SlimeMonitorWindow]::Responds($app.Id) } else { $false }
    $result | ConvertTo-Json
    return
}
try { $monitorLock=[IO.File]::Open((Join-Path $data 'monitor.lock'),'OpenOrCreate','ReadWrite','None') }
catch [IO.IOException] {
    if ($Resume -and ($_.Exception.HResult -band 65535) -eq 32) { return }
    throw
}
try {
    Log-Monitor "Monitor iniciado PID $PID. Placar até $($finish.ToString('yyyy-MM-dd')) UTC."
    $failed=0
    $attempts=@()
    $complete=[IO.File]::Exists((Join-Path $data 'estabilidade-48h.csv')) -and
        [IO.File]::Exists((Join-Path $data 'monitor-48h.json'))
    if ($Resume -and $complete -and [datetime]::UtcNow -ge $finish) {
        [IO.File]::Copy($review,(Join-Path $data 'instinto-21dias.txt'),$true)
        Set-ResumeLink $false
        return
    }
    $lastSample=[datetime]::MinValue
    $previous=[datetime]::UtcNow
    $app=Get-MonitoredSlime
    $beforeLaunch=$null
    while (-not [IO.File]::Exists($stop)) {
        $now=[datetime]::UtcNow
        if (($now-$previous).TotalSeconds -gt 120) {
            Log-Monitor 'Pausa do sistema detectada. Aguardando retomada.'
            $failed=0
        }
        $previous=$now
        try {
            if (-not $app -or $app.HasExited) {
                if ($app) { Log-Monitor "PID $($app.Id) encerrou, código $($app.ExitCode)." }
                $app=Get-MonitoredSlime
                $failed=0
            }
            $attempts=@($attempts | Where-Object { ($now-$_).TotalMinutes -lt 30 })
            if (-not $app) {
                if ($attempts.Count -ge 3) { Log-Monitor 'Três reinícios em 30 minutos. Aguardando diagnóstico.'; break }
                $attempts+=$now
                Backup-Measurement
                $beforeLaunch=[IO.File]::GetLastWriteTimeUtc($health)
                Start-MonitoredSlime
                $app=Get-MonitoredSlime
            }
            if ($app) {
                $app.Refresh()
                $age=($now-[IO.File]::GetLastWriteTimeUtc($health)).TotalSeconds
                $moment=Join-Path $data ('momentos\'+$now.ToString('yyyy-MM-dd')+'.bin')
                $stale=($now-[IO.File]::GetLastWriteTimeUtc($moment)).TotalSeconds -gt 150
                if ($age -gt 360 -and $stale -and -not [SlimeMonitorWindow]::Responds($app.Id)) { $failed++ } else { $failed=0 }
                if ($failed -ge 3) {
                    Log-Monitor "PID $($app.Id) sem resposta e sem registros. Tentando fechamento normal."
                    [SlimeMonitorWindow]::Close($app.Id)
                    if (-not $app.WaitForExit(15000)) {
                        $app.Refresh()
                        if (-not [SlimeMonitorWindow]::Responds($app.Id) -and [IO.File]::GetLastWriteTimeUtc($health) -lt $now.AddSeconds(-360)) {
                            Log-Monitor 'Congelamento confirmado. Encerrando a instância travada.'
                            $app.Kill()
                            [void]$app.WaitForExit(10000)
                        }
                    }
                    $failed=0
                }
            }
            $written=[IO.File]::GetLastWriteTimeUtc($health)
            if ($null -ne $beforeLaunch -and $written -eq $beforeLaunch) { continue }
            $beforeLaunch=$null
            if ($written -ne $lastSample -or ($now -ge $finish -and $complete)) {
                $status=Get-MonitorStatus
                $status.processo=$app.Id
                $status.monitor=$PID
                Save-MonitorStatus $status
                $lastSample=$written
            }
            if ($status -and $status.fim48h -and -not $complete) {
                [IO.File]::Copy($health,(Join-Path $data 'estabilidade-48h.csv'),$true)
                [IO.File]::Copy($report,(Join-Path $data 'monitor-48h.json'),$true)
                $complete=$true
                Log-Monitor "48 h medidas. Erros em bytes $($status.bytesErros), reinícios do cérebro $($status.reiniciosCerebro)."
            }
            if ($now -ge $finish -and $complete) {
                [IO.File]::Copy($review,(Join-Path $data 'instinto-21dias.txt'),$true)
                Log-Monitor "Fim do acompanhamento. Dias registrados $($status.diasComRegistro) de 21."
                break
            }
        } catch { Log-Monitor $_.Exception.Message }
        finally { Start-Sleep -Seconds 30 }
    }
    Set-ResumeLink $false
} finally { $monitorLock.Dispose() }
