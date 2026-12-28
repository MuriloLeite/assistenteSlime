$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime.ps1'))) { $root = $PSScriptRoot }
function Check($name, $ok) { if (-not $ok) { throw $name }; "  ok   $name" }
function Use-Function($file, $name) {
    $ast = [Management.Automation.Language.Parser]::ParseFile((Join-Path $root $file), [ref]$null, [ref]$null)
    $found = $ast.Find({ param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name }, $true)
    if (-not $found) { throw "falta $name" }
    . ([scriptblock]::Create($found.Extent.Text.Replace("function $name", "function global:$name")))
}
Use-Function slime.ps1 Get-Lvl
Use-Function slime-context.ps1 Request-SlimeOutfit
$q = @{ xp=59.0; lvlFloor=1; lvl=1; outfitAt=0L; quiet=$false; dormindo=$false; preferences=$null; baseHue=0; hue=0; hatChoice=-1; accessory=0 }
Check 'a primeira forma custa mais' ((Get-Lvl) -eq 1)
$q.xp = 3000.0
Check 'com muito esforço chega à última' ((Get-Lvl) -eq 7)
$q.xp = 61.0; $q.lvlFloor = 4
Check 'forma já conquistada não se perde' ((Get-Lvl) -eq 4)

$global:saved = 0; function global:Save-State { $global:saved++ }
$now = [datetime]'2027-01-10T10:00:00'; $q.lvl = 1
Request-SlimeOutfit $now
Check 'ele escolhe a própria roupa' ($saved -eq 1 -and $q.outfitAt -gt $now.Ticks -and $q.baseHue -in 0..9 -and $q.hue -eq $q.baseHue -and $q.hatChoice -in -1..8 -and $q.accessory -in 0..2)
Request-SlimeOutfit $now.AddMinutes(5)
Check 'e não troca toda hora' ($saved -eq 1)
$q.outfitAt = 0L; $q.preferences = 1
Request-SlimeOutfit $now
Check 'não troca com o guarda-roupa aberto' ($saved -eq 1)
