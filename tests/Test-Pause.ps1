$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path "$root/slime-brain.ps1")) { $root=$PSScriptRoot }
. "$root/slime-brain.ps1"
$q=@{observeWindow=$true;observeTyping=$true;ctx='';st='idle';refuge=$null}
$brain.ready=$true
$brain.channel=$true
$senses=@{IdleSeconds=0}
$sent=[Collections.ArrayList]::new()
function Send-Brain($message) { [void]$sent.Add($message) }
function Say { }
function Check($name,$ok) { if(-not $ok){throw $name}; "  ok   $name" }
$epoch=[datetime]::new(2026,12,27,10,0,0)
function Observe([string]$context,[int]$start,[int]$end) {
    $q.ctx=$context
    $q.quiet=$context -eq 'meet'
    for($i=$start;$i -le $end;$i++){ Update-SlimeMeetingPause $epoch.AddSeconds($i) }
}
Observe meet 0 65
Check 'desligado por padrão' (-not $brain.afterMeeting)
[void](Invoke-SlimeBrainCommand 'projetos on')
$sent.Clear()
Observe meet 0 65
Observe doc 66 77
Observe meet 78 151
Check 'alternar janelas e voltar não conta pausa' ($sent.Count -eq 0)
Observe '' 152 160
Check 'confirma o fim pelo comando' ((Invoke-SlimeBrainCommand 'fim da reunião') -and $brain.afterMeeting.confirmed)
Observe sheet 161 166
Observe chat 167 190
Observe code 191 230
Check 'só duração e confirmação atravessam o canal' ($sent.Count -eq 1 -and $sent[0].Count -eq 3 -and
    $sent[0].tipo -eq 'pausa_local' -and $sent[0].segundos -eq 39 -and $sent[0].confirmado)
Observe meet 231 300
Observe doc 301 345
Check 'saída da janela fica separada de fim confirmado' ($sent.Count -eq 2 -and -not $sent[1].confirmado)
Observe meet 346 417
$q.observeWindow=$false
Observe doc 418 420
$q.observeWindow=$true
Observe code 421 455
Check 'desativar observação cancela uma amostra' ($sent.Count -eq 2 -and -not $brain.afterMeeting)
Observe meet 456 533
Observe code 700 760
Check 'suspensão não vira pausa' ($sent.Count -eq 2)
Observe meet 761 845
Observe doc 846 849
[void](Invoke-SlimeBrainCommand 'projetos off')
Check 'desligar descarta a medição' (-not $brain.pauseStudy -and -not $brain.afterMeeting)
[void](Invoke-SlimeBrainCommand 'por que a pausa?')
Check 'comando de explicação é local' ($sent[-1].acao -eq 'motivo_pausa')
[void](Invoke-SlimeBrainCommand 'projetos esquecer pausa')
Check 'esquecimento envia apenas a ação' ($sent[-1].acao -eq 'apagar_pausa' -and $sent[-1].Count -eq 2)
