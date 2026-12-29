$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path "$root/slime-mind.cs")) { $root=$PSScriptRoot }
Add-Type -Path "$root/slime-mind.cs"
$rank=[SlimeMind].GetMethod('Rank',[Reflection.BindingFlags]'Instance,NonPublic')
function Pick-Option($agent) {
    $argsRank=@($false,$null,$null)
    $order=$rank.Invoke($agent,$argsRank)
    if ($argsRank[1][12] -le -50 -or $argsRank[1][13] -le -50) { throw 'Opção indisponível' }
    ($order | Where-Object { $_ -in 12,13 } | Select-Object -First 1)
}
function Observe-Option($agent,[int]$slot,[bool]$good) {
    $agent.X[3]=.85
    $agent.Pending=$slot
    $agent.PendingAt=$agent.T
    [void]$agent.Decide()
    $agent.Step(2,9,$false,$false,0)
    $agent.X[3]=if ($good) { .5 } else { .95 }
    $agent.FinishEffect($false)
    $agent.Step(70,9,$false,$false,0)
    $agent.X[3]=.85
}
$identified=0
$delay=@()
foreach ($seed in 1..40) {
    $m=[SlimeMind]::new($seed)
    $m.SetMovement(12,'a',2,1)
    $m.SetMovement(13,'b',2,1)
    $m.Sense(1,9,$false,$false,$false,$false,'chat',$false,$false)
    # As duas alternativas têm a mesma duração. Outras ações ficam disponíveis.
    foreach ($j in 0..9) { $m.Count[$j]=10 }
    $good=12+($seed%2)
    $other=25-$good
    foreach ($i in 1..6) {
        Observe-Option $m $good $true
        Observe-Option $m $other $false
    }
    if ((Pick-Option $m) -eq $good) { $identified++ }
    $elapsed=21
    foreach ($i in 1..20) {
        $slot=if ($i%2) { $good } else { $other }
        Observe-Option $m $slot ($slot -eq $other)
        if ((Pick-Option $m) -eq $other) { $elapsed=$i; break }
    }
    $delay+=$elapsed
}
$ordered=@($delay | Sort-Object)
$median=($ordered[19]+$ordered[20])/2
"Identificação $identified/40; mediana $median; inversões $($delay -join ',')"
if ($identified -lt 32 -or $median -gt 10) { throw 'Critério de identificação e inversão' }
