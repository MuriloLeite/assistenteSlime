# Uma amostra por cinco minutos. Uma suspensão longa interrompe a contagem.
function Update-SlimeHealth {
    if ($env:MASCOTE_TEST -or -not $brain.process -or -not $brain.ready) { return }
    $now=[datetime]::UtcNow
    $s=$script:slimeHealth
    if ($s -and $now -lt $s.next) { return }
    $log=Join-Path $env:TEMP 'slime-err.log'
    $size=if ([IO.File]::Exists($log)) { [IO.FileInfo]::new($log).Length } else { 0 }
    if (-not $s -or ($now-$s.last).TotalSeconds -gt 330) {
        $dir=Join-Path $brainFolder 'dados'
        [void][IO.Directory]::CreateDirectory($dir)
        $path=Join-Path $dir 'estabilidade.csv'
        if ([IO.File]::Exists($path)) {
            $stamp=[IO.File]::GetLastWriteTimeUtc($path).ToString('yyyyMMdd-HHmmss')
            $archive=Join-Path $dir "sessao-$stamp-estabilidade.csv"
            if (-not [IO.File]::Exists($archive)) { [IO.File]::Copy($path,$archive,$false) }
            [IO.File]::Copy($path,(Join-Path $dir 'estabilidade-anterior.csv'),$true)
        }
        [IO.File]::WriteAllLines($path,@('utc,segundos,slime_mib,cerebro_mib,cpu_um_nucleo,bytes_erros,reinicios_cerebro'))
        $s=$script:slimeHealth=@{path=$path;start=$now;process=[Diagnostics.Process]::GetCurrentProcess()
            errors=$size;last=$now;cpu=0;restarts=$brain.starts.Count}
    }
    $s.process.Refresh()
    $worker=if ($brain.runtime) { $brain.runtime } else { $brain.process }
    $worker.Refresh()
    if ($worker.HasExited) { return }
    $cpu=$s.process.TotalProcessorTime.TotalSeconds+$worker.TotalProcessorTime.TotalSeconds
    $interval=($now-$s.last).TotalSeconds
    $percent=if ($interval -gt 0) { [math]::Round(100*($cpu-$s.cpu)/$interval,2) } else { 0 }
    $elapsed=[int]($now-$s.start).TotalSeconds
    $row=[string]::Format([Globalization.CultureInfo]::InvariantCulture,
        '{0:o},{1},{2:F2},{3:F2},{4:F2},{5},{6}', $now,$elapsed,($s.process.WorkingSet64/1MB),
        ($worker.WorkingSet64/1MB),$percent,($size-$s.errors),($brain.starts.Count-$s.restarts))
    [IO.File]::AppendAllText($s.path,$row+[Environment]::NewLine)
    $s.cpu=$cpu
    $s.last=$now
    $s.next=$now.AddMinutes(5)
}
