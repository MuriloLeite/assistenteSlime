# Testes da mente, sem janela: compila slime-mind.cs, simula dias com semente e confere arquivos e falas.
param([switch]$WithInstinct)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-mind.cs'))) { $root = $PSScriptRoot }   # cópia plana feita por Test-Slime.ps1
$fail = @()
function Check($name, $ok, $detail = '') { if ($ok) { "  ok   $name $detail" } else { "  FALHA $name $detail"; $script:fail += $name } }
Add-Type -AssemblyName System.Windows.Forms
$files=@('slime-mind.cs','slime-senses.cs','slime-instinct.cs','slime-gate.cs','slime-trainer.cs','slime-night.cs','slime-lineage.cs','slime-review.cs','slime-dream.cs') | ForEach-Object { Join-Path $root $_ }
Add-Type -Path $files

function New-TestGate {
    $gate=[SlimeGate]::new()
    $date=[datetime]::UtcNow.Date.AddDays(-7)
    [void]$gate.Advance($date)
    foreach ($day in 1..7) {
        foreach ($i in 1..5) { $gate.Score(0,0.1,0.2) }
        [void]$gate.Advance($date.AddDays($day))
    }
    $gate
}
function Enable-TestInstinct($m) {
    if ($WithInstinct) {
        $policy=[SlimeInstinct]::new($m,[SlimeNet]::new(7),(New-TestGate))
        $moment=[SlimeMoment]::new()
        $moment.Time=[datetime]::UtcNow
        $policy.Observe($moment)
    }
    $m
}

# Simula $hours horas com a mesma ordem de chamadas do app: uma decisão a cada fim de ato ou de pausa.
function Invoke-Day([int]$seed, [int]$hours, [string]$care) {
    $m = Enable-TestInstinct ([SlimeMind]::new($seed))
    $r = @{ mind=$m; rest=0.0; total=0.0; count=@{}; acts=0 }
    $dur = @{ sneeze=1.6 }; foreach ($a in @([SlimeMind]::Acts) + @([SlimeMind]::Gestures)) { $dur[$a.Name] = $a.Dur }
    $careAt = 600.0
    while ($r.total -lt 3600*$hours) {
        $act = $m.Decide()
        if ($act -eq 'rest') { $d = $m.RestSeconds; $r.rest += $d } else { $d = $dur[$act]; $r.count[$act]++; $r.acts++ }
        $r.total += $d
        $m.Step($d, 9 + ($r.total/3600.0) % 9, $false, $false, 0.2)
        if ($r.total -ge $careAt) {
            $careAt += 600
            if ($care -eq 'bem') { $m.Event('pet', 4); $m.MoodDelta(6) }
            if ($care -eq 'mal') { $m.Event('throw', 4); $m.MoodDelta(-8) }
        }
    }
    $r
}

$well = @{ dance=0; acts=0 }; $ill = @{ dance=0; acts=0 }; $restLow = 1.0; $restHigh = 0.0; $top = 0.0; $topName = ''
foreach ($seed in 1..6) {
    foreach ($care in 'bem','mal','neutro') {
        $r = Invoke-Day $seed 8 $care
        $share = $r.rest/$r.total
        $restLow = [math]::Min($restLow, $share); $restHigh = [math]::Max($restHigh, $share)
        foreach ($k in $r.count.Keys) { $f = $r.count[$k]/$r.acts; if ($f -gt $top) { $top = $f; $topName = "$k (semente $seed, $care)" } }
        if ($care -eq 'bem') { $well.dance += [int]$r.count['dance']; $well.acts += $r.acts }
        if ($care -eq 'mal') { $ill.dance += [int]$r.count['dance']; $ill.acts += $r.acts }
    }
}
Check 'repouso entre 60% e 80% do tempo' ($restLow -ge 0.60 -and $restHigh -le 0.80) ('{0:P0} a {1:P0}' -f $restLow, $restHigh)
Check 'nenhum ato acima de 35%' ($top -le 0.35) ('maior {0:P0} {1}' -f $top, $topName)
Check 'bem tratado dança ao menos 2x mais' ($well.dance -ge 2*[math]::Max(1, $ill.dance)) "bem=$($well.dance)/$($well.acts) mal=$($ill.dance)/$($ill.acts)"

$a = Invoke-Day 3 2 'bem'; $b = Invoke-Day 3 2 'bem'
Check 'mesma semente, mesma vida' ($a.mind.Save() -ceq $b.mind.Save())
[Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::new('pt-BR')
$text = $a.mind.Save()
$back = [SlimeMind]::Parse($text)
Check 'salvar e ler é idêntico' ($back -and $back.Save() -ceq $text)
Check 'arquivo corrompido é recusado' ($null -eq [SlimeMind]::Parse('lixo') -and $null -eq [SlimeMind]::Parse($text.Substring(0, 120)) -and $null -eq [SlimeMind]::Parse($text.Replace('mood=', 'mood=x')))

$m = $a.mind
$m.Step(1e7, 3, $true, $true, 0)
Check 'suspensão longa não estoura' ((@($m.X) + $m.S + $m.Mood | Where-Object { [double]::IsNaN($_) -or $_ -lt -1 -or $_ -gt 1 }).Count -eq 0)
$m.Step(20000, 23, $false, $false, 0); $awake = $m.Sleeping; $m.Step(1, 23, $true, $false, 0); $slept = $m.Sleeping; $m.Step(1, 23, $false, $false, 0)
Check 'dorme só ausente e acorda na volta' (-not $awake -and $slept -and -not $m.Sleeping)

$m = [SlimeMind]::new(11)
Check 'fundador mantém o visual' ($null -eq $m.Skin($false) -and $null -eq $m.Skin($true))
$m.L[3] = 0.8; $m.Event('split', 0)
$skin = $m.Skin($true)
Check 'filho tem cor própria e herda lugares' ($skin.Length -eq 4 -and $m.Child.L[3] -eq 0.8 -and ($m.Child.G.B -join ',') -ne ($m.Genome.B -join ','))
$m.Event('join', 0)
Check 'fusão encerra o filho' ($null -eq $m.Child -and $m.Gen -eq 1)

# ---- fase 2: semanas simuladas
function Set-SlimeWillPlan($will, $now) { }
function Test-SlimeAsleep { $q.st -eq 'sleep' }
$o = [SlimeMind]
function Step-Mind($m, [double]$hour, [bool]$typing, [bool]$away, [string]$ctx, [bool]$weekend = $false, [double]$dt = 60) {
    $m.Sense($dt, $hour, $weekend, $typing, $false, $away, $ctx, $false, $false)
    $m.Step($dt, $hour, $away, $false, 0.2)
}

# gestos do dia a dia: quem escolhe é a mente, e o que aprende deles é salvo pelo nome
$m=[SlimeMind]::new(5); $gestures='pensar','ver','tocar','ouvir','provar','cochilar','respirar','espiar','farejar','sacudir','derreter','sol'
$chosen=@{}; $least=99
foreach ($seed in 1..6) {
    $m=[SlimeMind]::new($seed); $own=@{}
    foreach ($i in 1..3000) { Step-Mind $m (9 + ($i % 180)/20.0) $false $false '' $false 30; $m.S=0.25; $a=$m.Decide(); if ($a -in $gestures) { $own[$a]=1; $chosen[$a]=1 } }
    $least=[math]::Min($least, $own.Count)
}
Check 'a mente escolhe os gestos sozinha' ($chosen.Count -ge 10) ($chosen.Keys -join ',')
Check 'todo temperamento faz gestos variados' ($least -ge 6) "$least"
$m=[SlimeMind]::new(5); $busy=0
foreach ($i in 1..600) { Step-Mind $m 10 $false $false 'meet'; if ($m.Decide() -in $gestures) { $busy++ } }
Check 'em reunião quase não gesticula' ($busy -lt 30) "$busy"
$m.Q[24]=0.5; $text=$m.Save()
Check 'gesto é salvo pelo nome, sem mexer nas listas antigas' ($text -match '(?m)^act\.pensar=0\.5,' -and ($text -match '(?m)^q=(.*)$') -and $Matches[1].Split(',').Count -eq 24)
Check 'os pesos antigos continuam com o tamanho antigo (o app anterior ainda lê)' (($text -match '(?m)^w=(.*)$') -and $Matches[1].Split(',').Count -eq 240)
$back=[SlimeMind]::Parse($text + "act.futuro=1,2,3`r`n")
Check 'o que aprendeu do gesto volta, e linha que não conhece é mantida' ($back -and $back.Q[24] -eq 0.5 -and $back.Save() -match '(?m)^act\.futuro=1,2,3')

# cada mente tem o seu jeito, em palavras
$jeitos=@(foreach ($seed in 1..8) { [SlimeMind]::new($seed).Traits() -join ', ' })
Check 'o jeito são até três palavras' (-not ($jeitos | Where-Object { ($_ -split ', ').Count -lt 2 -or ($_ -split ', ').Count -gt 3 }))
Check 'mentes diferentes, jeitos diferentes' (@($jeitos | Sort-Object -Unique).Count -ge 5) ($jeitos -join ' | ')

# A reunião limita a disponibilidade da dança, sem alterar o prêmio social.
$m = [SlimeMind]::new(5)
$dance = 4
foreach ($i in 1..6000) {
    $meet = [math]::Floor($i/50) % 2 -eq 1
    Step-Mind $m 10 $false $false $(if ($meet) {'meet'} else {''})
    if ($m.Decide() -eq 'dance') {
        if (-not $meet) { $m.FinishEffect($false) }
        $m.Event($(if ($meet) {'interrupt'} else {'pet'}), 4)
    }
}
$picked = @{ livre=0; reuniao=0 }; $value = @{}
foreach ($case in 'livre','reuniao') {
    $copy = Enable-TestInstinct ([SlimeMind]::Parse($m.Save())); $copy.Choices[36]=$null; $copy.Choices[37]=$null   # com a rede falsa a dança quase some; aqui só se mede o aprendido por situação
    foreach ($i in 1..600) { Step-Mind $copy 10 $false $false $(if ($case -eq 'reuniao') {'meet'} else {''}); if ($copy.Decide() -eq 'dance') { $picked[$case]++ } }
    $value[$case] = $copy.Observed($dance,$copy.EffectContext).Completion
}
Check 'aprende o que funciona em cada situação' ($value.livre - $value.reuniao -gt 0.3 -and $picked.livre -gt 1.5*$picked.reuniao) ('dançar: conclusão {0:N2}/{1:N2}, escolhas {2}/{3}' -f $value.livre, $value.reuniao, $picked.livre, $picked.reuniao)

# rotina: duas semanas presente 9-12 e 14-18 nos dias úteis, digitando das 9 às 11
$m = [SlimeMind]::new(6)
foreach ($day in 0..13) {
    for ($min = 0; $min -lt 1440; $min++) {
        $h = $min/60.0; $here = $day % 7 -lt 5 -and (($h -ge 9 -and $h -lt 12) -or ($h -ge 14 -and $h -lt 18))
        Step-Mind $m $h ($here -and $h -lt 11) (-not $here) '' ($day % 7 -ge 5)
    }
}
$routine = $m.Save()
Check 'aprende a rotina' ($m.Usual(18) -and -not $m.Usual(6) -and -not $m.Usual(48+18))
Step-Mind $m 10.1 $false $false ''
Check 'fica quieto na hora concentrada' ($m.Concentrated -and -not $m.MaySpeak())
$m.Sleeping = $true; Step-Mind $m 8.8 $false $true ''
Check 'acorda antes de você chegar' (-not $m.Sleeping -and $m.Waking)
$m.Sleeping = $true; $m.Waking = $false; Step-Mind $m 8.8 $false $true '' $true
Check 'no fim de semana continua dormindo' ($m.Sleeping -and -not $m.Waking)
function Observe-Shift($agent,[bool]$away,[bool]$known=$true) {
    foreach ($tick in 1..5) { $agent.Sense(60,9,$false,(-not $away),$false,$away,'',$false,$false,$known,$known) }
    $agent.Sense(0,9.5,$false,$false,$false,$away,'',$false,$false,$known,$known)
}
$shift=[SlimeMind]::new(7)
foreach ($i in 1..6) { Observe-Shift $shift $false }
Observe-Shift $shift $true
Check 'feriado isolado não muda o turno' ($shift.Usual(18) -and -not $shift.ChangedSlot(18))
Observe-Shift $shift $false
$before=$shift.Seen[18]
foreach ($i in 1..7) { Observe-Shift $shift $true $false }
Check 'sensor ausente não produz observações' ($shift.Seen[18] -eq $before -and $shift.Usual(18))
Observe-Shift $shift $true
$shift=[SlimeMind]::Parse($shift.Save())
Observe-Shift $shift $true
Check 'mudança persistente de turno' ($shift.ChangedSlot(18) -and -not $shift.Usual(18))
foreach ($i in 1..3) { Observe-Shift $shift $false }
Check 'retorno ao turno original' ($shift.Usual(18))

# antecipação: depois de reunião vem carinho; depois deixa de vir
$m = [SlimeMind]::new(8)
function Invoke-Meeting($m, [bool]$pet) {
    Step-Mind $m 10 $false $false 'meet'; Step-Mind $m 10 $false $false ''
    $queued = $m.Pending
    Step-Mind $m 10 $false $false ''
    if ($pet) { $m.Event('pet', 4) }
    foreach ($i in 1..15) { Step-Mind $m 10 $false $false '' }
    $queued
}
$first = Invoke-Meeting $m $true
foreach ($i in 1..4) { [void](Invoke-Meeting $m $true) }
Step-Mind $m 10 $false $false 'meet'; Step-Mind $m 10 $false $false ''
$act = $m.Decide()
Check 'antecipa o que costuma vir' ($first -lt 0 -and $m.Firm(0, $o::OPET) -and $act -eq 'wave' -and $m.Why -match 'reunião') "$act, $($m.Why)"
foreach ($i in 1..8) { [void](Invoke-Meeting $m $false) }
Check 'desaprende quando para de acontecer' (-not $m.Firm(0, $o::OPET) -and (Invoke-Meeting $m $false) -lt 0)

# Só a reação à entrega muda a disposição de falar.
$spoken = @{}; $talk = @{}
foreach ($case in 'bem','silencio','arremesso') {
    $m = Enable-TestInstinct ([SlimeMind]::new(9)); $spoken[$case] = 0
    foreach ($i in 1..2880) {
        Step-Mind $m 10 $false $false ''
        if ($m.MaySpeak()) {
            $spoken[$case]++
            $m.DeliveredSpeech("fala$i",$true,-1)
            if ($case -eq 'bem') { [void]$m.ReactToSpeech("fala$i",'pet') }
            elseif ($case -eq 'arremesso') { [void]$m.ReactToSpeech("fala$i",'throw') }
        }
    }
    $talk[$case] = $m.Talk
}
Check 'aprende quando falar' ($talk.bem -gt 0.8 -and $talk.silencio -eq 0.5 -and $talk.arremesso -lt 0.3 -and $spoken.bem -gt $spoken.silencio) "falas em 2 dias: bem=$($spoken.bem) silêncio=$($spoken.silencio) arremesso=$($spoken.arremesso)"
$m=[SlimeMind]::new(9)
Check 'avaliar a fala não consome oportunidade' ($m.MaySpeak() -and $m.Waiting -lt 0 -and $m.Tokens -eq 1 -and $m.SpokeAt -lt 0)
$m.DeliveredSpeech('a',$true,0)
$m.Event('command',4); $m.Event('fruit',4)
Check 'coincidências e identificadores antigos não valem' (-not $m.ReactToSpeech('a','command') -and -not $m.ReactToSpeech('a','fruit') -and -not $m.ReactToSpeech('b','pet') -and $m.Talk -eq .5)
Check 'dispensa explícita só conta uma vez' ($m.ReactToSpeech('a','dismiss') -and -not $m.ReactToSpeech('a','dismiss') -and $m.Talk -lt .5)
$m.DeliveredSpeech('b',$true,1)
$m.DeliveredSpeech('c',$false,-1)
Check 'aviso encerra a janela anterior' (-not $m.ReactToSpeech('b','pet') -and -not $m.ReactToSpeech('c','pet') -and $m.Waiting -lt 0 -and $m.LastJoke -lt 0)
$social=[SlimeMind]::new(9)
$gesture=[SlimeMind+Contact]::Gesture
$invite=[SlimeMind+Contact]::Invitation
$speech=[SlimeMind+Contact]::Speech
Check 'gesto entregue uma única vez' ($social.DeliverContact('g',$gesture) -and -not $social.DeliverContact('g',$gesture))
Check 'reação exige modalidade e ID' (-not $social.ReactToSpeech('g','pet') -and -not $social.ReactToContact('outro',$gesture,'pet') -and $social.ReactToContact('g',$gesture,'pet') -and $social.Talk -eq .5)
Check 'convite recusado impede insistência' ($social.DeliverContact('i',$invite) -and $social.ReactToContact('i',$invite,'refuse') -and -not $social.MaySpeak() -and -not $social.CanContact($gesture))
$social.Step(60,9,$false,$false,0)
$social.DeliveredSpeech('s',$true,-1)
$social.Step(60,9,$false,$false,0)
$social.Step(1,9,$false,$false,0)
Check 'sem resposta não altera preferência' ($social.Talk -eq .5 -and $social.ContactCount($speech,[SlimeMind+Response]::NoResponse) -eq 1 -and -not $social.ReactToSpeech('s','pet'))
$social=[SlimeMind]::Parse($social.Save())
Check 'histórico por modalidade persistente' ($social.ContactCount($gesture,[SlimeMind+Response]::Accepted) -eq 1 -and $social.ContactCount($invite,[SlimeMind+Response]::Refused) -eq 1)
$social.Talk=0
Check 'propensão zero bloqueia fala' (-not $social.MaySpeak())
$social.Talk=.5
foreach ($context in 'meet','video') {
    $social.Sense(1,10,$false,$false,$false,$false,$context,$false,$false)
    Check 'contato bloqueado em reunião ou vídeo' (-not $social.MaySpeak() -and -not $social.CanContact($gesture) -and -not $social.CanContact($invite))
}

$m = [SlimeMind]::new(10)
$fear = @(foreach ($i in 1..50) { $m.X[6] = 0; $m.Event('startle', 4); $m.X[6] })
$bad = @(foreach ($i in 1..3) { $m.X[6] = 0; $m.Event('throw', 4); $m.X[6] })
Check 'habitua ao susto e sensibiliza aos maus-tratos' ($fear[49] -lt 0.3*$fear[0] -and $bad[2] -gt 1.5*$bad[0]) ('susto {0:N2}->{1:N2}, arremesso {2:N2}->{3:N2}' -f $fear[0], $fear[49], $bad[0], $bad[2])

# o castigo de um arremesso é do lugar e do susto; o ato leva pouco
$chose={ param($m) foreach ($i in 1..60) { if ($m.Decide() -ne 'rest') { return $m.LastAct }; $m.Step(2,10,$false,$false,0.2) }; -1 }
$m=[SlimeMind]::new(3); $act=& $chose $m; $before=$m.Value($act); $m.Event('throw',4); $hurt=$m.Value($act)
Check 'um arremesso quase não culpa o que ele fazia' ($hurt -lt $before -and $before-$hurt -le 0.12) ('{0:N2}->{1:N2}' -f $before,$hurt)
$m.Event('pet',4)
Check 'carinho depois do castigo também ensina' ($m.Value($act) -gt $hurt) ('{0:N2}->{1:N2}' -f $hurt,$m.Value($act))
$m=[SlimeMind]::new(3); foreach ($i in 1..10) { [void](& $chose $m); $m.Event('throw',4); $m.Step(70,10,$false,$false,0.2) }
Check 'ser maltratado não faz crescer' ($m.Learned -eq 0) "hábitos $($m.Learned)"
$m=[SlimeMind]::new(3); [void](& $chose $m); $m.Practice('wave')
$i=0..($m.Choices.Count-1) | Where-Object { $m.Choices[$_] -and $m.Choices[$_].Name -eq 'wave' } | Select-Object -First 1
$before=$m.Value($i); $m.Event('pet',4)
Check 'o que o modelo sugeriu recebe o próprio crédito' ($m.LastAct -eq $i -and $m.Value($i) -gt $before) ('{0:N2}->{1:N2}' -f $before,$m.Value($i))

# a dor no corpo, e o que dela muda as escolhas
$m=[SlimeMind]::new(5); $mood=$m.Mood; $m.X[6]=0; $m.Hurt(.5)
Check 'a dor assusta e derruba o humor' ($m.X[6] -gt .15 -and $m.Mood -lt $mood -and $m.Pain -eq .5)
$often={ param($av) $n=0; foreach ($seed in 1..4) { $m=[SlimeMind]::new($seed); if ($av) { $m.Aversion=$av }
    foreach ($i in 1..300) { if ($m.Decide() -eq 'dance') { $n++ }; $m.Step(20,10,$false,$false,0.2) } }; $n }
$free=& $often $null
$av=[Collections.Generic.Dictionary[string,double]]::new(); $av['dance']=.6
$shy=& $often $av
Check 'evita o que machucou, mas ainda tenta' ($shy -lt $free -and $shy -gt 0) "$free->$shy"
$m=[SlimeMind]::new(5); $m.X[5]=.05; [void](& $chose $m); $a=$m.LastAct; $v=$m.Value($a); $m.Event('pet',4); $few=$m.Value($a)-$v
$m=[SlimeMind]::new(5); [void](& $chose $m); $a=$m.LastAct; $m.X[5]=.9; $v=$m.Value($a); $m.Event('pet',4); $lack=$m.Value($a)-$v
Check 'carinho vale mais quando faz falta' ($lack -gt 1.5*$few) ('{0:N2} e {1:N2}' -f $few,$lack)
$m=[SlimeMind]::new(5); foreach ($x in .9,.8,.7,.5,.3,.2,.1,.05) { $m.Understand(3,0,$x) }
$learning=$m.Progress(3,0)
foreach ($i in 1..40) { $m.Understand(3,0,.05) }
Check 'entender rende enquanto melhora, e depois para' ($learning -gt .05 -and $m.Progress(3,0) -lt .02) ('{0:N2} -> {1:N2}' -f $learning,$m.Progress(3,0))
$m=[SlimeMind]::new(5); $m.Overcome=2
Check 'superar um receio conta como crescer' ($m.Learned -eq 2)

$m=[SlimeMind]::new(5); $m.X[5]=.9; $m.X[6]=.8; $m.Event('pet',4)
Check 'carinho acalma e mata a falta de contato' ($m.X[5] -lt .75 -and $m.X[6] -lt .6) ('contato {0:N2}, receio {1:N2}' -f $m.X[5],$m.X[6])
# a dor que passa sozinha não é mérito do que ele estava fazendo
if (-not ('SlimePain' -as [type])) { Add-Type -Path (Join-Path $root 'slime-pain.cs') }
$gain={ param($hurts) $p=[SlimePain]::new(); [void]$p.Hit('chao',40,1,.9,0); $m=[SlimeMind]::new(5); $m.Hurt(.9)
    if (-not $hurts) { $m.Pain=0; $m.PainSharp=0; $m.PainDull=0 }
    $m.BeginMeal(.3); $m.Step(5,10,$false,$false,0.2); if ($hurts) { $m.Pain=$p.Felt(5) }; $m.EndMeal(); $m.LastMeal.Expected-$m.LastMeal.Observed }
$extra=(& $gain $true)-(& $gain $false)
Check 'dor passando sozinha não vira alívio do ato' ([math]::Abs($extra) -lt .1) ('{0:N2}' -f $extra)

# evolução: 6 semanas de 6 h por dia
$life = @{}
foreach ($care in 'pet','throw') {
    $m = Enable-TestInstinct ([SlimeMind]::new(12)); $stages = @($m.Stage)
    foreach ($i in 1..(42*180)) {
        Step-Mind $m (9 + ($i % 180)/20.0) $false $false $(if ($i % 60 -eq 0) {'meet'} else {''}) $false 120
        if ($m.MaySpeak()) {
            $m.DeliveredSpeech("fala$i",$true,-1)
            if ($care -eq 'pet') { [void]$m.ReactToSpeech("fala$i",'pet') }
        }
        if ($m.Decide() -ne 'rest' -and $i % 5 -eq 0) { $m.Event($care, 4); $m.MoodDelta($(if ($care -eq 'pet') {5} else {-5})) }
        if ($m.Stage -ne $stages[-1]) { $stages += $m.Stage }
    }
    $life[$care] = @{ mind=$m; stages=$stages }
}
$m = $life.pet.mind
Check 'evolui por estágios sem regredir' (($life.pet.stages -join ',') -eq '0,1,2,3' -and $m.Learned -ge 5 -and $m.Learned -le 6) "estágios $($life.pet.stages -join ','), hábitos $($m.Learned)"
Check 'temperamento deriva com o vivido' ($m.Temperament - $life.throw.mind.Temperament -gt 0.2) ('{0:N2} x {1:N2}' -f $m.Temperament, $life.throw.mind.Temperament)
$text = $m.Save()
Check 'aprendizado sobrevive a salvar e ler' ([SlimeMind]::Parse($text).Save() -ceq $text)
$genes = $m.Genome.B -join ','; $m.Unlearn()
Check 'esquecer limpa hábitos, não a fase nem o genoma' ($m.Learned -eq 0 -and $m.Stage -eq 3 -and ($m.Genome.B -join ',') -eq $genes)

# vida.txt da fase 1 (formato gravado pela versão anterior)
$old = @'
version=1
seed=797346984
genome=983ABFC2206C996C87BD44384E69B58B
founder=983ABF
gen=2
t=5000
mood=0.4
resp=0.7
s=0.5
x=0,0.1,0.5,0.2,0.3,0.4,0
q=0.6,0,-0.4,0,0,0,0,0,0,0
last=10,-1000000000,-1000000000,-1000000000,-1000000000,-1000000000,-1000000000,-1000000000,-1000000000,-1000000000
count=3,0,0,0,0,0,0,0,0,0
l=0,0,0.7,0,0,0,0,0,0,0,0,0,0,0,0,0
f=0,0,0.2,0,0,0,0,0,0,0,0,0,0,0,0,0
pos=2
pets=4
throws=1
day=2026-12-23
'@
$m = [SlimeMind]::Parse($old)
Check 'vida.txt antigo carrega sem perder nada' ($m -and $m.Q[0] -eq 0.6 -and $m.Q[2] -eq -0.4 -and $m.L[2] -eq 0.7 -and $m.Gen -eq 2 -and $m.Pets -eq 4 -and $m.Mood -eq 0.4 -and $m.Day -eq '2026-12-23' -and $m.Talk -eq 0.5 -and $m.Stage -eq 0)

# ---- camada PowerShell, com o mínimo que slime.ps1 oferece
$env:MASCOTE_TEST = $null; $env:MASCOTE_FORCE = $null
$work = Join-Path ([IO.Path]::GetTempPath()) ('slime-mind-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory $work | Out-Null
try {
    Copy-Item (Join-Path $root 'slime-mind.ps1'), (Join-Path $root 'slime-diary.ps1'), (Join-Path $root 'slime-data.ps1'), (Join-Path $root 'slime-instinct.ps1') $work
    Add-Type 'public static class FX { public static double Clamp(double v,double a,double b) { return v<a?a:(v>b?b:v); } public static void Vis(object bubble, bool visible) {} }'
    . (Join-Path $work 'slime-data.ps1')
    $said = [Collections.ArrayList]::new(); $states = [Collections.ArrayList]::new()
    function Say($t, $f, $p = 0) { if (Test-SlimeSpeech $t $p) { [void]$said.Add($t) } }
    function Set-State($s) { $old = $q.st; $q.st = $s; [void]$states.Add($s); Send-SlimeState $old $s }
    function Fantasy { Set-State 'potion' }
    function Log-Err($w, $e) { throw "$w $e" }
    $q = @{ mood=60.0; hunger=0.0; fr=100000; lastKey=-9999; st='idle'; quiet=$false; pomo=''; commandSpeech=$false; baseHue=0; personality='curioso'; x=500.0; dir=1; left=0; lastInput=100000; ctx=''; fixed=$false; observeTyping=$true; observeWindow=$true; tasks=@() }
    $sw = 1600.0
    . (Join-Path $work 'slime-mind.ps1')
    if ($WithInstinct) {
        [void][IO.Directory]::CreateDirectory($instinctFolder)
        [IO.File]::WriteAllBytes($instinctFile,([SlimeNet]::new(7)).Save())
        $bytes=[IO.File]::ReadAllBytes($instinctFile)
        $id=[Convert]::ToBase64String($bytes,$bytes.Length-32,32)
        Write-SlimeFile $gateFile ($id + "`n" + (New-TestGate).Save())
    }
    Initialize-SlimeMind
    if ($WithInstinct) {
        Write-SlimeMoment $false
        Check 'rede e placar recebidos do disco' ($instinct.Ready -and $instinct.Gate.Rules(0) -and $mind.Hint)
        Save-SlimeInstinct
        Initialize-SlimeInstinct
        Check 'placar persiste após reiniciar' ($instinct.Gate.Rules(0) -and $instinct.Gate.Total(0) -eq 35)
        Write-SlimeMoment $false
    }
    Check 'cria vida.txt e diario.txt' ((Test-Path "$work\vida.txt") -and (Test-Path "$work\diario.txt"))
    foreach ($i in 1..60) { [void](Invoke-SlimeWill) }
    if ($WithInstinct) {
        Check 'instinto no comando e exploração limitada' ($mind.Guided -gt 0 -and $mind.Explored -le $mind.Guided*0.05)
    }
    Check 'vontade usa estados do corpo' (@($states | Where-Object { $_ -notin 'idle','hop','look','wave','kiss','dance','excited','boing','stretch','inflate','yawn','sneeze','potion' -and $_ -notin [SlimeMind]::Gestures.Name }).Count -eq 0 -and $states.Count -eq 60)
    Update-SlimeMind
    Send-SlimeMood -20; $q.mood -= 20; $before = $q.mood; Update-SlimeMind
    Check 'humor segue o que slime.ps1 altera' ([math]::Abs($q.mood - $before) -lt 1) "$before -> $($q.mood)"

    # A rodada de movimentos pode ter entregado um gesto. A nova oportunidade
    # começa com presença observada e sem contato pendente.
    $mind.EndSpeech()
    $mind.Sleeping=$false
    $mind.Sense(1,10,$false,$false,$false,$false,'',$false,$false)
    $mode=''
    $allowed=Test-SlimeSpeech 'a' 0 ([ref]$mode)
    Confirm-SlimeSpeech 'a' $mode -1
    Check 'espontânea: uma, depois silêncio' ($allowed -and -not (Test-SlimeSpeech 'b' 0))
    Check 'aviso sempre passa' (Test-SlimeSpeech 'c' 1)
    Send-SlimeEvent 'poke'
    $allowed=Test-SlimeSpeech 'd' 0 ([ref]$mode)
    Confirm-SlimeSpeech 'd' $mode -1
    Check 'toque: uma reação a cada 20 s' ($allowed -and -not (Test-SlimeSpeech 'e' 0))
    $q.fr += 1300; $q.lastKey = $q.fr
    Check 'nada durante digitação' (-not (Test-SlimeSpeech 'f' 0))

    $q.lastKey = -9999; $q.commandSpeech = $true
    Check 'por que responde' ((Invoke-SlimeMindCommand ' por que ') -and $said.Count -eq 1) "$said"
    Check 'texto da mente' ((Get-SlimeMindText) -match 'IMPULSOS')
    $mind.Event('split',0)   # vida salva de antes, com o filho ainda separado
    Update-SlimeMind
    Check 'fusão no diário' ((Get-SlimeDiaryText) -match 'Voltamos')
    $v = Get-SlimeVitals
    Check 'sinais para o corpo trazem fase e hábitos' ($v.stage -eq 0 -and $v.learned -eq 0)
    $mind = [SlimeMind]::Parse($routine); $mind.Q[4] = 0.6; $mind.Wt[45] = -0.5
    $text = Get-SlimeLearnedText
    Check 'o que aprendeu descreve em português' ($text -match 'dançar: costuma agradar' -and $text -match 'dá errado durante reunião' -and $text -match 'Dias úteis, você costuma estar aqui: 09:00-12:00') "`n$text"
    Check 'mente e o que aprendeu juntos' ((Get-SlimeMindText) -match 'fase: (jovem|adulto|veterano)')
    Check 'esquecer apaga o aprendido' ((Invoke-SlimeMindCommand 'esquecer sim') -and (Get-SlimeLearnedText) -match 'nada firme')
    Check 'esquecer zera rede e placar' (-not $instinct.HasModel -and -not (Test-Path $gateFile) -and -not (Test-Path $instinctFile))
    $momentFolder=Join-Path $work 'momentos-teste'
    function Get-SlimeContext { [SlimeContext]::new() }
    $q.speechDelivery='uma'
    Confirm-SlimeSpeech $q.speechDelivery 'spontaneous' -1
    Write-SlimeMoment $false
    $mind.Step(1,10,$false,$false,0)
    # um ato dos 24 que a rede conhece, para o instante poder registrá-lo: descansado e já gostando de dançar
    foreach ($k in 0..6) { $mind.X[$k]=0 }; foreach ($k in 0..23) { $mind.Q[$k]=-1 }; $mind.Q[4]=1
    [void]$mind.Decide()
    $chosenAct=$mind.LastAct
    # A fala da primeira entrega precede o movimento. A reação física tem seu próprio ID.
    $mindTalk.deliveryDecision=$mind.CurrentDecision.Id
    Send-SlimeEvent 'throw'
    $mind.LastAct=4
    Write-SlimeMoment $false
    Send-SlimeEvent 'command'
    Write-SlimeMoment $false
    $q.speechDelivery='duas'
    Confirm-SlimeSpeech $q.speechDelivery 'spontaneous' -1
    Send-SlimeEvent 'pet'
    Write-SlimeMoment $false
    $savedMoments=[SlimeMoments]::Read((Get-ChildItem $momentFolder -Filter '*.bin')[0].FullName)
    $decision=$savedMoments[0].Decisions[0]
    Check 'recompensa segue o ato original' ($decision.Act -eq $chosenAct -and $decision.Result -eq -0.15 -and
        [double]::IsNaN($savedMoments[1].Reward) -and $savedMoments[1].Act -eq 255)
    Check 'reações persistem separadas' (($savedMoments[0].Flags -band 1) -and ($savedMoments[1].Flags -band 16) -and
        -not ($savedMoments[2].Flags -band 48) -and ($savedMoments[3].Flags -band 1) -and ($savedMoments[4].Flags -band 32))
    # Exercita o caminho real do balão sem abrir o aplicativo.
    $ast=[Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'slime.ps1'),[ref]$null,[ref]$null)
    foreach ($fn in $ast.FindAll({param($node) $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -in 'Say','Speak'},$true)) {
        . ([scriptblock]::Create($fn.Extent.Text))
    }
    $mind=[SlimeMind]::new(7)
    $rnd=[Random]::new(7)
    $mindTalk.touch=-99999; $q.st='idle'; $q.commandSpeech=$false; $q.tone=1; $q.personality='normal'
    $q.speechDuration=1; $q.recentSpeech=@(); $q.quiet=$false; $q.sayUntil=-1
    $cv=@{Visibility='Visible'}; $bt=@{Text=''}; $brain=@{experiment=@{id=3;lado='a';amostra=7}}
    Say 'ocupado' 90 2
    $before=$q.speechDelivery
    Say 'nova' 90 0 -generated
    Check 'balão ocupado preserva a oportunidade e a memória' ($before -eq $q.speechDelivery -and $mind.SpokeAt -lt 0 -and
        $mind.Waiting -lt 0 -and $mind.Tokens -eq 1 -and -not $brain.trial)
    $q.sayUntil=-1
    Say 'nova' 90 0 -generated
    Check 'entrega vincula a amostra e a frase' ($mind.SpeechId -eq $q.speechDelivery -and
        $brain.trial.delivery -eq $q.speechDelivery -and $mind.Tokens -eq 0)
    $before=$q.speechDelivery
    Say $bt.Text 90 1
    Send-SlimeEvent 'pet'
    Check 'mesmo texto com outra entrega encerra a amostra' ($before -ne $q.speechDelivery -and $mind.Talk -eq .5 -and -not $brain.trial)
    $cv.Visibility='Collapsed'
    $before=$q.speechDelivery
    Say 'oculta' 90 1
    Check 'balão escondido não registra entrega' ($before -eq $q.speechDelivery)
    $cv.Visibility='Visible'
    $brain=$null
    Send-SlimeState 'idle' 'startle'; Send-SlimeState 'idle' 'eat'
    [void](Invoke-SlimeMindCommand 'memorias limpar'); [void](Invoke-SlimeMindCommand 'memorias limpar sim')
    Check 'sem a confirmação, a vida fica' ((Test-Path "$work\vida.txt") -or (Test-Path "$work\diario.txt"))
    $q.world=@{ quarto='x'; homeTaste='janela=3' }
    $left='vida.corrompida-1.txt','dor.txt','ouvi.txt'; $left | ForEach-Object { [IO.File]::WriteAllText("$work\$_",'resto') }
    $context=@{ memory=@(@{ text='segredo' }) }
    Check 'memorias limpar agora apaga a vida' (-not (Invoke-SlimeMindCommand 'memorias limpar agora') -and -not (Test-Path "$work\vida.txt") -and -not (Test-Path "$work\diario.txt"))
    Check 'não sobram cópias, registros nem lembranças na memória' (-not @($left | Where-Object { Test-Path "$work\$_" }) -and -not $context.memory)
    Check 'e a vida nova não herda caderno nem gosto' (-not $q.world.quarto -and -not $q.world.homeTaste)
    [IO.File]::WriteAllText("$work\vida.txt", 'quebrado')
    Initialize-SlimeMind
    Check 'corrompido é renomeado e recriado' (@(Get-ChildItem $work -Filter 'vida.corrompida-*').Count -eq 1 -and [SlimeMind]::Parse([IO.File]::ReadAllText("$work\vida.txt")))
    function Open-SlimeText($title,$content) { $script:shown = $content }
    Check 'placar próprio e opiniões separadas' ((Invoke-SlimeMindCommand 'placar instinto') -and $shown -match 'Ações' -and -not (Invoke-SlimeMindCommand 'placar'))
    if ($WithInstinct) {
        [IO.File]::WriteAllBytes($instinctFile,[byte[]]@(1,2,3))
        Initialize-SlimeInstinct
        Check 'rede corrompida devolve o comando à versão 7.0' (-not $mind.Hint -and -not $instinct.HasModel)
    }
}
finally { Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue }

if ($fail.Count) { "$($fail.Count) falha(s): $($fail -join ', ')"; exit 1 }
if (-not $WithInstinct) {
    powershell -STA -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath -WithInstinct
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}
'Mente: tudo certo.'
