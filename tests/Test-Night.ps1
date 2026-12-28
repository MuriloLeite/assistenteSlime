$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-night.cs'))) { $root=$PSScriptRoot }
$files=@('slime-mind.cs','slime-senses.cs','slime-instinct.cs','slime-gate.cs','slime-trainer.cs','slime-night.cs','slime-lineage.cs','slime-dream.cs') | ForEach-Object { Join-Path $root $_ }
Add-Type -Path $files
function Check($name,$ok) { if (-not $ok) { throw "FALHA: $name" }; "  ok   $name" }
$work=Join-Path ([IO.Path]::GetTempPath()) ('slime-night-'+[guid]::NewGuid().ToString('N'))
$mom=Join-Path $work 'momentos'
$folder=Join-Path $work 'redes'
$today=[datetime]::new(2026,1,20,0,0,0,[DateTimeKind]::Utc)
$night=[SlimeNight]::new($mom,$folder,10)
function Wait-Night {
    $clock=[Diagnostics.Stopwatch]::StartNew()
    while ($night.Running -and $clock.Elapsed.TotalSeconds -lt 15) { Start-Sleep -Milliseconds 10 }
    if ($night.Running) { throw 'Treino demorou demais.' }
}
function Write-Day([datetime]$date,[int]$count) {
    for ($i=0;$i -lt $count;$i++) {
        $m=[SlimeMoment]::new()
        $m.Time=$date.AddSeconds($i*10)
        $m.State[0]=0.5
        $m.Situation=5
        $m.Act=1
        $m.Reward=0.9
        [SlimeMoments]::Append($mom,$m)
    }
}
try {
    $night.Tick($today,599,$true)
    $night.Tick($today,600,$false)
    Check 'só com dez minutos e na tomada' (-not $night.Running -and -not (Test-Path $folder))
    $night.Tick($today,600,$true)
    Wait-Night
    Check 'sem histórico suficiente não instala' (-not (Test-Path "$folder\atual.bin"))
    foreach ($age in 1..9) { Write-Day $today.AddDays(-$age) 64 }
    $night.Tick($today.AddDays(1),600,$true)
    Wait-Night
    Check 'dia ausente na validação bloqueia publicação' (-not (Test-Path "$folder\atual.bin"))
    Write-Day $today 64
    $night.Tick($today.AddDays(2),600,$true)
    Wait-Night
    Check 'sete dias completos exigidos' (-not (Test-Path "$folder\atual.bin"))
    Write-Day $today.AddDays(1) 64
    Write-Day $today.AddDays(2) 64
    $night.Tick($today.AddDays(3),600,$true)
    Wait-Night
    $model=Join-Path $folder 'atual.bin'
    Check 'treino validado publica rede' ((Test-Path $model) -and [SlimeNet]::Parse([IO.File]::ReadAllBytes($model)))
    Check 'redes do mundo publicadas e sonho encerrado' ($night.World -and -not $night.Dream -and
        $night.World.ImaginedTransitions*5 -le $night.World.RealTransitions)
    $night=[SlimeNight]::new($mom,$folder,10)
    $night.Tick($today.AddDays(3),900,$true)
    Check 'reinício não repete a noite' (-not $night.Running -and $night.LastDay -eq $today.AddDays(3))
    $before=[Convert]::ToBase64String([IO.File]::ReadAllBytes($model))
    foreach ($i in 3..5) { Write-Day $today.AddDays($i-1) 2048 }
    $night.Tick($today.AddDays(6),600,$true)
    $wakeClock=[Diagnostics.Stopwatch]::StartNew()
    $night.Wake()
    Wait-Night
    Check 'despertar interrompe em até um segundo' ($wakeClock.ElapsedMilliseconds -lt 1000 -and -not $night.Dream)
    Check 'voltar interrompe' ($before -eq [Convert]::ToBase64String([IO.File]::ReadAllBytes($model)) -and $night.Cancelled)
    $night.Tick($today.AddDays(6),600,$true)
    $night.Tick($today.AddDays(6),600,$false)
    Wait-Night
    Check 'desplugar interrompe' ($night.Cancelled -and $before -eq [Convert]::ToBase64String([IO.File]::ReadAllBytes($model)))
    $night.Tick($today.AddDays(6),600,$true)
    $night.Stop()
    Check 'fechar interrompe' (-not $night.Running -and $before -eq [Convert]::ToBase64String([IO.File]::ReadAllBytes($model)))
    $check=[SlimeNight].GetMethod('CheckCandidate',[Reflection.BindingFlags]'NonPublic,Instance')
    function Compare-Night([int]$offset,[int]$seed,[double]$score) {
        $arguments=@($today.AddDays($offset),[SlimeNet]::new($seed),[double]1,$score,[Threading.CancellationToken]::None,'Teste.')
        [void]$check.Invoke($night,$arguments)
        [void]$night.TakeInstalled()
    }
    foreach ($i in 1..7) { Compare-Night (10+$i) $i 0.8 }
    Check 'limita histórico a cinco versões' (@(Get-ChildItem $folder -Filter 'anterior-*.bin').Count -eq 5)
    $before=[Convert]::ToBase64String([IO.File]::ReadAllBytes($model))
    Compare-Night 18 100 1.2
    Check 'manhã arisca uma vez por noite ruim' ($night.TakeUneasy() -and -not $night.TakeUneasy())
    Compare-Night 19 101 1.1
    Check 'duas noites piores mantêm a rede' ($before -eq [Convert]::ToBase64String([IO.File]::ReadAllBytes($model)))
    $night=[SlimeNight]::new($mom,$folder,10)
    Compare-Night 20 102 1.4
    Check 'terceira noite pior restaura a anterior após reinício' ($night.RolledBack -and
        [Convert]::ToBase64String([IO.File]::ReadAllBytes($model)) -eq [Convert]::ToBase64String(([SlimeNet]::new(6)).Save()))
    Check 'nenhum arquivo temporário' (@(Get-ChildItem $folder -Filter '*.tmp').Count -eq 0)
    $net=[SlimeNet]::new(42)
    $policy=[SlimeInstinct]::new([SlimeMind]::new(42),$net,[SlimeGate]::new())
    foreach ($m in [SlimeMoments]::Read((Get-ChildItem $mom -Filter '*.bin')[0].FullName)) { $night.Observe($m) }
    $before=$net.Save()
    Check 'ajuste leve abaixo de 50 ms' ($night.Adjust($policy) -and $night.AdjustmentMs -lt 50)
    $after=$net.Save()
    $offset=8+21696*8
    Check 'só a camada final mudou' ([Convert]::ToBase64String($before,0,$offset) -eq [Convert]::ToBase64String($after,0,$offset) -and
        [Convert]::ToBase64String($before,$offset,2535*8) -ne [Convert]::ToBase64String($after,$offset,2535*8) -and
        [Convert]::ToBase64String($before,$offset+2535*8,512) -eq [Convert]::ToBase64String($after,$offset+2535*8,512))
    Check 'limite de uma vez por minuto' (-not $night.Adjust($policy))
} finally {
    $night.Stop()
    if (Test-Path $work) { Remove-Item -LiteralPath $work -Recurse -Force }
}
'Noite: tudo certo.'
