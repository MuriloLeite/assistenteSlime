$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-night.cs'))) { $root=$PSScriptRoot }
$files=@('slime-mind.cs','slime-senses.cs','slime-instinct.cs','slime-gate.cs','slime-trainer.cs','slime-night.cs','slime-lineage.cs','slime-dream.cs','slime-review.cs') | ForEach-Object { Join-Path $root $_ }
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
        $m.Aligned=$true   # entrada sintética anterior ao ato
        $m.Act=1
        $m.Reward=0.9
        [SlimeMoments]::Append($mom,$m)
    }
}
try {
    $night.Review=[SlimeReview]::new($today)
    $night.Review.Observe($today,$false)
    $night.Review.GoalAborted()
    $night.Review.GoalAborted()
    $night.Tick($today,599,$true)
    $night.Tick($today,600,$false)
    Check 'só com dez minutos e na tomada' (-not $night.Running -and -not (Test-Path $folder))
    Check 'sem revisão antes de ociosidade' ($night.Review.Markdown() -notmatch 'projetos')
    $night.Tick($today,600,$true)
    Wait-Night
    Check 'sem histórico suficiente não instala' (-not (Test-Path "$folder\atual.bin"))
    Check 'revisão ociosa registra uma pergunta' ($night.Summary -match 'projetos' -and $night.Review.Markdown() -match 'projetos')
    foreach ($age in 1,2,3,6,7,8,9) { Write-Day $today.AddDays(-$age) 64 }
    $night.Tick($today.AddDays(1),600,$true)
    Wait-Night
    Check 'sete dias para comparar e mais um para treinar' (-not (Test-Path "$folder\atual.bin"))
    # Oito dias com registro, com buracos de dias desligado.
    Write-Day $today.AddDays(-12) 64
    $stamp=$today.AddDays(-10).Ticks
    $night.SetMovement(12,$stamp,'passo-a',1.0)
    $night.Tick($today.AddDays(3),600,$true)
    Wait-Night
    $model=Join-Path $folder 'atual.bin'
    Check 'treino validado publica rede' ((Test-Path $model) -and [SlimeNet]::Parse([IO.File]::ReadAllBytes($model)))
    Check 'redes do mundo publicadas e sonho encerrado' ($night.World -and -not $night.Dream -and
        $night.World.ImaginedTransitions*5 -le $night.World.RealTransitions)
    $worldFile=Join-Path $folder 'mundo.bin'
    $saved=[IO.File]::ReadAllBytes($worldFile)
    $inputState=[double[]]::new(48)
    $inputState[0]=0.5
    $inputState[17]=-0.2
    $previous=$night.World
    $prediction=$previous.Predict($inputState,12)
    $forecast=$previous.Forecast($inputState,12,17)
    . (Join-Path $root 'slime-instinct.ps1')
    . (Join-Path $root 'slime-data.ps1')
    $instinctFolder=$folder
    $momentFolder=$mom
    $instinctFile=$model
    $gateFile=Join-Path $folder 'placar.txt'
    $reviewFile=Join-Path $folder 'revisao.txt'
    $reviewReport=Join-Path $folder 'medidas.md'
    $mind=[SlimeMind]::new(10)
    $mind.SetMovement(12,'passo-a',1.0,$stamp)
    Initialize-SlimeInstinct
    $restored=$night.World
    $again=$restored.Forecast($inputState,12,17)
    Check 'inicialização recupera os cinco modelos e as contagens' ($restored.RealTransitions -eq $previous.RealTransitions -and
        $restored.ImaginedTransitions -eq $previous.ImaginedTransitions -and $forecast.Expected -eq $again.Expected -and
        $forecast.Spread -eq $again.Spread -and $forecast.Novelty -eq $again.Novelty)
    $result=$restored.Predict($inputState,12)
    foreach ($i in 0..48) { if ($prediction[$i] -ne $result[$i]) { throw "Saída diferente em $i" } }
    Check '49 previsões idênticas' ($result.Length -eq 49)
    $night.SetMovement(12,$stamp,'passo-b',1.0)
    Check 'substituição invalida o conjunto ativo' (-not $night.World -and -not (Test-Path $worldFile))
    [IO.File]::WriteAllBytes($worldFile,$saved)
    $mind.SetMovement(12,'passo-b',1.0,$stamp)
    Initialize-SlimeInstinct
    Check 'mesmo horário com outro movimento é rejeitado' (-not $night.World -and $instinct.HasModel -and -not (Test-Path $worldFile))
    $mind.SetMovement(12,'passo-a',1.0,$stamp)
    [IO.File]::WriteAllBytes($worldFile,$saved)
    $night.SetMovement(12,$stamp,'passo-a',1.0)
    $night.RestoreWorld([SlimeNet]::new(11))
    Check 'outra rede invalida os modelos' (-not $night.World -and -not (Test-Path $worldFile))
    [IO.File]::WriteAllBytes($worldFile,[byte[]]$saved[0..100])
    Initialize-SlimeInstinct
    Check 'arquivo truncado preserva a rede' (-not $night.World -and $instinct.HasModel -and -not (Test-Path $worldFile))
    $damaged=[byte[]]$saved.Clone()
    $damaged[100]=$damaged[100] -bxor 1
    [IO.File]::WriteAllBytes($worldFile,$damaged)
    Initialize-SlimeInstinct
    Check 'erro de integridade é descartado' (-not $night.World -and -not (Test-Path $worldFile))
    $hash=[Security.Cryptography.SHA256]::Create()
    try {
        foreach ($offset in 8,68) {
            $invalid=[byte[]]$saved.Clone()
            if ($offset -eq 8) { $invalid[8]=2 }
            else { [BitConverter]::GetBytes([double]::NaN).CopyTo($invalid,$offset) }
            $size=$invalid.Length-32
            $hash.ComputeHash($invalid,0,$size).CopyTo($invalid,$size)
            [IO.File]::WriteAllBytes($worldFile,$invalid)
            Initialize-SlimeInstinct
            Check "rejeita versão ou peso inválido no campo $offset mesmo com integridade válida" (-not $night.World -and -not (Test-Path $worldFile))
        }
    } finally { $hash.Dispose() }
    [IO.File]::WriteAllBytes($worldFile,$saved)
    Initialize-SlimeInstinct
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
    Check 'ganho consistente supera a margem' ([SlimeNight]::ClearImprovement([double[]]@(1,1,1,1,1,1,1)))
    Check 'ganho isolado não promove' (-not [SlimeNight]::ClearImprovement([double[]]@(0,0,0,0,0,0,1)))
    Check 'dia sem evidência não promove' (-not [SlimeNight]::ClearImprovement([double[]]@(1,1,1,1,1,1,[double]::NaN)))
    function Compare-Night([int]$offset,[int]$seed,[double]$score) {
        $arguments=@($today.AddDays($offset),[SlimeNet]::new($seed),[double]1,$score,[Threading.CancellationToken]::None,'Teste.')
        [void]$check.Invoke($night,$arguments)
        [void]$night.TakeInstalled()
    }
    foreach ($i in 1..7) { Compare-Night (10+$i) $i 0.8 }
    Check 'nova rede sem modelos elimina a versão anterior' (-not $night.World -and -not (Test-Path $worldFile))
    Check 'limita histórico a cinco versões' (@(Get-ChildItem $folder -Filter 'anterior-*.bin').Count -eq 5)
    $before=[Convert]::ToBase64String([IO.File]::ReadAllBytes($model))
    Compare-Night 18 99 1
    Check 'empate mantém o modelo e o histórico' ($before -eq [Convert]::ToBase64String([IO.File]::ReadAllBytes($model)) -and $night.Summary -match 'Empate')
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
    [IO.File]::WriteAllBytes($worldFile,$saved)
    Reset-SlimeInstinct
    Check 'esquecimento apaga os modelos junto com a rede' (-not $night.World -and -not (Test-Path $worldFile) -and -not (Test-Path $model))
} finally {
    $night.Stop()
    if (Test-Path $work) { Remove-Item -LiteralPath $work -Recurse -Force }
}
'Noite: tudo certo.'
