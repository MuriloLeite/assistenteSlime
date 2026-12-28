param([string]$Baseline='', [ValidateRange(1,365)][int]$Days=30, [int]$FirstSeed=1)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-core.cs'))) { $root=$PSScriptRoot }
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.Xaml
$files=@('slime-refuge.cs','slime-routine.cs','slime-goals.cs','slime-stories.cs','slime-core.cs') | ForEach-Object { Join-Path $root $_ }
if ($Baseline) {
    $files+=(Resolve-Path $Baseline).Path
} else {
    $files+=Join-Path $root 'slime-mind.cs'
}
$files+=Join-Path $PSScriptRoot 'SlimeEffects.cs'
Add-Type -Path $files -ReferencedAssemblies PresentationFramework,PresentationCore,WindowsBase,System.Xaml
if (-not $Baseline) {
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
    if ($result.Completed -or $result.Interrupted -ne 1 -or -not $m.LastEffectInterrupted) { throw 'Interrupção' }
    [void]$m.PlayMovement(12)
    $m.Step(1000,10,$true,$true,0)
    $m.FinishEffect($false)
    if ($result.Completed -or $m.ObservingEffect) { throw 'Suspensão' }
    $m.SetMovement(12,'outro',2,72)
    if ($m.Observed(12,0) -or $m.Observed(12,1)) { throw 'Movimento substituído' }
    $m=[SlimeMind]::Parse($saved)
    $m.Unlearn()
    if ($m.Observed(12,0)) { throw 'Esquecimento' }
}
[SlimeEffects]::Run($Days,$FirstSeed)
