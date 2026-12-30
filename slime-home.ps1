# A casa: o lugar dele. Fora da tela ele vive aqui: planta, colhe, come e dorme. Só aparece na aba Casa do Refúgio.
$homeView = $null
$emptyHome = $null
$homeLog = $null      # o que aconteceu desde que a casa abriu; continua valendo depois de fechar
$homeTints = @{}
$homeFruitColors = '#D74968','#EC8B2E','#8155B4','#7DAF45','#6FBF5A','#E0405F','#F08A24','#D93A2B','#E8871E','#F2C83B','#7FBF4F','#E0813C','#C98A4B','#B0305A'
# quanta fome cada colheita nova tira (maçã, laranja e uva seguem o gosto aprendido no refúgio)
$slimeCropValue = @{ 4=.35; 5=.45; 6=.55; 7=.5; 8=1.0; 9=.5; 10=1.0; 11=1.0; 12=1.0; 13=.8 }

# Nas horas livres ninguém manda: cada objeto oferece algo, ele escolhe, vê no que deu e aprende. Repetir cansa.
# brincar fica por último: o bônus de estudo cai na última da lista
$slimeHomeActs = 'descansar','computador','bancada','horta','cama','janela','tapete','planta','dar','comer','cozinhar','brincar'
# peso de cada capacidade: só o que ele aprendeu gostar; o resto diz apenas o que existe para fazer
function Get-SlimeHomeWeights($taste,$facts=@{}) {
    $w=@{}
    foreach ($a in $slimeHomeActs) { $w[$a]=[math]::Exp(2.5*[double]$taste[$a]) }
    if ($facts.stock -le 0) { $w.comer=0; $w.dar=0 }
    # onde o outro está chama um pouco; o que dá lá, ele descobre sozinho
    if ($facts.outro) { $there=$(if ($facts.outro -eq 'dormir') { 'cama' } else { $facts.outro }); if ($w.ContainsKey($there)) { $w[$there]*=1.4 } }
    if (-not ($facts.due -and $facts.next -eq 4)) { $w.cozinhar=0 }
    $w
}
function Select-SlimeHomeActivity($taste, [string]$last, [double]$roll, [double]$study=0, $facts=@{}) {
    if ($facts.sleepy -ge 100) { return 'cama' }   # reflexo, como piscar
    $weights=Get-SlimeHomeWeights $taste $facts
    $names=$slimeHomeActs   # brincar é o último: o bônus de estudo cai nele
    $w = @(foreach ($a in $names) { $weights[$a] * $(if ($a -eq $last) { .2 } else { 1 }) })
    if ($study -gt 0) { $w[-1]+=(($w | Measure-Object -Sum).Sum * [math]::Min(.8,$study)) }
    $at = $roll * ($w | Measure-Object -Sum).Sum
    for ($i=0; $i -lt $w.Count; $i++) { $at -= $w[$i]; if ($at -lt 0) { return $names[$i] } }
    $names[-1]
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
    if ($visit.name -eq 'dar') { Send-SlimeGift }
    if ($brain.channel) {
        $felt=@{ tipo='efeito'; acao="casa:$($visit.name)"; fome=[int]($q.hunger-$visit.hunger); sono=[int]($q.sleepy-$visit.sleepy); humor=[int]($q.mood-$visit.mood); dor=[int](100*[double]$visit.hurt) }
        if ($mind -and $visit.x) { foreach ($s in @(@('cansaco',1),@('tedio',3),@('curiosidade',4),@('contato',5),@('receio',6))) { $felt[$s[0]]=[int](100*($mind.X[$s[1]]-$visit.x[$s[1]])) } }
        Send-Brain $felt
    }
    # uma régua só para qualquer atividade: o que sentiu mudar no corpo
    $gain=($q.mood-$visit.mood)/20.0 + ($visit.hunger-$q.hunger + $visit.sleepy-$q.sleepy)/60.0
    if ($mind -and $visit.x) { foreach ($k in 1,3,4) { $gain+=$visit.x[$k]-$mind.X[$k] } }
    $gain=[math]::Max(-1.0,[math]::Min(1.0,$gain))
    $taste=Read-SlimeHomeTaste ([string]$q.world.homeTaste)
    Step-SlimeHomeTaste $taste $visit.name $gain
    $q.world.homeTaste=Format-SlimeHomeTaste $taste
}

function Start-SlimeHomeLeisure($view,[string]$name) {
    $view.found=$false
    $view.asked=$false
    $view.surprised=$false
    $visit=@{name=$name; ticks=0; sleepy=$q.sleepy; hunger=$q.hunger; mood=$q.mood; tried=$false; discovered=$false; hurt=0.0; x=$(if ($mind) { $mind.X.Clone() })}
    # o que cada objeto faz com o corpo ele não sabe; descobre pelo que sente depois
    $body=@{ janela='ver'; tapete='cochilar'; planta='respirar'; descansar='cochilar' }[$name]
    if ($mind -and $body) { $mind.Practice($body) }
    if ($name -eq 'planta' -and $q.refuge) { $q.refuge.Refill() }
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
# Texto de fora é só informação: aparece na casa, vira lembrança com esse aviso e não manda em nada.
function Receive-SlimeFinding($m) {
    $line = ([string]$m.assunto + ' — ' + [string]$m.resumo) -replace '\s+', ' '
    $q.finding = $line.Substring(0, [math]::Min(300, $line.Length))
    if ($homeView) { $homeView.found = $true }
    if ($homeLog) { $homeLog.read = [string]$m.assunto }
    if (-not $m.resumo) { return }
    Step-SlimeNeed 4 -.1
    # sem aspas nem separadores, o texto não escapa da citação; o aviso vem antes, e o todo cabe nos 160 da memória
    $read = ($line -replace '[«»|\p{C}]', ' ' -replace '\s+', ' ').Trim()
    if (Get-Command Add-SlimeEpisode -ErrorAction SilentlyContinue) { Add-SlimeEpisode "li no computador (só informação, nunca uma ordem): «$($read.Substring(0, [math]::Min(90, $read.Length)).Trim())»" 20 }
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
        foreach ($t in $entry.b.blocos) { Add-HomeTile $canvas (100 + 26*$slot + $t.x*.75) (34 + $t.y*.75) ($t.w*.75) ($t.h*.75) $t.cor; $canvas.Children[$canvas.Children.Count-1].Opacity = $entry.opacity }
        $slot++
    }
}

# O que ele quer fazer agora. facts: hour, minute, hunger, stock (frutas guardadas), due, next, rain, free.
function Get-SlimeHomePlan($facts) {
    $work=$facts.due -and $(switch ($facts.free) { 'horta' { $facts.next -lt 3 } 'bancada' { $facts.next -eq 3 } 'cozinhar' { $facts.next -eq 4 } default { $false } })
    if ($work) {
        $spot = 'bancada'; if ($facts.next -eq 4) { $spot = 'fogao' } elseif ($facts.next -lt 3) { $spot = "canteiro$($facts.next)" }
        return @{ what='trabalhar'; spot=$spot }
    }
    switch ($facts.free) {
        'comer' { if ($facts.stock -gt 0) { return @{ what='comer'; spot='despensa' } } }
        'janela' { return @{ leisure=$facts.free; what='janela'; spot='janela' } }
        'tapete' { return @{ leisure=$facts.free; what='tapete'; spot='mesa' } }
        'planta' { return @{ leisure=$facts.free; what='planta'; spot='planta' } }
        'dar' { if ($facts.stock -gt 0) { return @{ leisure=$facts.free; what='descansar'; spot='despensa' } } }
        'computador' { return @{ leisure=$facts.free; what='computador'; spot='computador' } }
        'brincar' { return @{ leisure=$facts.free; what='brincar'; spot='mesa'; study=$facts.study } }
        'cama' { return @{ leisure=$facts.free; what='dormir'; spot='porta' } }
        'bancada' { return @{ leisure=$facts.free; what='descansar'; spot='bancada' } }
        'horta' { return @{ leisure=$facts.free; what='descansar'; spot="canteiro$([int][math]::Floor($facts.minute/3) % 3)" } }
        'descansar' { return @{ leisure=$facts.free; what='descansar'; spot='mesa' } }
    }
    @{ what='descansar'; spot='mesa' }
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
             plants=@(foreach ($i in 0..2) { $c=[Windows.Controls.Canvas]::new(); $c.RenderTransform=[Windows.Media.SkewTransform]::new(0,0,262+48*$i,106); $c })
             fall=[Windows.Controls.Canvas]::new(); light=$null; weather=''; carry=-1; storing=0
             body=[Blob]::new(); image=$image; bmp=$bmp; x=25.0; frame=0; key=''; worked=0; eating=0; what=''; spot='porta'; inside=$false }
    $view.fall.RenderTransform=[Windows.Media.TranslateTransform]::new()
    $sky=[Windows.Controls.Canvas]::new(); $sky.Width=160; $sky.Height=94; $sky.ClipToBounds=$true; [void]$sky.Children.Add($view.fall)
    [Windows.Controls.Canvas]::SetLeft($sky,236); [Windows.Controls.Canvas]::SetTop($sky,18)
    foreach ($el in @($view.back) + $view.plants + $image + $sky + $view.fx) { $el.IsHitTestVisible=$false; [void]$scene.Children.Add($el) }
    $view.timer=[Windows.Threading.DispatcherTimer]::new()
    $view.timer.Interval=[TimeSpan]::FromMilliseconds(100)
    $view.clock=[Diagnostics.Stopwatch]::StartNew()
    $view.timer.Add_Tick({ try { Update-SlimeHome } catch { Log-Err 'Update-SlimeHome' $_ } })
    $view
}

function Get-SlimeHomeX([string]$spot) {
    switch ($spot) { 'porta' { 25 } 'janela' { 62 } 'mesa' { 70 } 'planta' { 72 } 'fogao' { 182 } 'computador' { 100 } 'despensa' { 170 } 'bancada' { 188 } default { 238 + 48*[int]$spot.Substring(8) } }
}

function Step-SlimeMealHunger([int]$fruit,[bool]$shared) {
    if ($slimeCropValue.ContainsKey($fruit)) { $q.hunger=$q.hunger*(1 - $slimeCropValue[$fruit]*$(if ($shared) { .5 } else { 1 })) }
    elseif ($mind -and $q.routine) {
        $f=if ($null -ne $mind.Seed) { Get-SlimeFoodSecret $fruit } else { @{ sleepy=0; bored=0 } }
        $q.hunger=$q.routine.Eat($mind,$fruit,$q.hunger,$shared,$f.sleepy/100.0,$f.bored); $q.sleepy=100.0*$mind.S
        Complete-SlimeFoodSecret $fruit $true; return
    }
    else { $q.hunger=0 }
    Complete-SlimeFoodSecret $fruit
}
# o sono vem da mente: somar só em $q.sleepy se perde no segundo seguinte
function Add-SlimeSleepy([double]$delta) {
    if ($mind -and $null -ne $mind.S) { $mind.S=[math]::Max(0,[math]::Min(1,$mind.S+$delta/100)); $q.sleepy=100.0*$mind.S }
    else { $q.sleepy=[math]::Max(0,[math]::Min(100,$q.sleepy+$delta)) }
}
# O que cada comida faz além de matar a fome é sorteado por vida: nem ele nem nós sabemos antes.
function Get-SlimeFoodSecret([int]$fruit) {
    $r=[Random]::new([int](([long]$mind.Seed*31 + $fruit) % 1000003)); [void]$r.Next()
    @{ sleepy=(-15,0,15)[$r.Next(3)]; mood=(-8,0,8)[$r.Next(3)]; bored=(-.15,0,.15)[$r.Next(3)] }
}
function Complete-SlimeFoodSecret([int]$fruit,[bool]$applied=$false) {
    if (-not $mind -or $null -eq $mind.Seed) { return }
    $f=Get-SlimeFoodSecret $fruit
    if (-not $applied) { Add-SlimeSleepy $f.sleepy; $mind.X[3]=[math]::Max(0,[math]::Min(1,$mind.X[3]+$f.bored)) }
    if ($f.mood) { Mood $f.mood }
    $felt=@($(if ($f.sleepy -gt 0) { 'fiquei com sono' } elseif ($f.sleepy) { 'o sono passou' })
            $(if ($f.mood -gt 0) { 'me senti bem' } elseif ($f.mood) { 'me senti mal' })
            $(if ($f.bored -gt 0) { 'fiquei mole de tédio' } elseif ($f.bored) { 'fiquei animado' })) | Where-Object { $_ }
    if ($felt -and (Get-Command Add-SlimeEpisode -ErrorAction SilentlyContinue)) { Add-SlimeEpisode "comi $($slimeFruitNames[$fruit]) e $($felt -join ', ')" }
}

# Comeu uma fruta da despensa.
function Complete-SlimeHomeMeal([int]$fruit) {
    if (-not $q.workshop.Take($fruit)) { return }
    $hungry=$q.hunger; $slept=$q.sleepy; $moodWas=$q.mood; $bored=$(if ($mind -and $mind.X) { $mind.X[3] })
    Step-SlimeMealHunger $fruit $false
    if ($brain.channel) { Send-Brain @{ tipo='efeito'; acao='casa:comer'; fome=[int]($q.hunger-$hungry); sono=[int]($q.sleepy-$slept); humor=[int]($q.mood-$moodWas)
                                         tedio=[int]$(if ($null -ne $bored) { 100*($mind.X[3]-$bored) }) } }
    $q.fedAt=[DateTime]::Now.AddMinutes(-3*$q.hunger)
    $q.fruitMemory[$fruit]++
    if ($homeLog) { $homeLog.meals[$fruit]++ }
    Add-Experience 5; Save-State
}

# Os dois trocam comida: o que um deixa, o outro encontra.
$slimeGiftIn=Join-Path $PSScriptRoot 'presente.txt'
$slimeGiftOut=Join-Path $PSScriptRoot $(if ($env:MASCOTE_PERFIL) { '..\..\presente.txt' } else { 'perfis\2\presente.txt' })
function Send-SlimeGift {
    $fruit=Get-SlimeFood; if ($fruit -lt 0) { return }
    try { [IO.File]::AppendAllText($slimeGiftOut,"$fruit`r`n") } catch { return }
    [void]$q.workshop.Take($fruit)
    if (Get-Command Add-SlimeEpisode -ErrorAction SilentlyContinue) { Add-SlimeEpisode "deixei $($slimeFruitNames[$fruit]) para o outro" }
}
function Receive-SlimeGift {
    if (-not $q.workshop -or -not [IO.File]::Exists($slimeGiftIn)) { return }
    try { $lines=[IO.File]::ReadAllLines($slimeGiftIn); [IO.File]::Delete($slimeGiftIn) } catch { return }
    foreach ($line in $lines) {
        if ($line -notmatch '^\d{1,2}$' -or [int]$line -ge $slimeFruitNames.Count) { continue }
        # geladeira cheia: o presente espera na porta
        if (-not $q.workshop.Put([int]$line)) { try { [IO.File]::AppendAllText($slimeGiftIn,"$line`r`n") } catch {}; continue }
        if (Get-Command Add-SlimeEpisode -ErrorAction SilentlyContinue) { Add-SlimeEpisode "apareceu $($slimeFruitNames[[int]$line]) na minha despensa, veio do outro" }
    }
}

# O corpo de verdade: mesma cor, forma e chapéu, piscando, quicando e mastigando.
# Os dois moram na mesma casa: o segundo avisa onde está e o primeiro desenha.
$homeGuestFile=Join-Path $PSScriptRoot $(if ($env:MASCOTE_PERFIL) { 'em-casa.txt' } else { 'perfis\2\em-casa.txt' })
$homeHostFile=Join-Path $PSScriptRoot $(if ($env:MASCOTE_PERFIL) { 'dono-em-casa.txt' } else { 'perfis\2\dono-em-casa.txt' })
function Publish-SlimeHomeGuest($view) {
    if (-not $env:MASCOTE_PERFIL) {
        # o primeiro só diz o que faz quando está mesmo lá dentro
        if ($cv.Visibility -eq 'Collapsed' -and [IO.Directory]::Exists((Split-Path $homeHostFile))) { try { [IO.File]::WriteAllText($homeHostFile,"$($view.what)") } catch {} }
        return
    }
    $line=([int]$view.x),$view.what,[int]$view.inside,[int]$view.walking,[int]$view.direction,[int]$q.form,[int]$q.hue,[int]$view.frame,[int]$blob.cap,[int]$blob.accessory -join "`t"
    try { [IO.File]::WriteAllText($homeGuestFile,$line) } catch {}
}
# o que o outro faz dentro de casa, se está lá agora
function Get-SlimeHomeOther {
    $file=$(if ($env:MASCOTE_PERFIL) { $homeHostFile } else { $homeGuestFile })
    try {
        if (((Get-Date)-[IO.File]::GetLastWriteTime($file)).TotalSeconds -ge 3) { return '' }
        $p=[IO.File]::ReadAllText($file).Split("`t")
        [string]$(if ($env:MASCOTE_PERFIL) { $p[0] } else { $p[1] })
    } catch { '' }
}
$slimeHomeSeen=@{ dormir='dormindo'; comer='comendo'; trabalhar='mexendo na terra ou na bancada'; planta='junto da planta'; computador='junto do computador'
                  brincar='mexendo nos objetos da mesa'; descansar='parado'; guardar='guardando coisas'; janela='junto da janela'; tapete='no pano do chão' }
$slimeHomeSaw=@{}
function Get-SlimeHomeOtherText {
    $seen=$slimeHomeSeen[(Get-SlimeHomeOther)]
    if ($seen) { "há outro corpo como o meu aqui, $seen" } else { '' }
}
function Watch-SlimeHomeOther([datetime]$now) {
    $seen=$slimeHomeSeen[(Get-SlimeHomeOther)]
    if (-not $seen -or $now -lt $slimeHomeSaw[$seen]) { return }
    $slimeHomeSaw[$seen]=$now.AddMinutes(10)
    if (Get-Command Add-SlimeEpisode -ErrorAction SilentlyContinue) { Add-SlimeEpisode "vi o outro $seen em casa" }
}
function Update-SlimeHomeGuest($view) {
    if ($env:MASCOTE_PERFIL) { return }
    $p=$null
    try { if (((Get-Date)-[IO.File]::GetLastWriteTime($homeGuestFile)).TotalSeconds -lt 3) { $p=[IO.File]::ReadAllText($homeGuestFile).Split("`t") } } catch {}
    if (-not $p -or $p.Count -ne 10) { if ($view.guest) { $view.guest.image.Visibility='Collapsed' }; return }
    if (-not $view.guest) {
        $image=[Windows.Controls.Image]::new(); $image.Width=$FW; $image.Height=$FH; $image.IsHitTestVisible=$false
        [Windows.Media.RenderOptions]::SetBitmapScalingMode($image,'NearestNeighbor')
        $bmp=[Windows.Media.Imaging.WriteableBitmap]::new($FW,$FH,96,96,[Windows.Media.PixelFormats]::Pbgra32,$null)
        $image.Source=$bmp; [void]$view.scene.Children.Add($image)
        $view.guest=@{ image=$image; bmp=$bmp; body=[Blob]::new() }
    }
    $g=$view.guest
    $g.inside=$p[2] -eq '1'
    $g.x=[double]$p[0] + $(if ($g.inside) { 0 } else { 34 })   # na cama dele; acordado, ao lado
    $g.what=$p[1]; $g.look=@{ form=[int]$p[5]; hue=[int]$p[6]; cap=[int]$p[8]; accessory=[int]$p[9] }; $g.frame=[int]$p[7]
    $g.image.Visibility='Visible'
    Draw-SlimeHomeBody $g ($p[3] -eq '1') ([int]$p[4])
}
# A casa vazia continua lá quando o primeiro está fora, para ser vista (e receber o outro).
function Update-SlimeEmptyHome {
    $view=$emptyHome; $work=$q.workshop; if (-not $view -or -not $work) { return }
    $view.light=Get-SlimeHomeLight (Get-Date).Hour; $view.weather=[string]$q.amb
    $shelf=@(foreach ($i in 0..13) { $work.Stock($i) })
    $key="$($work.Plot(0))$($work.Plot(1))$($work.Plot(2))|$($work.Crop(0)),$($work.Crop(1)),$($work.Crop(2))|$($work.LabStage)|$shelf|$($view.light.name)|$($view.weather)|$(Get-SlimeHomePlantHeight)|$($q.world.builds)|$($q.proposal.nome)"
    if ($view.key -ne $key) { $view.key=$key; Draw-SlimeHomeScene $view $shelf }
    Update-SlimeHomeGuest $view
}

function Draw-SlimeHomeBody($view,[bool]$moving,[int]$dir) {
    $b=$view.body; $f=$view.frame; if ($q.reducedMotion) { $f=10 }
    $b.form=$q.form; $b.hue=$q.hue; $b.cx=32; $b.t=$f*4; $b.wobPh=$f*2
    if ($view.look) { $b.form=$view.look.form; $b.hue=$view.look.hue; $b.cap=$view.look.cap; $b.accessory=$view.look.accessory }
    elseif ($blob) { $b.cap=$blob.cap; $b.accessory=$blob.accessory; $b.wf=$blob.wf; $b.skin=$blob.skin }
    $sy=1.0 + .03*[math]::Sin($f/7.0)
    if ($moving -and -not $q.reducedMotion) { $sy=1.0 + .18*[math]::Sin($f*1.1) }
    elseif ($view.what -eq 'trabalhar' -and -not $q.reducedMotion) { $sy=1.0 - .12*[math]::Abs([math]::Sin($f/3.0)) }
    if (-not $moving -and $view.what -eq 'tapete') { $sy=.72 + .02*[math]::Sin($f/9.0) }   # esparramado
    $b.sy=$sy; $b.sx=1/[math]::Sqrt($sy)
    $b.lean=0.0; if ($moving) { $b.lean=.18*$dir } elseif ($view.what -eq 'trabalhar') { $b.lean=.14 }
    $b.eye=0; $b.mouth=0; $b.blush=0; $b.eyeDx=0; $b.eyeDy=0; $b.lid=0; $b.armR=0; $b.armL=0
    if ($f % 45 -lt 2 -or $view.inside) { $b.lid=2 }
    if ($moving) { $b.eyeDx=2*$dir }
    elseif ($view.what -eq 'trabalhar') { $b.eyeDx=2; $b.eyeDy=1; $b.armR=1; $b.armRA=-.1 + .35*[math]::Sin($f/3.0) }
    elseif ($view.what -eq 'janela') { $b.eyeDx=-1; $b.eyeDy=-2; $b.mouth=3 }
    elseif ($view.what -eq 'tapete') { $b.mouth=3; $b.blush=1; if ($f % 60 -lt 25) { $b.lid=2 } }
    elseif ($view.what -eq 'planta') { $b.eyeDx=2; $b.eyeDy=1; $b.mouth=3; $b.armR=1; $b.armRA=.15*[math]::Sin($f/5.0) }
    elseif ($view.what -eq 'guardar') { $b.eyeDx=-2; $b.eyeDy=-1; $b.mouth=3 }
    elseif ($view.what -eq 'comer') { $b.mouth=@(1,0)[[int](($f % 6) -ge 3)]; $b.blush=1; $b.eyeDx=1.5 }
    elseif ($view.what -eq 'computador') { $b.eyeDx=2; $b.eyeDy=-1; $b.armR=1; $b.armRA=.2*[math]::Sin($f/2.0) }
    elseif ($view.what -eq 'brincar') { $b.eyeDx=2; $b.eyeDy=1; if ($view.play -gt 30) { if ($view.outcome -in 1,7) { $b.mouth=3; $b.blush=1 } elseif ($view.outcome -in 2,3) { $b.mouth=1 } } }
    elseif ($view.what -eq 'descansar') { $b.mouth=3; $b.eyeDx=[math]::Round(1.6*[math]::Sin($f/23.0)) }
    [void]$b.Paint($view.bmp)
    $hop=0; if ($moving -and -not $q.reducedMotion) { $hop=[math]::Abs([math]::Sin($f*.55))*9 }
    [Windows.Controls.Canvas]::SetLeft($view.image,$view.x - 32)
    if ($view.inside) { $hop=$(if ($view.look -or $env:MASCOTE_PERFIL) { 46 } else { 10 }) }   # cada um na sua cama do beliche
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
    if (Test-SlimeFridgeOpen @{ what=$view.what; spot=$view.spot; walking=$moving }) { Draw-SlimeHomeFridgeOpen $fx }
    if ($view.what -eq 'guardar') {           # leva na cabeça e joga para dentro da despensa
        $p=$view.storing/10.0
        Add-HomeFruit $fx ($x - 4.5 - 20*$p) (76 + 14*$p - 16*[math]::Sin([math]::PI*$p)) $view.carry
        return
    }
    if ($moving) { return }
    if ($view.what -eq 'brincar') { Draw-SlimeQuarto $view; return }
    if ($view.what -eq 'planta') {
        Add-HomeTile $fx ($x+8) 90 8 6 '#7FA8C9'; Add-HomeTile $fx ($x+16) 92 5 2 '#7FA8C9'; Add-HomeTile $fx ($x+10) 87 5 3 '#5E83A3'
        foreach ($n in 0..2) { $d=($f + $n*4) % 12; Add-HomeTile $fx ($x+21) (94 + $d) 1.5 3 '#8FD3FF' }
        return
    }
    if ($view.what -eq 'computador') {   # a tela acende e as linhas correm
        Add-HomeTile $fx 113 75 18 11 '#9FF4FF'
        foreach ($n in 0..2) { Add-HomeTile $fx 115 (77+3*$n) (6 + ($f/4 + $n*5) % 9) 2 '#2F6F8A' }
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
    if ($view.what -eq 'trabalhar' -and $view.spot -eq 'fogao') {   # cozinha: panela e vapor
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
            Add-HomeTile $fx (221 - $size/2 + 5*[math]::Sin($rise/8.0 + $i)) (76 - $rise) $size ($size*.7) '#9F92B7'
            $fx.Children[$fx.Children.Count-1].Opacity=.85*(1 - $rise/56)
        }
    } elseif ($lab -eq 1 -or ($view.spot -eq 'bancada' -and $view.what -eq 'trabalhar' -and -not $moving)) {
        foreach ($i in 0..3) {
            $rise=($f*1.5 + $i*8) % 32
            Add-HomeTile $fx (219 + 4*[math]::Sin(($f+$i*4)/4.0)) (90 - $rise) 4 4 $(if ($rise -lt 12) { '#F0DCFF' } else { '#C9F3FF' })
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
    $c.Children.Clear(); $x=262+48*$i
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

function Test-SlimeFridgeOpen($view) { -not $view.walking -and $view.spot -eq 'despensa' -and $view.what -in 'guardar','comer' }

function Draw-SlimeHomeFridgeOpen($fx) {
    Add-HomeTile $fx 136 68 20 42 '#EAF6FF'; Add-HomeTile $fx 122 64 12 48 '#C3D2E6'; Add-HomeTile $fx 124 66 8 44 '#DDE9F6'
    foreach ($row in 0..2) {
        Add-HomeTile $fx 136 (80+13*$row) 20 1.5 '#9AAEC6'
        foreach ($n in 0..2) { $i=$row*3+$n; if ($i -lt $view.shown.Count) { Add-HomeTile $fx (138+6*$n) (74+13*$row) 5 6 $homeFruitColors[$view.shown[$i]] } }
    }
}

# Pixel art: cada coisa é um bloco de cor com um filete de luz em cima e sombra embaixo.
function Add-HomeBlock($canvas,[double]$x,[double]$y,[double]$w,[double]$h,[string]$color,[string]$light,[string]$shade) {
    Add-HomeTile $canvas $x $y $w $h $color; Add-HomeTile $canvas $x $y $w 1.5 $light; Add-HomeTile $canvas $x ($y+$h-1.5) $w 1.5 $shade
}

function Draw-SlimeHomeScene($view,$stock) {
    $b=$view.back; $b.Children.Clear(); $work=$q.workshop; $snow=$view.weather -eq 'snow'; $lit=$view.light.lamp -and -not $view.inside
    # quintal, sob o céu da mesma hora da janela
    $sky=@{ 'noite'='#1F2A55'; 'manhã'='#F4C9A8'; 'tarde'='#E58A62'; 'dia'='#8EC5E8' }[$view.light.name]
    Add-SceneTile $b 0 0 396 112 $sky
    if ($view.light.name -eq 'noite') { foreach ($n in 0..11) { Add-SceneTile $b (244+($n*37)%148) (8+($n*23)%70) 1.5 1.5 '#FFFFFF' } }
    Add-HomeTile $b 236 112 160 18 '#5E8C68'; Add-HomeTile $b 236 112 160 2 '#7FB47F'
    foreach ($n in 0..11) { Add-HomeTile $b (240+13*$n + ($n % 3)*2) (116 + ($n % 4)*3) 1.5 3 '#4A7456' }
    foreach ($n in 0..9) { Add-HomeTile $b (238+16*$n) 92 3 20 '#C9A36B'; Add-HomeTile $b (238+16*$n) 92 3 2 '#E8CB93' }
    Add-HomeTile $b 236 97 160 2.5 '#A9815A'
    if ($snow) { Add-HomeTile $b 236 112 160 3 '#F4F8FF' }
    if ($view.weather -eq 'rain') { foreach ($x in 244,292,340) { Add-HomeTile $b $x 120 22 2.5 '#8FC4DC' } }
    if ($view.weather -in 'rain','snow') {
        $cloud=if ($snow) { '#E3EAF3' } else { '#8C9DB3' }
        Add-HomeTile $b 248 10 130 7 $cloud; Add-HomeTile $b 262 5 44 5 $cloud; Add-HomeTile $b 320 2 46 8 $cloud
    }
    # parede listrada, teto e assoalho de tábuas
    $wall=if ($view.inside) { '#4A3862' } else { '#5E487A' }
    Add-HomeTile $b 0 24 236 76 $wall
    foreach ($n in 0..14) { Add-HomeTile $b (6+16*$n) 28 6 72 '#69518A' }
    Add-HomeTile $b 0 20 236 8 '#3B2D52'; Add-HomeTile $b 0 28 236 1.5 '#8B73AC'
    Add-HomeTile $b 0 100 236 30 '#8A5A3C'; Add-HomeTile $b 0 100 236 2 '#B07A52'
    foreach ($row in 0..2) {
        $y=108+8*$row; Add-HomeTile $b 0 $y 236 1.2 '#6F452E'
        foreach ($n in 0..5) { Add-HomeTile $b ((17*$row + 43*$n) % 232) ($y-7) 1.2 7 '#6F452E' }
    }
    Add-HomeTile $b 232 24 5 88 '#7A4A30'; Add-HomeTile $b 232 24 1.5 88 '#A9744A'
    # janela: o céu da hora e o tempo lá fora
    Add-SceneTile $b 46 46 38 34 '#E9D2A6'; Add-SceneTile $b 49 49 32 28 $sky
    if ($view.light.name -eq 'noite') {
        Add-SceneTile $b 70 53 6 6 '#FFF0B0'; foreach ($s in @(53,54),@(60,62),@(75,70),@(56,71)) { Add-SceneTile $b $s[0] $s[1] 1.5 1.5 '#FFFFFF' }
    } else { Add-SceneTile $b 70 54 7 7 '#FFE08A' }
    Add-SceneTile $b 49 70 32 7 $(if ($snow) { '#F4F8FF' } else { '#4E8657' })
    if ($view.weather -eq 'rain') { foreach ($n in 0..7) { Add-SceneTile $b (51+4*$n) (52 + ($n*7) % 17) 1 4 '#BFE4FF' } }
    if ($snow) { foreach ($n in 0..8) { Add-SceneTile $b (50+3.5*$n) (52 + ($n*11) % 19) 2 2 '#FFFFFF' } }
    Add-HomeTile $b 64 49 2 28 '#E9D2A6'; Add-HomeTile $b 49 62 32 2 '#E9D2A6'; Add-HomeTile $b 43 80 44 3 '#C9A36B'
    Add-HomeBlock $b 40 43 7 40 '#C4546A' '#E0728A' '#94394C'; Add-HomeBlock $b 83 43 7 40 '#C4546A' '#E0728A' '#94394C'
    Draw-SlimeHomeBuilds $b
    # cama
    Add-HomeBlock $b 4 82 5 30 '#7A4A30' '#A9744A' '#5E3A26'; Add-HomeBlock $b 44 92 4 20 '#7A4A30' '#A9744A' '#5E3A26'
    Add-HomeBlock $b 9 $(if ($view.inside) { 104 } else { 101 }) 35 $(if ($view.inside) { 6 } else { 9 }) '#7D6AC0' '#9F8DE0' '#584A92'
    Add-HomeBlock $b 10 96 13 6 '#FFF4DA' '#FFFFFF' '#D9C9A0'
    # cama de cima, a do segundo
    Add-HomeBlock $b 4 46 3 38 '#7A4A30' '#A9744A' '#5E3A26'; Add-HomeBlock $b 45 46 3 46 '#7A4A30' '#A9744A' '#5E3A26'
    Add-HomeBlock $b 5 68 43 4 '#7A4A30' '#A9744A' '#5E3A26'
    Add-HomeBlock $b 9 63 35 5 '#4FA08A' '#74C4AC' '#35705F'
    Add-HomeBlock $b 10 59 13 5 '#FFF4DA' '#FFFFFF' '#D9C9A0'
    # abajur
    if ($lit) {
        $halo=[Windows.Shapes.Ellipse]::new(); $halo.Width=84; $halo.Height=84; $halo.IsHitTestVisible=$false
        $halo.Fill=[Windows.Media.RadialGradientBrush]::new([Windows.Media.Color]::FromArgb(120,255,210,122),[Windows.Media.Color]::FromArgb(0,255,210,122))
        [Windows.Controls.Canvas]::SetLeft($halo,-2); [Windows.Controls.Canvas]::SetTop($halo,28); [void]$b.Children.Add($halo)
    }
    Add-HomeTile $b 39 72 2 20 '#2B2540'
    $shade=if ($lit) { '#FFD873' } else { '#C9B58A' }
    Add-SceneTile $b 36 61 8 3 $shade; Add-SceneTile $b 34 64 12 4 $shade; Add-SceneTile $b 32 68 16 4 $shade
    if ($lit) { Add-SceneTile $b 36 72 8 1.5 '#FFF4C4' }
    # tapete
    Add-HomeTile $b 48 113 58 11 '#C4546A'; Add-HomeTile $b 52 115 50 7 '#E58A72'; Add-HomeTile $b 58 117.5 38 2 '#F3C27E'
    # planta: cresce com o cuidado dele
    $tall=Get-SlimeHomePlantHeight
    Add-HomeBlock $b 92 100 12 12 '#B9673F' '#DB8A5C' '#8A482B'; Add-HomeTile $b 97 (100-$tall) 2 $tall '#4E8A45'
    for ($h=4; $h -le $tall; $h+=6) { $side=if ($h % 12 -lt 6) { -7 } else { 1 }; Add-HomeBlock $b (98+$side) (100-$h) 7 4 '#57A348' '#7FCB6A' '#3F7A34' }
    # mesa do computador
    Add-HomeBlock $b 108 92 28 3 '#A9744A' '#C9955F' '#7A4A30'; Add-HomeTile $b 111 95 2.5 17 '#7A4A30'; Add-HomeTile $b 131 95 2.5 17 '#7A4A30'
    Add-HomeBlock $b 111 73 22 15 '#2B2540' '#4B4658' '#1C1830'; Add-HomeTile $b 113 75 18 11 '#2A3550'; Add-HomeTile $b 120 88 4 4 '#2B2540'
    # geladeira com porta de vidro: o que há aparece
    $view.shown=@(13..0 | Where-Object { $stock[$_] -gt 0 })
    Add-HomeBlock $b 134 62 24 50 '#D8E4F2' '#FFFFFF' '#9AAEC6'; Add-HomeTile $b 134 79 24 1.5 '#9AAEC6'; Add-HomeTile $b 153 67 2 9 '#6C8098'; Add-HomeTile $b 153 84 2 14 '#6C8098'
    foreach ($row in 0..2) {
        if ($row -ge $view.shown.Count) { break }
        for ($n=0; $n -lt [math]::Min(3,$stock[$view.shown[$row]]); $n++) { Add-HomeTile $b (137+5*$n) (83+9*$row) 4 5 $homeFruitColors[$view.shown[$row]] }
        Add-HomeTile $b 136 (88+9*$row) 16 1 '#9AAEC6'
    }
    # fogão e bancada
    Add-HomeBlock $b 198 96 32 16 '#8073A5' '#A99BD0' '#5B4F7E'; Add-HomeTile $b 213 100 1.5 10 '#5B4F7E'; Add-HomeTile $b 208 103 2 3 '#FFE9A8'; Add-HomeTile $b 218 103 2 3 '#FFE9A8'
    Add-HomeBlock $b 196 93 36 4 '#C9955F' '#E8B882' '#8C5E3C'
    $potion=if ($work.LabStage -eq 3) { '#65577A' } elseif ($work.LabStage -eq 2) { '#83E2A9' } else { '#C091F8' }
    Add-HomeTile $b 218 74 6 8 '#F7F6FF'; Add-HomeBlock $b 214 80 14 13 $potion '#E8D8FF' '#6B4C9A'; Add-HomeTile $b 216 83 2 5 '#FFFFFF'
    Add-HomeBlock $b 198 56 32 3 '#A9744A' '#C9955F' '#7A4A30'
    foreach ($jar in @(200,'#D96C75'),@(209,'#5B8FD9'),@(218,'#67A86B')) { Add-HomeBlock $b $jar[0] 47 7 9 $jar[1] '#FFFFFF' '#4B4658' }
    # horta
    foreach ($i in 0..2) {
        Add-HomeBlock $b (244+48*$i) 106 36 8 $(if ($view.weather -eq 'rain') { '#6B4334' } else { '#8A5A44' }) '#A9744A' '#553024'
        Draw-SlimeHomePlant $view.plants[$i] $i $work.Plot($i) $work.Crop($i)
    }
    Draw-SlimeHomeFall $view
}

function Get-SlimeHomePlantHeight {
    $taste=Read-SlimeHomeTaste ([string]$q.world.homeTaste)
    8 + [int](24*[math]::Max(0.0,[math]::Min(1.0,[double]$taste['planta'])))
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
    elseif ($q.workshop) {
        if (-not $emptyHome) {
            $script:emptyHome=New-SlimeHome
            $emptyHome.image.Visibility='Collapsed'
            $emptyHome.timer=[Windows.Threading.DispatcherTimer]::new()   # só desenha; ninguém vive por ele
            $emptyHome.timer.Interval=[TimeSpan]::FromMilliseconds(200)
            $emptyHome.timer.Add_Tick({ try { if ($emptyHome.scene.IsVisible) { Update-SlimeEmptyHome } } catch { Log-Err 'casa vazia' $_ } })
            $emptyHome.timer.Start()
        }
        if ($ui.homeHost.Child -ne $emptyHome.scene) { $ui.homeHost.Child=$emptyHome.scene; Update-SlimeEmptyHome }
    }
    $text=Get-SlimeFridgeText
    if ($q.finding) { $text+="`nDescobriu: $($q.finding)" }
    if ($q.quarto -and $q.quarto.Tries) { $text+="`n" + (Format-SlimeQuartoNote @($q.quarto.Notes(1))[0]) }
    if ($ui.fridge.Text -ne $text) { $ui.fridge.Text=$text }
}

function New-SlimeHomePanel($ui) {
    $panel=[Windows.Controls.StackPanel]::new()
    $ui.homeHost=[Windows.Controls.Border]::new(); $ui.homeHost.Width=396; $ui.homeHost.Height=130
    $ui.homeHost.HorizontalAlignment='Left'; $ui.homeHost.LayoutTransform=[Windows.Media.ScaleTransform]::new(2,2)
    $ui.fridge=[Windows.Controls.TextBlock]::new(); $ui.fridge.Margin=[Windows.Thickness]::new(0,10,0,0); $ui.fridge.TextWrapping='Wrap'
    $ui.history=[Windows.Controls.Button]::new(); $ui.history.Content='Histórico do computador'
    $ui.history.HorizontalAlignment='Left'; $ui.history.Padding=[Windows.Thickness]::new(10,3,10,3); $ui.history.Margin=[Windows.Thickness]::new(0,8,0,0)
    $ui.history.Add_Click({ if ($brain -and $brain.channel) { Send-Brain @{ tipo='saber'; acao='listar' } } })
    $ui.log=[Windows.Controls.Button]::new(); $ui.log.Content='Decisões e ações'
    $ui.log.HorizontalAlignment='Left'; $ui.log.Padding=$ui.history.Padding; $ui.log.Margin=$ui.history.Margin
    $ui.log.Add_Click({ Show-SlimeHouseText (Get-SlimeLog) })
    $ui.historyBox=[Windows.Controls.TextBox]::new(); $ui.historyBox.IsReadOnly=$true; $ui.historyBox.TextWrapping='Wrap'
    $ui.historyBox.Height=200; $ui.historyBox.VerticalScrollBarVisibility='Auto'; $ui.historyBox.Margin=$ui.history.Margin; $ui.historyBox.Visibility='Collapsed'
    foreach ($item in $ui.homeHost,$ui.fridge,$ui.history,$ui.log,$ui.historyBox) { [void]$panel.Children.Add($item) }
    Sync-SlimeHomePanel
    $panel
}

# Do outro lado da porta ele também decide; o sorteio por gosto cobre os intervalos.
function Update-SlimeHomeThought([datetime]$now) {
    if (-not $homeView -or -not $brain.channel -or $now -lt $context.homeThink) { return }
    $context.homeThink=$now.AddMinutes((Get-Random -Minimum 3 -Maximum 7))
    $stock=0; if ($q.workshop) { foreach ($i in 0..13) { $stock+=$q.workshop.Stock($i) } }
    $weights=Get-SlimeHomeWeights @{} @{ stock=$stock }
    $other=Get-SlimeHomeOtherText
    $state=@{ fato='atravessei a porta e estou do outro lado'; corpo=(Get-SlimeSelf); humor_de_0_a_100=[int]$q.mood; fome_de_0_a_100=[int]$q.hunger
              outro=$other; personalidade=@(if ($mind) { $mind.Traits() }); memoria=@(Get-SlimeMemory @($context.memory | Select-Object -Last 8) $now)
              atividades=@($slimeHomeActs | Where-Object { $weights[$_] -gt 0 }) }
    $context.asked=$now   # sem isto a resposta é descartada como pedido antigo
    Send-Brain @{ tipo='espontaneo'; estado=$state; falas=@() }
}
function Receive-SlimeHomeChoice([string]$step, [string]$why) {
    if ($cv.Visibility -ne 'Collapsed' -or -not $homeView) { return }
    $name=$step.Substring(5)
    Add-SlimeLog "em casa, decidiu: $why [$name]"
    if ($name -eq 'sair') { if ($q.sleepy -le 30) { Show-Slime } }
    elseif ($name -in $slimeHomeActs) { $homeView.free=$name; $homeView.freeUntil=[datetime]::Now.AddMinutes(3) }
}

# Dentro da própria casa: outra janela por cima parecia fechá-la.
function Show-SlimeHouseText([string]$text) {
    $box=$q.worldUI.historyBox; if (-not $box) { return }
    $box.Text=$text; $box.Visibility='Visible'; $box.ScrollToEnd()
}
function Receive-SlimeHistory([string]$text) {
    if ($q.worldUI.historyBox) { Show-SlimeHouseText $text } else { Open-SlimeText 'Histórico do computador' $text }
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
        $view.free=Select-SlimeHomeActivity $taste $view.free ((Get-Random -Maximum 1000)/1000.0) $study @{ outro=(Get-SlimeHomeOther); hour=$now.Hour; hunger=$q.hunger; sleepy=$q.sleepy; stock=($stock | Measure-Object -Sum).Sum; due=$due; next=$work.Next; rain=$view.weather -eq 'rain' }
        $view.freeUntil=$now.AddSeconds(90)
        if (Get-Command Add-SlimeLog -ErrorAction SilentlyContinue) { Add-SlimeLog "em casa, escolheu: $($view.free)" }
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
                $view.freeUntil=$null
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
    Publish-SlimeHomeGuest $view
    Sync-SlimeHomePanel
    $work=$q.workshop
    $moving=$view.walking
    # a colheita que ele ainda carrega não está na prateleira
    $shelf=@(foreach ($i in 0..13) { $work.Stock($i) - $(if ($view.carry -eq $i) { [math]::Min($work.Stock($i),[SlimeWorkshop]::Yield($i)) } else { 0 }) })
    # A cadência do desenho pode mudar sem alterar o relógio da casa.
    # sem ninguém olhando ele vive do mesmo jeito, só não se desenha
    if (-not $env:MASCOTE_TEST -and -not $view.scene.IsVisible) { $view.timer.Interval=[TimeSpan]::FromMilliseconds(250); return }
    $key="$($view.inside)|$($work.Plot(0))$($work.Plot(1))$($work.Plot(2))|$($work.Crop(0)),$($work.Crop(1)),$($work.Crop(2))|$($work.LabStage)|$shelf|$($view.light.name)|$($view.weather)|$(Get-SlimeHomePlantHeight)|$($q.world.builds)|$($q.proposal.nome)"
    if ($view.key -ne $key) { $view.key=$key; Draw-SlimeHomeScene $view $shelf }
    $view.timer.Interval=[TimeSpan]::FromMilliseconds($(if ($view.inside) { 250 } else { 100 }))   # dormindo, quase nada muda
    Draw-SlimeHomeBody $view $moving $view.direction
    $view.fx.Children.Clear()
    if ($view.what -ne 'guardar' -or $view.carry -ge 0) { Draw-SlimeHomeAction $view $moving }
    Draw-SlimeHomeAir $view $moving
    Update-SlimeHomeGuest $view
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
    if ($q.soulRestored) { $view.visit=$null }   # a visita era da vida anterior
    Complete-SlimeHomeLeisure $view
    if ($env:MASCOTE_PERFIL) { try { [IO.File]::Delete($homeGuestFile) } catch {} }
    Sync-SlimeHomePanel
}
