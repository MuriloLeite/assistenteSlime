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
$fatigue=$model.Forecast($state,0,5)
Check 'discordância global preservada na consulta dirigida' ($fatigue.Novelty -eq $after -and $fatigue.Spread -ge 0)
Check 'a previsão do canal é a média dos cinco modelos' ($fatigue.Expected -eq $model.Predict($state,0)[5])
$errorBefore=$model.Surprise($unknown)
$typing=$model.Forecast($unknown,10,21)
Check 'a consulta da volta não troca a previsão usada pelo sonho' ($model.Surprise($unknown) -eq $errorBefore -and $typing.Channel -eq 21)
. (Join-Path $root 'slime-brain.ps1')
$brain.ready=$true
$brain.curiosityStudy=$true
$mind=[pscustomobject]@{}
$mind | Add-Member ScriptMethod NoticeNovelty { param($value) }
$q=@{quiet=$false}
function Send-Brain($message) { $brain.measured=$message }
$first=[SlimeMoment]::new()
$first.Act=0
$first.State=$state
$first.Time=[datetime]::new(2026,12,27)
Update-SlimeCuriosity $model $first $true $false
$following=[SlimeMoment]::new()
$following.State[5]=.72
$following.Time=$first.Time.AddSeconds(10)
Update-SlimeCuriosity $model $following $true $false
Check 'o modelo treinado entrega a previsão original e a medida seguinte' ($brain.measured.alvo -eq 'salto' -and
    $brain.measured.observado -eq .72 -and $brain.measured.discordancia -eq $fatigue.Spread -and
    $brain.measured.previsto -eq [math]::Max(0.0,[math]::Min(1.0,$fatigue.Expected)))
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
$model2=[SlimeWorldModel]::new(112)
$set=[SlimeMoment[][]]::new(10)
foreach($d in 0..9){
  $samples=[Collections.Generic.List[SlimeMoment]]::new()
  foreach($run in 0..47){
    $which=$run%2
    $first=[SlimeMoment]::new()
    $first.Time=[datetime]::new(2026,1,1).AddDays($d).AddSeconds($run*30)
    $first.State[0]=if($run%4 -lt 2){1}else{-1}
    $first.State[1]=-1
    $first.Act=$which
    $first.Flags=2
    $second=[SlimeMoment]::new()
    $second.Time=$first.Time.AddSeconds(10)
    $second.State[0]=$first.State[0]
    $second.State[1]=1
    $second.State[2]=if($which -eq 1){1}else{-1}
    $second.Act=1-$which
    $second.Reward=if($which -eq 0){.3}else{.2}
    $end=[SlimeMoment]::new()
    $end.Time=$second.Time.AddSeconds(10)
    $end.Reward=if($which -eq 0){.1}elseif($second.State[0] -gt 0){.95}else{-.8}
    $samples.Add($first);$samples.Add($second);$samples.Add($end)
  }
  $set[$d]=$samples.ToArray()
}
$model2.Train($set,20,[Threading.CancellationToken]::None)
$improved=0
foreach($v in .7,.8,.9,1,-1){
  $case=[double[]]::new(48)
  $case[0]=$v; $case[1]=-1
  $choice=$model2.CompareSequences($case,[int[]]@(0,1))
  $baseline=.3+.6*.1
  $actual=if($choice -eq 0){$baseline}elseif($v -gt 0){.2+.6*.95}else{.2-.6*.8}
  if($actual -lt $baseline){throw 'A rotina piorou'}
  if($actual -gt $baseline){$improved++}
}
Check 'quatro de cinco cenários sintéticos melhoram e nenhum piora' ($improved -eq 4)
$case[0]=1
$prediction=$model2.Predict($case,0)
$secondPrediction=$model2.Predict($case,1)
$before=$model2.Surprise($unknown)
Check 'uma recompensa imediata menor pode preparar um resultado melhor' ($prediction[48] -gt $secondPrediction[48] -and
    $model2.CompareSequences($case,[int[]]@(0,1)) -eq 1)
Check 'comparação não sobrescreve a previsão observada' ($before -eq $model2.Surprise($unknown))
Check 'sem treino ou com discordância alta, retorna ao instinto' ($untrained.CompareSequences($case,[int[]]@(0,1)) -eq -1 -and
    $model2.Curiosity($dense,0) -gt .10 -and $model2.CompareSequences($dense,[int[]]@(0,1)) -eq -1)
$agent=[SlimeMind]::new(12)
foreach($i in 2..($agent.Choices.Length-1)){$agent.Choices[$i]=$null}
$agent.Hint=[Func[int,double]]{param($k) if($k -eq 0){1.0}else{-1.0}}
$agent.SceneLeft=2
$model2.PrepareSequence($agent,$case)
Check 'simulação sem ações reais nem recompensas' ($agent.LastAct -eq -1 -and $agent.Count[0] -eq 0 -and $agent.Count[1] -eq 0 -and $agent.LastRewardAct -eq -1)
Check 'só a primeira ação escolhida é executada' ($agent.Decide() -eq 'look' -and $agent.Count[0] -eq 0 -and $agent.Why -match 'sequência')
Check 'a próxima decisão reavalia e mantém a pausa' ($agent.Decide() -eq 'rest' -and $agent.Decide() -eq 'hop' -and $agent.Why -notmatch 'sequência')
$agent.LastWasAct=$false; $agent.SceneLeft=2
$model2.PrepareSequence($agent,$case)
$agent.Focus=$true
Check 'mudança de contexto invalida a escolha' ($agent.Decide() -eq 'rest' -and $agent.Count[1] -eq 1)
$agent.Focus=$false
$model2.PrepareSequence($agent,$case)
$agent.T+=3
Check 'previsão antiga expira' ($agent.Decide() -eq 'hop' -and $agent.Why -notmatch 'sequência')
'Sonho: tudo certo.'
