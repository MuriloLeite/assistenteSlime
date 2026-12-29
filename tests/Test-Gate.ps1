$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-instinct.cs'))) { $root=$PSScriptRoot }
$files=@('slime-mind.cs','slime-senses.cs','slime-instinct.cs','slime-gate.cs') | ForEach-Object { Join-Path $root $_ }
Add-Type -Path $files
function Check($name,$ok) { if (-not $ok) { throw "FALHA: $name" }; "  ok   $name" }
$day=[datetime]::new(2026,1,1,0,0,0,[DateTimeKind]::Utc)
$gate=[SlimeGate]::new()
[void]$gate.Advance($day)
function Score-Day($head,$count,$net,$old) {
    for ($i=0; $i -lt $count; $i++) { $gate.Score($head,$net,$old) }
    $script:day=$day.AddDays(1)
    [void]$gate.Advance($day)
}
foreach ($i in 1..4) { Score-Day 0 5 0.1 0.2 }
$gate.Score(0,0.1,0.2)
$gate=[SlimeGate]::Parse($gate.Save())
Check 'reinício preserva dia aberto e sequência' ($gate.Streak(0) -eq 4 -and $gate.Pending(0) -eq 1)
[void]$gate.Advance($day.AddDays(4))
$day=$day.AddDays(4)
Check 'dias vazios não contam' ($gate.Streak(0) -eq 5)
Score-Day 0 4 0.1 0.2
Score-Day 0 4 0.1 0.2
Check 'sete dias e 29 exemplos ainda aguardam' (-not $gate.Rules(0))
Score-Day 0 1 0.1 0.2
Check '30 exemplos liberam só a decisão avaliada' ($gate.Rules(0) -and -not $gate.Rules(1))
Check 'sombra registra a margem sem alterar a trava' ($gate.Candidate(0))
Score-Day 0 2 0.4 0.1
Score-Day 0 2 0.4 0.1
$gate=[SlimeGate]::Parse($gate.Save())
Check 'reinício mantém duas derrotas' ($gate.Rules(0) -and $gate.Streak(0) -eq 2)
Check 'recuo em sombra não antecipa o recuo real' (-not $gate.Candidate(0) -and $gate.Rules(0))
Score-Day 0 1 0.2 0.2
Check 'empate quebra sequência' ($gate.Streak(0) -eq 0)
foreach ($i in 1..3) { Score-Day 0 1 0.4 0.1 }
Check 'terceira derrota devolve à 7.0' (-not $gate.Rules(0))
foreach ($i in 1..7) { Score-Day 1 5 0.1 0.2 }
Check 'decisões independentes' ($gate.Rules(1) -and -not $gate.Rules(0))
[void]$gate.Advance($day.AddDays(-1))
Check 'relógio atrasado não repete dias' ($gate.Day -eq $day)
Check 'arquivo inválido é recusado' ($null -eq [SlimeGate]::Parse('lixo'))
$mind=[SlimeMind]::new(42)
$net=[SlimeNet]::new(7)
$policy=[SlimeInstinct]::new($mind,$net,[SlimeGate]::new())
$moment=[SlimeMoment]::new()
$moment.Time=[datetime]::UtcNow.AddSeconds(-1)
$moment.Situation=5
$policy.Observe($moment)
Check 'avaliação ainda sem comando' (-not $mind.Hint)
$moment.Index=7
$moment.Time=[datetime]::UtcNow
$moment.State[41]=.25
$policy.Observe($moment)
$mind.Decide() | Out-Null
$decision=$mind.CurrentDecision
$moment.State[41]=.75
Check 'previsão preserva instante, índice e vetor anterior' ($decision.InputUtc -eq $moment.Time -and
    $decision.InputIndex -eq 7 -and $decision.Input[41] -eq .25 -and -not [double]::IsNaN($decision.Forecast))
$mind.Event('pet',3)
$moment.Time=$moment.Time.AddSeconds(10)
$moment.Situation=2
$policy.Observe($moment)
Check 'previsões reais recebem resultados' ($policy.Gate.Pending(0) -eq 1 -and $policy.Gate.Pending(2) -eq 2 -and $policy.Gate.Pending(3) -eq 2)
$moment.Time=$moment.Time.AddSeconds(70)
$policy.Observe($moment)
Check 'intervalo longo corta previsão' ($policy.Gate.Pending(2) -eq 2)
$gate=[SlimeGate]::new()
[void]$gate.Advance($day)
foreach ($i in 1..7) {
    foreach ($head in 0..3) { foreach ($j in 1..5) { $gate.Score($head,0.1,0.2) } }
    $day=$day.AddDays(1)
    [void]$gate.Advance($day)
}
$policy=[SlimeInstinct]::new($mind,$net,$gate)
$moment.Time=$day
$policy.Observe($moment)
Check 'quatro decisões ativas' ($mind.Hint -and $gate.AnyActive)
Check 'previsão disponível sem aplicação' ($policy.Available(0) -eq 1 -and $policy.Applied(0) -eq 0)
[void]$mind.Hint.Invoke(0); [void]$mind.Hint.Invoke(1)
Check 'duas consultas da mesma cabeça contam uma aplicação' ($policy.Applied(0) -eq 1)
$mind.Sense(10,9,$false,$false,$false,$false,'meet',$false,$false)
Check 'reunião impede fala e ato' (-not $mind.MaySpeak() -and $mind.Decide() -eq 'rest')
$mind.Sense(10,9,$false,$false,$false,$false,'',$false,$true)
Check 'foco impede fala e ato' (-not $mind.MaySpeak() -and $mind.Decide() -eq 'rest')
$mind.Sense(10,9,$false,$false,$false,$false,'',$false,$false)
Check 'situação prevista e presença seguem a rede' ($mind.PredictedSituation -ge 0 -and $mind.Expecting -eq ($mind.Hint.Invoke(37) -lt 0.5))
$mind.Hint=[Func[int,double]]{param($i) if ($i -eq 24) { 0.99 } else { [double]::NaN }}
$mind.T=5000
Check 'risco alto impede fala espontânea' (-not $mind.MaySpeak())
'Trava: tudo certo.'
