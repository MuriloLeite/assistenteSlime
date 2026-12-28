$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path "$root/slime-brain.ps1")) { $root=$PSScriptRoot }
. "$root/slime-brain.ps1"
. "$root/slime-world.ps1"
function Check($name,$ok) { if(-not $ok){throw $name}; "  ok   $name" }
$epoch=[datetime]::new(2026,12,27,12,0,0)
$q=@{world=Restore-SlimeWorld '';st='idle';fr=10;sayUntil=0}
$cv=@{Visibility='Visible'}
$bt=@{Text=''}
$senses=@{IdleSeconds=40}
$sent=[Collections.ArrayList]::new()
$spoken=[Collections.ArrayList]::new()
function Save-State { $script:saved=ConvertTo-Json -InputObject $q.world -Depth 4 -Compress }
function Send-Brain($message) { [void]$sent.Add($message) }
function Say($text,$frames,$priority,$delivery) {
    if ($script:blocked) { return }
    $bt.Text=$text
    $q.speechDelivery=$delivery
    [void]$spoken.Add($text)
}
function Pause([int]$seconds,[int]$idle=40) {
    $senses.IdleSeconds=$idle
    $now=$epoch.AddSeconds($seconds)
    Update-SlimePauseIntentions $now
    Update-SlimeIntentions $now
}
function Start-Pair {
    $brain.pauseLoaded=$true
    $senses.IdleSeconds=40
    $brain.intentions.Clear()
    $brain.pauseDay=$brain.pauseId=$brain.spentPause=$brain.pauseDelivered=$null
    $q.tasks=@(@{id='task-1';priority='Alta';previsto=10;text='Revisar';adiadaAte='';completed=$false})
    $remItem=@{id='event-1';status='scheduled';due=$epoch.AddMinutes(10)}
    $script:rem=@($remItem)
    $sent.Clear()
    $spoken.Clear()
    Update-SlimePauseIntentions $epoch
    $pair=$sent[-1]
    Receive-SlimeIntention @{id=1;quer='comentar';texto='Compromisso';porque='prazo';validade=120;origem='prazo'
        referencia=$pair.aviso_id;vencimento=$pair.aviso_ate;pausa=$pair.pausa_id;gerada=$pair.gerada}
    Receive-SlimeIntention @{id=2;quer='comentar';texto='Revisar';porque='tarefa';validade=1800;origem='tarefa'
        referencia=$pair.tarefa_id;pausa=$pair.pausa_id;gerada=$pair.gerada}
}
Start-Pair
Check 'duas opções sem consumir o dia' ($brain.intentions.Count -eq 2 -and -not $brain.pauseDay)
$bt.Text='Compromisso'
$script:blocked=$true
Pause 1
Check 'um balão antigo não confirma a entrega' ($brain.intentions.Count -eq 2 -and -not $brain.pauseDay)
$script:blocked=$false
Receive-SlimeIntention @{id=3;quer='responder';texto='Resposta';porque='pedido';validade=600}
Pause 2
Pause 3
Pause 4
Check 'pedido direto, prazo e uma fala espontânea por pausa' (($spoken -join '|') -eq 'Resposta|Compromisso' -and $brain.intentions.Count -eq 1)
$q.world=Restore-SlimeWorld $saved
$brain=@{intentions=[Collections.ArrayList]::new()}
Pause 10 50
Check 'reiniciar na mesma pausa não antecipa a segunda fala' ($spoken.Count -eq 2 -and $brain.intentions.Count -eq 1)
$senses.IdleSeconds=0
Pause 10 0
Check 'reinício restaura só a tarefa ainda válida' ($brain.intentions.Count -eq 1 -and $brain.pauseDay -eq '20261227')
$q.st='focus'
Pause 60
$q.st='idle'
$q.quiet=$true
Pause 65
Check 'silêncio e foco mantêm a tarefa em espera' ($spoken.Count -eq 2)
$q.quiet=$false
Pause 70
Pause 80 0
Pause 130
Check 'a próxima pausa entrega a tarefa uma vez' ($spoken.Count -eq 3 -and $spoken[-1] -match 'Revisar' -and -not $brain.intentions.Count)
$q.world=Restore-SlimeWorld $saved
$brain=@{intentions=[Collections.ArrayList]::new()}
Pause 150
Check 'a reabertura não repete a tarefa' ($spoken.Count -eq 3 -and -not $brain.intentions.Count)
Start-Pair
$q.tasks[0].completed=$true
$rem[0].due=$epoch.AddMinutes(20)
Pause 1
Check 'conclusão e mudança de horário cancelam as duas intenções' (-not $spoken.Count -and -not $brain.intentions.Count)
Start-Pair
$q.quiet=$true
Pause 121
Check 'o aviso expira durante o silêncio' ($brain.intentions.Count -eq 1 -and $brain.intentions[0].origin -eq 'tarefa')
Pause 1800
Check 'o prazo da tarefa também expira' (-not $brain.intentions.Count)
$q.quiet=$false
$q.internet=$true
$brain.channel=$true
Receive-SlimeIntention @{id='v1';quer='avisar';texto='Mudança';porque='vigia';validade=60;origem='vigia';referencia='https://exemplo.org'}
[void](Invoke-SlimeBrainCommand 'vigiar remover https://exemplo.org')
Check 'revogar o vigia descarta o aviso pendente' (-not $brain.intentions.Count)
Receive-SlimeIntention @{id='v2';quer='avisar';texto='Resposta atrasada';porque='vigia';validade=60;origem='vigia';referencia='https://exemplo.org'}
Check 'uma resposta atrasada não reativa o vigia revogado' (-not $brain.intentions.Count)
$sent.Clear()
$spoken.Clear()
$notice=@{id='v3';quer='avisar';texto='Mudança';porque='vigia';validade=3600;origem='vigia';referencia='https://a.org';evento='mudanca'}
Receive-SlimeIntention $notice
Receive-SlimeIntention $notice
$other=$notice.Clone()
$other.id='v4'
$other.referencia='https://b.org'
Receive-SlimeIntention $other
$expired=$notice.Clone()
$expired.id='v5'
$expired.ate=1
$expired.referencia='https://expired.org'
Receive-SlimeIntention $expired
$script:blocked=$true
Update-SlimeIntentions ([datetime]::Now)
Check 'o bloqueio mantém só os dois avisos válidos, sem entrega' ($brain.intentions.Count -eq 2 -and -not ($sent.como -contains 'entregue'))
$script:blocked=$false
Update-SlimeIntentions ([datetime]::Now)
$acks=@($sent | Where-Object { $_.como -eq 'entregue' -and $_.origem -eq 'vigia' })
Check 'um balão reúne as mudanças válidas e confirma cada id' ($spoken.Count -eq 1 -and $spoken[0] -match 'a.org.*b.org' -and $spoken[0] -notmatch 'expired' -and $acks.Count -eq 2 -and $acks.id -contains 'v3' -and $acks.id -contains 'v4')
Receive-SlimeIntention $notice
Update-SlimeIntentions ([datetime]::Now)
Check 'a reoferta do aviso entregue só repete a confirmação' ($spoken.Count -eq 1 -and $sent[-1].como -eq 'entregue' -and $sent[-1].id -eq 'v3')
Start-Pair
$q.tasks[0].adiadaAte='20261228'
$rem[0].status='done'
Pause 1
Check 'adiamento e conclusão descartam as referências antigas' (-not $brain.intentions.Count)
