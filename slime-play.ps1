function Add-BlenderShape($layer, [string]$outline, [string]$fill, [string]$stroke = 'Transparent', [double]$weight = 0) {
    $shape = [Windows.Shapes.Path]::new()
    $shape.Data = [Windows.Media.Geometry]::Parse($outline)
    $shape.Fill = Brush $fill
    $shape.Stroke = Brush $stroke
    $shape.StrokeThickness = $weight
    $shape.StrokeLineJoin = 'Round'
    [void]$layer.Children.Add($shape)
    $shape
}

function New-BlenderArt {
    $back = [Windows.Controls.Canvas]::new()
    $front = [Windows.Controls.Canvas]::new()
    foreach ($layer in $back,$front) {
        $layer.Width = 144
        $layer.Height = 198
        $layer.IsHitTestVisible = $false
        $layer.Visibility = 'Collapsed'
    }

    $glassBack = [Windows.Controls.Canvas]::new()
    $glassFront = [Windows.Controls.Canvas]::new()
    $rearMotion = [Windows.Media.TranslateTransform]::new()
    $frontMotion = [Windows.Media.TranslateTransform]::new()
    $glassBack.RenderTransform = $rearMotion; $glassFront.RenderTransform = $frontMotion
    [void]$back.Children.Add($glassBack); [void]$front.Children.Add($glassFront)
    $jar = 'M 24,19 L 120,19 L 115,41 L 104,141 Q 103,151 94,151 L 50,151 Q 41,151 39,142 L 29,39 Z'
    $null = Add-BlenderShape $glassBack 'M 115,39 L 128,39 Q 141,40 141,55 L 136,95 Q 133,108 118,112 L 107,112 L 108,101 L 117,100 Q 124,99 125,90 L 130,57 Q 131,51 126,50 L 114,50 Z' '#414A67' '#182132' 2
    $null = Add-BlenderShape $glassBack 'M 117,43 L 128,43 Q 137,44 136,56 L 131,91' 'Transparent' '#94D0D9' 2
    $null = Add-BlenderShape $glassBack $jar '#B3305366' '#142334' 3
    $null = Add-BlenderShape $glassBack 'M 32,31 L 46,43 L 55,141 L 47,143 Z M 102,34 L 112,25 L 99,143 L 89,145 Z' '#424BC7DB'
    $blade = Add-BlenderShape $glassBack 'M 51,139 L 64,135 L 68,138 L 74,135 L 90,137 L 95,141 L 79,145 L 72,143 L 59,146 Z' '#CDE6E6' '#25445A' 1
    $bladeMotion = [Windows.Media.ScaleTransform]::new(1,1,72,141)
    $blade.RenderTransform = $bladeMotion
    $backSwirl = Add-BlenderShape $glassBack 'M 43,101 C 44,72 108,82 100,106 C 96,120 53,131 45,114' 'Transparent' '#6CC3EFF3' 4
    $bladeBlur=Add-BlenderShape $glassBack 'M 43,141 C 43,132 101,132 101,141 C 101,150 43,150 43,141 Z' '#30BBFFFF' '#83D5F9FF' 1.4
    $rearGel=[Windows.Controls.Canvas]::new(); $rearGel.Clip=[Windows.Media.Geometry]::Parse($jar)
    [void]$glassBack.Children.Add($rearGel)
    $ribbon=[Windows.Shapes.Path]::new(); $ribbon.StrokeThickness=1.3
    [void]$rearGel.Children.Add($ribbon)

    $vessel = [Windows.Controls.Canvas]::new()
    $vessel.Clip = [Windows.Media.Geometry]::Parse($jar)
    [void]$glassFront.Children.Add($vessel)
    $liquid = [Windows.Shapes.Path]::new()
    $foam = [Windows.Shapes.Path]::new(); $foam.StrokeThickness = 3; $foam.StrokeStartLineCap = 'Round'; $foam.StrokeEndLineCap = 'Round'
    [void]$vessel.Children.Add($liquid); [void]$vessel.Children.Add($foam)
    $smears=@(for ($i=0; $i -lt 4; $i++) {
        $layer=[Windows.Controls.Canvas]::new()
        $paint=[Windows.Shapes.Path]::new(); $paint.StrokeThickness=1.1; $paint.StrokeLineJoin='Round'
        $shine=[Windows.Shapes.Path]::new(); $shine.StrokeThickness=1.5; $shine.StrokeStartLineCap='Round'; $shine.StrokeEndLineCap='Round'
        [void]$layer.Children.Add($paint); [void]$layer.Children.Add($shine)
        $scale=[Windows.Media.ScaleTransform]::new(); $rotate=[Windows.Media.RotateTransform]::new(); $translate=[Windows.Media.TranslateTransform]::new()
        $transforms=[Windows.Media.TransformGroup]::new()
        [void]$transforms.Children.Add($scale); [void]$transforms.Children.Add($rotate); [void]$transforms.Children.Add($translate)
        $layer.RenderTransform=$transforms; $layer.Opacity=0
        [void]$vessel.Children.Add($layer)
        @{layer=$layer; paint=$paint; shine=$shine; scale=$scale; rotate=$rotate; translate=$translate; beat=-1; time=0; x=0; y=0; side=0}
    })
    $impactFace=[Windows.Controls.Canvas]::new()
    $null=Add-BlenderShape $impactFace 'M -13,-7 L -9,-10 L -6,-7 M 6,-7 L 9,-10 L 13,-7' 'Transparent' '#18352F' 2.2
    $null=Add-BlenderShape $impactFace 'M -5,-7 Q 0,-10 5,-7 L 5,-4 Q 0,-2 0,-2 Q -5,-3 -5,-7 Z' '#20313A'
    $null=Add-BlenderShape $impactFace 'M -3,-4 Q 0,-5 3,-4' 'Transparent' '#F5A5AB' 1.2
    $faceScale=[Windows.Media.ScaleTransform]::new(1,.8); $faceRotate=[Windows.Media.RotateTransform]::new(); $faceMove=[Windows.Media.TranslateTransform]::new()
    $faceTransforms=[Windows.Media.TransformGroup]::new()
    [void]$faceTransforms.Children.Add($faceScale); [void]$faceTransforms.Children.Add($faceRotate); [void]$faceTransforms.Children.Add($faceMove)
    $impactFace.RenderTransform=$faceTransforms; $impactFace.Opacity=0
    [void]$vessel.Children.Add($impactFace)
    $swirl = Add-BlenderShape $vessel 'M 25,105 C 38,129 116,90 116,75 M 40,130 C 57,141 104,116 114,99 M 38,85 C 59,98 108,74 108,62' 'Transparent' '#BFE8FFF4' 2
    $swirl.StrokeDashArray = [Windows.Media.DoubleCollection]::new([double[]]@(4,2,1,2))
    $dropTurns=@()
    $drops = @(for ($i=0; $i -lt 14; $i++) {
        $dot = [Windows.Shapes.Ellipse]::new(); $dot.Width=3+$i%5; $dot.Height=$dot.Width*1.25
        $dot.RenderTransformOrigin=[Windows.Point]::new(.5,.5)
        $turn=[Windows.Media.RotateTransform]::new(); $dot.RenderTransform=$turn; $dropTurns+=,$turn
        [void]$vessel.Children.Add($dot)
        $dot
    })
    $null = Add-BlenderShape $glassFront $jar 'Transparent' '#9EBFCB' 1.5
    $null = Add-BlenderShape $glassFront 'M 19,17 L 38,13 L 116,13 L 124,18 L 120,25 L 30,25 Z' '#193140' '#C3DBDF' 1.5
    $null = Add-BlenderShape $glassFront 'M 34,33 L 43,88 M 44,96 L 46,106 M 111,32 L 107,65 M 106,70 L 103,94' 'Transparent' '#C8DFFBFF' 1.6
    $null = Add-BlenderShape $glassFront 'M 95,49 L 107,49 M 99,60 L 106,60 M 93,72 L 104,72 M 97,84 L 103,84 M 91,96 L 102,96 M 95,108 L 100,108 M 89,121 L 99,121' 'Transparent' '#AECAE4E6' 1
    $grip=Add-BlenderShape $glassFront 'M 48,27 Q 43,27 44,20 Q 45,16 49,18 L 52,23 Q 53,15 57,17 Q 60,19 59,25 Z M 95,27 Q 100,27 100,20 Q 99,16 95,18 L 92,23 Q 91,15 87,17 Q 84,19 85,25 Z' '#9BECA8' '#305453' 1.6
    $eyes=Add-BlenderShape $glassFront 'M 60,75 C 55,75 55,66 60,66 C 65,66 65,75 60,75 Z M 84,75 C 79,75 79,66 84,66 C 89,66 89,75 84,75 Z' '#FFF6E8' '#332444' 2
    $pupils=Add-BlenderShape $glassFront 'M 59,68 L 61,68 L 61,72 L 59,72 Z M 83,68 L 85,68 L 85,72 L 83,72 Z' '#31223B'
    $mouth=Add-BlenderShape $glassFront 'M 66,80 C 66,74 78,74 78,80 Q 77,91 72,91 Q 67,91 66,80 Z' '#38233E' '#F4E7E9' 1.0
    $eyeOffset=[Windows.Media.TranslateTransform]::new()
    $eyes.RenderTransform=$eyeOffset; $pupils.RenderTransform=$eyeOffset; $mouth.RenderTransform=$eyeOffset

    $null = Add-BlenderShape $front 'M 18,190 L 124,190 L 122,197 L 101,197 L 99,194 L 45,194 L 43,197 L 21,197 Z' '#151321'
    $null = Add-BlenderShape $front 'M 43,145 L 102,145 L 110,152 L 121,159 L 130,186 Q 131,193 121,194 L 20,194 Q 10,193 12,185 L 20,157 L 34,152 Z' '#4C284D' '#211931' 2.5
    $null = Add-BlenderShape $front 'M 22,158 L 119,158 L 116,163 L 24,163 Z' '#D79791'
    $null = Add-BlenderShape $front 'M 34,151 L 109,151 L 114,156 L 26,156 Z' '#9DA8BC' '#262C43' 1
    $null = Add-BlenderShape $front 'M 22,172 L 31,172 M 21,177 L 31,177 M 20,182 L 31,182' 'Transparent' '#D38F9A' 1.3
    $lamp = Add-BlenderShape $front 'M 106,174 L 112,174 L 115,178 L 112,182 L 106,182 L 103,178 Z' '#638B86' '#292036' 1.2

    $button = [Windows.Controls.Border]::new()
    $button.Width = 58
    $button.Height = 23
    $button.CornerRadius = [Windows.CornerRadius]::new(3)
    $button.BorderBrush = Brush '#231729'; $button.BorderThickness = [Windows.Thickness]::new(1.5)
    $label = [Windows.Controls.TextBlock]::new()
    $label.Foreground = Brush '#FFF4EC'; $label.FontWeight = 'Bold'; $label.FontSize = 11
    $label.HorizontalAlignment = 'Center'
    $label.VerticalAlignment = 'Center'
    $button.Child = $label
    [Windows.Controls.Canvas]::SetLeft($button, 43)
    [Windows.Controls.Canvas]::SetTop($button, 166)
    [void]$front.Children.Add($button)
    @{
        back=$back; front=$front; liquid=$liquid; foam=$foam; swirl=$swirl; backSwirl=$backSwirl
        drops=$drops; dropTurns=$dropTurns; rearMotion=$rearMotion; frontMotion=$frontMotion; bladeMotion=$bladeMotion; bladeBlur=$bladeBlur
        lamp=$lamp; button=$button; label=$label
        grip=$grip; eyes=$eyes; pupils=$pupils; mouth=$mouth; eyeOffset=$eyeOffset
        smears=$smears; ribbon=$ribbon; trail=[Collections.Generic.List[Windows.Point]]::new(); lastVisualBeat=-1
        impactFace=$impactFace; faceScale=$faceScale; faceRotate=$faceRotate; faceMove=$faceMove
        liquidBrush=[Windows.Media.SolidColorBrush]::new()
        bodyClip=$vessel.Clip.Clone(); bodyClipTransform=[Windows.Media.MatrixTransform]::new()
    }
}

$ou = 1.0   # escala dos objetos (liquidificador e brinquedos) = tamanho do Slime / 2
function Set-BlenderPosition {
    $margin = [math]::Min(73*$ou,$sw/2)
    $q.blenderX = [FX]::Clamp($sw * .22, $margin, $sw - $margin)
    foreach ($layer in $blender.back,$blender.front) {
        [Windows.Controls.Canvas]::SetLeft($layer, $q.blenderX - 72)
        [Windows.Controls.Canvas]::SetTop($layer, $floorY - 198)
        $layer.RenderTransform = [Windows.Media.ScaleTransform]::new($ou,$ou,72,198)
    }
}

function Stop-BlenderAudio {
    if ($q.blendPlayer) { $q.blendPlayer.Stop(); $q.blendPlayer.Dispose(); $q.blendPlayer = $null }
    if ($q.blendStream) { $q.blendStream.Dispose(); $q.blendStream = $null }
}

function Reset-BlenderVisual {
    Stop-BlenderAudio
    $q.blendAudioTask=$null; $q.blendAudioSettings=''
    if ($q.blendFastTimer) {
        $timer.Interval=[TimeSpan]::FromMilliseconds(16)
        $q.blendFastTimer=$false
    }
    $blender.liquid.Data = $null; $blender.foam.Data = $null
    $blender.grip.Opacity=0; $blender.eyes.Opacity=0; $blender.pupils.Opacity=0; $blender.mouth.Opacity=0
    $blender.bladeBlur.Opacity=0; $blender.ribbon.Data=$null; $blender.trail.Clear(); $blender.lastVisualBeat=-1
    $blender.impactFace.Opacity=0
    foreach ($smear in $blender.smears) { $smear.layer.Opacity=0; $smear.beat=-1; $smear.paint.Data=$null; $smear.shine.Data=$null }
    $img.Clip = $null
    $blender.swirl.Opacity = 0; $blender.backSwirl.Opacity = 0
    $blender.rearMotion.X = 0; $blender.frontMotion.X = 0; $blender.bladeMotion.ScaleX = 1
    foreach ($dot in $blender.drops) { $dot.Opacity = 0 }
    $blender.lamp.Fill = Brush '#638B86'
    $blender.label.Text = 'Guardar'
    $blender.button.Background = Brush '#5A3C62'
}

function Show-Blender {
    if ($q.blenderOpen) { return }
    Close-SlimeToy
    $q.blenderOpen = $true
    Set-BlenderPosition
    Reset-BlenderVisual
    $q.blendSeed=$rnd.Next()
    Request-BlenderAudio $false
    [FX]::Vis($blender.back, $true)
    [FX]::Vis($blender.front, $true)
    Say 'Arraste o Slime até o copo. Eu aviso que não é boa ideia.' 210
}

function Hide-Blender {
    if ($q.st -eq 'blend') { Finish-Blending -immediate }
    else { Reset-BlenderVisual }
    $q.blenderOpen = $false
    [FX]::Vis($blender.back, $false)
    [FX]::Vis($blender.front, $false)
}

function Test-BlenderButton([double]$x, [double]$y) {
    $q.blenderOpen -and $q.hiddenUntil -le [DateTime]::Now -and
        [math]::Abs($x - $q.blenderX) -le 29*$ou -and $y -ge ($floorY - 32*$ou) -and $y -le ($floorY - 9*$ou)
}

function Test-BlenderDrop([double]$x, [double]$y) {
    $q.blenderOpen -and [math]::Abs($x - $q.blenderX) -le 42*$ou -and
        $y -ge ($floorY - 194*$ou) -and $y -le ($floorY - 48*$ou)
}

function Test-BlenderLanding([double]$oldX, [double]$oldHeight, [double]$x, [double]$height) {
    if (-not $q.blenderOpen -or $q.st -eq 'blend' -or $oldHeight -lt 173*$ou -or $height -ge 173*$ou) { return $false }
    $crossing = ($oldHeight - 173*$ou) / ($oldHeight - $height)
    $crossingX = $oldX + ($x - $oldX) * $crossing
    [math]::Abs($crossingX - $q.blenderX) -le 35*$ou
}

$blendBeatTimes = [double[]]@(.44,.83,1.22,1.63,2.05,2.46,2.85,3.23,3.61,3.99,4.37,4.76,5.13,5.51,5.96,6.39,6.83)
$blendCryLengths = [double[]]@(.32,.35,.36,.38,.39,.38,.36,.35,.37,.35,.37,.36,.35,.38,.42,.39,.57)
$blendBeatForce = @(.73,.78,.84,.9,.94,.88,.91,.95,.93,1,.94,.97,1,.92,.98,1,1)
$blendBeatSides = @(0,1,-1,1,-1,0,1,-1,1,0,-1,1,-1,0,1,-1,0)
$blendBeatY = @(139,87,68,105,83,140,72,100,85,140,66,99,78,139,92,72,140)
$blendDuration = 7.45
$blendReleaseDuration = .9

function Start-Blending {
    if (-not $q.blenderOpen -or $q.st -eq 'blend') { return }
    $q.drag = $false
    if ($q.soundPlayer) { $q.soundPlayer.Stop() }
    $q.blendClock = [Diagnostics.Stopwatch]::new()
    $q.blendReleaseClock = $null
    $q.blendDirection = if ($rnd.Next(2)) { 1 } else { -1 }
    $q.blendAmount = 0
    $q.blendBeat=-1
    $q.blendExitAllowed = $false
    $q.x = $q.blenderX
    $q.h = 169*$ou
    $q.vh = 0
    $q.vx = 0
    $color = $splashBrush.Color
    $blender.liquidBrush.Color = [Windows.Media.Color]::FromArgb(175,$color.R,$color.G,$color.B)
    $liquidGradient=[Windows.Media.LinearGradientBrush]::new([Windows.Media.Color]::FromArgb(90,$color.R,$color.G,$color.B),[Windows.Media.Color]::FromArgb(155,$color.R,$color.G,$color.B),90)
    $liquidGradient.Freeze(); $blender.liquid.Fill=$liquidGradient
    $blender.grip.Fill=$splashLight.Clone()
    $blender.foam.Stroke = $splashLight.Clone()
    $blender.ribbon.Fill=$blender.liquidBrush; $blender.ribbon.Stroke=$splashLight.Clone()
    foreach ($smear in $blender.smears) {
        $smear.paint.Fill=$splashBrush.Clone(); $smear.paint.Stroke=$splashEdge.Clone(); $smear.shine.Stroke=$splashLight.Clone()
    }
    for ($i=0; $i -lt $blender.drops.Count; $i++) {
        $blender.drops[$i].Fill = if ($i % 3 -eq 0) { $blender.foam.Stroke } else { $blender.liquidBrush }
    }
    $blender.label.Text = 'Soltar'
    $blender.button.Background = Brush '#A44154'
    $blender.lamp.Fill = Brush '#F9A574'
    Set-State 'blend'
    $timer.Interval=[TimeSpan]::FromMilliseconds(12)
    $q.blendFastTimer=$true
    Update-BlenderAudio 0 $false
    $q.blendClock.Start()
    Say 'Solte-me pelo botão do liquidificador. Se for mesmo necessário.' 180
}

function Press-BlenderButton {
    if ($q.st -ne 'blend') { Hide-Blender; return }
    if ($q.blendReleaseClock) { return }
    $q.blendRelease = @{x=$q.x; h=$q.h; spin=$q.spin; amount=$q.blendAmount}
    $q.blendReleaseClock = [Diagnostics.Stopwatch]::new()
    Update-BlenderAudio 0 $true
    $q.blendReleaseClock.Start()
    $blender.label.Text = 'Soltando'
    $blender.lamp.Fill = Brush '#FADE94'
}

function Request-BlenderAudio([bool]$releasing) {
    $muted = $q.quiet -or $q.soundVolume -le 0 -or $q.hiddenUntil -gt [DateTime]::Now
    $settings = "$muted/$releasing/$($q.soundVolume)/$($q.blendVoiceVolume)/$($q.blendEffectsVolume)/$($q.gelIntensity)"
    if ($q.blendAudioSettings -eq $settings) { return }
    $q.blendAudioSettings = $settings
    Stop-BlenderAudio
    $q.blendAudioTask=$null
    if ($muted -or ($q.blendVoiceVolume -eq 0 -and $q.blendEffectsVolume -eq 0)) { return }
    if ($releasing) {
        $end = $blendReleaseDuration
        $beats = [double[]]@(.58); $lengths = [double[]]@(.24)
        $voice = [int]($q.blendVoiceVolume*0.38)
    } else {
        $end = $blendDuration
        $beats = $blendBeatTimes; $lengths = $blendCryLengths
        $voice=[int]($q.blendVoiceVolume*@(.65,1.0,1.0)[$q.gelIntensity])
    }
    $q.blendAudioTask=[BlenderAudio]::Prepare($beats,$lengths,$end,$q.soundVolume,$voice,$q.blendEffectsVolume,$q.blendSeed,$releasing,$q.gelIntensity)
}

function Update-BlenderAudio([double]$elapsed, [bool]$releasing) {
    Request-BlenderAudio $releasing
    $task=$q.blendAudioTask
    if (-not $task -or -not $task.IsCompleted) { return }
    $q.blendAudioTask=$null
    if ($task.IsFaulted -or $task.IsCanceled) { return }
    try {
        $audio=[BlenderAudio]::FromTime($task.Result,$elapsed)
        if (-not $audio) { return }
        $q.blendStream = [IO.MemoryStream]::new($audio)
        $q.blendPlayer = [Media.SoundPlayer]::new($q.blendStream)
        $q.blendPlayer.Play()
    } catch { Stop-BlenderAudio }
}

function Get-BlenderContact([int]$beat) {
    $side=$blendBeatSides[$beat]*$q.blendDirection
    $y=$blendBeatY[$beat]
    $radius=if ($side -ne 0) {41-($y-40)*.11} else {0}
    @{x=72+$side*$radius; y=$y; side=$side; angle=-90*$side}
}

function Get-BlenderPose([double]$elapsed) {
    $beat = -1
    for ($i=0; $i -lt $blendBeatTimes.Count -and $blendBeatTimes[$i] -le $elapsed; $i++) { $beat = $i }
    $since = if ($beat -ge 0) { $elapsed - $blendBeatTimes[$beat] } else { 1 }
    $hit = if ($beat -ge 0) { [math]::Min(1.0,[math]::Exp(-13*$since)*$blendBeatForce[$beat]*$gelResponse[$q.gelIntensity]) } else { 0 }
    $voice = $beat -ge 0 -and $since -lt $blendCryLengths[$beat]
    $spin = $elapsed*(12 + .8*$elapsed)
    $power = [FX]::Clamp(($elapsed-.27)/1.15, 0, 1)
    $amount = ([FX]::Clamp(($elapsed-.44)/4.25, 0, 1))*.69 + .20*$hit
    $side=0; $angle=0; $localX=72; $localY=29; $travel=0; $contact=$null
    $stretch=1.0; $width=1.0
    if ($beat -lt 0) {
        $drop=[FX]::Clamp(($elapsed-.12)/.32, 0, 1)
        $localY=29+110*$drop*$drop; $stretch=1+.55*$drop
    } else {
        $contact=Get-BlenderContact $beat; $side=$contact.side
        $nextTime=if ($beat+1 -lt $blendBeatTimes.Count) {$blendBeatTimes[$beat+1]} else {$blendDuration}
        $next=if ($beat+1 -lt $blendBeatTimes.Count) {Get-BlenderContact ($beat+1)} else {@{x=72;y=103;angle=0;side=0}}
        $hold=if ($q.reducedMotion) {.05} else {.085}
        $travel=[FX]::Clamp(($since-$hold)/[math]::Max(.12,$nextTime-$blendBeatTimes[$beat]-$hold), 0, 1)
        $arc=[math]::Sin([math]::PI*$travel)
        $advance=$travel+.12*[math]::Sin(2*[math]::PI*$travel)
        $localX=$contact.x+($next.x-$contact.x)*$advance
        $localY=$contact.y+($next.y-$contact.y)*$advance-18*$arc
        $angle=$contact.angle+($next.angle-$contact.angle)*$advance
        if (-not $q.reducedMotion) { $angle+=22*$arc*[math]::Sin($spin); $localX+=7*$arc*[math]::Sin($spin) }
        $flight=1+.42*$arc
        $stretch=[FX]::Clamp($flight-.85*$hit, .14, 1.55)
        $width=1-.19*$hit+ .06*$arc
        if ($q.reducedMotion) { $stretch=1+($stretch-1)*.68 }
    }
    $jolt=if ($q.reducedMotion) {0} else {4.5*$hit*$(if ($side) {$side} else {$q.blendDirection})*[math]::Cos($since*42)}
    @{
        x=($q.blenderX+($localX-72+$jolt)*$ou); h=((198-$localY)*$ou); angle=$angle; hit=$hit; voice=$voice; power=$power
        amount=$amount; spin=$spin; side=$side; since=$since; beat=$beat; contact=$contact; jolt=$jolt
        localX=$localX; localY=$localY; stretch=$stretch; width=$width; travel=$travel
        peak=($beat -ge 9 -and $beat % 4 -eq 1 -and $since -gt .15 -and $since -lt .31)
    }
}

function Start-BlenderSmear($pose,[double]$elapsed) {
    $smear=$blender.smears[$pose.beat%$blender.smears.Count]
    $contact=$pose.contact
    $force=$blendBeatForce[$pose.beat]*$gelResponse[$q.gelIntensity]
    $half=16+24*$force; $depth=5+7*$force
    if ($contact.side -eq 0) { $half=[math]::Min(42,$half) }
    $paint=[Windows.Media.StreamGeometry]::new(); $pen=$paint.Open()
    $pen.BeginFigure([Windows.Point]::new(-$half,0),$true,$true)
    $pen.BezierTo([Windows.Point]::new(-$half,-$depth*.65),[Windows.Point]::new(-$half*.66,-$depth*1.12),[Windows.Point]::new(-$half*.52,-$depth*.48),$true,$false)
    $pen.BezierTo([Windows.Point]::new(-$half*.27,-$depth*.14),[Windows.Point]::new(-$half*.26,-$depth*1.34),[Windows.Point]::new($half*.04,-$depth*.86),$true,$false)
    $pen.BezierTo([Windows.Point]::new($half*.28,-$depth*.24),[Windows.Point]::new($half*.42,-$depth*1.12),[Windows.Point]::new($half*.61,-$depth*.68),$true,$false)
    $pen.BezierTo([Windows.Point]::new($half*.84,-$depth*.4),[Windows.Point]::new($half*.91,-$depth*.45),[Windows.Point]::new($half,0),$true,$false)
    $pen.Close(); $paint.Freeze()
    $shine=[Windows.Media.StreamGeometry]::new(); $pen=$shine.Open()
    $pen.BeginFigure([Windows.Point]::new(-$half*.77,-$depth*.49),$false,$false)
    $pen.QuadraticBezierTo([Windows.Point]::new(-$half*.53,-$depth*.89),[Windows.Point]::new(-$half*.35,-$depth*.45),$true,$false)
    $pen.BeginFigure([Windows.Point]::new(-$half*.19,-$depth*.51),$false,$false)
    $pen.QuadraticBezierTo([Windows.Point]::new($half*.05,-$depth),[Windows.Point]::new($half*.27,-$depth*.46),$true,$false)
    $pen.BeginFigure([Windows.Point]::new($half*.49,-$depth*.53),$false,$false)
    $pen.LineTo([Windows.Point]::new($half*.68,-$depth*.34),$true,$false)
    $pen.Close(); $shine.Freeze()
    $smear.paint.Data=$paint; $smear.shine.Data=$shine; $smear.beat=$pose.beat; $smear.time=$elapsed
    $smear.x=$contact.x; $smear.y=$contact.y; $smear.side=$contact.side; $smear.rotate.Angle=$contact.angle
}

function Update-BlenderSmears([double]$elapsed,[double]$visibility) {
    foreach ($smear in $blender.smears) {
        if ($smear.beat -lt 0) { continue }
        $age=$elapsed-$smear.time
        if ($age -gt 1.25) { $smear.layer.Opacity=0; $smear.beat=-1; continue }
        $spread=1-[math]::Pow(1-([FX]::Clamp($age/.1, 0, 1)),3)
        $fade=[FX]::Clamp($age/1.25, 0, 1)
        $smear.scale.ScaleX=(.55+.45*$spread)*(1-.45*$fade)
        $smear.scale.ScaleY=(.75+.25*$spread)*(1-.42*$fade)
        $smear.translate.X=$smear.x
        $smear.translate.Y=$smear.y+$(if ($smear.side -ne 0 -and -not $q.reducedMotion) {12*$fade*$fade} else {0})
        $smear.layer.Opacity=$visibility*.87*(1-$fade*$fade)
        $smear.shine.Opacity=1-.85*$fade
    }
}

function Update-BlenderRibbon($pose,[bool]$releasing) {
    if ($releasing -or $q.reducedMotion) { $blender.trail.Clear(); $blender.ribbon.Data=$null; return }
    if ($q.fr%2 -eq 1) { return }
    if ($pose.beat -lt 0) { return }
    $angle=$pose.angle*[math]::PI/180
    $reach=9.5*2*$pose.stretch
    $point=[Windows.Point]::new(($pose.localX+[math]::Sin($angle)*$reach),($pose.localY-[math]::Cos($angle)*$reach))
    $blender.trail.Add($point)
    if ($blender.trail.Count -gt 8) { $blender.trail.RemoveAt(0) }
    if ($blender.trail.Count -lt 2) { return }
    $points=[Collections.Generic.List[Windows.Point]]::new()
    for ($pass=0; $pass -lt 2; $pass++) {
        for ($i=0; $i -lt $blender.trail.Count; $i++) {
            $j=if ($pass -eq 0) {$i} else {$blender.trail.Count-1-$i}
            $p=$blender.trail[$j]; $prev=$blender.trail[[math]::Max(0.0,$j-1)]; $next=$blender.trail[[math]::Min($blender.trail.Count-1,$j+1)]
            $dx=$next.X-$prev.X; $dy=$next.Y-$prev.Y
            $length=[math]::Max(1,[math]::Sqrt($dx*$dx+$dy*$dy))
            $width=(1+7*[math]::Pow($j/($blender.trail.Count-1),1.4))*(1-2*$pass)*$gelResponse[$q.gelIntensity]
            $points.Add([Windows.Point]::new(($p.X-$dy*$width/$length),($p.Y+$dx*$width/$length)))
        }
    }
    $geometry=[Windows.Media.StreamGeometry]::new(); $pen=$geometry.Open()
    Add-GelSmoothContour $pen $points
    $pen.Close(); $geometry.Freeze(); $blender.ribbon.Data=$geometry; $blender.ribbon.Opacity=.62
}

function Draw-BlenderMix($pose, [double]$elapsed, [bool]$releasing) {
    $motion = if ($q.reducedMotion -or $releasing) { 0 } else { 1 }
    $jolt = if ($releasing) {0} else {$pose.jolt}
    $blender.rearMotion.X = $jolt; $blender.frontMotion.X = $jolt
    $blender.bladeMotion.ScaleX = 1 - $motion*$pose.power*.75*[math]::Abs([math]::Sin($elapsed*34))
    $blender.bladeBlur.Opacity=.16+.74*$pose.power
    if (-not $releasing -and $pose.beat -ge 0 -and $pose.beat -ne $blender.lastVisualBeat) {
        Start-BlenderSmear $pose $elapsed
        $blender.lastVisualBeat=$pose.beat
    }
    Update-BlenderSmears $elapsed $(if ($releasing) {$pose.power} else {1})
    Update-BlenderRibbon $pose $releasing
    if (-not $releasing -and $pose.contact -and $pose.since -lt .15 -and $q.sy -lt .65) {
        $blender.faceRotate.Angle=$pose.contact.angle
        $blender.faceMove.X=$pose.contact.x; $blender.faceMove.Y=$pose.contact.y
        $blender.faceScale.ScaleX=.78+.22*$pose.hit
        $blender.faceScale.ScaleY=.75+.18*(1-$pose.hit)
        $blender.impactFace.Opacity=[FX]::Clamp(1-([FX]::Clamp(($pose.since-.07)/.08, 0, 1)), 0, 1)
    } else { $blender.impactFace.Opacity=0 }
    $blender.backSwirl.Opacity = $pose.amount*$motion*.8
    $blender.swirl.Opacity = $pose.amount*$motion*.85
    $blender.swirl.StrokeDashOffset = -$elapsed*20
    $level = 151 - 89*$pose.amount
    $rise = ($pose.power + 1.8*$pose.hit)*7*$motion*[math]::Sin($pose.spin)
    $curl=($pose.power*5+10*$pose.hit)*$motion
    $surface = [Windows.Media.StreamGeometry]::new()
    $pen = $surface.Open()
    $pen.BeginFigure([Windows.Point]::new(19,$level+$rise),$true,$true)
    $pen.BezierTo([Windows.Point]::new(34,$level+$rise-$curl),[Windows.Point]::new(42,$level+$rise-$curl),[Windows.Point]::new(54,$level+$rise*.4),$true,$false)
    $pen.BezierTo([Windows.Point]::new(64,$level+2*$curl),[Windows.Point]::new(80,$level+2*$curl),[Windows.Point]::new(91,$level-$rise*.4),$true,$false)
    $pen.BezierTo([Windows.Point]::new(103,$level-$rise-$curl),[Windows.Point]::new(114,$level-$rise-$curl),[Windows.Point]::new(124,$level-$rise),$true,$false)
    $pen.LineTo([Windows.Point]::new(124,154),$false,$false)
    $pen.LineTo([Windows.Point]::new(19,154),$false,$false)
    $pen.Close(); $surface.Freeze()
    $blender.liquid.Data = $surface
    $blender.liquid.Opacity = [math]::Min(1.0,$pose.amount*4)
    $foam = [Windows.Media.StreamGeometry]::new()
    $pen = $foam.Open()
    $pen.BeginFigure([Windows.Point]::new(18,$level+$rise-1),$false,$false)
    $pen.BezierTo([Windows.Point]::new(34,$level+$rise-$curl-1),[Windows.Point]::new(42,$level+$rise-$curl-1),[Windows.Point]::new(54,$level+$rise*.4-1),$true,$false)
    $pen.BezierTo([Windows.Point]::new(64,$level+2*$curl-1),[Windows.Point]::new(80,$level+2*$curl-1),[Windows.Point]::new(91,$level-$rise*.4-1),$true,$false)
    $pen.BezierTo([Windows.Point]::new(103,$level-$rise-$curl-1),[Windows.Point]::new(114,$level-$rise-$curl-1),[Windows.Point]::new(123,$level-$rise-1),$true,$false)
    $pen.Close(); $foam.Freeze()
    $blender.foam.Data = $foam
    $blender.foam.Opacity = [math]::Min(.92,$pose.amount*2)
    $blender.grip.Opacity=if (-not $releasing -and $elapsed -lt .25) {1-([FX]::Clamp(($elapsed-.17)/.08, 0, 1))} else {0}
    $blender.eyes.Opacity=if (-not $releasing -and $pose.peak) {[FX]::Clamp(($pose.since+.02)*7, 0, .95)} else {0}
    $blender.pupils.Opacity=$blender.eyes.Opacity
    $blender.mouth.Opacity=$blender.eyes.Opacity
    if ($blender.eyes.Opacity -gt 0) {
        $blender.eyeOffset.X=$motion*$pose.side*7
        $blender.eyeOffset.Y=$level-68
    }
    for ($i=0; $i -lt $blender.drops.Count; $i++) {
        $dot = $blender.drops[$i]
        $arc = $pose.spin + $i*2.4
        $x = 72 + (15 + $i%6*4)*[math]::Sin($arc)
        $y = $level + $i%4*4 - (11 + $i%5*5 + 29*$pose.hit)*[math]::Abs([math]::Cos($arc))
        $turn=$blender.dropTurns[$i]; $size=3+$i%5
        if (-not $releasing -and $pose.contact -and $pose.since -lt .22 -and $i -lt 8) {
            $distance=(20+$i*5)*$pose.since/.22
            $spread=($i/7-.5)*1.8
            $x=$pose.contact.x-$(if ($pose.side) {$pose.side*$distance} else {$distance*$spread})
            $y=$pose.contact.y+$(if ($pose.side) {$distance*$spread} else {-$distance})
            $turn.Angle=if ($pose.side) {90*$pose.side+50*$spread} else {-45*$spread}
            $dot.Width=$size*.7; $dot.Height=$size*(1.7+1.3*$pose.hit)
        } else {
            $turn.Angle=70*[math]::Sin($arc); $dot.Width=$size*.85; $dot.Height=$size*(1.2+.8*$pose.power)
        }
        [Windows.Controls.Canvas]::SetLeft($dot,$x)
        [Windows.Controls.Canvas]::SetTop($dot,$y)
        $dot.Opacity = $motion*([math]::Max($pose.amount,$pose.hit*.7))*(.42 + .52*$pose.hit)
    }
}

function Update-BlenderBodyClip {
    if ($q.st -ne 'blend' -or $q.blendReleaseClock -or $q.blendClock.Elapsed.TotalSeconds -lt .44) {
        if ($img.Clip) { $img.Clip = $null }
        return
    }
    $offsetX = $q.blenderX - 72 + $blender.frontMotion.X*$ou - [Windows.Controls.Canvas]::GetLeft($img)
    $offsetY = $floorY - 198 - [Windows.Controls.Canvas]::GetTop($img)
    $transform = [Windows.Media.Matrix]::new($ou,0,0,$ou,72*(1-$ou)+$offsetX,198*(1-$ou)+$offsetY)
    $inverse = $img.RenderTransform.Value
    $inverse.Invert()
    $transform.Append($inverse)
    $blender.bodyClipTransform.Matrix = $transform
    if ($img.Clip -ne $blender.bodyClip) {
        $blender.bodyClip.Transform = $blender.bodyClipTransform
        $img.Clip = $blender.bodyClip
    }
}

function Set-BlenderSpeechPosition {
    [Windows.Controls.Canvas]::SetLeft($bubble, ([FX]::Clamp($q.blenderX - $bubble.ActualWidth / 2, 0, [math]::Max(0.0,$sw - $bubble.ActualWidth))))
    [Windows.Controls.Canvas]::SetTop($bubble, [math]::Max(0.0, $floorY - 204*$ou - $bubble.ActualHeight))
}

function Get-BlenderExitX {
    $direction = if ($q.blenderX + 90*$ou -le $floorMaxX) { 1 } else { -1 }
    [FX]::Clamp($q.blenderX + $direction*90*$ou, $floorMinX, $floorMaxX)
}

function Finish-Blending([switch]$immediate) {
    if (-not $immediate) {
        $q.blenderFear = $true
        $q.blendSadUntil = $q.fr + 140
        $q.dizzyUntil = $q.fr + 125
    }
    $q.blendExitAllowed = $true
    $q.x = Get-BlenderExitX
    $q.h = 0; $q.vh = 0; $q.vx = 0
    $q.sy = .26; $q.sv = 0
    Set-State 'plop'
    $q.blendExitAllowed = $false
    $q.blendClock = $null; $q.blendReleaseClock = $null
    if (-not $immediate -and $q.blenderOpen) {
        $q.blendSeed=$rnd.Next()
        Request-BlenderAudio $false
    }
    if (-not $immediate) { Say 'Forma normal restaurada.' 110 }
}

function Test-BlenderFear {
    $q.blenderOpen -and $q.blenderFear -and $q.st -in 'idle','hop','wave','stretch' -and
        $q.h -lt 8 -and [math]::Abs($q.x - $q.blenderX) -lt 108*$ou
}

function Start-BlenderEscape {
    $q.dir = if ($q.x -lt $q.blenderX -and $q.blenderX - $floorMinX -gt 155*$ou) { -1 } else { 1 }
    $q.fleeTarget = [FX]::Clamp($q.blenderX + $q.dir * 175*$ou, $floorMinX, $floorMaxX)
    Set-State 'flee'
    Say 'Vou manter distância daqui.' 100
}

function Reset-ShakeGesture {
    $q.shakeAxis = ''
    $q.shakeDirection = 0
    $q.shakeTurns = 0
    $q.shakeLast = [DateTime]::MinValue
}

function Update-ShakeGesture([double]$dx, [double]$dy, [DateTime]$now) {
    if (($now - $q.shakeLast).TotalMilliseconds -gt 400) { Reset-ShakeGesture }
    if ([math]::Max([math]::Abs($dx), [math]::Abs($dy)) -lt 5) { return $false }
    $axis = if ([math]::Abs($dx) -ge [math]::Abs($dy)) { 'x' } else { 'y' }
    $direction = [math]::Sign($(if ($axis -eq 'x') { $dx } else { $dy }))
    if ($axis -ne $q.shakeAxis) { $q.shakeTurns = 0 }
    elseif ($direction -ne $q.shakeDirection) { $q.shakeTurns++ }
    $q.shakeAxis = $axis
    $q.shakeDirection = $direction
    $q.shakeLast = $now
    if ($q.shakeTurns -lt 4) { return $false }
    Reset-ShakeGesture
    $true
}

function Start-FruitFall([double]$y) {
    $q.fy = $y
    $q.fruitVy = 0
    $q.fruitAngle = 0
    $q.fruitFalling = $true
    if ($q.reducedMotion) {
        $q.fy = $floorY - 14
        $q.fruitFalling = $false
    }
}

function Update-FruitFall {
    if (-not $q.fruit -or -not $q.fruitFalling -or $q.fdrag) { return }
    $q.fruitVy = [math]::Min(30, $q.fruitVy + .7)
    $q.fy += $q.fruitVy
    $q.fruitAngle += $q.fruitVy * .6
    if ($q.fy -ge $floorY - 14) {
        $q.fy = $floorY - 14
        $q.fruitAngle = 0
        $q.fruitFalling = $false
        $fsc.ScaleX = 1.18
        $fsc.ScaleY = .82
    }
}

$slimeMeals=@(
    @{bites=@(19,30,40); finish=57; crumbs='#F4778B'; text='Maçã. Aceitável.'; note=540},
    @{bites=@(22,35,48); finish=64; crumbs='#FFC167'; text='Laranja. Até que é fresca.'; note=460},
    @{bites=@(17,26,35); finish=53; crumbs='#AE83DF'; text='Uva. Sem pressa.'; note=710},
    @{bites=@(25,39,50); finish=67; crumbs='#B1D86E'; text='Essa pera estava bem macia.'; note=400}
    @{bites=@(15,24,33); finish=50; crumbs='#8FD070'; text=''; note=620},
    @{bites=@(17,27,37); finish=54; crumbs='#F2637E'; text=''; note=680},
    @{bites=@(24,37,50); finish=66; crumbs='#FFA548'; text=''; note=430},
    @{bites=@(18,29,40); finish=56; crumbs='#EF5A48'; text=''; note=520},
    @{bites=@(28,44,58); finish=76; crumbs='#FFA948'; text=''; note=330},
    @{bites=@(20,30,40); finish=58; crumbs='#FFE27A'; text=''; note=590},
    @{bites=@(20,32,44); finish=60; crumbs='#8FD070'; text=''; note=560},
    @{bites=@(24,38,52); finish=70; crumbs='#F09A55'; text=''; note=380},
    @{bites=@(28,44,60); finish=78; crumbs='#D9A066'; text=''; note=350},
    @{bites=@(18,28,38); finish=54; crumbs='#C24670'; text=''; note=640}
)

function Set-SlimeFruitBite([int]$bite) {
    $fruitView.Child=New-WorldFruitArt $q.fruitColor $bite
}

function Complete-SlimeMeal([int]$fruit) {
    if (-not $q.fruit) { return }
    $q.fruit=$false; $fsc.ScaleX=1; $fsc.ScaleY=1
    Step-SlimeMealHunger $fruit ([bool]$q.twinBite)
    $q.twinBite=$false
    $q.fedAt=[DateTime]::Now.AddMinutes(-3*$q.hunger)
    $q.fruitMemory[$fruit]++
    Mood 6; Add-Experience 5; Save-State
    Refresh-World
}

function Start-SlimeTrip {
    if ($q.fixed -or $q.reducedMotion -or $q.quiet -or $perch.On -or $q.pomo -eq 'work' -or
        $q.toy -or $q.blenderOpen) { return $false }
    $site=$q.routine.Plan($mind,$q.x,$minX,$maxX)
    if ($site -lt 0) { return $false }
    $mind.Target=[int][math]::Floor(16*$q.routine.Destination/$sw)
    $q.hops=$q.routine.Hops
    $q.dir=[math]::Sign($q.routine.Destination-$q.x)
    $q.hopV=if ($q.hops -eq 2) { 7.5 } else { 10.5 }
    $q.hopVx=5.0
    return $true
}

function Get-SlimeSleepSpot {
    $q.nestSite=-1
    if ($q.fixed -or $q.reducedMotion) { return $q.x }
    if ($q.refuge -and $mind -and -not $perch.On -and -not $q.quiet) {
        $q.nestSite=$q.refuge.Choose()
        # Cada canto tem uma posição estável, independente de onde começou o bocejo.
        return $minX+($maxX-$minX)*(@(.14,.5,.86)[$q.nestSite])
    }
    $spot=if ($q.x -lt $sw/2) { $sw*.14 } else { $sw*.86 }
    [FX]::Clamp($q.x + ([FX]::Clamp($spot-$q.x, -90*$S, 90*$S)), $minX, $maxX)
}

function Get-SlimeFocusStatus([DateTime]$now = [DateTime]::Now) {
    if ($q.pomo -notin 'work','break','paused') { return }
    $kind=if ($q.pomo -eq 'paused') {$q.pPrevious} else {$q.pomo}
    $duration=if ($kind -eq 'break') {$q.pBreak*60} else {$q.pWorkMinutes*60}
    $remaining=if ($q.pomo -eq 'paused') {[TimeSpan]::FromTicks($q.pRemaining).TotalSeconds} else {($q.pEnd-$now).TotalSeconds}
    $seconds=[math]::Max(0.0,[math]::Ceiling($remaining))
    @{
        mode=$q.pomo; title=$(switch ($q.pomo) {'work' {'Foco'} 'break' {'Pausa'} default {'Pausado'}})
        time=('{0:00}:{1:00}' -f [math]::Floor($seconds/60),($seconds%60))
        progress=([FX]::Clamp(1-$seconds/[math]::Max(1,$duration), 0, 1))
    }
}

function New-SlimeFocusBadge {
    $stack=[Windows.Controls.StackPanel]::new()
    $line=New-SlimeLabel '' 12 '#4A3561' $true
    [void]$stack.Children.Add($line)
    $bar=[Windows.Controls.ProgressBar]::new()
    $bar.Height=3; $bar.Maximum=1; $bar.Margin=[Windows.Thickness]::new(0,4,0,0)
    $bar.Foreground=Brush '#9071B1'; $bar.Background=Brush '#E4D9EC'
    [void]$stack.Children.Add($bar)
    $card=New-SlimeCard $stack '#FCF8FF'
    $card.Width=103; $card.Padding=[Windows.Thickness]::new(8,4,8,5)
    $card.IsHitTestVisible=$false; $card.Visibility='Collapsed'
    @{card=$card; line=$line; bar=$bar}
}

function Update-SlimeFocusBadge {
    $status=Get-SlimeFocusStatus
    if ($status) {
        $focusBadge.line.Text="$($status.title)  $($status.time)"
        $focusBadge.bar.Value=$status.progress
        $focusBadge.bar.Foreground=if ($status.mode -eq 'break') {Brush '#4E9270'} else {Brush '#9071B1'}
    }
    [FX]::Vis($focusBadge.card, $null -ne $status -and $q.st -ne 'blend')
}

function Get-SlimeAirPose([double]$vertical, [double]$horizontal, [double]$height, [bool]$happy) {
    $speed = [math]::Abs($vertical)
    $stretch = [FX]::Clamp($speed*.040, 0, .60)
    $rotation = [FX]::Clamp($horizontal*0.9, -16, 16)
    if ($q.reducedMotion) { $rotation=0; $stretch*=.48 }
    $eye = if ($vertical -lt -8) { 3 } elseif ($happy) { 1 } else { 0 }
    $mouth = if ($vertical -lt -8) { 10 } elseif ($happy -and $speed -lt 7) { 3 } elseif ($speed -gt 6) { 1 } else { 0 }
    if ($q.st -eq 'fall') {
        $life.Prepare($impactForecast.Target, $impactForecast.Frames, $q.reducedMotion)
    } elseif ($vertical -lt 0 -and $height -gt 0) {
        # O salto usa a velocidade antes da gravidade e só pode pousar no suporte.
        $frames=1
        while ($height -gt 0 -and $frames -le 6) { $height+=$vertical; $vertical-=.6; $frames++ }
        $life.Prepare('floor', $frames, $q.reducedMotion)
    } else {
        $life.Prepare($null, 0, $q.reducedMotion)
    }
    $stretch+=(0.88-(1+$stretch))*$life.Brace
    $rotation*=1-$life.Brace
    @{
        stretch=1+$stretch; rotation=$rotation; eye=$eye; mouth=$mouth
        tip=$(if ($vertical -gt 0) {.14+$stretch*.7} else {.12+$stretch*.48})
        gaze=$(if ($speed -lt 2) {0} elseif ($vertical -gt 0) {-.8} else {.8})
        brow=$(if ($eye -eq 3) {1} else {0})
    }
}

function Start-SlimeLanding([double]$speed, [switch]$jump) {
    $tangent=$q.vx
    $intensity = if ($speed -lt 7) { 0 } elseif ($speed -lt 15 -or $jump) { 1 } else { 2 }
    $compression = Get-GelCompression (@(0.76,0.51,0.24)[$intensity])
    $slide=if ($jump -or $q.reducedMotion) {0} else {[FX]::Clamp($tangent*2.8, -60*$S, 60*$S)}
    $q.landing = @{intensity=$intensity; compression=$compression; length=@(13,30,66)[$intensity]; origin=$q.x; slide=$slide}
    $q.h=0; $q.vh=0; $q.vx=0; $q.spin=0; $q.sy=$compression; $q.sv=0
    $q.wob = if ($q.reducedMotion) { 0 } else { @(0.22,0.58,1.25)[$intensity] }
    $q.edge = if ($q.reducedMotion) { 0 } else { @(0.04,0.28,0.75)[$intensity] }
    if ($jump) { $q.sub=2; $q.subT=0 }
    else { Set-State (@('land','land','splat')[$intensity]) }

    if (-not $jump -or $intensity -gt 0) {
        Add-GelContact $q.x ($gy0-1) $intensity $tangent 'floor'
        Start-GelSurface 'floor' $q.x ($gy0-1) $intensity $tangent
        Invoke-GelDistress $intensity 'floor'
    }
    if (-not $q.reducedMotion -and $intensity -gt 0) {
        $count = if ($intensity -eq 2) { [math]::Min(12,[int](9*$gelResponse[$q.gelIntensity])) } else { 3 }
        Droplets $count $q.x ($gy0 - 4*$S) ($splashBrush.Clone()) ($intensity -eq 2) $false ([FX]::Clamp($tangent*.26, -4, 4))
        Ring $q.x ($gy0 - 2) $splashLight ((37 + 34*$intensity)*$S) .18
    }
    if ($intensity -eq 2) { Mood (-6) }
}

function Get-SlimeLandingPose([int]$frame) {
    $landing = $q.landing
    $intensity = $landing.intensity
    $pause = @(2,5,12)[$intensity]
    $progress = [FX]::Clamp(($frame-$pause)/($landing.length-$pause), 0, 1)
    $ease = $progress*$progress*(3-2*$progress)
    $bounce = if ($q.reducedMotion) { 0 } else { [math]::Sin($progress*4*[math]::PI)*(1-$progress)*@(0.11,0.29,0.43)[$intensity] }
    if ($intensity -eq 2 -and $progress -lt .45 -and -not $q.reducedMotion) {
        $bounce+=.4*[math]::Sin([math]::PI*($progress/.45))
    }
    @{
        stretch=([FX]::Clamp($landing.compression + (1-$landing.compression)*$ease + $bounce, .14, 1.36))
        eye=$(if ($progress -lt .16 -and $intensity -eq 2) { 4 } elseif ($progress -lt .28) { 2 } else { 0 })
        mouth=$(if ($progress -lt .35) { 2 } elseif ($intensity -eq 2 -and $progress -lt .75) { 1 } else { 0 })
        gaze=$(if ($progress -lt .35) { .7 } else { 0 })
        slideProgress=(1-[math]::Pow(1-([FX]::Clamp($frame/20, 0, 1)),3))
    }
}

$slimeMorphs = @(
    @{change=15; end=34; coil=.68; reveal=1.15; color='#D9FFF2'; sound=460; text='De volta ao normal.'},
    @{change=23; end=58; coil=.60; reveal=1.20; color='#B58CFF'; sound=590; text='Mágica barata.'},
    @{change=19; end=62; coil=.78; reveal=1.12; color='#A9F5D5'; sound=780; text='Brilho excessivo, eu sei.'},
    @{change=27; end=61; coil=1.12; reveal=1.38; color='#FF9B59'; sound=195; text='Rugido. Satisfeito?'},
    @{change=18; end=57; coil=.60; reveal=1.34; color='#FFC6EC'; sound=670; text='Sim, um unicórnio. Prossiga.'},
    @{change=25; end=65; coil=.94; reveal=1.07; color='#BDE8FF'; sound=310; text='Buu. Assustador, não?'},
    @{change=31; end=61; coil=.42; reveal=1.31; color='#FFD699'; sound=395; text='Virei cogumelo. Segue o dia.'}
)

function Get-SlimeMorphPose([int]$form, [int]$frame) {
    $profile = $slimeMorphs[$form]
    $before = $frame -lt $profile.change
    $progress = if ($before) { $frame/$profile.change } else { [FX]::Clamp(($frame-$profile.change)/($profile.end-$profile.change), 0, 1) }
    $ease = $progress*$progress*(3-2*$progress)
    $stretch = if ($before) { 1+($profile.coil-1)*$ease } else { 1+($profile.reveal-1)*(1-$ease) }
    $lift = 0; $spin = 0; $arm = 0; $opacity = 1
    if (-not $q.reducedMotion) {
        switch ($form) {
            1 { $arm=.25+.75*$ease; $stretch += .08*[math]::Sin($progress*6.28) }
            2 { $lift=if ($before) { 5*$ease } else { 5*(1-$ease)+18*[math]::Sin([math]::PI*$ease) }; $arm=.6 }
            3 { $stretch += $(if ($before) { .14*$ease } else { -.23*[math]::Sin([math]::PI*$ease) }) }
            4 { $spin = if ($before) { -10*$ease } else { -10*(1-$ease)+20*[math]::Sin(2*[math]::PI*$ease) }; $lift=if ($before) {0} else {14*[math]::Sin([math]::PI*$ease)} }
            5 { $opacity = if ($before) {1-.74*$ease} else {.26+.74*$ease}; $lift=if ($before) {9*$ease} else {9*(1-$ease)+7*[math]::Sin([math]::PI*$ease)} }
            6 { if (-not $before) { $stretch += .24*[math]::Sin($ease*3*[math]::PI)*(1-$ease) } }
        }
    } else {
        $stretch=1+($stretch-1)*.57
    }
    @{
        stretch=$stretch; lift=$lift; spin=$spin; arm=$arm; opacity=$opacity
        eye=$(if ($before -and $form -eq 3) {2} elseif ($before) {0} elseif ($form -in 1,2,4,6) {1} else {3})
        mouth=$(if ($before -and $form -eq 3) {5} elseif ($before) {1} elseif ($form -eq 3) {10} else {3})
    }
}

function Show-SlimeMorphReveal([int]$form, [double]$x, [double]$ground) {
    $profile = $slimeMorphs[$form]
    $cols = $formCols[$form]
    $y = $ground - 15*$S
    if (-not $q.reducedMotion) {
        $count = @(7,11,12,10,12,9,11)[$form]
        for ($i=0; $i -lt $count; $i++) {
            $angle = 2*[math]::PI*$i/$count
            $fan = [math]::Cos($angle)
            $rise = [math]::Sin($angle)
            $color = $cols[$i % $cols.Count]
            switch ($form) {
                1 { $motes.Add($x+10*$S, $y-6*$S, 2.8*$fan, 2.8*$rise, 31, 5, $color, .035, $true) }
                2 { $motes.Add($x+($i%2*2-1)*6*$S, $y, 2.2*$fan, -1.6-[math]::Abs($rise)*2, 38, 4, $color, .018, $i%3 -eq 0) }
                3 { $motes.Add($x, $y, 3.7*$fan, -1.4+1.6*$rise, 28, 6, $color, .052, $false) }
                4 { $motes.Add($x+8*$S*$fan, $y-5*$S, 3.0*$fan, -2.1+[math]::Abs($rise), 36, 5, $color, .026, $true) }
                5 { $motes.Add($x+11*$S*$fan, $ground-6*$S, $fan*.7, -1.1-[math]::Abs($rise), 39, 6, $color, -.012, $false) }
                6 { $motes.Add($x+9*$S*$fan, $y, $fan*.8, -.8-[math]::Abs($rise)*1.8, 50, 4, $color, .009, $i%4 -eq 0) }
                default { $motes.Add($x, $y, 2.4*$fan, 2.2*$rise, 26, 4, $color, .035, $false) }
            }
        }
        Ring $x ($ground-2) $profile.color (30*$S) .19
    }
    Play-SlimeSound $profile.sound
    Say $profile.text 90
}

function New-WallImpact([int]$side, [double]$y, [int]$strength) {
    @{
        side = $side; strength = $strength
        top = $y; bottom = $y; drawnTop = -100; drawnBottom = -100; drawnScale = 0
        opacity = @(0.22,0.42,0.64)[$strength]; width = @(3.5,6,10)[$strength]
        pull = 0.0; threadStart = $y; nextDrip = 0
        trace=[Collections.Generic.List[Windows.Point]]::new()
        traceCount=0
        fill = $splashBrush.Clone(); highlight = $splashLight.Clone(); outline = $splashEdge.Clone()
    }
}

function Add-WallDrop([double]$x, [double]$y, [double]$vx, [double]$vy) {
    if ($drops.Count -ge 65) { return }
    $drop = [Windows.Shapes.Ellipse]::new()
    $drop.Width = (2 + $rnd.NextDouble()*2)*$S
    $drop.Height = $drop.Width * 1.4
    $drop.Fill = $q.wallImpact.fill
    $drop.Stroke = $q.wallImpact.highlight
    $drop.StrokeThickness = 0.6
    $drop.IsHitTestVisible = $false
    $drop.RenderTransformOrigin=[Windows.Point]::new(.5,.5)
    $turn=[Windows.Media.RotateTransform]::new(); $drop.RenderTransform=$turn
    $x = [FX]::Clamp($x - $drop.Width/2, 0, $sw - $drop.Width)
    [Windows.Controls.Canvas]::SetLeft($drop,$x)
    [Windows.Controls.Canvas]::SetTop($drop,$y)
    [void]$cv.Children.Add($drop)
    [void]$drops.Add(@{el=$drop; x=$x; y=$y; vx=$vx; vy=$vy; life=55; ret=$false; on=$false; gelWidth=$drop.Width; gelTurn=$turn; flat=$false})
}

function Add-CeilingDrip([double]$x, [double]$y) {
    if ($drops.Count -ge 65) { return }
    $drop=[Windows.Shapes.Ellipse]::new()
    $drop.Width=2.5*$S; $drop.Height=3.7*$S
    $drop.Fill=$splashBrush.Clone(); $drop.IsHitTestVisible=$false
    $left=[FX]::Clamp($x-$drop.Width/2, 0, $sw-$drop.Width)
    [Windows.Controls.Canvas]::SetLeft($drop,$left)
    [Windows.Controls.Canvas]::SetTop($drop,$y)
    [void]$cv.Children.Add($drop)
    [void]$drops.Add(@{el=$drop; x=$left; y=$y; vx=0.0; vy=0.4; life=80; ret=$false; on=$false})
}

function Update-WallGel([double]$bodyX, [double]$bodyY) {
    $impact = $q.wallImpact
    $wallThread.Data = $null
    if (-not $impact) { return }
    if ($q.st -eq 'wall') {
        $impact.top = [math]::Min($impact.top,$bodyY)
        $impact.bottom = [math]::Max($impact.bottom,$bodyY)
        $offset=if ($impact.side -lt 0) {$bodyX} else {$sw-$bodyX}
        $point=[Windows.Point]::new(([FX]::Clamp($offset*.28, 0, 10*$S)),$bodyY)
        $trace=$impact.trace
        if (-not $trace.Count -or ($point-$trace[$trace.Count-1]).Length -ge 2.5*$S) {
            if ($trace.Count -ge 64) {
                for ($i=$trace.Count-2; $i -gt 0; $i-=2) { $trace.RemoveAt($i) }
            }
            $trace.Add($point)
            $impact.traceCount++
        }
    } else { $impact.opacity *= 0.986 }
    if ($impact.opacity -lt 0.012) {
        $q.wallImpact = $null
        $wallTrail.Data = $null; $wallShine.Data = $null
        return
    }

    if ([math]::Abs($impact.drawnTop - $impact.top) -ge 1 -or
        [math]::Abs($impact.drawnBottom - $impact.bottom) -ge 1 -or $impact.drawnScale -ne $S -or
        $impact.drawnTraceCount -ne $impact.traceCount) {
        $anchor=if ($impact.contactY) {$impact.contactY} else {$impact.top}
        $top = [math]::Max(0.0,$anchor - (6 + $impact.strength*3)*$S)
        $bottom = [math]::Min($gy0,$anchor + (6+$impact.strength*3)*$S)
        $length = $bottom - $top
        $width = $impact.width*$S*$gelResponse[$q.gelIntensity]
        $lip = $top + $length*0.25
        $middle = [FX]::Clamp($top + $length*0.56 + $impact.skew*.22, $lip, $bottom-$length*.17)
        $shape = [Windows.Media.StreamGeometry]::new()
        $pen = $shape.Open()
        $pen.BeginFigure([Windows.Point]::new(0,$top),$true,$true)
        $pen.BezierTo([Windows.Point]::new($width,$top),[Windows.Point]::new($width,$lip),[Windows.Point]::new($width*0.62,$lip),$true,$false)
        $pen.BezierTo([Windows.Point]::new($width*0.21,$middle),[Windows.Point]::new($width*0.81,$middle),[Windows.Point]::new($width*0.39,$middle + $length*0.16),$true,$false)
        $pen.BezierTo([Windows.Point]::new($width*0.29,$bottom),[Windows.Point]::new($width*0.12,$bottom),[Windows.Point]::new(0,$bottom),$true,$false)
        $pen.Close()
        $shine = [Windows.Media.LineGeometry]::new([Windows.Point]::new($width*0.47,$lip),[Windows.Point]::new($width*0.27,$middle))
        if ($impact.trace.Count -ge 2) {
            $wet=[Windows.Media.StreamGeometry]::new()
            $tip=$wet.Open()
            $last=$impact.trace.Count-1
            $outline=[Collections.Generic.List[Windows.Point]]::new()
            for ($pass=0; $pass -lt 2; $pass++) {
                for ($i=0; $i -le $last; $i++) {
                    $j=if ($pass -eq 0) {$i} else {$last-$i}
                    $p=$impact.trace[$j]
                    $radius=$width*(.18+.47*$j/[math]::Max(1,$last))
                    $radius*=.82+.18*[math]::Sin($j*1.6)
                    $x=if ($pass -eq 0) {[math]::Max(0.0,$p.X-$radius*.40)} else {$p.X+$radius}
                    $outline.Add([Windows.Point]::new($x,$p.Y))
                }
            }
            Add-GelSmoothContour $tip $outline
            $tip.Close()
            $merged=[Windows.Media.GeometryGroup]::new(); $merged.FillRule='Nonzero'
            [void]$merged.Children.Add($shape); [void]$merged.Children.Add($wet)
            $shape=$merged
            if ($impact.trace.Count -gt 3) {
                $shiny=[Windows.Media.StreamGeometry]::new(); $line=$shiny.Open()
                for ($i=1; $i -lt $impact.trace.Count-1; $i+=3) {
                    $p=$impact.trace[$i]; $next=$impact.trace[$i+1]
                    $line.BeginFigure([Windows.Point]::new($p.X+$width*.16,$p.Y),$false,$false)
                    $line.QuadraticBezierTo([Windows.Point]::new($p.X+$width*.24,($p.Y+$next.Y)/2),[Windows.Point]::new($next.X+$width*.12,$next.Y),$true,$false)
                }
                $line.Close()
                $shines=[Windows.Media.GeometryGroup]::new()
                [void]$shines.Children.Add($shine); [void]$shines.Children.Add($shiny)
                $shine=$shines
            }
        }
        if ($impact.side -gt 0) {
            $mirror = [Windows.Media.MatrixTransform]::new(-1,0,0,1,$sw,0)
            $shape.Transform = $mirror
            $shine.Transform = $mirror
        }
        $shape.Freeze(); $shine.Freeze()
        $wallTrail.Data = $shape; $wallShine.Data = $shine
        $wallTrail.Fill = $impact.fill; $wallShine.Stroke = $impact.highlight
        $impact.drawnTop = $impact.top; $impact.drawnBottom = $impact.bottom; $impact.drawnScale = $S
        $impact.drawnTraceCount=$impact.traceCount
    }
    $wallTrail.Opacity = $impact.opacity
    $wallShine.Opacity = $impact.opacity*0.82

    $stretch = if ($q.st -eq 'peel') { $q.t / 20 } elseif ($q.st -eq 'wall' -and $q.drag) { $impact.pull / (20*$S) } else { 0 }
    if ($stretch -le 0.04 -or $stretch -ge 0.91) { return }
    $edge = if ($impact.side -lt 0) { 0.5 } else { $sw - 0.5 }
    $start = [FX]::Clamp($impact.threadStart, 0, $gy0)
    $bodyX = [FX]::Clamp($bodyX, 0, $sw)
    $bodyY = [FX]::Clamp($bodyY, 0, $gy0)
    $neck = (1 - $stretch) * 2.8*$S
    $tether = [Windows.Media.StreamGeometry]::new()
    $pen = $tether.Open()
    $pen.BeginFigure([Windows.Point]::new($edge,$start-$neck),$true,$true)
    $bend = $edge + ($bodyX-$edge)*0.65
    $pen.BezierTo([Windows.Point]::new($bend,$start),[Windows.Point]::new($bend,$bodyY-$neck/2),[Windows.Point]::new($bodyX,$bodyY-$neck),$true,$false)
    $pen.LineTo([Windows.Point]::new($bodyX,$bodyY+$neck),$true,$false)
    $pen.BezierTo([Windows.Point]::new($bend,$bodyY+$neck/2),[Windows.Point]::new($bend,$start+$neck),[Windows.Point]::new($edge,$start+$neck),$true,$false)
    $pen.Close()
    $tether.Freeze()
    $wallThread.Data = $tether; $wallThread.Fill = $impact.fill; $wallThread.Stroke = $impact.outline
    $wallThread.Opacity = 0.82
}
