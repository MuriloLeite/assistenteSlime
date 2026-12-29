$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-acts.ps1'))) { $root=$PSScriptRoot }
. (Join-Path $root 'slime-acts.ps1')
$step=[pscustomobject]@{faz='pular';forca=0.5;dura=2}
if (-not (Test-SlimeMovement @($step))) { throw 'Movimento válido' }
if (Test-SlimeMovement (@($step)*8)) { throw 'Duração' }
foreach ($action in 'PULAR','comprar','comando','falar') {
    $step.faz=$action
    if (Test-SlimeMovement @($step)) { throw 'Ação inválida' }
}
foreach ($action in 'achatar','inclinar') { $step.faz=$action; if (-not (Test-SlimeMovement @($step))) { throw "Peça nova $action" } }
$step.faz='olhar'
$step.dura=[double]::NaN
if (Test-SlimeMovement @($step)) { throw 'Número inválido' }
$step.dura=1
$step | Add-Member NoteProperty texto 'outra coisa'
if (Test-SlimeMovement @($step)) { throw 'Campo extra' }
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.Xaml
$files=@('slime-core.cs','slime-mind.cs','slime-senses.cs','slime-instinct.cs','slime-gate.cs','slime-trainer.cs','slime-night.cs','slime-lineage.cs','slime-dream.cs','slime-review.cs') | ForEach-Object { Join-Path $root $_ }
Add-Type -Path $files -ReferencedAssemblies PresentationFramework,PresentationCore,WindowsBase,System.Xaml
. "$root\slime-data.ps1"
. "$root\slime-world.ps1"
function Brush($hex) { [Windows.Media.BrushConverter]::new().ConvertFromString($hex) }
function Say($text) { $script:said=$text }
function Set-State($new) {
    if ($q.st -eq 'movement' -and $new -ne 'movement') { Stop-SlimeMovement }
    $q.st=$new
}
function Click-Preview($index) {
    $button = $q.movementWindow.Content.Children[4].Children[$index]
    $button.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
}
function Finish-Preview {
    $deadline=[DateTime]::Now.AddSeconds(6)
    while (-not $q.movementWindow.Tag.approve.IsEnabled -and [DateTime]::Now -lt $deadline) {
        [Windows.Threading.Dispatcher]::CurrentDispatcher.Invoke([Action]{},[Windows.Threading.DispatcherPriority]::Background)
        Start-Sleep -Milliseconds 15
    }
    if (-not $q.movementWindow.Tag.approve.IsEnabled) { throw 'Prévia não terminou' }
}
$work=[IO.Directory]::CreateDirectory((Join-Path $env:TEMP ([guid]::NewGuid().ToString('N')))).FullName
$mindFile = Join-Path $work 'vida.txt'
$q=@{st='idle';h=0;quiet=$false;reducedMotion=$false;dormindo=$false}
$brain=@{ready=$true;movementId='teste'}
$cv=@{Visibility='Visible'}
$mind=[SlimeMind]::new(9)
$net=[SlimeNet]::new(2)
$instinct=[SlimeInstinct]::new($mind,$net,[SlimeGate]::new())
$night=[SlimeNight]::new($work,$work,9)
$blob=[Blob]::new()
$S=2
$steps=ConvertFrom-Json '[{"faz":"pular","forca":0.8,"dura":0.3},{"faz":"esticar","forca":0.7,"dura":0.2},{"faz":"olhar","forca":1,"dura":0.2},{"faz":"brilhar","forca":1,"dura":0.2},{"faz":"falar","forca":0.5,"dura":0.3,"texto":"Olá!"},{"faz":"esperar","forca":0,"dura":0.2}]'
try {
    if (-not (Test-SlimeMovementRun $steps)) { throw 'Ensaio invisível' }
    if ($blob.sy -ne 1 -or $blob.coreR) { throw 'Ensaio mexeu no corpo real' }
    $json=ConvertTo-Json -InputObject ($steps.Clone()) -Compress
    Receive-SlimeMovement @{id='outro';dados=$json}
    if ($q.movementWindow) { throw 'Pedido velho' }
    # o que ele inventa sozinho não pede licença: ensaia e guarda
    function Add-SlimeMemory($text) { $script:memory=$text }
    $script:sent=@(); function Send-Brain($m) { $script:sent+=,$m }
    $at=[datetime]'2026-12-28T15:00:00'; $brain.movementId=$null
    Request-SlimeInvention $at; Request-SlimeInvention $at.AddHours(5); Request-SlimeInvention $at.AddHours(5).AddMinutes(1)
    if (@($sent).Count -ne 1 -or $sent[0].acao -ne 'inventar') { throw 'Invenção própria: uma por vez, a cada poucas horas' }
    Receive-SlimeMovement @{id=$brain.movementId;dados=$json}
    if ($q.movementWindow -or $movementSteps.Count -ne 1 -or $memory -ne 'inventou um movimento') { throw 'Invenção própria não foi guardada' }
    foreach ($i in 1..11) { $null=Install-SlimeMovement $steps }
    $script:sent=@(); $brain.movementId=$null
    Request-SlimeInvention $at.AddHours(12)
    if (@($sent).Count) { throw 'Sem lugar livre, não apaga o que você aprovou' }
    $mind=[SlimeMind]::new(9); $movementSteps.Clear(); Remove-Item $mindFile
    $brain.movementId='teste'; $brain.movementSelf=$false
    Receive-SlimeMovement @{id='teste';dados=$json}
    if (-not $q.movementWindow -or $q.movementWindow.Tag.approve.IsEnabled) { throw 'Aprovação antes da prévia' }
    Click-Preview 2
    if ($mind.Choices[12] -or $q.movementWindow -or (Test-Path $mindFile)) { throw 'Recusa' }
    Show-SlimeMovementPreview $steps
    Finish-Preview
    Click-Preview 1
    if ($q.movementWindow.Tag.approve.IsEnabled) { throw 'Rever' }
    Finish-Preview
    Click-Preview 0
    if (-not $mind.Choices[12] -or $q.movementWindow -or -not (Test-Path $mindFile)) { throw $said }
    $state=[double[]]::new(48)
    if ($net.Step($state)[12] -ne 0) { throw 'Peso de saída' }
    $mind=[SlimeMind]::Parse([IO.File]::ReadAllText($mindFile))
    Initialize-SlimeMovements
    if ($movementSteps[12].Count -ne 6 -or $movementSteps[12][4].texto -ne 'Olá!') { throw 'Após reinício' }
    [void](Invoke-SlimeMovementCommand 'movimento 12')
    if ($q.st -ne 'movement' -or $mind.LastAct -ne 12 -or (Update-SlimeMovement $blob) -le 0) { throw 'Execução' }
    Set-State 'drag'
    if ($q.movement) { throw 'Reflexo' }
    $q.st='idle'
    foreach ($i in 13..23) {
        if ((Install-SlimeMovement $steps) -ne $i) { throw 'Posição livre' }
    }
    $mind.Q[18]=-0.9
    $mind.Wt[180]=0.8
    if ((Install-SlimeMovement $steps) -ne 18 -or $mind.Wt[180] -or $mind.Q[18]) { throw 'Substituição' }
    $mind.Hint=[Func[int,double]]{param($i) if ($i -eq 18) { 1.0 } else { -1.0 }}
    $mind.T=1000
    $mind.SceneLeft=1
    $mind.LastWasAct=$false
    if ($mind.Decide() -ne 'movement' -or $mind.LastAct -ne 18) { throw 'Escolha autônoma' }
    $q.reducedMotion=$true
    if (Start-SlimeMovement 18) { throw 'Movimento reduzido' }
    'Movimentos: tudo certo.'
} finally {
    if ($q.movementWindow) { $q.movementWindow.Close() }
    [IO.Directory]::Delete($work,$true)
}
