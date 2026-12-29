$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path "$root/slime-brain.ps1")) { $root=$PSScriptRoot }
. "$root/slime-brain.ps1"
function Check($name,$ok) { if(-not $ok) {throw $name}; "  ok   $name" }
$mind=[pscustomobject]@{novelty=0.0}
$mind | Add-Member ScriptMethod NoticeNovelty { param($value) $this.novelty=$value }
$model=[pscustomobject]@{RealTransitions=20;spread=.08}
$model | Add-Member ScriptMethod Forecast {
    param($state,$act,$channel)
    [pscustomobject]@{Novelty=.08;Expected=.2;Spread=$this.spread}
}
$q=@{quiet=$false}
$brain.ready=$true
$brain.curiosityStudy=$true
$brain.lastHopStudy=[DateTime]::MinValue
$sent=[Collections.ArrayList]::new()
function Send-Brain($message) { [void]$sent.Add($message) }
$epoch=[datetime]::new(2026,12,27,10,0,0)
function Example([int]$time,[int]$act,[bool]$away=$false,[bool]$typing=$true,[bool]$valid=$true,[int]$flags=0) {
    $values=[double[]]::new(48)
    $values[5]=.7; $values[21]=1; $values[28]=[int]$away
    $m=@{Time=$epoch.AddSeconds($time);Act=$act;State=$values;Flags=$flags}
    Update-SlimeCuriosity $model $m $valid $typing
}
Example 0 0
Check 'não responde à previsão no mesmo instante' ($sent.Count -eq 0 -and $mind.novelty -eq .08)
Example 10 6
Example 20 10
Check 'saltos próximos contam uma vez e só enviam o resumo' ($sent.Count -eq 1 -and $sent[0].Count -eq 5 -and
    $sent[0].alvo -eq 'salto' -and $sent[0].previsto -eq .2 -and $sent[0].observado -eq .7)
Example 30 10 $true
Example 40 10
Example 50 255
Check 'discordância igual gera pergunta de retorno e não de salto' ($sent.Count -eq 2 -and
    $sent[1].alvo -eq 'retorno' -and $sent[1].observado -eq 1 -and $sent[1].discordancia -eq $sent[0].discordancia)
Example 60 10 $true
Example 70 10
Example 80 10 $false $false
Check 'revogar digitação descarta pergunta pendente' ($sent.Count -eq 2)
Example 90 5
Example 100 10 $false $true $true 2
Example 160 0
Example 221 10
Example 240 0
Example 250 10 $false $true $false
Check 'lacuna, suspensão e foco descartam previsão anterior' ($sent.Count -eq 2)
$model.RealTransitions=0
Example 310 0
Example 320 10
Check 'modelo sem treino não cria evidência' ($sent.Count -eq 2)
$model.RealTransitions=20
Example 390 0
$brain.curiosityStudy=$false
Example 400 10
Check 'projetos off elimina o par pendente e mantém o estímulo local' ($sent.Count -eq 2 -and -not $brain.localForecast -and $mind.novelty -eq .08)
$brain.curiosityStudy=$true
Example 500 0
$old=$model
$model=[pscustomobject]@{RealTransitions=0}
Example 510 255
Check 'novo treino invalida a previsão pendente' ($sent.Count -eq 2 -and -not $brain.localForecast)
$model=$old
Example 520 10 $true $false
Example 530 10
Example 540 10
Check 'não infere a volta depois de uma pausa com a permissão desligada' ($sent.Count -eq 2)
foreach ($i in 1..3) {
    Example (600+$i*90) 0
    Example (610+$i*90) 10
}
Check 'erro recorrente fica na faixa horária observada' ($brain.forecastErrors['salto.20'].changed -and -not $brain.forecastErrors['salto.21'])
$before=$brain.forecastErrors['salto.20'].samples
Example 1000 0
$sample=@{Time=$epoch.AddSeconds(1010);Act=10;State=[double[]]::new(48);Flags=0}
Update-SlimeCuriosity $model $sample $true $true $sample $false
Check 'sensor indisponível descarta o par sem alterar o histórico' ($brain.forecastErrors['salto.20'].samples -eq $before -and -not $brain.localForecast)
