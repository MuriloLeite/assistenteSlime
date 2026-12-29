# Slime gêmeo: o Slime se divide em dois, cada metade com metade do tamanho, e eles interagem.
# Carregado por slime.ps1 (dot-source). Usa as variáveis e funções globais do programa principal.

$twin = $null
$twinLines = @{
    born  = @('Surpresa. Agora somos dois.', 'Dividido ao meio. Foi tranquilo.', 'Pronto, duplicado.')
    near  = @('Vem cá um instante.', 'Preciso de companhia.', 'Ei, você aí.')
    hug   = @('Tá, um abraço rápido.', 'Sem drama, só um abraço.', 'Isso é meio estranho, mas ok.')
    five  = @('Toca aqui.', 'Boa, parceiro.')
    bump  = @('Sai do meu espaço.', 'Foi sem querer. Talvez.', 'Opa.')
    scare = @('Eita.', 'Isso doeu em mim também.', 'Você tá bem?')
    nap   = @('Zzz...', 'Cochilo estratégico.')
    press = @('Prensa. Experiência única.', 'Isso aperta mais do que parece.')
    tug   = @('Segura firme.', 'Cabo de guerra. Eu puxo.', 'Não solta.')
    snap  = @('Arrebentou. Culpa sua.', 'Era elástico demais.', 'Isso foi a física, não eu.')
    win   = @('Ganhei. Sem surpresa.', 'Cheguei primeiro.')
    lose  = @('Perdi. Anotado.', 'Você trapaceou. Não sei como.')
    half  = @('Metade para cada. Justo.', 'Dividimos. Eu fiquei com a parte boa.')
    cheer = @('Boa.', 'Mais alto.', 'Quase.')
    blend = @('Isso não vai acabar bem.', 'Eu fico olhando daqui.')
    tag   = @('Te peguei. Agora é com você.', 'Corre.', 'Pega-pega. Não vale chorar.')
    tired = @('Perdi o fôlego.', 'Eu não tenho pulmão e ainda assim estou cansado.')
    steal = @('Dividimos. Fiquei com tudo.', 'Alguém precisava comer.')
    leap  = @('Com licença.', 'Só passando por cima.', 'Hop.')
    stack = @('Vou subir aí.', 'Segura firme.', 'Isso vai dar errado.')
    boom  = @('Colisão. Voltamos a ser um.', 'Fusão por impacto.', 'Era inevitável.')
    ouch  = @('Ai. Cuidado.', 'Quase nos fundimos.', 'Rebatemos.')
    chat  = @('Você acha que ele repara na gente?', 'Já pensou em ficar quieto por um dia?', 'Esse usuário trabalha demais.', 'Tem comida por aqui ou só promessa?')
    reply = @('Ele repara. Finge que não.', 'Não. Uma tragédia.', 'Concordo. Mas ninguém pergunta.', 'Só promessa, como sempre.')
    sulk  = @('Esquece.', 'Não é comigo.', 'Tá, pode ficar com o espaço todo.')
    sorry = @('Foi mal. Volta aqui.', 'Eu exagerei. Um pouco.')
    taunt = @('Bem feito.', 'Eu avisei que ele cutuca.', 'Isso foi comigo? Não, foi com você.')
}
function Log-Twin($what) { if ($env:MASCOTE_FORCE) { Add-Content "$env:TEMP\slime-force.log" "$($q.fr) twin:$what" } }
function Pick-TwinLine($k) { $l = $twinLines[$k]; $l[$rnd.Next($l.Count)] }

function New-Twin([double]$x) {
    $bmp = [Windows.Media.Imaging.WriteableBitmap]::new($FW,$FH,96,96,[Windows.Media.PixelFormats]::Pbgra32,$null)
    $image = [Windows.Controls.Image]::new(); $image.Source = $bmp; $image.Stretch = 'Fill'; $image.IsHitTestVisible = $false
    [Windows.Media.RenderOptions]::SetBitmapScalingMode($image,'NearestNeighbor')
    $shade = [Windows.Shapes.Ellipse]::new(); $shade.Fill = [Windows.Media.Brushes]::Black; $shade.IsHitTestVisible = $false
    $text = [Windows.Controls.TextBlock]::new(); $text.FontSize = 11; $text.FontWeight = 'Bold'; $text.Foreground = Brush '#222222'; $text.TextWrapping = 'Wrap'; $text.MaxWidth = 150
    $say = [Windows.Controls.Border]::new(); $say.Background = [Windows.Media.Brushes]::White; $say.CornerRadius = [Windows.CornerRadius]::new(7)
    $say.Padding = [Windows.Thickness]::new(5,1,5,1); $say.BorderBrush = Brush '#444444'; $say.BorderThickness = [Windows.Thickness]::new(1.5); $say.Child = $text
    $say.Visibility = 'Collapsed'; $say.IsHitTestVisible = $false
    $rope = [Windows.Shapes.Line]::new(); $rope.StrokeStartLineCap = 'Round'; $rope.StrokeEndLineCap = 'Round'; $rope.IsHitTestVisible = $false; $rope.Visibility = 'Collapsed'; $rope.Stroke = $splashBrush
    foreach ($e in $rope,$shade,$image,$say) { [void]$cv.Children.Add($e) }
    $body = [Blob]::new(); $body.skin = Get-SlimeSkin 1
    @{ blob=$body; bmp=$bmp; image=$image; shade=$shade; say=$say; sayText=$text; sayUntil=0
       x=$x; h=0.0; vx=0.0; vh=0.0; sy=1.0; sv=0.0; syT=1.0; lean=0.0; mode='idle'; modeAt=$q.fr; until=$q.fr+60; dir=1
       drag=$false; dox=0.0; doy=0.0; hugged=$false; overlap=0; next=$q.fr+240; mood='ok'
       pmx=$q.x; pmh=$q.h; ptx=$x; pth=0.0; cool=0; held=$false; perch=0; rope=$rope; share=$false; raceDir=1 }
}

function Remove-Twin {
    if (-not $twin) { return }
    foreach ($e in $twin.image,$twin.shade,$twin.say,$twin.rope) { $cv.Children.Remove($e) }
    $script:twin = $null
}

function Twin-Say($text, [int]$frames = 90) {
    if (-not $twin -or $q.quiet -or -not (Test-SlimeSpeakable 0 ($q.commandSpeech -or $mindFree))) { return }
    if ($brain.council -and $brain.council.index -eq 2) { return }
    if (-not $mindFree -and -not $q.commandSpeech -and $twin.lineAt -and $q.fr - $twin.lineAt -lt 1800) { return }
    $twin.lineAt = $q.fr
    if ($mind.Child -and -not $twin.familyTalk) {
        $score = switch ($twin.mode) { 'chat' { 4 } 'hug' { 3 } 'five' { 2 } default { 1 } }
        $mind.RecordPhrase($text,$score)
    }
    $twin.sayText.FontSize = [math]::Max(11, $q.fontSize - 1)
    if ($q.highContrast) { $twin.say.Background = Brush '#151B22'; $twin.sayText.Foreground = Brush '#FFFFFF' }
    else { $twin.say.Background = [Windows.Media.Brushes]::White; $twin.sayText.Foreground = Brush '#222222' }
    $twin.sayText.Text = $text; $twin.sayUntil = $q.fr + $frames*$q.speechDuration; $twin.say.Visibility = 'Visible'
}

function Test-TwinHover([double]$mx, [double]$my) {
    if (-not $twin) { return $false }
    $hw = 14*$S; $top = $floorY - $twin.h - 20*$twin.sy*$S - 4
    ($mx -gt $twin.x-$hw) -and ($mx -lt $twin.x+$hw) -and ($my -gt $top) -and ($my -lt $floorY - $twin.h + 6)
}

function Update-TwinScale {
    if (-not $twin) { return }
    $twin.image.Width = $FW*$S; $twin.image.Height = $FH*$S
    $twin.x = [FX]::Clamp($twin.x, $floorMinX, $floorMaxX)
}

function Split-Slime([switch]$Resume) {
    if ($twin) { Say 'Já somos dois.' 80 1; return }
    if ($night.Running) { $night.Wake(); Say 'Estou terminando o treino. Tente de novo em um instante.' 110 1; return }
    if ($q.st -in 'blend','toy','wall','peel','ceil','portal','morph','inflate','float' -or $q.drag) { Say 'Agora não dá para me dividir.' 100 2; return }
    $q.splitMul = 0.5; Apply-SlimeScale
    $side = if ($q.x -gt $sw/2) { -1 } else { 1 }
    if (-not $Resume) { Send-SlimeEvent 'split' }
    $script:twin = New-Twin $q.x
    Log-Twin 'split'
    $twin.cool = 45   # evita que o nascimento (colado no Slime) conte como colisão
    $twin.vx = $side*(5 + 2*$ou); $twin.vh = 9*[math]::Sqrt([math]::Max($ou,.4)); $twin.dir = $side; $twin.mode = 'born'; $twin.until = $q.fr + 70
    Update-TwinScale
    if ($Resume -and $mind.Child -and $q.refuge) { $q.refuge.SplitFamily($mind.Gen+1) }
    if ($Resume) { return }
    Poof $q.x ($floorY - 20*$S) @('#FFFFFF','#CFF3FF') 16
    Ring $q.x ($floorY - 12*$S) '#FFFFFF' 110 0.5
    Set-State 'startle'
    Say 'Divisão concluída.' 100 2
    Twin-Say (Pick-TwinLine 'born') 110
}

function Join-Slime {
    if (-not $twin) { Say 'Só tem um de mim.' 80 1; return }
    $twin.mode = 'merge'; $twin.until = $q.fr + 200; $twin.drag = $false
    Twin-Say 'Hora de juntar.' 70
}

function Finish-Join([bool]$crash = $false) {
    if ($night.Running) { $night.Wake(); return }
    Log-Twin $(if ($crash) { 'join-crash' } else { 'join' })
    $px = ($q.x + $twin.x)/2
    $py = $floorY - ($q.h + $twin.h)/2 - 14*$S
    Remove-Twin
    Send-SlimeEvent 'join'
    $q.splitMul = 1.0; Apply-SlimeScale
    if ($q.st -notin 'wall','peel','ceil','toy','blend') { $q.x = [FX]::Clamp($px, $floorMinX, $floorMaxX) }
    Poof $q.x ($floorY - 30*$S) @('#FFFFFF','#CFF3FF','#FFD84A') 22
    Ring $q.x ($floorY - 14*$S) '#FFFFFF' 150 0.5
    Heart $q.x ($floorY - 50*$S)
    if ($crash) {
        Droplets 16 $q.x $py $splashBrush.Clone() $false $true
        Droplets 10 $q.x $py $splashLight.Clone() $false $true
        Ring $q.x $py '#FFFFFF' 190 0.6
        $q.shake = 18; $q.wob = 1.2; Mood 6
        Set-State 'boing'
        Say (Pick-TwinLine 'boom') 130 2
    } else {
        Set-State 'boing'
        Say 'De volta ao tamanho normal.' 110 2
    }
}

function Main-Calm { $q.st -in 'idle','hop','wave','stretch','look','kiss','giggle' }
function Main-React([string]$state) { if ((Main-Calm) -and -not $q.drag -and $q.h -lt 2) { Set-State $state } }

function Set-TwinMode([string]$m, [int]$frames) { $twin.mode = $m; $twin.modeAt = $q.fr; $twin.until = $q.fr + $frames }

function Start-TwinMove([string]$m) {
    $tw = $twin; if (-not $tw) { return }
    $gap = $q.x - $tw.x; $toward = [math]::Sign($gap); if ($toward -eq 0) { $toward = 1 }
    $tw.dir = $toward; $tw.cool = 60
    Log-Twin $m
    if ($m -eq 'leap') {
        Set-TwinMode 'leap' 60
        $tw.vh = 9*[math]::Sqrt([math]::Max($ou,.4)); $flight = 2*$tw.vh/.55
        $tw.vx = ($gap + $toward*30*$S)/$flight; $tw.syT = 1.35; Twin-Say (Pick-TwinLine 'leap') 60; Main-React 'look'
    } else {
        Set-TwinMode 'stack' 80
        $tw.vh = 11.5*[math]::Sqrt([math]::Max($ou,.4)); $flight = 2*$tw.vh/.55*.8
        $tw.vx = $gap/$flight; $tw.syT = 1.4; Twin-Say (Pick-TwinLine 'stack') 60
    }
}

function Get-TwinBed {
    if (-not $q.refuge -or $q.refuge.Current -lt 0 -or $q.fixed -or $q.reducedMotion -or
        $q.quiet -or $mind.Focus -or $mind.Concentrated -or
        $q.toy -or $q.blenderOpen -or $perch.On) { return -1 }
    if ($twin -and $twin.mode -ne 'nap') { return $q.refuge.ChooseTwinBed() }
    return $q.refuge.TwinBed
}

function Update-Twin([double]$mx, [double]$my, [bool]$down, [bool]$click) {
    $tw = $twin
    if (-not $tw) { return }
    $fr = $q.fr; $b = $tw.blob
    $gap = $q.x - $tw.x; $dist = [math]::Abs($gap); $toward = [math]::Sign($gap); if ($toward -eq 0) { $toward = 1 }
    $near = 26*$S   # distância de "encostar"
    $ground = ($tw.h -le 0.01 -and $tw.vh -eq 0)
    $mirror = $false; $eye = 0; $mouth = 0; $blush = 0; $lookX = [math]::Max(-2.2,[math]::Min(2.2,$gap/(40*$S)))

    # --- arrastar o gêmeo com o mouse
    if ($click -and -not $q.drag -and -not $tw.drag -and (Test-TwinHover $mx $my) -and $q.hiddenUntil -le [DateTime]::Now) {
        $tw.drag = $true; $tw.dox = $mx - $tw.x; $tw.doy = $my - ($floorY - $tw.h); Set-TwinMode 'held' 99999; Twin-Say 'Ei, me solta.' 40
    }
    if ($tw.drag) {
        if ($down) {
            $px0 = $tw.x; $py0 = $tw.h
            $tw.x = [FX]::Clamp($mx - $tw.dox, $floorMinX, $floorMaxX); $tw.h = [math]::Max(0.0, $floorY - ($my - $tw.doy))
            $tw.vx = [FX]::Clamp(($tw.x-$px0)*.9, -22, 22); $tw.vh = [FX]::Clamp(($tw.h-$py0)*.9, -22, 22)
            $tw.syT = 1.25; $eye = 3; $mouth = 1
            # soltar o Slime grande em cima do gêmeo os une
            if ([math]::Abs($q.x-$tw.x) -lt 18*$S -and [math]::Abs(($floorY-$q.h)-($floorY-$tw.h)) -lt 30*$S) { $tw.overlap++ } else { $tw.overlap = 0 }
            if ($tw.overlap -gt 25 -and -not ($q.st -in 'blend','toy','wall','peel','ceil','portal','morph')) { $tw.drag = $false; Finish-Join; return }
        } else { $tw.drag = $false; Set-TwinMode 'fall' 99999; $eye = 3 }
    }
    elseif ($tw.mode -eq 'merge') {
        # os dois caminham um para o outro
        $tw.x += $toward*[math]::Min(4*$ou+1, $dist)
        if ($tw.h -gt 0) { $tw.vh -= 0.55; $tw.h = [math]::Max(0.0, $tw.h + $tw.vh); if ($tw.h -le 0) { $tw.h = 0.0; $tw.vh = 0.0 } }
        $eye = 1; $mouth = 3; $blush = 1
        # se o Slime grande está ocupado (liquidificador, brinquedo, parede...), espera em vez de juntar no meio da animação
        $busy = $q.st -in 'blend','toy','wall','peel','ceil','portal','morph'
        if ($busy -and $fr -gt $tw.until) { $tw.until = $fr + 30 }
        if (-not $busy -and ($dist -lt 16*$S -or $fr -gt $tw.until)) { Finish-Join; return }
    }
    else {
        # --- física
        $headH = $q.h + 17*$q.sy*$S
        if ($tw.mode -eq 'perched') {
            $tw.x = $q.x + 3*[math]::Sin($fr/9); $tw.h = $headH; $tw.vx = 0.0; $tw.vh = 0.0
            if ($q.st -in 'fall','drag','wall','peel','ceil','splat','land','toy','blend' -or $fr -gt $tw.until) {
                $tw.vh = 6.5; $tw.vx = $tw.dir*3; Set-TwinMode 'fall' 99999
                if ($fr -gt $tw.until) { Twin-Say 'Cansei de ser chapéu.' 70 }
            }
            $ground = $false
        }
        elseif ($tw.mode -eq 'stack' -and $tw.vh -lt 0 -and $tw.h -le $headH -and [math]::Abs($tw.x-$q.x) -lt 13*$S) {
            Log-Twin 'perched'; Set-TwinMode 'perched' 170; $tw.h = $headH; $tw.vh = 0.0; $tw.vx = 0.0; $tw.cool = 60
            $q.wob = 1.1; $q.shake = 8; Say 'Torre de slimes. Equilíbrio é tudo.' 120 1; Heart $q.x ($floorY - $headH - 20*$S)
        }
        if ($tw.mode -eq 'perched') { }
        elseif (-not $ground -or $tw.mode -in 'fall','born','leap','stack') {
            $tw.vh -= 0.55; $tw.h += $tw.vh; $tw.x += $tw.vx
            if ($tw.h -le 0) {
                if ($tw.vh -lt -7 -and $tw.mode -ne 'toyplay') { $tw.syT = 0.55; $tw.sv = -.05; Twin-Say (Pick-TwinLine 'scare') 40 }
                else { $tw.syT = 0.72 }
                $tw.h = 0.0; $tw.vh = 0.0; $tw.vx *= 0.3
                if ($tw.mode -in 'fall','born','leap','stack') { Set-TwinMode 'idle' 40 }
                if ($tw.mode -eq 'idle' -and $q.st -ne 'fall') { $tw.cool = [math]::Max($tw.cool,30) }
            }
        } else { $tw.x += $tw.vx; $tw.vx *= 0.8; if ([math]::Abs($tw.vx) -lt .05) { $tw.vx = 0.0 } }
        if ($tw.x -lt $floorMinX -or $tw.x -gt $floorMaxX) { $tw.x = [FX]::Clamp($tw.x, $floorMinX, $floorMaxX); $tw.vx = -$tw.vx*.5 }
        # objetos em cena (liquidificador, brinquedo) são obstáculos: o gêmeo contorna
        if ($tw.mode -notin 'perched','merge','toyplay') {
            $zones = @(); if ($q.blenderOpen) { $zones += ,@($q.blenderX, 62*$ou) }; if ($q.toy) { $zones += ,@($q.toy.x, 100*$ou) }
            foreach ($z in $zones) { if ($tw.h -lt 150*$ou -and [math]::Abs($tw.x-$z[0]) -lt $z[1]) {
                $side = if ($tw.x -ge $z[0]) { 1 } else { -1 }; $tw.x = $z[0] + $side*$z[1]; $tw.vx = $side*[math]::Abs($tw.vx)*.4 } }
        }
        $ground = ($tw.h -le 0.01 -and $tw.vh -eq 0)

        # --- reações ao Slime grande
        $mainDanger = $q.st -in 'fall','drag' -and $q.h -gt 20
        if ($q.st -eq 'splat' -and $q.t -lt 4 -and $dist -lt 160*$S -and $ground) {
            $tw.vh = 8*[math]::Sqrt([math]::Max($ou,.4)); $tw.vx = -$toward*3; Set-TwinMode 'scare' 50; Twin-Say (Pick-TwinLine 'scare') 70
        }
        if ($q.st -eq 'flinch' -and $q.t -eq 6 -and $ground -and $tw.mode -in 'idle','wander','watch' -and $dist -lt 220*$S) { Twin-Say (Pick-TwinLine 'taunt') 80 }
        if ($q.st -eq 'sleep' -and $tw.mode -ne 'nap' -and $ground -and ($bed=Get-TwinBed) -ge 0) {
            $target=$minX+($maxX-$minX)*(@(.14,.5,.86)[$bed])
            if ([math]::Abs($target-$q.x) -lt $near) {
                $target=$q.x+$(if ($q.x -gt $sw/2) { -$near } else { $near })
            }
            $target=[FX]::Clamp($target,$floorMinX,$floorMaxX)
            $delta=$target-$tw.x
            $tw.vx=0.0
            if ([math]::Abs($delta) -gt 2*$S) {
                Set-TwinMode 'idle' 30
                $tw.dir=[math]::Sign($delta)
                $tw.x+=$tw.dir*[math]::Min([math]::Abs($delta),2.5*$S)
            } else {
                Set-TwinMode 'nap' 99999
                $tw.bed=$bed
            }
        }
        elseif ($q.st -eq 'sleep' -and $tw.mode -ne 'nap' -and $ground) {
            $tw.bed=-1
            if ($dist -gt $near*1.3) { $tw.vx = $toward*1.4; $tw.dir = $toward; $eye = 2 }
            else {
                Set-TwinMode 'nap' 99999
                if (-not $mind.Focus -and -not $mind.Concentrated) { Twin-Say (Pick-TwinLine 'nap') 110 }
            }
        }
        if ($tw.mode -eq 'nap' -and $q.st -ne 'sleep') {
            Set-TwinMode 'idle' 30; $eye = 3
            if ($tw.bed -lt 0) { Twin-Say 'Já acordei.' 50 }
            $tw.bed=-1
        }

        # --- escolher o que fazer
        if ($fr -ge $tw.until -and $ground -and $tw.mode -notin 'nap','held') {
            $tw.next = $fr
            $r = $rnd.Next(100)
            $cands = @('idle','wander')
            if ($q.st -in 'fall','drag') { $cands = @('watch') }
            else {
                if ($dist -gt 120*$S) { $cands = @('toward','toward','toward','wander') }
                elseif ((Main-Calm) -and $q.h -lt 2) {
                    if ($dist -lt $near*1.4) { $cands += 'hug','hug' }
                    if ($dist -lt 80*$S) { $cands += 'five','bump','leap','stack' }
                    if ($dist -lt 130*$S -and -not $q.quiet) { $cands += 'chat','sulk' }
                    if ($dist -lt 100*$S) { $cands += 'leap','stack' }
                    if ($dist -lt 220*$S) { $cands += 'tag','tug','race' }
                    if ($q.toy) { $cands += 'toyplay','toyplay' }
                    if ($q.fruit -and -not $q.twinBite -and -not $q.fdrag -and $q.st -ne 'eat') { $cands += 'fruit','fruit','fruit' }
                }
            }
            switch ($cands[$rnd.Next($cands.Count)]) {
                'toward' { Set-TwinMode 'toward' 120; Twin-Say (Pick-TwinLine 'near') 70 }
                'hug'    { Set-TwinMode 'hug' 90 }
                'five'   { Set-TwinMode 'five' 60 }
                'bump'   { Set-TwinMode 'bump' 50 }
                'chat'   { Set-TwinMode 'chat' 170 }
                'sulk'   { Set-TwinMode 'sulk' 170 }
                'toyplay' { Set-TwinMode 'toyplay' 240; $tw.raceDir = if ($tw.x -ge $q.toy.x) { 1 } else { -1 } }
                'tug'    { Set-TwinMode 'tug' 220 }
                'race'   { Set-TwinMode 'race' 130; $tw.raceDir = if (($q.x + $tw.x)/2 -lt $sw/2) { -1 } else { 1 } }
                'tag'    { Set-TwinMode 'tag' 260; $tw.hugged = $false; Twin-Say (Pick-TwinLine 'near') 50 }
                'fruit'  {
                    $tw.foodChoice=-1
                    if ($q.routine -and $mind.Child -and $q.fruitColor -lt 4) {
                        $tw.foodChoice=$q.routine.ChooseTwinFood($mind.Child.Fatigue)
                    }
                    Set-TwinMode 'fruit' 300
                }
                'leap'   { Start-TwinMove 'leap' }
                'stack'  { Start-TwinMove 'stack' }
                'watch'  { Set-TwinMode 'watch' 60 }
                'wander' { Set-TwinMode 'wander' (60 + $rnd.Next(60)); $tw.dir = if ($rnd.Next(2)) { 1 } else { -1 } }
                default  { Set-TwinMode 'idle' (80 + $rnd.Next(120)) }
            }
            $tw.hugged = $false
        }

        $age = $fr - $tw.modeAt
        switch ($tw.mode) {
            'idle'   { $eye = 0; $mouth = 0; $tw.syT = 1.0 + 0.03*[math]::Sin($fr/14) }
            'watch'  { $eye = 3; $mouth = 1; $tw.syT = 1.08 }
            'scare'  { $eye = 3; $mouth = 1; if ($ground -and $age -gt 12) { Set-TwinMode 'idle' 40 } }
            'wander' { $eye = 0; $mouth = 3; $blush = 0
                       if ($ground -and ($age % 28) -eq 2) { $tw.vh = 6.5*[math]::Sqrt([math]::Max($ou,.4)); $tw.vx = $tw.dir*(3*$ou + 1.2); $tw.syT = 1.3 } }
            'toward' { $eye = 0; $mouth = 3
                       if ($dist -lt $near*1.2) { Set-TwinMode 'idle' 30 }
                       elseif ($ground -and ($age % 26) -eq 2) { $tw.dir = $toward; $tw.vh = 7*[math]::Sqrt([math]::Max($ou,.4)); $tw.vx = $toward*(3.5*$ou + 1.5); $tw.syT = 1.32 } }
            'hug'    { $eye = 1; $mouth = 3; $blush = 1
                       if ($dist -gt $near) { $tw.x += $toward*[math]::Min(2.5*$ou+.5, $dist-$near) }
                       else { if (-not $tw.hugged) { $tw.hugged = $true; Twin-Say (Pick-TwinLine 'hug') 80; Main-React 'giggle' }
                              if ($age -eq 30) { Heart (($q.x+$tw.x)/2) ($floorY - 34*$S) }
                              $tw.syT = 0.9 + 0.06*[math]::Sin($age/3) } }
            'five'   { $eye = 1; $mouth = 3
                       if ($age -eq 8) { $tw.vh = 8.5*[math]::Sqrt([math]::Max($ou,.4)); $tw.syT = 1.35; Twin-Say (Pick-TwinLine 'five') 60; Main-React 'boing' }
                       if ($age -eq 26) { Poof (($q.x+$tw.x)/2) ($floorY - 32*$S) @('#FFD84A','#FFFFFF') 8 } }
            'bump'   { $eye = 8; $mouth = 11
                       if ($dist -gt $near*.8) { $tw.x += $toward*[math]::Min(3.5*$ou+1.2, $dist-$near*.8) }
                       elseif (-not $tw.hugged) { $tw.hugged = $true; $tw.vx = -$toward*4; $tw.vh = 5; $tw.syT = .6; Twin-Say (Pick-TwinLine 'bump') 70
                              $q.shake = 12; $q.wob = 1.0; Main-React 'giggle'; Ring (($q.x+$tw.x)/2) ($floorY - 14*$S) '#FFFFFF' 70 .5 } }
            'chat'   { $eye = 0; $mouth = 3; $tw.syT = 1.04
                       if ($q.quiet -or $q.dormindo -or $mind.Focus -or $mind.Concentrated) {
                           $tw.familyTalk=$null
                           if ($brain) { $brain.familyTalk=$null }
                           Set-TwinMode 'idle' 30
                           break
                       }
                       if ($age -eq 1 -and $brain.ready -and $mind.Child) {
                           $request=@{tipo='linhagem';acao='chat';geracao=($mind.Gen+1)}
                           if ($q.refuge -and $q.refuge.ConfirmedByTwin -ge 0) {
                               $request.canto=$q.refuge.ConfirmedByTwin
                           }
                           Send-Brain $request
                       }
                       if ($age -eq 5) {
                           $tw.familyTalk=$brain.familyTalk
                           $brain.familyTalk=$null
                           if ($null -ne $tw.familyTalk.canto -and $tw.familyTalk.canto -ne $q.refuge.ConfirmedByTwin) { $tw.familyTalk=$null }
                           if ($tw.familyTalk) { Twin-Say $tw.familyTalk.filho 110 }
                           else { Twin-Say (Pick-TwinLine 'chat') 110 }
                       }
                       if ($age -eq 75 -and (Main-Calm) -and -not $q.drag) {
                           if ($tw.familyTalk) { Say $tw.familyTalk.pai 110 1 }
                           else { Say (Pick-TwinLine 'reply') 110 }
                           $tw.familyTalk=$null; Main-React 'look'
                       } }
            'sulk'   { $eye = 2; $mouth = 7; $lookX = -$lookX; $tw.syT = 0.9
                       if ($age -eq 5) { Twin-Say (Pick-TwinLine 'sulk') 90 }
                       if ($age -eq 90 -and (Main-Calm) -and -not $q.drag) { Say (Pick-TwinLine 'sorry') 100; Main-React 'wave' }
                       if ($age -eq 120) { $eye = 3; Set-TwinMode 'toward' 90 } }
            'toyplay' { $eye = 1; $mouth = 3
                       if (-not $q.toy -or $age -gt 230) { Set-TwinMode 'idle' 40 }
                       else {   # quica ao lado da prensa, no ritmo do Slime grande
                           $tx = $q.toy.x + $tw.raceDir*60*$ou; $td = $tx - $tw.x
                           if ([math]::Abs($td) -gt 8*$S) { if ($ground -and ($age % 20) -eq 2) { $tw.dir = [math]::Sign($td); $tw.vh = 6*[math]::Sqrt([math]::Max($ou,.4)); $tw.vx = $tw.dir*(3.5*$ou + 1.5); $tw.syT = 1.3 } }
                           elseif ($q.toy.kind -eq 'press') { if (($age % 70) -eq 6) { $tw.syT = .38; Twin-Say (Pick-TwinLine 'press') 70 } elseif (($age % 70) -eq 18) { $tw.syT = 1.0; $tw.vh = 6*[math]::Sqrt([math]::Max($ou,.4)) } }
                           elseif ($ground -and ($age % 26) -eq 2) { $tw.vh = 9*[math]::Sqrt([math]::Max($ou,.4)); $tw.vx = 0.0; $tw.syT = 1.4; if (($age % 130) -lt 4) { Twin-Say (Pick-TwinLine 'cheer') 60 } } } }
            'tug'    { $eye = 8; $mouth = 11; $tw.dir = -$toward; $maxd = 120*$S
                       if (-not (Main-Calm) -or $q.drag) { if ($age -gt 3) { Set-TwinMode 'idle' 40 } }
                       elseif ($age -lt 25) { if ($dist -gt 50*$S) { $tw.x += $toward*[math]::Min(2.5*$ou+.5, $dist-50*$S) }; if ($age -eq 5) { Twin-Say (Pick-TwinLine 'tug') 70 } }
                       elseif ($dist -lt $maxd) { $tw.x -= $toward*(1.5*$ou+.4); $tw.syT = 0.9 }
                       else { $q.x = [FX]::Clamp($q.x - $toward*(0.8*$ou+.3), $floorMinX, $floorMaxX); $q.wob = .5; $tw.syT = 0.85 }
                       if ($age -gt 25 -and ($dist -ge $maxd*1.12 -or $age -gt 150)) {
                           $tw.vx = -$toward*6; $tw.vh = 6; $tw.syT = 1.3; Set-TwinMode 'fall' 99999; Twin-Say (Pick-TwinLine 'snap') 90
                           Ring (($q.x+$tw.x)/2) ($floorY - 14*$S) '#FFFFFF' 90 .5; $q.shake = 10; Main-React 'startle' } }
            'race'   { $eye = 1; $mouth = 3; $rd = $tw.raceDir
                       if ($age -eq 2) { Twin-Say 'Corrida até a parede. Valendo nada.' 80; if ((Main-Calm) -and -not $q.drag) { Set-State 'hop'; $q.dir = $rd } }
                       if ($age -gt 20 -and $age -lt 110 -and $ground -and ($age % 14) -eq 2) { $tw.dir = $rd; $tw.vh = 5.5*[math]::Sqrt([math]::Max($ou,.4)); $tw.vx = $rd*(5.5*$ou + 2); $tw.syT = 1.3 }
                       $tw.x = [FX]::Clamp($tw.x, $floorMinX, $floorMaxX)
                       if ($age -eq 125) {
                           $dt = if ($rd -lt 0) { $tw.x - $floorMinX } else { $floorMaxX - $tw.x }; $dm = if ($rd -lt 0) { $q.x - $floorMinX } else { $floorMaxX - $q.x }
                           if ($dt -le $dm) { Twin-Say (Pick-TwinLine 'win') 90; $tw.syT = 1.3; $tw.vh = 6 } else { Twin-Say (Pick-TwinLine 'lose') 90; $eye = 2; if (-not $q.drag) { Say 'Venci. De novo.' 90 1 } }
                           Set-TwinMode 'idle' 80 } }
            'tag'    { $hop = 5.5*[math]::Sqrt([math]::Max($ou,.4)); $eye = 1; $mouth = 3
                       if (-not $tw.hugged) {   # fase 1: persegue o Slime grande
                           if ($dist -lt $near*1.1) { $tw.hugged = $true; $tw.modeAt = $fr; Twin-Say (Pick-TwinLine 'tag') 80; Main-React 'startle'; $q.shake = 8 }
                           elseif ($ground -and ($age % 18) -eq 2) { $tw.dir = $toward; $tw.vh = $hop; $tw.vx = $toward*(4.5*$ou + 2); $tw.syT = 1.3 } }
                       else {                    # fase 2: foge
                           $away = -$toward; $eye = 3; $mouth = 3
                           if ($ground -and ($age % 16) -eq 2) { $tw.dir = $away; $tw.vh = $hop; $tw.vx = $away*(5*$ou + 2.2); $tw.syT = 1.3 }
                           if ($age -gt 100) { Twin-Say (Pick-TwinLine 'tired') 80; Set-TwinMode 'idle' 90 } } }
            'fruit'  { $eye = 0; $mouth = 3
                       if (-not $q.fruit -and -not $tw.hugged) { Set-TwinMode 'idle' 30 }
                       elseif (-not $tw.hugged) {
                           $fd = $q.fx - $tw.x; $fs = [math]::Sign($fd); if ($fs -eq 0) { $fs = 1 }
                           if ([math]::Abs($fd) -lt 16*$S -and $q.h -lt 5 -and $q.st -ne 'eat' -and -not $q.fdrag) {
                               $tw.hugged = $true; $tw.modeAt = $fr; $tw.share = ($rnd.Next(4) -ne 0)
                               if ($q.routine -and $mind.Child) { $q.routine.TwinBite($mind,[int]$q.fruitColor,[bool]$tw.share) }
                               if ($tw.share) { $q.twinBite = $true; Set-SlimeFruitBite 1 } else { $q.fruit = $false; $q.fdrag = $false }
                               Poof $q.fx $q.fy @('#FFD84A','#FFFFFF') 8
                           } elseif ($ground -and ($age % 22) -eq 2) { $tw.dir = $fs; $tw.vh = 6*[math]::Sqrt([math]::Max($ou,.4)); $tw.vx = $fs*(3.5*$ou + 1.6); $tw.syT = 1.3 } }
                       else { $eye = 1; $tw.syT = 0.92 + 0.07*[math]::Sin($age/2.5)
                              if ($age -eq 50) {
                                  if ($tw.share) { Twin-Say (Pick-TwinLine 'half') 100; if (-not $q.drag) { Say 'Pode comer o resto. Está na ordem.' 100 1 } }
                                  else { Twin-Say (Pick-TwinLine 'steal') 100; Mood (-3); if (-not $q.drag) { Say 'Aquela fruta era minha.' 100 2 } } }
                              if ($age -gt 100) { Set-TwinMode 'idle' 60 } } }
            'nap'    { $eye = 2; $mouth = -1; $tw.syT = 0.9 + 0.04*[math]::Sin($fr/18); $tw.dir = $toward
                       if ($fr % 150 -eq 0 -and $tw.bed -lt 0) { Twin-Say 'Zzz...' 60 } }
            'fall'   { $eye = 3; $mouth = 1 }
            'leap'   { $eye = 1; $mouth = 3; $blush = 1 }
            'stack'  { $eye = 0; $mouth = 3 }
            'perched' { $eye = 1; $mouth = 3; $blush = 1 }
        }
        if ($q.st -eq 'toy' -and $ground -and $tw.mode -in 'idle','wander','watch') { $eye = 1; $mouth = 3
            if (($fr % 45) -eq 0) { $tw.vh = 5*[math]::Sqrt([math]::Max($ou,.4)); $tw.syT = 1.3 }
            if (($fr % 240) -eq 7) { Twin-Say (Pick-TwinLine 'cheer') 70 } }
        if ($q.st -eq 'blend' -and $ground -and $tw.mode -in 'idle','wander','watch') { $eye = 3; $mouth = 1; if (($fr % 200) -eq 7) { Twin-Say (Pick-TwinLine 'blend') 70 } }
        # espelho: copia a pose do Slime grande quando ele acena, se espreguiça, ri, beija, boceja ou espirra
        if ($ground -and $tw.mode -eq 'idle' -and $q.st -in 'wave','stretch','giggle','kiss','yawn','sneeze','pet') { $mirror = $true }
        if ($q.st -eq 'dance' -and $ground -and $tw.mode -in 'idle','wander') { $eye = 1; $mouth = 3; $tw.syT = 0.9 + 0.14*[math]::Sin($fr/4.5) }
        if ($q.st -eq 'sneeze' -and $tw.mode -eq 'idle') { $eye = 3; $mouth = 1 }
    }

    # --- colisão: arremessar um contra o outro funde; esbarrão leve só rebate
    $mvx = $q.x - $tw.pmx; $mvh = $q.h - $tw.pmh; $tvx = $tw.x - $tw.ptx; $tvh = $tw.h - $tw.pth
    $tw.pmx = $q.x; $tw.pmh = $q.h; $tw.ptx = $tw.x; $tw.pth = $tw.h
    $rel = [math]::Sqrt([math]::Pow($mvx-$tvx,2) + [math]::Pow($mvh-$tvh,2))
    $touch = ([math]::Abs($q.x-$tw.x) -lt 20*$S) -and ([math]::Abs($q.h-$tw.h) -lt 22*$S)
    # pegar ou soltar qualquer um dos dois encerra a imunidade do esbarrão: um arremesso sempre conta
    $held = [bool]($tw.drag -or $q.drag)
    if ($held -ne $tw.held) { $tw.held = $held; $tw.cool = 0 }
    if ($tw.cool -gt 0) { $tw.cool-- }
    if ($touch -and $tw.cool -eq 0 -and $tw.mode -notin 'merge','perched','leap','stack' -and $q.st -notin 'blend','toy','wall','peel','ceil') {
        $kf = [math]::Max(.75,[math]::Min(1.5,$ou))
        if ($rel -ge 11*$kf -and ($q.st -in 'fall','drag' -or $tw.drag -or $tw.mode -eq 'fall')) { Finish-Join $true; return }
        elseif ($rel -ge 5*$kf -and $tw.mode -notin 'toward','tag','fruit','born','toyplay','race' -and ($q.h -gt 3 -or $tw.h -gt 3 -or $q.st -in 'fall','drag' -or $tw.drag)) {
            $tw.cool = 90; $push = if ($q.x -ge $tw.x) { -1 } else { 1 }
            $tw.vx = $push*[math]::Min(9,$rel*.8); $tw.vh = [math]::Max($tw.vh,5); $tw.syT = .6; $tw.sv = -.05
            if ($tw.drag) { $tw.drag = $false; $tw.held = [bool]$q.drag; Set-TwinMode 'fall' 99999 } elseif ($tw.mode -ne 'fall') { Set-TwinMode 'scare' 40 }
            $q.shake = 10; $q.wob = .9; Ring (($q.x+$tw.x)/2) ($floorY - 16*$S) '#FFFFFF' 80 .5
            Twin-Say (Pick-TwinLine 'ouch') 80; if (-not $q.drag) { Main-React 'startle' }
        }
    }
    # soltar o Slime grande (arrastado) em cima do gêmeo também junta, devagar
    if ($q.drag -and $touch) { $tw.overlap++ } elseif (-not $tw.drag) { $tw.overlap = 0 }
    if ($tw.overlap -gt 25 -and -not $tw.drag -and -not ($q.st -in 'blend','toy','wall','peel','ceil','portal','morph')) { Finish-Join; return }

    # --- mola (squash & stretch)
    if ($ground -and $tw.mode -notin 'idle','nap','hug','dance','watch') { if ($tw.syT -gt 1.1 -and $tw.h -le 0.01) { $tw.syT = 1.0 } }
    if (-not $ground -and -not $tw.drag) { $tw.syT = 1.0 + [math]::Min(.35,[math]::Abs($tw.vh)*.04) }
    $tw.sv = ($tw.sv + ($tw.syT - $tw.sy)*0.22)*0.82; $tw.sy = [FX]::Clamp($tw.sy + $tw.sv, 0.3, 1.7)
    if ($ground -and $tw.mode -in 'wander','toward','five','bump','scare') { $tw.syT += (1.0-$tw.syT)*.25 }
    $tw.lean += (([FX]::Clamp($tw.vx*.05, -.4, .4)) - $tw.lean)*.2

    # --- corda do cabo de guerra e fio de goo na divisão e na fusão
    $thick = 0.0; $age2 = $fr - $tw.modeAt; $dist2 = [math]::Abs($q.x - $tw.x)
    if ($tw.mode -eq 'tug') { $thick = (1.6 + 5*(1 - [math]::Min(1.0,$dist2/(120*$S))))*$ou + .8 }
    elseif ($tw.mode -eq 'born' -and $age2 -lt 26) { $thick = (1 - $age2/26)*7*$ou + .6 }
    elseif ($tw.mode -eq 'merge' -and $dist2 -lt 60*$S) { $thick = (1 - $dist2/(60*$S))*6*$ou + 1 }
    $r = $tw.rope
    if ($thick -gt 0.7 -and $dist2 -gt 8*$S -and -not $q.reducedMotion) {
        $r.Stroke = $splashBrush; $r.X1 = $q.x; $r.Y1 = $floorY - $q.h - 8*$S*$q.sy; $r.X2 = $tw.x; $r.Y2 = $floorY - $tw.h - 8*$S*$tw.sy
        $r.StrokeThickness = $thick; $r.Opacity = 0.9; $r.Visibility = 'Visible'
    } else { $r.Visibility = 'Collapsed' }

    # --- desenhar (mesmo visual do Slime grande)
    $b.cx = 32; $b.sx = ([FX]::Clamp(1/[math]::Sqrt($tw.sy), 0.68, 2.3)); $b.sy = $tw.sy; $b.lean = $tw.lean; $b.t = $fr; $b.wobPh = $fr*0.5
    $b.eye = $eye; $b.mouth = $mouth; $b.blush = $blush; $b.eyeDx = $lookX; $b.eyeDy = 0
    $b.form = $q.form; $b.hue = $q.hue; $b.cap = $blob.cap; $b.accessory = $blob.accessory; $b.wf = $blob.wf; $b.glasses = 0; $b.snack = 0; $b.bottle = 0
    if ($mirror) { $b.eye = $blob.eye; $b.mouth = $blob.mouth; $b.blush = $blob.blush; $b.armR = $blob.armR; $b.armRA = $blob.armRA; $b.armL = $blob.armL; $b.armLA = $blob.armLA }
    else { $b.armR = 0; $b.armL = 0 }
    if ($b.eye -eq 0 -and ($fr % 170) -lt 5) { $b.lid = 2 } else { $b.lid = 0 }
    $life.Show($b)
    [void]$b.Paint($tw.bmp)
    $by = $floorY - $tw.h
    [Windows.Controls.Canvas]::SetLeft($tw.image, $tw.x - 32*$S); [Windows.Controls.Canvas]::SetTop($tw.image, $by - 45*$S)
    $tw.image.Opacity = 1.0
    $tw.shade.Width = 24*$b.sx*$S*0.95*([FX]::Clamp(1 - $tw.h/360, 0.4, 1)); $tw.shade.Height = 2.1*$S
    $tw.shade.Opacity = 0.28*([FX]::Clamp(1 - $tw.h/240, 0.05, 1))
    [Windows.Controls.Canvas]::SetLeft($tw.shade, $tw.x - $tw.shade.Width/2); [Windows.Controls.Canvas]::SetTop($tw.shade, $floorY - 3)
    if ($fr -gt $tw.sayUntil) { $tw.say.Visibility = 'Collapsed' }
    else { [Windows.Controls.Canvas]::SetLeft($tw.say, ([FX]::Clamp($tw.x - $tw.say.ActualWidth/2, 0, [math]::Max(0.0,$sw-$tw.say.ActualWidth))))
           [Windows.Controls.Canvas]::SetTop($tw.say, [math]::Max(0.0, $by - 22*$tw.sy*$S - 12 - [math]::Max(22,$tw.say.ActualHeight))) }
}
