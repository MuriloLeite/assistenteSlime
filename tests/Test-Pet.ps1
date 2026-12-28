$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-core.cs'))) { $root=$PSScriptRoot }
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.Xaml
$files=@('slime-core.cs','slime-life.cs','slime-mind.cs','slime-voice.cs') | ForEach-Object { Join-Path $root $_ }
Add-Type -Path $files -ReferencedAssemblies PresentationFramework,PresentationCore,WindowsBase,System.Xaml

function Sample($u,$v,$eligible=$true) {
    $p=$matrix.Transform([Windows.Point]::new($u*$scale,$v*$scale))
    $inside=$blob.Hit($p.X,$p.Y,$scale,$matrix)
    if ($blob.Touch($p.X+100,$p.Y+200,100,200,$scale,$matrix,$inside,$eligible,$reduced)) {
        $mind.Event('pet',8)
    }
    [void]$blob.Paint($bitmap)
}

foreach ($scale in 1.5,2,2.5,3) {
    $blob=[Blob]::new()
    $mind=[SlimeMind]::new(7)
    $matrix=[Windows.Media.Matrix]::new(1.1,.05,.02,.95,3,4)
    $bitmap=[Windows.Media.Imaging.WriteableBitmap]::new(64,48,96,96,[Windows.Media.PixelFormats]::Pbgra32,$null)
    $reduced=$false
    [void]$blob.Paint($bitmap)
    $rest=[Convert]::ToBase64String($blob.Render())
    foreach ($point in @(@(22.5,25.5,$false),@(32.5,34.5,$true),@(32.5,24.5,$true),@(45.5,34.5,$false))) {
        $p=$matrix.Transform([Windows.Point]::new($point[0]*$scale,$point[1]*$scale))
        if ($blob.Hit($p.X,$p.Y,$scale,$matrix) -ne $point[2]) { throw "Contorno em $scale / $point" }
    }
    for ($i=0;$i -lt 40;$i++) { Sample 32 34 }
    for ($i=0;$i -lt 28;$i++) { Sample (26+6*($i%3)) 34 }
    for ($i=0;$i -lt 24;$i++) { Sample (26+.5*$i) 34 $false }
    if ($mind.Pets -or $blob.PetStrength) { throw "Contato indevido em $scale" }
    $frames=[Collections.Generic.HashSet[string]]::new()
    for ($i=0;$i -lt 144;$i++) {
        Sample (32+6*[math]::Sin($i/9)) 30
        if ($i -gt 24) { [void]$frames.Add([Convert]::ToBase64String($blob.Render())) }
        if ($i -eq 75) {
            # A borda pode escapar por alguns quadros e o mouse pode acelerar no mesmo gesto.
            1..3 | ForEach-Object { Sample 41 26 }
            Sample 27 34
        }
    }
    if ($mind.Pets -ne 1 -or $frames.Count -lt 10) { throw "Gesto longo em $scale / $($mind.Pets) / $($frames.Count)" }
    for ($i=0;$i -lt 30;$i++) { Sample 12 30 }
    if ($blob.PetActive -or $blob.PetStrength -or [Convert]::ToBase64String($blob.Render()) -ne $rest) {
        throw "Recuperação em $scale"
    }
    $reduced=$true
    for ($i=0;$i -lt 40;$i++) { Sample (32+5*[math]::Sin($i/7)) 34 }
    if ($mind.Pets -ne 2 -or $blob.PetStrength -or [Convert]::ToBase64String($blob.Render()) -ne $rest) {
        throw "Segundo gesto com movimento reduzido em $scale"
    }
    Write-Output "Carinho $scale x, $($frames.Count) formas, $($mind.Pets) gestos"
}
