# Rede local, sem interface, dados pessoais ou treino.
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-instinct.cs'))) { $root=$PSScriptRoot }
Add-Type -Path (Join-Path $root 'slime-instinct.cs')
function Check($name,$ok) { if (-not $ok) { throw "FALHA $name" }; "  ok   $name" }
function Rejected([byte[]]$data) {
    try { [void][SlimeNet]::Parse($data); $false }
    catch [System.IO.InvalidDataException] { $true }
}

$a=[SlimeNet]::new(42)
$b=[SlimeNet]::new(42)
$state=[double[]]::new(48)
$state[0]=1.0
Check '24.231 parâmetros' ($a.ParameterCount -eq 24231)
$first=$a.Step($state)
Check 'mesma semente' (($first -join ',') -eq ($b.Step($state) -join ','))
Check '39 saídas' ($first.Length -eq 39)
Check 'probabilidades válidas' (-not ($first[24..38] | Where-Object { $_ -lt 0 -or $_ -gt 1 }))
$sum=($first[25..36] | Measure-Object -Sum).Sum
Check '12 situações somam 1' ([math]::Abs($sum-1.0) -lt 1e-12)
$other=[SlimeNet]::new(43)
Check 'sementes diferentes' (($first -join ',') -ne ($other.Step($state) -join ','))
$saved=$a.Save()
$copy=[SlimeNet]::Parse($saved)
Check 'arquivo idêntico' ([Convert]::ToBase64String($saved) -eq [Convert]::ToBase64String($copy.Save()))
$next=$a.Step($state)
Check 'memória recorrente' (($first -join ',') -ne ($next -join ','))
Check 'continuação idêntica' (($next -join ',') -eq ($copy.Step($state) -join ','))
$a.Reset()
Check 'reinício' (($first -join ',') -eq ($a.Step($state) -join ','))
Check 'arquivo cortado' (Rejected $saved[0..($saved.Length-2)])
$saved[19]=$saved[19] -bxor 1
Check 'arquivo alterado' (Rejected $saved)
$state[0]=[double]::MaxValue
$state[1]=[double]::NegativeInfinity
$state[2]=[double]::NaN
$extreme=$a.Step($state)
Check 'entradas extremas' (-not ($extreme | Where-Object { [double]::IsNaN($_) -or [double]::IsInfinity($_) }))
$a.Reset()
for ($i=0;$i -lt 48;$i++) { $state[$i]=0.2 }
for ($i=0;$i -lt 200;$i++) { [void]$a.Step($state) }
$clock=[Diagnostics.Stopwatch]::StartNew()
for ($i=0;$i -lt 5000;$i++) { [void]$a.Step($state) }
$ms=$clock.Elapsed.TotalMilliseconds/5000
Check "passo médio de $ms ms" ($ms -lt 0.2)
