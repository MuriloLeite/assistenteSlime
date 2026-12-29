


function Add-SlimeIntention($item,$message) {
    $item.modality=switch ($item.quer) {
        'convidar' { 'invitation' }
        'gesto' { 'gesture' }
        'comentar' { 'speech' }
        default { 'control' }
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


function Get-SlimeIntention([datetime]$now) {
    $best=$null
    $rank=9
    foreach ($i in @($brain.intentions)) {
        if ($i.until -le $now -or ($i.origin -eq 'vigia' -and -not $q.internet)) {
            $brain.intentions.Remove($i)
            if ($i.until -le $now) { Write-SlimeThought $i 'vencida' 'a hora passou' }
            else { Write-SlimeThought $i 'cancelada' 'a condição mudou' }
            continue
        }
        if ($i.quer -ne 'responder' -and ($q.dormindo -or $q.st -eq 'focus' -or
            $q.quiet -or $q.ctx -in 'meet','video' -or $q.thinking -or $q.actionWindow)) {
            if ($i.held -ne 'estava em silêncio ou foco') {
                $i.held='estava em silêncio ou foco'
                Write-SlimeThought $i 'segurada' $i.held
            }
            continue
        }
        if ($mind -and $i.modality -in 'speech','invitation' -and -not $mind.MaySpeak()) {
            if ($i.held -ne 'contato indisponível') {
                $i.held='contato indisponível'
                Write-SlimeThought $i 'segurada' $i.held
            }
            continue
        }
        $priority=if ($i.quer -eq 'responder') {0} elseif ($i.quer -eq 'avisar') {1} else {2}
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
    if ($i.modality -ne 'control' -and -not $i.delivery) { return }
    $brain.intentions.Remove($i)
    if ($life -and $i.replyAt -and $i.replyAt -eq $brain.asked -and -not $q.thinking -and -not $reason) {
        $life.Delivered()
    }
    if ($i.origin -eq 'vigia') { $brain.watchDelivered[$i.id]=$i.until }
    Write-SlimeThought $i 'entregue' $reason
}
