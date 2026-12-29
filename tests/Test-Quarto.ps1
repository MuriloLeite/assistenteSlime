# Quarto que surpreende: prever, aprender e a curiosidade. Sem janela.
param([switch]$Phase0=$true)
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
# cada vida tem o próprio mundo: o que um objeto faz é sorteado
$lives=@(foreach ($life in 1..6) { $x=[SlimeQuarto]::new(1); [void]$x.Add('bola',[string[]]@('azul'),[string[]]@('nada','gostoso','ruim','queimou')); $x.Reshuffle($life)
    (@(foreach ($v in 0..3) { $x.Do(0,$v) }) -join ',') })
if (@($lives | Sort-Object -Unique).Count -lt 2) { throw 'o mundo é igual em toda vida' }
if ($lives | Where-Object { $_ -notmatch '^0,' }) { throw 'o que não faz nada continua sem fazer' }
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

# --- confirmação em observações novas ---
$r=New-Room
foreach ($i in 1..8) {
    $actual=$r.Do(2,0)
    Check "confirmação na oitava tentativa ($i)" ($r.LastDiscovery -eq ($i -eq 8))
    foreach ($distribution in @($r.LastProbabilities,$r.LastSimpleProbabilities)) {
        Check 'oito probabilidades' ($distribution.Length -eq 8 -and [math]::Abs(($distribution | Measure-Object -Sum).Sum-1) -lt 1e-9)
    }
    if ($i -eq 1) { Check 'erro anterior ao aprendizado' ($r.LastLoss -eq .875 -and $r.LastSimpleLoss -eq .875) }
}
$copy=New-Room
$copy.Load($r.Save())
foreach ($i in 1..8) {
    $null=$copy.Do(2,0)
    Check 'reabrir não repete descoberta' (-not $copy.LastDiscovery)
}
$null=$copy.Do(4,1)
$null=$copy.Do(0,1)
Check 'corpo anterior à transformação' ($copy.LastBody -eq 3)
$r=New-Room
$conditional=0.0
$simple=0.0
foreach ($i in 1..12) {
    foreach ($j in 1..3) { $null=$r.Do(8,3) }
    foreach ($body in 0,3) {
        if ($body -eq 3) { $null=$r.Do(4,1) }
        $actual=$r.Do(0,1)
        if ($r.LastBody -ne $body -or $actual -ne (3-$body)) { throw 'Brasa em corpo errado' }
        if ($i -gt 8) {
            $conditional+=$r.LastLoss
            $simple+=$r.LastSimpleLoss
        }
    }
}
Check 'o corpo melhora a previsão futura da brasa' ($conditional -lt $simple)
# A caixa usa o mesmo sorteio nos dois modos. A preparação fixa o corpo
# antes de cada oportunidade e evita o empurrão determinístico no grudento.
function Test-DiscoveryControl([bool]$validated) {
    $falseHits=0
    $rules=0
    $correct=0
    $changed=0
    foreach ($seed in 1..20) {
        $box=New-Room $seed
        $box.UseEvidence=$validated
        foreach ($i in 0..199) {
            foreach ($j in 1..3) { $null=$box.Do(8,3) }
            $body=$i%5
            if ($body) { $null=$box.Do(@(8,0,3,4,6)[$body],@(3,1,1,1,2)[$body]) }
            if ($box.Body -ne $body) { throw 'Corpo fora do controle' }
            $null=$box.Do(9,0)
            if ($box.LastDiscovery) { $falseHits++ }
        }
        $room=New-Room $seed
        $room.UseEvidence=$validated
        $found=$false
        foreach ($i in 1..12) {
            $null=$room.Do(2,0)
            if ($room.LastDiscovery) { $found=$true }
        }
        if ($found) { $rules++ }
        if ($room.Predict(2,0) -eq 1) { $correct++ }
        $state=$room.Save()
        $room=New-Room $seed @('cereja')
        $room.UseEvidence=$validated
        $null=$room.Add('cereja',[string[]]@('vermelho','liso','doce'),[string[]]@('brilhou','gostoso','nada','molhou'))
        $room.Load($state)
        $found=$false
        foreach ($i in 1..24) {
            $null=$room.Do(9,0)
            if ($room.LastDiscovery) { $found=$true }
        }
        if ($found) { $changed++ }
        if ($room.Predict(9,0) -eq 7) { $correct++ }
    }
    @{falseRate=$falseHits/4.0; rules=$rules; changed=$changed; correct=$correct}
}
$legacy=Test-DiscoveryControl $false
$validated=Test-DiscoveryControl $true
foreach ($result in $legacy,$validated) {
    "Caixa por mil: $($result.falseRate); estáveis: $($result.rules)/20; alteradas: $($result.changed)/20; previsão: $($result.correct)/40"
}
Check 'metade das falsas confirmações ou menos' ($legacy.falseRate -gt 0 -and $validated.falseRate -le $legacy.falseRate/2)
Check 'perda máxima de cinco pontos na identificação' (($validated.rules+$validated.changed) -ge ($legacy.rules+$legacy.changed-2))
Check 'previsão após mudança' ($validated.correct -eq 40 -and $validated.changed -eq 20)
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
$main=Get-Content "$root/slime.ps1" -Raw
Check 'o quarto nasce depois da mente' ($main.IndexOf('$null=Get-SlimeQuarto') -gt $main.IndexOf("`nInitialize-SlimeMind"))
$real=Get-SlimeQuarto
Check 'o arquivo tem os dez e os quatro sem nome conhecido' ($real.Count -eq 14)
$q.quarto=$two
$null=$two.Do(0,1); $null=$two.Do(0,1)
$page=Format-SlimeNotebook
Check 'o caderno conta o erro' ($page -match 'Achei que lamber a brasa não ia dar em nada\. Queimou\.') $page
Check 'o caderno conta o acerto e o placar' ($page -match 'Achei que lamber a brasa ia queimar\. Queimou\.' -and $page -match 'Acertei 1 dos últimos 2 \(2 experimentos\)') $page
$q.world.quarto=$two.Save(); Clear-SlimeNotebook
Check 'caderno limpar zera' ($q.world.quarto -eq '' -and (Get-SlimeQuarto).Tries -eq 0)
if ($Phase0) {
    . "$root/slime-home.ps1"
    function Sync-SlimeHomePanel {}
    function Get-SlimeHomeX($spot) { 10 }
    $env:MASCOTE_TEST=$null
    $q.workshop=[pscustomobject]@{Due=$false; Next=-1}
    $q.workshop | Add-Member ScriptMethod Stock { 0 }
    $noon=[datetime]'2026-01-05T12:00:00'
    $counts=foreach ($ms in 100,250) {
        $q.quarto=New-Room 7
        $homeView=@{free='brincar';freeUntil=$noon.AddMinutes(2);x=10;carry=-1;play=0
            stamp=[long]($noon.Ticks/10000);remainder=0L
            scene=@{IsVisible=$false};timer=@{Interval=[timespan]::FromMilliseconds($ms)}}
        for ($elapsed=$ms; $elapsed -le 60000; $elapsed+=$ms) {
            Update-SlimeHome ($noon.AddMilliseconds($elapsed))
        }
        $q.quarto.Tries
    }
    Check 'mesmo minuto ativo em casa' ($counts[0] -eq 10 -and $counts[0] -eq $counts[1]) "100/250 ms: $counts"
    $before=$q.quarto.Tries
    Update-SlimeHome ($noon.AddHours(1))
    Check 'suspensão interrompe sem acumular experiências' ($q.quarto.Tries -eq $before -and $homeView.play -eq 0)
    $testView=@{play=0}
    Step-SlimeQuarto $testView 1500
    Step-SlimeQuarto $testView 1500
    Step-SlimeQuarto $testView 250
    Step-SlimeQuarto $testView 250
    Check 'um único efeito ao cruzar 3,1 s' ($q.quarto.Tries -eq $before+1)
    $q.quarto=$null
    $restored=Get-SlimeQuarto
    $resumed=@{play=0}
    Step-SlimeQuarto $resumed 100
    Check 'reabrir não aplica novamente o resultado' ($restored.Tries -eq $before+1 -and $resumed.outcome -eq -1)
}
