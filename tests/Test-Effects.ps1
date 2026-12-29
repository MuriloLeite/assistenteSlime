param([string]$Baseline='', [ValidateRange(1,365)][int]$Days=30, [int]$FirstSeed=1,
    [int]$EnvironmentSeed=($FirstSeed+3100),
    [Nullable[int]]$PolicySeed,[datetime]$StartDate="2026-01-05",[ValidateRange(1,6)][int]$SeedCount=6)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-core.cs'))) { $root=$PSScriptRoot }
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.Xaml
# Versões antigas da mente precisam das classes de rotina da mesma revisão.
$source=$root
if ($Baseline -and (Test-Path -LiteralPath $Baseline -PathType Container)) {
    $source=(Resolve-Path -LiteralPath $Baseline).Path
}
$files=@('slime-refuge.cs','slime-routine.cs','slime-goals.cs','slime-stories.cs','slime-core.cs') | ForEach-Object { Join-Path $source $_ }
if (Test-Path "$source/slime-quarto.cs") { $files+=Join-Path $source 'slime-quarto.cs' }
if ($Baseline -and $source -eq $root -and (Test-Path -LiteralPath $Baseline -PathType Leaf)) {
    $files+=(Resolve-Path -LiteralPath $Baseline).Path
} else {
    $files+=Join-Path $source 'slime-mind.cs'
}
$files+=Join-Path $PSScriptRoot 'SlimeEffects.cs'
Add-Type -Path $files -ReferencedAssemblies PresentationFramework,PresentationCore,WindowsBase,System.Xaml
if (-not $Baseline) {
    $sample=[SlimeMind]::new(5)
    $sample.SetMovement(12,'teste',2,71)
    $sample.X[3]=.9
    [void]$sample.PlayMovement(12)
    $sample.Step(2,9,$false,$false,0)
    $sample.FinishEffect($false)
    $outcome=$sample.LastReturn
    if ($outcome.Net -le 0 -or $outcome.Effort -le 0 -or $outcome.Relief -le 0) { throw 'Saldo contra espera' }
    $sample.Step(58,9,$false,$false,0)
    if ([double]::IsNaN($outcome.Sustained) -or $outcome.Sustained -ge $outcome.Net) { throw 'Horizonte de 60 s' }
    [void]$sample.PlayMovement(12)
    $sample.FinishEffect($false)
    $outcome=$sample.LastReturn
    [void]$sample.PlayMovement(12)
    if (-not $outcome.Censored -or -not [double]::IsNaN($outcome.Sustained)) { throw 'Ação concorrente' }
    $homeTest=[SlimeRefuge]::new([datetime]::UtcNow)
    $routine=[SlimeRoutine]::new($homeTest)
    [void]$routine.Eat($sample,0,80,$false)
    if ($sample.LastMeal.Net -le 0 -or $sample.LastMeal.Seconds -ne 0) { throw 'Refeição' }
    $homeTest.Begin(0,.8)
    $homeTest.Tick(60)
    [void]$homeTest.Finish(.8*[math]::Exp(-60/1500))
    if ([math]::Abs($homeTest.LastSleepBenefit) -gt 1e-9 -or [double]::IsNaN($homeTest.LastSleepBenefit)) { throw 'Sono comum' }
    'Retornos de ação, refeição, sono e censura verificados.'
    $success=[SlimeMind]::new(81)
    $failure=[SlimeMind]::new(81)
    foreach ($i in 1..8) {
        foreach ($agent in $success,$failure) {
            $agent.X[3]=.9
            $agent.Pending=4
            $agent.PendingAt=$agent.T
            [void]$agent.Decide()
            $agent.Step(8,9,$false,$false,0)
            if ($agent -eq $success) { $agent.FinishEffect($false) }
            else { $agent.FailEffect() }
        }
    }
    $domain=[SlimeMind+Domain]::Motion
    if ($success.Confidence($domain) -le .5 -or $failure.Confidence($domain) -ge .5) { throw 'Histórias de tentativas' }
    $saved=$success.Save()
    $other=$failure.Save()
    $swapped=[SlimeMind]::Parse([regex]::Replace($saved,'(?m)^domainSuccess=.*$',([regex]::Match($other,'(?m)^domainSuccess=.*$')).Value))
    if ($swapped.DomainAdjustment(4) -ne $failure.DomainAdjustment(4) -or $swapped.DomainAdjustment(4) -ge $success.DomainAdjustment(4) -or
        $swapped.DomainAdjustment(1) -ne 0) { throw 'Troca de história por domínio' }
    $before=$success.Confidence($domain)
    $success.Pending=4
    $success.PendingAt=$success.T
    [void]$success.Decide()
    $success.FinishEffect($true)
    if ($success.Confidence($domain) -ne $before) { throw 'Interrupção externa alterou confiança' }
    $swapped.Unlearn()
    if ($swapped.Confidence($domain) -ne .5) { throw 'Expurgo da confiança' }
    'Confiança por domínio e troca de história verificadas.'
    function Invoke-HabitStep($agent,[int]$slot,[bool]$failed=$false) {
        $agent.X[3]=.9
        $agent.Pending=$slot
        $agent.PendingAt=$agent.T
        [void]$agent.Decide()
        $agent.Step(2,9,$false,$false,0)
        if ($failed) { $agent.FailEffect() } else { $agent.FinishEffect($false) }
    }
    $habit=[SlimeMind]::new(19)
    foreach ($day in 1..2) {
        foreach ($slot in 4,5,6) { Invoke-HabitStep $habit $slot }
        if ($day -eq 1 -and $habit.HabitCount) { throw 'Hábito formado em um dia' }
        $habit.Step(86400,9,$true,$true,0)
    }
    if ($habit.HabitCount -ne 3) { throw 'Pares e trinca' }
    $habit=[SlimeMind]::Parse($habit.Save())
    Invoke-HabitStep $habit 4
    $pair=$habit.HabitAdjustment(5)
    Invoke-HabitStep $habit 5
    if ($pair -le 0 -or $habit.HabitAdjustment(6) -le 0) { throw 'Sequência não aprendida' }
    $habit.Sense(1,9,$false,$false,$false,$false,'code',$false,$false)
    if ($habit.HabitAdjustment(6)) { throw 'Pista incompatível' }
    $habit.Sense(1,9,$false,$false,$false,$false,'chat',$false,$false)
    Invoke-HabitStep $habit 6 $true
    if ($habit.HabitCount -ne 1) { throw 'Extinção do resultado' }
    $habit.Unlearn()
    if ($habit.HabitCount) { throw 'Hábito órfão' }
    'Pares, trincas, pistas, recarga e extinção verificados.'
    $m=[SlimeMind]::new(13)
    $m.SetMovement(12,'teste',2,71)
    foreach ($i in 1..8) {
        $m.X[3]=.9
        if (-not $m.PlayMovement(12)) { throw 'Movimento aprovado indisponível' }
        $m.Step(2,9,$false,$false,.2)
        $m.X[3]=.6
        $m.FinishEffect($false)
        if ($i -le 3 -and $m.EffectAdjustment(12)) { throw 'Ajuste prematuro' }
    }
    if ($m.BeforeEffect[3] -ne .9 -or $m.AfterEffect[3] -ne .6 -or $m.EffectAdjustment(12) -le 0) { throw 'Alívio observado' }
    $saved=$m.Save()
    $m=[SlimeMind]::Parse($saved)
    if ($m.Observed(12,0).Completed -ne 8 -or $m.ObservingEffect -or $m.Save() -cne $saved -or
        $m.BeforeEffect[3] -ne .9 -or $m.AfterEffect[3] -ne .6) { throw 'Recarga' }
    $m.Sense(1,9,$false,$false,$false,$false,'code',$false,$false)
    if ($m.EffectAdjustment(12)) { throw 'Misturou contextos' }
    [void]$m.PlayMovement(12)
    $m.Event('interrupt',0)
    $m.FinishEffect($false)
    $result=$m.Observed(12,1)
    if ($m.Q[12] -ne 0 -or $result.Completion -ge .5) { throw 'Interrupção alterou preferência ou não alterou disponibilidade' }
    if ($result.Completed -or $result.Interrupted -ne 1 -or -not $m.LastEffectInterrupted) { throw 'Interrupção' }
    [void]$m.PlayMovement(12)
    $m.Step(1000,10,$true,$true,0)
    $m.FinishEffect($false)
    if ($result.Completed -or $m.ObservingEffect) { throw 'Suspensão' }
    [void]$m.PlayMovement(12)
    $m.FailEffect()
    $m.FailEffect()
    if ($result.Failed -ne 1 -or $result.Interrupted -ne 1 -or $result.Completed) { throw 'Falha confundida com interrupção' }
    $restored=[SlimeMind]::Parse($m.Save())
    if ($restored.Observed(12,1).Failed -ne 1 -or $restored.Observed(12,0).Measured -ne 8) { throw 'Recarga dos resultados' }
    $m.SetMovement(12,'outro',2,72)
    if ($m.Observed(12,0) -or $m.Observed(12,1)) { throw 'Movimento substituído' }
    $m=[SlimeMind]::Parse($saved)
    $m.Unlearn()
    if ($m.Observed(12,0)) { throw 'Esquecimento' }
}
if ($SeedCount -ne 6) {
    [SlimeEffects]::Run($Days,$FirstSeed,$EnvironmentSeed,$PolicySeed,$StartDate,$SeedCount)
} elseif ($PSBoundParameters.ContainsKey('PolicySeed') -or $PSBoundParameters.ContainsKey('StartDate') -or
    $PSBoundParameters.ContainsKey('EnvironmentSeed') -or $PSBoundParameters.ContainsKey('IndividualSeed')) {
    [SlimeEffects]::Run($Days,$FirstSeed,$EnvironmentSeed,$PolicySeed,$StartDate)
} else {
    [SlimeEffects]::Run($Days,$FirstSeed)
}
