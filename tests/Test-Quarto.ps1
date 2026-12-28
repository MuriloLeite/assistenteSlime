# Quarto que surpreende: prever, aprender e a curiosidade. Sem janela.
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path "$root/slime-quarto.cs")) { $root=$PSScriptRoot }
Add-Type -Path "$root/slime-quarto.cs"
function Check($name,$ok,$detail='') { if (-not $ok) { throw "$name $detail" }; "  ok   $name" }
$table=@(
    @('brasa','vermelho brilha áspero','nada queimou queimou queimou'),
    @('pimenta','vermelho brilha liso','ruim queimou nada ruim'),
    @('cereja','vermelho liso doce','gostoso gostoso nada molhou'),
    @('pedra de gelo','azul brilha liso','nada gelou gelou gelou'),
    @('poça','azul liso mole','nada molhou molhou molhou'),
    @('mel','amarelo mole doce','gostoso gostoso grudou grudou'),
    @('cola','branco mole azedo','ruim ruim grudou grudou'),
    @('vaga-lume','amarelo brilha mole','nada ruim brilhou brilhou'),
    @('meia velha','cinza áspero azedo','ruim ruim nada nada'),
    @('caixa surpresa','cinza áspero liso','? ? ? ?'))
function New-Room([int]$seed=7,[string[]]$skip=@()) {
    $r=[SlimeQuarto]::new($seed)
    foreach ($o in $table) { if ($o[0] -notin $skip) { $null=$r.Add($o[0],[string[]]($o[1] -split ' '),[string[]]($o[2] -split ' ')) } }
    $r
}
$r=New-Room
Check 'dez objetos aceitos' ($r.Count -eq 10)
Check 'efeito desconhecido é recusado' (-not $r.Add('x',[string[]]@('azul'),[string[]]@('voou','nada','nada','nada')))
Check 'sem experiência, palpita nada' ($r.Predict(0,1) -eq 0)
$r=New-Room; foreach ($i in 1..3) { $null=$r.Do(0,1); foreach ($j in 1..3) { $null=$r.Do(8,3) } }
Check 'aprende o que viu' ($r.Predict(0,1) -eq 3) $r.Predict(0,1)
$r=New-Room; foreach ($i in 1..4) { $null=$r.Do(0,1); $null=$r.Do(1,1) }
$null=$r.Add('malagueta',[string[]]@('vermelho','brilha'),[string[]]@('nada','nada','nada','nada'))
Check 'generaliza pela aparência' ($r.Predict(10,1) -eq 3) $r.Predict(10,1)
$r=New-Room; $null=$r.Do(4,1)
Check 'molhado não queima' ($r.Body -eq 3 -and $r.Do(0,1) -eq 0)

function Invoke-Random($room,[int]$n) { $rnd=[Random]::new(11); foreach ($i in 1..$n) { $null=$room.Do($rnd.Next(9),$rnd.Next(4)) } }
$r=New-Room; Invoke-Random $r 100; $early=$r.HitRate(100); Invoke-Random $r 400; $late=$r.HitRate(100)
Check 'melhora com a experiência' ($late -gt .75 -and $late - $early -ge .2) "$early -> $late"

$copy=New-Room; $copy.Load($r.Save())
$same=$copy.Tries -eq $r.Tries
foreach ($o in 0..9) { foreach ($v in 0..3) { if ($copy.Predict($o,$v) -ne $r.Predict($o,$v)) { $same=$false } } }
Check 'salva e volta' $same
$bad=New-Room; $bad.Load('lixo~;;'); $bad.Load('x'*100000); $bad.Load('q1~a,b~~~~')
Check 'texto ruim não quebra' ($bad.Tries -eq 0)
$less=New-Room -skip 'brasa'; $less.Load($r.Save())
Check 'objeto retirado: o resto continua aprendido' ($less.Predict(1,0) -eq $r.Predict(2,0) -and $less.Predict(1,0) -eq 1)

# --- curiosidade ---
$r=New-Room; $seen=@{}; foreach ($i in 1..400) { $c=$r.Choose(); $seen[$c]=1; $null=$r.Do([math]::Floor($c/4),$c%4) }
Check 'experimenta de tudo' ($seen.Count -eq 40) $seen.Count
$r=New-Room; $box=0; $burnt=0; $per=@{}
foreach ($i in 1..1500) {
    $c=$r.Choose(); $o=[int][math]::Floor($c/4); $e=$r.Do($o,$c%4)
    if ($i -le 1000) { continue }
    if ($o -eq 9) { $box++ }; if ($e -eq 3 -and $o -ne 9) { $burnt++ }; $per[$c]++
}
Check 'larga o ruído' ($box -lt 75) $box
Check 'não vive só do gostoso' (($per.Values | Measure-Object -Maximum).Maximum -le 100) ($per.Values | Measure-Object -Maximum).Maximum
Check 'evita o que queima' ($burnt -lt 50) $burnt
foreach ($i in 1..3500) { $c=$r.Choose(); $null=$r.Do([math]::Floor($c/4),$c%4) }
Check 'o salvo não cresce sem limite' ($r.Save().Length -lt 8000) $r.Save().Length
"  salvo: $($r.Save().Length) caracteres"

# --- objetos como dados e caderno ---
$q=@{ world=@{ quarto='' }; reducedMotion=$false }
. "$root/slime-quarto.ps1"
Check 'json ruim não derruba a casa' ($null -eq (New-SlimeQuarto '{'))
$two=New-SlimeQuarto '[{"nome":"brasa","artigo":"a","aparencia":["vermelho"],"efeitos":["nada","queimou","queimou","queimou"]},{"nome":"x","artigo":"o","aparencia":["azul"],"efeitos":["voou","nada","nada","nada"]}]'
Check 'objeto com efeito desconhecido é ignorado, os outros entram' ($two.Count -eq 1)
$real=Get-SlimeQuarto
Check 'o arquivo tem os dez' ($real.Count -eq 10)
$q.quarto=$two
$null=$two.Do(0,1); $null=$two.Do(0,1)
$page=Format-SlimeNotebook
Check 'o caderno conta o erro' ($page -match 'Achei que lamber a brasa não ia dar em nada\. Queimou\.') $page
Check 'o caderno conta o acerto e o placar' ($page -match 'Achei que lamber a brasa ia queimar\. Queimou\.' -and $page -match 'Acertei 1 dos últimos 2 \(2 experimentos\)') $page
$q.world.quarto=$two.Save(); Clear-SlimeNotebook
Check 'caderno limpar zera' ($q.world.quarto -eq '' -and (Get-SlimeQuarto).Tries -eq 0)
