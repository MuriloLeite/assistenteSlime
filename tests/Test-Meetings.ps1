$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-data.ps1'))) { $root=$PSScriptRoot }
. (Join-Path $root 'slime-data.ps1')
. (Join-Path $root 'slime-when.ps1')
. (Join-Path $root 'slime-tasks.ps1')
. (Join-Path $root 'slime-meetings.ps1')
function Check($name,$ok) { if (-not $ok) {throw "FALHA: $name"}; "  ok   $name" }
$start=[datetime]::Today.AddHours(10)
$rem=[Collections.ArrayList]::new()
$q=@{tasks=[Collections.ArrayList]::new();observeWindow=$true;ctx='';quiet=$false}
$remFile=Join-Path ([IO.Path]::GetTempPath()) ('slime-meet-'+[guid]::NewGuid().ToString('N')+'.json')
$seen=[Collections.ArrayList]::new()
function Show-SlimeBriefs($cards) { foreach ($card in $cards) { [void]$seen.Add($card) } }
function Save-State { if ($q.fail) { throw 'disco cheio' } }
function Refresh-Agenda {}
function New-Event($minutes,$name) {
    $event=New-SlimeReminder $start.AddMinutes($minutes) $name 'scheduled' 'none'
    [void]$rem.Add($event)
    $event
}
try {
    foreach ($name in 'Reunião de produto','REUNIAO','Call: time','Daily de vendas','1:1 Ana') {
        Check "detecta $name" ([bool](Test-SlimeMeeting $name))
    }
    foreach ($name in 'callback','recall','dailylog','11:11','1:15','Ligar') {
        Check "ignora $name" (-not (Test-SlimeMeeting $name))
    }
    $a=New-Event 0 'Daily Produto'; $b=New-Event 45 'Call Design'; $c=New-Event 80 'Reunião de vendas'
    $a.minutes=50
    $map=Get-SlimeMeetingFindings $rem
    Check 'sobreposição em ambos os lados' ($map[$a.id] -match 'Conflito' -and $map[$b.id] -match 'Conflito')
    Check '5 minutos entre uma e outra' ($map[$c.id] -match 'Colada')
    $b.status='cancelled'
    Check 'cancelada sai dos achados' (-not (Get-SlimeMeetingFindings $rem).Count)
    Update-SlimeMeetingBriefs ($start.AddMinutes(-11))
    Check 'onze minutos é cedo' (-not $seen.Count)
    Update-SlimeMeetingBriefs ($start.AddMinutes(-10))
    Update-SlimeMeetingBriefs ($start.AddMinutes(-9))
    Check 'preparo uma vez e com pergunta' ($seen.Count -eq 1 -and $seen[0].question.EndsWith('?'))
    $rem.Clear()
    foreach ($r in @(ConvertFrom-SlimeReminders ([IO.File]::ReadAllText($remFile)))) { [void]$rem.Add($r) }
    Update-SlimeMeetingBriefs ($start.AddMinutes(-7))
    Check 'reiniciar não repete o preparo' ($seen.Count -eq 1)
    $a=$rem | Where-Object { $_.text -eq 'Daily Produto' }
    $a.due=$a.originalDue=$start.AddHours(2)
    Update-SlimeMeetingBriefs ($start.AddMinutes(110))
    Check 'remarcada tem novo prazo' ($seen.Count -eq 2)
    $b=New-Event 120 'Daily Produto'; $b.status='cancelled'
    Update-SlimeMeetingBriefs ($start.AddMinutes(111))
    Check 'cancelada não é anunciada' ($seen.Count -eq 2)
    $rem.Clear(); $a=New-Event 0 'Daily Produto'; $b=New-Event 60 'DAILY  produto'
    Update-SlimeMeetingBriefs ($start.AddMinutes(5))
    Check 'computador ligado no meio não mostra preparo vencido' ($seen.Count -eq 2)
    $event=Get-SlimeMeetingOccurrence $a
    $q.fail=$true
    try { Save-SlimeDecision $event 'Rever números' 'task' '' $false } catch {}
    Check 'sem confirmação não grava' (-not $q.tasks.Count)
    try { Save-SlimeDecision $event 'Rever números' 'task' '' $true } catch {}
    Check 'falha ao salvar reverte inclusão' (-not $q.tasks.Count)
    $q.fail=$false
    Save-SlimeDecision $event 'Rever números' 'task' '' $true
    Save-SlimeDecision $event 'Enviar a ata' 'reminder' 'daqui a 2 horas' $true
    Update-SlimeMeetingBriefs ($start.AddMinutes(50))
    Check 'duas iguais no dia mantêm ocorrências e pendências distintas' ($seen.Count -eq 3 -and $seen[-1].pending.Count -eq 2)
    $q.tasks[0].completed=$true; $rem[-1].status='completed'
    $c=New-Event 130 'Daily Produto'
    $card=Get-SlimeMeetingBrief $c
    Check 'a anterior sem pendências não ressuscita as antigas' (-not $card.pending.Count)
    $q.ctx='meet'; Update-SlimeMeetingSession $start
    $q.ctx=''; Update-SlimeMeetingSession ($start.AddMinutes(9))
    Check 'saída precoce fica quieta' (-not $q.meetingReview)
    $q.ctx='meet'; Update-SlimeMeetingSession $start
    $q.ctx='code'; Update-SlimeMeetingSession ($start.AddMinutes(10))
    Check 'dez minutos e saída identificam a reunião' ($q.meetingReview.events[0].id -eq $a.id)
    $q.meetingReview=$null
    Update-SlimeMeetingSession ($start.AddMinutes(12))
    Check 'a saída não se repete' (-not $q.meetingReview)
    $q.ctx='meet'; Update-SlimeMeetingSession $start
    $q.observeWindow=$false; Update-SlimeMeetingSession ($start.AddMinutes(12))
    Check 'desligar observação interrompe o acompanhamento' (-not $q.meetingReview -and -not $q.meetingSession)
    $rem.Clear(); $q.tasks.Clear(); $q.observeWindow=$true; $q.ctx=''; $seen.Clear()
    $cv=@{Visibility='Visible'}
    $legacy='[{"id":"v1","text":"Reunião da equipe","status":"scheduled","recurrence":"none","due":'+$start.Ticks+',"originalDue":'+$start.Ticks+'}]'
    $legacyItem=@(ConvertFrom-SlimeReminders $legacy)[0]
    Check 'lembrete antigo ganha duração de 30 minutos' ($legacyItem.minutes -eq 30 -and -not $legacyItem.preparedAt)
    $one=New-Event 0 'Reunião da Equipe'
    $two=New-Event 40 '1:1 de produto'
    $three=New-Event 81 'Reunião de entrega'
    $findings=Get-SlimeMeetingFindings $rem
    Check 'limite de 10 minutos inclui 10 e exclui 11' ($findings[$one.id] -match 'Colada' -and -not $findings[$three.id])
    $two.originalDue=$two.due=$start.AddMinutes(30)
    Check 'sem intervalo é colada, sem conflito' ((Get-SlimeMeetingFindings $rem)[$one.id] -match 'Colada')
    $q.quiet=$true; Update-SlimeMeetings ($start.AddMinutes(-10))
    Check 'silêncio preserva o preparo para depois' (-not $seen.Count -and -not $one.preparedAt)
    $q.quiet=$false; Update-SlimeMeetings ($start.AddMinutes(-7))
    Check 'ainda antes do início, prepara uma vez' ($seen.Count -eq 1)
    $one.status='snoozed';$one.due=$start.AddMinutes(10)
    Update-SlimeMeetingBriefs ($start.AddMinutes(2))
    Check 'adiar o aviso não remarca a reunião' ($seen.Count -eq 1 -and (Get-SlimeMeetingOccurrence $one).start -eq $start)
    $q.ctx='meet'; Update-SlimeMeetingSession $start
    $one.status='cancelled'; $q.ctx=''; Update-SlimeMeetingSession ($start.AddMinutes(15))
    Check 'cancelamento durante a sessão descarta a pergunta' (-not $q.meetingReview)
    $rem.Clear()
    $series=New-Event 0 'Weekly · reunião'; $series.recurrence='weekly'
    $q.ctx='meet'; Update-SlimeMeetingSession ($start.AddMinutes(5))
    [void](Set-SlimeReminderStatus $rem $series.id 'completed' $start $remFile)
    $q.ctx=''; Update-SlimeMeetingSession ($start.AddMinutes(16))
    Check 'concluir a série preserva a ocorrência anterior' ($q.meetingReview.events[0].start -eq $start -and $series.originalDue -gt $start)
    Save-SlimeDecision $q.meetingReview.events[0] 'Enviar a versão final' 'reminder' 'daqui a 1 hora' $true
    $rem.Clear()
    foreach ($row in @(ConvertFrom-SlimeReminders ([IO.File]::ReadAllText($remFile)))) { [void]$rem.Add($row) }
    $series=$rem | Where-Object { $_.recurrence -eq 'weekly' }
    Check 'pendência de série sobrevive à gravação' ((Get-SlimeMeetingBrief $series).pending -contains 'Enviar a versão final')
    $invalid=$false
    try { Save-SlimeDecision $event 'Conferir' 'reminder' '01/01/2000 10:00' $true } catch { $invalid=$true }
    Check 'lembrete no passado não entra' ($invalid -and $rem.Count -eq 2)
} finally {
    if (Test-Path -LiteralPath $remFile) { Remove-Item -LiteralPath $remFile -Force }
}
