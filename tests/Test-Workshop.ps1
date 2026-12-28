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
Check 'colheita demora: perto de uma hora por fruta' (20*$step -ge 3000)
for ($i=0;$i -lt $step+5;$i++) { [void]$work.Tick($true) }
$before=$work.Save()
foreach ($i in 1..60) { [void]$work.Tick($false) }
Check 'pausa conserva o tempo, a horta e o laboratório' ($work.Save() -ceq $before)
$work.Enabled=$false
$before=$work.Save()
foreach ($i in 1..60) { [void]$work.Tick($true) }
Check 'desligamento persiste' ($work.Save() -ceq $before -and -not [SlimeWorkshop]::Load($before,1).Enabled)
$work.Enabled=$true
$copy=[SlimeWorkshop]::Load($work.Save(),123)
foreach ($i in 1..(270*$step)) {
    if ($work.Tick($true) -ne $copy.Tick($true)) { throw 'Resultado diferente após reiniciar' }
}
Check 'reinício reproduz colheitas e experiências' ($work.Save() -ceq $copy.Save())
Check 'três plantações com estoque limitado' ($work.Stock(0) -eq 6 -and $work.Stock(1) -eq 6 -and $work.Stock(2) -eq 6)
Check 'há sucessos e acidentes mesmo com experiência' ($work.Accidents -gt 0 -and $work.Successes -gt 5 -and $work.Risk -eq 10)
Check 'retirada consome somente o item solicitado' ($work.Take(1) -and $work.Stock(1) -eq 5 -and $work.Stock(0) -eq 6 -and -not $work.Take(-1))
Check 'dados antigos ou danificados iniciam uma nova oficina' ([SlimeWorkshop]::Load('',1).Stock(0) -eq 0 -and
    [SlimeWorkshop]::Load('1,0,1,0,0,0,0,0,0,0,9,0,0,0,0,0',1).Plot(0) -eq 0)
