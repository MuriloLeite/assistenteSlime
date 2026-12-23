$slimeIntensities=@('Suave','Padrão','Caótico')
$gelResponse=@(.58,1.0,1.34)
$slimeToyNames=@{press='Prensa de gelatina'; pinball='Pinball de mesa'; trampoline='Cama elástica'}

function Get-GelCompression([double]$target) {
    $intensity=@(.65,1.0,1.12)[$q.gelIntensity]
    if ($q.reducedMotion) { $intensity*=.65 }
    [FX]::Clamp(1-(1-$target)*$intensity, .14, 1.0)
}

function New-GelEffects {
    $ribbon=[Windows.Shapes.Path]::new()
    $ribbon.IsHitTestVisible=$false
    $cv.Children.Insert(0,$ribbon)
    $surface=[Windows.Shapes.Path]::new(); $surface.IsHitTestVisible=$false
    $surfaceShine=[Windows.Shapes.Path]::new(); $surfaceShine.IsHitTestVisible=$false
    $surfaceShine.StrokeStartLineCap='Round'; $surfaceShine.StrokeEndLineCap='Round'
    $cv.Children.Insert(0,$surface); $cv.Children.Insert(1,$surfaceShine)
    $deform=[Windows.Media.MatrixTransform]::new()
    $tg.Children.Insert(1,$deform)
    @{
        transform=$deform; a=1.0; b=0.0; d=1.0; vx=0.0; vy=0.0
        faceX=0.0; faceY=0.0; flash=0; facePhase=0; lastImpulse=-100; lastCry=-100; lastVoice=''
        strain=0.0; pokes=0; pokeAt=-100; ribbon=$ribbon; trail=[Collections.Generic.List[Windows.Point]]::new()
        marks=[Collections.ArrayList]::new(); splash=$null; surface=$surface; surfaceShine=$surfaceShine
    }
}

function Reset-GelEffects {
    foreach ($mark in $gel.marks) { $cv.Children.Remove($mark.root) }
    $gel.marks.Clear()
    $gel.trail.Clear(); $gel.ribbon.Data=$null
    $gel.splash=$null; $gel.surface.Data=$null; $gel.surfaceShine.Data=$null
    $gel.a=1; $gel.b=0; $gel.d=1; $gel.vx=0; $gel.vy=0; $gel.faceX=0; $gel.faceY=0
    $gel.flash=0; $gel.strain=0; $gel.pokes=0; $gel.lastImpulse=-100; $gel.lastCry=-100; $gel.lastVoice=''
    $gel.transform.Matrix=[Windows.Media.Matrix]::Identity
}

function Start-GelSurface([string]$kind,[double]$x,[double]$y,[int]$force,[double]$tangent,[double]$size=1) {
    $gel.splash=@{
        kind=$kind; x=$x; y=$y; force=$force; tangent=$tangent
        frame=$q.fr; fill=$splashBrush.Clone(); light=$splashLight.Clone(); edge=$splashEdge.Clone()
        life=@(13,34,65)[$force]; size=$size
    }
}

function Update-GelSurface {
    $splash=$gel.splash
    if (-not $splash) { return }
    if ($q.st -eq 'toy' -and $q.toy.kind -eq 'trampoline' -and $splash.kind -eq 'floor') {
        $splash.y=$floorY-($ou*(58-$q.toy.move.Y))
    }
    $age=$q.fr-$splash.frame
    if ($age -ge $splash.life) {
        $gel.splash=$null; $gel.surface.Data=$null; $gel.surfaceShine.Data=$null
        return
    }
    $strength=$splash.force
    $spread=[FX]::Clamp($age/$(if ($q.reducedMotion) {4} else {7}), 0, 1)
    $spread=1-[math]::Pow(1-$spread,3)
    $retract=[FX]::Clamp(($age-$(if ($strength -eq 2) {13} else {5}))/[math]::Max(1,$splash.life-13), 0, 1)
    $taper=1-.67*$retract*$retract
    $gain=$gelResponse[$q.gelIntensity]
    if ($q.reducedMotion) { $gain*=.70 }
    $half=(11+(11+8*$strength)*$spread)*$S*$gain*$taper*$splash.size
    $height=(2.0+(2.4+$strength*1.4)*$spread)*$S
    $height*=(1-.50*$retract)*[math]::Sqrt($splash.size)
    $slide=[FX]::Clamp($splash.tangent*.55*$spread, -18*$S, 18*$S)
    if ($splash.kind -eq 'floor' -and $q.st -in 'land','splat') { $slide+=($q.x-$splash.x)*.5 }
    $left=$slide-$half; $right=$slide+$half
    $span=$right-$left
    $wave=if ($q.reducedMotion) {0} else {[math]::Sin($age*.51)*(1-$retract)*.28}
    $geometry=[Windows.Media.StreamGeometry]::new(); $pen=$geometry.Open()
    $pen.BeginFigure([Windows.Point]::new($left,0),$true,$true)
    for ($i=0; $i -lt 5; $i++) {
        $a=$left+$span*$i/5; $b=$a+$span/5
        $crest=($height*(.4+.6*[math]::Sin([math]::PI*($i+.5)/5)))*(1+$wave*$(if ($i%2) {1} else {-1}))
        $valley=if ($i -eq 4) {0.0} else {$height*.22}
        $pen.BezierTo([Windows.Point]::new($a+$span*.055,-$crest),[Windows.Point]::new($b-$span*.055,-$crest*1.12),[Windows.Point]::new($b,-$valley),$true,$false)
    }
    $pen.Close()
    $highlight=[Windows.Media.StreamGeometry]::new(); $pen=$highlight.Open()
    $pen.BeginFigure([Windows.Point]::new($slide-$half*.68,-$height*.30),$false,$false)
    $pen.BezierTo([Windows.Point]::new($slide-$half*.38,-$height*.85),[Windows.Point]::new($slide-$half*.16,-$height*.18),[Windows.Point]::new($slide+$half*.08,-$height*.58),$true,$false)
    $pen.BeginFigure([Windows.Point]::new($slide+$half*.27,-$height*.48),$false,$false)
    $pen.QuadraticBezierTo([Windows.Point]::new($slide+$half*.57,-$height*.70),[Windows.Point]::new($slide+$half*.77,-$height*.34),$true,$false)
    $pen.Close()
    $angle=switch ($splash.kind) {'left' {90} 'right' {-90} 'ceil' {180} default {0}}
    $transform=[Windows.Media.TransformGroup]::new()
    [void]$transform.Children.Add([Windows.Media.RotateTransform]::new($angle))
    [void]$transform.Children.Add([Windows.Media.TranslateTransform]::new($splash.x,$splash.y))
    $geometry.Transform=$transform; $highlight.Transform=$transform
    $geometry.Freeze(); $highlight.Freeze()
    $gel.surface.Data=$geometry; $gel.surface.Fill=$splash.fill; $gel.surface.Stroke=$splash.edge
    $gel.surface.StrokeThickness=[math]::Max(1,$S*.50)
    $gel.surface.Opacity=.82*(1-.78*$retract)
    $gel.surfaceShine.Data=$highlight; $gel.surfaceShine.Stroke=$splash.light; $gel.surfaceShine.StrokeThickness=[math]::Max(1,.8*$S)
    $gel.surfaceShine.Opacity=.90*(1-$retract)
}

function Add-GelMark($root,$transform,$shine,[int]$force,[bool]$floor) {
    if ($gel.marks.Count -ge 3) {
        $cv.Children.Remove($gel.marks[0].root)
        $gel.marks.RemoveAt(0)
    }
    $index=if ($q.st -eq 'toy') {$cv.Children.IndexOf($img)} else {0}
    $cv.Children.Insert($index,$root)
    [void]$gel.marks.Add(@{root=$root; transform=$transform; shine=$shine; age=0; life=88+51*$force; floor=$floor; force=$force})
}

function Update-GelDeformation {
    $vx=0.0; $vy=0.0
    if ($q.st -in 'drag','fall','toy' -or ($q.st -in 'hop','boing','startle','excited' -and $q.sub -eq 1)) {
        $vx=$q.vx; $vy=-$q.vh
    }
    $gel.vx+=($vx-$gel.vx)*.32; $gel.vy+=($vy-$gel.vy)*.32
    $speed=[math]::Sqrt($gel.vx*$gel.vx+$gel.vy*$gel.vy)
    $mx=1.0; $my=1.0; $cross=0.0
    if ($speed -gt 1.1 -and -not $q.reducedMotion) {
        $dx=$gel.vx/$speed; $dy=$gel.vy/$speed
        $push=1+([FX]::Clamp(($speed-1.1)*.018*$gelResponse[$q.gelIntensity], 0, .53))
        $squeeze=1/[math]::Sqrt($push); $delta=$push-$squeeze
        $mx=$squeeze+$delta*$dx*$dx; $my=$squeeze+$delta*$dy*$dy; $cross=$delta*$dx*$dy
    }
    $gel.a+=($mx-$gel.a)*.39; $gel.b+=($cross-$gel.b)*.39; $gel.d+=($my-$gel.d)*.39
    $gel.faceX+=(([FX]::Clamp(-$vx*.09, -2, 2))-$gel.faceX)*.19
    $gel.faceY+=(([FX]::Clamp(-$vy*.07, -1.5, 1.5))-$gel.faceY)*.24
    $toyContact=$q.st -eq 'toy' -and ($q.toy.reverse -gt 0 -or $q.toy.kind -eq 'press')
    if ($q.st -in 'wall','ceil','peel','blend','splat','land','portal','morph' -or $toyContact -or $q.reducedMotion) {
        if (-not $gel.transform.Matrix.IsIdentity) { $gel.transform.Matrix=[Windows.Media.Matrix]::Identity }
        return
    }
    if ([math]::Abs($gel.a-1)+[math]::Abs($gel.d-1)+[math]::Abs($gel.b) -lt .008) {
        if (-not $gel.transform.Matrix.IsIdentity) { $gel.transform.Matrix=[Windows.Media.Matrix]::Identity }
        return
    }
    $pivotX=$q.cxs*$S; $pivotY=41*$S
    if ($q.drag -and $q.st -eq 'drag') {
        $pivotX+=[FX]::Clamp($q.dox, -14*$S, 14*$S)
        $pivotY=[FX]::Clamp(45*$S+$q.doy, 15*$S, 44*$S)
    }
    $gel.transform.Matrix=[Windows.Media.Matrix]::new(
        $gel.a,$gel.b,$gel.b,$gel.d,$pivotX*(1-$gel.a)-$pivotY*$gel.b,$pivotY*(1-$gel.d)-$pivotX*$gel.b)
}

function Invoke-GelDistress([int]$force, [string]$place) {
    if ($q.fr-$gel.lastImpulse -gt 70) { $gel.strain=0 }
    $gel.strain=[FX]::Clamp($gel.strain+$force*.22*$gelResponse[$q.gelIntensity], 0, 1)
    $gel.lastImpulse=$q.fr
    $gel.flash=@(10,17,23)[$force]
    $gel.facePhase=($gel.facePhase+1)%3
    $voice=if ($force -eq 2 -or $gel.strain -gt .46) { 'cry' } elseif ($force -eq 1) { 'grunt' } else { 'tap' }
    $toyImpact=$place -in 'press','pinball','trampoline'
    $minimumGap=if ($toyImpact) {5} elseif ($voice -eq 'cry' -and $gel.lastVoice -ne 'cry') {7} else {15}
    if ($q.fr-$gel.lastCry -lt $minimumGap) { return }
    $gel.lastCry=$q.fr
    $gel.lastVoice=$voice
    Play-GelVoice $voice $toyImpact
    if ($force -eq 2 -or $gel.strain -gt .53) {
        $phrases=switch ($place) {
            'press' { 'Isso aperta.'; 'Já deu de apertar.' }
            'pinball' { 'De novo não.'; 'Eu não fui feito para isso.' }
            'trampoline' { 'Subir é fácil. O resto, nem tanto.'; 'Mais uma vez? Sério?' }
            'shake' { 'Tudo girando. Obrigado por nada.'; 'Me põe no chão.' }
            'poke' { 'Eu vi esse dedo.'; 'Você tem um hobby, pelo menos?'; 'Para.' }
            default { 'Doeu.'; 'Isso foi desnecessário.'; 'Anotei. Vou lembrar.' }
        }
        Say $phrases[$gel.facePhase%$phrases.Count] 55 2
    }
}

function Play-GelVoice([string]$voice,[bool]$impact=$false) {
    if ($q.soundVolume -le 0 -or $q.quiet -or $q.st -eq 'blend') { return }
    $pitch=switch ($voice) { 'cry' {485} 'grunt' {300} default {360} }
    $duration=switch ($voice) { 'cry' {.34} 'grunt' {.22} default {.12} }
    $audio=[BlenderAudio]::Reaction($pitch+$rnd.Next(-65,66),$duration,$q.soundVolume,$voice -eq 'cry',$impact)
    if ($q.soundPlayer) { $q.soundPlayer.Stop(); $q.soundPlayer.Dispose() }
    if ($q.soundStream) { $q.soundStream.Dispose() }
    $q.lastSound=[DateTime]::Now
    $q.soundStream=[IO.MemoryStream]::new($audio)
    $q.soundPlayer=[Media.SoundPlayer]::new($q.soundStream)
    $q.soundPlayer.Play()
}

function Update-GelRibbon {
    if ($q.reducedMotion -or $q.pomo -eq 'work') {
        if ($gel.trail.Count) { $gel.trail.Clear(); $gel.ribbon.Data=$null }
        return
    }
    $threshold=if ($q.st -eq 'toy') {25} else {119}
    $flying=$q.st -in 'fall','toy' -and ($q.vx*$q.vx+$q.vh*$q.vh) -gt $threshold -and $q.h -gt 15
    if (-not $flying -and -not $gel.trail.Count) { return }
    if ($gel.trail.Count -gt 0 -and $q.fr%2 -eq 1) { return }
    if ($flying) {
        # Seed the ribbon immediately, including throws too short for two sampled frames.
        if ($gel.trail.Count -eq 0) {
            $gel.trail.Add([Windows.Point]::new(([FX]::Clamp($q.x-$q.vx, 0, $sw)),([FX]::Clamp($gy0-$q.h+$q.vh-8*$S, 0, $gy0))))
        }
        $gel.trail.Add([Windows.Point]::new(([FX]::Clamp($q.x, 0, $sw)),([FX]::Clamp($gy0-$q.h-8*$S, 0, $gy0))))
        if ($gel.trail.Count -gt 11) { $gel.trail.RemoveAt(0) }
    } else { $gel.trail.RemoveAt(0) }
    if ($gel.trail.Count -lt 2) { $gel.ribbon.Data=$null; return }
    $shape=[Windows.Media.StreamGeometry]::new()
    $pen=$shape.Open()
    $outline=[Collections.Generic.List[Windows.Point]]::new()
    for ($pass=0; $pass -lt 2; $pass++) {
        for ($i=0; $i -lt $gel.trail.Count; $i++) {
            $j=if ($pass -eq 0) {$i} else {$gel.trail.Count-1-$i}
            $p=$gel.trail[$j]
            $previous=$gel.trail[[math]::Max(0.0,$j-1)]
            $next=$gel.trail[[math]::Min($gel.trail.Count-1,$j+1)]
            $dx=$next.X-$previous.X; $dy=$next.Y-$previous.Y
            $length=[math]::Max(1,[math]::Sqrt($dx*$dx+$dy*$dy))
            $width=(.28+5*[math]::Pow($j/($gel.trail.Count-1),1.5))*$S*$gelResponse[$q.gelIntensity]*(1-2*$pass)
            $v=[Windows.Point]::new(([FX]::Clamp($p.X-$dy*$width/$length, 0, $sw)),([FX]::Clamp($p.Y+$dx*$width/$length, 0, $gy0)))
            $outline.Add($v)
        }
    }
    Add-GelSmoothContour $pen $outline
    $pen.Close(); $shape.Freeze()
    $gel.ribbon.Fill=$splashBrush; $gel.ribbon.Stroke=$splashLight
    $gel.ribbon.StrokeThickness=.65*$S; $gel.ribbon.Opacity=.34
    $gel.ribbon.Data=$shape
}

function Add-GelSmoothContour($pen,$points) {
    $first=$points[0]; $last=$points[$points.Count-1]
    $pen.BeginFigure([Windows.Point]::new(($first.X+$last.X)*.5,($first.Y+$last.Y)*.5),$true,$true)
    for ($i=0; $i -lt $points.Count; $i++) {
        $p=$points[$i]; $next=$points[($i+1)%$points.Count]
        $pen.QuadraticBezierTo($p,[Windows.Point]::new(($p.X+$next.X)*.5,($p.Y+$next.Y)*.5),$true,$false)
    }
}

function Add-GelContact([double]$x,[double]$y,[int]$force,[double]$tangent,[string]$surface,[double]$size=1) {
    if ($q.pomo -eq 'work') { return }
    $layer=[Windows.Controls.Canvas]::new()
    $layer.IsHitTestVisible=$false
    $angle=switch ($surface) {'left' {90} 'right' {-90} 'ceil' {180} default {0}}
    $drift=[FX]::Clamp($tangent*.64, -12*$S, 12*$S)
    $width=(10+9*$force)*$S*$gelResponse[$q.gelIntensity]*$size
    $depth=(3+2.5*$force)*$S*[math]::Sqrt($size)
    $root=[Windows.Controls.Canvas]::new(); $root.IsHitTestVisible=$false
    [Windows.Controls.Canvas]::SetLeft($root,([FX]::Clamp($x, 0, $sw))); [Windows.Controls.Canvas]::SetTop($root,([FX]::Clamp($y, 0, $gy0)))
    $transform=[Windows.Media.ScaleTransform]::new(1,1)
    $layer.RenderTransform=$transform
    $root.RenderTransform=[Windows.Media.RotateTransform]::new($angle)
    [void]$root.Children.Add($layer)
    $paint=[Windows.Shapes.Path]::new()
    $paint.Fill=$splashBrush.Clone(); $paint.Stroke=$splashEdge.Clone(); $paint.StrokeThickness=1
    $shape=[Windows.Media.StreamGeometry]::new()
    $pen=$shape.Open()
    $pen.BeginFigure([Windows.Point]::new($drift-$width,0),$true,$true)
    $pen.BezierTo([Windows.Point]::new($drift-$width,-$depth*.6),[Windows.Point]::new($drift-$width*.81,-$depth),[Windows.Point]::new($drift-$width*.58,-$depth*.72),$true,$false)
    $pen.BezierTo([Windows.Point]::new($drift-$width*.29,-$depth*.22),[Windows.Point]::new($drift-$width*.16,-$depth*1.3),[Windows.Point]::new($drift+$width*.22,-$depth*.82),$true,$false)
    $pen.BezierTo([Windows.Point]::new($drift+$width*.52,-$depth*.27),[Windows.Point]::new($drift+$width*.87,-$depth*.91),[Windows.Point]::new($drift+$width,0),$true,$false)
    $pen.Close(); $shape.Freeze(); $paint.Data=$shape
    $shine=[Windows.Shapes.Path]::new(); $shine.Stroke=$splashLight.Clone(); $shine.StrokeThickness=[math]::Max(1,$S*.62)
    $shine.StrokeStartLineCap='Round'; $shine.StrokeEndLineCap='Round'
    $shine.Data=[Windows.Media.LineGeometry]::new([Windows.Point]::new($drift-$width*.43,-$depth*.51),[Windows.Point]::new($drift+$width*.12,-$depth*.63))
    [void]$layer.Children.Add($paint); [void]$layer.Children.Add($shine)
    $satellites=if ($q.reducedMotion) {0} else {1+$force}
    for ($i=0; $i -lt $satellites; $i++) {
        $dot=[Windows.Shapes.Ellipse]::new(); $dot.Width=(2+$i%2)*$S; $dot.Height=$S*(1.4+$i%2)
        $dot.Fill=$paint.Fill
        [Windows.Controls.Canvas]::SetLeft($dot,$drift+(1-2*($i%2))*$width*(.75+$i*.15))
        [Windows.Controls.Canvas]::SetTop($dot,(-$depth*(.43+$i*.19)))
        [void]$layer.Children.Add($dot)
    }
    Add-GelMark $root $transform $shine $force ($surface -eq 'floor')
}

function Archive-GelWallTrail {
    if (-not $q.wallImpact -or -not $wallTrail.Data) { return }
    $root=[Windows.Controls.Canvas]::new(); $root.IsHitTestVisible=$false
    $paint=[Windows.Shapes.Path]::new(); $paint.Data=$wallTrail.Data; $paint.Fill=$wallTrail.Fill
    $shine=[Windows.Shapes.Path]::new(); $shine.Data=$wallShine.Data; $shine.Stroke=$wallShine.Stroke
    $shine.StrokeThickness=$wallShine.StrokeThickness
    [void]$root.Children.Add($paint); [void]$root.Children.Add($shine)
    Add-GelMark $root $null $shine $q.wallImpact.strength $false
}

function Update-GelContacts {
    for ($i=$gel.marks.Count-1; $i -ge 0; $i--) {
        $mark=$gel.marks[$i]; $mark.age++
        if ($mark.age -ge $mark.life) { $cv.Children.Remove($mark.root); $gel.marks.RemoveAt($i); continue }
        $mark.shine.Opacity=1-([FX]::Clamp($mark.age/46, 0, 1))
        $mark.root.Opacity=.72*(1-[math]::Pow($mark.age/$mark.life,1.65))
        if ($mark.floor -and -not $q.reducedMotion) {
            $mark.transform.ScaleX=1-.42*([FX]::Clamp(($mark.age-10)/36, 0, 1))
            $mark.transform.ScaleY=1-.25*([FX]::Clamp(($mark.age-10)/36, 0, 1))
        }
    }
}

function New-SlimeToy([string]$kind) {
    $back=[Windows.Controls.Canvas]::new(); $front=[Windows.Controls.Canvas]::new()
    foreach ($layer in $back,$front) { $layer.Width=264; $layer.Height=196; $layer.IsHitTestVisible=$false }
    $paint=@{
        press=@('#542B59','#DC8B9E','#EAF7FB')
        pinball=@('#25274C','#F0B57C','#FFD778')
        trampoline=@('#384268','#A784D1','#E4C0FF')
    }[$kind]
    $null=Add-BlenderShape $back 'M 12,170 L 252,170 L 257,186 L 7,186 Z' $paint[0] '#181528' 2
    $null=Add-BlenderShape $back 'M 18,177 L 246,177' 'Transparent' $paint[1] 2
    $motion=[Windows.Media.TranslateTransform]::new()
    $bumperLeft=$null; $bumperRight=$null; $mat=$null
    switch ($kind) {
        'press' {
            $null=Add-BlenderShape $back 'M 46,160 L 46,45 Q 46,37 54,37 L 210,37 Q 218,37 218,45 L 218,160 L 207,160 L 207,48 L 57,48 L 57,160 Z' $paint[0] $paint[1] 2
            $null=Add-BlenderShape $back 'M 113,26 L 151,26 L 151,49 L 113,49 Z' '#967C98' '#34233D' 2
            $plate=Add-BlenderShape $front 'M 63,53 L 201,53 L 205,58 L 201,70 L 63,70 L 59,58 Z M 67,58 L 196,58' '#9ABDEEF2' $paint[2] 2
            $plate.RenderTransform=$motion
            $plateLabel=New-SlimeLabel 'SEGURE' 8 '#34233D' $true
            $plateLabel.Width=55; $plateLabel.TextAlignment='Center'; $plateLabel.RenderTransform=$motion
            [Windows.Controls.Canvas]::SetLeft($plateLabel,104); [Windows.Controls.Canvas]::SetTop($plateLabel,56)
            [void]$front.Children.Add($plateLabel)
            $null=Add-BlenderShape $front 'M 114,41 L 125,33 L 139,33 L 149,41 L 139,50 L 125,50 Z' '#DCA4B4' '#39243D' 1.5
        }
        'pinball' {
            $null=Add-BlenderShape $back 'M 30,152 L 33,32 Q 34,24 46,24 L 218,24 Q 230,24 231,32 L 234,152 L 218,170 L 46,170 Z' '#BA242744' '#957BC0' 2
            $null=Add-BlenderShape $back 'M 49,43 L 214,43 L 217,143 L 202,155 L 62,155 L 47,143 Z' 'Transparent' '#7C719F' 1.5
            $left=Add-BlenderShape $front 'M 28,75 Q 46,62 64,76 Q 72,87 64,102 Q 46,115 28,102 Z' $paint[1] '#57324D' 2
            $right=Add-BlenderShape $front 'M 236,75 Q 218,62 200,76 Q 192,87 200,102 Q 218,115 236,102 Z' $paint[1] '#57324D' 2
            $bumperLeft=[Windows.Media.ScaleTransform]::new(1,1,28,88)
            $bumperRight=[Windows.Media.ScaleTransform]::new(1,1,236,88)
            $left.RenderTransform=$bumperLeft; $right.RenderTransform=$bumperRight
            $leftShine=Add-BlenderShape $front 'M 35,78 L 55,76' 'Transparent' '#FFF2BC' 2
            $rightShine=Add-BlenderShape $front 'M 210,76 L 228,78' 'Transparent' '#FFF2BC' 2
            $leftShine.RenderTransform=$bumperLeft; $rightShine.RenderTransform=$bumperRight
        }
        'trampoline' {
            $null=Add-BlenderShape $back 'M 37,146 L 55,169 L 69,169 L 58,148 M 207,147 L 195,168 L 210,168 L 226,143' $paint[1] $paint[0] 2
            $mat=Add-BlenderShape $front 'M 35,140 Q 132,128 229,140 L 224,152 Q 132,164 40,152 Z M 45,144 Q 132,139 219,144' $paint[0] $paint[2] 2
        }
    }
    $label=New-SlimeLabel $slimeToyNames[$kind] 12 '#FFF2FD' $true
    [Windows.Controls.Canvas]::SetLeft($label,15); [Windows.Controls.Canvas]::SetTop($label,176); [void]$front.Children.Add($label)
    $control=New-SlimeLabel 'Guardar' 12 '#FFF3FC' $true
    $control.TextAlignment='Center'; $control.Width=65; $control.Margin=[Windows.Thickness]::new(0,5,0,0)
    $button=New-SlimeCard $control '#83456C'
    $button.Padding=[Windows.Thickness]::new(0); $button.Height=30
    [Windows.Controls.Canvas]::SetLeft($button,190); [Windows.Controls.Canvas]::SetTop($button,164); [void]$front.Children.Add($button)
    @{kind=$kind; back=$back; front=$front; move=$motion; mat=$mat; button=$control; tint=$paint[2]; active=$false; pressure=0.0; hits=0; reverse=0.0; releasing=$false; bumperLeft=$bumperLeft; bumperRight=$bumperRight}
}

function Set-ToyMat([double]$dip) {
    $toy=$q.toy
    if (-not $toy.mat -or $toy.move.Y -eq $dip) { return }
    $toy.move.Y=$dip
    $top=(128+2*$dip).ToString('0.00',[Globalization.CultureInfo]::InvariantCulture)
    $bottom=(164+2*$dip).ToString('0.00',[Globalization.CultureInfo]::InvariantCulture)
    $shine=(139+2*$dip).ToString('0.00',[Globalization.CultureInfo]::InvariantCulture)
    $toy.mat.Data=[Windows.Media.Geometry]::Parse("M 35,140 Q 132,$top 229,140 L 224,152 Q 132,$bottom 40,152 Z M 45,144 Q 132,$shine 219,144")
}

function Update-ToyBodyContact {
    $toy=$q.toy
    if ($toy.phase -ne 'play') { return }
    if ($toy.kind -eq 'press') {
        $q.sxv=[math]::Min($q.sxv,150*$ou/(24*$S))
        $contact=(100*$ou-19*$q.sy*$S)/$ou
        $toy.move.Y=[math]::Max(0.0,$contact*[math]::Min(1.0,$toy.pressure*4))
    } elseif ($toy.kind -eq 'pinball' -and $toy.reverse -gt 0) {
        $bumper=if ($toy.direction -lt 0) {$toy.bumperLeft} else {$toy.bumperRight}
        $edge=(104-42*$bumper.ScaleX)*$ou
        $q.x=$toy.x+$toy.direction*($edge-11.5*$q.sxv*$S)
        $q.h=108*$ou-9.5*$S*$q.sy
    }
}

function Invoke-SlimeToyImpact([int]$force,[double]$x,[double]$y,[string]$surface,[double]$tangent,[double]$size) {
    $force=[int]([FX]::Clamp($force+$(if ($q.gelIntensity -eq 2) {1} elseif ($q.gelIntensity -eq 0) {-1} else {0}), 0, 2))
    Start-GelSurface $surface $x $y $force $tangent $size
    Add-GelContact $x $y $force $tangent $surface ($size*.85)
    if (-not $q.reducedMotion) {
        $drift=switch ($surface) {'left' {5} 'right' {-5} default {$tangent*.25}}
        Droplets (4+4*$force) $x $y ($splashBrush.Clone()) $false ($surface -ne 'floor') $drift
    }
    Invoke-GelDistress $force $q.toy.kind
}

function Move-SlimeToy {
    if (-not $q.toy) { return }
    $q.toy.x=[FX]::Clamp($sw*.42, 132*$ou, $sw-132*$ou)
    foreach ($layer in $q.toy.back,$q.toy.front) {
        [Windows.Controls.Canvas]::SetLeft($layer,($q.toy.x-132))
        [Windows.Controls.Canvas]::SetTop($layer,($floorY-196))
        $layer.RenderTransform=[Windows.Media.ScaleTransform]::new($ou,$ou,132,196)
    }
}

function Close-SlimeToy {
    if (-not $q.toy) { return }
    if ($q.st -eq 'toy') { Set-State 'plop'; $q.h=0; $q.vh=0; $q.vx=0 }
    $cv.Children.Remove($q.toy.back); $cv.Children.Remove($q.toy.front)
    foreach ($effect in $gel.ribbon,$gel.surface,$gel.surfaceShine) {
        $cv.Children.Remove($effect); $cv.Children.Insert(0,$effect)
    }
    $q.toy=$null
}

function Toggle-SlimeToy([string]$kind) {
    $same=$q.toy -and $q.toy.kind -eq $kind
    Close-SlimeToy
    if ($same) { return }
    Hide-Blender
    $q.toy=New-SlimeToy $kind
    Move-SlimeToy
    $cv.Children.Insert($cv.Children.IndexOf($img),$q.toy.back)
    foreach ($effect in $gel.ribbon,$gel.surface,$gel.surfaceShine) {
        $cv.Children.Remove($effect); $cv.Children.Insert($cv.Children.IndexOf($img),$effect)
    }
    $cv.Children.Insert($cv.Children.IndexOf($img)+1,$q.toy.front)
    Say ('Arraste o Slime até '+$slimeToyNames[$kind].ToLowerInvariant()+'. Por conta e risco.') 160
}

function Test-SlimeToyControl([double]$mx,[double]$my) {
    if (-not $q.toy) { return '' }
    $x=$mx-$q.toy.x; $y=$floorY-$my
    if ($x -ge 58*$ou -and $x -le 124*$ou -and $y -ge 2*$ou -and $y -le 32*$ou) { return 'stop' }
    if ($q.toy.active -and $q.toy.kind -eq 'press' -and [math]::Abs($x) -le 71*$ou -and $y -ge 58*$ou -and $y -le 177*$ou) { return 'press' }
    ''
}

function Start-SlimeToy {
    if (-not $q.toy -or $q.toy.active) { return }
    $toy=$q.toy
    $q.drag=$false
    $toy.active=$true; $toy.pressure=0; $toy.hits=0; $toy.reverse=0; $toy.releasing=$false
    $toy.entryX=$q.x; $toy.entryH=$q.h
    $toy.phase='entry'; $toy.phaseAt=0.0; $toy.lastTime=0.0
    $toy.goalH=switch ($toy.kind) {'press' {26*$ou} 'pinball' {108*$ou-9.5*$S} default {[math]::Max(58*$ou,$q.h)}}
    $toy.elapsed=[Diagnostics.Stopwatch]::StartNew()
    $toy.button.Text='Soltar'
    $q.vx=0; $q.vh=0
    switch ($toy.kind) {
        'press' { Say 'Segure a placa para apertar. Se tiver coragem.' 105 1 }
        'pinball' { Say 'Amortecedores. Excelente ideia.' 90 1 }
        'trampoline' { Say 'Vou cair de barriga. Previsível.' 90 1 }
    }
    Set-State 'toy'
}

function Test-SlimeToyDrop([double]$x,[double]$y) {
    $q.toy -and -not $q.toy.active -and [math]::Abs($x-$q.toy.x) -le 94*$ou -and ($floorY-$y) -ge 37*$ou -and ($floorY-$y) -le 175*$ou
}

function Test-SlimeToyLanding([double]$before,[double]$after,[double]$x) {
    if (-not $q.toy -or $q.toy.active -or [math]::Abs($x-$q.toy.x) -gt 91*$ou) { return $false }
    $rim=switch ($q.toy.kind) { 'press' {148*$ou} 'pinball' {173*$ou} default {57*$ou} }
    $before -ge $rim -and $after -lt $rim
}

function Reset-SlimeToyRound {
    if (-not $q.toy) { return }
    $q.toy.active=$false; $q.toy.pressing=$false
    Set-ToyMat 0
    $q.toy.move.Y=0
    if ($q.toy.bumperLeft) { $q.toy.bumperLeft.ScaleX=1; $q.toy.bumperRight.ScaleX=1 }
    $q.toy.button.Text='Guardar'
}

function Complete-SlimeToy {
    $toy=$q.toy
    if (-not $toy -or -not $toy.active -or $toy.phase -eq 'exit') { return }
    $toy.phase='exit'; $toy.phaseAt=$toy.elapsed.Elapsed.TotalSeconds
    $toy.exitX=$q.x; $toy.exitH=$q.h; $toy.exitSy=$q.sy
    $toy.exitTo=[FX]::Clamp($toy.x+155*$ou, $floorMinX, $floorMaxX)
    $toy.button.Text='Soltando'
    $toy.pressing=$false
}

function Update-SlimeToy([bool]$down) {
    $toy=$q.toy
    $time=$toy.elapsed.Elapsed.TotalSeconds
    $age=$time-$toy.phaseAt
    $dt=[FX]::Clamp($time-$toy.lastTime, 0, .068)
    $toy.lastTime=$time
    $pose=@{stretch=1.0; width=1.0; eye=3; mouth=10; brow=1; arm=.45; gel=0.0; flow=0.0; tilt=0.0; armAngle=1.23; volume=.0}
    if ($toy.phase -eq 'entry') {
        $u=[FX]::Clamp($age/.34, 0, 1)
        $ease=$u*$u*(3-2*$u)
        $q.x=$toy.entryX+($toy.x-$toy.entryX)*$ease
        $q.h=$toy.entryH+($toy.goalH-$toy.entryH)*$ease
        $pose.stretch=1+.23*[math]::Sin([math]::PI*$u); $pose.arm=.91; $pose.gel=.23
        if ($u -ge 1) {
            $toy.phase='play'; $toy.phaseAt=$time
            $toy.travelFrom=$toy.x
            $toy.direction=1; $toy.flightFromH=$q.h
            $toy.flightHeight=0; $toy.flightTime=.46
            if ($toy.kind -eq 'trampoline') { $toy.flightFromH=$toy.goalH; $toy.flightTime=[FX]::Clamp([math]::Sqrt(2*[math]::Max(12*$ou,$toy.goalH-58*$ou)/610), .22, .85) }
        }
        return $pose
    }
    if ($toy.phase -eq 'exit') {
        $u=[FX]::Clamp($age/.74, 0, 1)
        $ease=$u*$u*(3-2*$u)
        $q.x=$toy.exitX+($toy.exitTo-$toy.exitX)*$ease
        $q.h=$toy.exitH*(1-$ease)
        if (-not $q.reducedMotion) { $q.h+=38*$ou*[math]::Sin([math]::PI*$u) }
        $pose.stretch=if ($u -lt .42) { $toy.exitSy+(1.34-$toy.exitSy)*[math]::Sin($u/.42*[math]::PI/2) } else {1.34-.73*($u-.42)/.58}
        $pose.eye=if ($u -lt .7) {4} else {8}; $pose.mouth=9; $pose.arm=.5; $pose.gel=(1-$u)*.65
        if ($toy.mat) { Set-ToyMat ($toy.move.Y*.62) } else { $toy.move.Y*=.62 }
        if ($u -ge 1) {
            $q.vh=0; $q.vx=0; $q.h=0
            Start-SlimeLanding 11
            Say 'Minhas bochechas não merecem isso.' 72 2
        }
        return $pose
    }
    switch ($toy.kind) {
        'press' {
            if (-not $down) { $toy.pressing=$false }
            $prior=$toy.pressure
            $toy.pressure=[FX]::Clamp($prior+$dt*$(if ($toy.pressing) {1.65} else {-2.6}), 0, 1)
            $q.h=26*$ou; $q.x=$toy.x; $q.vx=0; $q.vh=0
            $load=[math]::Pow($toy.pressure,.76)
            $pose.stretch=Get-GelCompression (1-.86*$load)
            $pose.width=1+.13*$load
            $pose.eye=if ($toy.pressure -gt .4) {8} else {3}
            $pose.mouth=if ($toy.pressure -gt .69) {11} else {9}
            $pose.arm=if ($toy.pressure -gt .1) {.93} else {.38}
            $pose.gel=$load; $pose.volume=$load; $pose.brow=-1
            $pose.armAngle=1.5-.5*$toy.pressure
            if ($prior -lt .26 -and $toy.pressure -ge .26) {
                Invoke-SlimeToyImpact 0 $q.x ($floorY-26*$ou) 'floor' 0 ([math]::Min(.8,1.1/$S))
            } elseif ($prior -lt .72 -and $toy.pressure -ge .72) {
                $q.sy=[math]::Min($q.sy,$pose.stretch); $q.sv=-.04
                Invoke-SlimeToyImpact 2 $q.x ($floorY-26*$ou) 'floor' 0 ([math]::Min(1.0,1.65/$S))
            } elseif ($toy.pressing -and $toy.pressure -ge .91 -and $q.fr-$gel.lastCry -ge 30) {
                Invoke-GelDistress $(if ($q.gelIntensity -eq 0) {1} else {2}) 'press'
            }
            if ($prior -gt 0 -and -not $toy.pressing) { $toy.releasing=$true }
            if ($toy.releasing -and $toy.pressure -eq 0) { Complete-SlimeToy }
        }
        'pinball' {
            $limit=(62-24)*$ou
            $target=$toy.x+$toy.direction*$limit
            if ($toy.reverse -gt 0) {
                $impact=[FX]::Clamp($age/.19, 0, 1)
                $hold=1-$impact
                $q.vx=0; $q.vh=0
                $pose.stretch=1+(.72*$hold*$hold-.15*[math]::Sin(2*[math]::PI*$impact))*$gelResponse[$q.gelIntensity]
                $pose.width=1-.25*$hold*$gelResponse[$q.gelIntensity]
                $pose.gel=$hold; $pose.volume=$hold*.6; $pose.flow=-$toy.direction*$hold; $pose.eye=8; $pose.mouth=11; $pose.brow=-1
                $pose.arm=.7; $pose.armAngle=.9
                $toy.reverse=$hold
                $bumper=if ($toy.direction -lt 0) {$toy.bumperLeft} else {$toy.bumperRight}
                $bumper.ScaleX=1-.29*$hold*$gelResponse[$q.gelIntensity]
                if ($impact -ge 1) {
                    $bumper.ScaleX=1
                    $q.x=$target
                    $toy.direction=-$toy.direction; $toy.travelFrom=$q.x; $toy.phaseAt=$time
                    if ($toy.hits -ge 8) { Complete-SlimeToy }
                }
            } else {
                $duration=if ($toy.hits -eq 0) {.32} else {[FX]::Clamp(.39-.025*$toy.hits, .24, .39)}
                $u=[FX]::Clamp($age/$duration, 0, 1)
                $arc=[math]::Sin([math]::PI*$u)
                $travel=1-[math]::Pow(1-$u,1.45)
                $before=$q.x; $beforeH=$q.h
                $q.x=$toy.travelFrom+($target-$toy.travelFrom)*$travel
                $q.h=108*$ou-9.5*$S*$q.sy+$toy.direction*12*$ou*$arc
                $q.vx=[FX]::Clamp($q.x-$before, -22, 22)
                $q.vh=[FX]::Clamp($q.h-$beforeH, -16, 16)
                $pose.stretch=.91-.24*$arc; $pose.width=1+.09*$arc; $pose.gel=.35+.45*$arc; $pose.flow=-$toy.direction*.75; $pose.arm=.72
                $pose.eye=if ($u -gt .72) {8} else {3}; $pose.mouth=10
                if ($u -ge 1) {
                    $toy.hits++; $toy.reverse=1; $toy.phaseAt=$time
                    $pose.stretch=1+.72*$gelResponse[$q.gelIntensity]; $pose.width=1-.25*$gelResponse[$q.gelIntensity]
                    $pose.eye=8; $pose.mouth=11; $pose.brow=-1; $pose.gel=1; $pose.volume=.6; $pose.flow=-$toy.direction
                    $q.sy=if ($q.reducedMotion) {1.17} else {[FX]::Clamp($pose.stretch, 1.3, 1.9)}; $q.sv=0; $q.vx=0; $q.vh=0
                    $bumper=if ($toy.direction -lt 0) {$toy.bumperLeft} else {$toy.bumperRight}
                    $bumper.ScaleX=1-.29*$gelResponse[$q.gelIntensity]
                    $edge=(104-42*$bumper.ScaleX)*$ou
                    Invoke-SlimeToyImpact $(if ($toy.hits -gt 2) {2} else {1}) ($toy.x+$toy.direction*$edge) ($floorY-108*$ou) $(if ($toy.direction -lt 0) {'left'} else {'right'}) (6*$toy.direction) ([math]::Min(.65,.85/$S))
                }
            }
        }
        'trampoline' {
            if ($toy.reverse -gt 0) {
                $u=[FX]::Clamp($age/.25, 0, 1)
                $hold=1-$u
                $compression=Get-GelCompression $(if ($toy.hits -ge 3) {.17} else {.30})
                $pose.stretch=$compression+(1.55-$compression)*[math]::Pow($u,2.1)
                $pose.width=1+.1*$hold; $pose.gel=$hold; $pose.volume=$hold*.9; $pose.eye=8; $pose.mouth=11; $pose.brow=-1
                $dip=if ($q.reducedMotion) {3*$hold} else {(11+3*$toy.hits)*[math]::Pow($hold,.8)*$gelResponse[$q.gelIntensity]}
                Set-ToyMat $dip
                $q.h=(58-$dip)*$ou; $q.vh=0; $q.vx=0
                $toy.reverse=$hold
                if ($u -ge 1) {
                    Set-ToyMat 0; $q.h=58*$ou; $toy.flightFromH=58*$ou; $toy.flightHeight=(84+36*$toy.hits)*$ou
                    $toy.flightTime=.86+.1*$toy.hits; $toy.phaseAt=$time
                    if ($toy.hits -ge 3) {Complete-SlimeToy}
                }
            } else {
                $u=[FX]::Clamp($age/$toy.flightTime, 0, 1)
                $before=$q.h; $beforeX=$q.x
                $q.h=$toy.flightFromH+(58*$ou-$toy.flightFromH)*$u*$u+4*$toy.flightHeight*$u*(1-$u)
                $q.vh=[FX]::Clamp($q.h-$before, -24, 24)
                $q.x=$toy.x+17*$ou*[math]::Sin([math]::PI*$u)*$(if ($toy.hits%2) {-1} else {1})
                $q.vx=[FX]::Clamp($q.x-$beforeX, -24, 24)
                $pose.stretch=1+.56*[math]::Abs(1-2*$u); $pose.gel=.55; $pose.arm=.95
                $pose.tilt=17*[math]::Sin($u*2*[math]::PI); $pose.eye=if ($u -gt .72) {8} else {3}
                if ($u -ge 1) {
                    $toy.hits++; $toy.reverse=1; $toy.phaseAt=$time
                    $pose.stretch=Get-GelCompression $(if ($toy.hits -ge 3) {.17} else {.30}); $pose.width=1.1; $pose.eye=8; $pose.mouth=11; $pose.gel=1; $pose.volume=.9; $pose.tilt=0
                    $q.sy=$pose.stretch; $q.sv=0; $q.vh=0; $q.vx=0
                    $dip=if ($q.reducedMotion) {3} else {(11+3*$toy.hits)*$gelResponse[$q.gelIntensity]}
                    Set-ToyMat $dip; $q.h=(58-$dip)*$ou
                    Invoke-SlimeToyImpact $(if ($toy.hits -ge 3) {2} else {1}) $q.x ($floorY-$q.h) 'floor' 2 ([math]::Min(.86,1.4/$S))
                }
            }
        }
    }
    if ($q.reducedMotion -and $toy.kind -ne 'press') { $pose.stretch=1+($pose.stretch-1)*.65; $pose.width=1+($pose.width-1)*.65 }
    $pose
}
