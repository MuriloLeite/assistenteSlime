param(
    [ValidateRange(1,365)][int]$Days=365,
    [ValidateRange(1,8)][int]$Hours=8,
    [ValidateRange(1,60)][int]$MinutesPerAct=1,
    [ValidateRange(0,60)][int]$RewardEvery=4
)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
$files=@('slime-mind.cs','slime-senses.cs') | ForEach-Object { Join-Path $root $_ }
Add-Type -Path $files
$folder=[IO.Directory]::CreateDirectory((Join-Path ([IO.Path]::GetTempPath()) ('slime-size-'+[guid]::NewGuid().ToString('N')))).FullName
$now=[datetime]::new(2026,12,28,0,0,0,[DateTimeKind]::Utc)
$methods=[Reflection.BindingFlags]'Static,NonPublic'
$pack=[SlimeMoments].GetMethod('Pack',$methods)
$decision=[SlimeMoments].GetMethod('WriteDecision',$methods)
$record=[Action[IO.BinaryWriter,SlimeMind+Decision]]$decision.CreateDelegate([Action[IO.BinaryWriter,SlimeMind+Decision]])
$first=$now.AddDays(-$Days)
$counter=0
$session=[guid]::NewGuid()
$sampleCount=$Hours*360
$perDay=0
$oldBin=0L
$activeBin=0L
$origBin=0L
try {
    # Uma agenda de 10 s. Os registros usam o serializador de produção,
    # com o relógio virtual na entrada, na seleção e no encerramento.
    $template=[IO.MemoryStream]::new()
    $ledger=[IO.MemoryStream]::new()
    $writer=[IO.BinaryWriter]::new($ledger)
    for ($i=0;$i -lt $sampleCount;$i++) {
        $moment=[SlimeMoment]::new()
        $moment.Time=$first.AddSeconds($i*10)
        $moment.Flags=[SlimeMoment]::Linked
        $moment.Situation=5
        $bytes=$pack.Invoke($null,@($moment))
        $template.Write($bytes,0,$bytes.Length)
        if ($i%(6*$MinutesPerAct) -ne 1) { continue }
        $counter++
        $d=[SlimeMind+Decision]::new()
        $d.Session=$session; $d.Id=$counter; $d.InputIndex=$i
        $d.InputUtc=$moment.Time; $d.SelectedUtc=$moment.Time.AddSeconds(1)
        $d.Act=4; $d.Baseline=.1; $d.Forecast=.2
        $record.Invoke($writer,$d)
        $d.Status='running'; $d.Started=$true
        $record.Invoke($writer,$d)
        if ($RewardEvery -gt 0 -and $counter%$RewardEvery -eq 0) {
            $d.Credited=$true; $d.Result=.75; $d.Seconds=2
            $record.Invoke($writer,$d)
        }
        $d.Status='completed'; $d.EndUtc=$d.SelectedUtc.AddSeconds(8); $d.Seconds=8
        $record.Invoke($writer,$d)
    }
    $writer.Flush()
    $perDay=$ledger.Length
    $bin=$template.ToArray()
    $dec=$ledger.ToArray()
    # O tamanho anual é projetado a partir de um dia real de cada faixa de retenção.
    $oldBin=$bin.Length
    $source=Join-Path $folder ($first.ToString('yyyy-MM-dd')+'.bin')
    [IO.File]::WriteAllBytes($source,$bin)
    [IO.File]::WriteAllBytes([IO.Path]::ChangeExtension($source,'.dec'),$dec)
    $read=[SlimeMoments]::Read($source)
    if ($read.Length -ne $sampleCount -or @($read | Where-Object Decisions).Count -ne $counter) { throw 'Cobertura do diário inválida' }
    [SlimeMoments]::Thin($folder,$first.AddDays(181))
    $compressed=[SlimeMoments]::Read($source)
    if ([SlimeMoments]::CheckedSummary($source,$compressed) -eq '' -or (Test-Path ([IO.Path]::ChangeExtension($source,'.dec')))) { throw 'Compactação inválida' }
    $reduced=(Get-Item $source).Length
    $summary=(Get-Item ([IO.Path]::ChangeExtension($source,'.sum'))).Length
    $kept=[Math]::Min(180,$Days)
    $aged=$Days-$kept
    $originalReduced=[Math]::Ceiling($sampleCount/6)*[SlimeMoments]::SIZE
    $origBin=$kept*$oldBin+$aged*$originalReduced
    $activeBin=$kept*$oldBin+$aged*$reduced
    $extra=$activeBin-$origBin+$kept*$perDay+$aged*$summary
    $report=[pscustomobject]@{Dias=$Days;HorasPorDia=$Hours;AtosDia=$counter;RegistrosDia=$perDay/96;BytesDia=$perDay
        DiasRecentes=$kept;DiasCompactados=$aged;BinBase=$origBin;BinAtual=$activeBin;Dec=$kept*$perDay
        Resumos=$aged*$summary;Extra=$extra;MiB=[math]::Round($extra/1MB,4);LimiteMiB=16}
    $report | ConvertTo-Json -Compress
} finally {
    if ($writer) { $writer.Dispose() }
    if ($template) { $template.Dispose() }
    foreach ($file in [IO.Directory]::GetFiles($folder)) { [IO.File]::Delete($file) }
    [IO.Directory]::Delete($folder)
}
