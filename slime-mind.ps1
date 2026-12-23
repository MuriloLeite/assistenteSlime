# Mente do Slime. Contrato com slime.ps1: estas funções são os únicos ganchos.
# A lógica pura está em slime-mind.cs; aqui ficam os estados do corpo, as falas, os arquivos e as janelas.
$mindFile = Join-Path $PSScriptRoot 'vida.txt'
$diaryFile = Join-Path $PSScriptRoot 'diario.txt'
$mind = $null
$mindDelta = 0.0          # mudanças de humor feitas por slime.ps1 desde a última batida
$mindAct = ''             # último ato posto em cena pela mente
$mindSkins = @{}
$mindStage = -1
$mindClock = [Diagnostics.Stopwatch]::StartNew()
$mindAt = 0.0; $mindSaved = 0.0
$mindFree = [bool]($env:MASCOTE_TEST -or $env:MASCOTE_FORCE)
$mindTalk = @{ touch=-99999 }
$senses = [SlimeSenses]::new()
$momentFolder = Join-Path $PSScriptRoot 'cerebro\dados\momentos'
$momentAt = 0.0; $momentT = 0.0; $momentEvent = $false; $momentSpoke = $false; $thinDay = ''
. (Join-Path $PSScriptRoot 'slime-diary.ps1')

function New-SlimeMind {
    $m = [SlimeMind]::new([Environment]::TickCount)
    $m.MoodDelta(($q.mood - 50) - 50*$m.Mood)
    $m
}
function Initialize-SlimeMind {
    try {
        if (-not ('SlimeMind' -as [type])) { Add-Type -Path (Join-Path $PSScriptRoot 'slime-mind.cs') }
        if ([IO.File]::Exists($mindFile)) {
            $script:mind = [SlimeMind]::Parse([IO.File]::ReadAllText($mindFile))
            if ($mind) {
                # o tempo com o app fechado conta como sono
                $away = ([DateTime]::Now - [IO.File]::GetLastWriteTime($mindFile)).TotalSeconds
                $mind.Step($away, [DateTime]::Now.TimeOfDay.TotalHours, $true, $true, $q.hunger/100.0)
                $mind.Sleeping = $false
            } else {
                Move-Item -LiteralPath $mindFile -Destination (Join-Path $PSScriptRoot ('vida.corrompida-' + [DateTime]::Now.ToString('yyyyMMddHHmmss') + '.txt')) -Force
            }
        }
        if (-not $mind) { $script:mind = New-SlimeMind; Add-SlimeDiary 'Primeiro dia registrado.'; Save-SlimeMind }
        $q.mood = [FX]::Clamp(50 + 50*$mind.Mood, 0, 100)
        $script:mindStage = $mind.Stage
    } catch { $script:mind = $null; Log-Err 'Initialize-SlimeMind' $_ }   # sem mente, slime.ps1 volta ao sorteio
}
function Save-SlimeMind {
    if (-not $mind) { return }
    Write-SlimeFile $mindFile $mind.Save()
    $script:mindSaved = $mindClock.Elapsed.TotalSeconds
}

# ---- falas: aviso, comando e resposta a toque passam; conversa espontânea é rara
function Test-SlimeSpeech([string]$text, [int]$priority) {
    if ($mindFree -or $priority -ge 1 -or $q.commandSpeech) { return $true }
    if ($q.quiet) { return $false }
    if ($q.fr - $mindTalk.touch -lt 150 -or $q.st -in 'drag','pet','flinch','eat','giggle','toy','blend') {
        if ($q.fr - $mindTalk.react -lt 1200 -and $null -ne $mindTalk.react) { return $false }
        $mindTalk.react = $q.fr; return $true
    }
    if ($q.pomo -eq 'work' -or $q.st -in 'type','focus' -or $q.fr - $q.lastKey -lt 300) { return $false }
    if ($null -ne $q.fuel -and $q.fuel -lt 0.25 -and $rnd.Next(3)) { return $false }   # pouca energia: fala menos
    (-not $mind) -or $mind.MaySpeak()     # o quanto fala depende de como foi recebido
}

function Send-SlimeState([string]$old, [string]$new) {
    if ($new -eq 'eat') { Send-SlimeEvent 'fruit' }
    elseif ($new -eq 'startle') { Send-SlimeEvent 'startle' }
    elseif ($new -in 'type','focus' -and $mindAct -and $old -eq $mindAct) { Send-SlimeEvent 'interrupt' }
    if ($new -eq 'flinch' -and $old -ne 'flinch') { Send-SlimeEvent 'flinch' }
    if ($new -in 'drag','pet','flinch') { $mindTalk.touch = $q.fr; $senses.Mark('touch') }
    elseif ($new -eq 'sleep') { try { Save-SlimeMind } catch { Log-Err 'Save-SlimeMind' $_ } }
}
function Send-SlimeMood([double]$delta) { $script:mindDelta += $delta }
function Sync-SlimeMood {
    if ($mindDelta) { $mind.MoodDelta($mindDelta); $script:mindDelta = 0.0 }
}

function Send-SlimeEvent([string]$kind) {
    if (-not $mind) { return }
    if ($kind -in 'pet','poke','throw','gentle') { $mindTalk.touch = $q.fr }
    $mark = @{ pet='pet'; gentle='pet'; throw='throw'; fruit='fruit'; command='command' }[$kind]
    if ($mark) { $senses.Mark($mark); $script:momentEvent = $true }
    $had = $null -ne $mind.Child
    $mind.Event($kind, [int][math]::Floor(16.0*$q.x/[math]::Max(1.0, $sw)))
    if ($kind -in 'split','join' -and $had -ne ($null -ne $mind.Child)) {
        $mindSkins.Clear()
        Add-SlimeDiary $(if ($kind -eq 'split') { 'Me dividi.' } else { 'Voltamos a ser um.' })
        Save-SlimeMind
    }
}

# $true quando a mente já escolheu o próximo estado
function Invoke-SlimeWill {
    if (-not $mind) { return $false }
    Sync-SlimeMood
    if ($mind.Sleeping) { $script:mindAct = 'sleep'; Set-State 'yawn'; return $true }
    $mind.Personality = $q.personality
    $act = $mind.Decide()
    if ($act -eq 'rest') {
        Set-State 'idle'; $q.left = [int](60*$mind.RestSeconds)
        return $true
    }
    $script:mindAct = $act
    if ($act -eq 'fantasy') { Fantasy; $script:mindAct = $q.st; return $true }
    Set-State $act
    if ($act -eq 'hop') { $q.dir = if ((($mind.Target + 0.5)*$sw/16.0) -ge $q.x) { 1 } else { -1 } }
    $true
}

# 1 vez por segundo
function Update-SlimeMind {
    if (-not $mind) { return }
    $now = $mindClock.Elapsed.TotalSeconds
    $dt = $now - $mindAt; $script:mindAt = $now
    $away = [SlimeIdle]::Seconds() -ge 300
    $gap = $dt -gt 120   # computador suspenso
    Sync-SlimeMood
    $today = [DateTime]::Now
    # relógio próprio: escondido os quadros param e "digitando" ficaria congelado
    $senses.Tick($dt, [bool]$q.keySeen, [string]$q.ctx); $q.keySeen = $false
    if (-not $gap) {
        $mind.Sense($dt, $today.TimeOfDay.TotalHours, ($today.DayOfWeek -in 'Saturday','Sunday'),
            ($q.observeTyping -and $senses.Typing), ($senses.IdleSeconds -gt 60), $away, $q.ctx, $q.quiet, ($q.pomo -eq 'work'))
    }
    $mind.Step($dt, [DateTime]::Now.TimeOfDay.TotalHours, ($away -or $gap), ($gap -or $q.st -eq 'sleep'), $q.hunger/100.0)
    $q.mood = [FX]::Clamp(50 + 50*$mind.Mood, 0, 100)
    # o gêmeo pode aparecer e sumir sem aviso
    $hasTwin = [bool]$twin
    if ($hasTwin -ne ($null -ne $mind.Child)) { Send-SlimeEvent $(if ($hasTwin) { 'split' } else { 'join' }) }
    if ($mind.Waking) { $mind.Waking = $false; if ($q.st -eq 'sleep') { Set-State 'wake' } }
    # algo previsto: encurta a pausa para agir já
    if ($mind.Pending -ge 0 -and $q.st -eq 'idle' -and -not $q.quiet -and -not $q.fixed) { $q.left = 0 }
    if ($mind.Stage -ne $mindStage) {
        if ($mindStage -ge 0) { Add-SlimeDiary ('Agora sou ' + [SlimeMind]::Stages[$mind.Stage] + '.'); Save-SlimeMind }
        $script:mindStage = $mind.Stage
    }
    Update-SlimeDiaryDay
    if ($momentEvent -or $now - $momentAt -ge 10) { Write-SlimeMoment $gap; $script:momentAt = $now }
    if ($now - $mindSaved -ge 300) { Save-SlimeMind }
}

function Get-SlimeContext {
    $c = [SlimeContext]::new(); $today = [DateTime]::Now
    $c.Ctx = [string]$q.ctx; $c.SeeWindow = $q.observeWindow; $c.SeeTyping = $q.observeTyping
    $c.Quiet = $q.quiet; $c.Focus = ($q.pomo -eq 'work'); $c.Hidden = ($cv.Visibility -eq 'Collapsed'); $c.Twin = [bool]$twin
    $power = [Windows.Forms.SystemInformation]::PowerStatus
    $c.Battery = [math]::Min(1.0, [double]$power.BatteryLifePercent); $c.OnPower = ($power.PowerLineStatus -eq 'Online')
    $c.Hour = $today.TimeOfDay.TotalHours; $c.Day = [int]$today.DayOfWeek
    $pending = @(Get-SlimePending $rem)
    $c.Overdue = @($pending | Where-Object { $_.due -le $today }).Count
    $next = $pending | Where-Object { $_.due -gt $today } | Select-Object -First 1
    if ($next) { $c.NextMinutes = ($next.due - $today).TotalMinutes }
    $c.OpenTasks = @($q.tasks | Where-Object { -not $_.completed }).Count
    $c
}
# A experiência que o instinto vai treinar: um a cada 10 s e um por evento. $momentT é o relógio da mente no anterior.
function Write-SlimeMoment([bool]$gap) {
    try {
        $c = Get-SlimeContext
        $m = [SlimeMoment]::new(); $m.Time = [DateTime]::UtcNow; $m.State = $senses.State($mind, $c); $m.Situation = $senses.Situation($c)
        if ($mind.LastAct -ge 0 -and $mind.LastActT -gt $momentT) { $m.Act = $mind.LastAct }
        elseif ($momentSpoke) { $m.Act = 11 }
        elseif ($q.st -eq 'idle') { $m.Act = 10 }
        if ($mind.LastRewardAt -gt $momentT) { $m.Reward = $mind.LastReward }
        $m.Flags = [int]$momentSpoke + 2*[int]$gap + 4*[int]$momentEvent
        [SlimeMoments]::Append($momentFolder, $m)
        $script:momentT = $mind.T; $script:momentSpoke = $false; $script:momentEvent = $false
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
function Get-SlimeWhy {
    if ($brain -and $brain.thought -and ([DateTime]::Now - $brain.thoughtAt).TotalMinutes -lt 10) { return $brain.thought }
    if ($q.st -in 'sleep','nest','yawn') { return $(if ($mind.Sleeping) { 'Sono acumulado, e ninguém usando o computador.' } else { 'Um tempo sem ninguém mexer. Aproveitei para cochilar.' }) }
    if ($mind.LastAct -lt 0) { return 'Ainda não escolhi nada. Estou parado.' }
    $a = [SlimeMind]::Acts[$mind.LastAct]
    $said = $a.Text + '. Motivo: ' + $mind.Why + '.'
    if ($q.st -eq $mindAct) { 'Escolhi ' + $said }
    elseif ($q.st -eq 'idle') { 'Pausa. Antes, escolhi ' + $said }
    else { 'Isto agora é reação, não escolha. Minha última escolha foi ' + $said }
}
function Invoke-SlimeMindCommand([string]$text) {
    if (-not $mind) { return $false }
    $t = $text.Trim()
    Send-SlimeEvent 'command'
    if ($t -match '^(o\s+que\s+(voc[eê]\s+)?)?aprendeu\s*\??$') { Open-SlimeText 'O que aprendi' (Get-SlimeLearnedText); return $true }
    if ($t -match '^esquecer$') { $mind.Unlearn(); Save-SlimeMind; Say 'Esqueci o que tinha aprendido.' 240; return $true }
    if ($t -match '^por\s*qu[eê]\s*\??$') { Say (Get-SlimeWhy) 360; return $true }
    if ($t -match '^di[aá]rio$') { Open-SlimeText 'Diário do Slime' (Get-SlimeDiaryText); return $true }
    if ($t -match '^mente$') { Open-SlimeText 'Mente do Slime' (Get-SlimeMindText); return $true }
    if ($t -match '^memorias\s+limpar$') {
        [IO.File]::Delete($mindFile); [IO.File]::Delete($diaryFile)
        if ([IO.Directory]::Exists($momentFolder)) { [IO.Directory]::Delete($momentFolder, $true) }
        $script:mind = New-SlimeMind; $mindSkins.Clear(); $script:mindAct = ''
    }
    $false
}
function Get-SlimeLearnedText {
    $items = @()
    for ($i=0; $i -lt [SlimeMind]::Acts.Length; $i++) {
        $act = [SlimeMind]::Acts[$i].Text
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
    @('AGORA', "  estado: $($q.st)", "  fase: $([SlimeMind]::Stages[$mind.Stage]) ($([int]($mind.Lived/3600)) h vividas, $($mind.Learned) hábitos)", "  humor: $([int]$q.mood) de 100", "  disposição: $(& $pct $mind.Energy)", '',
      'POR QUE', "  $(Get-SlimeWhy)", '', 'IMPULSOS', $drives, '', 'O QUE APRENDEU', (Get-SlimeLearnedText), '',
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
