# Cérebro: inicia e encerra o processo em Python, troca mensagens e nunca espera por ele.
# Sem a pasta cerebro\, nada aqui faz coisa alguma e o Slime se comporta como antes.
$brainFolder = Join-Path $PSScriptRoot 'cerebro'
$brain = @{ process=$null; channel=$null; starts=New-Object Collections.ArrayList; gaveUp=$false; ready=$false
            since=[DateTime]::MinValue; askedAt=[DateTime]::MinValue; hidden=$false; idleDay=''
            intentions=New-Object Collections.ArrayList; thought=''; thoughtAt=[DateTime]::MinValue
            more=''; asked=0; agenda=''; awayDay=''; emptyDay='' }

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
    $brain.agenda = ''
    Send-Brain @{ tipo='ola'; claude=[bool]$q.claude; internet=[bool]$q.internet; privacidade=$(if ($q.privacidade) { $q.privacidade } else { 'fechado' }); dormindo=[bool]$q.dormindo; escondido=$brain.hidden }
}
# Fechar o canal faz o Python sair sozinho; se não sair em meio segundo, é encerrado.
function Stop-SlimeBrain {
    if ($brain.channel) { $brain.channel.Dispose(); $brain.channel = $null }
    if ($brain.process) {
        try { if (-not $brain.process.WaitForExit(500)) { $brain.process.Kill() } } catch { Log-Err 'Stop-SlimeBrain' $_ }
        $brain.process = $null
    }
    $brain.ready = $false; $q.thinking = $false
}
function Reset-SlimeBrain { Stop-SlimeBrain; $brain.starts.Clear(); $brain.gaveUp = $false }
function Send-Brain([hashtable]$message) {
    if (-not $brain.channel) { return }
    $message.v = 1
    [void]$brain.channel.Send((ConvertTo-Json -InputObject $message -Compress -Depth 4))
}
function Receive-SlimeMessage($m) {
    if ($m.tipo -eq 'pronto') { $brain.ready = $true }
    elseif ($m.tipo -eq 'confirmado' -and $m.chave -eq 'dormindo') { $brain.askedAt = [DateTime]::MinValue }
    elseif ($m.tipo -eq 'intencao') { Receive-SlimeIntention $m }
    elseif ($m.tipo -eq 'pensando') { $q.thinking = [bool]$m.ligado }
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
        try { Add-Rem ([DateTime]::ParseExact($m.quando, 'yyyy-MM-dd HH:mm', [Globalization.CultureInfo]::InvariantCulture)) ([string]$m.texto) }
        catch { Log-Err 'criar_lembrete' $_ }
        return
    }
    if (-not $m.texto -or $m.quer -notin 'responder','comentar','avisar') { return }
    $item = @{ id=$m.id; quer=$m.quer; text=[string]$m.texto; why=[string]$m.porque; until=[DateTime]::Now.AddSeconds([double]$m.validade); held='' }
    # resposta ao que você acabou de pedir não espera atrás de um comentário
    if ($m.quer -eq 'responder') { $q.thinking = $false; $brain.intentions.Insert(0, $item) } else { [void]$brain.intentions.Add($item) }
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
    Send-Brain @{ tipo='reacao'; id=$i.id; como=$how; motivo=$reason }
}
function Update-SlimeIntentions([DateTime]$now) {
    if (-not $brain.intentions.Count) { return }
    $i = $brain.intentions[0]
    if ($now -ge $i.until) { $brain.intentions.RemoveAt(0); Write-SlimeThought $i 'vencida' 'a hora passou'; return }
    if ($cv.Visibility -eq 'Collapsed') {
        if ($i.quer -in 'avisar','responder') { $tray.ShowBalloonTip(8000, 'Slime', $i.text, 'None'); $brain.intentions.RemoveAt(0); Write-SlimeThought $i 'entregue' 'avisei pelo Windows'; return }
        $reason = 'estou escondido'
    } else {
        # resposta a pedido seu tem a prioridade de um comando
        if ($i.quer -eq 'responder') { $q.commandSpeech = $true; if (-not $i.split) { $i.text = Split-SlimeReply $i.text; $i.split = $true } }
        try { Say $i.text $(if ($i.quer -eq 'responder') { 600 } else { 300 }) $(if ($i.quer -eq 'avisar') { 1 } else { 0 }) } finally { $q.commandSpeech = $false }
        if ($bt.Text.StartsWith($i.text)) { $brain.intentions.RemoveAt(0); Write-SlimeThought $i 'entregue' ''; return }
        $reason = if ($q.quiet) { 'estava em silêncio ou foco' } elseif ($senses -and $senses.Typing) { 'você digitava' } else { 'não era hora de falar' }
    }
    if ($i.held -ne $reason) { $i.held = $reason; Write-SlimeThought $i 'segurada' $reason }
}
function Set-SlimeBrainSleep([bool]$asleep) {
    $q.dormindo = $asleep
    if (-not $brain.channel) { return }
    $brain.askedAt = [DateTime]::Now
    Send-Brain @{ tipo='ajuste'; chave='dormindo'; valor=$asleep }
}
# 1 vez por segundo
function Update-SlimeBrain {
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
    Update-SlimeIntentions $now
    $today = $now.ToString('yyyyMMdd')
    if ($senses -and $senses.IdleSeconds -ge 300 -and $brain.idleDay -ne $today) { $brain.idleDay = $today; Send-Brain @{ tipo='sentido'; que='ocioso' } }
    if ($senses -and $senses.IdleSeconds -ge 1800 -and $brain.awayDay -ne $today) { $brain.awayDay = $today; Send-Brain @{ tipo='sentido'; que='ausente' } }
    if ($brain.ready -and $q.tasks) {
        # fica na máquina: só vai ao Claude em `privacidade aberto`
        $lembretes = @(Get-SlimePending $rem | ForEach-Object { '{0:yyyy-MM-dd HH:mm} {1}' -f $_.due, $_.text })
        $tarefas = @($q.tasks | Where-Object { -not $_.completed } | ForEach-Object { [string]$_.text })
        $sign = ($lembretes + '|' + $tarefas) -join "`n"
        if ($sign -ne $brain.agenda) { $brain.agenda = $sign; Send-Brain @{ tipo='agenda'; lembretes=$lembretes; tarefas=$tarefas } }
    }
    $hidden = $cv.Visibility -eq 'Collapsed'
    if ($hidden -ne $brain.hidden) { $brain.hidden = $hidden; Send-Brain @{ tipo='ajuste'; chave='escondido'; valor=$hidden } }
}
function Send-SlimeTalk([string]$text) {
    if (-not $brain.channel) { Say 'Sem o cérebro, não converso.' 220 1; return }
    $q.thinking = $true   # o núcleo gira já, sem esperar a volta do cérebro
    $brain.asked++; Send-Brain @{ tipo='fala'; id="f$($brain.asked)"; texto=$text; modo='conversa' }
}
function Invoke-SlimeBrainCommand([string]$text) {
    $t = $text.Trim()
    if ($t -match '^(claude|internet)\s+(on|off)$') {
        $key = $Matches[1].ToLower(); $on = $Matches[2] -eq 'on'; $q[$key] = $on
        Send-Brain @{ tipo='ajuste'; chave=$key; valor=$on }
        $text = "$key $(if ($on) { 'ligado' } else { 'desligado' })."
        if ($key -eq 'claude' -and $on) {
            if (-not $brain.channel) { $text = 'Sem o cérebro em Python não há Claude.' }
            elseif (-not $q.contract) {
                $q.contract = $true
                $text = 'Ligado. Agora o que você digitar para mim sai do computador, para a Anthropic. Com `privacidade fechado` sai só isso; `o que saiu` mostra cada envio; `claude off` desliga.'
            }
        }
        Save-State; $q.commandSpeech = $true; try { Say $text 600 } finally { $q.commandSpeech = $false }
        return $true
    }
    if ($t -match '^privacidade\s+(fechado|resumo|aberto)$') {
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
    if ($q.claude -and $t.EndsWith('?')) { Send-SlimeTalk $t; return $true }
    if ($t -match '^dorme$') { Set-SlimeBrainSleep $true; Say 'Cérebro dormindo. O corpo continua.' 240; return $true }
    if ($t -match '^acorda$') { Set-SlimeBrainSleep $false; Say 'Acordado. Infelizmente, lembro de tudo.' 240; return $true }
    $false
}
