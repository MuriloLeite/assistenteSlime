$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-core.cs'))) { $root=$PSScriptRoot }
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.Xaml
Add-Type -Path (Get-ChildItem $root -Filter 'slime-*.cs').FullName -ReferencedAssemblies PresentationFramework,PresentationCore,WindowsBase,System.Xaml
. "$root/slime-play.ps1"
$blob=[Blob]::new()
$q=@{st='fall';reducedMotion=$false}
$rnd=[Random]::new(7)
$sw=1200; $gy0=900; $minX=24; $maxX=1176
. "$root/slime-body.ps1"
$habitatOn=$true
$ledgeSpec='300,900,700'
foreach ($scale in 1.5,2,2.5,3) {
    $half=12*$scale
    $ceiling=900-24*$scale
    foreach ($target in 'left','right','ceil','floor') {
        $impactForecast.Clear()
        $x=600; $h=300; $vx=0; $vh=0
        switch ($target) {
            'left'  { $x=$half+40; $vx=-8 }
            'right' { $x=1200-$half-40; $vx=8 }
            'ceil'  { $h=$ceiling-39; $vh=10 }
            'floor' { $h=40; $vh=-7 }
        }
        $last=7
        for ($i=0;$i -lt 6;$i++) {
            # A largura muda com a mola, mesmo quando a trajetória não muda.
            $impactForecast.Predict($x,$h,$vx,$vh,1200,($half+4*($i%2)),$ceiling)
            if ($impactForecast.Target -ne $target -or $impactForecast.Frames -ge $last) { throw "Alvo instável $scale $target" }
            $last=$impactForecast.Frames
            $vh-=.6; $x+=$vx; $h+=$vh; $vx*=.99
            $pose=Get-SlimeAirPose $vh $vx $h $false
            if ($last -eq 1) {
                if ($life.Approach -or $impactForecast.Fraction -lt 0 -or $impactForecast.Fraction -gt 1) { throw "Contato $scale $target" }
                break
            }
            $life.Run($blob,'fall',$x,$h,0,0,1,$false)
            if ($blob.eye -ne 3 -or $blob.brow -ne -1 -or $blob.mouth -ne 10 -or $life.Brace -le 0) {
                throw "Expressão $scale $target"
            }
            if (($target -eq 'left' -and $blob.eyeDx -ge 0) -or ($target -eq 'right' -and $blob.eyeDx -le 0) -or
                ($target -eq 'ceil' -and $blob.eyeDy -ge 0) -or ($target -eq 'floor' -and $blob.eyeDy -le 0)) {
                throw "Olhar $scale $target"
            }
            if ($last -eq 2 -and $pose.stretch -ge 1) { throw "Contração $scale $target" }
        }
        if ($last -ne 1) { throw "Sem contato $scale $target" }
    }
    $impactForecast.Predict(($half+5),5,-10,-4.4,1200,$half,$ceiling)
    if ($impactForecast.Target -ne 'left') { throw "Parede antes do chão" }
    $impactForecast.Predict(($half+5),5,-10,-9.4,1200,$half,$ceiling)
    if ($impactForecast.Target -ne 'floor') { throw "Empate deve favorecer o chão" }
    $impactForecast.Predict(($half+40),60,-8,-2,1200,$half,$ceiling)
    $impactForecast.Predict(($half+32),57.4,8,-2.6,1200,$half,$ceiling)
    if ($impactForecast.Target) { throw "Mudança de direção $scale" }
    $impactForecast.Predict(600,30,0,-8,1200,$half,$ceiling)
    $q.reducedMotion=$true
    $pose=Get-SlimeAirPose -8.6 0 21.4 $false
    if ($life.Approach -ne 'floor' -or $life.Brace -or $pose.rotation) { throw "Movimento reduzido $scale" }
    $q.reducedMotion=$false
    $q.st='hop'
    $pose=Get-SlimeAirPose -5 0 8 $true
    if ($life.Approach -ne 'floor') { throw "Salto $scale" }
    $pose=Get-SlimeAirPose -6 0 0 $true
    if ($life.Approach) { throw "Expressão do pouso $scale" }
    $q.st='fall'
    $S=$scale
    Initialize-FakeLedges
    Get-SlimeLedges
    $q.noLandUntil=[int]::MinValue
    $q.x=600; $q.h=240; $q.vh=-7
    Update-Perch
    $impactForecast.Predict($q.x,$q.h,0,$q.vh,$sw,$half,($gy0-24*$S))
    if (-not $perch.On -or $gy0 -ne 700 -or $impactForecast.Target -ne 'floor') { throw "Plataforma $scale" }
    [Terrain]::Fake.Clear()
    Update-Perch
    if ($perch.On -or $gy0 -ne 900 -or $q.h -ne 240 -or $impactForecast.Target) { throw "Plataforma removida $scale" }
    Write-Output "Impactos $scale x"
}
