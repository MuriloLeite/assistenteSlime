param(
    [ValidateSet('base','atual','ambos')][string]$Version='ambos',
    [ValidateRange(3,180)][int]$Seconds=60,
    [ValidateRange(1,10)][int]$Pairs=1,
    [ValidateRange(1,20)][int]$Runs=5,   # processos por versão: amostras do mesmo processo repetem a mesma sorte
    [ValidateRange(2,60)][int]$Warmup=10,
    [string]$OutputDirectory
)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not $OutputDirectory) {
    $OutputDirectory=Join-Path ([IO.Path]::GetTempPath()) ('slime-perf-'+[guid]::NewGuid().ToString('N'))
}
$work=[IO.Directory]::CreateDirectory($OutputDirectory).FullName
"Resultados em $work"
$utf8=[Text.UTF8Encoding]::new($true)
function Instrument([string]$path,[string]$before,[string]$after) {
    $text=[IO.File]::ReadAllText($path)
    if ($text.IndexOf($before) -lt 0 -or $text.IndexOf($before) -ne $text.LastIndexOf($before)) {
        throw "Ponto de medição ausente ou ambíguo em $path / $before"
    }
    [IO.File]::WriteAllText($path,$text.Replace($before,$after),$utf8)
}
$controller=@'
$measure=@{ index=0; visible=$true; start=[Diagnostics.Stopwatch]::StartNew(); active=$false }
$measureTimer=[Windows.Threading.DispatcherTimer]::new()
$measureTimer.Interval=[TimeSpan]::FromMilliseconds(250)
$measureTimer.Add_Tick({
    try {
        if (-not $measure.active) {
            if ($measure.start.Elapsed.TotalSeconds -lt [int]$env:SLIME_WARMUP) { return }
            if ($measure.visible -ne ($cv.Visibility -eq 'Visible') -or -not $win.IsVisible -or $win.Opacity -ne 1) {
                throw 'Cena fora do estado solicitado.'
            }
            if (-not $mind -or -not $instinct.HasModel) { throw 'Sem mente ou modelo local.' }
            [SlimePerformance]::Begin($measure.visible)
            $measure.active=$true
            $measure.start.Restart()
            return
        }
        if ($measure.start.Elapsed.TotalSeconds -lt [int]$env:SLIME_SECONDS) { return }
        [SlimePerformance]::Finish((Join-Path $PSScriptRoot 'medidas.csv'))
        $measure.index++
        if ($measure.index -ge 2*[int]$env:SLIME_PAIRS) {
            $measureTimer.Stop()
            $win.Close()
            return
        }
        $measure.visible=-not $measure.visible
        if ($measure.visible) { Show-Slime } else { Hide-Slime -self }
        $measure.active=$false
        $measure.start.Restart()
    } catch {
        [IO.File]::WriteAllText((Join-Path $PSScriptRoot 'falha.txt'),$_.Exception.ToString())
        $measureTimer.Stop()
        $win.Close()
    }
})
$measureTimer.Start()
'@
$versions=if ($Version -eq 'ambos') { 'base','atual' } else { $Version }
foreach ($run in 1..$Runs) { foreach ($release in $versions) {
    $dir=Join-Path $work "$release-$run"
    [void][IO.Directory]::CreateDirectory($dir)
    if ($release -eq 'base') {
        $archive=Join-Path $dir 'ref.tar'
        $files=@(git -C $root ls-tree --name-only 8f98c51 | Where-Object { $_ -match '^slime.*\.(cs|ps1|json)$' })
        git -C $root archive -o $archive 8f98c51 -- $files
        if ($LASTEXITCODE) { throw 'Falha ao extrair a referência' }
        & "$env:SystemRoot\System32\tar.exe" -xf $archive -C $dir   # o tar do Git não entende C:
        if ($LASTEXITCODE) { throw 'Falha ao abrir a referência' }
    } else {
        Copy-Item (Join-Path $root 'slime*.ps1'),(Join-Path $root 'slime*.cs'),(Join-Path $root 'slime*.json') $dir
    }
    Copy-Item (Join-Path $PSScriptRoot 'SlimePerformance.cs') (Join-Path $dir 'slime-performance.cs')
    $app=Join-Path $dir 'slime.ps1'
    $mind=Join-Path $dir 'slime-mind.ps1'
    Instrument $mind '[SlimeMind]::new([Environment]::TickCount)' '[SlimeMind]::new(57)'
    Instrument $mind '$act = $mind.Decide()' '$act = [SlimePerformance]::Decide($mind)'
    Instrument $app '$rnd = [Random]::new()' '$rnd = [Random]::new(811)'
    Instrument $app 'Initialize-SlimeMind' @'
Initialize-SlimeMind
[void][IO.Directory]::CreateDirectory($instinctFolder)
$sampleNet=[SlimeNet]::new(811)
$sampleBytes=$sampleNet.Save()
[IO.File]::WriteAllBytes($instinctFile,$sampleBytes)
$sampleGate=[SlimeGate]::new()
$stamp=[datetime]::UtcNow.Date.AddDays(-7)
[void]$sampleGate.Advance($stamp)
foreach ($day in 1..7) {
    foreach ($n in 1..5) { $sampleGate.Score(0,.1,.2) }
    [void]$sampleGate.Advance($stamp.AddDays($day))
}
$sampleId=[Convert]::ToBase64String($sampleBytes,$sampleBytes.Length-32,32)
[IO.File]::WriteAllText($gateFile,$sampleId+[char]10+$sampleGate.Save())
Initialize-SlimeInstinct
$null=Get-SlimeQuarto
$senses.IdleOverride=0
Write-SlimeMoment $false
'@
    Instrument $app 'if ($env:MASCOTE_TEST) { $cloak = 1;' 'if ($env:MASCOTE_TEST -and -not $env:SLIME_SECONDS) { $cloak = 1;'
    Instrument $app '$timer.Add_Tick({ try {' '$timer.Add_Tick({ try { [SlimePerformance]::Frame($cv.Visibility -eq "Visible")'
    Instrument $app 'if ($blob.Paint($wb) -and $blob.SplashChanged())' '[SlimePerformance]::Paint(); if ($blob.Paint($wb) -and $blob.SplashChanged())'
    $end=([IO.File]::ReadAllLines($app) | Where-Object { $_ -like '*slime-err.log*' -and $_ -like '*PositionMessage*' } | Select-Object -Last 1)
    Instrument $app $end ($end.Substring(0,$end.Length-2)+' finally { [SlimePerformance]::EndFrame() } })')
    Instrument $app '[void]$win.ShowDialog()' ($controller+[Environment]::NewLine+'    [void]$win.ShowDialog()')
    $config=@('version=1','observeWindow=0','observeTyping=0','observeCopy=0','observeDownloads=0','lerTela=0','claude=0','internet=0','weather=0','soundVolume=0','outfitAt=3155378975999999999','scale=2','position=0.5')
    [IO.File]::WriteAllLines((Join-Path $dir 'estado.txt'),$config,$utf8)
    $header='amostra,cena,segundos,cpu_pct,residente_mib,pico_mib,ticks,quadros,tick_p99_ms,quadro_p99_ms,trabalho_p99_ms,decisoes,p95_real_ms,p95_dispatcher_ms,p99_dispatcher_ms,pos_gc_mib,gerenciada_mib'
    [IO.File]::WriteAllText((Join-Path $dir 'medidas.csv'),$header+[Environment]::NewLine)
    $psi=[Diagnostics.ProcessStartInfo]::new('powershell.exe',"-NoProfile -STA -File `"$app`"")
    $psi.WorkingDirectory=$dir
    $psi.UseShellExecute=$false
    $psi.CreateNoWindow=$true
    $psi.EnvironmentVariables['MASCOTE_TEST']='1'
    $psi.EnvironmentVariables['SLIME_SECONDS']=[string]$Seconds
    $psi.EnvironmentVariables['SLIME_WARMUP']=[string]$Warmup
    $psi.EnvironmentVariables['SLIME_PAIRS']=[string]$Pairs
    foreach ($key in 'TEMP','TMP') { $psi.EnvironmentVariables[$key]=$dir }
    foreach ($key in 'MASCOTE_FORCE','MASCOTE_SIM','MASCOTE_SHOT','MASCOTE_PREVIEW','MASCOTE_LEDGES') { $psi.EnvironmentVariables.Remove($key) }
    "Iniciando $release $run/$Runs"
    $process=[Diagnostics.Process]::Start($psi)
    if (-not $process.WaitForExit(1000*(60+2*$Pairs*($Seconds+$Warmup)))) {
        $process.Kill()
        throw 'Tempo de medição excedido'
    }
    foreach ($log in 'slime-err.log','falha.txt') {
        if (Test-Path "$dir\$log") { throw ([IO.File]::ReadAllText("$dir\$log")) }
    }
    if ($process.ExitCode -or @(Import-Csv "$dir\medidas.csv").Count -ne 2*$Pairs) { throw 'Amostras incompletas' }
    "Fim de $release $run/$Runs"
} }

# Mediana entre processos, por cena e versão.
function Median($values) { $s=@($values | Sort-Object); ($s[[int][math]::Floor(($s.Count-1)/2)]+$s[[int][math]::Ceiling(($s.Count-1)/2)])/2 }
$all=foreach ($release in $versions) { foreach ($run in 1..$Runs) {
    Import-Csv (Join-Path $work "$release-$run\medidas.csv") | Add-Member versao $release -PassThru } }
foreach ($group in $all | Group-Object cena,versao) {
    $line=$group.Name
    foreach ($column in 'residente_mib','pos_gc_mib','gerenciada_mib','cpu_pct','quadro_p99_ms','p95_dispatcher_ms') {
        $values=@($group.Group | ForEach-Object { [double]::Parse($_.$column,[Globalization.CultureInfo]::InvariantCulture) })
        $line+=" $column=$([math]::Round((Median $values),3))"
    }
    $line
}
