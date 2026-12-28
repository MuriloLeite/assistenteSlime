$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-dream.cs'))) { $root=$PSScriptRoot }
$files=@('slime-mind.cs','slime-senses.cs','slime-dream.cs') | ForEach-Object { Join-Path $root $_ }
Add-Type -Path $files
function Check($name,$ok) { if (-not $ok) { throw "FALHA: $name" }; "  ok   $name" }
$model=[SlimeWorldModel]::new(123)
$random=[Random]::new(43)
$days=[SlimeMoment[][]]::new(12)
$state=[double[]]::new(48)
$state[0]=1
$unknown=[double[]]::new(48)
$unknown[1]=1
$untrained=[SlimeWorldModel]::new(123)
$dense=[double[]]::new(48)
foreach ($i in 0..47) { $dense[$i]=1.0 }
Check 'discordância interrompe a imaginação' ($untrained.Curiosity($dense,0) -gt 0.10 -and $untrained.Imagine($dense,0,100).Length -eq 0)
$before=$model.Curiosity($state,0)
foreach ($d in 0..11) {
    $day=[SlimeMoment[]]::new(128)
    foreach ($i in 0..127) {
        $m=[SlimeMoment]::new()
        $m.Time=[datetime]::new(2026,1,1).AddDays($d).AddSeconds($i*10)
        $m.State[0]=1
        $m.State[2]=$random.NextDouble()*2-1
        $m.Act=0
        $day[$i]=$m
    }
    $days[$d]=$day
}
$model.Train($days,4,[Threading.CancellationToken]::None)
$after=$model.Curiosity($state,0)
Check '8.589 parâmetros e 49 saídas' ([SlimeWorldModel]::Parameters -eq 8589 -and $model.Predict($state,0).Length -eq 49)
Check "ruído $before -> $after" ($after -lt .2*$before)
Check 'novidade supera o conhecido' ($model.Curiosity($unknown,4) -gt $after)
Check 'imaginação limitada a 20% e dez passos' ($model.Imagine($state,0,15).Length -le 3 -and $model.Imagine($state,0,100).Length -le 10)
Check 'surpresa usa o erro observado' ($model.Surprise($unknown) -gt $model.Surprise($state))
$another=[SlimeWorldModel]::new(123)
$another.Train($days,4,[Threading.CancellationToken]::None)
Check 'mesma semente' (($another.Predict($state,0) -join ',') -eq ($model.Predict($state,0) -join ','))
$validation=[SlimeMoment[][]]::new(1)
$validation[0]=$days[11]
$training=[SlimeMoment[][]]$days[0..10]
$comparison=$model.ValidateImagination($training,$validation,[Threading.CancellationToken]::None,$null)
Check 'limite de 20% dos exemplos reais' ($comparison.ImaginedTransitions*5 -le $comparison.RealTransitions)
$noEvidence=$model.ValidateImagination($days,[SlimeMoment[][]]::new(0),[Threading.CancellationToken]::None,$null)
Check 'sem evidência, fica o modelo original' ([object]::ReferenceEquals($noEvidence,$model))
$mind=[SlimeMind]::new(5)
$before=$mind.X.Clone()
$mind.NoticeNovelty(10.0)
Check 'curiosidade aumenta com teto' (($mind.X | Measure-Object -Sum).Sum -gt ($before | Measure-Object -Sum).Sum -and
    ($mind.X | Measure-Object -Sum).Sum -le ($before | Measure-Object -Sum).Sum+0.005001)
$mind.Focus=$true
$frozen=$mind.X -join ','
$mind.NoticeNovelty(0.1)
Check 'foco impede o impulso' (($mind.X -join ',') -eq $frozen)
'Sonho: tudo certo.'
