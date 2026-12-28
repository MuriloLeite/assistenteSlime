# Cérebro: inicia e encerra o processo em Python, troca mensagens e nunca espera por ele.
# Sem a pasta cerebro\, nada aqui faz coisa alguma e o Slime se comporta como antes.
$brainFolder = Join-Path $PSScriptRoot 'cerebro'
. (Join-Path $PSScriptRoot 'slime-undo.ps1')
. (Join-Path $PSScriptRoot 'slime-plan.ps1')
. (Join-Path $PSScriptRoot 'slime-intentions.ps1')
$brain = @{ process=$null; channel=$null; starts=New-Object Collections.ArrayList; gaveUp=$false; ready=$false
            since=[DateTime]::MinValue; askedAt=[DateTime]::MinValue; hidden=$false; idleDay=''
            intentions=New-Object Collections.ArrayList; thought=''; thoughtAt=[DateTime]::MinValue
            more=''; asked=0; agenda=''; awayDay=''; emptyDay=''; reminderProposals=@{}; watchDelivered=@{}
            opinions=$false; lastTask=''; checkAt=[DateTime]::MinValue; score=$null; talks=@{} }

function Start-SlimeBrain {
    $name = 'slime-' + [guid]::NewGuid().ToString('N')
    $brain.channel = [SlimeChannel]::new($name); $brain.ready = $false; $brain.since = [DateTime]::Now; $brain.askedAt = [DateTime]::MinValue
    $venv = Join-Path $brainFolder '.venv\Scripts\python.exe'
    $psi = [Diagnostics.ProcessStartInfo]::new($(if ([IO.File]::Exists($venv)) { $venv } else { 'python' }),
        "`"$brainFolder`" $name `"$(Join-Path $brainFolder 'dados')`"")
    $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true; $psi.EnvironmentVariables['PYTHONUTF8'] = '1'
    try { $brain.process = [Diagnostics.Process]::Start($psi) }
    catch { Log-Err 'Start-SlimeBrain' $_; Stop-SlimeBrain; $brain.gaveUp = $true; return }
    $brain.hidden = $cv.Visibility -eq 'Collapsed'
    $brain.agenda = ''; $brain.weeklyDay = ''
    $brain.weatherAt = [DateTime]::MinValue
    $brain.watchAt = [DateTime]::MinValue
    $brain.watchRequest = $null
    $brain.pauseStudy=$false
    $brain.curiosityStudy=$false
    $brain.localForecast=$null
    $brain.wasAway=$false
    $brain.lastHopStudy=[datetime]::MinValue
    $brain.afterMeeting=$null
    $brain.pauseExplanation=''
    $brain.experiment = $null
    $brain.trial = $null
    $brain.novelty = 0.0
    $brain.noveltyAt = [DateTime]::MinValue
    $brain.chapterDay = ''
    $brain.opinions=$false; $brain.lastTask=''; $brain.checkAt=[DateTime]::MinValue
    Send-Brain @{ tipo='ola'; claude=[bool]$q.claude; internet=[bool]$q.internet; privacidade=$(if ($q.privacidade) { $q.privacidade } else { 'fechado' }); dormindo=[bool]$q.dormindo; escondido=$brain.hidden }
}
# Fechar o canal faz o Python sair sozinho; se não sair em meio segundo, é encerrado.
function Stop-SlimeBrain {
    if ($brain.runtime) { $brain.runtime.Dispose(); $brain.runtime=$null }
    $brain.movementId=$null
    if ($q.movementWindow) { $q.movementWindow.Close() }
    Clear-SlimeGoogleAgenda
    if ($brain.channel) { $brain.channel.Dispose(); $brain.channel = $null }
    if ($brain.process) {
        try { if (-not $brain.process.WaitForExit(500)) { $brain.process.Kill() } } catch { Log-Err 'Stop-SlimeBrain' $_ }
        $brain.process = $null
    }
    $brain.ready = $false; Clear-SlimeTalks
}
function Reset-SlimeBrain { Stop-SlimeBrain; $brain.starts.Clear(); $brain.gaveUp = $false }
function Send-Brain([hashtable]$message) {
    if (-not $brain.channel) { return }
    $message.v = 1
    $sent=$brain.channel.Send((ConvertTo-Json -InputObject $message -Compress -Depth 4))
    if (-not $sent -and $message.tipo -eq 'fala') {
        Finish-SlimeTalk $message.id
        Say 'Perdi a conexão com o cérebro. Tente de novo.' 220 1
    }
}
function Set-SlimeThinking([bool]$active) {
    $q.thinking=$active
    if ($life) { $life.Thinking=$active }
}
function Finish-SlimeTalk([string]$id) {
    if (-not $brain.talks.ContainsKey($id)) { return }
    $brain.talks.Remove($id)
    Set-SlimeThinking ($brain.talks.Count -gt 0)
}
function Receive-SlimeMessage($m) {
    if ($m.tipo -eq 'pronto') {
        if ($m.pid -and $m.pid -ne $brain.process.Id) {
            $brain.runtime=[Diagnostics.Process]::GetProcessById([int]$m.pid)
        }
        $brain.ready = $true
        if ($mind.Child) { Send-Brain @{tipo='linhagem';acao='split';geracao=($mind.Gen+1)} }
    }
    elseif ($m.tipo -eq 'clima' -and $m.id -eq $brain.weatherId -and $q.internet -and $q.weather -and -not $q.dormindo) {
        $q.cityWeather = $m.tempo
    }
    elseif ($m.tipo -eq 'google_agenda') {
        if ($m.limpar) { Clear-SlimeGoogleAgenda }
        elseif ($m.desligado) { Say ([string]$m.texto) 400 1 }
        elseif ($q.internet -and -not $q.dormindo -and $cv.Visibility -ne 'Collapsed') {
            Open-SlimeText 'Google Agenda · Somente leitura · Próximos 7 dias' ([string]$m.texto)
            $q.googleAgenda = $q.mindWindow
        }
    }
    elseif ($m.tipo -eq 'arquivo') { Receive-SlimeFile $m }
    elseif ($m.tipo -eq 'movimento') { Receive-SlimeMovement $m }
    elseif ($m.tipo -eq 'espontaneo') { Receive-SlimeImpulse $m }
    elseif ($m.tipo -eq 'saber') { Receive-SlimeFinding $m }
    elseif ($m.tipo -eq 'obra') { Receive-SlimeBuild $m }
    elseif ($m.tipo -eq 'saber_lista') { Open-SlimeText 'Assuntos · só o tema, nunca o texto' ([string]$m.texto) }
    elseif ($m.tipo -eq 'emocao' -and $mind) { $mind.Feel([int]$m.tipo_emocao) }
    elseif ($m.tipo -eq 'linhagem_lista') { Open-SlimeText 'Lembranças da família' ([string]$m.texto) }
    elseif ($m.tipo -eq 'linhagem' -and $mind.Child -and $m.geracao -eq ($mind.Gen+1)) {
        if ($m.atualizar) {
            $brain.familyTalk=$null
            if ($twin) { $twin.familyTalk=$null }
        }
        $brain.familyFacts = $m.fatos
        $brain.familyOpinions = $m.opinioes
        if ($m.conversa -and $m.conversa.dia -eq [DateTime]::Today.ToString('yyyy-MM-dd')) {
            $brain.familyTalk = $m.conversa
        }
        if ($q.worldWindow) { Refresh-World }
    }
    elseif ($m.tipo -eq 'descobertas') { Open-SlimeText 'Descobertas · material externo' ([string]$m.texto) }
    elseif ($m.tipo -eq 'descoberta') { $brain.discovery = [string]$m.texto }
    elseif ($m.tipo -eq 'vigias') { Open-SlimeText 'Vigias' ([string]$m.texto) }
    elseif ($m.tipo -eq 'motivo_pausa') {
        $brain.pauseExplanation=[string]$m.texto
        $brain.pauseShown=[datetime]::Now
        Open-SlimeText 'Pausa depois da reunião' $brain.pauseExplanation
    }
    elseif ($m.tipo -eq 'motivo_curiosidade') {
        Open-SlimeText 'Minhas perguntas locais' ([string]$m.texto)
    }
    elseif ($m.tipo -eq 'projetos') {
        $brain.pauseExplanation=[string]$m.pausa
        $brain.pauseShown=[datetime]::Now
        $report=[string]$m.texto
        if ($q.refuge) { $report+="`n`n"+$q.refuge.Goals.Report() }
        Open-SlimeText 'Projetos' $report
    }
    elseif ($m.tipo -eq 'capitulos') { Open-SlimeText 'Capítulos' ([string]$m.texto) }
    elseif ($m.tipo -eq 'experimento') {
        $brain.experiment = if ($m.id) { $m } else { $null }
        if (-not $m.id) { $brain.trial = $null }
        if ($m.mostrar) { Open-SlimeText 'Experimentos' ([string]$m.texto) }
    }
    elseif ($m.tipo -eq 'delegacao') {
        if (-not $q.dormindo -and -not $brain.hidden) { Open-SlimeText 'Claude Code · texto externo' ([string]$m.texto) }
    }
    elseif ($m.tipo -eq 'acao') {
        if ($m.pedido) { Show-SlimeAction $m }
        elseif ($m.listar) { Open-SlimeText $(if ($m.rotina) { 'Rotinas de arquivos' } else { 'Confiança' }) ([string]$m.texto) }
        elseif ($m.local) {
            try {
                if ($q.dormindo -or $brain.hidden) { throw 'Ação bloqueada.' }
                Undo-SlimeLocalAction $m.local
                Say 'Ação desfeita.' 200 1
            } catch { Say $_.Exception.Message 250 1 }
        }
        else { Say ([string]$m.texto) 350 1 }
    }
    elseif ($m.tipo -eq 'trabalho') { Receive-SlimeTaskHelp $m }
    elseif ($m.tipo -eq 'placar') {
        if ($cv.Visibility -eq 'Collapsed') { return }
        # A pessoa pode ter começado a digitar enquanto a resposta vinha.
        if ($m.origem -in 'agenda','prazo','semana' -and (Test-SlimeOpinionBusy)) { return }
        if ($m.origem -eq 'semana' -and -not $q.world.weeklyReview) { return }
        if ($m.origem -eq 'agenda' -and (-not $brain.opinions -or -not $q.claude -or $q.privacidade -ne 'aberto' -or
            -not $q.observeTyping -or -not $q.observeWindow)) { return }
        Show-SlimeScore $m
    }
    elseif ($m.tipo -eq 'confirmado' -and $m.chave -eq 'dormindo') { $brain.askedAt = [DateTime]::MinValue }
    elseif ($m.tipo -eq 'intencao') {
        if ($m.pedido -and -not $brain.talks.ContainsKey([string]$m.pedido)) { return }
        Receive-SlimeIntention $m
    }
    elseif ($m.tipo -eq 'pensando') {
        if ($m.id) {
            if (-not $m.ligado) { Finish-SlimeTalk $m.id }
        } elseif (-not $brain.asked) {
            # Compatibilidade com o canal antigo, antes do primeiro pedido identificado.
            Set-SlimeThinking ([bool]$m.ligado)
        }
    }
    elseif ($m.tipo -eq 'energia') {
        $q.fuel = [double]$m.nivel; $today = [DateTime]::Now.ToString('yyyyMMdd')
        if ($q.claude -and $q.fuel -le 0 -and $brain.emptyDay -ne $today) { $brain.emptyDay = $today; Say 'Pensei demais hoje.' 240 1 }
    }
    elseif ($m.tipo -eq 'pagina') {
        $file = Join-Path $brainFolder 'dados\o-que-saiu.txt'
        [void][IO.Directory]::CreateDirectory((Split-Path $file))
        [IO.File]::WriteAllText($file, [string]$m.texto, [Text.UTF8Encoding]::new($true))
        Start-Process notepad.exe "`"$file`""
    }
}
# O cérebro só manda intenções; quem decide a hora é o corpo, e toda decisão vira uma linha com o motivo.
function Receive-SlimeIntention($m) {
    if ($m.quer -eq 'criar_lembrete') {
        $proposal = [string]$m.id
        if (-not $proposal -or $brain.reminderProposals.ContainsKey($proposal)) { return }
        if ($brain.reminderProposals.Count -ge 128) { $brain.reminderProposals.Clear() }
        $brain.reminderProposals[$proposal] = $true
        $savedId = $null
        try {
            $due=[DateTime]::ParseExact($m.quando, 'yyyy-MM-dd HH:mm', [Globalization.CultureInfo]::InvariantCulture)
            if (-not $m.pedido -or [string]::IsNullOrWhiteSpace($m.texto) -or $q.dormindo -or $cv.Visibility -eq 'Collapsed' -or $due -le [datetime]::Now) { throw 'Pedido, horário ou estado inválido.' }
            $savedId = Add-Rem $due ([string]$m.texto) -Verify
            if (-not $savedId) { throw 'Gravação sem identificador.' }
            $result='Lembrete salvo para '+$due.ToString('dd/MM HH:mm')+' · '+$m.texto
            $status='salvo'
        } catch {
            $result='Não consegui confirmar o lembrete · '+$m.texto
            $status='falhou'
        }
        Send-Brain @{tipo='reacao';id=$proposal;pedido=$m.pedido;quando=$m.quando;lembrete=$savedId;como=$status;motivo=$result}
        Add-SlimeIntention @{id=$m.id;pedido=[string]$m.pedido;quer='responder';text=$result;why='verifiquei a gravação';until=[datetime]::Now.AddMinutes(10);held=''} $null
        return
    }
    if (-not $m.texto -or $m.quer -notin 'responder','comentar','avisar') { return }
    $item = @{ id=$m.id; quer=$m.quer; text=[string]$m.texto; why=[string]$m.porque; until=[DateTime]::Now.AddSeconds([double]$m.validade); held=''
        origin=[string]$m.origem; ref=[string]$m.referencia; pedido=[string]$m.pedido }
    if ($m.vozes.Count -eq 4) { $item.voices=@($m.vozes) }
    # resposta ao que você acabou de pedir não espera atrás de um comentário
    Add-SlimeIntention $item $m
}
# O balão leva até 220 caracteres; o resto fica para o `conta mais`.
function Split-SlimeReply([string]$text) {
    if ($text.Length -le 220) { $brain.more = ''; return $text }
    $cut = $text.LastIndexOf(' ', 200); if ($cut -lt 1) { $cut = 200 }
    $brain.more = $text.Substring($cut).Trim()
    $text.Substring(0, $cut) + ' (conta mais)'
}
function Write-SlimeThought($i, [string]$how, [string]$reason) {
    $brain.thoughtAt = [DateTime]::Now
    $brain.thought = switch ($how) {
        'entregue' { 'Falei porque ' + $i.why + '.' }
        'vencida'  { "Quis falar ($($i.why)), mas a hora passou: venceu." }
        default    { "Quis falar ($($i.why)) e calei: $reason." }
    }
    $reaction=@{ tipo='reacao'; id=$i.id; como=$how; motivo=$reason }
    if ($i.origin -eq 'vigia') { $reaction.origem='vigia' }
    Send-Brain $reaction
}
function Update-SlimeCouncil {
    $council=$brain.council
    if (-not $council) { return }
    if ($q.quiet -or $q.dormindo -or $cv.Visibility -eq 'Collapsed') {
        $brain.council=$null
        return
    }
    if ($twin -and $q.fr -lt $council.next) { return }
    if ($council.index -gt 0 -and $bt.Text -ne $council.main) {
        $brain.council=$null
        return
    }
    if (-not $twin) { $council.index=3 }
    $line=$council.voices[$council.index]
    if ($council.index -eq 1) {
        $q.sayUntil=$q.fr-1
        Twin-Say $line 320
    } else {
        if ($twin) { $twin.sayUntil=$q.fr-1 }
        $q.commandSpeech=$true
        try { Say $line 320 2 } finally { $q.commandSpeech=$false }
        $council.main=$bt.Text
    }
    $council.index++
    $council.next=$q.fr+320*$q.speechDuration
    if ($council.index -eq 4) { $brain.council=$null }
}
function Update-SlimeIntentions([DateTime]$now) {
    Update-SlimeCouncil
    if (-not $brain.intentions.Count) { return }
    $i = Get-SlimeIntention $now
    if (-not $i) { return }
    $group=@($i)
    $speech=$i.text
    if ($i.origin -eq 'vigia' -and $i.event -eq 'mudanca') {
        $group=@(Get-SlimeWatchGroup $i)
        if ($group.Count -gt 1) { $speech='Páginas que mudaram: '+($group.ref -join ' · ') }
    }
    if ($cv.Visibility -eq 'Collapsed') {
        if ($i.quer -in 'avisar','responder') {
            $tray.ShowBalloonTip(8000, 'Slime', $speech, 'None')
            foreach ($item in $group) { Complete-SlimeIntention $item $now 'avisei pelo Windows' }
            return
        }
        $reason = 'estou escondido'
    } else {
        if ($i.voices -and $twin -and -not $q.quiet -and -not $q.dormindo) {
            $brain.council=@{voices=$i.voices;index=0;next=0;main=''}
            $brain.more=''
            Update-SlimeCouncil
            Complete-SlimeIntention $i $now
            return
        }
        if ($i.voices -and -not $i.split) {
            $i.text=($i.voices[3],$i.voices[0],$i.voices[1],$i.voices[2]) -join ' '
        }
        # resposta a pedido seu tem a prioridade de um comando
        if ($i.quer -eq 'responder') { $q.commandSpeech = $true; if (-not $i.split) { $i.text = Split-SlimeReply $i.text; $i.split = $true } }
        $delivery=[guid]::NewGuid().ToString('N')
        if ($group.Count -eq 1) { $speech=$i.text }
        try { Say $speech $(if ($i.quer -eq 'responder') { 600 } else { 300 }) $(if ($i.quer -eq 'avisar') { 1 } else { 0 }) $delivery -generated } finally { $q.commandSpeech = $false }
        if ($q.speechDelivery -ceq $delivery) {
            foreach ($item in $group) { Complete-SlimeIntention $item $now }
            return
        }
        $reason = if ($q.quiet) { 'estava em silêncio ou foco' } elseif ($senses -and $senses.Typing) { 'você digitava' } else { 'não era hora de falar' }
    }
    if ($i.held -ne $reason) { $i.held = $reason; Write-SlimeThought $i 'segurada' $reason }
}
function Clear-SlimeTalks {
    if ($brain.talks) { $brain.talks.Clear() }
    Set-SlimeThinking $false
    if ($life) { $life.CancelThinking() }
    foreach ($item in @($brain.intentions)) {
        if ($item.pedido) { $brain.intentions.Remove($item) }
    }
}
function Set-SlimeBrainSleep([bool]$asleep) {
    $q.dormindo = $asleep
    if ($asleep) { Reset-SlimeWeather; Clear-SlimeTalks }
    if (-not $brain.channel) { return }
    $brain.askedAt = [DateTime]::Now
    Send-Brain @{ tipo='ajuste'; chave='dormindo'; valor=$asleep }
}
function Update-SlimeCuriosity($model,$moment,[bool]$available,[bool]$typingAllowed) {
    $last=$brain.localForecast
    $brain.localForecast=$null
    $wasAway=$brain.wasAway
    $away=$moment.State[28] -ge .5
    $enabled=$brain.curiosityStudy -and $brain.ready -and -not $q.quiet -and -not ($moment.Flags -band 2)
    $brain.wasAway=$enabled -and $typingAllowed -and $away
    $allowed=$enabled -and $available -and -not $away
    if ($allowed -and $last -and [object]::ReferenceEquals($model,$last.model) -and
        ($last.topic -ne 'retorno' -or $typingAllowed)) {
        $elapsed=($moment.Time-$last.time).TotalSeconds
        if ($elapsed -gt 0 -and $elapsed -le 60) {
            Send-Brain @{tipo='curiosidade_local';alvo=$last.topic;previsto=$last.expected
                observado=[double]$moment.State[$last.index];discordancia=$last.spread}
        }
    }
    if (-not $model -or $moment.Act -ge 24 -or ($moment.Flags -band 2) -or $q.quiet) { return }
    $target=-1
    if ($allowed -and $model.RealTransitions -gt 0) {
        if ($wasAway -and $typingAllowed) { $target=21; $topic='retorno' }
        elseif ($moment.Act -in 0,5,6) { $target=5; $topic='salto' }
    }
    $estimate=$model.Forecast($moment.State,$moment.Act,$target)
    $mind.NoticeNovelty($estimate.Novelty)
    if ($available) {
        $brain.novelty=[math]::Min(.1,$estimate.Novelty)
        $brain.noveltyAt=[DateTime]::Now
    }
    # Durante a verificação também precisamos dos casos com baixa discordância.
    if ($target -lt 0) { return }
    if ($topic -eq 'salto') {
        if ($brain.lastHopStudy -and ($moment.Time-$brain.lastHopStudy).TotalSeconds -lt 60) { return }
        $brain.lastHopStudy=$moment.Time
    }
    $brain.localForecast=@{model=$model;index=$target;topic=$topic;time=$moment.Time
        expected=[math]::Max(0.0,[math]::Min(1.0,$estimate.Expected));spread=$estimate.Spread}
}

function Update-SlimeMeetingPause([datetime]$now) {
    if (-not $brain.pauseStudy -or -not $brain.ready -or -not $senses -or -not $q.observeWindow -or
        -not $q.observeTyping -or $q.dormindo -or $brain.hidden -or $q.manualQuiet -or
        ($q.quiet -and $q.ctx -ne 'meet') -or $q.hiddenUntil -gt $now -or
        $q.pomo -eq 'work' -or $q.st -eq 'focus' -or $q.ctx -eq 'video') {
        $brain.afterMeeting=$null
        return
    }
    $sample=$brain.afterMeeting
    if ($sample -and ($now -lt $sample.last -or ($now-$sample.last).TotalSeconds -gt 10)) {
        $brain.afterMeeting=$sample=$null
    }
    if ($q.ctx -eq 'meet') {
        if (-not $sample) {
            $brain.afterMeeting=@{start=$now;last=$now;left=$null;activity=$null;confirmed=$false}
        } else {
            $sample.last=$now
            $sample.left=$sample.activity=$null
            $sample.confirmed=$false
        }
        return
    }
    if (-not $sample) { return }
    $sample.last=$now
    if (-not $sample.left) {
        if (($now-$sample.start).TotalSeconds -lt 60) { $brain.afterMeeting=$null; return }
        $sample.left=$now
    }
    if (($now-$sample.left).TotalMinutes -gt 30) { $brain.afterMeeting=$null; return }
    if ($q.ctx -notin 'doc','sheet','code' -or $senses.IdleSeconds -gt 3) {
        $sample.activity=$null
        return
    }
    if (-not $sample.activity) { $sample.activity=$now }
    if (($now-$sample.activity).TotalSeconds -lt 10 -or ($now-$sample.left).TotalSeconds -lt 30) { return }
    $brain.afterMeeting=$null
    $seconds=[int][math]::Round(($sample.activity-$sample.left).TotalSeconds)
    Send-Brain @{tipo='pausa_local';segundos=$seconds;confirmado=[bool]$sample.confirmed}
}

# 1 vez por segundo
function Update-SlimeBrain {
    if ($q.fileRequest -and [DateTime]::Now -gt $q.fileRequest.until) { Close-SlimeFile }
    if ($q.taskUI -and $q.taskUI.request -and [DateTime]::Now -gt $q.taskUI.request.until) {
        Clear-SlimeTaskProposal
        $q.taskUI.status.Text='O prazo da consulta venceu. Tente de novo.'
    }
    if ($brain.gaveUp -or -not [IO.File]::Exists((Join-Path $brainFolder '__main__.py'))) { return }
    $now = [DateTime]::Now
    $p = $brain.process
    if ($p -and -not $p.HasExited) {
        if (-not $brain.ready -and ($now - $brain.since).TotalSeconds -gt 15) { $p.Kill(); return }   # nunca conectou
        if ($brain.askedAt -ne [DateTime]::MinValue -and ($now - $brain.askedAt).TotalSeconds -gt 2) {
            # não ouviu o "dorme": encerra e volta já dormindo, sem contar como queda
            $p.Kill(); [void]$p.WaitForExit(2000); Stop-SlimeBrain
            if ($brain.starts.Count) { $brain.starts.RemoveAt($brain.starts.Count - 1) }
            return
        }
    } else {
        Stop-SlimeBrain
        foreach ($old in @($brain.starts | Where-Object { ($now - $_).TotalMinutes -ge 60 })) { $brain.starts.Remove($old) }
        if ($brain.starts.Count -ge 4) { $brain.gaveUp = $true; Add-SlimeDiary 'Meu cérebro caiu demais. Desisti até a próxima vez.'; return }
        [void]$brain.starts.Add($now); Start-SlimeBrain
        return
    }
    $line = $null
    while ($brain.channel.TryRead([ref]$line)) {
        try { Receive-SlimeMessage (ConvertFrom-Json $line) } catch { Log-Err 'Receive-SlimeMessage' $_ }
    }
    if ($brain.ready) { Update-SlimePauseIntentions $now }
    Update-SlimeIntentions $now
    if ($q.world.city) { Update-SlimeWeather $now }
    if ($brain.ready -and $q.internet -and -not $q.dormindo -and $now -ge $brain.watchAt) {
        $brain.watchAt = $now.AddMinutes(5)
        Send-Brain @{tipo='vigias';acao='verificar'}
    }
    if ($brain.ready -and $q.world.weeklyReview) { Update-SlimeWeeklyReview $now }
    if ($brain.ready -and $now -ge $brain.checkAt -and -not (Test-SlimeOpinionBusy)) {
        $brain.checkAt = $now.AddMinutes(1)
        Send-Brain @{ tipo='opiniao'; acao='vencidas' }
        if ($brain.opinions -and $q.claude -and $q.privacidade -eq 'aberto' -and $q.observeTyping -and $q.observeWindow) {
            $task = $q.tasks | Where-Object { -not $_.completed -and $_.adiadaAte -le $now.ToString('yyyyMMdd') } | Select-Object -First 1
            $key = $now.ToString('yyyyMMdd') + '|' + $task.text
            if ($task.text -and $key -ne $brain.lastTask) {
                $brain.lastTask=$key
                Send-Brain @{ tipo='opiniao'; acao='sugerir'; tarefa=[string]$task.text }
            }
        }
    }
    if ($brain.pauseStudy) { Update-SlimeMeetingPause $now }
    $today = $now.ToString('yyyyMMdd')
    if ($brain.trial -and $brain.trial.until -lt $now) { $brain.trial = $null }
    if ($brain.ready -and $brain.chapterDay -ne $today) {
        $null = Get-SlimeUndo
        $brain.chapterDay = $today
        Send-Brain @{tipo='sentido';que='dia';carater=$mind.Character}
    }
    if ($senses -and $senses.IdleSeconds -ge 300 -and $brain.idleDay -ne $today) {
        $brain.idleDay = $today
        Send-Brain @{ tipo='sentido'; que='ocioso'; curioso=(-not $brain.curiosityStudy -and $brain.novelty -ge .05 -and ($now-$brain.noveltyAt).TotalMinutes -lt 10) }
    }
    if ($senses -and $senses.IdleSeconds -ge 1800 -and $brain.awayDay -ne $today) { $brain.awayDay = $today; Send-Brain @{ tipo='sentido'; que='ausente' } }
    if ($brain.ready -and ($q.tasks -or $brain.agenda)) {
        # fica na máquina: só vai ao Claude em `privacidade aberto`
        $lembretes = @(Get-SlimePending $rem | ForEach-Object { '{0:yyyy-MM-dd HH:mm} {1}' -f $_.due, $_.text })
        $tarefas = @($q.tasks | Where-Object { -not $_.completed } | ForEach-Object { [string]$_.text })
        $sign = ($lembretes + '|' + $tarefas) -join "`n"
        if ($sign -ne $brain.agenda) { $brain.agenda = $sign; Send-Brain @{ tipo='agenda'; lembretes=$lembretes; tarefas=$tarefas } }
    }
    $hidden = $cv.Visibility -eq 'Collapsed'
    if ($hidden -ne $brain.hidden) { Clear-SlimeTalks; $brain.hidden = $hidden; Send-Brain @{ tipo='ajuste'; chave='escondido'; valor=$hidden } }
}
function Reset-SlimeWeather {
    $q.cityWeather = $null
    $brain.weatherId = ''
    $brain.weatherAt = [DateTime]::MinValue
}

function Update-SlimeWeather([DateTime]$now) {
    if (-not $q.weather -or -not $q.internet -or $q.dormindo) { Reset-SlimeWeather; return }
    if (-not $brain.ready -or $now -lt $brain.weatherAt) { return }
    $brain.weatherId = [guid]::NewGuid().ToString('N')
    $brain.weatherAt = $now.AddMinutes(30)
    Send-Brain @{tipo='clima';cidade=$q.world.city;id=$brain.weatherId}
}

function Update-SlimeWeeklyReview([DateTime]$now) {
    if ($now.DayOfWeek -ne 'Monday' -and ($now.DayOfWeek -ne 'Friday' -or $now.Hour -lt $q.world.endHour)) { return }
    $day = $now.ToString('yyyyMMdd')
    if ($brain.weeklyDay -eq $day -or (Test-SlimeOpinionBusy)) { return }
    $start = $now.AddDays($(if ($now.DayOfWeek -eq 'Monday') { -7 } else { -4 })).ToString('yyyyMMdd')
    $tasks = @(foreach ($task in $q.tasks) {
        if ($task.completed -and $task.completedDay -lt $start) { continue }
        $name = [string]$task.text
        @{ text=$name.Substring(0,[math]::Min(90,$name.Length)); completed=[bool]$task.completed
           criada=[string]$task.criada; completedDay=[string]$task.completedDay; atividade=[string]$task.atividade; gasto=[double]$task.gasto
           adiada=[int]$task.adiada; adiadaAte=[string]$task.adiadaAte; priority=[string]$task.priority }
    })
    $message = @{ v=1; tipo='opiniao'; acao='semana'; expediente=[int]$q.world.endHour; tarefas=$tasks }
    $json = ConvertTo-Json -InputObject $message -Compress -Depth 4
    while ([Text.Encoding]::UTF8.GetByteCount($json) -gt 65000) {
        $message.parcial = $true
        $message.tarefas = @($message.tarefas | Select-Object -First ([int]($message.tarefas.Count / 2)))
        $json = ConvertTo-Json -InputObject $message -Compress -Depth 4
    }
    if ($brain.channel.Send($json)) { $brain.weeklyDay = $day }
}

function Test-SlimeOpinionBusy {
    $q.quiet -or $q.dormindo -or $q.pomo -eq 'work' -or $q.st -eq 'focus' -or $q.ctx -eq 'meet' -or
        $q.asking -or $q.drag -or $q.st -in 'toy','blend' -or $cv.Visibility -eq 'Collapsed' -or
        ($senses -and $senses.Typing) -or ($brain.score -and $brain.score.IsVisible)
}

function New-SlimeVote($row, $id, $action, $value, $label, $selected) {
    $button = [Windows.Controls.Button]::new()
    $button.Content = $label; $button.Padding = [Windows.Thickness]::new(9,4,9,4)
    $button.Margin = [Windows.Thickness]::new(0,3,6,2)
    $button.Tag = @{ tipo='opiniao'; acao=$action; id=$id; valor=$value }
    $button.IsEnabled = -not $selected
    $button.Add_Click({
        param($sender, $event)
        Send-Brain $sender.Tag
        foreach ($other in $sender.Parent.Children) {
            if ($other.Tag.acao -eq $sender.Tag.acao) {
                $other.IsEnabled = ($other -ne $sender -and $sender.Tag.acao -eq 'util')
                $other.Content = ([string]$other.Content).TrimEnd(' ', '✓')
            }
        }
        $sender.Content = [string]$sender.Content + ' ✓'
    })
    [void]$row.Children.Add($button)
}

function Show-SlimeScore($m) {
    if ($brain.score) { $brain.score.Close() }
    $panel = [Windows.Window]::new(); $brain.score=$panel
    $panel.Title = 'Slime · Opiniões'; $panel.Width=440; $panel.SizeToContent='Height'
    $panel.MaxHeight=[math]::Min(610,[Windows.SystemParameters]::WorkArea.Height-24)
    $panel.WindowStartupLocation='CenterScreen'; $panel.Background=Brush '#F6F7FC'
    $panel.ShowActivated=($m.origem -in 'pedido','placar')
    $scroll=[Windows.Controls.ScrollViewer]::new(); $scroll.VerticalScrollBarVisibility='Auto'
    $stack=[Windows.Controls.StackPanel]::new(); $stack.Margin=[Windows.Thickness]::new(16)
    $scroll.Content=$stack; $panel.Content=$scroll
    if ($m.origem -eq 'placar') {
        $summary=[Windows.Controls.TextBlock]::new(); $summary.TextWrapping='Wrap'; $summary.FontSize=15
        $summary.Text="$($m.total) opiniões · $($m.acertos) acertos em $($m.conferidas) conferidas`n$($m.uteis) úteis · $($m.irritantes) irritantes"
        if ($m.total -gt 10) { $summary.Text+="`nPágina $($m.pagina) de $([math]::Ceiling($m.total/10)). Use placar seguido do número da página." }
        [void]$stack.Children.Add($summary)
    }
    foreach ($o in $m.itens) {
        $card=[Windows.Controls.Border]::new(); $card.Background=Brush '#FFFFFF'; $card.CornerRadius=[Windows.CornerRadius]::new(9)
        $card.Padding=[Windows.Thickness]::new(14); $card.Margin=[Windows.Thickness]::new(0,8,0,0)
        $body=[Windows.Controls.StackPanel]::new(); $card.Child=$body; [void]$stack.Children.Add($card)
        $confidence=if ($o.calibrada) { "($($o.acertos) de $($o.conferidas) no assunto)" } else { 'estimada' }
        $heading=if ($o.vencida) { 'Acertei?' } else { [string]$o.assunto }
        $title=[Windows.Controls.TextBlock]::new(); $title.Text="$heading  ·  $($o.certeza)% de certeza $confidence"
        if ($o.semanal -and -not $o.calibrada) { $title.Text="$heading  ·  Aposta local" }
        $title.FontWeight='SemiBold'; $title.Foreground=Brush '#305F5B'; $title.TextWrapping='Wrap'
        [void]$body.Children.Add($title)
        $reason = if ($o.semanal) { $o.motivo } else { "Porque $($o.motivo)" }
        foreach ($line in @($o.tese, $reason, "Eu faria assim: $($o.faria)", "$($o.conferir_em) · $($o.como_conferir)")) {
            $block=[Windows.Controls.TextBlock]::new(); $block.Text=[string]$line; $block.TextWrapping='Wrap'
            $block.FontSize=14; $block.Margin=[Windows.Thickness]::new(0,6,0,2)
            [void]$body.Children.Add($block)
        }
        $row=[Windows.Controls.WrapPanel]::new(); [void]$body.Children.Add($row)
        if ($o.vencida) {
            New-SlimeVote $row $o.id 'resultado' $true 'Acertou' $false
            New-SlimeVote $row $o.id 'resultado' $false 'Errou' $false
        } elseif ($o.resultado) {
            $result=[Windows.Controls.TextBlock]::new(); $result.Text="Resultado: $($o.resultado)"
            [void]$body.Children.Add($result)
        }
        New-SlimeVote $row $o.id 'util' $true 'Útil' ($null -ne $o.util -and $o.util -eq 1)
        New-SlimeVote $row $o.id 'util' $false 'Irritante' ($null -ne $o.util -and $o.util -eq 0)
    }
    $panel.Add_Closed({ $brain.score=$null })
    $panel.Show()
    foreach ($o in $m.itens) { if ($o.vencida) { Send-Brain @{ tipo='opiniao'; acao='mostrei'; id=$o.id } } }
}

function Get-SlimeLocalContext {
    $today=[datetime]::Today
    $agenda=@($rem | Where-Object { $_.status -in 'pending','scheduled','snoozed' -and $_.due -ge $today -and $_.due -lt $today.AddDays(2) } |
        Sort-Object due | ForEach-Object { @{dia=$_.due.ToString('yyyy-MM-dd');hora=$_.due.ToString('HH:mm');texto=[string]$_.text} })
    $tasks=@($q.tasks | Where-Object { -not $_.completed -and $_.adiadaAte -le $today.ToString('yyyyMMdd') } |
        Sort-Object @{Expression={switch ($_.priority) {'Alta' {0} 'Normal' {1} default {2}}}} |
        ForEach-Object { @{texto=[string]$_.text;minutos=[int]$_.previsto} })
    @{agenda=$agenda;tarefas=$tasks}
}
function Send-SlimeTalk([string]$text, [string]$mode='conversa') {
    $brain.council=$null
    if (-not $brain.channel) { Say 'Sem o cérebro, não converso.' 220 1; return }
    $brain.asked++
    $message=@{ tipo='fala'; id="f$($brain.asked)"; texto=$text; modo=$mode }
    if ($mode -eq 'local' -or $mode -eq 'conversa') {
        if (-not $q.claude) { $message.modo='local' }
        $message.contexto=Get-SlimeLocalContext
        $message.v=1
        $json=ConvertTo-Json -InputObject $message -Compress -Depth 5
        if ([Text.Encoding]::UTF8.GetByteCount($json) -ge 65535) { Say 'A agenda e as tarefas excedem o limite do canal. Consulte as listas diretamente.' 240 1; return }
    }
    $brain.talks[$message.id]=$true
    Set-SlimeThinking $true
    Send-Brain $message
}
function Show-SlimeAction($m) {
    if ($q.actionWindow) { $q.actionWindow.Close() }
    $type=if ($m.delegar) { 'delegar' } else { 'acao' }
    $action=if ($m.rotina) { 'rotina_autorizar' } elseif ($m.confianca) { 'conceder' } else { 'confirmar' }
    if ($cv.Visibility -eq 'Collapsed' -or $q.quiet -or $q.dormindo) {
        Send-Brain @{tipo=$type;acao=$action;id=$m.id;sim=$false}
        return
    }
    $panel = [Windows.Window]::new()
    $panel.Title='Confirmar ação'; $panel.Width=460; $panel.SizeToContent='Height'
    if ($m.rotina) { $panel.Title='Autorizar rotina de arquivos' }
    $panel.ShowActivated=$false; $panel.WindowStartupLocation='CenterScreen'
    $body=[Windows.Controls.StackPanel]::new(); $body.Margin=[Windows.Thickness]::new(16)
    $text=[Windows.Controls.TextBlock]::new(); $text.TextWrapping='Wrap'
    $text.Text="$($m.texto)`n`nA confirmação vence em 10 minutos."
    [void]$body.Children.Add($text)
    $row=[Windows.Controls.WrapPanel]::new()
    [void]$body.Children.Add($row)
    $timer=[Windows.Threading.DispatcherTimer]::new()
    $timer.Interval=[TimeSpan]::FromMinutes(10)
    $timer.Tag=$panel
    $timer.Add_Tick({ param($sender,$e) $sender.Tag.Close() })
    $panel.Tag=@{tipo=$type;id=$m.id;sim=$false;timer=$timer;acao=$action}
    $approve=if ($m.rotina) { 'Autorizar rotina' } else { 'Fazer' }
    foreach ($label in $approve,'Não') {
        $button=[Windows.Controls.Button]::new()
        $button.Content=$label; $button.Margin=[Windows.Thickness]::new(0,12,10,0)
        $button.Padding=[Windows.Thickness]::new(15,6,15,6)
        $button.Add_Click({
            param($sender,$event)
            $window=[Windows.Window]::GetWindow($sender)
            $window.Tag.sim=$sender.Content -in 'Fazer','Autorizar rotina' -and -not $q.quiet -and -not $q.dormindo -and $cv.Visibility -ne 'Collapsed'
            $window.Close()
        })
        [void]$row.Children.Add($button)
    }
    $panel.Add_PreviewKeyDown({param($sender,$e) if ($e.Key -eq 'Return') { $e.Handled=$true } })
    $panel.Add_Closed({
        param($sender,$e)
        $sender.Tag.timer.Stop()
        $q.actionWindow=$null
        Send-Brain @{tipo=$sender.Tag.tipo;acao=$sender.Tag.acao;id=$sender.Tag.id;sim=$sender.Tag.sim}
    })
    $q.actionWindow=$panel; $panel.Content=$body
    $panel.Show()
    $timer.Start()
}

function Clear-SlimeGoogleAgenda {
    if ($q.googleAgenda) {
        $q.googleAgenda.Content.Text = ''
        $q.googleAgenda.Close()
        $q.googleAgenda = $null
    }
}

function Invoke-SlimeGoogleAgenda([string]$action) {
    if (-not $brain.channel) { Say 'Preciso do cérebro local para acessar o Google Agenda.' 200 1; return }
    if ($action -eq 'desligar') {
        Clear-SlimeGoogleAgenda
        Send-Brain @{tipo='google_agenda';acao='desligar'}
        return
    }
    if (-not $q.internet -or $q.dormindo -or $cv.Visibility -eq 'Collapsed') {
        Say 'Use internet on e deixe o Slime visível e acordado.' 250 1
        return
    }
    $msg = @{tipo='google_agenda';acao=$action}
    if ($action -eq 'conectar') {
        $file = [Microsoft.Win32.OpenFileDialog]::new()
        $file.Title = 'Google Agenda · Cliente OAuth para computador · Somente leitura'
        $file.Filter = 'Cliente OAuth (*.json)|*.json'
        if ($file.ShowDialog() -ne $true) { return }
        $msg.caminho = $file.FileName
        Say 'Autorize somente a leitura no navegador. Se aparecer permissão de edição, cancele.' 400 1
    }
    Send-Brain $msg
}

function Invoke-SlimeBrainCommand([string]$text) {
    $t = $text.Trim()
    if ($t -match '^caderno(\s+limpar)?$') {
        if ($Matches[1]) { Clear-SlimeNotebook; Say 'Esqueci o que aprendi no quarto.' 220 1 }
        else { Open-SlimeText 'Caderno · o que achei e o que aconteceu' (Format-SlimeNotebook) }
        return $true
    }
    if ($t -match '^lembran[cç]as (da fam[ií]lia|do filho)$|^(compartilhar|revogar) lembran[cç]a ([1-9]\d{0,8})(?:\s+(\S+))?$') {
        $command=$Matches[2]; $number=$Matches[3]; $topic=$Matches[4]
        if (-not $brain.channel) { Say 'Preciso do cérebro local para isso.' 200 1 }
        elseif (-not $command) {
            $action=if ($Matches[1] -eq 'do filho') { 'consultar' } else { 'listar' }
            Send-Brain @{tipo='linhagem';acao=$action}
        } elseif (($command -eq 'compartilhar') -ne [bool]$topic) {
            Say 'Use compartilhar lembrança 7 música ou revogar lembrança 7.' 280 1
        } else {
            Send-Brain @{tipo='linhagem';acao=$command;id=[int]$number;tema=$topic}
        }
        return $true
    }
    if ($t -match '^curiosidade\??$|^por\s*qu[eê] (?:a |essa )?curiosidade\??$') {
        if ($brain.channel) { Send-Brain @{tipo='projetos';acao='curiosidade'} }
        else { Say 'Preciso do cérebro local para isso.' 200 1 }
        return $true
    }
    if ($t -match '^fim (?:da )?reuni[aã]o$') {
        if ($brain.pauseStudy -and $brain.afterMeeting.left -and $q.observeWindow -and $q.observeTyping) {
            $brain.afterMeeting.confirmed=$true
            Say 'Marquei o fim desta reunião. Vou aguardar a próxima atividade.' 260 1
        } else { Say 'Ainda não detectei uma saída de reunião para confirmar.' 220 1 }
        return $true
    }
    if ($t -match '^(?:por\s*qu[eê] (?:a |essa )?pausa\??|projetos esquecer pausa)$') {
        if (-not $brain.channel) { Say 'Preciso do cérebro local.' 200 1; return $true }
        $action=if ($t -eq 'projetos esquecer pausa') {'apagar_pausa'} else {'motivo_pausa'}
        $brain.pauseExplanation=''
        if ($action -eq 'apagar_pausa') { $brain.pauseStudy=$false; $brain.afterMeeting=$null }
        Send-Brain @{tipo='projetos';acao=$action}
        return $true
    }
    if ($t -match '^(delegar|mcp)\b') {
        if (-not $brain.channel) { Say 'Preciso do cérebro local.' 200 1; return $true }
        if ($t -eq 'delegar cancelar' -or $t -eq 'mcp revogar') {
            if ($q.actionWindow -and $q.actionWindow.Tag.tipo -eq 'delegar') { $q.actionWindow.Close() }
            if ($t -eq 'delegar cancelar') { Send-Brain @{tipo='delegar';acao='cancelar'} }
            else { Send-Brain @{tipo='mcp';acao='revogar'} }
        } elseif ($t -match '^mcp autorizar\s+(.+)$') {
            $subject=$Matches[1].Trim()
            if ([Windows.MessageBox]::Show("Permitir que o Claude Code consulte seus fatos sobre «$subject»? Eles podem sair do computador.",'Claude Code','YesNo','Question','No') -eq 'Yes') {
                Send-Brain @{tipo='mcp';acao='autorizar';assunto=$subject}
            }
        } elseif ($t -match '^delegar\s+(.+?)\s*\|\s*(.+)$') {
            Send-Brain @{tipo='delegar';acao='propor';pasta=$Matches[1].Trim();texto=$Matches[2].Trim()}
        } else { Say 'Use delegar pasta | pergunta, delegar cancelar, mcp autorizar assunto ou mcp revogar.' 320 1 }
        return $true
    }
    if ($t -match '^(?:plano\s+|(?:planejar|organize)\s+(?:minha\s+)?tarde\??$)') {
        Show-SlimePlan $t
        return $true
    }
    if ($t -match '^google agenda(?:\s+(conectar|desligar|atualizar))?$') {
        $action = if ($Matches[1] -in 'conectar','desligar') { $Matches[1].ToLowerInvariant() } else { 'ler' }
        Invoke-SlimeGoogleAgenda $action
        return $true
    }
    if ($t -match '^abrir\s+(?:(programa|p[aá]gina)\s+)?(.+)$') {
        $destino = $Matches[2].Trim()
        $pagina = $Matches[1] -match '^p[aá]gina$' -or (-not $Matches[1] -and $destino -match '^https://')
        if (-not $brain.channel) { Say 'Preciso do cérebro local para confirmar a abertura.' 200 1; return $true }
        if ($q.quiet -or $q.dormindo -or $cv.Visibility -eq 'Collapsed') { Say 'Volte ao modo normal para confirmar.' 200 1; return $true }
        $acao = if ($pagina) { 'abrir_pagina' } else { 'abrir_programa' }
        Send-Brain @{tipo='acao';acao=$acao;alvo=$destino}
        return $true
    }
    if (Invoke-SlimeLocalAction $t) { return $true }
    if ($t -match '^cap[ií]tulos$') {
        if ($brain.channel) { Send-Brain @{tipo='capitulos'} }
        else { Say 'Preciso do cérebro local para os capítulos.' 200 1 }
        return $true
    }
    if ($t -match '^projetos(?:\s+(on|off)|\s+vetar\s+([0-9]+)|\s+responder\s+([0-9]+)\s+(.+))?$') {
        if ($Matches[1] -and $q.refuge) { Set-SlimeGoalsEnabled ($Matches[1] -eq 'on') }
        if (-not $brain.channel) {
            if ($q.refuge -and -not ($Matches[2] -or $Matches[3])) { Show-SlimeGoals }
            else { Say 'Preciso do cérebro local para isso.' 200 1 }
            return $true
        }
        if ($Matches[1]) {
            $brain.pauseStudy=$Matches[1] -eq 'on'
            $brain.curiosityStudy=$brain.pauseStudy
            $brain.localForecast=$null
            $brain.wasAway=$false
            $brain.lastHopStudy=[datetime]::MinValue
            $brain.afterMeeting=$null
            $brain.pauseExplanation=''
            Send-Brain @{tipo='ajuste';chave='projetos';valor=$brain.pauseStudy}
            Say $(if ($brain.curiosityStudy) { 'Projetos ligados. Digite curiosidade para ver o que estou investigando.' }
                else { 'Pausei as investigações locais e os projetos desta sessão.' }) 260 1
        } elseif ($Matches[2]) {
            $brain.afterMeeting=$null
            Send-Brain @{tipo='projetos';acao='veto';id=$Matches[2]}
        }
        elseif ($Matches[3]) { Send-Brain @{tipo='projetos';acao='responder';id=$Matches[3];texto=$Matches[4]} }
        else { Send-Brain @{tipo='projetos';acao='listar'} }
        return $true
    }
    if ($t -match '^(experimentos(?:\s+iniciar)?|para)$' -and ($t -ne 'para' -or $brain.experiment)) {
        if (-not $brain.channel) { Say 'Preciso do cérebro local para isso.' 200 1; return $true }
        $acao = if ($t -eq 'para') { $brain.experiment=$null; $brain.trial=$null; 'parar' }
                elseif ($t -eq 'experimentos') { 'listar' } else { 'iniciar' }
        Send-Brain @{tipo='experimento';acao=$acao}
        return $true
    }
    if ($t -match '^rotinas$|^rotina\s+(criar|prever|executar|revogar|desfazer)\s+(.+)$') {
        if (-not $brain.channel) { Say 'Preciso do cérebro local para isso.' 200 1; return $true }
        $verb=$Matches[1]; $argument=$Matches[2]
        if ($q.actionWindow) { $q.actionWindow.Close() }
        if ($verb -in 'prever','executar','desfazer' -and ($q.quiet -or $q.dormindo -or $cv.Visibility -eq 'Collapsed')) {
            Say 'Deixe o Slime visível e acordado para usar a rotina.' 240 1
            return $true
        }
        if (-not $verb) { Send-Brain @{tipo='acao';acao='rotina_listar'} }
        elseif ($verb -eq 'criar' -and $argument -match '^([^|]+)\|([^|]+)\|\s*(\.\w+)\s*\|\s*(\d{1,2})\s*\|\s*(\d{1,2})$') {
            Send-Brain @{tipo='acao';acao='rotina_propor';pasta=$Matches[1].Trim();subpasta=$Matches[2].Trim()
                extensao=$Matches[3];limite=[int]$Matches[4];dias=[int]$Matches[5]}
        } elseif ($verb -ne 'criar' -and $argument -match '^[a-f0-9]{8}$') {
            Send-Brain @{tipo='acao';acao="rotina_$verb";id=$argument.ToLowerInvariant()}
        } else { Say 'Use rotina criar pasta | subpasta | .pdf | limite diário | dias. Consulte rotinas.' 350 1 }
        return $true
    }
    if ($t -match '^confian[cç]a(?:\s+revogar\s+(.+))?$') {
        if (-not $brain.channel) { Say 'Preciso do cérebro local para isso.' 200 1; return $true }
        if ($Matches[1]) {
            $alvo = $Matches[1].Trim()
            if ($q.actionWindow) { $q.actionWindow.Close() }
            Send-Brain @{tipo='delegar';acao='cancelar'}
            Send-Brain @{tipo='acao';acao='revogar';alvo=$alvo;todas=($alvo -eq 'todas')}
        }
        else { Send-Brain @{tipo='acao';acao='confianca'} }
        return $true
    }
    if ($t -match '^(desfaz|(?:mover|renomear)\s+(.+?)\s+->\s+(.+))$') {
        if (-not $brain.channel) { Say 'Preciso do cérebro local para isso.' 200 1; return $true }
        if ($Matches[2]) { Send-Brain @{tipo='acao';acao='propor';origem=$Matches[2];destino=$Matches[3]} }
        else {
            $last = Get-SlimeUndo | Select-Object -First 1
            Send-Brain @{tipo='acao';acao='desfaz';local=$last.BaseName}
        }
        return $true
    }
    if ($t -match '^(vigias|vigiar\s+(sim|n[aã]o)|vigiar\s+remover\s+(.+)|me avisa quando\s+(.+))$') {
        if (-not $brain.channel) { Say 'Preciso do cérebro local para vigiar páginas.' 200 1; return $true }
        if ($Matches[4]) {
            $url = $Matches[4].Trim()
            $brain.watchRequest = $null
            if ($url -notlike 'https://*' -or $url.Length -gt 500) {
                Say 'Informe o endereço público. Exemplo: me avisa quando https://exemplo.org/noticias' 350 1
            } else {
                $brain.watchRequest = @{url=$url;until=[DateTime]::Now.AddMinutes(10)}
                Open-SlimeText 'Confirmar vigia' ("Vou acompanhar o texto desta página quando a internet estiver ligada.`n`n$url`n`nDigite vigiar sim ou vigiar não. A confirmação vale por 10 minutos.")
            }
        } elseif ($Matches[3]) {
            $url=$Matches[3].Trim()
            Revoke-SlimeIntention 'vigia' $url
            Send-Brain @{tipo='vigias';acao='remover';url=$url}
        } elseif ($Matches[2]) {
            $request = $brain.watchRequest
            $brain.watchRequest = $null
            if ($Matches[2] -ne 'sim') { Say 'Vigia cancelado.' 160 1 }
            elseif ($request -and $request.until -gt [DateTime]::Now) {
                $brain.revokedWatches=@($brain.revokedWatches | Where-Object { $_ -cne $request.url })
                Send-Brain @{tipo='vigias';acao='adicionar';url=$request.url}
                $brain.watchAt = [DateTime]::MinValue
            } else { Say 'A confirmação venceu. Informe o endereço de novo.' 200 1 }
        } else { Send-Brain @{tipo='vigias';acao='listar'} }
        return $true
    }
    if ($t -match '^(assuntos|computador)(\s+(on|off))?$|^assuntos\s+apagar\s+(\d+|tudo)$') {
        if (-not $brain.channel) { Say 'Preciso do cérebro local para isso.' 200 1; return $true }
        if ($Matches[4]) { Send-Brain @{tipo='saber';acao='apagar';qual=$Matches[4]} }
        elseif ($Matches[3]) {
            Send-Brain @{tipo='saber';acao='ligar';chave=$Matches[1];valor=($Matches[3] -eq 'on')}
            Say $(if ($Matches[3] -eq 'on') { "Ligado: $($Matches[1])." } else { "Desligado: $($Matches[1])." }) 200 1
        }
        else { Send-Brain @{tipo='saber';acao='listar'} }
        return $true
    }
    if ($t -match '^obra(?:\s+(aprovar|recusar|remover))?$') { Invoke-SlimeBuildCommand ([string]$Matches[1]); return $true }
    if ($t -match '^pesquisas\s+(on|off)$') {
        $on = $Matches[1] -eq 'on'
        if ($on -and (-not $q.internet -or -not $q.claude -or $q.privacidade -ne 'aberto')) {
            Say 'Requer internet, Claude e privacidade aberta. Envia perguntas da revisão e de projetos.' 360 1
            return $true
        }
        Send-Brain @{tipo='ajuste';chave='pesquisas';valor=$on}
        Say $(if ($on) { 'Nesta sessão, até duas perguntas da revisão ou de projetos por dia podem sair para o Claude.' } else { 'Pesquisas espontâneas desligadas.' }) 360 1
        return $true
    }
    if ($t -match '^(descobertas|pesquisa\s+(.+)|proibir pesquisa\s+(.+))$') {
        if (-not $brain.channel) { Say 'Preciso do cérebro local para isso.' 200 1; return $true }
        if ($Matches[2]) { Send-Brain @{tipo='pesquisa';acao='fazer';texto=$Matches[2]} }
        elseif ($Matches[3]) { Send-Brain @{tipo='pesquisa';acao='proibir';texto=$Matches[3]} }
        else { Send-Brain @{tipo='pesquisa';acao='listar'} }
        return $true
    }
    if ($t -match '^me ajuda a decidir(?:[\s:]+(.+))?$') {
        if ($Matches[1]) { Send-SlimeTalk $Matches[1].Trim() 'decidir' }
        else { Say 'Inclua a decisão. Exemplo: me ajuda a decidir se publico hoje ou amanhã?' 300 1 }
        return $true
    }
    if ($t -match '^(pastas|permitir pasta|ler arquivo|git)\b' -and (Invoke-SlimeFileCommand $t)) { return $true }
    if ($t -match '^placar(?:\s+([1-9]\d{0,5}))?$') {
        $page=if ($Matches[1]) { [int]$Matches[1] } else {1}
        if ($brain.channel) { Send-Brain @{ tipo='opiniao'; acao='placar'; pagina=$page } }
        else { Say 'O placar precisa do cérebro em Python.' 220 1 }
        return $true
    }
    if ($t -match '^opini[oõ]es\s+(on|off)$') {
        $on=$Matches[1] -eq 'on'
        if ($on -and (-not $brain.channel -or -not $q.claude -or $q.privacidade -ne 'aberto')) {
            Say 'Opiniões espontâneas enviam a primeira tarefa pendente ao Claude. Exigem Claude ligado e privacidade aberta.' 400 1
            return $true
        }
        if ($on -and (-not $q.observeTyping -or -not $q.observeWindow)) {
            Say 'Preciso detectar digitação e reuniões para saber quando ficar quieto. As sugestões continuam desligadas.' 360 1
            return $true
        }
        $brain.opinions=$on
        Send-Brain @{ tipo='ajuste'; chave='opinioes'; valor=$on }
        if ($on) { Say 'Nesta sessão, posso enviar a primeira tarefa pendente ao Claude e opinar até três vezes por dia.' 400 1 }
        else { Say 'Opiniões espontâneas desligadas.' 180 1 }
        return $true
    }
    if ($t -match '^opini[aã]o(?:\s+(.+))?$') {
        if (-not $Matches[1]) { Say 'Use opinião seguida de uma pergunta. Exemplo: opinião como priorizar os testes?' 360 1 }
        else { Send-SlimeTalk $Matches[1] 'opiniao' }
        return $true
    }
    if ($t -match '^(claude|internet)\s+(on|off)$') {
        $key = $Matches[1].ToLower(); $on = $Matches[2] -eq 'on'
        if ($key -eq 'claude' -and $q.claude -ne $on) { Clear-SlimeTalks }
        $q[$key] = $on
        if ($key -eq 'internet') { Reset-SlimeWeather; $brain.watchAt=[datetime]::MinValue; if (-not $on) { Clear-SlimeGoogleAgenda; Revoke-SlimeIntention 'vigia' } }
        Send-Brain @{ tipo='ajuste'; chave=$key; valor=$on }
        $text = "$key $(if ($on) { 'ligado' } else { 'desligado' })."
        if ($key -eq 'claude' -and $on) {
            if (-not $brain.channel) { $text = 'Sem o cérebro em Python não há Claude.' }
            elseif (-not $q.contract) {
                $q.contract = $true
                $text = 'Ligado. Agora o que você digitar para mim sai do computador, para a Anthropic. Com `privacidade fechado` saem isso, a conversa em andamento e as memórias que você ditou; `o que saiu` mostra cada envio; `claude off` desliga.'
            }
        }
        Save-State; $q.commandSpeech = $true; try { Say $text 600 } finally { $q.commandSpeech = $false }
        return $true
    }
    if ($t -match '^privacidade\s+(fechado|resumo|aberto)$') {
        if ($q.privacidade -ne $Matches[1]) { Clear-SlimeTalks }
        $q.privacidade = $Matches[1].ToLower(); Send-Brain @{ tipo='ajuste'; chave='privacidade'; valor=$q.privacidade }
        Save-State; Say "Privacidade: $($q.privacidade)." 200; return $true
    }
    if ($t -match '^conta mais$' -and $brain.more) {
        $q.commandSpeech = $true; try { Say (Split-SlimeReply $brain.more) 600 } finally { $q.commandSpeech = $false }
        return $true
    }
    $ask = switch -Regex ($t) {
        '^o que voc[eê] sabe de mim\??$' { 'listar' } '^isso est[aá] errado$' { 'errado' } '^esquece isso$' { 'esquece' }
        '^n[aã]o guarda isso$' { 'nao_guarda' } '^o que saiu\??$' { 'saiu' } '^quanto gastei\??$' { 'gasto' }
    }
    # sem banco do cérebro, `memorias limpar` é só o comando antigo
    if ($t -match '^mem[oó]rias\s+limpar(\s+sim)?$' -and $brain.channel) {
        if (-not $Matches[1]) { Say 'Apaga o que aprendi sobre você, inclusive cópias. Confirme com: memorias limpar sim' 400 1; return $true }
        if ($brain.score) { $brain.score.Close() }
        if ($q.fileRequest -or $q.fileWindow) { Close-SlimeFile }
        Send-Brain @{ tipo='memoria'; que='limpar' }
        Run-Cmd 'memorias limpar agora'
        return $true
    }
    if ($ask) {
        if ($brain.channel) { Send-Brain @{ tipo='memoria'; que=$ask } } else { Say 'Sem o cérebro, não tenho essa memória.' 220 1 }
        return $true
    }
    # `?` na frente ou no fim é conversa, antes de tentar virar lembrete
    if ($t -match '^\?\s*(.+)$') { Send-SlimeTalk $Matches[1]; return $true }
    if ($t -match '^local\s+(.+)$') { Send-SlimeTalk $Matches[1] 'local'; return $true }
    if ($t.Contains('?') -or $t -match '^(?:lembre que|lembra que|guarde que|memorize que)\s+') { Send-SlimeTalk $t; return $true }
    if ($t -match '^dorme$') { Set-SlimeBrainSleep $true; Say 'Cérebro dormindo. O corpo continua.' 240; return $true }
    if ($t -match '^acorda$') { Set-SlimeBrainSleep $false; Say 'Acordado. Infelizmente, lembro de tudo.' 240; return $true }
    $false
}
