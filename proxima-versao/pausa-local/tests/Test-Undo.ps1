$ErrorActionPreference='Stop'
$root = if (Test-Path "$PSScriptRoot\slime.ps1") { $PSScriptRoot } else { Split-Path $PSScriptRoot }
foreach ($part in 'data','tasks','brain','acts','when','meetings') { . "$root\slime-$part.ps1" }
$ast = [Management.Automation.Language.Parser]::ParseFile("$root\slime.ps1",[ref]$null,[ref]$null)
$functions = $ast.FindAll({param($node) $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -in 'Add-Rem','Save-Rem','Run-Cmd'},$true)
foreach ($fn in $functions) { . ([scriptblock]::Create($fn.Extent.Text)) }
$dir = [IO.Directory]::CreateDirectory((Join-Path $env:TEMP ([guid]::NewGuid().ToString('N')))).FullName
$brainFolder = $dir
$notesFile = Join-Path $dir 'notas.txt'
$remFile = Join-Path $dir 'lembretes.txt'
$stateFile = Join-Path $dir 'state'
$q = @{tasks=[Collections.ArrayList]::new();taskManual=$false}
$rem = [Collections.ArrayList]::new()
function Say($text) { $script:result = $text }
function Refresh-Agenda {}
function Save-State { Write-SlimeFile $stateFile ('tasks='+(ConvertTo-Json -InputObject @($q.tasks) -Compress)) }
function Invoke-SlimeMindCommand { $false }
function Send-Brain($msg) { $script:sent=$msg }
function Undo {
    $brain.channel=$true
    Run-Cmd 'desfaz'
    Receive-SlimeMessage @{tipo='acao';local=$sent.local}
}
try {
    Write-SlimeFile $notesFile 'Original'
    Run-Cmd '15 reunião'
    Run-Cmd 'rascunho Texto de teste'
    [void]$q.tasks.Add((New-SlimeTask 'Baixa' 'Baixa' 5))
    [void]$q.tasks.Add((New-SlimeTask 'Alta' 'Alta' 10))
    Run-Cmd 'ordenar tarefas'
    if ($q.tasks[0].text -ne 'Alta' -or -not $q.taskManual) { throw $result }
    $q.tasks = [Collections.ArrayList](ConvertFrom-Json (Read-SlimeData $stateFile ${function:ConvertFrom-SlimeState}).tasks)
    $rem = [Collections.ArrayList]@(Read-SlimeData $remFile ${function:ConvertFrom-SlimeReminders})
    Undo
    if ($q.tasks[0].text -ne 'Baixa' -or $q.taskManual) { throw $result }
    Undo
    if ([IO.File]::ReadAllText($notesFile) -cne 'Original') { throw $result }
    Undo
    if ($rem.Count -or @(Get-SlimeUndo).Count) { throw $result }
    $plan=New-SlimePlan 'plano rascunho Preparar; lembrete amanhã às 14h Ligar; ordenar tarefas'
    if ($plan.steps.Count -ne 3 -or $rem.Count) { throw 'Prévia' }
    $answer=Invoke-SlimePlan $plan
    if ($answer -notmatch '3 passo' -or $rem.Count -ne 1 -or $q.tasks[0].text -ne 'Alta') { throw $answer }
    $failed=$false
    try { Invoke-SlimePlan $plan } catch { $failed=$true }
    if (-not $failed) { throw 'Repetição' }
    Undo
    Undo
    Undo
    if ($rem.Count -or $q.tasks[0].text -ne 'Baixa' -or [IO.File]::ReadAllText($notesFile) -ne 'Original') { throw 'Desfazer plano' }
    $plan=New-SlimePlan 'plano lembrete amanhã às 14h Ligar; rascunho Preparar; ordenar tarefas'
    $journal=New-SlimePlanJournal $plan
    $entry=$journal.steps[0]
    $entry.status='writing'
    Save-SlimePlanJournal $journal
    $item=New-SlimeReminder ([datetime]::new([long]$entry.due)) $entry.text 'scheduled' 'none'
    $item.id=$entry.reminder
    [void](Save-SlimeUndo criar_lembrete $item.id (Get-SlimeReminderVersion $item) $entry.id)
    $recovery=Get-SlimePlanRecovery
    if ($recovery.done -ne 0 -or $rem.Count -or $recovery.preview -notmatch 'Pendente') { throw 'Interrupção antes da gravação' }
    $answer=Invoke-SlimePlan $recovery
    if ($rem.Count -ne 1 -or $rem[0].id -ne $entry.reminder -or @(Get-SlimeUndo).Count -ne 3 -or (Test-Path (Get-SlimePlanPath))) { throw 'Retomada anterior à gravação' }
    Undo
    Undo
    Undo
    $plan=New-SlimePlan 'plano lembrete amanhã às 14h Ligar; rascunho Preparar'
    $journal=New-SlimePlanJournal $plan
    $entry=$journal.steps[0]
    $entry.status='writing'
    Save-SlimePlanJournal $journal
    Add-Rem ([datetime]::new([long]$entry.due)) $entry.text 'none' $entry.minutes -Id $entry.reminder -PlanStep $entry.id
    $rem=[Collections.ArrayList]@(Read-SlimeData $remFile ${function:ConvertFrom-SlimeReminders})
    $recovery=Get-SlimePlanRecovery
    if ($recovery.done -ne 1 -or $recovery.preview -notmatch 'Confirmado' -or $rem.Count -ne 1) { throw 'Interrupção após gravar' }
    $answer=Invoke-SlimePlan $recovery
    if ($rem.Count -ne 1 -or @(Get-SlimeUndo).Count -ne 2 -or (Test-Path (Get-SlimePlanPath))) { throw 'Lembrete duplicado' }
    Undo
    Undo
    $plan=New-SlimePlan 'plano rascunho Primeiro; lembrete amanhã às 14h Ligar'
    $journal=New-SlimePlanJournal $plan
    $journal.steps[0].status='writing'
    Save-SlimePlanJournal $journal
    Save-SlimeDraft 'Primeiro' $journal.steps[0].id
    $recovery=Get-SlimePlanRecovery
    Write-SlimeFile $notesFile 'Alteração externa'
    $failed=$false
    try { Invoke-SlimePlan $recovery } catch { $failed=$true }
    if (-not $failed -or $rem.Count -or [IO.File]::ReadAllText($notesFile) -cne 'Alteração externa') { throw 'Caderno externo' }
    [IO.File]::Delete((Get-SlimePlanPath))
    [IO.File]::Delete((Get-SlimeUndo | Select-Object -First 1).FullName)
    Write-SlimeFile $notesFile 'Original'
    $future=[datetime]::Today.AddDays(1).AddHours(10)
    Add-Rem $future.Date.AddHours(12) 'Reunião' 'none' 45
    $plan=New-SlimePlan 'organize minha tarde' $future
    if ($plan.steps[0].due.Hour -ne 12 -or $plan.steps[0].due.Minute -ne 45) { throw 'Conflito' }
    $failed=$false
    try { New-SlimePlan 'plano lembrete amanhã às 12h reunião; rascunho teste' } catch { $failed=$true }
    if (-not $failed) { throw 'Sobreposição' }
    $q.tasks[0].previsto=6
    Save-State
    $failed=$false
    try { Invoke-SlimePlan $plan } catch { $failed=$true }
    if (-not $failed -or $rem.Count -ne 1) { throw 'Prévia desatualizada' }
    Undo
    $brain.intentions.Clear()
    foreach ($phrase in 'me lembra de ligar','me lembra de ligar amanhã às 9h ou 10h','me lembra amanhã às 9h','me lembra de ligar amanhã às 9h e às 10h') {
        Run-Cmd $phrase
        if ($rem.Count -or $result -notmatch '\?$') { throw "Pedido ambíguo $phrase" }
    }
    $one=@{id='p1';pedido='f1';quer='criar_lembrete';texto='Ligar';quando='2030-01-02 09:00'}
    $two=@{id='p2';pedido='f2';quer='criar_lembrete';texto='Estudar';quando=$one.quando}
    Receive-SlimeIntention $one
    $first=$sent
    Receive-SlimeIntention $two
    Receive-SlimeIntention $one
    $stored=@(Read-SlimeData $remFile ${function:ConvertFrom-SlimeReminders})
    if ($stored.Count -ne 2 -or $brain.intentions.Count -ne 2 -or $first.pedido -ne 'f1' -or $sent.pedido -ne 'f2' -or
        $first.lembrete -ne $stored[0].id -or $sent.lembrete -ne $stored[1].id -or $first.lembrete -eq $sent.lembrete) {
        throw 'Resultados dos dois pedidos ou repetição da proposta'
    }
    Undo
    Undo
    $brain.intentions.Clear()
    function Save-Rem {}
    Receive-SlimeIntention @{id='p3';pedido='f3';quer='criar_lembrete';texto='Teste';quando=$one.quando}
    if ($sent.como -ne 'falhou' -or $sent.lembrete -or $brain.intentions[0].text -match 'salvo') { throw 'Arquivo sem registro' }
    if ($rem.Count) { throw 'Lembrete sem registro ficou em memória' }
    $plan=New-SlimePlan 'plano rascunho Primeiro; lembrete amanhã às 14h Ligação; ordenar tarefas'
    function Save-Rem { throw 'Disco cheio' }
    Run-Cmd '15 reunião'
    if ($result -notmatch 'confirmar' -or $rem.Count) { throw 'Confirmação indevida no comando direto' }
    Receive-SlimeIntention @{id='p4';pedido='f4';quer='criar_lembrete';texto='Teste';quando=$one.quando}
    if ($sent.como -ne 'falhou' -or $sent.lembrete -or $brain.intentions[0].text -match 'salvo' -or $rem.Count) { throw 'Disco cheio' }
    $failed=$false
    try { Invoke-SlimePlan $plan } catch { $failed=$_.Exception.Message -match '1 confirmado' }
    if (-not $failed -or $rem.Count -or $q.taskManual) { throw 'Falha parcial' }
    Undo
    Run-Cmd 'rascunho Texto'
    Write-SlimeFile $notesFile 'Revisado'
    Undo
    if ($result -notmatch 'mudou' -or [IO.File]::ReadAllText($notesFile) -ne 'Revisado') { throw 'Conflito' }
    $file = Get-SlimeUndo
    [IO.File]::Move($file.FullName,(Join-Path $file.DirectoryName "$([DateTime]::UtcNow.AddDays(-8).Ticks).json"))
    if (Get-SlimeUndo) { throw 'Expiração' }
    'OK'
} finally { [IO.Directory]::Delete($dir,$true) }
