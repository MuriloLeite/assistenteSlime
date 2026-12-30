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

# ---- aprender e desaprender
$p=[SlimePain]::new(); $p.Did('dance',0); [void]$p.Hit('chao',40,1,1,3)
$own=$p.Aversion['dance']
Check 'o ato que machucou fica marcado' ($own -gt .1) ('{0:N2}' -f $own)
$q2=[SlimePain]::new(); $q2.Did('dance',0); [void]$q2.Hit('parede',30,1,1,3,$true)
Check 'pela mão, quase não culpa o ato' ($q2.Aversion['dance'] -lt .5*$own -and $q2.Places['mao'] -gt .1)
foreach ($i in 1..3) { $p.Did('dance',100*$i); $p.Settle(100*$i+13) }
Check 'fazer sem dor desaprende' ($p.Aversion['dance'] -lt .4*$own) ('{0:N2}' -f $p.Aversion['dance'])
$p=[SlimePain]::new(); $p.Did('dance',1000000); [void]$p.Hit('chao',40,1,1,1000001); $p.Together=50
$r=[SlimePain]::Load($p.Save())
Check 'salvar e abrir preserva' ([math]::Abs($r.Aversion['dance']-$p.Aversion['dance']) -lt .001 -and $r.Places['chao'] -gt 0 -and $r.Together -eq 50)
Check 'arquivo vazio ou estranho abre normal' ([SlimePain]::Load('lixo').Aversion.Count -eq 0)
$p=[SlimePain]::new(); [void]$p.Hit('parede',30,1,1,0,$true)
$f=$p.Near('mao',100); $g=$p.Near('mao',101); foreach ($t in 102..130) { [void]$p.Near('mao',$t) }
Check 'perto de onde doeu dá receio, uma vez por minuto, e passa' ($f -gt 0 -and $g -eq 0 -and $p.Places['mao'] -lt .2)
$p=[SlimePain]::new(); foreach ($i in 0..7) { [void]$p.Hit('parede',30,1,1,5*$i,$true) }
Check 'maltratado sem parar, o corpo adormece' ($p.Hit('parede',30,1,1,50,$true) -eq 0)
$slow=[SlimePain]::new(); $slow.Rest=60; [void]$slow.Hit('outro',30,1,.5,0); $jump=[SlimePain]::new(); $jump.Rest=150; [void]$jump.Hit('outro',30,1,.5,0)
Check 'parado melhora mais depressa que pulando' ($slow.Felt(60) -lt $jump.Felt(60))

# ---- o que a dor faz no resto: susto, lembrança e pico do ato
$said=@(); function Add-SlimeEpisode($t,$f) { $script:said+="$t $f" }
$mind=[pscustomobject]@{ felt=0.0 }; $mind | Add-Member ScriptMethod Hurt { param($p) $this.felt=$p }
$slimePainFile=Join-Path ([IO.Path]::GetTempPath()) ('dor-'+[guid]::NewGuid().ToString('N')+'.txt')
try {
    $slimePain=[SlimePain]::new(); $q=@{ drag=$false; hurled=$true; x=10.0; ctx=''; painPeak=0.0 }; Note-SlimeImpact 'parede' 30
    Check 'batida forte assusta e vira lembrança' ($mind.felt -gt .9 -and $q.painPeak -gt .9 -and $said[0] -match '^bati na parede e doeu 1?\d\d$') "$said"
    $slimePain=[SlimePain]::new(); $mind.felt=0; $q.ctx='meet'; Note-SlimeImpact 'parede' 30
    Check 'em reunião não ensina dor' ($mind.felt -eq 0 -and $slimePain.Places.Count -eq 0)
} finally { [IO.File]::Delete($slimePainFile) }

# ---- achados da revisão
$p=[SlimePain]::new(); [void]$p.Hit('chao',30,1,1,3,$true,$true)
Check 'derrubado pelo outro, o receio é do outro' ($p.Places['outro'] -gt 0 -and -not $p.Places.ContainsKey('mao'))
$slimePain=[SlimePain]::new(); [void]$slimePain.Hit('parede',30,1,1,0,$true); $slimePainState=Join-Path ([IO.Path]::GetTempPath()) ('dor-'+[guid]::NewGuid().ToString('N')+'.txt')
. ([scriptblock]::Create($ast.Find({ param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Reset-SlimePain' },$true).Extent.Text))
Reset-SlimePain
Check 'esquecer apaga os receios' ($slimePain.Places.Count -eq 0 -and $slimePain.Aversion.Count -eq 0)
