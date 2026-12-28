# A fila guarda somente referências locais das pausas. Pedidos e ações vivem na sessão.
function Save-SlimePauseQueue {
    if (-not $q.world) { return }
    $items=@(foreach ($i in $brain.intentions) {
        if ($i.origin -in 'prazo','tarefa') {
            @{origin=$i.origin;ref=$i.ref;until=$i.until.Ticks;due=$i.due;pause=$i.pause;id=$i.id}
        }
    })
    $state=@{day=$brain.pauseDay;spent=$brain.spentPause;delivered=$brain.pauseDelivered;items=$items}
    $json=ConvertTo-Json -InputObject $state -Depth 4 -Compress
    if ($json -eq $q.world.pauseIntentions) { return }
    $previous=$q.world.pauseIntentions
    $q.world.pauseIntentions=$json
    try { Save-State } catch { $q.world.pauseIntentions=$previous; throw }
}

function Get-SlimePauseSource($i,[datetime]$now) {
    if ($i.origin -eq 'prazo') {
        $rem | Where-Object { $_.id -eq $i.ref -and $_.status -eq 'scheduled' -and
            $_.due.Ticks -eq $i.due -and $_.due -gt $now } | Select-Object -First 1
    } else {
        $day=$now.ToString('yyyyMMdd')
        $q.tasks | Where-Object { $_.id -eq $i.ref -and -not $_.completed -and $_.adiadaAte -le $day -and
            $_.priority -eq 'Alta' -and $_.previsto -gt 0 -and $_.previsto -le 20 } | Select-Object -First 1
    }
}

function Restore-SlimePauseQueue([datetime]$now) {
    $brain.pauseLoaded=$true
    if (-not $q.world.pauseIntentions) { return }
    try {
        $saved=ConvertFrom-Json -InputObject $q.world.pauseIntentions -ErrorAction Stop
        $brain.pauseDay=[string]$saved.day
        $brain.spentPause=[string]$saved.spent
        $brain.pauseDelivered=[long]$saved.delivered
        foreach ($row in @($saved.items)) {
            if ($row.origin -notin 'prazo','tarefa' -or -not $row.ref -or -not $row.pause -or
                $row.until -le $now.Ticks -or $row.until -gt $now.AddMinutes(30).Ticks) { continue }
            $i=@{origin=$row.origin;ref=[string]$row.ref;due=[long]$row.due;pause=[string]$row.pause
                id=[string]$row.id;until=[datetime]::new([long]$row.until);quer='comentar';held=''}
            $source=Get-SlimePauseSource $i $now
            if (-not $source) { continue }
            if ($i.origin -eq 'prazo') {
                $i.text='Você tem um compromisso às '+$source.due.ToString('HH:mm')+'.'
                $i.why='há um compromisso próximo'
            } else {
                $i.text='Que tal retomar '+$source.text+'?'
                $i.why='há uma tarefa prioritária curta e você fez uma pausa'
            }
            Add-SlimeIntention $i $null
        }
    } catch { Log-Err 'Restore-SlimePauseQueue' $_ }
}

function Add-SlimeIntention($item,$message) {
    if ($item.origin -in 'prazo','tarefa' -and $message) {
        if ($message.pausa -and ($message.pausa -ne $brain.pauseId -or -not $item.ref)) { return }
        if ($message.pausa -and $message.pausa -eq $brain.spentPause -and $item.origin -eq 'prazo') { return }
        if ($message.gerada) { $item.until=[datetime]::new([long]$message.gerada).AddSeconds([double]$message.validade) }
        $item.pause=[string]$message.pausa
        $item.due=[long]$message.vencimento
        if ($item.due -gt 0 -and $item.due -lt $item.until.Ticks) { $item.until=[datetime]::new($item.due) }
    }
    if ($item.origin -eq 'vigia') {
        if ($message.ate) { $item.until=[DateTimeOffset]::FromUnixTimeSeconds([long]$message.ate).LocalDateTime }
        $item.event=$message.evento
        if (-not $q.internet -or $brain.revokedWatches -contains $item.ref) {
            Write-SlimeThought $item 'cancelada' 'a autorização foi revogada'
            return
        }
        if (-not $brain.watchDelivered) { $brain.watchDelivered=@{} }
        foreach ($id in @($brain.watchDelivered.Keys)) {
            if ($brain.watchDelivered[$id] -le [datetime]::Now) { $brain.watchDelivered.Remove($id) }
        }
        if ($brain.watchDelivered.ContainsKey($item.id)) {
            Send-Brain @{tipo='reacao';origem='vigia';id=$item.id;como='entregue';motivo='já exibido'}
            return
        }
    }
    foreach ($old in $brain.intentions) {
        if ($item.origin -in 'prazo','tarefa' -and $old.origin -eq $item.origin) { return }
        if ($item.id -eq $old.id -and $item.text -ceq $old.text) { return }
    }
    if ($item.quer -eq 'responder') {
        if ($item.pedido -and $brain.talks.ContainsKey($item.pedido)) {
            Finish-SlimeTalk $item.pedido
            # A entrega pode ser adiada. Um pedido novo invalida a reação visual antiga.
            if (-not $q.thinking) { $item.replyAt=$brain.asked }
        } elseif (-not $brain.talks.Count -and -not $brain.asked) {
            Set-SlimeThinking $false
        }
        $brain.intentions.Insert(0,$item)
    } else {
        if ($brain.intentions.Count -ge 8) {
            $replaceable=$brain.intentions | Where-Object { $_.quer -eq 'comentar' -and -not $_.origin } | Select-Object -Last 1
            if (-not $replaceable -or ($item.quer -ne 'avisar' -and -not $item.origin)) {
                if ($item.origin -eq 'vigia') { Write-SlimeThought $item 'adiada' 'a fila está cheia' }
                return
            }
            $brain.intentions.Remove($replaceable)
            Write-SlimeThought $replaceable 'cancelada' 'outra intenção tinha prioridade'
        }
        [void]$brain.intentions.Add($item)
    }
    if ($message -and $item.ref -and $item.origin -in 'prazo','tarefa') { Save-SlimePauseQueue }
}

function Revoke-SlimeIntention([string]$origin,[string]$reference='') {
    if ($origin -eq 'vigia' -and $reference) { $brain.revokedWatches+=@($reference) }
    foreach ($i in @($brain.intentions)) {
        if ($i.origin -eq $origin -and (-not $reference -or $i.ref -ceq $reference)) {
            $brain.intentions.Remove($i)
            Write-SlimeThought $i 'cancelada' 'a autorização foi revogada'
        }
    }
}

function Update-SlimePauseIntentions([datetime]$now) {
    $restoring=-not $brain.pauseLoaded
    if ($restoring) { Restore-SlimePauseQueue $now }
    if (-not $senses -or $senses.IdleSeconds -lt 30 -or $senses.IdleSeconds -ge 90) {
        $brain.pauseId=$null
        return
    }
    if (-not $brain.pauseId) {
        $brain.pauseId=[guid]::NewGuid().ToString('N')
        if ($restoring -and $brain.pauseDelivered -and $brain.pauseDelivered -ge $now.AddSeconds(-$senses.IdleSeconds).Ticks -and
            $brain.pauseDelivered -le $now.Ticks) { $brain.spentPause=$brain.pauseId }
    }
    if ($brain.pauseSent -eq $brain.pauseId -or $q.thinking -or (Test-SlimeOpinionBusy)) { return }
    $today=$now.ToString('yyyyMMdd')
    if ($brain.pauseDay -eq $today) { return }
    $next=$rem | Where-Object { $_.status -eq 'scheduled' -and $_.due -gt $now -and $_.due -le $now.AddMinutes(30) } |
        Sort-Object due | Select-Object -First 1
    $short=$q.tasks | Where-Object { -not $_.completed -and $_.adiadaAte -le $today -and $_.priority -eq 'Alta' -and
        $_.previsto -gt 0 -and $_.previsto -le 20 } | Select-Object -First 1
    if (-not $next -and -not $short) { return }
    $brain.pauseSent=$brain.pauseId
    $pause=@{tipo='sentido';que='pausa';pausa_id=$brain.pauseId;gerada=$now.Ticks}
    if ($next) { $pause.proximo=$next.due.ToString('HH:mm'); $pause.aviso_id=$next.id; $pause.aviso_ate=$next.due.Ticks }
    if ($short) { $pause.tarefa=[string]$short.text; $pause.tarefa_id=$short.id }
    Send-Brain $pause
}

function Get-SlimeIntention([datetime]$now) {
    $best=$null
    $rank=9
    foreach ($i in @($brain.intentions)) {
        $local=$i.origin -in 'prazo','tarefa' -and $i.ref
        $source=if ($local) { Get-SlimePauseSource $i $now }
        if ($i.until -le $now -or ($local -and -not $source) -or ($i.origin -eq 'vigia' -and -not $q.internet)) {
            $brain.intentions.Remove($i)
            if ($i.until -le $now) { Write-SlimeThought $i 'vencida' 'a hora passou' }
            else { Write-SlimeThought $i 'cancelada' 'a condição mudou' }
            if ($local) { Save-SlimePauseQueue }
            continue
        }
        if ($local) {
            if (-not $brain.pauseId -or $brain.spentPause -eq $brain.pauseId -or $q.thinking -or
                (Test-SlimeOpinionBusy) -or $q.fr -le $q.sayUntil) { continue }
            if ($i.origin -eq 'tarefa') { $i.text='Que tal retomar '+$source.text+'?' }
        }
        if ($i.quer -ne 'responder' -and ($q.dormindo -or $q.pomo -eq 'work' -or $q.st -eq 'focus' -or
            $q.quiet -or $q.ctx -eq 'meet' -or $q.thinking -or $q.actionWindow)) {
            if ($i.held -ne 'estava em silêncio ou foco') {
                $i.held='estava em silêncio ou foco'
                Write-SlimeThought $i 'segurada' $i.held
            }
            continue
        }
        $priority=if ($i.quer -eq 'responder') {0} elseif ($i.origin -eq 'prazo') {1} elseif ($i.quer -eq 'avisar') {2} elseif ($local) {3} else {4}
        if ($priority -lt $rank) { $best=$i; $rank=$priority }
    }
    return $best
}

function Get-SlimeWatchGroup($first) {
    # Get-SlimeIntention já retirou os avisos vencidos e sem permissão.
    $first
    $length=23+$first.ref.Length
    foreach ($other in $brain.intentions) {
        if ($other.id -eq $first.id -or $other.origin -ne 'vigia' -or $other.event -ne 'mudanca') { continue }
        if ($length+3+$other.ref.Length -gt 220) { continue }
        $length+=3+$other.ref.Length
        $other
    }
}

function Complete-SlimeIntention($i,[datetime]$now,[string]$reason='') {
    $brain.intentions.Remove($i)
    if ($life -and $i.replyAt -and $i.replyAt -eq $brain.asked -and -not $q.thinking -and -not $reason) {
        $life.Delivered()
    }
    if ($i.origin -eq 'vigia') { $brain.watchDelivered[$i.id]=$i.until }
    if ($i.origin -in 'prazo','tarefa' -and $i.ref) {
        $brain.spentPause=$brain.pauseId
        $brain.pauseDelivered=$now.Ticks
        $brain.pauseDay=$now.ToString('yyyyMMdd')
        Save-SlimePauseQueue
    }
    Write-SlimeThought $i 'entregue' $reason
}
