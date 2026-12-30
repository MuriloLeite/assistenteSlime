# Dor: só o cálculo, ainda sem efeito no comportamento.
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path "$root/slime-pain.cs")) { $root=$PSScriptRoot }
Add-Type -Path "$root/slime-pain.cs"
function Check($name,$ok,$detail='') { if (-not $ok) { throw "$name $detail" }; "  ok   $name $detail" }

$p=[SlimePain]::new()
Check 'pulo e queda de 250 px não doem' ($p.Hit('chao',13,1,1,0) -eq 0 -and $p.Hit('chao',17.4,1,1,10) -eq 0)
$high=$p.Hit('chao',31.2,1,1,20)
Check 'queda de 800 px dói de médio' ($high -ge .4 -and $high -le .55) ('{0:N2}' -f $high)
Check 'o que ele mesmo fez dói menos' ([SlimePain]::new().Hit('chao',31.2,.4,1,0) -lt .5*$high)
Check 'na mão há um teto' ([SlimePain]::new().Hit('parede',60,.5,.3,0) -eq .3)

$p=[SlimePain]::new(); $light=@(foreach ($i in 0..11) { $p.Hit('parede',17,1,1,30*$i) })
Check 'batida leve repetida habitua' ($light[11] -lt .7*$light[0]) ('{0:N2}->{1:N2}' -f $light[0],$light[11])
$p=[SlimePain]::new(); $hard=@(foreach ($i in 0..11) { $p.Hit('parede',24.8,1,1,30*$i) })
Check 'batida forte repetida sensibiliza, com teto' ($hard[11] -gt 1.2*$hard[0] -and $hard[11] -le 1.5*$hard[0]) ('{0:N2}->{1:N2}' -f $hard[0],$hard[11])
Check 'a mesma batida não conta duas vezes no mesmo segundo' ($p.Hit('parede',24.8,1,1,330.5) -eq 0)

$p=[SlimePain]::new(); $v=$p.Hit('outro',30,1,.5,0)
$at=@(foreach ($t in 5,20,60,180) { $p.Felt($t) })
Check 'passa em segundos e a dorzinha em minutos' ([math]::Abs($at[0]-.27) -lt .02 -and [math]::Abs($at[1]-.14) -lt .02 -and [math]::Abs($at[2]-.09) -lt .02 -and $at[3] -lt .03) (($at | ForEach-Object { '{0:N2}' -f $_ }) -join ' ')
$p=[SlimePain]::new(); $p.Touch(0); $soft=$p.Hit('parede',24.8,1,1,0)
Check 'toque recente alivia' ($soft -lt [SlimePain]::new().Hit('parede',24.8,1,1,0))
Check 'cutucão só a partir do terceiro' ([SlimePain]::Force('cutucao',2) -eq 0 -and [SlimePain]::Force('cutucao',3) -gt 0 -and [SlimePain]::Force('cutucao',20) -eq .3)

# o registro: origem e números, sem mexer em nada
$ast=[Management.Automation.Language.Parser]::ParseFile("$root/slime-mind.ps1",[ref]$null,[ref]$null)
. ([scriptblock]::Create($ast.Find({ param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Note-SlimeImpact' },$true).Extent.Text))
$slimePain=[SlimePain]::new(); $slimePainFile=Join-Path ([IO.Path]::GetTempPath()) ('dor-'+[guid]::NewGuid().ToString('N')+'.txt')
try {
    $q=@{ drag=$false; hurled=$true; mood=50 }; Note-SlimeImpact 'chao' 31.2
    $line=[IO.File]::ReadAllText($slimePainFile)
    Check 'registra origem e números' ($line -match "`tchao`t31[.,]2`t0[.,]46`t0[.,]46`t" -and $q.mood -eq 50) $line.Trim()
    $slimePain=[SlimePain]::new(); $q.hurled=$false; Note-SlimeImpact 'chao' 31.2
    Check 'queda dele mesmo conta menos' (([IO.File]::ReadAllLines($slimePainFile)[-1]) -match "`t0[.,]19`t")
    $slimePain=[SlimePain]::new(); $q.drag=$true; Note-SlimeImpact 'parede' 60
    Check 'na mão, com teto' (([IO.File]::ReadAllLines($slimePainFile)[-1]) -match "`t0[.,]30`t")
} finally { [IO.File]::Delete($slimePainFile) }
