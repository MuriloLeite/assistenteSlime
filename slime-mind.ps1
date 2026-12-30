# Mente do Slime. Contrato com slime.ps1: estas funções são os únicos ganchos.
# A lógica pura está em slime-mind.cs; aqui ficam os estados do corpo, as falas, os arquivos e as janelas.
$mindFile = Join-Path $PSScriptRoot 'vida.txt'
$diaryFile = Join-Path $PSScriptRoot 'diario.txt'
$mind = $null
$mindDelta = 0.0          # mudanças de humor feitas por slime.ps1 desde a última batida
$mindAct = ''             # último ato posto em cena pela mente
$mindDecision=0L
$mindSkins = @{}
$mindStage = -1
$mindClock = [Diagnostics.Stopwatch]::StartNew()
$mindAt = 0.0; $mindSaved = 0.0
$mindFree = [bool]($env:MASCOTE_TEST -or $env:MASCOTE_FORCE)
$mindTalk = @{ touch=-99999 }
$senses = [SlimeSenses]::new()
$momentFolder = Join-Path $PSScriptRoot 'cerebro\dados\momentos'
$copyFolder = Join-Path $PSScriptRoot 'cerebro\dados\copias'
$momentAt = 0.0; $momentEvent = $false; $momentSpoke = $false; $thinDay = ''
$previousSample=$null
$samplesInWindow=0
$momentReaction = 0; $speechBoundary = $false
. (Join-Path $PSScriptRoot 'slime-diary.ps1')
. (Join-Path $PSScriptRoot 'slime-instinct.ps1')

function New-SlimeMind {
    $m = [SlimeMind]::new([Environment]::TickCount)
    $m.MoodDelta(($q.mood - 50) - 50*$m.Mood)
    $m
}
# ---- dor: o que bate dói, ensina e passa; dor.txt guarda os números para calibrar
$slimePainFile=Join-Path $PSScriptRoot 'dor.txt'; $slimePain=$null
$slimePainState=Join-Path $PSScriptRoot 'dor-estado.txt'; $slimePainSaved=0.0
function Note-SlimeImpact([string]$origin, [double]$value) {
    if (-not $slimePain) { return }
    $now=[datetime]::Now.Ticks/1e7
    $ready=1.0; $cap=1.0
    if ($q.drag) { $ready=.5; $cap=.3 }   # ainda na mão
    elseif (-not $q.hurled -and $origin -in 'chao','parede','teto') { $ready=.4 }   # o movimento foi dele
    $others=$q.drag -or $q.hurled -or $origin -in 'cutucao','sacudida','outro'
    $e=[SlimePain]::Force($origin,$value)
    # em reunião, vídeo ou fora da tela não é hora de aprender dor
    $p=0.0
    if ($q.ctx -notin 'meet','video' -and -not ($cv -and $cv.Visibility -eq 'Collapsed')) { $p=$slimePain.Hit($origin,$value,$ready,$cap,$now,[bool]$others,([string]$q.hurled -eq 'outro')) }
    try {
        [IO.File]::AppendAllText($slimePainFile, (("{0:dd/MM HH:mm:ss}`t{1}`t{2:0.0}`t{3:0.00}`t{4:0.00}`t{5:0.00}`r`n") -f [datetime]::Now,$origin,$value,$e,$p,$slimePain.Felt($now)))
        if ([IO.FileInfo]::new($slimePainFile).Length -gt 200000) { [IO.File]::WriteAllLines($slimePainFile, @([IO.File]::ReadAllLines($slimePainFile) | Select-Object -Last 1000)) }
    } catch {}
    if ($p -le 0) { return }
    if ($mind) { $mind.Hurt($p) }
    $q.painPeak=[math]::Max([double]$q.painPeak,$p)
    if ($maxX -gt $minX) { $slimePain.Mark('regiao:'+(Get-SlimeRegion),$p) }
    if ($p -ge .3 -and (Get-Command Add-SlimeEpisode -ErrorAction SilentlyContinue)) {
        $text=@{ chao='caí no chão e doeu'; parede='bati na parede e doeu'; teto='bati no teto e doeu'; sacudida='me sacudiram e doeu'; cutucao='me cutucaram e doeu'; outro='a trombada com o outro doeu' }[$origin]
        Add-SlimeEpisode $text ([int](100*$p))
    }
}
function Get-SlimeRegion { @('esquerda','meio','direita')[[int][math]::Max(0,[math]::Min(2,[math]::Floor(3*($q.x-$minX)/($maxX-$minX))))] }

# Uma vez por segundo: a dor passa, o que deu certo desaprende e perto de onde doeu volta o receio.
function Update-SlimePain {
    if (-not $slimePain -or -not $mind) { return }
    $now=[datetime]::Now.Ticks/1e7
    $slimePain.Rest=$(if ($q.st -in 'idle','sleep','nest') { 60 } elseif ($q.st -in 'hop','boing','dance') { 150 } else { 90 })
    $slimePain.Settle($now)
    $q.pain=$slimePain.Felt($now)
    $mind.Pain=$q.pain; $mind.PainSharp=$slimePain.Sharp; $mind.PainDull=$slimePain.Dull; $mind.PainTau=$slimePain.Rest; $mind.Aversion=$slimePain.Aversion; $mind.Overcome=$slimePain.Overcome
    if ($cv.Visibility -ne 'Collapsed') {
        $fear=0.0
        if ([math]::Abs($q.pmx-$q.x) -lt 120) { $fear+=$slimePain.Near('mao',$now) }
        if ((Get-Command Get-SlimeOtherBody -ErrorAction SilentlyContinue) -and (Get-SlimeOtherBody)) { $fear+=$slimePain.Near('outro',$now) }
        if ($maxX -gt $minX) { $fear+=$slimePain.Near('regiao:'+(Get-SlimeRegion),$now) }
        if ($fear) { $mind.Echo($fear) }
    }
    if (($now - $script:slimePainSaved) -ge 60) { $script:slimePainSaved=$now; try { Write-SlimeFile $slimePainState $slimePain.Save() } catch { Log-Err 'dor' $_ } }
}

function Reset-SlimePain {
    if ($slimePain) { [IO.File]::Delete($slimePainState); $script:slimePain=[SlimePain]::new() }
}
function Initialize-SlimeMind {
    try {   # sem a dor, a mente carrega do mesmo jeito
        if (-not ('SlimePain' -as [type])) { Add-Type -Path (Join-Path $PSScriptRoot 'slime-pain.cs') }
        $script:slimePain=[SlimePain]::Load($(if ([IO.File]::Exists($slimePainState)) { [IO.File]::ReadAllText($slimePainState) }))
    } catch { $script:slimePain=$null }
    try {
        if (-not ('SlimeMind' -as [type])) {
            $files = @('slime-mind.cs','slime-senses.cs','slime-instinct.cs','slime-gate.cs','slime-trainer.cs','slime-night.cs','slime-lineage.cs','slime-review.cs','slime-dream.cs') | ForEach-Object { Join-Path $PSScriptRoot $_ }
            Add-Type -Path $files
        }
        if ([IO.File]::Exists($mindFile)) {
            $script:mind = [SlimeMind]::Parse([IO.File]::ReadAllText($mindFile))
            $away = ([DateTime]::Now - [IO.File]::GetLastWriteTime($mindFile)).TotalSeconds
            if (-not $mind) {
                Move-Item -LiteralPath $mindFile -Destination (Join-Path $PSScriptRoot ('vida.corrompida-' + [DateTime]::Now.ToString('yyyyMMddHHmmss') + '.txt')) -Force
                $script:mind = Restore-SlimeCopy $mindFile $copyFolder { param($text) [SlimeMind]::Parse($text) }
                if ($mind) { Add-SlimeDiary 'Meu arquivo estragou. Voltei de uma cópia.' }
            }
            if ($mind) {
                # o tempo com o app fechado conta como sono
                $mind.Step($away, [DateTime]::Now.TimeOfDay.TotalHours, $true, $true, $q.hunger/100.0)
                $mind.Sleeping = $false
                Copy-SlimeDaily $mindFile $copyFolder
            }
        }
        if (-not $mind) { $script:mind = New-SlimeMind; if ($env:MASCOTE_PERFIL) { $mind.Diverge() }; Add-SlimeDiary 'Primeiro dia registrado.'; Save-SlimeMind }
        if ($q.refuge -and -not $mind.Child) {
            if ($q.routine) { $q.routine.DiscardTrial() }
            $q.refuge.JoinFamily()
        }
        $q.mood = [FX]::Clamp(50 + 50*$mind.Mood, 0, 100)
        $script:mindStage = $mind.Stage
        Initialize-SlimeInstinct
    } catch { $script:mind = $null; Log-Err 'Initialize-SlimeMind' $_ }   # sem mente, slime.ps1 volta ao sorteio
}
function Save-SlimeMind {
    if (-not $mind) { return }
    if ($night) { $night.SaveFamily() }
    if ($slimePain) { Write-SlimeFile $slimePainState $slimePain.Save() }
    Write-SlimeFile $mindFile $mind.Save()
    Copy-SlimeDaily $mindFile $copyFolder
    Save-SlimeInstinct
    $script:mindSaved = $mindClock.Elapsed.TotalSeconds
}

# ---- falas: aviso e comando passam; o resto só sai se foi o modelo que escreveu
function Test-SlimeSpeakable([int]$priority, [bool]$generated) { $generated -or $priority -ge 1 }
function Test-SlimeSpeech([string]$text, [int]$priority, [ref]$mode) {
    if ($mode) { $mode.Value='other' }
    if ($mindFree -or $priority -ge 1 -or $q.commandSpeech) { return $true }
    if ($q.quiet) { return $false }
    if ($q.fr - $mindTalk.touch -lt 150 -or $q.st -in 'drag','pet','flinch','eat','giggle','toy','blend') {
        if ($q.fr - $mindTalk.react -lt 3600 -and $null -ne $mindTalk.react) { return $false }
        if ($mode) { $mode.Value='touch' }
        return $true
    }
    if ($q.st -in 'type','focus' -or $q.fr - $q.lastKey -lt 300) { return $false }
    if ($null -ne $q.fuel -and $q.fuel -lt 0.25 -and $rnd.Next(3)) { return $false }   # pouca energia: fala menos
    if (-not $mind) { return $true }
    $before = $mind.Hesitations
    $allowed = $mind.MaySpeak()
    if ($mind.Hesitations -gt $before) {
        $q.hesitateUntil = $q.fr + 24
        Add-SlimeDiary 'Quis falar, mas achei que podia atrapalhar.'
        if ($brain.channel) {
            Send-Brain @{tipo='reacao';id='hesitacao';como='calei';motivo='A chance de atrapalhar ultrapassou o limite.'}
        }
    }
    if ($allowed -and $mode) { $mode.Value='spontaneous' }
    $allowed
}

function Stop-SlimeSpeechReaction {
    if ($mind) { $mind.EndSpeech() }
    if ($brain) { $brain.trial=$null }
}

function Confirm-SlimeGesture([string]$id) {
    if (-not $mind -or -not $id) { return }
    if ($mind.DeliverContact($id,[SlimeMind+Contact]::Gesture)) {
        $q.contactDelivery=$id
        $mindTalk.deliveryDecision=[long]$mind.CurrentDecision.Id
        if ($brain) { $brain.trial=$null }
    }
}

function Confirm-SlimeSpeech([string]$id, [string]$mode, [int]$joke) {
    if ($momentSpoke -or $momentReaction) { Write-SlimeMoment $false }
    $script:momentSpoke=$mode -eq 'spontaneous'
    $script:speechBoundary=-not $momentSpoke
    $script:momentEvent=$true
    if ($mode -eq 'touch') { $mindTalk.react=$q.fr }
    if ($mind) {
        $mindTalk.deliveryDecision=[long]$mind.CurrentDecision.Id
        $q.contactDelivery=$null
        if ($mode -eq 'invitation') {
            [void]$mind.DeliverContact($id,[SlimeMind+Contact]::Invitation)
            $q.contactDelivery=$id
        } else { $mind.DeliveredSpeech($id,$momentSpoke,$joke) }
    }
    if ($brain) { $brain.trial=$null }
}

function Send-SlimeState([string]$old, [string]$new) {
    if ($slimePain -and $mind -and $old -ne 'drag' -and ($mind.Choices | Where-Object { $_ -and $_.Name -eq $new })) { $slimePain.Did($new,[datetime]::Now.Ticks/1e7) }
    if ($mind -and $mind.ObservingEffect -and $old -eq $mindAct) {
        if ($old -eq 'inflate' -and $new -eq 'float') { $script:mindAct='float' }
        else {
            $ended=($new -eq 'idle' -and $old -in 'boing','morph','flutter','movement') -or
                ($old -eq 'float' -and $new -eq 'fall')
            $mind.FinishEffectFor($mindDecision,(-not $ended))
        }
    }
    if ($new -eq 'eat') { Send-SlimeEvent 'fruit' }
    elseif ($new -eq 'startle') { Send-SlimeEvent 'startle' }
    elseif ($new -in 'type','focus' -and $mindAct -and $old -eq $mindAct) { Send-SlimeEvent 'interrupt' }
    if ($new -eq 'flinch' -and $old -ne 'flinch') { Send-SlimeEvent 'flinch' }
    if ($new -in 'drag','pet','flinch' -and $context) { Stop-SlimePlan }   # mexeram nele: esquece o que ia fazer
    if ($new -in 'drag','flinch' -and $context) { $context.doing=$null }   # o que vier agora foi feito com ele, não por ele
    if ($new -in 'drag','pet','flinch') { $mindTalk.touch = $q.fr; $senses.Mark('touch') }
    elseif ($new -eq 'sleep') { $script:adjustBeforeSleep = $true; try { Save-SlimeMind } catch { Log-Err 'Save-SlimeMind' $_ } }
}
function Send-SlimeMood([double]$delta) { $script:mindDelta += $delta }
function Sync-SlimeMood {
    if ($mindDelta) { $mind.MoodDelta($mindDelta); $script:mindDelta = 0.0 }
}

function Send-SlimeEvent([string]$kind) {
    if ($kind -in 'pet','gentle' -and $slimePain) { $slimePain.Touch([datetime]::Now.Ticks/1e7) }
    if (-not $mind) { return }
    if ($night -and $night.Running -and $kind -in 'pet','gentle','poke','throw','fruit','command') {
        $night.Wake()
        if ($life) { $life.Dream=$null }
        $mind.Sleeping=$false
        if ($q.st -eq 'sleep') { Set-State 'wake' }
    }
    $decisionId=$mind.CurrentDecision.Id
    $related=$mind.ReactToSpeech([string]$q.speechDelivery,$kind)
    if (-not $related -and $q.contactDelivery) {
        $related=$mind.ReactToContact([string]$q.contactDelivery,$mind.LastContact,$kind)
        if ($related) { $q.contactDelivery=$null }
    }
    if ($related) { $decisionId=$mindTalk.deliveryDecision }
    if ($related -and $brain.trial -and $brain.trial.delivery -ceq $q.speechDelivery) {
        $trial = $brain.trial
        $brain.trial = $null
        if ($trial.until -ge [DateTime]::Now) {
            $brain.experiment = $null
            Send-Brain @{tipo='experimento';acao='reacao';id=$trial.id;lado=$trial.lado;amostra=$trial.amostra;
                curioso=$trial.curious;positivo=($kind -in 'pet','poke','gentle')}
        }
    }
    if ($related -and $mind.LastContact -eq [SlimeMind+Contact]::Speech) {
        if ($momentSpoke) { Write-SlimeMoment $false }
        $script:momentReaction = if ($kind -in 'throw','dismiss') { [SlimeMoment]::Disturbed } else { [SlimeMoment]::Welcomed }
        $script:momentEvent = $true
    }
    if ($kind -in 'pet','poke','throw','gentle') { $mindTalk.touch = $q.fr }
    $mark = @{ pet='pet'; gentle='pet'; throw='throw'; fruit='fruit'; command='command' }[$kind]
    if ($mark) { $senses.Mark($mark); $script:momentEvent = $true }
    $had = $null -ne $mind.Child
    if ($kind -eq 'join' -and $had) {
        if ($q.routine) { $q.routine.MergeMeals() }
        if ($q.refuge) { $q.refuge.JoinFamily() }
        $family=$night.Family
        $winner=$night.EndFamily([DateTime]::UtcNow)
        $mind.Join($winner,[int]$family.Days,[string]$family.Report)
        if ($winner) { Update-SlimeNight 0 $false }
    } else {
        $mind.EventFor([long]$decisionId,$kind, [int][math]::Floor(16.0*$q.x/[math]::Max(1.0, $sw)))
    }
    if ($kind -in 'split','join' -and $had -ne ($null -ne $mind.Child)) {
        if ($kind -eq 'split') {
            if ($q.refuge) { $q.refuge.SplitFamily($mind.Gen+1) }
            $night.BeginFamily(($mind.Gen+1),[DateTime]::UtcNow,$instinct.CopyModel())
        }
        if ($brain.channel) { Send-Brain @{tipo='linhagem';acao=$kind;geracao=($mind.Gen+[int]($kind -eq 'split'))} }
        if ($brain) { $brain.familyTalk=$null; $brain.familyFacts=$null; $brain.familyOpinions=$null }
        if ($q.worldWindow) { Refresh-World }
        $mindSkins.Clear()
        Add-SlimeDiary $(if ($kind -eq 'split') { 'Me dividi.' } else { 'Voltamos a ser um.' })
        Save-SlimeMind
    }
}

# $true quando a mente já escolheu o próximo estado
function Invoke-SlimeWill {
    if ($context.plan.Count) { Set-State 'idle'; return $true }   # no meio de uma sequência dele: Step-SlimePlan segue
    if (-not $mind) { return $false }
    Sync-SlimeMood
    if ($mind.Sleeping) { $script:mindAct = 'sleep'; Set-State 'yawn'; return $true }
    $mind.PhysicalHops=[bool]$q.routine
    if ($q.keySeen -or $mind.Typing -or $q.ctx -in 'meet','video') {
        if ($review) { $review.Block() }
        $mind.ClearSequence()
        Set-State 'idle'; $q.left=360
        return $true
    }
    if (-not $night.World -or $night.Running -or $q.quiet -or $q.dormindo -or
        $cv.Visibility -eq 'Collapsed' -or $q.drag) { $mind.ClearSequence() }
    $mind.RequireDispatch=$true
    $mind.RoomOpportunity=0
    if ($q.quarto -and $q.hunger -lt 50 -and $q.sleepy -lt 60 -and -not $q.quiet -and -not $q.drag) {
        $mind.RoomOpportunity=$q.quarto.RecallGain()
    }
    $act = $mind.Decide()
    $dispatchId=[long]$mind.CurrentDecision.Id
    if ($act -eq 'rest') {
        Set-State 'idle'; $q.left = [int](60*$mind.RestSeconds)
        return $true
    }
    if ($act -eq 'movement') {
        $started=Start-SlimeMovement $mind.LastAct
        if ($started) { $script:mindDecision=$dispatchId }
        [void]$mind.DispatchDecision($dispatchId,[bool]$started)
        if ($review) { $review.Dispatch([bool]$started) }
        if (-not $started) { $mind.CancelEffect(); Set-State 'idle' }
        return $true
    }
    if ($act -eq 'fantasy') {
        Fantasy
        [void]$mind.DispatchDecision($dispatchId,$q.st -ne 'idle')
        if ($review) { $review.Dispatch($q.st -ne 'idle') }
        $script:mindAct = $q.st
        $script:mindDecision=$dispatchId
        return $true
    }
    if ($act -in 'casa','explorar') {
        Set-SlimeWillPlan $act ([datetime]::Now)
        [void]$mind.DispatchDecision($dispatchId,$context.plan.Count -gt 0)
        if ($review) { $review.Dispatch($context.plan.Count -gt 0) }
        if (-not $context.plan.Count) { $mind.CancelEffect() }
        Set-State 'idle'; return $true
    }
    if ($act -in 'wave','kiss' -and ($q.quiet -or $q.dormindo -or $cv.Visibility -eq 'Collapsed' -or
        -not $mind.CanContact([SlimeMind+Contact]::Gesture))) {
        [void]$mind.DispatchDecision($dispatchId,$false)
        $mind.CancelEffect()
        if ($review) { $review.Block() }
        Set-State 'idle'
        return $true
    }
    Set-State $act
    if ($act -in 'wave','kiss' -and $q.st -eq $act) { Confirm-SlimeGesture ([guid]::NewGuid().ToString('N')) }
    $script:mindAct = $q.st
    $script:mindDecision=$dispatchId
    $started=$q.st -eq $act
    if ($started -and (Get-Command Start-SlimeMindAct -ErrorAction SilentlyContinue)) { Start-SlimeMindAct $act ([datetime]::Now) }
    if ($act -eq 'hop') {
        $q.dir = if ((($mind.Target + 0.5)*$sw/16.0) -ge $q.x) { 1 } else { -1 }
        if ($mind.PhysicalHops -and -not (Start-SlimeTrip)) { $started=$false; $mind.CancelEffect(); Set-State 'idle' }
    }
    [void]$mind.DispatchDecision($dispatchId,$started)
    if ($review) { $review.Dispatch($started) }
    $true
}

# 1 vez por segundo
function Update-SlimeMind {
    if (-not $mind) { return }
    $now = $mindClock.Elapsed.TotalSeconds
    $dt = $now - $mindAt; $script:mindAt = $now
    $gap = $dt -gt 120   # computador suspenso
    Sync-SlimeMood
    Update-SlimePain
    $today = [DateTime]::Now
    $mind.CharacterDay($today)
    # relógio próprio: escondido os quadros param e "digitando" ficaria congelado
    $senses.Tick($dt, [bool]$q.keySeen, [string]$q.ctx); $q.keySeen = $false
    $away = $senses.IdleSeconds -ge 300
    $onPower = [Windows.Forms.SystemInformation]::PowerStatus.PowerLineStatus -eq 'Online'
    Update-SlimeNight $senses.IdleSeconds ($onPower -and -not $gap)
    if ($night -and -not $away -and $today.Hour -ge 5 -and $today.Hour -lt 12 -and $night.TakeUneasy()) { $mind.UneasyMorning() }
    if (-not $gap) {
        $mind.Sense($dt, $today.TimeOfDay.TotalHours, ($today.DayOfWeek -in 'Saturday','Sunday'),
            ($q.observeTyping -and $senses.Typing), ($senses.IdleSeconds -gt 60), $away, $q.ctx, $q.quiet, $false,
            $senses.IdleKnown, [bool]$q.observeTyping)
    }
    $rate=1.0
    if ($q.refuge -and $q.st -eq 'sleep') {
        $q.refuge.Tick($dt)
        if (-not $gap) { $rate=$q.refuge.RecoveryRate }
    }
    if ($gap) { $mind.CutExperience() }
    $mind.Step($dt, [DateTime]::Now.TimeOfDay.TotalHours, ($away -or $gap), ($gap -or (Test-SlimeAsleep)), $q.hunger/100.0, $rate)
    $q.mood = [FX]::Clamp(50 + 50*$mind.Mood, 0, 100)
    # quem salvou uma divisão antiga volta a ser um
    if ($mind.Child) { Send-SlimeEvent 'join' }
    if ($mind.Waking) { $mind.Waking = $false; if ($q.st -eq 'sleep') { Set-State 'wake' } }
    # algo previsto: encurta a pausa para agir já
    if ($mind.Pending -ge 0 -and $q.st -eq 'idle' -and -not $q.quiet -and -not $q.fixed) { $q.left = 0 }
    if ($mind.Stage -ne $mindStage) {
        if ($mindStage -ge 0) { Add-SlimeDiary ('Agora sou ' + [SlimeMind]::Stages[$mind.Stage] + '.'); Save-SlimeMind }
        $script:mindStage = $mind.Stage
    }
    Update-SlimeDiaryDay
    if ($gap) { Stop-SlimeSpeechReaction }
    if ($momentEvent -or $now - $momentAt -ge 10) { Write-SlimeMoment $gap; $script:momentAt = $now }
    $mind.ClearSequence()
    if ($night.World -and -not $night.Running -and $q.st -eq 'idle' -and $q.left-$q.t -le 120 -and
        -not ($gap -or $away -or $q.quiet -or $q.fixed -or $q.dormindo -or $q.drag -or $q.actionWindow -or
            $q.ctx -in 'meet','video' -or $cv.Visibility -eq 'Collapsed') -and
        $instinct.Ready -and $instinct.Gate.Rules(0)) {
        $night.World.PrepareSequence($mind,$senses.State($mind,(Get-SlimeContext)))
    }
    if ($adjustBeforeSleep) {
        $script:adjustBeforeSleep = $false
        if ($q.st -eq 'sleep' -and -not $gap) { [void]$night.Adjust($instinct) }
    }
    if ($now - $mindSaved -ge 300) { Save-SlimeMind }
}

function Get-SlimeContext {
    $c = [SlimeContext]::new(); $today = [DateTime]::Now
    $c.Ctx = [string]$q.ctx; $c.SeeWindow = $q.observeWindow; $c.SeeTyping = $q.observeTyping
    $c.Quiet = $q.quiet; $c.Hidden = ($cv.Visibility -eq 'Collapsed'); $c.Twin = $false
    $power = [Windows.Forms.SystemInformation]::PowerStatus
    $c.Battery = [math]::Min(1.0, [double]$power.BatteryLifePercent); $c.OnPower = ($power.PowerLineStatus -eq 'Online')
    $c.Hour = $today.TimeOfDay.TotalHours; $c.Day = [int]$today.DayOfWeek
    $c
}
# Uma entrada a cada 10 s e uma por evento.
function Write-SlimeMoment([bool]$gap) {
    try {
        $c = Get-SlimeContext
        $m = [SlimeMoment]::new(); $m.Time = [DateTime]::UtcNow; $m.State = $senses.State($mind, $c); $m.Situation = $senses.Situation($c)
        # Ato e retorno ficam exclusivamente no diário vinculado à entrada anterior.
        # O flag de fala continua independente do crédito motor.
        $m.Flags = [int]$momentSpoke + 2*[int]$gap + 4*[int]$momentEvent + [int]$momentReaction
        if ($speechBoundary) { $m.Flags = $m.Flags -bor [SlimeMoment]::SpeechBoundary }
        if ($gap) { $mind.CutExperience() }
        if (-not $previousSample -or -not $previousSample.Consecutive($m) -or
            $samplesInWindow -ge [SlimeMoment]::ContextLength) {
            $m.Flags=$m.Flags -bor 2
            $script:samplesInWindow=0
        }
        $m.Flags=$m.Flags -bor [SlimeMoment]::Linked
        [SlimeMoments]::Append($momentFolder, $m)
        $source=$previousSample
        $script:previousSample=$m
        $script:samplesInWindow++
        $mind.TrackDecisions=$true
        [SlimeMoments]::Record($momentFolder,$mind,$m)
        if (-not $instinct -or -not $instinct.HasModel) {
            $m.Bind($mind)
        }
        $review.Observe($m.Time,$instinct.HasModel)
        if ($review.Stalled -and ($instinct.HasModel -or $night.Running)) { Stop-SlimeInstinctReview }
        if ($night) { $night.Observe($m) }
        if ($night.World -or $brain.localForecast) {
            $available= -not ($gap -or $q.quiet -or $q.dormindo -or $brain.hidden -or $mind.Focus -or
                $mind.Sleeping -or $mind.Ctx -eq 'meet' -or -not $mind.Present -or $c.Focus -or $c.Hidden)
            $transition=[SlimeMoment]$null
            # A consulta de curiosidade recebe a transição confirmada.
            if ($source -and [SlimeMoment]::Transition($source,$m,[ref]$transition)) {
                $transition.Time=$m.Time
                Update-SlimeCuriosity $night.World $transition $available $c.SeeTyping $m $senses.IdleKnown
            } else {
                Update-SlimeCuriosity $night.World $m $available $c.SeeTyping $m $senses.IdleKnown
            }
        }
        if ($instinct -and $instinct.HasModel) {
            $instinct.Observe($m)
        }
        if ($reviewDay -ne $m.Time.Date) { Save-SlimeInstinct; $script:reviewDay = $m.Time.Date }
        $script:momentSpoke = $false; $script:momentEvent = $false; $script:momentReaction = 0; $script:speechBoundary = $false
        $day = [DateTime]::Today.ToString('yyyyMMdd')
        if ($thinDay -ne $day) { $script:thinDay = $day; [SlimeMoments]::Thin($momentFolder, [DateTime]::UtcNow) }
    } catch { $script:momentEvent = $false; Log-Err 'Write-SlimeMoment' $_ }
}

# 0 principal, 1 gêmeo; $null = visual atual, ou int[] { base, luz, sombra, contorno } em 0xRRGGBB
function Get-SlimeSkin([int]$who) {
    if (-not $mind -or $q.baseHue -ne 0) { return $null }   # cor escolhida pelo usuário manda
    if (-not $mindSkins.ContainsKey($who)) {
        if ($who -eq 1 -and $null -eq $mind.Child) { return $null }
        $mindSkins[$who] = $mind.Skin($who -eq 1)
    }
    if ($null -eq $mindSkins[$who]) { return $null }
    , $mindSkins[$who]
}
# o corpo lê 1 vez por segundo
function Get-SlimeVitals {
    if (-not $mind) { return @{ arousal=0.3; valence=0.2; energy=1.0; stage=0; learned=0 } }
    @{ arousal=$mind.Arousal; valence=$mind.Mood; energy=$mind.Energy; stage=$mind.Stage; learned=$mind.Learned }
}

# ---- comandos
function Show-SlimeRefugeMemories([string]$filter='') {
    $habitat=$q.refuge
    $stories=$habitat.Goals.Stories
    $report=$stories.Report($filter,$habitat)
    if ($filter -in '','Sleep' -and $habitat.MemoryCount) {
        $report="Os episódios mais recentes aparecem primeiro. No sono, ×1 é o ritmo normal de recuperação.`n`n$report"
    }
    Open-SlimeText 'Lembranças do Refúgio' $report
}

function Reset-SlimeSleepMemory {
    if (-not $q.refuge) { return }
    $q.refuge.ForgetSleep()
    if ($brain) { $brain.familyTalk=$null }
    $q.nestSite=-1
    if ($q.mindWindow -and $q.mindWindow.Title -in 'Lembranças do Refúgio','Tradições do Refúgio','Objetivos do Refúgio','Projetos') { $q.mindWindow.Close() }
    Save-State
    if ($q.worldWindow) { Refresh-World }
}

function Reset-SlimeRoutine {
    if ($q.routine) { $q.routine.Forget() }
    $q.fruitMemory=[int[]]::new(14)
    if ($q.mindWindow -and $q.mindWindow.Title -in 'Rotina do Refúgio','Objetivos do Refúgio','Projetos','Lembranças do Refúgio','Tradições do Refúgio') { $q.mindWindow.Close() }
}

function Show-SlimeGoals {
    Open-SlimeText 'Objetivos do Refúgio' $q.refuge.Goals.Report()
}

function Set-SlimeGoalsEnabled([bool]$enabled) {
    $q.refuge.Goals.Enabled=$enabled
    $q.world.investigate=$enabled
    Save-State
    Refresh-World
}

function Get-SlimeWhy {
    if ($brain.pauseExplanation -and ([DateTime]::Now-$brain.pauseShown).TotalMinutes -lt 5) {
        return $brain.pauseExplanation
    }
    if ($q.routine -and $q.st -eq 'hop' -and $q.routine.Site -ge 0) { return $q.routine.RouteReason }
    if ($q.routine -and $q.st -eq 'eat') { return $q.routine.FoodReason }
    if ($q.refuge -and $q.st -in 'nest','sleep','wake' -and $q.nestSite -ge 0) { return $q.refuge.Reason }
    if ($q.refuge -and $q.refuge.Goals.Enabled -and $q.refuge.Goals.HasDecision -and $q.st -eq 'idle') { return $q.refuge.Goals.Why }
    if ($brain -and $brain.thought -and ([DateTime]::Now - $brain.thoughtAt).TotalMinutes -lt 10) { return $brain.thought }
    if ($q.st -in 'sleep','nest','yawn') { return $(if ($mind.Sleeping) { 'Sono acumulado, e ninguém usando o computador.' } else { 'Um tempo sem ninguém mexer. Aproveitei para cochilar.' }) }
    if ($mind.LastAct -lt 0) { return 'Ainda não escolhi nada. Estou parado.' }
    $a = $mind.Choices[$mind.LastAct]
    if (-not $a) { return 'Estou parado.' }
    $said = $a.Text + '. Motivo: ' + $mind.Why + '.'
    if ($q.st -eq $mindAct) { 'Escolhi ' + $said }
    elseif ($q.st -eq 'idle') { 'Pausa. Antes, escolhi ' + $said }
    else { 'Isto agora é reação, não escolha. Minha última escolha foi ' + $said }
}
function Invoke-SlimeMindCommand([string]$text) {
    if (-not $mind) { return $false }
    $t = $text.Trim()
    Send-SlimeEvent 'command'
    if ($q.refuge -and $t -match '^(?:objetivos?|investiga[çc][õo]es|projetos do ref[uú]gio)$') {
        Show-SlimeGoals
        return $true
    }
    if ($q.refuge -and $t -match '^objetivos?\s+(on|off)$') {
        Set-SlimeGoalsEnabled ($Matches[1] -eq 'on')
        Show-SlimeGoals
        return $true
    }
    if ($q.refuge -and $t -match '^por qu[eê] (?:investigou|est[aá] investigando)\??$') {
        Say $q.refuge.Goals.Why 600
        return $true
    }
    if ($q.refuge -and $t -match '^(?:objetivos?|projetos)\s+(vetar|desfazer|liberar)\s+r([1-9][0-9]{0,8})$') {
        if ($q.refuge.Goals.Change([int]$Matches[2],$Matches[1].ToLowerInvariant())) {
            Save-State
            Show-SlimeGoals
        } else { Say 'Confira a situação desse teste em objetivos.' 240 1 }
        return $true
    }
    if ($q.workshop -and $t -match '^(casa|oficina (on|off))$') {
        if ($Matches[2]) {
            Set-SlimeWorkshop ($Matches[2] -eq 'on')
            Say $(if ($q.workshop.Enabled) { 'Voltei à horta e ao laboratório.' } else { 'Parei as atividades da oficina.' }) 240 1
        } else {
            Open-World
            $q.worldUI.tabs.SelectedItem=$q.worldUI.homeTab
        }
        return $true
    }
    if ($t -eq 'linhagem') { Open-World; $q.worldUI.tabs.SelectedItem=$q.worldUI.lineageTab; return $true }
    if ($q.routine -and $t -match '^rotina do ref[uú]gio$') {
        Open-SlimeText 'Rotina do Refúgio' $q.routine.Report()
        return $true
    }
    if ($q.routine -and $t -match '^por qu[eê] (?:explorou|foi explorar|pulou)\??$') { Say $q.routine.RouteReason 420; return $true }
    if ($q.routine -and $t -match '^por qu[eê] (?:essa fruta|comeu|escolheu essa fruta)\??$') { Say $q.routine.FoodReason 420; return $true }
    if ($q.refuge -and $t -match '^tradi[çc](?:[ãa]o|[õo]es)(?: da fam[ií]lia)?\??$') {
        Open-SlimeText 'Tradições do Refúgio' (Get-SlimeTraditions)
        return $true
    }
    if ($q.refuge -and $t -match '^lembran[çc]as (?:do (?:ref[uú]gio|abrigo)|de (sono|explora[çc][õo]es|refei[çc][õo]es|investiga[çc][õo]es))$') {
        $filter=switch -Regex ([string]$Matches[1]) {
            '^sono' {'Sleep'}
            '^explora' {'Trip'}
            '^refei' {'Meal'}
            '^investiga' {'Study'}
            default {''}
        }
        Show-SlimeRefugeMemories $filter
        return $true
    }
    if ($q.refuge -and $t -match '^[uú]ltima (explora[çc][ãa]o|refei[çc][ãa]o|investiga[çc][ãa]o)\??$') {
        $kind=switch -Regex ($Matches[1]) { '^explora' {'Trip'} '^refei' {'Meal'} default {'Study'} }
        Say ($q.refuge.Goals.Stories.Recall($kind)) 600
        return $true
    }
    if ($q.refuge -and $t -match '^por\s*qu[eê] (?:voc[eê] )?(?:mudou|trocou) de (fruta|rota|destino|canto de explora[çc][ãa]o)\??$') {
        $kind=if ($Matches[1] -eq 'fruta') {'Meal'} else {'Trip'}
        Say ($q.refuge.Goals.Stories.LastChange($kind)) 650
        return $true
    }
    if ($q.refuge -and $t -match '^por\s*qu[eê] (?:voc[eê] )?mudou de (?:ideia|prefer[eê]ncia)\??$') {
        Say ($q.refuge.Goals.Stories.LastDecision($q.refuge)) 650
        return $true
    }
    if ($q.refuge -and $t -match '^por\s*qu[eê] (?:voc[eê] )?(?:mudou|trocou) de (?:canto|lugar)\??$') {
        Say $q.refuge.LastChange() 650
        return $true
    }
    if ($q.refuge -and $t -match '^por\s*qu[eê] (?:voc[eê] )?(?:dormiu|escolheu dormir)(?: (?:n[ao]|em) (alcova|jardim|janela|ref[uú]gio|abrigo)| ali| l[aá])?\??$') {
        $site=switch ([string]$Matches[1]) { 'Alcova' {0} 'Jardim' {1} 'Janela' {2} default {-1} }
        Say $q.refuge.Recall([int]$site) 600
        return $true
    }
    if ($q.refuge -and $t -match '^esquecer sono( sim)?$') {
        if ($Matches[1]) { Reset-SlimeSleepMemory; Say 'Esqueci os descansos e vou testar os cantos de novo.' 300 1 }
        else { Say 'Apagar lembranças, preferências e tradições de sono? Confirme com: esquecer sono sim' 400 1 }
        return $true
    }
    if ($t -match '^c[eé]rebro$') { Open-SlimeBrainWindow; return $true }
    if ($t -match '^(placar\s+instinto|instinto)$') { Open-SlimeText 'Placar do instinto' (Get-SlimeInstinctText); return $true }
    if ($t -match '^(o\s+que\s+(voc[eê]\s+)?)?aprendeu\s*\??$') { Open-SlimeText 'O que aprendi' (Get-SlimeLearnedText); return $true }
    if ($t -match '^esquecer( sim)?$') {
        if ($Matches[1]) { Reset-SlimeRoutine; Reset-SlimeSleepMemory; $mind.Unlearn(); Reset-SlimePain; Reset-SlimeInstinct; Save-SlimeMind; Say 'Esqueci o que tinha aprendido.' 240 }
        else { Say 'Apaga tudo o que aprendi a fazer. Confirme com: esquecer sim' 400 1 }
        return $true
    }
    if ($t -match '^por\s*qu[eê]\s*\??$') { Say (Get-SlimeWhy) 360; return $true }
    if ($t -match '^di[aá]rio$') { Open-SlimeText 'Diário do Slime' (Get-SlimeDiaryText); return $true }
    if ($t -match '^mente$') { Open-SlimeText 'Mente do Slime' (Get-SlimeMindText); return $true }
    if ($t -match '^mem[oó]rias\s+limpar\s+agora$') {
        # um arquivo preso não impede de apagar os outros
        $left=@($mindFile,$diaryFile,$slimePainFile,(Join-Path $PSScriptRoot 'ouvi.txt'))
        $left+=@([IO.Directory]::GetFiles($PSScriptRoot,'vida.corrompida-*.txt'))
        if ([IO.Directory]::Exists($copyFolder)) { $left+=@([IO.Directory]::GetFiles($copyFolder,'*.txt')) }
        $stuck=0
        foreach ($file in $left) { try { [IO.File]::Delete($file) } catch { $stuck++ } }
        try { if ([IO.Directory]::Exists($momentFolder)) { [IO.Directory]::Delete($momentFolder, $true) }; Reset-SlimePain } catch { $stuck++ }
        if ($context) { $context.memory=@() }
        Reset-SlimeRoutine
        Reset-SlimeSleepMemory
        if (Get-Command Clear-SlimeNotebook -ErrorAction SilentlyContinue) { Clear-SlimeNotebook }
        if ($q.world) { $q.world.quarto=''; $q.world.homeTaste='' }
        $q.quarto=$null
        $script:mind = New-SlimeMind; $mindSkins.Clear(); $script:mindAct = ''
        if ($q.workshop) { $q.workshop=[SlimeWorkshop]::new($mind.Seed) }
        if ($q.worldWindow) { Refresh-World }
        if ($q.movementWindow) { $q.movementWindow.Close() }
        if ($q.st -eq 'movement') { Set-State 'idle' }
        $script:movementSteps = @{}
        if ($brain) { $brain.movementId = $null }
        Reset-SlimeInstinct
        if ($stuck) { Say 'Um arquivo estava ocupado e não foi apagado. Repita: memorias limpar sim' 400 1 }
    }
    $false
}
function Get-SlimeLearnedText {
    $items = @()
    for ($i=0; $i -lt $mind.Choices.Length; $i++) {
        if (-not $mind.Choices[$i]) { continue }
        $act = $mind.Choices[$i].Text
        if ([math]::Abs($mind.Q[$i]) -ge 0.15) { $items += "  $($act): costuma $(if ($mind.Q[$i] -gt 0) {'agradar'} else {'dar errado'})" }
        for ($k=0; $k -lt [SlimeMind]::K; $k++) {
            $w = $mind.Wt[$i*[SlimeMind]::K + $k]
            # as duas primeiras características são o relógio: o sinal diz o período
            if ([math]::Abs($w) -lt 0.2) { continue }
            $when = if ($k -eq 0) { if ($w -gt 0) {'de manhã'} else {'à noite'} } elseif ($k -eq 1) { if ($w -gt 0) {'no meio do dia'} else {'de madrugada'} } else { [SlimeMind]::Situations[$k] }
            $good = $k -le 1 -or $w -gt 0
            $items += "  $($act): $(if ($good) {'agrada mais'} else {'dá errado'}) $when"
        }
    }
    for ($a=0; $a -lt [SlimeMind]::NA; $a++) {
        for ($y=0; $y -lt [SlimeMind]::NY; $y++) {
            if ($mind.Firm($a, $y)) { $items += "  depois de $([SlimeMind]::Antecedents[$a]) costuma vir $([SlimeMind]::Outcomes[$y])" }
        }
    }
    foreach ($days in @(@(0,'Dias úteis'), @(48,'Fim de semana'))) {
        foreach ($kind in 'here','busy') {
            $hours = @(for ($h=0; $h -lt 48; $h++) {
                $slot = $days[0] + $h
                if ($(if ($kind -eq 'here') { $mind.Usual($slot) } else { $mind.Seen[$slot] -ge 3 -and $mind.Busy[$slot] -ge 0.4 })) { $h } })
            if (-not $hours) { continue }
            # junta faixas seguidas em intervalos
            $spans = @(); $from = $hours[0]; $to = $hours[0]
            foreach ($h in @($hours | Select-Object -Skip 1) + 99) {
                if ($h -eq $to + 1) { $to = $h; continue }
                $spans += '{0:00}:{1:00}-{2:00}:{3:00}' -f [math]::Floor($from/2), (30*($from%2)), [math]::Floor(($to+1)/2), (30*(($to+1)%2))
                $from = $h; $to = $h
            }
            $items += "  $($days[1]), $(if ($kind -eq 'here') {'você costuma estar aqui'} else {'você se concentra'}): $($spans -join ', ')"
        }
    }
    if ($mind.Talk -lt 0.35) { $items += '  falar costuma não ser bem-vindo; falo menos' } elseif ($mind.Talk -gt 0.65) { $items += '  falar costuma ser bem recebido' }
    if ($mind.L | Where-Object { $_ -gt 0.1 }) { $items += '  tenho cantos preferidos na tela' }
    if (-not $items) { $items = '  nada firme ainda' }
    @($items) -join [Environment]::NewLine
}
function Get-SlimeMindText {
    $n = [Environment]::NewLine
    $pct = { param($v) '{0}%' -f [int](100*$v) }
    $drives = (0..6 | ForEach-Object { '  ' + [SlimeMind]::Drives[$_] + ': ' + (& $pct $mind.X[$_]) }) -join $n
    $genes = (0..([SlimeGenome]::LEN-1) | ForEach-Object { '  ' + [SlimeGenome]::Names[$_] + ': ' + [int](100*$mind.Genome.U($_)) }) -join $n
    $character = (0..3 | ForEach-Object { @('ousadia','falação','teimosia','ironia')[$_] + ' ' + [math]::Round($mind.Character[$_],1) }) -join ' · '
    @('AGORA', "  estado: $($q.st)", "  fase: $([SlimeMind]::Stages[$mind.Stage]) ($([int]($mind.Lived/3600)) h vividas, $($mind.Learned) hábitos)", "  humor: $([int]$q.mood) de 100", "  disposição: $(& $pct $mind.Energy)", '',
      'CARÁTER', $character, '', 'POR QUE', "  $(Get-SlimeWhy)", '', 'IMPULSOS', $drives, '', 'O QUE APRENDEU', (Get-SlimeLearnedText), '',
      "GENOMA (fusões: $($mind.Gen))", $genes) -join $n
}
function Open-SlimeText([string]$title, [string]$content) {
    if ($q.mindWindow) { $q.mindWindow.Close() }
    $d = [Windows.Window]::new(); $d.Title = $title; $d.Width = 460; $d.Height = 560; $d.WindowStartupLocation = 'CenterScreen'
    $box = [Windows.Controls.TextBox]::new(); $box.IsReadOnly = $true; $box.TextWrapping = 'Wrap'; $box.VerticalScrollBarVisibility = 'Auto'
    $box.Margin = [Windows.Thickness]::new(14); $box.Padding = [Windows.Thickness]::new(8); $box.Text = $content
    $d.Content = $box; $q.mindWindow = $d
    $d.Add_Closed({ param($sender, $eventArgs) if ($q.mindWindow -eq $sender) { $q.mindWindow = $null } })
    $d.Show()
}
