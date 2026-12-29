# A casa: o lugar dele. Fora da tela ele vive aqui: planta, colhe, come e dorme. Só aparece na aba Casa do Refúgio.
$homeView = $null
$homeLog = $null      # o que aconteceu desde que a casa abriu; continua valendo depois de fechar
$homeTints = @{}
$homeFruitColors = '#D74968','#EC8B2E','#8155B4','#7DAF45','#6FBF5A','#E0405F','#F08A24','#D93A2B','#E8871E','#F2C83B','#7FBF4F','#E0813C','#C98A4B','#B0305A'
# quanta fome cada colheita nova tira (maçã, laranja e uva seguem o gosto aprendido no refúgio)
$slimeCropValue = @{ 4=.35; 5=.45; 6=.55; 7=.5; 8=1.0; 9=.5; 10=1.0; 11=1.0; 12=1.0; 13=.8 }

# Nas horas livres ninguém manda: cada objeto oferece algo, ele escolhe, vê no que deu e aprende. Repetir cansa.
$slimeHomeActs = 'descansar','computador','bancada','horta','cama','brincar'
function Select-SlimeHomeActivity($taste, [string]$last, [double]$roll, [double]$study=0) {
    $w = @(foreach ($a in $slimeHomeActs) { [math]::Exp(2.5*[double]$taste[$a]) * $(if ($a -eq $last) { .2 } else { 1 }) })
    if ($study -gt 0) { $w[-1]+=(($w | Measure-Object -Sum).Sum * [math]::Min(.8,$study)) }
    $at = $roll * ($w | Measure-Object -Sum).Sum
    for ($i=0; $i -lt $w.Count; $i++) { $at -= $w[$i]; if ($at -lt 0) { return $slimeHomeActs[$i] } }
    $slimeHomeActs[-1]
}
function Step-SlimeHomeTaste($taste, [string]$name, [double]$relief) { if ($name) { $taste[$name] = [double]$taste[$name] + .2*($relief - [double]$taste[$name]) } }
function Format-SlimeHomeTaste($taste) { @(foreach ($a in $slimeHomeActs) { if ($taste.ContainsKey($a)) { $a + ':' + ([double]$taste[$a]).ToString('0.###',[Globalization.CultureInfo]::InvariantCulture) } }) -join ';' }
function Read-SlimeHomeTaste([string]$text) {
    $taste = @{}
    foreach ($part in $text -split ';') {
        $name, $value = $part -split ':', 2; $v = 0.0
        if ($name -in $slimeHomeActs -and [double]::TryParse($value,[Globalization.NumberStyles]::Float,[Globalization.CultureInfo]::InvariantCulture,[ref]$v)) { $taste[$name] = [math]::Max(-1.0,[math]::Min(1.0,$v)) }
    }
    $taste
}
# quanto a escolha que acabou de fazer lhe rendeu
function Complete-SlimeHomeLeisure($view) {
    if ($q.quarto -and $view.studyId) { $q.quarto.SuspendStudy(); $view.studyId=0 }
    $visit=$view.visit
    $view.visit=$null
    if (-not $visit -or -not $q.world -or $visit.ticks -lt 10) { return }
    $gain=switch ($visit.name) {
        'computador' { if (-not $view.asked) { return }; [double][bool]$view.found }
        'brincar' { if (-not $visit.tried) { return }; if ($visit.discovered) { 1.0 } else { .2 } }
        'cama' { [math]::Min(1.0,[math]::Max(0.0,($visit.sleepy-$q.sleepy)/60.0)) }
        'horta' { if ($q.workshop.Plot($visit.plot) -gt $visit.stage) { .6 } else { .1 } }
        'bancada' { if ($q.workshop.LabStage -ne $visit.stage) { .5 } else { .1 } }
        default { .3 }
    }
    if ($null -eq $gain) { return }
    $taste=Read-SlimeHomeTaste ([string]$q.world.homeTaste)
    Step-SlimeHomeTaste $taste $visit.name $gain
    $q.world.homeTaste=Format-SlimeHomeTaste $taste
}

function Start-SlimeHomeLeisure($view,[string]$name) {
    $view.found=$false
    $view.asked=$false
    $view.surprised=$false
    $visit=@{name=$name; ticks=0; sleepy=$q.sleepy; tried=$false; discovered=$false}
    if ($name -eq 'horta') {
        $visit.plot=[int]$view.spot.Substring(8)
        $visit.stage=$q.workshop.Plot($visit.plot)
    }
    if ($name -eq 'bancada') { $visit.stage=$q.workshop.LabStage }
    $view.visit=$visit
}

# No computador ele pesquisa uma vez por visita; o cérebro decide o assunto e o que pode sair.
function Ask-SlimeHomeComputer($view) {
    if ($view.what -ne 'computador' -or $view.asked -or $view.worked -lt 40 -or -not $brain -or -not $brain.channel) { return }
    if (-not (Test-SlimeHomeWorking $q 12)) { return }   # silêncio, foco e reunião: nada sai
    $view.asked = $true
    $tema = ''; if ($q.workshop.LastCrop -ge 0) { $tema = $slimeFruitNames[$q.workshop.LastCrop] }
    Send-Brain @{ tipo='saber'; acao='pesquisar'; tema=$tema }
}
# Texto de fora é só informação: aparece na casa e não manda em nada.
function Receive-SlimeFinding($m) {
    $line = ([string]$m.assunto + ' — ' + [string]$m.resumo) -replace '\s+', ' '
    $q.finding = $line.Substring(0, [math]::Min(300, $line.Length))
    if ($homeView) { $homeView.found = $true }
    if ($homeLog) { $homeLog.read = [string]$m.assunto }
}

# Obras: o que ele propõe é só desenho em blocos. Nada vira código; você aprova ou recusa.
$slimeWishes = 'rádio','poltrona','estante','banheira','quadro','tapete','vaso de planta','relógio'
function Test-SlimeBuild($b) {
    if (-not $b -or $b.nome -isnot [string] -or $b.nome.Length -notin 1..30) { return $false }
    $tiles = @($b.blocos); if ($tiles.Count -notin 1..40) { return $false }
    foreach ($t in $tiles) {
        foreach ($n in $t.x,$t.y,$t.w,$t.h) { if ($n -isnot [int] -and $n -isnot [long]) { return $false } }
        if ($t.x -lt 0 -or $t.y -lt 0 -or $t.w -lt 1 -or $t.h -lt 1 -or $t.x + $t.w -gt 32 -or $t.y + $t.h -gt 32 -or
            $t.cor -isnot [string] -or $t.cor -cnotmatch '^#[0-9A-Fa-f]{6}$') { return $false }
    }
    $true
}
function Get-SlimeBuilds {
    if (-not $q.world -or -not $q.world.builds) { return }
    try { $saved = ConvertFrom-Json $q.world.builds -ErrorAction Stop } catch { return }
    foreach ($b in $saved) { if (Test-SlimeBuild $b) { $b } }
}
function Save-SlimeBuilds($builds) { $q.world.builds = if (@($builds).Count) { ConvertTo-Json -InputObject @($builds) -Depth 4 -Compress } else { '' }; if (Get-Command Save-State -ErrorAction SilentlyContinue) { Save-State } }
function Receive-SlimeBuild($m) {
    if ($m.erro) { Say ([string]$m.erro) 260 1; return }
    $build = [pscustomobject]@{ nome=$m.nome; blocos=@($m.blocos) }
    if (-not (Test-SlimeBuild $build)) { return }
    $q.proposal = $build
    Say "Pensei em ter $($build.nome) em casa. Está na aba Casa: obra aprovar ou obra recusar." 420 1
}
function Invoke-SlimeBuildCommand([string]$action) {
    $builds = @(Get-SlimeBuilds)
    switch ($action) {
        'aprovar' { if ($q.proposal) { Save-SlimeBuilds ($builds + $q.proposal); $q.proposal = $null; Say 'Entrou na casa.' 200 1 } }
        'recusar' { if ($q.proposal) { $q.proposal = $null; Say 'Certo. Fica sem.' 200 1 } }
        'remover' { if ($builds.Count) { Save-SlimeBuilds @($builds | Select-Object -First ($builds.Count - 1)); Say 'Tirei o último.' 200 1 } }
        default {
            if ($builds.Count -ge 4) { Say 'A parede está cheia. Use obra remover.' 240 1; return }
            $wish = $slimeWishes | Where-Object { $_ -notin @($builds | ForEach-Object { $_.nome }) } | Select-Object -First 1
            if (-not $brain -or -not $brain.channel) { Say 'Preciso do cérebro local para isso.' 200 1; return }
            Send-Brain @{ tipo='obra'; desejo=$wish }
            Say "Vou imaginar: $wish." 200 1
        }
    }
}
# na parede, um lugar para cada obra; a proposta aparece apagada
function Draw-SlimeHomeBuilds($canvas) {
    $slot = 0
    $all = @(Get-SlimeBuilds | ForEach-Object { @{ b=$_; opacity=1.0 } }); if ($q.proposal) { $all += @{ b=$q.proposal; opacity=.45 } }
    foreach ($entry in $all | Select-Object -First 4) {
        foreach ($t in $entry.b.blocos) { Add-HomeTile $canvas (40 + 26*$slot + $t.x*.75) (47 + $t.y*.75) ($t.w*.75) ($t.h*.75) $t.cor; $canvas.Children[$canvas.Children.Count-1].Opacity = $entry.opacity }
        $slot++
    }
}

# O que ele quer fazer agora. facts: hour, minute, hunger, stock (frutas guardadas), due, next, rain, free.
function Get-SlimeHomePlan($facts) {
    if ($facts.hour -ge 23 -or $facts.hour -lt 7) { return @{ what='dormir'; spot='porta' } }
    if ($facts.hunger -ge 50 -and $facts.stock -gt 0) { return @{ what='comer'; spot='mesa' } }
    if ($facts.sleepy -ge 60) { return @{ what='dormir'; spot='porta' } }
    if ($facts.due) {
        $spot = 'bancada'; if ($facts.next -eq 4) { $spot = 'mesa' } elseif ($facts.next -lt 3) { $spot = "canteiro$($facts.next)" }
        return @{ what='trabalhar'; spot=$spot }
    }
    if ($facts.rain -and $facts.free -in $null,'','horta','descansar') { return @{ what='descansar'; spot='mesa' } }
    switch ($facts.free) {
        'computador' { return @{ leisure=$facts.free; what='computador'; spot='computador' } }
        'brincar' { return @{ leisure=$facts.free; what='brincar'; spot='mesa'; study=$facts.study } }
        'cama' { return @{ leisure=$facts.free; what='dormir'; spot='porta' } }
        'bancada' { return @{ leisure=$facts.free; what='descansar'; spot='bancada' } }
        'horta' { return @{ leisure=$facts.free; what='descansar'; spot="canteiro$([int][math]::Floor($facts.minute/3) % 3)" } }
        'descansar' { return @{ leisure=$facts.free; what='descansar'; spot='mesa' } }
    }
    if ($facts.minute % 30 -ge 25) { return @{ what='dormir'; spot='porta' } }
    $walk = @('mesa','canteiro0','mesa','canteiro1','mesa','canteiro2')   # descansa na cadeira e de vez em quando olha a horta
    @{ what='descansar'; spot=$walk[[int][math]::Floor($facts.minute / 3) % $walk.Count] }
}

# A fruta que ele pegaria: a de que tem mais guardada. -1 se não colheu nada.
function Get-SlimeFood {
    if (-not $q.workshop) { return -1 }
    $best = -1; $most = 0
    foreach ($i in 10..13) { if ($q.workshop.Stock($i)) { return $i } }   # prato pronto primeiro
    foreach ($i in 0..9) { if ($q.workshop.Stock($i) -gt $most) { $best = $i; $most = $q.workshop.Stock($i) } }
    $best
}

# Alimentar é abrir a geladeira dele: sem plantar, não há o que comer.
function Test-SlimeHomeWorking($state, [int]$hour) {
    -not ($state.manualQuiet -or $state.contextQuiet -or $state.dormindo -or $hour -ge 23 -or $hour -lt 7)
}

# A tarefa da vez dispensa a ida dele: a chuva já rega, e com a despensa cheia não há onde guardar.
function Test-SlimeHomeSkip($work,[string]$weather) {
    $i=$work.Next; if ($i -lt 0 -or $i -gt 2) { return $false }
    $weather -eq 'rain' -and $work.Plot($i) -eq 1   # a chuva rega por ele
}

function Add-SlimeHomeEvent([string]$action) {
    if (-not $homeLog) { return }
    $work=$q.workshop
    if ($action -eq 'estouro') { $homeLog.accidents++ }
    elseif ($action -eq 'laboratorio' -and $work.LabStage -eq 2) { $homeLog.successes++ }
    elseif ($action -eq 'cozinha') { if ($work.LastCrop -ge 0) { $homeLog.dishes[$work.LastCrop]++ } else { $homeLog.ruined++ } }
    elseif ($action -eq 'horta' -and $work.LastCropStage -eq 4) {
        $homeLog.harvest[$work.LastCrop]++
        if (Get-Command Add-Experience -ErrorAction SilentlyContinue) { Add-Experience 3 }
        if ($homeView) { $homeView.carry=$work.LastCrop }   # falta levar até a despensa
    }
}

# Fatos para o modelo de linguagem, não uma fala. '' se nada aconteceu ou se as memórias foram apagadas.
function Get-SlimeHomeReport {
    if (-not $homeLog -or $homeLog.work -ne $q.workshop) { return '' }
    $count={ param($n) @(foreach ($i in 0..13) { if ($n[$i]) { "$($n[$i]) $($slimeFruitNames[$i].ToLower())$(if ($n[$i] -gt 1) {'s'})" } }) -join ', ' }
    $facts=@()
    if ($t=& $count $homeLog.harvest) { $facts+="colheita: $t" }
    if ($t=& $count $homeLog.meals) { $facts+="refeições: $t" }
    if ($t=& $count $homeLog.dishes) { $facts+="cozinhei: $t" }
    if ($homeLog.read) { $facts+="li sobre $($homeLog.read)" }
    if ($homeLog.discovery) { $facts+="descobri: $($homeLog.discovery)" }
    if ($homeLog.ruined) { $facts+="misturas que não prestaram: $($homeLog.ruined)" }
    if ($homeLog.successes) { $facts+="experiências que deram certo: $($homeLog.successes)" }
    if ($homeLog.accidents) { $facts+="poções que estouraram: $($homeLog.accidents)" }
    $facts -join '; '
}

function Get-SlimeHomeLight([int]$hour) {
    if ($hour -ge 19 -or $hour -lt 5) { @{ name='noite'; tint='#1A2350'; amount=.5; lamp=$true } }
    elseif ($hour -lt 9) { @{ name='manhã'; tint='#FFC9A0'; amount=.22; lamp=$false } }
    elseif ($hour -ge 17) { @{ name='tarde'; tint='#E0703A'; amount=.28; lamp=$false } }
    else { @{ name='dia'; tint='#FFFFFF'; amount=0; lamp=$false } }
}

function Get-SlimeHomeColor([string]$hex,$light) {
    if (-not $light.amount) { return $hex }
    $key="$($light.name)$hex"
    if (-not $homeTints[$key]) {
        $mix=foreach ($at in 1,3,5) {
            $c=[Convert]::ToInt32($hex.Substring($at,2),16); $t=[Convert]::ToInt32($light.tint.Substring($at,2),16)
            [int]($c + ($t-$c)*$light.amount)
        }
        $homeTints[$key]='#{0:X2}{1:X2}{2:X2}' -f $mix
    }
    $homeTints[$key]
}

# Um bloco da cena na cor da hora.
function Add-HomeTile($canvas,[double]$x,[double]$y,[double]$w,[double]$h,[string]$color) {
    Add-SceneTile $canvas $x $y $w $h (Get-SlimeHomeColor $color $homeView.light)
}

function Add-HomeFruit($canvas,[double]$x,[double]$y,[int]$fruit) {
    $color=$homeFruitColors[$fruit]
    if ($fruit -eq 2) {
        Add-HomeTile $canvas $x ($y+1) 9 4 $color; Add-HomeTile $canvas ($x+1.5) ($y+5) 6 3 $color; Add-HomeTile $canvas ($x+3) ($y+8) 3 2 $color
        Add-HomeTile $canvas ($x+1) ($y+2) 2 2 '#C5A6F1'; Add-HomeTile $canvas ($x+5) ($y+2) 2 2 '#C5A6F1'
    } else {
        Add-HomeTile $canvas ($x+1) $y 7 9 $color; Add-HomeTile $canvas $x ($y+1) 9 7 $color; Add-HomeTile $canvas ($x+2) ($y+2) 2 2 '#FFF1BC'
    }
    Add-HomeTile $canvas ($x+4) ($y-2) 2 3 '#4E6443'
}

function New-SlimeHome {
    $scene=[Windows.Controls.Canvas]::new(); $scene.Width=396; $scene.Height=130; $scene.ClipToBounds=$true
    $scene.Background=Brush '#8FB3CC'
    $image=[Windows.Controls.Image]::new(); $image.Width=$FW; $image.Height=$FH
    [Windows.Media.RenderOptions]::SetBitmapScalingMode($image,'NearestNeighbor')
    $bmp=[Windows.Media.Imaging.WriteableBitmap]::new($FW,$FH,96,96,[Windows.Media.PixelFormats]::Pbgra32,$null)
    $image.Source=$bmp
    $view=@{ scene=$scene; back=[Windows.Controls.Canvas]::new(); fx=[Windows.Controls.Canvas]::new()
             plants=@(foreach ($i in 0..2) { $c=[Windows.Controls.Canvas]::new(); $c.RenderTransform=[Windows.Media.SkewTransform]::new(0,0,168+52*$i,106); $c })
             fall=[Windows.Controls.Canvas]::new(); light=$null; weather=''; carry=-1; storing=0
             body=[Blob]::new(); image=$image; bmp=$bmp; x=25.0; frame=0; key=''; worked=0; eating=0; what=''; spot='porta'; inside=$false }
    $view.fall.RenderTransform=[Windows.Media.TranslateTransform]::new()
    $sky=[Windows.Controls.Canvas]::new(); $sky.Width=158; $sky.Height=94; $sky.ClipToBounds=$true; [void]$sky.Children.Add($view.fall)
    [Windows.Controls.Canvas]::SetLeft($sky,162); [Windows.Controls.Canvas]::SetTop($sky,18)
    foreach ($el in @($view.back) + $view.plants + $image + $sky + $view.fx) { $el.IsHitTestVisible=$false; [void]$scene.Children.Add($el) }
    $view.timer=[Windows.Threading.DispatcherTimer]::new()
    $view.timer.Interval=[TimeSpan]::FromMilliseconds(100)
    $view.clock=[Diagnostics.Stopwatch]::StartNew()
    $view.timer.Add_Tick({ try { Update-SlimeHome } catch { Log-Err 'Update-SlimeHome' $_ } })
    $view
}

function Get-SlimeHomeX([string]$spot) {
    switch ($spot) { 'porta' { 25 } 'computador' { 40 } 'despensa' { 114 } 'mesa' { 128 } 'bancada' { 322 } default { 144 + 52*[int]$spot.Substring(8) } }
}

function Step-SlimeMealHunger([int]$fruit,[bool]$shared) {
    if ($slimeCropValue.ContainsKey($fruit)) { $q.hunger=$q.hunger*(1 - $slimeCropValue[$fruit]*$(if ($shared) { .5 } else { 1 })) }
    elseif ($mind -and $q.routine) { $q.hunger=$q.routine.Eat($mind,$fruit,$q.hunger,$shared) }
    else { $q.hunger=0 }
    if ($fruit -eq 5 -or $fruit -ge 10) { Mood 6 }   # morango e prato feito animam
}

# Comeu uma fruta da despensa.
function Complete-SlimeHomeMeal([int]$fruit) {
    if (-not $q.workshop.Take($fruit)) { return }
    Step-SlimeMealHunger $fruit $false
    $q.fedAt=[DateTime]::Now.AddMinutes(-3*$q.hunger)
    $q.fruitMemory[$fruit]++
    if ($homeLog) { $homeLog.meals[$fruit]++ }
    Mood 6; Add-Experience 5; Save-State
}

# O corpo de verdade: mesma cor, forma e chapéu, piscando, quicando e mastigando.
function Draw-SlimeHomeBody($view,[bool]$moving,[int]$dir) {
    $b=$view.body; $f=$view.frame; if ($q.reducedMotion) { $f=10 }
    $b.form=$q.form; $b.hue=$q.hue; $b.cx=32; $b.t=$f*4; $b.wobPh=$f*2
    if ($blob) { $b.cap=$blob.cap; $b.accessory=$blob.accessory; $b.wf=$blob.wf; $b.skin=$blob.skin }
    $sy=1.0 + .03*[math]::Sin($f/7.0)
    if ($moving -and -not $q.reducedMotion) { $sy=1.0 + .18*[math]::Sin($f*1.1) }
    elseif ($view.what -eq 'trabalhar' -and -not $q.reducedMotion) { $sy=1.0 - .12*[math]::Abs([math]::Sin($f/3.0)) }
    $b.sy=$sy; $b.sx=1/[math]::Sqrt($sy)
    $b.lean=0.0; if ($moving) { $b.lean=.18*$dir } elseif ($view.what -eq 'trabalhar') { $b.lean=.14 }
    $b.eye=0; $b.mouth=0; $b.blush=0; $b.eyeDx=0; $b.eyeDy=0; $b.lid=0; $b.armR=0; $b.armL=0
    if ($f % 45 -lt 2 -or $view.inside) { $b.lid=2 }
    if ($moving) { $b.eyeDx=2*$dir }
    elseif ($view.what -eq 'trabalhar') { $b.eyeDx=2; $b.eyeDy=1; $b.armR=1; $b.armRA=-.1 + .35*[math]::Sin($f/3.0) }
    elseif ($view.what -eq 'guardar') { $b.eyeDx=-2; $b.eyeDy=-1; $b.mouth=3 }
    elseif ($view.what -eq 'comer') { $b.mouth=@(1,0)[[int](($f % 6) -ge 3)]; $b.blush=1; $b.eyeDx=1.5 }
    elseif ($view.what -eq 'computador') { $b.eyeDx=2; $b.eyeDy=-1; $b.armR=1; $b.armRA=.2*[math]::Sin($f/2.0) }
    elseif ($view.what -eq 'brincar') { $b.eyeDx=2; $b.eyeDy=1; if ($view.play -gt 30) { if ($view.outcome -in 1,7) { $b.mouth=3; $b.blush=1 } elseif ($view.outcome -in 2,3) { $b.mouth=1 } } }
    elseif ($view.what -eq 'descansar') { $b.mouth=3; $b.eyeDx=[math]::Round(1.6*[math]::Sin($f/23.0)) }
    [void]$b.Paint($view.bmp)
    $hop=0; if ($moving -and -not $q.reducedMotion) { $hop=[math]::Abs([math]::Sin($f*.55))*9 }
    [Windows.Controls.Canvas]::SetLeft($view.image,$view.x - 32)
    if (-not $moving -and $view.spot -eq 'mesa') { $hop=8 }   # sentado na cadeira
    if ($view.inside) { $hop=10 }   # deitado na cama
    [Windows.Controls.Canvas]::SetTop($view.image,112 - [Blob]::BY - $hop)
}

# Ferramentas e efeitos do que ele está fazendo.
function Draw-SlimeHomeAction($view,[bool]$moving) {
    $fx=$view.fx
    $f=$view.frame; if ($q.reducedMotion) { $f=0 }
    $x=$view.x
    if ($view.inside) {
        foreach ($i in 0..2) {
            $rise=($f/2 + $i*9) % 27
            $z=New-SlimeLabel 'z' (9+$i*2) '#E8F4FF'
            [Windows.Controls.Canvas]::SetLeft($z,40 + $rise/2); [Windows.Controls.Canvas]::SetTop($z,44 - $rise); [void]$fx.Children.Add($z)
        }
        return
    }
    if ($view.what -eq 'guardar') {           # leva na cabeça e joga para dentro da despensa
        $p=$view.storing/10.0
        Add-HomeFruit $fx ($x - 4.5 - 20*$p) (76 + 14*$p - 16*[math]::Sin([math]::PI*$p)) $view.carry
        return
    }
    if ($moving) { return }
    if ($view.what -eq 'brincar') { Draw-SlimeQuarto $view; return }
    if ($view.what -eq 'computador') {   # a tela acende e as linhas correm
        Add-HomeTile $fx 52 77 18 12 '#9FF4FF'
        foreach ($n in 0..2) { Add-HomeTile $fx 54 (79+4*$n) (6 + ($f/4 + $n*5) % 9) 2 '#2F6F8A' }
        return
    }
    if ($view.what -eq 'comer') {
        $fruit=Get-SlimeFood
        if ($fruit -ge 0) {
            $art=New-WorldFruitArt $fruit ([math]::Min(2,[int][math]::Floor($view.eating/15)))
            $art.RenderTransform=[Windows.Media.ScaleTransform]::new(.45,.45)
            [Windows.Controls.Canvas]::SetLeft($art,$x+7); [Windows.Controls.Canvas]::SetTop($art,82 - $(if ($f % 6 -lt 3) {2} else {0})); [void]$fx.Children.Add($art)
        }
        return
    }
    if ($view.what -eq 'trabalhar' -and $view.spot -eq 'mesa') {   # cozinha: panela e vapor
        Add-HomeTile $fx ($x+12) 90 18 9 '#6E6A7C'; Add-HomeTile $fx ($x+10) 88 22 3 '#8D899C'
        foreach ($n in 0..2) { $d=($f + $n*5) % 16; Add-HomeTile $fx ($x+14+$n*5) (84 - $d) 3 3 '#EEF4FF' }
        return
    }
    if ($view.what -ne 'trabalhar' -or $view.spot -notlike 'canteiro*') { return }
    $i=[int]$view.spot.Substring(8); $plot=$x + 24; $stage=$q.workshop.Plot($i)
    if ($stage -eq 0) {                       # semeia
        Add-HomeTile $fx ($x+14) 84 8 8 '#C9A36B'
        foreach ($n in 0..2) { $d=($f + $n*4) % 12; Add-HomeTile $fx ($plot - 6 + $n*5) (88 + $d*1.4) 3 3 '#E8D29A' }
    } elseif ($stage -eq 4) {                 # colhe
        Add-HomeTile $fx ($x+12) 102 18 9 '#B07A45'; Add-HomeTile $fx ($x+15) 97 12 5 '#D99A5B'
        $drop=$f % 14
        Add-HomeFruit $fx ($plot - $drop/2) (72 + $drop*2) $q.workshop.Crop($i)
    } else {                                  # rega
        $tilt=[math]::Sin($f/6.0)*2
        Add-HomeTile $fx ($x+12) (78+$tilt) 12 9 '#7FA8C9'; Add-HomeTile $fx ($x+23) (80+$tilt) 7 3 '#7FA8C9'; Add-HomeTile $fx ($x+14) (75+$tilt) 7 3 '#5E83A3'
        foreach ($n in 0..3) { $d=($f*2 + $n*7) % 22; Add-HomeTile $fx ($plot + 5 + ($n % 2)*4) (84 + $d + $tilt) 2 4 '#8FD3FF' }
    }
}

# O que se mexe sozinho: clima, frasco, fumaça e plantas ao vento.
function Draw-SlimeHomeAir($view,[bool]$moving) {
    $fx=$view.fx; $lab=$q.workshop.LabStage
    $f=$view.frame; if ($q.reducedMotion) { $f=0 }
    foreach ($i in 0..2) {
        $view.plants[$i].RenderTransform.AngleX=if ($q.reducedMotion) { 0 } else { 3*[math]::Sin($f/9.0 + $i*1.3) }
    }
    if ($lab -eq 3) {
        foreach ($i in 0..3) {
            $rise=($f + $i*13) % 52; $size=6 + $rise/6
            Add-HomeTile $fx (365 - $size/2 + 5*[math]::Sin($rise/8.0 + $i)) (76 - $rise) $size ($size*.7) '#9F92B7'
            $fx.Children[$fx.Children.Count-1].Opacity=.85*(1 - $rise/56)
        }
    } elseif ($lab -eq 1 -or ($view.spot -eq 'bancada' -and $view.what -eq 'trabalhar' -and -not $moving)) {
        foreach ($i in 0..3) {
            $rise=($f*1.5 + $i*8) % 32
            Add-HomeTile $fx (363 + 4*[math]::Sin(($f+$i*4)/4.0)) (90 - $rise) 4 4 $(if ($rise -lt 12) { '#F0DCFF' } else { '#C9F3FF' })
        }
    }
    if ($view.weather) {
        $view.fall.RenderTransform.Y=($f*@{ rain=7; snow=1.6; leaf=1.8; petal=1.4 }[$view.weather]) % 90
        $view.fall.RenderTransform.X=if ($view.weather -eq 'rain') { 0 } else { 4*[math]::Sin($f/14.0) }
    }
}

# Gotas, flocos, folhas ou pétalas num desenho que se repete a cada 90 px: por quadro, só desliza (criar blocos é caro).
function Draw-SlimeHomeFall($view) {
    $c=$view.fall; $c.Children.Clear(); if (-not $view.weather) { return }
    foreach ($i in 0..$(if ($view.weather -in 'rain','snow') { 13 } else { 4 })) {
        $x=4 + ($i*61 + $i*$i*23) % 150; $w=3; $h=3
        $color=switch ($view.weather) { 'rain' { $w=1.5; $h=6; '#8FD3FF' } 'snow' { '#FFFFFF' } 'leaf' { @('#E8923A','#C9552B','#D9A441')[$i % 3] } default { @('#FFB8D0','#FFFFFF','#FFD8E8')[$i % 3] } }
        foreach ($top in -90,0) { Add-SceneTile $c $x ($top + ($i*29) % 90) $w $h $color }
    }
}

# Macieira, laranjeira baixa e larga, parreira na estaca. Cada uma cresce do seu jeito.
function Draw-SlimeHomePlant($c,[int]$i,[int]$stage,[int]$crop) {
    $c.Children.Clear(); $x=168+52*$i
    if ($stage -eq 0) { return }
    if ($stage -eq 1) { Add-HomeTile $c ($x-3) 102 6 4 '#C9A36B'; return }
    if ($crop -gt 3) {   # horta baixa: talo, folhas e o que se colhe
        $tall=@{ 4=10; 5=12; 6=14; 7=24; 8=10; 9=36 }[$crop]; if ($stage -eq 2) { $tall=[int]($tall/2) }
        Add-HomeTile $c ($x-1) (106-$tall) 3 $tall '#5E8C3A'; Add-HomeTile $c ($x-9) (104-$tall/2) 9 6 '#63AE59'; Add-HomeTile $c ($x+2) (102-$tall/2) 9 6 '#479654'
        if ($crop -eq 4) { Add-HomeTile $c ($x-8) 98 17 8 $homeFruitColors[4] }
        if ($stage -eq 4) { Add-HomeFruit $c ($x-10) (100-$tall/2) $crop; Add-HomeFruit $c ($x+3) (98-$tall/2) $crop }
    } elseif ($crop -eq 0) {
        if ($stage -eq 2) { Add-HomeTile $c ($x-1) 94 3 12 '#8A6242'; Add-HomeTile $c ($x-5) 90 11 6 '#63AE59'; return }
        Add-HomeTile $c ($x-2) 86 4 20 '#8A6242'
        Add-HomeTile $c ($x-9) 68 18 20 '#479654'; Add-HomeTile $c ($x-13) 72 26 12 '#479654'; Add-HomeTile $c ($x-8) 70 9 5 '#63AE59'
        if ($stage -eq 4) { Add-HomeFruit $c ($x-10) 76 0; Add-HomeFruit $c ($x+2) 72 0 }
    } elseif ($crop -eq 1) {
        if ($stage -eq 2) { Add-HomeTile $c ($x-7) 99 14 7 '#2F7F5B'; Add-HomeTile $c ($x-4) 96 8 3 '#58A878'; return }
        Add-HomeTile $c ($x-16) 90 32 14 '#2F7F5B'; Add-HomeTile $c ($x-12) 84 24 6 '#2F7F5B'; Add-HomeTile $c ($x-9) 86 10 4 '#58A878'
        if ($stage -eq 3) { foreach ($at in @(-11,94),@(-1,89),@(8,95)) { Add-HomeTile $c ($x+$at[0]) $at[1] 4 4 '#FFF6E8' } }
        else { Add-HomeFruit $c ($x-13) 92 1; Add-HomeFruit $c ($x+3) 88 1 }
    } else {
        $top=if ($stage -eq 2) { 88 } else { 68 }
        Add-HomeTile $c ($x-12) $top 3 (106-$top) '#A98058'; Add-HomeTile $c ($x+9) $top 3 (106-$top) '#A98058'; Add-HomeTile $c ($x-14) $top 28 3 '#A98058'
        Add-HomeTile $c ($x-1) ($top+2) 2 (104-$top) '#5E8C3A'; Add-HomeTile $c ($x-7) ($top+8) 7 5 '#8DBB4A'
        if ($stage -eq 2) { return }
        Add-HomeTile $c ($x-12) 65 10 6 '#8DBB4A'; Add-HomeTile $c ($x+2) 66 10 6 '#77A63D'; Add-HomeTile $c ($x+1) 88 7 5 '#77A63D'
        if ($stage -eq 4) { Add-HomeFruit $c ($x-10) 74 2; Add-HomeFruit $c ($x+2) 75 2 }
    }
}

function Draw-SlimeHomeScene($view,$stock) {
    $b=$view.back; $b.Children.Clear(); $work=$q.workshop; $snow=$view.weather -eq 'snow'
    Add-HomeTile $b 0 112 396 14 '#5E8C68'
    if ($snow) { Add-HomeTile $b 0 112 396 3 '#F4F8FF' }
    if ($view.weather -eq 'rain') { foreach ($x in 158,234,300) { Add-HomeTile $b $x 116 22 3 '#8FC4DC' } }
    if ($view.weather -in 'rain','snow') {
        $cloud=if ($snow) { '#E3EAF3' } else { '#8C9DB3' }
        Add-HomeTile $b 172 10 140 7 $cloud; Add-HomeTile $b 188 5 44 5 $cloud; Add-HomeTile $b 246 2 46 8 $cloud
    }
    # casa em corte: ele anda entre os cômodos
    $wall=if ($view.inside) { '#B8936C' } else { '#D9B48A' }
    Add-HomeTile $b 2 46 144 66 $wall
    Add-HomeTile $b 2 40 144 6 '#A4495A'; Add-HomeTile $b 12 34 124 6 '#A4495A'; Add-HomeTile $b 26 28 96 6 '#A4495A'
    if ($snow) { Add-HomeTile $b 26 26 96 3 '#F4F8FF'; Add-HomeTile $b 2 39 24 3 '#F4F8FF'; Add-HomeTile $b 122 39 24 3 '#F4F8FF' }
    Add-HomeTile $b 2 46 3 66 '#8A5A44'; Add-HomeTile $b 45 66 2 46 '#B8936C'; Add-HomeTile $b 144 46 3 66 '#8A5A44'
    if ($view.inside) { Add-SceneTile $b 16 54 16 12 '#FFE08A' } else { Add-HomeTile $b 16 54 16 12 '#A9D8EE' }
    Add-HomeTile $b 6 100 38 7 '#7C93C9'; Add-HomeTile $b 6 96 10 5 '#F7F6FF'; Add-HomeTile $b 6 107 4 5 '#8C5E3C'; Add-HomeTile $b 40 107 4 5 '#8C5E3C'   # cama
    Add-HomeTile $b 50 75 22 16 '#4B4658'; Add-HomeTile $b 52 77 18 12 '#2A3550'; Add-HomeTile $b 59 91 4 4 '#4B4658'; Add-HomeTile $b 47 95 26 3 '#8C5E3C'; Add-HomeTile $b 58 98 3 14 '#8C5E3C'   # computador
    Draw-SlimeHomeBuilds $b
    # despensa: uma prateleira para cada uma das três primeiras comidas que há
    Add-HomeTile $b 75 78 30 34 '#8A5A44'
    $shown=@(13..0 | Where-Object { $stock[$_] -gt 0 } | Select-Object -First 3)
    foreach ($row in 0..2) {
        Add-HomeTile $b 77 (80+10*$row) 26 8 '#5B3B2E'
        if ($row -ge $shown.Count) { continue }
        for ($n=0; $n -lt $stock[$shown[$row]]; $n++) { Add-HomeTile $b (78+4*$n) (84+10*$row) 3 4 $homeFruitColors[$shown[$row]] }
    }
    # cadeira
    Add-HomeTile $b 113 86 4 26 '#8C5E3C'; Add-HomeTile $b 113 104 30 3 '#A9744A'; Add-HomeTile $b 139 107 4 5 '#8C5E3C'; Add-HomeTile $b 117 102 25 3 '#D98BA0'
    # lampião
    if ($view.light.lamp) {
        $halo=[Windows.Shapes.Ellipse]::new(); $halo.Width=80; $halo.Height=80; $halo.IsHitTestVisible=$false
        $halo.Fill=[Windows.Media.RadialGradientBrush]::new([Windows.Media.Color]::FromArgb(130,255,217,138),[Windows.Media.Color]::FromArgb(0,255,217,138))
        [Windows.Controls.Canvas]::SetLeft($halo,107); [Windows.Controls.Canvas]::SetTop($halo,24); [void]$b.Children.Add($halo)
    }
    Add-HomeTile $b 146 68 2 44 '#4B4658'; Add-HomeTile $b 141 57 12 2 '#4B4658'
    if ($view.light.lamp) { Add-SceneTile $b 142 59 10 9 '#FFE9A8' } else { Add-HomeTile $b 142 59 10 9 '#D5DCE4' }
    # horta
    foreach ($i in 0..2) {
        Add-HomeTile $b (150+52*$i) 106 36 8 $(if ($view.weather -eq 'rain') { '#6B4334' } else { '#8A5A44' })
        Draw-SlimeHomePlant $view.plants[$i] $i $work.Plot($i) $work.Crop($i)
    }
    Draw-SlimeHomeFall $view
    # bancada
    Add-HomeTile $b 336 96 54 6 '#8073A5'; Add-HomeTile $b 341 102 5 12 '#8073A5'; Add-HomeTile $b 380 102 5 12 '#8073A5'
    $potion=if ($work.LabStage -eq 3) { '#65577A' } elseif ($work.LabStage -eq 2) { '#83E2A9' } else { '#C091F8' }
    Add-HomeTile $b 362 74 6 8 '#F7F6FF'; Add-HomeTile $b 358 82 14 14 $potion; Add-HomeTile $b 360 84 2 5 '#FFFFFF'
}

function Get-SlimeFridgeText {
    $have=@(foreach ($i in 0..13) { if ($q.workshop -and $q.workshop.Stock($i)) { "$($slimeFruitNames[$i]) × $($q.workshop.Stock($i))" } })
    if ($have) { 'Geladeira: ' + ($have -join ', ') } else { 'Geladeira vazia. Falta colher.' }
}

# A aba: a cena quando ele está em casa, um aviso quando está na tela, e a geladeira sempre.
function Sync-SlimeHomePanel {
    $ui=$q.worldUI
    if (-not $ui -or -not $ui.homeHost) { return }
    if ($homeView) { if ($ui.homeHost.Child -ne $homeView.scene) { $ui.homeHost.Child=$homeView.scene } }
    elseif ($ui.homeHost.Child -isnot [Windows.Controls.TextBlock]) {
        $away=[Windows.Controls.TextBlock]::new(); $away.Text='Ele está passeando pela tela. A casa espera.'
        $away.Margin=[Windows.Thickness]::new(12)
        $ui.homeHost.Child=$away
    }
    $text=Get-SlimeFridgeText
    if ($q.finding) { $text+="`nDescobriu: $($q.finding)" }
    if ($q.quarto -and $q.quarto.Tries) { $text+="`n" + (Format-SlimeQuartoNote @($q.quarto.Notes(1))[0]) }
    if ($ui.fridge.Text -ne $text) { $ui.fridge.Text=$text }
}

function New-SlimeHomePanel($ui) {
    $panel=[Windows.Controls.StackPanel]::new()
    $ui.homeHost=[Windows.Controls.Border]::new(); $ui.homeHost.Width=396; $ui.homeHost.Height=130
    $ui.homeHost.HorizontalAlignment='Left'
    $ui.fridge=[Windows.Controls.TextBlock]::new(); $ui.fridge.Margin=[Windows.Thickness]::new(0,10,0,0); $ui.fridge.TextWrapping='Wrap'
    [void]$panel.Children.Add($ui.homeHost); [void]$panel.Children.Add($ui.fridge)
    Sync-SlimeHomePanel
    $panel
}

# A simulação usa passos de 100 ms de tempo ativo. Só o último estado é desenhado.
function Invoke-SlimeHomeStep($view,[datetime]$now) {
    $work=$q.workshop
    $view.frame++
    $view.light=Get-SlimeHomeLight $now.Hour; $view.weather=[string]$q.amb
    $stock=@(foreach ($i in 0..13) { $work.Stock($i) })
    $due=$work.Due -and (Test-SlimeHomeWorking $q $now.Hour) -and -not (Test-SlimeHomeSkip $work $view.weather)
    if (-not $view.freeUntil -or $now -ge $view.freeUntil) {
        $view.windowRestart=[bool]$view.visit
        Complete-SlimeHomeLeisure $view
        $taste=Read-SlimeHomeTaste ([string]$q.world.homeTaste)
        $study=0
        if ($q.quarto -and -not $due -and $view.carry -lt 0 -and $q.hunger -lt 50 -and $q.sleepy -lt 60 -and (Test-SlimeHomeWorking $q $now.Hour)) {
            $study=$q.quarto.Opportunity()
        }
        $view.free=Select-SlimeHomeActivity $taste $view.free ((Get-Random -Maximum 1000)/1000.0) $study
        $view.freeUntil=$now.AddSeconds(90)
    }
    if ($view.free -eq 'brincar' -and -not (Get-SlimeQuarto)) { $view.free='descansar' }
    $plan=Get-SlimeHomePlan @{ hour=$now.Hour; minute=$now.Minute; hunger=$q.hunger; stock=($stock | Measure-Object -Sum).Sum; due=$due; next=$work.Next; sleepy=$q.sleepy; rain=$view.weather -eq 'rain'; free=$view.free; study=($q.quarto -and $q.quarto.StudyChoice -ge 0) }
    if ($view.carry -ge 0) { $plan=@{ what='guardar'; spot='despensa' } }
    $changed=$view.what -ne $plan.what -or $view.spot -ne $plan.spot
    if ($view.visit -and ($changed -or $view.visit.name -ne $plan.leisure)) { Complete-SlimeHomeLeisure $view }
    if ($changed -or ($view.windowRestart -and $plan.leisure)) {
        $view.windowRestart=$false
        $view.what=$plan.what; $view.spot=$plan.spot
        $view.worked=0; $view.eating=0; $view.storing=0; $view.play=0
        $view.stationMs=0; $view.playMs=0
    }
    $dx=(Get-SlimeHomeX $plan.spot) - $view.x
    $step=3; if ($q.reducedMotion) { $step=396 }
    $view.x+=[math]::Sign($dx)*[math]::Min([math]::Abs($dx),$step)
    $moving=[math]::Abs($dx) -gt 1
    if (-not $moving) {
        if ($plan.leisure) {
            if (-not $view.visit) { Start-SlimeHomeLeisure $view $plan.leisure }
            $view.visit.ticks++
        }
        $view.stationMs+=100
        if ($plan.what -in 'trabalhar','computador') { $view.worked=$view.stationMs/100 }
        Ask-SlimeHomeComputer $view
        if ($plan.what -eq 'brincar') { Step-SlimeQuarto $view 100 }
        if ($plan.what -eq 'comer') {
            $view.eating=$view.stationMs/100
            if ($view.stationMs -ge 4500) {
                $view.stationMs=0; $view.eating=0
                Complete-SlimeHomeMeal (Get-SlimeFood)
            }
        }
        if ($plan.what -eq 'guardar') {
            $view.storing=$view.stationMs/100
            if ($view.stationMs -ge 1100) { $view.carry=-1; $view.storing=0; $view.stationMs=0 }
        }
    }
    $view.inside=$plan.what -eq 'dormir' -and -not $moving
    $view.walking=$moving
    $view.direction=[math]::Sign($dx)
}

function Update-SlimeHome([datetime]$now=[datetime]::Now) {
    $view=$homeView; if (-not $view) { return }
    # Nos testes o instante explícito substitui o cronômetro monotônico da janela.
    $stamp=if ($PSBoundParameters.ContainsKey('now')) { [long]($now.Ticks/10000) }
           else { $view.clock.ElapsedMilliseconds }
    $elapsed=if ($null -eq $view.stamp) { 0L } else { $stamp-$view.stamp }
    $view.stamp=$stamp
    if ($elapsed -lt 0 -or $elapsed -gt 2000) {
        if ($q.quarto -and $view.studyId) { $q.quarto.SuspendStudy(); $view.studyId=0 }
        $view.visit=$null; $view.remainder=0; $view.what=''; $view.worked=0
        $view.play=0; $view.playMs=0; $view.stationMs=0
        return
    }
    $view.remainder+=$elapsed
    while ($view.remainder -ge 100) {
        $view.remainder-=100
        Invoke-SlimeHomeStep $view ($now.AddMilliseconds(-$view.remainder))
    }
    if (-not $view.what) { return }
    Sync-SlimeHomePanel
    $work=$q.workshop
    $moving=$view.walking
    # a fruta que ele ainda carrega não está na prateleira
    $shelf=@(foreach ($i in 0..13) { $work.Stock($i) - [int]($view.carry -eq $i) })
    # A cadência do desenho pode mudar sem alterar o relógio da casa.
    # sem ninguém olhando ele vive do mesmo jeito, só não se desenha
    if (-not $env:MASCOTE_TEST -and -not $view.scene.IsVisible) { $view.timer.Interval=[TimeSpan]::FromMilliseconds(250); return }
    $key="$($view.inside)|$($work.Plot(0))$($work.Plot(1))$($work.Plot(2))|$($work.Crop(0)),$($work.Crop(1)),$($work.Crop(2))|$($work.LabStage)|$shelf|$($view.light.name)|$($view.weather)|$($q.world.builds)|$($q.proposal.nome)"
    if ($view.key -ne $key) { $view.key=$key; Draw-SlimeHomeScene $view $shelf }
    $view.timer.Interval=[TimeSpan]::FromMilliseconds($(if ($view.inside) { 250 } else { 100 }))   # dormindo, quase nada muda
    Draw-SlimeHomeBody $view $moving $view.direction
    $view.fx.Children.Clear()
    if ($view.what -ne 'guardar' -or $view.carry -ge 0) { Draw-SlimeHomeAction $view $moving }
    Draw-SlimeHomeAir $view $moving
}

function Show-SlimeHome {
    if (-not $q.workshop) { return }
    Close-SlimeHome
    $script:homeView=New-SlimeHome
    $script:homeLog=@{ work=$q.workshop; harvest=[int[]]::new(14); meals=[int[]]::new(14); dishes=[int[]]::new(14); ruined=0; successes=0; accidents=0 }
    Invoke-SlimeHomeStep $homeView ([datetime]::Now)
    Update-SlimeHome
    $homeView.timer.Start()
}

function Close-SlimeHome {
    if (-not $homeView) { return }
    $view=$homeView; $script:homeView=$null
    $view.timer.Stop()
    Complete-SlimeHomeLeisure $view
    Sync-SlimeHomePanel
}
