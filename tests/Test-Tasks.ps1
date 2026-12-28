# Casos da tarefa 3.2. Estado em memória, relógio controlado, sem API.
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-tasks.ps1'))) { $root=$PSScriptRoot }
. (Join-Path $root 'slime-data.ps1')
. (Join-Path $root 'slime-when.ps1')
. (Join-Path $root 'slime-tasks.ps1')
. (Join-Path $root 'slime-acts.ps1')
function Check($name,$ok) { if (-not $ok) { throw "FALHA $name" }; "  ok   $name" }
$now=[datetime]::new(2026,4,15,10,0,0)
$q=@{tasks=[Collections.ArrayList]::new();pomo='';xp=0;lvl=1;taskFocusId='';taskFocusSince=0}
function Save-State { if ($q.failSave) { throw 'disco cheio' } }
function Get-Lvl { 1 }
function Say {}
function Set-State($state) {$q.st=$state}
function Update-Silence {}
function Invoke-SlimeMindCommand { $false }
function Invoke-SlimeBrainCommand { $false }
function Add-NaturalRem { $false }
$ast=[Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'slime.ps1'),[ref]$null,[ref]$null)
. ([scriptblock]::Create($ast.Find({param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Run-Cmd'},$true).Extent.Text))

$old=ConvertFrom-SlimeState 'tasks=[{"id":"abc","text":"Revisão","priority":"Alta","completed":false,"rewarded":true,"completedDay":""}]'
$a=(ConvertFrom-Json $old.tasks)[0]
Initialize-SlimeTask $a $now
Check 'arquivo antigo preserva dados e ganha os quatro campos' ($a.id -eq 'abc' -and $a.rewarded -and $a.criada -eq '20260415' -and $a.previsto -eq 0 -and $a.gasto -eq 0 -and $a.adiada -eq 0)
$a.previsto=240; $a.adiada=2
Check 'antes dos limites fica quieto' (-not @(Get-SlimeTaskFindings $a ($now.AddDays(13))).Count)
$a.previsto=241; $a.adiada=3
Check '14 dias, 3 adiamentos e mais de 4 h' (@(Get-SlimeTaskFindings $a ($now.AddDays(14))).Count -eq 3)
$a.completed=$true
Check 'concluída não recebe alerta' (-not @(Get-SlimeTaskFindings $a ($now.AddDays(15))).Count)
$a.completed=$false
$b=New-SlimeTask 'Escrever' 'Normal' 20
[void]$q.tasks.Add($a); [void]$q.tasks.Add($b)
$q.pomo='work'; $q.pEnd=$now.AddMinutes(25)
Set-SlimeTaskLink $a.id $now
Sync-SlimeTaskTime ($now.AddMinutes(4))
Sync-SlimeTaskTime ($now.AddMinutes(4))
Set-SlimeTaskLink $b.id ($now.AddMinutes(6))
Check 'trocar de tarefa não duplica o crédito' ($a.gasto -eq 6 -and $b.gasto -eq 0)
Sync-SlimeTaskTime ($now.AddMinutes(7.5))
$q.pomo='paused'; Sync-SlimeTaskTime ($now.AddMinutes(20))
Check 'pausado conserva os segundos' ($b.gasto -eq 1.5)
$q.pomo='work'; $q.taskFocusSince=$now.AddMinutes(20).Ticks
$q.pEnd=$now.AddMinutes(23)
Sync-SlimeTaskTime ($now.AddMinutes(50))
$q.pomo='break'; Sync-SlimeTaskTime ($now.AddMinutes(60))
Check 'não cobra intervalo nem tempo após o prazo' ($b.gasto -eq 4.5)
$q.pomo=''; $q.focusDefaultMinutes=25; $q.cycleCount=1
Start-SlimeFocus 25 $a.id
$q.taskFocusSince=[datetime]::Now.AddMinutes(-2).Ticks
Run-Cmd 'pausar'
$gasto=$a.gasto
Check 'pausar pelo comando soma só o trabalho' ($q.pomo -eq 'paused' -and [math]::Abs($gasto-8) -lt .02)
Run-Cmd 'retomar'
Check 'retomar reinicia a contagem' ($q.pomo -eq 'work' -and [math]::Abs(($q.taskFocusSince-[datetime]::Now.Ticks)/1e7) -lt 3)
Run-Cmd 'parar'
Check 'parar desfaz o vínculo' (-not $q.taskFocusId -and [math]::Abs($a.gasto-$gasto) -lt .02)
$q.tasks.Clear()
foreach ($real in 30,40,60,80,1200) {
    $t=New-SlimeTask "Caso $real" 'Normal' 40; $t.completed=$true; $t.gasto=$real
    [void]$q.tasks.Add($t)
    if ($q.tasks.Count -eq 4) { Check 'não sugere com quatro' ($null -eq (Get-SlimeTaskFactor)) }
}
$ignored=New-SlimeTask 'Sem previsão' 'Normal' 0; $ignored.completed=$true; $ignored.gasto=4; [void]$q.tasks.Add($ignored)
[void]$q.tasks.Add($b)
Check 'cinco medidas, mediana sem distorção pelo extremo' ((Get-SlimeTaskFactor) -eq 1.5)
Check 'prazo sugerido de 30 min para 20 previstos' ((Get-SlimeTaskEstimate 20 (Get-SlimeTaskFactor)) -eq 30)
$q.taskUI=@{proposal=@{id=$b.id;steps=@('Rascunhar','Revisar')}}
$q.failSave=$true
try { Add-SlimeTaskSteps $b $q.taskUI.proposal.steps } catch {}
Check 'salvamento falhou: nenhum passo parcial' ($q.tasks.Count -eq 7)
$q.failSave=$false
Add-SlimeTaskSteps $b $q.taskUI.proposal.steps
Check 'passos aceitos entram juntos; a original continua aberta' ($q.tasks.Count -eq 9 -and $q.tasks[-1].text -eq 'Revisar' -and -not $b.completed)

$t=New-SlimeTask 'Sexta' 'Alta' 20; $t.completed=$true; $t.gasto=40; [void]$q.tasks.Add($t)
Check 'mediana par usa os dois centros' ((Get-SlimeTaskFactor) -eq 1.75)
Check 'aceita duração natural e previsão opcional' ((Get-SlimeTaskMinutes '1h30') -eq 90 -and (Get-SlimeTaskMinutes '') -eq 0)
$invalid=$false; try { Get-SlimeTaskMinutes 'ontem' } catch { $invalid=$true }
Check 'previsão inválida é recusada' $invalid

# Exercita o mesmo caminho dos botões, sem criar janela nem enviar dados pela rede.
$brain=@{ready=$true; channel=1}; $cv=@{Visibility='Visible'}
$sent=[Collections.ArrayList]::new()
function Send-Brain($m) { [void]$sent.Add($m) }
function Update-SlimeTaskSelection {}
function Refresh-Tasks($selectId) { if($selectId) { $q.taskList.SelectedItem.Tag=$selectId } }
$q.taskList=@{SelectedItem=@{Tag=$b.id}}
$q.taskUI=@{status=@{Text=''};preview=@{Visibility='Collapsed'};previewText=@{Text=''};divide=@{};now=@{}}
$q.claude=$true; $q.privacidade='resumo'; $q.dormindo=$false
Request-SlimeTaskHelp 'dividir'
Check 'resumo bloqueia o envio antes do canal' (-not $sent.Count)
$q.privacidade='aberto'
Request-SlimeTaskHelp 'dividir'
Check 'dividir leva só o item escolhido' ($sent.Count -eq 1 -and $sent[0].tarefa.texto -eq $b.text -and -not $sent[0].tarefas)
$msg=@{acao='dividir';id=$sent[0].id;passos=@('Escolher exemplo','Redigir seção')}
Receive-SlimeTaskHelp $msg
Check 'prévia aguarda o sim' ($q.taskUI.preview.Visibility -eq 'Visible' -and $q.tasks.Count -eq 10)
Clear-SlimeTaskProposal
Confirm-SlimeTaskSteps
Check 'recusar não insere' ($q.tasks.Count -eq 10)
Request-SlimeTaskHelp 'dividir'
Receive-SlimeTaskHelp $msg
Check 'ignora resposta atrasada da solicitação anterior' (-not $q.taskUI.proposal)
$msg.id=$sent[-1].id
Receive-SlimeTaskHelp $msg
Confirm-SlimeTaskSteps; Confirm-SlimeTaskSteps
Check 'aceite explícito adiciona uma vez' ($q.tasks.Count -eq 12 -and $q.tasks[-1].parentId -eq $b.id)
for ($i=0;$i -lt 3;$i++) { Invoke-SlimeTaskChange 'postpone' }
Check 'adiar soma um dia por clique' ($b.adiada -eq 3 -and $b.adiadaAte -eq [DateTime]::Today.AddDays(3).ToString('yyyyMMdd'))
Request-SlimeTaskHelp 'agora'
Check 'só inclui as quatro disponíveis hoje' ($sent[-1].tarefas.Count -eq 4)
Receive-SlimeTaskHelp @{acao='agora';id=$sent[-1].id;numero=2;motivo='Cabe no intervalo.'}
Check 'agora só seleciona uma tarefa' ((Get-SlimeSelectedTask).text -eq 'Revisar' -and $q.tasks.Count -eq 12 -and -not $q.taskFocusId)
$selected=Get-SlimeSelectedTask
Invoke-SlimeTaskChange 'toggle'; Invoke-SlimeTaskChange 'toggle'; Invoke-SlimeTaskChange 'toggle'
Check 'reabrir não duplica recompensa' ($q.xp -eq 5 -and $selected.rewarded)
$q.failSave=$true
Invoke-SlimeTaskChange 'toggle'
Check 'reversão em erro de escrita' ($selected.completed -and $q.xp -eq 5)
