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
    $future=[datetime]::Today.AddDays(1).AddHours(10)
    Add-Rem $future.Date.AddHours(12) 'Reunião' 'none' 45
    $plan=New-SlimePlan 'organize minha tarde' $future
    if ($plan.steps[0].due.Hour -ne 12 -or $plan.steps[0].due.Minute -ne 45) { throw 'Conflito' }
    $failed=$false
    try { New-SlimePlan 'plano lembrete amanhã às 12h reunião; rascunho teste' } catch { $failed=$true }
    if (-not $failed) { throw 'Sobreposição' }
    $q.tasks[0].previsto=6
    $failed=$false
    try { Invoke-SlimePlan $plan } catch { $failed=$true }
    if (-not $failed -or $rem.Count -ne 1) { throw 'Prévia desatualizada' }
    Undo
    $plan=New-SlimePlan 'plano rascunho Primeiro; lembrete amanhã às 14h Ligação; ordenar tarefas'
    function Save-Rem { throw 'Disco cheio' }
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
