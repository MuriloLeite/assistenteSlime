$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-gate.cs'))) { $root=$PSScriptRoot }
$files=@('slime-mind.cs','slime-senses.cs','slime-instinct.cs','slime-gate.cs','slime-review.cs') | ForEach-Object { Join-Path $root $_ }
Add-Type -Path $files
function Check($name,$ok) { if (-not $ok) { throw "FALHA: $name" }; "  ok   $name" }
$start=[datetime]::new(2026,12,25,0,0,0,[DateTimeKind]::Utc)
$review=[SlimeReview]::new($start)
$gate=[SlimeGate]::new()
$review.Attach($gate)
$review.Observe($start,$false)
$review.Observe($start.AddDays(2),$true)
[void]$gate.Advance($start.AddDays(2))
$gate.Score(0,0.2,0.5)
$gate.Score(0,0.4,0.3)
$report=$review.Markdown()
Check 'dia sem rede, ausente e dia com exemplos' ($report -match 'Sem rede' -and $report -match 'Sem registro' -and $report.Contains('2 / +0,1000'))
$review=[SlimeReview]::Parse($review.Save())
$review.Attach($gate)
$gate.Score(0,0.3,0.6)
Check 'reinício no mesmo dia preserva os exemplos' ($review.Markdown().Contains('3 / +0,1667'))
$review.Observe($start.AddDays(21),$true)
Check '21 dias limitados e fim em janeiro' ($review.Markdown() -match '14/01/2027' -and $review.Markdown() -notmatch '15/01/2027')
Check 'não confunde dias sem uso com vitória' ($review.Markdown() -match '2 de 21')
Check 'arquivo inválido recusado' ($null -eq [SlimeReview]::Parse('lixo'))
$idle=[SlimeReview]::new($start)
$idle.Observe($start,$true)
$g=[SlimeGate]::new()
[void]$g.Advance($start)
$idle.Attach($g)
foreach ($i in 1..3) { $g.Score(1,.8,.2) }
Check 'erros recorrentes geram uma pergunta de fala' ($idle.ReviewIdle($start) -match 'fala')
$idle.GoalAborted(); $idle.GoalAborted()
Check 'a revisão não troca de pergunta no mesmo dia' ($idle.ReviewIdle($start) -match 'fala')
$idle=[SlimeReview]::Parse($idle.Save())
Check 'pergunta preservada no reinício' ($idle.Markdown() -match 'reação à fala' -and $idle.ReviewIdle($start) -match 'fala')
Check 'nova revisão investiga metas abortadas' ($idle.ReviewIdle($start.AddDays(1)) -match 'projetos')
$loop=[SlimeReview]::new($start)
$loop.Observe($start,$false)
foreach ($n in 1..2) { $loop.ObserveEffect(1,0,-.1) }
$loop.ObserveEffect(1,1,-.1)
Check 'uma mudança de contexto quebra o ciclo' (-not $loop.ReviewIdle($start))
$loop.ObserveEffect(1,1,-.1)
$loop.ObserveEffect(1,1,0)
Check 'repetições sem alívio geram hipótese' ($loop.ReviewIdle($start) -match 'pausa')
$review=[SlimeReview]::new($start)
foreach ($i in 0..41) { $review.Observe($start.AddDays($i),$true) }
Check 'último dia parcial não encerra a avaliação' (-not $review.Stalled)
$review.Observe($start.AddDays(42),$true)
Check 'seis semanas sem conquista exigem aviso' ($review.Stalled -and [SlimeReview]::Parse($review.Save()).Stalled)
# Mesmo relógio e previsões. Só a segunda mente registra comparações.
$control=[SlimeMind]::new(57)
$watched=[SlimeMind]::new(57)
$session=[SlimeReview]::new($start)
$session.Watch($watched)
$forecast=[Func[int,double]]{param($index) if ($index -eq 1) { 1.0 } else { -1.0 }}
$plainTicks=0L
$reviewTicks=0L
$clock=[Diagnostics.Stopwatch]::StartNew()
foreach ($i in 1..10000) {
    $hour=$start.AddSeconds($i*10).TimeOfDay.TotalHours
    $hint=if ($i%7 -lt 4) { $forecast } else { $null }
    foreach ($agent in $control,$watched) {
        $agent.Hint=$hint
        $agent.Sense(10,$hour,$false,$false,$false,$false,'chat',$false,$false)
        $agent.Step(10,$hour,$false,$false,0.2)
    }
    $before=$clock.ElapsedTicks
    $a=$control.Decide()
    $between=$clock.ElapsedTicks
    $b=$watched.Decide()
    $after=$clock.ElapsedTicks
    $plainTicks+=$between-$before
    $reviewTicks+=$after-$between
    if ($a -cne $b -or $control.LastAct -ne $watched.LastAct -or $control.Target -ne $watched.Target -or
        $control.RestSeconds -ne $watched.RestSeconds -or $control.Why -cne $watched.Why) {
        throw "Divergencia no passo $i"
    }
    if ($b -ne 'rest') { $session.Dispatch($true) }
}
Check '10 mil escolhas e estado final iguais' ($session.Opportunities -eq 10000 -and $control.Save() -ceq $watched.Save())
Check 'pausas e execuções' ($session.Pauses -gt 0 -and $session.Choices -eq $session.Executions -and
    $session.Pauses+$session.Blocked+$session.Choices -eq 10000)
Check 'efeito da previsão' ($session.Decisive -gt 0 -and $session.Decisive -lt $session.Compared)
$session.Block()
Check 'bloqueio externo' ($session.Opportunities -eq 10001 -and $session.Blocked -eq 1)
"Comparadas=$($session.Compared) decisivas=$($session.Decisive) pausas=$($session.Pauses) execucoes=$($session.Executions) ms=$($clock.ElapsedMilliseconds)"
$toMs=1000.0/[Diagnostics.Stopwatch]::Frequency
"Decide em 10 mil chamadas (ms): controle=$([math]::Round($plainTicks*$toMs,2)) observado=$([math]::Round($reviewTicks*$toMs,2))"
'Registro: tudo certo.'
