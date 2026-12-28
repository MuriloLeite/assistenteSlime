$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path "$root/slime-workshop.cs")) { $root=$PSScriptRoot }
Add-Type -Path "$root/slime-workshop.cs"
function Check($name,$ok) { if (-not $ok) { throw $name }; "  ok   $name" }
$work=[SlimeWorkshop]::new(27)
$step=[SlimeWorkshop]::Interval
for ($i=0;$i -lt $step-21;$i++) { [void]$work.Tick($true) }
Check 'ainda longe da próxima tarefa' (-not $work.Due -and -not $work.Ready -and $work.Next -eq 0)
[void]$work.Tick($true)
Check 'avisa com antecedência para ele andar até lá' ($work.Due -and -not $work.Ready)
for ($i=0;$i -lt 19;$i++) { [void]$work.Tick($true) }
Check 'o próximo tique age' ($work.Ready -and $work.Tick($true) -eq 'horta' -and $work.Next -eq 1)
Check 'colheita demora: no mínimo vinte minutos' (-not @(0,1,2,4,5,6,7,8,9 | Where-Object { [SlimeWorkshop]::Minutes($_) -lt 20 }))
for ($i=0;$i -lt $step+5;$i++) { [void]$work.Tick($true) }
$before=$work.Save()
foreach ($i in 1..60) { [void]$work.Tick($false) }
Check 'sem ele nada é plantado nem colhido' ($work.Save() -ceq $before)
$work.Enabled=$false
$before=$work.Save()
foreach ($i in 1..60) { [void]$work.Tick($true) }
Check 'desligamento persiste' ($work.Save() -ceq $before -and -not [SlimeWorkshop]::Load($before,1).Enabled)
$work.Enabled=$true
$copy=[SlimeWorkshop]::Load($work.Save(),123)
foreach ($i in 1..30000) {
    if ($work.Tick($true) -ne $copy.Tick($true)) { throw 'Resultado diferente após reiniciar' }
}
Check 'reinício reproduz colheitas e experiências' ($work.Save() -ceq $copy.Save())
foreach ($i in 1..150000) { [void]$work.Tick($true) }
$have=@(0..9 | ForEach-Object { $work.Stock($_) })
Check 'colhe de várias culturas, com estoque limitado' (@($have | Where-Object { $_ -gt 0 }).Count -ge 6 -and -not @($have | Where-Object { $_ -gt 6 }))
Check 'há sucessos e acidentes mesmo com experiência' ($work.Accidents -gt 0 -and $work.Successes -gt 5 -and $work.Risk -eq 10)
$item=[array]::IndexOf($have,($have | Measure-Object -Maximum).Maximum -as [int])
Check 'retirada consome somente o item solicitado' ($work.Take($item) -and $work.Stock($item) -eq $have[$item]-1 -and -not $work.Take(-1) -and -not $work.Take(3))
Check 'dados antigos ou danificados iniciam uma nova oficina' ([SlimeWorkshop]::Load('',1).Stock(0) -eq 0 -and
    [SlimeWorkshop]::Load('1,0,1,0,0,0,0,0,0,0,9,0,0,0,0,0',1).Plot(0) -eq 0)

# culturas com tempos próprios; a planta cresce sozinha; a horta antiga migra
# ele em casa até fazer $n serviços de horta
function Work($w,[int]$n) { $done=0; foreach ($i in 1..20000) { if ($done -ge $n) { break }; if ($w.Tick($true) -eq 'horta') { $done++ } } }
function Wait($w,[int]$seconds) { foreach ($i in 1..$seconds) { [void]$w.Tick($false) } }
function Plots($w) { @(0..2 | ForEach-Object { $w.Plot($_) }) -join ',' }

$w=[SlimeWorkshop]::new(7)
Check 'começa com a terra vazia e a geladeira vazia' ((Plots $w) -eq '0,0,0' -and -not @(0..9 | Where-Object { $w.Stock($_) }))
Work $w 6
Check 'ele planta e rega; nada nasce na hora' ((Plots $w) -eq '2,2,2')
$crops=@(0..2 | ForEach-Object { $w.Crop($_) })
Check 'escolhe culturas que existem' (-not @($crops | Where-Object { $_ -notin 0,1,2,4,5,6,7,8,9 })) "$crops"
$slow=@(0..2 | ForEach-Object { [SlimeWorkshop]::Minutes($w.Crop($_)) } | Measure-Object -Maximum).Maximum
Wait $w ($slow*60)
Check 'cresce sem ele, com o app aberto' ((Plots $w) -eq '4,4,4')
Wait $w 600
Check 'colher exige ele em casa' (-not @(0..9 | Where-Object { $w.Stock($_) }))
Work $w 1
$i=$w.LastCrop
Check 'colhe e guarda o que a cultura rende' ($w.Stock($i) -eq [SlimeWorkshop]::Yield($i) -and $w.Take($i))
Check 'cada uma tem seu tempo' ([SlimeWorkshop]::Minutes(4) -lt [SlimeWorkshop]::Minutes(5) -and [SlimeWorkshop]::Minutes(5) -lt [SlimeWorkshop]::Minutes(8))

$seen=@{}; foreach ($seed in 1..60) { $g=[SlimeWorkshop]::new($seed); Work $g 1; $seen[$g.Crop(0)]=1 }
Check 'não planta sempre a mesma coisa' ($seen.Count -ge 6) "$($seen.Keys)"

# formato antigo: canteiro i era a fruta i
$old=[SlimeWorkshop]::Load('1,5,1,0,0,2,3,1,-1,0,4,2,0,5,1,6',9)
Check 'a horta antiga continua' ((Plots $old) -eq '4,2,0' -and $old.Crop(0) -eq 0 -and $old.Crop(1) -eq 1 -and $old.Stock(0) -eq 5 -and $old.Stock(2) -eq 6 -and $old.Successes -eq 3 -and $old.LabStage -eq 2)
$back=[SlimeWorkshop]::Load($w.Save(),1)
Check 'grava e volta igual' ($back.Save() -eq $w.Save())
Check 'texto estragado recomeça' ((Plots ([SlimeWorkshop]::Load('2,1,9',1))) -eq '0,0,0')
# cozinha: pratos 10 salada, 11 sopa, 12 torta, 13 geleia
function Kitchen([string]$stock,[int]$seed=3) { [SlimeWorkshop]::Load("2,$seed,1,0,0,0,0,0,-1,0,0,0,0,0,0,0,1,0,0,2,0,0,$stock",$seed) }
function Cook($k) { foreach ($i in 1..3000) { if ($k.Tick($true) -eq 'cozinha') { return $true } }; $false }
$k=Kitchen '0,0,0,0,2,0,0,2,0,0'
foreach ($i in 0..2) { } 
Check 'com sobra ele experimenta misturar' (Cook $k)
Check 'a tentativa gasta um de cada' ($k.Stock(4) -eq 1 -and $k.Stock(7) -eq 1)
Check 'alface com tomate vira salada' ($k.LastCrop -eq 10 -and $k.Stock(10) -eq 1 -and $k.Knows(10))
$before=$k.Save(); Check 'o que descobriu fica gravado' ([SlimeWorkshop]::Load($before,1).Knows(10))
$bad=Kitchen '0,0,0,0,2,0,2,0,0,0'
Check 'mistura que não presta não vira prato' ((Cook $bad) -and $bad.LastCrop -eq -1 -and $bad.Stock(4) -eq 1)
$again=[SlimeWorkshop]::Load($bad.Save(),3)
Check 'não repete o que já deu errado' (-not (Cook $again) -and $again.Stock(4) -eq 1)
Check 'prato não se planta' ([SlimeWorkshop]::Yield(10) -eq 0 -and [SlimeWorkshop]::Foods -eq 14)
'Horta: tudo certo'
