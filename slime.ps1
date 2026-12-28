# Slime mascot - corpo mole (squash & stretch por mola), pula, esparrama quando cai de alto, muda de forma conforme a situacao.
# Sair pelo menu da bandeja. (MASCOTE_PREVIEW=arquivo.png gera uma folha dos sprites)
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Xaml, System.Windows.Forms
Add-Type -Path (Get-ChildItem $PSScriptRoot -Filter 'slime-*.cs').FullName -ReferencedAssemblies PresentationFramework, PresentationCore, WindowsBase, System.Xaml

$slimeDpiContext=[IntPtr]::Zero
try {
    $slimeDpiContext=[W]::SetThreadDpiAwarenessContext([IntPtr](-4))
    if ($slimeDpiContext -eq [IntPtr]::Zero) { $slimeDpiContext=[W]::SetThreadDpiAwarenessContext([IntPtr](-3)) }
} catch [System.Management.Automation.MethodInvocationException] {
    if ($_.Exception.InnerException -isnot [EntryPointNotFoundException]) { throw }
}
[AppContext]::SetSwitch('Switch.System.Windows.DoNotScaleForDpiChanges',$false)
try {
# A janela cobre a tela toda, mas quase nada se mexe: por software só a área alterada é copiada, e isso sai mais barato que pela placa de vídeo.
[Windows.Media.RenderOptions]::ProcessRenderMode='SoftwareOnly'

$S = 2; $FW = [Blob]::W; $FH = [Blob]::H; $BYr = [Blob]::BY
$wb = [Windows.Media.Imaging.WriteableBitmap]::new($FW,$FH,96,96,[Windows.Media.PixelFormats]::Pbgra32,$null)
$rc = [Windows.Int32Rect]::new(0,0,$FW,$FH)
$blob = New-Object Blob

if ($env:MASCOTE_PREVIEW) {
  $list = @(@{},@{sy=.7;eye=1;mouth=3},@{sy=1.3;sx=.88;eye=3;mouth=1;tip=.4},@{sy=.2;sx=2.2;eye=4;mouth=2;edge=1;wob=1},@{sy=.52;sx=1.39;eye=2;mouth=-1;bub=.9;blush=1},
            @{typing=1;cx=22;eyeDx=1;mouth=1;hb=1},@{sy=1.45;sx=.83;tip=.85;eye=3;mouth=1;wob=.6},@{sy=.84;sx=1.1;eye=1;mouth=3;blush=1;lean=.4},@{armR=1;armRA=.9;mouth=3;eye=0},
            @{sy=1.5;sx=.8;mouth=5;eye=2},@{sy=1.2;eye=0;mouth=1;bub=.7},@{sy=.6;sx=1.3;eye=2;mouth=0;blush=1},
            @{ball=.45;eye=3;mouth=10},@{ball=1;eye=1;mouth=3;blush=1},@{eye=5;mouth=6;blush=1;wink=1},@{eye=6;mouth=8;blush=1;bub=.5},@{eye=0;mouth=7;sy=.9},
            @{ball=.5;eye=2;mouth=1;blush=1},@{ball=1;eye=0;mouth=0;blush=1},@{ball=1;eye=3;mouth=1;blush=1},@{ball=1;eye=1;mouth=8;blush=1},
            @{form=1;eye=0;mouth=3;blush=1},@{form=2;eye=1;mouth=3;blush=1;wf=1.3},@{form=3;eye=0;mouth=0;wf=1.3},@{form=4;eye=1;mouth=3;blush=1},@{hue=1;eye=0;mouth=0},@{hue=3;eye=1;mouth=3;armR=1;armRA=1.2;bottle=7},@{form=1;armR=1;armRA=1.3;eye=1;mouth=3},@{hue=4;eye=1;mouth=3},
            @{glasses=1;eye=0;mouth=0},@{snack=1;eye=0;mouth=0},@{cap=1;eye=2;mouth=-1;sy=.8},
            @{cap=2;eye=1;mouth=3},@{cap=3;eye=0;mouth=3},@{cap=4;eye=1;mouth=3},@{cap=5;eye=0;mouth=0},@{cap=6;eye=0;mouth=3},@{cap=7;eye=1;mouth=3},@{cap=8;eye=0;mouth=0})
  $list += @(@{form=5;eye=1;mouth=3},@{form=6;eye=1;mouth=3},@{accessory=1;eye=1;mouth=3},@{accessory=2;eye=1;mouth=3})
  $rows = [math]::Ceiling($list.Count/4)
  $z = 5; $dv = [Windows.Media.DrawingVisual]::new(); [Windows.Media.RenderOptions]::SetBitmapScalingMode($dv,'NearestNeighbor')
  $dc = $dv.RenderOpen(); $dc.DrawRectangle([Windows.Media.Brushes]::SlateGray,$null,[Windows.Rect]::new(0,0,4*$FW*$z,$rows*$FH*$z))
  for ($i=0; $i -lt $list.Count; $i++) { $blob = New-Object Blob; foreach ($k in $list[$i].Keys) { $blob.$k = $list[$i][$k] }
    [void]$blob.Paint($wb); $c = $wb.Clone(); $dc.DrawImage($c, [Windows.Rect]::new(($i%4)*$FW*$z, [math]::Floor($i/4)*$FH*$z, $FW*$z, $FH*$z)) }
  $dc.Close(); $rt = [Windows.Media.Imaging.RenderTargetBitmap]::new(4*$FW*$z,$rows*$FH*$z,96,96,[Windows.Media.PixelFormats]::Pbgra32); $rt.Render($dv)
  $enc = [Windows.Media.Imaging.PngBitmapEncoder]::new(); $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($rt))
  $fs = [IO.File]::Create($env:MASCOTE_PREVIEW); $enc.Save($fs); $fs.Close(); return }

$bc = @{}
function Brush($hex) { if ($hex -is [Windows.Media.Brush]) { return $hex }; if (-not $bc.ContainsKey($hex)) { $bc[$hex] = [Windows.Media.BrushConverter]::new().ConvertFromString($hex) }; $bc[$hex] }

# ---- elementos visuais
$cv = [Windows.Controls.Canvas]::new()
$shadow = [Windows.Shapes.Ellipse]::new(); $shadow.Height = 6; $shadow.Fill = [Windows.Media.Brushes]::Black
$img = [Windows.Controls.Image]::new(); $img.Source = $wb; $img.Width=$FW*$S; $img.Height=$FH*$S; $img.Stretch='Fill'
[Windows.Media.RenderOptions]::SetBitmapScalingMode($img,'NearestNeighbor')
$rot = [Windows.Media.RotateTransform]::new(0, 32*$S, 44*$S); $scl = [Windows.Media.ScaleTransform]::new(1, 1, 32*$S, 40*$S)
$tg = [Windows.Media.TransformGroup]::new(); [void]$tg.Children.Add($scl); [void]$tg.Children.Add($rot); $img.RenderTransform = $tg
$splashBrush = [Windows.Media.SolidColorBrush]::new()
$splashLight = [Windows.Media.SolidColorBrush]::new()
$splashDark = [Windows.Media.SolidColorBrush]::new()
$splashEdge = [Windows.Media.SolidColorBrush]::new()
function Update-SplashPalette {
    if ($q.splashColor -eq $blob.SplashColor -and $q.splashHighlight -eq $blob.SplashHighlight -and
        $q.splashShadow -eq $blob.SplashShadow -and $q.splashOutline -eq $blob.SplashOutline) { return }
    $q.splashColor = $blob.SplashColor
    $q.splashHighlight = $blob.SplashHighlight
    $q.splashShadow = $blob.SplashShadow
    $q.splashOutline = $blob.SplashOutline
    $splashBrush.Color = (Brush ('#{0:X6}' -f $q.splashColor)).Color
    $splashLight.Color = (Brush ('#{0:X6}' -f $q.splashHighlight)).Color
    $splashDark.Color = (Brush ('#{0:X6}' -f $q.splashShadow)).Color
    $splashEdge.Color = (Brush ('#{0:X6}' -f $q.splashOutline)).Color
}
$wallTrail = [Windows.Shapes.Path]::new(); $wallTrail.IsHitTestVisible = $false
$wallShine = [Windows.Shapes.Path]::new(); $wallShine.IsHitTestVisible = $false; $wallShine.StrokeThickness = 1.5
$wallThread = [Windows.Shapes.Path]::new(); $wallThread.IsHitTestVisible = $false; $wallThread.StrokeThickness = 0.8
$bt = [Windows.Controls.TextBlock]::new(); $bt.FontSize=12; $bt.FontWeight='Bold'; $bt.Foreground = Brush '#222222'; $bt.TextWrapping = 'Wrap'; $bt.MaxWidth = 260
$bubble = [SpeechBubble]::new(); $bubble.Background=[Windows.Media.Brushes]::White; $bubble.Visibility='Collapsed'
$thought = [SpeechBubble]::new(); $thought.Drops=$true; $thought.Background=$bubble.Background; $thought.Width=42; $thought.Height=22; $thought.Visibility='Collapsed'
$bubble.Padding=[Windows.Thickness]::new(6,1,6,1); $bubble.BorderThickness=[Windows.Thickness]::new(1.5); $bubble.Child=$bt
$zzz = [Windows.Controls.TextBlock]::new(); $zzz.FontSize=16; $zzz.FontWeight='Bold'; $zzz.Foreground = Brush '#BFD7FF'
$stars = @(); foreach ($i in 0..2) { $tb = [Windows.Controls.TextBlock]::new(); $tb.Text = [string][char]0x2605; $tb.FontSize = 14; $tb.Foreground = Brush '#FFD84A'; $stars += $tb }
# luz do núcleo no chão: um degradê, sem efeito de desfoque
$haloInk = [Windows.Media.RadialGradientBrush]::new(); foreach ($at in 0,.45,1) { [void]$haloInk.GradientStops.Add([Windows.Media.GradientStop]::new([Windows.Media.Colors]::Transparent,$at)) }
$halo = [Windows.Shapes.Ellipse]::new(); $halo.Fill=$haloInk; $halo.IsHitTestVisible=$false; $halo.Visibility='Collapsed'
foreach ($e in $wallTrail,$wallShine,$wallThread,$shadow,$halo,$img) { [void]$cv.Children.Add($e) }; foreach ($e in $stars) { [void]$cv.Children.Add($e) }
foreach ($e in $thought,$bubble,$zzz) { [void]$cv.Children.Add($e) }
$emo = [Windows.Controls.TextBlock]::new(); $emo.FontSize=20; $emo.FontWeight='Bold'; $emo.Visibility='Collapsed'; [void]$cv.Children.Add($emo)
$lines = @(); foreach ($i in 0..3) { $r0 = [Windows.Shapes.Rectangle]::new(); $r0.Width=2; $r0.RadiusX=1; $r0.RadiusY=1; $r0.Fill=[Windows.Media.Brushes]::White; $r0.Opacity=0; $lines += $r0; [void]$cv.Children.Add($r0) }
$rings = New-Object System.Collections.ArrayList
$motes = [Motes]::new()
$mc = @(); foreach ($i in 0..1) { $e0 = [Windows.Shapes.Ellipse]::new(); $e0.Stroke = Brush '#B58CFF'; $e0.StrokeThickness = 2; $e0.StrokeDashArray = [Windows.Media.DoubleCollection]::new([double[]](3,2)); $e0.Opacity = 0; $cv.Children.Insert(0,$e0); $mc += $e0 }
$pEl = @(); foreach ($i in 0..1) { $e0 = [Windows.Shapes.Ellipse]::new(); $g0 = [Windows.Media.RadialGradientBrush]::new()
  foreach ($gs in @(@(21,10,58,0.0),@(108,59,214,0.7),@(181,140,255,1.0))) { [void]$g0.GradientStops.Add([Windows.Media.GradientStop]::new([Windows.Media.Color]::FromRgb($gs[0],$gs[1],$gs[2]), $gs[3])) }
  $e0.Fill = $g0; $e0.Stroke = Brush '#C9A8FF'; $e0.StrokeThickness = 3; $e0.Opacity = 0; $cv.Children.Insert(0,$e0); $pEl += $e0 }
$fruitEl = [Windows.Controls.Canvas]::new(); $fruitEl.Width = 24; $fruitEl.Height = 24; $fruitEl.Visibility = 'Collapsed'
$fruitView=[Windows.Controls.Viewbox]::new(); $fruitView.Width=24; $fruitView.Height=24
[void]$fruitEl.Children.Add($fruitView)
$fsc = [Windows.Media.ScaleTransform]::new(1, 1, 12, 12)
$frot=[Windows.Media.RotateTransform]::new(0,12,12)
$fruitTransform=[Windows.Media.TransformGroup]::new(); [void]$fruitTransform.Children.Add($fsc); [void]$fruitTransform.Children.Add($frot)
$fruitEl.RenderTransform=$fruitTransform; [void]$cv.Children.Add($fruitEl)
$formCols = @{ 0=@('#FFFFFF','#CFF3FF'); 1=@('#B58CFF','#FFD84A','#FFFFFF'); 2=@('#FFB8F0','#BFFFE0','#FFFFFF','#FFF2A8'); 3=@('#FF8A3D','#FFD84A','#FF5A1F'); 4=@('#FF8FB3','#A8E2FF','#FFE066','#B58CFF','#8DF0B4'); 5=@('#E9F9FF','#B9D8EC','#779CBC'); 6=@('#FF8A3D','#FFFFFF','#A8E2FF') }
$drops = New-Object System.Collections.ArrayList
[void]$cv.Children.Add($motes)

$win = [Windows.Window]::new()
$win.WindowStyle='None'; $win.AllowsTransparency=$true; $win.Background=[Windows.Media.Brushes]::Transparent
$win.Topmost=$true; $win.ShowInTaskbar=$false; $win.Content=$cv; $win.Left=0; $win.Top=0
$win.Width=[Windows.SystemParameters]::PrimaryScreenWidth; $win.Height=[Windows.SystemParameters]::PrimaryScreenHeight
$win.Add_SourceInitialized({
  $h = [Windows.Interop.WindowInteropHelper]::new($win).Handle; $q.hwnd = $h
  if ($env:MASCOTE_TEST) { $cloak = 1; if ([W]::DwmSetWindowAttribute($h, 13, [ref]$cloak, 4)) { $win.Opacity = 0 } }
  [void][W]::SetWindowLong($h,-20,([W]::GetWindowLong($h,-20) -bor 0x20 -bor 0x80 -bor 0x08000000)) })   # click-through

# ---- estado
$wa = [Windows.SystemParameters]::WorkArea; $sw = $win.Width; $gy0 = $wa.Bottom
$minX = 40; $maxX = $sw - 40
$q = @{ st=''; x=$sw*0.5; h=300.0; vh=0.0; vx=0.0; dir=1; t=0; fr=0; left=0; hops=0; sub=0; subT=0; happy=$false; hopV=9.0; hopVx=2.5
        sy=1.0; sv=0.0; lean=0.0; lv=0.0; tip=0.0; wob=0.0; edge=0.0; armR=0.0; armRA=0.0; cxs=32.0; sxv=1.0; bub=0.0
        lastKey=-9999; lastInput=0; lastHover=-9999; sayUntil=0
        pmx=0.0; pmy=0.0; pdown=$false; drag=$false; interactive=$false; dox=0.0; doy=0.0; moved=0.0; hwnd=[IntPtr]::Zero; side=0; py=0.0; trailTop=0.0; trailH=0.0; trailOp=0.0; vs=0.0; hold=0; woff=0.0; ball=0.0; bv=0.0; armL=0.0; fh=250.0; shake=0; emoUntil=0; lastStartle=-9999; nclick=0; lastClick=-9999; mood=60.0; form=0; formUntil=0; mform=1; hue=0; hueUntil=0; pcol=1; scl=1.0; spin=0.0; pA=0.0; pB=0.0; pAs=0.0; pBs=0.0; pAt=0.0; pBt=0.0; mcs=0.0; mct=0.0; wp=0.0; bottle=0; prd=$false; alerts=[System.Collections.ArrayList]::new(); atext=''; akind=''; pomo=''; pEnd=[DateTime]::MinValue; pBreak=5; waterMin=45; postMin=60; waterAt=[DateTime]::Now.AddMinutes(45); postAt=[DateTime]::Now.AddMinutes(60); greeted=$false; cap=0; glasses=0; snack=0; quiet=$false; ctx=''; ctxAt=@{}; lastErrWin=[IntPtr]::Zero; batAt=-99999; wasOff=$false; seededDl=$false; clipSeq=0; clipAt=-99999; asking=$false; dlg=$null; dtb=$null; pmd=$false; phk=$false; fruit=$false; fx=0.0; fy=0.0; fdrag=$false; hunger=0.0; growlAt=-99999; special=''; amb=''; xp=0.0; lvl=1; fedAt=[DateTime]::Now; bday=''; weather=$true; lastDay='' }
$rnd = [Random]::new()
$keys = [int[]](@(8,9,13) + (32..90) + (96..111) + (186..226))

. (Join-Path $PSScriptRoot 'slime-data.ps1')
. (Join-Path $PSScriptRoot 'slime-soul.ps1')
. (Join-Path $PSScriptRoot 'slime-voice.ps1')
. (Join-Path $PSScriptRoot 'slime-health.ps1')
. (Join-Path $PSScriptRoot 'slime-world.ps1')
. (Join-Path $PSScriptRoot 'slime-workshop.ps1')
. (Join-Path $PSScriptRoot 'slime-play.ps1')
. (Join-Path $PSScriptRoot 'slime-gel.ps1')
. (Join-Path $PSScriptRoot 'slime-twin.ps1')
. (Join-Path $PSScriptRoot 'slime-audio.ps1')
. (Join-Path $PSScriptRoot 'slime-when.ps1')
. (Join-Path $PSScriptRoot 'slime-tasks.ps1')
. (Join-Path $PSScriptRoot 'slime-meetings.ps1')
. (Join-Path $PSScriptRoot 'slime-files.ps1')
Enable-SlimeFileDrop
. (Join-Path $PSScriptRoot 'slime-body.ps1')
. (Join-Path $PSScriptRoot 'slime-brain.ps1')
. (Join-Path $PSScriptRoot 'slime-caixa.ps1')
. (Join-Path $PSScriptRoot 'slime-context.ps1')
. (Join-Path $PSScriptRoot 'slime-home.ps1')
$gel=New-GelEffects
$focusBadge=New-SlimeFocusBadge
[void]$cv.Children.Add($focusBadge.card)
# A trava é liberada pelo sistema também se o processo for interrompido.
$instancePath = Join-Path $PSScriptRoot 'slime.lock'
$instanceName = 'Local\AssistenteSlime-' + ([BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($instancePath.ToLowerInvariant()))).Replace('-', ''))
$activateEvent = [Threading.EventWaitHandle]::new($false, [Threading.EventResetMode]::AutoReset, $instanceName)
try {
    $instanceLock = [IO.File]::Open($instancePath, [IO.FileMode]::OpenOrCreate, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
} catch [IO.IOException] {
    [void]$activateEvent.Set()
    $activateEvent.Dispose()
    return
}
[SlimeSoul]::Recover($PSScriptRoot)
$blender=New-BlenderArt
$cv.Children.Insert($cv.Children.IndexOf($img),$blender.back)
$cv.Children.Insert($cv.Children.IndexOf($img)+1,$blender.front)
$q.splitMul=1.0; $q.blenderOpen=$false; $q.blenderX=80; $q.dizzyUntil=-1; $q.blendSadUntil=-1; $q.fruitFalling=$false; $q.fruitAngle=0; $q.fruitVy=0
$q.gazeX=0.0; $q.gazeY=0.0
Reset-ShakeGesture
$notesFile = Join-Path $PSScriptRoot 'notas.txt'; $remFile = Join-Path $PSScriptRoot 'lembretes.txt'; $endHour = 18
$rem = New-Object System.Collections.ArrayList; $done = @{}
foreach ($item in @(Read-SlimeData $remFile ${function:ConvertFrom-SlimeReminders})) {
    if ($null -ne $item) { [void]$rem.Add($item) }
}
$stateFile = Join-Path $PSScriptRoot 'estado.txt'
function Get-Lvl { $n = 1; foreach ($th in 20,60,130,250,400,600) { if ($q.xp -ge $th) { $n++ } }; $n }
function Save-State {
    if ($q.workshop) { $q.world.workshop=$q.workshop.Save() }
    if ($q.refuge) { $q.world.refuge=$q.refuge.Save() }
    if ($q.routine) { $q.world.routine=$q.routine.Save() }
    if ($q.refuge) {
        $q.world.goals=$q.refuge.Goals.Save()
        $q.world.stories=$q.refuge.Goals.Stories.Save()
    }
    $linesOrder = 'taskManual=' + [int]$q.taskManual
    $lines = @('version=1', ('xp=' + $q.xp.ToString([Globalization.CultureInfo]::InvariantCulture)), ('fed=' + $q.fedAt.Ticks), ('sleepy=' + [int]$q.sleepy), ('lerTela=' + [int]$q.lerTela),
        ('bday=' + $q.bday), ('weather=' + [int]$q.weather), ('last=' + $q.lastDay), ('mood=' + $q.mood.ToString([Globalization.CultureInfo]::InvariantCulture)),
        ('waterMin=' + $q.waterMin), ('postMin=' + $q.postMin), ('manualQuiet=' + [int]$q.manualQuiet), ('dormindo=' + [int]$q.dormindo), ('claude=' + [int]$q.claude), ('internet=' + [int]$q.internet), ('privacidade=' + $q.privacidade), ('contrato=' + [int]$q.contract),
        ('observeWindow=' + [int]$q.observeWindow), ('observeTyping=' + [int]$q.observeTyping), ('observeCopy=' + [int]$q.observeCopy),
        ('observeDownloads=' + [int]$q.observeDownloads), ('name=' + $q.name), ('personality=' + $q.personality), ('baseHue=' + $q.baseHue),
        ('announcedLevel=' + $q.announcedLevel), ('pomo=' + $q.pomo), ('pEnd=' + $q.pEnd.Ticks), ('pBreak=' + $q.pBreak),
        ('pRemaining=' + $q.pRemaining), ('pPrevious=' + $q.pPrevious), ('fontSize=' + $q.fontSize), ('reducedMotion=' + [int]$q.reducedMotion),
        ('taskFocusId=' + $q.taskFocusId), ('taskFocusSince=' + $q.taskFocusSince),
        ('tasks=' + (ConvertTo-Json -InputObject @($q.tasks) -Compress -Depth 4)), ('accessory=' + $q.accessory),
        ('world=' + (ConvertTo-Json $q.world -Compress -Depth 4)), ('pWorkMinutes=' + $q.pWorkMinutes),
        ('focusDefaultMinutes=' + $q.focusDefaultMinutes), ('gelIntensity=' + $q.gelIntensity), ('tone=' + $q.tone),
        ('monitor=' + $q.monitorName), ('fixed=' + [int]$q.fixed), ('position=' + ($q.x/[math]::Max(1,$sw)).ToString([Globalization.CultureInfo]::InvariantCulture)),
        ('scale=' + $q.preferredScale.ToString([Globalization.CultureInfo]::InvariantCulture)), ('contrast=' + [int]$q.highContrast),
        ('speechDuration=' + $q.speechDuration.ToString([Globalization.CultureInfo]::InvariantCulture)), ('soundVolume=' + $q.soundVolume),
        ('blendVoiceVolume=' + $q.blendVoiceVolume), ('blendEffectsVolume=' + $q.blendEffectsVolume),
        ('fruitMemory=' + ($q.fruitMemory -join ',')), ('playMemory=' + ($q.playMemory -join ',')),
        ('cycleCount=' + $q.cycleCount), ('cycleLeft=' + $q.cycleLeft), ('hatChoice=' + $q.hatChoice), ('blenderFear=' + [int]$q.blenderFear))
    Write-SlimeFile $stateFile (($lines + $linesOrder) -join [Environment]::NewLine)
}
$sv = Read-SlimeData $stateFile ${function:ConvertFrom-SlimeState}
if (-not $sv) { $sv = @{} }
$q.xp = $(if ($sv.xp) { [double]::Parse($sv.xp,[Globalization.CultureInfo]::InvariantCulture) } else { 0.0 })
$q.xp0 = $q.xp; $q.startAt = [DateTime]::Now
$q.sleepy = if ($sv.sleepy -match '^\d{1,3}$') { [math]::Min(100.0, [double]$sv.sleepy) } else { 0.0 }
$q.lerTela = $sv.lerTela -ne '0'
$q.fedAt = $(if ($sv.fed) { [DateTime]::new([int64]$sv.fed) } else { [DateTime]::Now.AddMinutes(-30) })
$q.bday = [string]$sv.bday; $q.weather = ($sv.weather -ne '0'); $q.lastDay = [string]$sv.last; $q.lvl = Get-Lvl
if ($sv.mood) { $q.mood = [FX]::Clamp([double]$sv.mood, 0, 100) }
if ($sv.ContainsKey('waterMin')) { $q.waterMin = [int]$sv.waterMin }
if ($sv.ContainsKey('postMin')) { $q.postMin = [int]$sv.postMin }
$q.waterAt = if ($q.waterMin -gt 0) { [DateTime]::Now.AddMinutes($q.waterMin) } else { [DateTime]::MaxValue }
$q.postAt = if ($q.postMin -gt 0) { [DateTime]::Now.AddMinutes($q.postMin) } else { [DateTime]::MaxValue }
$q.dormindo = ($sv.dormindo -eq '1'); $q.claude = ($sv.claude -eq '1'); $q.internet = ($sv.internet -eq '1'); $q.privacidade = if ($sv.privacidade) { $sv.privacidade } else { 'fechado' }; $q.contract = ($sv.contrato -eq '1'); $q.fuel = 1.0; $q.manualQuiet = ($sv.manualQuiet -eq '1'); $q.contextQuiet = $false; $q.quiet = $q.manualQuiet
foreach ($setting in 'observeWindow','observeTyping','observeCopy','observeDownloads') { $q[$setting] = ($sv[$setting] -ne '0') }
$q.name = if ($sv.name) { $sv.name } else { 'Slime' }
$q.personality = if ($sv.personality -in 'carinhoso','curioso','sonolento') { $sv.personality } else { 'curioso' }
$q.baseHue = if ($sv.baseHue -match '^[0-4]$') { [int]$sv.baseHue } else { 0 }
$q.hue = $q.baseHue; $q.speechPriority = 0; $q.commandSpeech = $false; $q.agenda = $null; $q.agendaList = $null
$q.announcedLevel = if ($sv.announcedLevel -match '^[1-7]$') { [int]$sv.announcedLevel } else { $q.lvl }
$q.accessory = if ($sv.accessory -match '^[0-2]$') { [int]$sv.accessory } else { 0 }
$q.hatChoice = if ($sv.hatChoice -match '^(-1|[0-8])$') { [int]$sv.hatChoice } else { -1 }
$q.blenderFear = $sv.blenderFear -eq '1'
$q.pRemaining = 0; $q.pPrevious = ''
if ($sv.pomo -in 'work','break','paused') {
    $q.pomo = $sv.pomo
    $q.pEnd = [DateTime]::new([long]$sv.pEnd)
    $q.pRemaining = [long]$sv.pRemaining
    $q.pPrevious = [string]$sv.pPrevious
}
if ($sv.pBreak) { $q.pBreak = [int]$sv.pBreak }
$q.fontSize = if ($sv.fontSize -match '^(12|16|20)$') { [int]$sv.fontSize } else { 12 }
$q.reducedMotion = $sv.reducedMotion -eq '1'
$q.world = Restore-SlimeWorld $sv.world
$q.workshop = [SlimeWorkshop]::Load($q.world.workshop,[Environment]::TickCount)
$q.refuge = [SlimeRefuge]::Load($q.world.refuge,[datetime]::UtcNow)
$q.refuge.Goals.Stories.Load($q.world.stories,$q.refuge.Goals.Now)
$q.routine = [SlimeRoutine]::Load($q.refuge,$q.world.routine)
$q.refuge.Goals.Load($q.world.goals)
$q.refuge.Goals.Enabled=$q.world.investigate -eq $true
$q.hunger = $q.routine.Hunger(([datetime]::Now-$q.fedAt).TotalMinutes)
$q.nestSite = -1
$q.pWorkMinutes = if ($sv.pWorkMinutes -match '^\d+$') { [int]$sv.pWorkMinutes } else { 25 }
$q.focusDefaultMinutes = if ($sv.focusDefaultMinutes -match '^\d{1,4}$' -and [int]$sv.focusDefaultMinutes -in 1..1440) { [int]$sv.focusDefaultMinutes } else {25}
$q.gelIntensity=if ($sv.gelIntensity -in '0','1','2') { [int]$sv.gelIntensity } else {1}
$q.tone=if ($sv.tone -in '0','1','2') { [int]$sv.tone } else {1}
$q.cycleCount = if ($sv.cycleCount -match '^[1-8]$') {[int]$sv.cycleCount} else {1}
$q.cycleLeft = if ($sv.cycleLeft -match '^[0-8]$') {[int]$sv.cycleLeft} else {1}
$q.monitorName = [string]$sv.monitor
$q.fixed = $sv.fixed -eq '1'
$q.position = if ($sv.position -match '^(0(\.\d+)?|1(\.0+)?)$') {[double]$sv.position} else {0.5}
$q.highContrast = $sv.contrast -eq '1'
$q.speechDuration = if ($sv.speechDuration -in '1','2','3') {[double]$sv.speechDuration} else {1.0}
$q.soundVolume = if ($sv.soundVolume -match '^\d+$') {[int]([FX]::Clamp([int]$sv.soundVolume, 0, 100))} else {0}
$q.blendVoiceVolume = if ($sv.blendVoiceVolume -in '0','25','50','75','100') { [int]$sv.blendVoiceVolume } else { 100 }
$q.blendEffectsVolume = if ($sv.blendEffectsVolume -in '0','25','50','75','100') { [int]$sv.blendEffectsVolume } else { 75 }
$q.fruitMemory = if ($sv.fruitMemory -match '^\d+,\d+,\d+,\d+$') { @($sv.fruitMemory -split ',' | ForEach-Object {[int]$_}) } else { @(0,0,0,0) }
$q.playMemory = if ($sv.playMemory -match '^\d+,\d+$') { @($sv.playMemory -split ',' | ForEach-Object {[int]$_}) } else { @(0,0) }
$q.tasks = [Collections.ArrayList]::new()
$q.taskManual = $sv.taskManual -eq '1'
$null = Get-SlimeUndo
if ($sv.tasks) {
    $parsedTasks = ConvertFrom-Json $sv.tasks -ErrorAction Stop
    foreach ($task in $parsedTasks) { if ($task) { Initialize-SlimeTask $task; [void]$q.tasks.Add($task) } }
}
$q.taskFocusId=[string]$sv.taskFocusId; $q.taskFocusSince=[long]$sv.taskFocusSince
if ($q.taskFocusId) {
    $linked=Get-SlimeTaskById $q.taskFocusId
    if (-not $linked -or $linked.completed -or $q.pomo -notin 'work','break','paused') {
        $q.taskFocusId=''; $q.taskFocusSince=0
    } else { Sync-SlimeTaskTime }
}
$bt.FontSize = $q.fontSize
$q.preferredScale = if ($sv.scale -in '1.5','2','2.5','3') {[double]$sv.scale} else {2}
$q.quiet = $q.manualQuiet -or $q.pomo -eq 'work'
$q.hiddenUntil = [DateTime]::MinValue; $q.nextSave = [DateTime]::Now.AddMinutes(1)
$q.nextBattery = [DateTime]::MinValue; $q.nextDownloads = [DateTime]::MinValue
if (Test-Path $remFile) { Save-SlimeReminders $remFile $rem }
$dlDir = Join-Path $env:USERPROFILE 'Downloads'; $seen = New-Object 'System.Collections.Generic.HashSet[string]'
$q.downloadEvents=@(); $q.downloadWatcher=$null
function Stop-DownloadWatcher {
    if ($q.downloadWatcher) { $q.downloadWatcher.EnableRaisingEvents=$false }
    foreach ($eventName in $q.downloadEvents) {
        Unregister-Event -SourceIdentifier $eventName -ErrorAction SilentlyContinue
        Remove-Event -SourceIdentifier $eventName -ErrorAction SilentlyContinue
    }
    if ($q.downloadWatcher) { $q.downloadWatcher.Dispose(); $q.downloadWatcher=$null }
    $q.downloadEvents=@()
}
function Update-DownloadWatcher {
    if (-not $q.observeDownloads) { if ($q.downloadWatcher) { Stop-DownloadWatcher }; return $false }
    if (-not $q.downloadWatcher -and (Test-Path -LiteralPath $dlDir)) {
        $watcher=[IO.FileSystemWatcher]::new($dlDir); $watcher.NotifyFilter=[IO.NotifyFilters]::FileName
        foreach ($eventType in 'Created','Renamed','Deleted','Error') {
            $eventName='SlimeDownloads-' + $eventType + '-' + $instanceName.GetHashCode()
            Register-ObjectEvent -InputObject $watcher -EventName $eventType -SourceIdentifier $eventName | Out-Null
            $q.downloadEvents += $eventName
        }
        $q.downloadWatcher=$watcher; $watcher.EnableRaisingEvents=$true
    }
    $changed=$false
    foreach ($eventName in $q.downloadEvents) {
        $events=@(Get-Event -SourceIdentifier $eventName -ErrorAction SilentlyContinue)
        if ($events.Count) {
            $changed=$true
            foreach ($event in $events) { Remove-Event -EventIdentifier $event.EventIdentifier -ErrorAction SilentlyContinue }
        }
    }
    return $changed
}
function Say($text, $frames, $priority = 0, $delivery = $null, [switch]$movement, [switch]$generated) {
    if ($q.commandSpeech) { $priority = 3 }
    # conversa à toa só sai se o modelo escreveu; frase pronta fica para comando e aviso
    if (-not (Test-SlimeSpeakable $priority ($generated -or $movement -or $mindFree))) { return }
    if ($cv.Visibility -eq 'Collapsed' -or [string]::IsNullOrWhiteSpace([string]$text)) { return }
    if ($q.quiet -and -not $q.commandSpeech) { return }
    if ($q.fr -le $q.sayUntil -and $priority -lt $q.speechPriority) { return }
    $mode='other'
    if ($movement) {
        if (-not $mind.MaySpeak()) { return }
        $mode='spontaneous'
    } elseif (-not (Test-SlimeSpeech $text $priority ([ref]$mode))) { return }
    if (-not $delivery) { $delivery=[guid]::NewGuid().ToString('N') }
    $joke=-1
    $sample = $priority -eq 0 -and $mode -eq 'spontaneous' -and $brain.experiment -and -not $q.dormindo -and -not $q.quiet
    if ($sample) {
        $trial = $brain.experiment
        if ($trial.lado -eq 'a') { $frames = [math]::Max(40,[int]($frames/2)) }
    }
    $bt.Text = $text; $q.sayUntil = $q.fr + $frames*$q.speechDuration; $q.speechPriority = $priority; [FX]::Vis($bubble, $true)
    $q.speechDelivery=$delivery
    Confirm-SlimeSpeech $delivery $mode $joke
    $senses.Mark('fala')
    if ($sample) {
        $curious = $brain.novelty -ge .05 -and ([DateTime]::Now-$brain.noveltyAt).TotalMinutes -lt 10
        $brain.trial = @{id=$trial.id;lado=$trial.lado;amostra=$trial.amostra;delivery=$delivery;curious=$curious;until=[DateTime]::Now.AddSeconds(60)}
    }
}
$errAt = @{}
function Log-Err([string]$where, $err) {
    $n = [DateTime]::Now
    if ($errAt.ContainsKey($where) -and ($n - $errAt[$where]).TotalSeconds -lt 60) { return }
    $errAt[$where] = $n
    try { Add-Content "$env:TEMP\slime-err.log" ("{0} [{1}] {2}" -f $q.fr, $where, $err.Exception.Message) } catch { }
}
try { $copies = Join-Path $PSScriptRoot 'cerebro\dados\copias'; if ($sv -and $sv.version) { Copy-SlimeDaily $stateFile $copies }
      Remove-SlimeOldMoments (Join-Path $PSScriptRoot 'cerebro\dados\momentos') } catch { Log-Err 'Copias' $_ }
function Set-SlimeScale([double]$scale) { $q.preferredScale = $scale; Apply-SlimeScale }
function Apply-SlimeScale {
    $script:S = $q.preferredScale * $q.splitMul
    $script:ou = $S / 2
    $img.Width=$FW*$S; $img.Height=$FH*$S
    $rot.CenterX=32*$S; $rot.CenterY=44*$S; $scl.CenterX=32*$S; $scl.CenterY=40*$S
    Set-FloorSupport
    $script:floorMinX = [math]::Min(20*$S,$sw*.4); $script:floorMaxX = $sw-$floorMinX
    $script:minX = $floorMinX; $script:maxX = $floorMaxX
    $q.x = [FX]::Clamp($q.x, $minX, $maxX)
    if ($q.blenderOpen) { Set-BlenderPosition }
    if ($q.toy) { Move-SlimeToy }
    Update-TwinScale
}
function Update-SlimeContrast {
    if ($q.highContrast) { $bubble.Background=Brush '#151B22'; $bt.Foreground=Brush '#FFFFFF' }
    else { $bubble.Background=Brush '#FFFFFF'; $bt.Foreground=Brush '#222222' }
    $thought.Background=$bubble.Background
}
function Move-SlimeMonitor([string]$deviceName) {
    $screen = [Windows.Forms.Screen]::AllScreens | Where-Object { $_.DeviceName -eq $deviceName } | Select-Object -First 1
    if (-not $screen) { $screen = [Windows.Forms.Screen]::PrimaryScreen }
    $bounds=$screen.Bounds
    $dpi=[Windows.Media.VisualTreeHelper]::GetDpi($win)
    $layout="$($screen.DeviceName)|$($bounds.X)|$($bounds.Y)|$($bounds.Width)|$($bounds.Height)|$($screen.WorkingArea.Bottom)"
    $geometry="$layout|$($dpi.DpiScaleX)|$($dpi.DpiScaleY)"
    $rect=[W+Rect]::new()
    $nativeMatches=[W]::GetWindowRect($q.hwnd,[ref]$rect) -and
        $rect.Left -eq $bounds.Left -and $rect.Top -eq $bounds.Top -and
        $rect.Right -eq $bounds.Right -and $rect.Bottom -eq $bounds.Bottom
    if ($q.monitorGeometry -eq $geometry -and $nativeMatches) { return }
    if ($q.routine -and $q.routine.Site -ge 0) { $mind.CancelEffect(); $q.routine.Cancel(); $q.hops=1 }
    $ratio=if ($q.monitorGeometry) {$q.x/[math]::Max($sw,1)} else {$q.position}
    if (-not $nativeMatches) {
        if (-not [W]::SetWindowPos($q.hwnd,[IntPtr]::Zero,$bounds.X,$bounds.Y,$bounds.Width,$bounds.Height,0x14)) { return }
        # WPF can apply the DPI-change rectangle during the first move.
        if ([W]::GetWindowRect($q.hwnd,[ref]$rect) -and ($rect.Left -ne $bounds.Left -or $rect.Top -ne $bounds.Top -or
            $rect.Right -ne $bounds.Right -or $rect.Bottom -ne $bounds.Bottom)) {
            [void][W]::SetWindowPos($q.hwnd,[IntPtr]::Zero,$bounds.X,$bounds.Y,$bounds.Width,$bounds.Height,0x14)
        }
    }
    $origin=$win.PointFromScreen([Windows.Point]::new($bounds.Left,$bounds.Top))
    $edge=$win.PointFromScreen([Windows.Point]::new($bounds.Right,$screen.WorkingArea.Bottom))
    $script:sw=[math]::Max(100,$edge.X-$origin.X)
    $script:gy0=[math]::Max(80,$edge.Y-$origin.Y)
    $script:minX=[math]::Min(20*$S,$sw*.4); $script:maxX=$sw-$minX
    $script:floorY=$gy0; $script:floorMinX=$minX; $script:floorMaxX=$maxX; $perch.On=$false; $q.ledges=$null
    $q.x=[FX]::Clamp($sw*$ratio, $minX, $maxX); $q.h=0; $q.vh=0; $q.vx=0; $q.drag=$false; $q.fdrag=$false
    $q.fx=[FX]::Clamp($q.fx, 20, $sw-20); $q.fy=$gy0-14
    $q.fruitFalling=$false
    if ($twin) { Update-TwinScale; $twin.drag=$false; $twin.pmx=$q.x; $twin.ptx=$twin.x; if ($twin.mode -eq 'held') { Set-TwinMode 'fall' 99999 } }
    $q.wallImpact=$null
    Close-SlimeToy
    Reset-GelEffects
    $wallTrail.Data=$null; $wallShine.Data=$null; $wallThread.Data=$null
    if ($q.interactionMenu) { $q.interactionMenu.IsOpen=$false }
    $q.openMenuOnRelease=$false
    $motes.Clear()
    foreach ($effects in $rings,$drops) {
        foreach ($effect in $effects) { $cv.Children.Remove($effect.el) }
        $effects.Clear()
    }
    $q.pAt=0; $q.pBt=0; $q.pAs=0; $q.pBs=0; $q.mct=0; $q.mcs=0
    if ($q.blenderOpen) {
        Set-BlenderPosition
        if ($q.st -eq 'blend') { Finish-Blending -immediate }
        else { Reset-BlenderVisual }
    }
    $dpi=[Windows.Media.VisualTreeHelper]::GetDpi($win)
    $q.monitorName=$screen.DeviceName; $q.monitorGeometry="$layout|$($dpi.DpiScaleX)|$($dpi.DpiScaleY)"
    Set-State 'idle'
}
function Play-SlimeSound([int]$frequency, [bool]$scream=$false) {
    if ($q.soundVolume -le 0 -or $q.quiet -or $q.st -eq 'blend' -or (-not $scream -and $q.lastSound -and ([DateTime]::Now-$q.lastSound).TotalMilliseconds -lt 400)) { return }
    $q.lastSound=[DateTime]::Now
    $samples=if ($scream) {9600} else {1600}; $rate=16000
    $stream=[IO.MemoryStream]::new(); $writer=[IO.BinaryWriter]::new($stream)
    $writer.Write([Text.Encoding]::ASCII.GetBytes('RIFF')); $writer.Write([int](36+$samples*2)); $writer.Write([Text.Encoding]::ASCII.GetBytes('WAVEfmt '))
    $writer.Write([int]16); $writer.Write([int16]1); $writer.Write([int16]1); $writer.Write([int]$rate); $writer.Write([int]($rate*2)); $writer.Write([int16]2); $writer.Write([int16]16)
    $writer.Write([Text.Encoding]::ASCII.GetBytes('data')); $writer.Write([int]($samples*2))
    $phase=0.0
    for ($index=0; $index -lt $samples; $index++) {
        $progress=$index/$samples
        if ($scream) {
            $pitch=$frequency*(1+.32*[math]::Sin([math]::PI*$progress)-.22*$progress+.055*[math]::Sin($progress*65))
            $phase+=2*[math]::PI*$pitch/$rate
            $voice=.65*[math]::Sin($phase)+.2*[math]::Sin(2*$phase)+.15*[math]::Sin(3*$phase)
            $value=$voice*[math]::Sin([math]::PI*$progress)*(.8+.2*[math]::Sin($progress*100))*150*$q.soundVolume
        } else { $value=[math]::Sin(2*[math]::PI*$frequency*$index/$rate)*[math]::Sin([math]::PI*$progress)*150*$q.soundVolume }
        $writer.Write([int16]$value)
    }
    $writer.Flush(); $stream.Position=0
    if ($q.soundPlayer) { $q.soundPlayer.Dispose() }
    if ($q.soundStream) { $q.soundStream.Dispose() }
    $q.soundStream=$stream; $q.soundPlayer=[Media.SoundPlayer]::new($stream); $q.soundPlayer.Play()
}
function Update-Silence {
    $wasQuiet = $q.quiet
    $q.quiet = $q.manualQuiet -or $q.contextQuiet -or $q.pomo -eq 'work' -or $q.hiddenUntil -gt [DateTime]::Now
    if ($q.pomo -eq 'work' -and -not $q.focusEffectsSuppressed) {
        $motes.Clear()
    }
    $q.focusEffectsSuppressed=$q.pomo -eq 'work'
    if ($q.quiet -and -not $wasQuiet) {
        Stop-SlimeSpeechReaction
        $q.alerts.Clear(); $q.sayUntil = -1; [FX]::Vis($bubble, $false)
        if ($q.soundPlayer) { $q.soundPlayer.Stop() }
        Stop-BlenderAudio
        if ($q.st -eq 'alert') { Set-State 'idle' }
        foreach ($item in @(Get-SlimePending $rem)) { $item.announced = $false }
    }
}
function Heart($px, $py) { $motes.Heart($px, $py, $rnd.NextDouble()-0.5) }
function Droplets($n, $px, $py, $color, $ret, $full, [double]$drift=0) {
  if ($q.reducedMotion) { return }
  for ($i=0; $i -lt $n -and $drops.Count -lt 65; $i++) {
    $e=[Windows.Shapes.Ellipse]::new(); $e.Width=(1.75+$rnd.NextDouble()*2.2)*$S; $e.Height=$e.Width*1.23
    $e.Fill=Brush $color; $e.Opacity=0.9; $e.IsHitTestVisible=$false
    [void]$cv.Children.Add($e); $a = $(if ($full) { 2*[math]::PI*$rnd.NextDouble() } else { -[math]::PI*$rnd.NextDouble() }); $sp = 2.5 + 3.5*$rnd.NextDouble()
    $e.RenderTransformOrigin=[Windows.Point]::new(.5,.5)
    $turn=[Windows.Media.RotateTransform]::new(); $e.RenderTransform=$turn
    [void]$drops.Add(@{ el=$e; x=$px; y=$py; vx=[math]::Cos($a)*$sp*1.4+$drift; vy=[math]::Sin($a)*$sp; life=60; ret=$ret; on=$false; gelWidth=$e.Width; gelTurn=$turn; flat=$false }) } }
function Set-State($new) {
  $old = $q.st
  if ($old -eq 'movement' -and $new -ne 'movement') { Stop-SlimeMovement }
  if ($q.st -eq 'blend' -and $new -ne 'blend') {
    if (-not $q.blendExitAllowed) { return }
    Reset-BlenderVisual
  }
  if ($q.st -eq 'eat' -and $new -ne 'eat' -and $q.fruit) {
    Set-SlimeFruitBite 0
    $fsc.ScaleX=1; $fsc.ScaleY=1
    Start-FruitFall ([FX]::Clamp($q.fy, 12, $floorY-14))
  }
  if ($q.st -eq 'toy' -and $new -ne 'toy') { Reset-SlimeToyRound }
  if ($old -eq 'sleep' -and $new -ne 'sleep' -and $mind -and $q.refuge.Finish($mind.S)) {
      $q.world.refuge=$q.refuge.Save()
      $q.nextSave=[datetime]::Now
  }
  if ($old -eq 'hop' -and $q.routine) { $q.routine.Cancel() }
  $impactForecast.Clear()
  $life.Prepare($null, 0, $false)
  if ($old -eq 'pensar' -and $new -ne 'pensar' -and $life) { $life.Thinking = $false }
  $q.st = $new; $q.t = 0; $q.sub = 0; $q.subT = 0; $q.happy = $false
  if ($new -notin 'inflate','float') { $q.ball = 0.0; $q.bv = 0.0 }; $q.bub = 0.0
  if ($new -ne 'portal') { $q.scl = 1.0; $q.spin = 0.0; $q.pAt = 0.0; $q.pBt = 0.0 }; if ($new -ne 'potion') { $q.bottle = 0 }; if ($new -ne 'cast') { $q.mct = 0.0 }
  if ($new -notin 'type','focus') { $q.cxs = 32.0 }
  [FX]::Vis($zzz, $new -eq 'sleep')
  switch ($new) {
    'idle'    { $q.left = 110 + $rnd.Next(200) }
    'hop'     { $q.hops = 2 + $rnd.Next(4); $q.hopV = (9 + 3*$rnd.NextDouble()) * $(if ($q.mood -lt 30 -or $q.hunger -ge 70 -or $q.sleepy -ge 70) { 0.7 } else { 1.0 }); $q.hopVx = 2 + 1.5*$rnd.NextDouble(); if ($rnd.Next(2)) { $q.dir = -$q.dir } }
    'excited' { $q.hops = 3 + $rnd.Next(3); $q.hopV = 7.5; $q.hopVx = 0; $q.happy = $true }
    'boing'   { $q.hops = 1; $q.hopV = 13; $q.hopVx = 0; $q.happy = ($q.mood -ge 30); Mood 1 }
    'wave'    { $q.left = 140 }
    'espiar'  { $q.left = 160 }
    'farejar' { $q.left = 150; if ($rnd.Next(2)) { $q.dir = -$q.dir } }
    'sacudir' { $q.left = 55 }
    'derreter' { $q.left = 230 }
    'sol'     { $q.left = 260 }
    'tremer'  { $q.left = 110 }
    'pensar'  { $q.left = 220; if ($life) { $life.Thinking = $true } }
    'ver'     { $q.left = 200 }
    'tocar'   { $q.left = 120; $q.dir = $(if ($q.x -lt ($minX+$maxX)/2) { -1 } else { 1 }) }
    'ouvir'   { $q.left = 170 }
    'provar'  { $q.left = 110 }
    'cochilar' { $q.left = 300 }
    'respirar' { $q.left = 200 }
    'entrar'  { $q.left = 30 }
    'stretch' { $q.left = 110 }
    'cast'    { $q.mct = 1.0 }
    'flutter' { $q.fh = 90 + $rnd.Next(140); $q.left = 300 + $rnd.Next(150); $q.vh = 1.0; if ($rnd.Next(2)) { $q.dir = -$q.dir } }
    'gallop'  { $q.dir = $(if ($q.x -gt $sw/2) { -1 } else { 1 }); $q.left = 120 + $rnd.Next(60) }
    'potion'  { $q.pcol = 1 + $rnd.Next(4); if ($q.pcol -eq $q.hue) { $q.pcol = 1 + ($q.pcol % 4) }; $q.bottle = @(0,11,21,7,18)[$q.pcol] }
    'portal'  { $q.pA = [FX]::Clamp($q.x + $q.dir*130, $minX, $maxX); if ([math]::Abs($q.pA - $q.x) -lt 70) { $q.pA = [FX]::Clamp($q.x - $q.dir*130, $minX, $maxX) }
                $q.pB = $(if ($q.x -lt $sw/2) { $sw*0.55 + $rnd.NextDouble()*($sw*0.4-60) } else { 60 + $rnd.NextDouble()*($sw*0.4-60) }); $q.pB = [FX]::Clamp($q.pB, $minX, $maxX); $q.pAt = 1.0; $q.pBt = 0.0 }
    'startle' { $q.hops = 1; $q.hopV = 10; $q.hopVx = 2.8; $q.happy = $false; Emo '!' '#FF5C7A' 50 }
    'giggle'  { $q.left = 80; $q.shake = 14; Mood 4; Play-SlimeSound 740; Say (@('Engraçado. Só um pouco.','Hm. Isso teve graça.','Ri por dentro, relaxa.')[$rnd.Next(3)]) 60 }
    'look'    { $q.left = 150 }
    'kiss'    { $q.left = 100 }
    'dance'   { $q.left = 260 }
    'nest'    {
        $q.nestFrom=$q.x; $q.nestTo=Get-SlimeSleepSpot
        $q.nestFrames=[math]::Max(58,[math]::Ceiling([math]::Abs($q.nestTo-$q.nestFrom)/(3*$S)))
    }
    'sleep'   {
        if ($old -eq 'nest' -and $mind -and $q.nestSite -ge 0 -and -not $q.fixed -and -not $q.reducedMotion) {
            $q.refuge.Begin($q.nestSite,$mind.S)
        }
    }
    'eat'     { $q.fruitFalling=$false; $q.fruitAngle=0; Set-SlimeFruitBite $(if ($q.twinBite) {1} else {0}) }
    'float'   { $q.fh = 140 + $rnd.Next([int][math]::Max(60, [math]::Min(300, $gy0 - 330))); $q.left = 330 + $rnd.Next(220); $q.vh = 0.5; if ($rnd.Next(2)) { $q.dir = -$q.dir } }
    'morph'   { $q.morphFrom = [int]$q.form }
    'type'    { $q.cxs = 22.0 }
    'focus'   { $q.cxs = 22.0 }
    'alert'   { if ($q.akind -eq 'water') { $q.bottle = 11 } }
  }
  Send-SlimeState $old $new }
function Start-Ceil {
  $power=[math]::Abs($q.vh); $tangent=$q.vx
  $force=if ($power -lt 6) {0} elseif ($power -lt 14) {1} else {2}
  $q.hold=0; $q.woff=$q.x-$q.pmx
  $q.vx=0; $q.vh=0; $q.sy=@(.48,.32,.20)[$force]; $q.sv=0
  $q.wob=if ($q.reducedMotion) {0} else {@(.22,.61,1.05)[$force]}
  $q.edge=@(.15,.48,.78)[$force]
  Set-State 'ceil'
  Add-GelContact $q.x 1 $force (-$tangent) 'ceil'
  Invoke-GelDistress $force 'ceil'
  $count=if ($q.reducedMotion) {0} else {@(1,4,8)[$force]}
  for ($i=0; $i -lt $count; $i++) {
      Add-CeilingDrip ($q.x+$tangent*1.9+$rnd.Next(-27,28)) (9+$rnd.Next(7))
  }
}
function Start-Wall($side) {
  $side = [int]$side
  if (Try-SlimeCross $side) { return }
  $speed = [math]::Abs($q.vx)
  $tangent=-$q.vh
  $impact = if ($speed -lt 6) { 0 } elseif ($speed -lt 14) { 1 } else { 2 }
  $q.side = $side; $q.py = [FX]::Clamp($gy0 - $q.h - 12*$S, 70, $gy0 - 50); $q.vx = 0.0; $q.vh = 0.0; $q.vs = 0.0
  $q.hold = 0; $q.woff = $q.py - $q.pmy
  $q.sy = Get-GelCompression (@(0.49,0.32,0.19)[$impact]); $q.sv = 0.0
  $q.wob = if ($q.reducedMotion) { 0 } else { @(0.26,0.7,1.25)[$impact] }
  $q.edge = @(0.18,0.47,0.78)[$impact]
  Archive-GelWallTrail
  $q.wallImpact = New-WallImpact $side $q.py $impact
  $q.wallImpact.skew=[FX]::Clamp($tangent*.46, -17, 17)
  $q.wallImpact.tangent=$tangent
  $q.wallImpact.contactY=$q.py
  Set-State 'wall'
  if ($impact -gt 0) { Mood (-3 * $impact) }
  Invoke-GelDistress $impact 'wall'
  $px=if ($side -lt 0) {1} else {$sw-1}
  Add-GelContact $px $q.py $impact ($side*$tangent) $(if ($side -lt 0) {'left'} else {'right'})
  Start-GelSurface $(if ($side -lt 0) {'left'} else {'right'}) $px $q.py $impact ($side*$tangent)
  $count = if ($q.reducedMotion) { @(0,1,2)[$impact] } else { [int](@(0,3,8)[$impact]*$gelResponse[$q.gelIntensity]) }
  for ($i = 0; $i -lt $count; $i++) {
    $angle = ($rnd.NextDouble() - 0.5) * 1.95
    $velocity = (1.6 + $rnd.NextDouble() * (1 + $impact * 1.9)) * ($S / 2)
    $px = if ($side -lt 0) { 2 } else { $sw - 2 }
    Add-WallDrop $px ($q.py + $rnd.Next(-8,9)*$S) (-$side*[math]::Cos($angle)*$velocity) ([math]::Sin($angle)*$velocity+$tangent*.22)
  }
}
function Emo($t, $c, $f) { $emo.Text = $t; $emo.Foreground = Brush $c; $q.emoUntil = $q.fr + $f }
function Add-Experience([double]$amount) {
    $oldLevel = $q.lvl
    $q.xp += $amount
    $q.lvl = Get-Lvl
    if ($q.lvl -gt $oldLevel) { Save-State }
}
function Mood($d) { Send-SlimeMood $d; $o = $q.mood; $q.mood = [FX]::Clamp($o + $d, 0, 100)
  if ($d -gt 0) { Add-Experience ($d * 0.25) }
  if ($o -lt 80 -and $q.mood -ge 80) { Emo ([string][char]0x2665) '#FF5C7A' 90 } elseif ($o -ge 25 -and $q.mood -lt 25) { Emo ([string][char]0x2026) '#9FD8FF' 120 } }
function Tear($px, $py) { if ($q.reducedMotion) { return }; $e = [Windows.Shapes.Ellipse]::new(); $e.Width=4; $e.Height=6; $e.Fill = Brush '#8FD3FF'; $e.Opacity = 0.9; [void]$cv.Children.Add($e)
  [void]$drops.Add(@{ el=$e; x=$px; y=$py; vx=0.0; vy=0.2; life=45; ret=$false; on=$false }) }
function Ring($px, $py, $color, $mw, $fl) { if ($q.reducedMotion) { return }; $e = [Windows.Shapes.Ellipse]::new(); $e.Stroke = Brush $color; $e.StrokeThickness = 3; [void]$cv.Children.Add($e)
  [void]$rings.Add(@{ el=$e; x=$px; y=$py; mw=$mw; fl=$fl; life=26 }) }
function Start-Pop {
  $cxp = $q.x; $cyp = $gy0 - $q.h - (11 + 10*$q.ball)*$S
  Droplets 10 $cxp $cyp $splashBrush $false $true; Droplets 8 $cxp $cyp $splashLight $false $true; Ring $cxp $cyp $splashLight 150 1.0
  $q.ball = 0.0; $q.sy = 0.55; $q.sv = 0.0; $q.wob = 1.0; $q.shake = 8; $q.vx = ($rnd.NextDouble()-0.5)*3; $q.vh = 1.5
  Set-State 'fall'; Say 'Estourou. Era previsível.' 45 }
function Poof($px, $py, $cols, $n) { foreach ($i in 1..$n) { $a = $rnd.NextDouble()*6.283; $sp = 1.5 + 3*$rnd.NextDouble()
  $motes.Add($px, $py, [math]::Cos($a)*$sp, [math]::Sin($a)*$sp, 30 + $rnd.Next(16), 6 + 5*$rnd.NextDouble(), $cols[$rnd.Next($cols.Count)], 0.04, $rnd.Next(3) -eq 0) } }
function Fantasy {
  $f = $rnd.Next(100)
  if ($q.form -eq 0) { if ($f -lt 50 -and $q.lvl -gt 1) { $q.mform = 1 + $rnd.Next([math]::Min(6, $q.lvl - 1)); Set-State 'morph' } elseif ($f -lt 75) { Set-State 'potion' } else { Set-State 'portal' } }
  else { if ($f -lt 60) { Set-State (@('','cast','flutter','breath','gallop','portal','spores')[$q.form]) } elseif ($f -lt 80) { Set-State 'potion' } else { Set-State 'portal' } } }
function Queue-Alert($text, $kind) {
    if (-not $q.quiet -and $q.alerts.Count -lt 20) { [void]$q.alerts.Add(@{ t=$text; k=$kind }) }
}
function Save-Rem { Save-SlimeReminders $remFile $rem }
function Add-Rem($due, $text, $recurrence = 'none', [int]$minutes=30, [switch]$Verify, [string]$Id='', [string]$PlanStep='') {
    $item = New-SlimeReminder $due $text 'scheduled' $recurrence
    $item.minutes=$minutes
    if ($Id) {
        if ($Id -notmatch '^[a-f0-9]{32}$' -or $rem.id -contains $Id) { throw 'Identificador de lembrete inválido ou repetido.' }
        $item.id=$Id
    }
    $undo = Save-SlimeUndo criar_lembrete $item.id (Get-SlimeReminderVersion $item) $PlanStep
    [void]$rem.Add($item)
    try { Save-Rem } catch { $rem.Remove($item); [IO.File]::Delete($undo); throw }
    Refresh-Agenda
    if ($Verify) {
        $saved = @(Read-SlimeData $remFile ${function:ConvertFrom-SlimeReminders} | Where-Object { $_.id -ceq $item.id })
        if ($saved.Count -eq 0) {
            $rem.Remove($item)
            [IO.File]::Delete($undo)
            Refresh-Agenda
        }
        if ($saved.Count -ne 1 -or $saved[0].due -ne $due -or $saved[0].text -cne $text -or $saved[0].status -ne 'scheduled') {
            throw 'Não foi possível verificar o lembrete gravado.'
        }
        return $item.id
    }
}
function Refresh-Agenda {
    if (-not $q.agendaList) { return }
    $findings=Get-SlimeMeetingFindings $rem
    $selected = $q.agendaList.SelectedItem
    $q.agendaList.Items.Clear()
    $active=@($rem | Where-Object { $_.status -notin 'completed','cancelled' } | Sort-Object { $_.due })
    $term=$q.agendaSearch.Text.Trim()
    foreach ($item in $active) {
        if ($term -and $item.text.IndexOf($term,[StringComparison]::CurrentCultureIgnoreCase) -lt 0) { continue }
        $state=switch ($item.status) {
            'pending' {@{label='Pendente'; fill='#FCE5ED'; ink='#78294F'}}
            'snoozed' {@{label='Adiado'; fill='#FFF1D5'; ink='#6D4D19'}}
            default {@{label='Agendado'; fill='#E1F3EB'; ink='#275842'}}
        }
        $body=[Windows.Controls.DockPanel]::new()
        $badge=New-SlimeCard (New-SlimeLabel $state.label 12 $state.ink $true) $state.fill
        $badge.BorderThickness=[Windows.Thickness]::new(0); $badge.Padding=[Windows.Thickness]::new(8,4,8,4)
        $badge.VerticalAlignment='Top'; $badge.Margin=[Windows.Thickness]::new(10,0,0,0)
        [Windows.Controls.DockPanel]::SetDock($badge,'Right'); [void]$body.Children.Add($badge)
        $text=[Windows.Controls.StackPanel]::new()
        $repeat=switch ($item.recurrence) {'daily' {' · Diário'} 'weekly' {' · Semanal'} 'weekdays' {' · Dias úteis'} default {''}}
        [void]$text.Children.Add((New-SlimeLabel $item.text 15 '#322143' $true))
        [void]$text.Children.Add((New-SlimeLabel ($item.due.ToString('dd/MM/yyyy · HH:mm')+$repeat) 12 '#5E4E70'))
        $finding=$findings[$item.id]
        if (Test-SlimeMeeting $item.text) {
            $occ=Get-SlimeMeetingOccurrence $item
            $range='Reunião · '+$occ.start.ToString('HH:mm')+'–'+$occ.end.ToString('HH:mm')+" · $($occ.minutes) min"
            [void]$text.Children.Add((New-SlimeLabel $range 12 '#275842' $true))
            if ($finding) { [void]$text.Children.Add((New-SlimeLabel $finding 12 '#943E25' $true)) }
        }
        [void]$body.Children.Add($text)
        $row=[Windows.Controls.ListBoxItem]::new()
        $row.Content=$body; $row.Tag=$item.id
        [Windows.Automation.AutomationProperties]::SetName($row,("$($item.text). $($state.label). " + $item.due.ToString('dd/MM/yyyy HH:mm') + $repeat + " $finding"))
        [void]$q.agendaList.Items.Add($row)
        if ($selected -and $selected.Tag -eq $item.id) { $q.agendaList.SelectedItem=$row }
    }
    $pending=@($active | Where-Object status -eq 'pending').Count
    $q.agendaSummary.Text="Pendentes $pending · Ativos $($active.Count)"
    $q.agendaEmpty.Text=if ($term) {'Nenhum lembrete corresponde à busca.'} else {'Sem lembretes ativos. Use Novo lembrete para agendar um aviso.'}
    [FX]::Vis($q.agendaEmpty, $q.agendaList.Items.Count -eq 0)
}
function Edit-AgendaReminder($id) {
    $item = if ($id) { $rem | Where-Object { $_.id -eq $id } | Select-Object -First 1 } else { $null }
    $dialog = [Windows.Window]::new(); $dialog.Title = if ($item) {'Editar lembrete'} else {'Novo lembrete'}
    $dialog.Width=445; $dialog.SizeToContent='Height'; $dialog.ResizeMode='NoResize'
    $dialog.Background=Brush '#F5F0FA'; $dialog.WindowStartupLocation='CenterOwner'; $dialog.Owner=$q.agenda
    $panel = [Windows.Controls.StackPanel]::new(); $panel.Margin = [Windows.Thickness]::new(16)
    [void]$panel.Children.Add((New-SlimeLabel $dialog.Title 21 '#312044' $true))
    $description = [Windows.Controls.TextBox]::new(); $description.Text = if ($item) {$item.text} else {''}
    $dueText = [Windows.Controls.TextBox]::new(); $dueText.Text = if ($item) {$item.due.ToString('dd/MM/yyyy HH:mm')} else {[DateTime]::Now.AddMinutes(15).ToString('dd/MM/yyyy HH:mm')}
    $repeat = [Windows.Controls.ComboBox]::new()
    foreach ($label in 'Uma vez','Diário','Semanal','Dias úteis') { [void]$repeat.Items.Add($label) }
    $recurrences = @('none','daily','weekly','weekdays')
    $repeat.SelectedIndex = if ($item) {[array]::IndexOf($recurrences,$item.recurrence)} else {0}
    $length=[Windows.Controls.TextBox]::new(); $length.MinHeight=28; $length.MaxLength=4
    $length.Text=if ($item) { [string]$item.minutes } else { '30' }
    $lengthLabel=New-SlimeLabel 'Duração da reunião (minutos)' 13 '#392856' $true
    $lengthLabel.Margin=[Windows.Thickness]::new(0,10,0,4)
    [Windows.Automation.AutomationProperties]::SetName($length,$lengthLabel.Text)
    $description.ToolTip='Reunião, call, daily ou 1:1 habilitam a duração e o preparo.'
    foreach ($field in @(@{title='Descrição';control=$description},@{title='Quando (15h, amanhã 9h, daqui a 2 horas ou dd/mm/aaaa hh:mm)';control=$dueText},@{title='Repetição';control=$repeat})) {
        $label=New-SlimeLabel $field.title 13 '#392856' $true
        $label.Margin=[Windows.Thickness]::new(0,10,0,4)
        $field.control.MinHeight=28
        [Windows.Automation.AutomationProperties]::SetName($field.control,$field.title)
        [void]$panel.Children.Add($label); [void]$panel.Children.Add($field.control)
    }
    [void]$panel.Children.Add($lengthLabel); [void]$panel.Children.Add($length)
    $toggleDuration={
        $display=if (Test-SlimeMeeting $description.Text) { 'Visible' } else { 'Collapsed' }
        $lengthLabel.Visibility=$display; $length.Visibility=$display
    }.GetNewClosure()
    $description.Add_TextChanged($toggleDuration); & $toggleDuration
    $errorLabel=New-SlimeLabel '' 13 '#8B2C50'
    $errorLabel.Margin=[Windows.Thickness]::new(0,9,0,0); [void]$panel.Children.Add($errorLabel)
    $save=New-SlimeButton 'Salvar'; $save.IsDefault=$true
    $back=New-SlimeButton 'Voltar'; $back.IsCancel=$true; $back.Margin=[Windows.Thickness]::new(0,0,8,0)
    $save.Add_Click({
        $date = Resolve-DueText $dueText.Text
        if ($length.Visibility -eq 'Visible' -and ($length.Text -notmatch '^[0-9]{1,4}$' -or [int]$length.Text -notin 1..1440)) {
            $errorLabel.Text='Use uma duração de 1 a 1440 minutos.'; return
        }
        if (-not $description.Text.Trim() -or $null -eq $date -or $date -le [datetime]::Now) {
            $errorLabel.Text='Preencha a descrição e um horário válido que ainda não passou.'; return
        }
        if ($repeat.SelectedIndex -eq 3 -and $date.DayOfWeek -in 'Saturday','Sunday') {
            $errorLabel.Text='Escolha um dia útil para o primeiro aviso.'; return
        }
        $dialog.DialogResult = $true
    }.GetNewClosure())
    $dialogActions=[Windows.Controls.WrapPanel]::new(); $dialogActions.HorizontalAlignment='Right'
    $dialogActions.Margin=[Windows.Thickness]::new(0,9,0,0)
    [void]$dialogActions.Children.Add($back); [void]$dialogActions.Children.Add($save)
    [void]$panel.Children.Add($dialogActions); $dialog.Content=New-SlimeCard $panel
    if ($dialog.ShowDialog() -ne $true) { return }
    $date = Resolve-DueText $dueText.Text
    $minutes=if ($length.Visibility -eq 'Visible') { [int]$length.Text } else { 30 }
    try {
        if ($item) {
            $previous = $item.Clone()
            if ($item.originalDue -ne $date) { $item.preparedAt=0 }
            $item.minutes=$minutes
            $item.text = $description.Text.Trim(); $item.due = $date; $item.originalDue = $date
            $item.status = 'scheduled'; $item.announced = $false; $item.recurrence = $recurrences[$repeat.SelectedIndex]
            try { Save-Rem } catch { foreach ($key in $previous.Keys) { $item[$key] = $previous[$key] }; throw }
        } else { Add-Rem $date $description.Text.Trim() $recurrences[$repeat.SelectedIndex] $minutes }
        Refresh-Agenda
    } catch { [void][Windows.MessageBox]::Show('Não foi possível salvar. Tente novamente.') }
}
function Open-Agenda {
    if ($q.agenda) { [void]$q.agenda.Activate(); return }
    $d = [Windows.Window]::new()
    $d.Title='Agenda do '+$q.name; $d.Width=630; $d.Height=495; $d.MinWidth=462; $d.MinHeight=365
    $d.Background=Brush '#F5F0FA'; $d.WindowStartupLocation='CenterScreen'; $d.ShowInTaskbar=$true
    $panel=[Windows.Controls.DockPanel]::new(); $panel.Margin=[Windows.Thickness]::new(16)
    $header=[Windows.Controls.DockPanel]::new(); $header.Margin=[Windows.Thickness]::new(0,0,0,12)
    $new=New-SlimeButton 'Novo lembrete'
    $new.VerticalAlignment='Center'; $new.ToolTip='Ctrl+N'
    $new.Add_Click({Edit-AgendaReminder})
    [Windows.Controls.DockPanel]::SetDock($new,'Right'); [void]$header.Children.Add($new)
    $google=New-SlimeButton 'Google Agenda'
    $google.VerticalAlignment='Center'; $google.Margin=[Windows.Thickness]::new(0,0,8,0)
    $google.ToolTip='Próximos sete dias · Somente leitura'
    $google.Add_Click({Invoke-SlimeGoogleAgenda 'ler'})
    [Windows.Controls.DockPanel]::SetDock($google,'Right'); [void]$header.Children.Add($google)
    $intro=[Windows.Controls.StackPanel]::new()
    [void]$intro.Children.Add((New-SlimeLabel 'Agenda' 24 '#312044' $true))
    $q.agendaSummary=New-SlimeLabel '' 13 '#60516F'
    [void]$intro.Children.Add($q.agendaSummary); [void]$header.Children.Add($intro)
    [Windows.Controls.DockPanel]::SetDock($header,'Top'); [void]$panel.Children.Add($header)
    $searchGroup=[Windows.Controls.StackPanel]::new()
    [void]$searchGroup.Children.Add((New-SlimeLabel 'Buscar lembretes' 13 '#392856' $true))
    $search=[Windows.Controls.TextBox]::new(); $search.ToolTip='Buscar por descrição (Ctrl+F)'; $search.Margin=[Windows.Thickness]::new(0,4,0,10)
    $search.Padding=[Windows.Thickness]::new(8,5,8,5); $search.FontSize=14; $search.BorderBrush=Brush '#CABBDD'
    [Windows.Automation.AutomationProperties]::SetName($search,'Buscar lembretes')
    [void]$searchGroup.Children.Add($search)
    $q.agendaSearch = $search
    [Windows.Controls.DockPanel]::SetDock($searchGroup,'Top'); [void]$panel.Children.Add($searchGroup)
    $buttons = [Windows.Controls.WrapPanel]::new(); $buttons.Margin = [Windows.Thickness]::new(0,10,0,0)
    [Windows.Controls.DockPanel]::SetDock($buttons,'Bottom'); [void]$panel.Children.Add($buttons)
    $q.agendaActions=@(foreach ($action in 'Editar','Adiar 10 min','Concluir','Cancelar') {
        $button=New-SlimeButton $action
        $button.Margin=[Windows.Thickness]::new(0,0,7,4); $button.IsEnabled=$false
        $button.Add_Click({
            param($sender,$eventArgs)
            $row = $q.agendaList.SelectedItem
            if (-not $row) { return }
            if ($sender.Content -eq 'Editar') { Edit-AgendaReminder $row.Tag; return }
            if ($sender.Content -eq 'Cancelar' -and [Windows.MessageBox]::Show('Cancelar este lembrete e suas futuras repetições?', 'Cancelar lembrete', 'YesNo') -ne 'Yes') { return }
            $status = switch ($sender.Content) { 'Concluir' {'completed'} 'Cancelar' {'cancelled'} default {'snoozed'} }
            try {
                [void](Set-SlimeReminderStatus $rem $row.Tag $status ([DateTime]::Now.AddMinutes(10)) $remFile)
                Refresh-Agenda
            } catch { [void][Windows.MessageBox]::Show('Não foi possível salvar o lembrete. Tente novamente.') }
        })
        [void]$buttons.Children.Add($button)
        $button
    })
    $body=[Windows.Controls.Grid]::new()
    $list=[Windows.Controls.ListBox]::new(); $q.agendaList=$list
    $list.BorderThickness=[Windows.Thickness]::new(0)
    $list.ItemContainerStyle=[Windows.Markup.XamlReader]::Parse(@'
<Style xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" TargetType="ListBoxItem">
  <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
  <Setter Property="Margin" Value="0,0,0,6"/>
  <Setter Property="Template">
    <Setter.Value>
      <ControlTemplate TargetType="ListBoxItem">
        <Border xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" x:Name="Card" Background="#FAF6FD" BorderBrush="#DED4E9" BorderThickness="1" CornerRadius="8" Padding="10">
          <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}"/>
        </Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Card" Property="Background" Value="#F0E7FA"/></Trigger>
          <Trigger Property="IsSelected" Value="True"><Setter TargetName="Card" Property="Background" Value="#E8DCF5"/><Setter TargetName="Card" Property="BorderBrush" Value="#9373B3"/></Trigger>
          <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Card" Property="BorderBrush" Value="#6D4D88"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate>
    </Setter.Value>
  </Setter>
</Style>
'@)
    [Windows.Controls.ScrollViewer]::SetHorizontalScrollBarVisibility($list,'Disabled')
    [Windows.Automation.AutomationProperties]::SetName($list,'Lembretes ativos')
    $list.Add_SelectionChanged({
        foreach ($action in $q.agendaActions) { $action.IsEnabled=$null -ne $q.agendaList.SelectedItem }
    })
    [void]$body.Children.Add($list)
    $q.agendaEmpty=New-SlimeLabel '' 14 '#615171'
    $q.agendaEmpty.TextAlignment='Center'; $q.agendaEmpty.VerticalAlignment='Center'
    $q.agendaEmpty.Margin=[Windows.Thickness]::new(15); $q.agendaEmpty.IsHitTestVisible=$false
    [void]$body.Children.Add($q.agendaEmpty)
    [void]$panel.Children.Add((New-SlimeCard $body))
    $search.Add_TextChanged({ Refresh-Agenda })
    $d.Add_PreviewKeyDown({
        param($sender,$eventArgs)
        $control=[Windows.Input.Keyboard]::Modifiers -band [Windows.Input.ModifierKeys]::Control
        if ($eventArgs.Key -eq 'Escape') { $eventArgs.Handled=$true; $q.agenda.Close() }
        elseif ($control -and $eventArgs.Key -eq 'F') { $eventArgs.Handled=$true; [void]$q.agendaSearch.Focus() }
        elseif ($control -and $eventArgs.Key -eq 'N') { $eventArgs.Handled=$true; Edit-AgendaReminder }
        elseif ($eventArgs.Key -eq 'Enter' -and $q.agendaList.IsKeyboardFocusWithin -and $q.agendaList.SelectedItem) {
            $eventArgs.Handled=$true; Edit-AgendaReminder $q.agendaList.SelectedItem.Tag
        }
    })
    $d.Add_Closed({
        $q.agenda=$null; $q.agendaList=$null; $q.agendaSearch=$null
        $q.agendaSummary=$null; $q.agendaEmpty=$null; $q.agendaActions=$null
    })
    $d.Content = $panel; $q.agenda = $d
    Refresh-Agenda; $d.Show(); [void]$d.Activate()
}
function Update-WardrobePreview {
    $ui=$q.wardrobeUI
    if (-not $ui -or $ui.forms.SelectedIndex -lt 0) { return }
    $form=$ui.forms.SelectedIndex
    for ($i=0; $i -lt $ui.rows.Count; $i++) {
        $missing=[math]::Max(0.0,[math]::Ceiling($slimeFormXP[$i]-$q.xp))
        $text=if ($missing -gt 0) {"Bloqueada · faltam $missing XP"} elseif ($i -eq $q.form) {'Em uso'} else {'Disponível'}
        if ($ui.rows[$i].status.Text -ne $text) { $ui.rows[$i].status.Text=$text; $ui.rows[$i].image.Opacity=if ($missing -gt 0) {.5} else {1} }
    }
    $ui.title.Text=$slimeFormNames[$form]; $ui.hint.Text=$slimeFormAbilities[$form]
    $ui.wear.IsEnabled=$form -lt $q.lvl
    $preview=$ui.sprite
    $preview.form=$form; $preview.hue=$ui.choices.baseHue.SelectedIndex
    $preview.cap=if ($ui.choices.hatChoice.SelectedIndex -eq 0) {$q.cap} else {$ui.choices.hatChoice.SelectedIndex-1}
    $preview.accessory=$ui.choices.accessory.SelectedIndex
    $preview.eye=0; $preview.mouth=0; $preview.blush=0; $preview.armR=0; $preview.tip=0
    $t=$ui.clock.Elapsed.TotalSeconds
    $preview.wf=if ($q.reducedMotion) {1.3} else {$t*4}
    $preview.lid=if (-not $q.reducedMotion -and $t%3.1 -lt .13) {2} else {0}
    $preview.sy=if ($q.reducedMotion) {1} else {1+.045*[math]::Sin(4*$t)}
    $ui.motion.X=0; $ui.motion.Y=0; $ui.tilt.Angle=0; $ui.image.Opacity=1; $ui.effect.Opacity=0
    if ($ui.clip) {
        $seconds=$ui.clip.Elapsed.TotalSeconds
        if ($seconds -ge 1.85) { $ui.clip=$null }
        else {
            $phase=$seconds/1.85
            $wave=[math]::Sin([math]::PI*$phase)
            $preview.eye=1; $preview.mouth=3; $preview.blush=1; $preview.lid=0
            $ui.effect.Text=@('·  ○  ·','✦      ✧','✧   ·   ✧','◆     ·','✦  ✧  ✦','◌      ○','· ✦ · ✦ ·')[$form]
            $ui.effect.Opacity=if ($q.reducedMotion) {.8} else {.86*$wave}
            if (-not $q.reducedMotion) {
                switch ($form) {
                    0 { $preview.sy=1+.3*[math]::Sin(2*[math]::PI*$phase); $ui.motion.Y=-19*$wave }
                    1 { $preview.armR=$wave; $preview.armRA=1.05+.48*$wave; $ui.tilt.Angle=-5*$wave }
                    2 { $preview.wf=$seconds*18; $ui.motion.Y=-24*$wave }
                    3 { $preview.mouth=10; $preview.eye=3; $preview.sy=1+.23*$wave; $ui.motion.X=-14*$wave }
                    4 { $ui.motion.X=19*[math]::Sin(2*[math]::PI*$phase); $ui.motion.Y=-11*[math]::Abs([math]::Sin(4*[math]::PI*$phase)) }
                    5 { $ui.image.Opacity=1-.65*$wave; $ui.motion.Y=-14*$wave }
                    6 { $preview.sy=1+.24*$wave*[math]::Cos(4*[math]::PI*$phase); $ui.motion.Y=-6*$wave }
                }
            }
        }
    }
    $preview.sx=1/[math]::Sqrt($preview.sy)
    $ui.bitmap.WritePixels($rc,$preview.Render(),$FW*4,0)
}
function New-SlimeInteractionMenu {
    $menu = [Windows.Controls.ContextMenu]::new()
    $menu.Placement = 'MousePoint'
    $menu.PlacementTarget = $img
    $menu.MinWidth = 208
    $menu.FontFamily = [Windows.Media.FontFamily]::new('Segoe UI')
    $menu.FontSize = 14
    $menu.Template = [Windows.Markup.XamlReader]::Parse(@'
<ControlTemplate xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" TargetType="ContextMenu">
  <Border CornerRadius="14" Background="#FFF8FF" BorderBrush="#BDA7D5" BorderThickness="1" Padding="6">
    <StackPanel IsItemsHost="True" KeyboardNavigation.DirectionalNavigation="Cycle"/>
  </Border>
</ControlTemplate>
'@)
    $rowTemplate = [Windows.Markup.XamlReader]::Parse(@'
<ControlTemplate xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" TargetType="MenuItem">
  <Border x:Name="row" Background="Transparent" CornerRadius="8" Padding="8,5">
    <StackPanel Orientation="Horizontal">
      <ContentPresenter ContentSource="Icon" Width="32" VerticalAlignment="Center"/>
      <ContentPresenter ContentSource="Header" VerticalAlignment="Center"/>
    </StackPanel>
  </Border>
  <ControlTemplate.Triggers>
    <Trigger Property="IsHighlighted" Value="True"><Setter TargetName="row" Property="Background" Value="#E9DDF5"/></Trigger>
    <Trigger Property="IsEnabled" Value="False"><Setter TargetName="row" Property="Opacity" Value="0.45"/></Trigger>
  </ControlTemplate.Triggers>
</ControlTemplate>
'@)
    foreach ($choice in @(
        @('🍎','Alimentar','food'), @('🎀','Trocar skin','wardrobe'), @('🌀','Liquidificador','blender'),
        @('✨','Surpresa mágica','magic'), @('🌱','Refúgio','world'), @('⭐','Colher estrelas','stars'),
        @('✂','Dividir ou juntar','split'), @('▣','Prensa de gelatina','press'), @('◆','Pinball de mesa','pinball'), @('↟','Cama elástica','trampoline'), @('🙈','Esconder','hide')
    )) {
        $item = [Windows.Controls.MenuItem]::new()
        $icon = [Windows.Controls.TextBlock]::new()
        $icon.FontFamily = [Windows.Media.FontFamily]::new('Segoe UI Emoji')
        $icon.FontSize = 17; $icon.Text = $choice[0]
        $item.Icon = $icon; $item.Header = $choice[1]; $item.Tag = $choice[2]
        $item.Foreground = Brush '#43344F'; $item.Template = $rowTemplate
        $item.Add_Click({
            param($sender,$eventArgs)
            switch ($sender.Tag) {
                'food' { if (-not $q.fruit) { Spawn-Fruit } else { Say 'A fruta está ali. Arraste até mim.' 180 1 } }
                'wardrobe' { Open-Preferences }
                'blender' { if ($q.blenderOpen) { Hide-Blender } else { Show-Blender } }
                'split' { if ($twin) { Join-Slime } else { Split-Slime } }
                'magic' { Fantasy }
                'world' { Open-World }
                'stars' { Open-StarGame }
                'hide' { Request-SlimeHide }
                { $_ -in 'press','pinball','trampoline' } { Toggle-SlimeToy $sender.Tag }
            }
        })
        [void]$menu.Items.Add($item)
    }
    return $menu
}
# A janela do Slime não recebe foco, então o WPF não vê o clique fora do menu; o laço fecha por aqui (x,y em pixels de tela).
function Close-SlimeMenuOutside([double]$x, [double]$y) {
    $menu = $q.interactionMenu
    $at = $menu.PointFromScreen([Windows.Point]::new($x, $y))
    if ($at.X -lt 0 -or $at.Y -lt 0 -or $at.X -gt $menu.ActualWidth -or $at.Y -gt $menu.ActualHeight) { $menu.IsOpen = $false }
}
function Open-SlimeInteractionMenu {
    if (-not $q.interactionMenu) { $q.interactionMenu = New-SlimeInteractionMenu }
    foreach ($item in $q.interactionMenu.Items) {
        switch ($item.Tag) {
            'food' { $item.IsEnabled = $q.st -ne 'eat' }
            'blender' { $item.Header = if ($q.blenderOpen) {'Guardar liquidificador'} else {'Liquidificador'} }
            'magic' { $item.IsEnabled = $q.st -in 'idle','hop','wave','stretch','excited','look','kiss','dance','sleep' }
            { $_ -in 'press','pinball','trampoline' } {
                $item.Header=if ($q.toy -and $q.toy.kind -eq $item.Tag) {'Guardar '+$slimeToyNames[$item.Tag].ToLowerInvariant()} else {$slimeToyNames[$item.Tag]}
            }
        }
    }
    $q.interactionMenu.IsOpen = $true
}
function Open-Preferences {
    if ($q.preferences) { [void]$q.preferences.Activate(); return }
    $d = [Windows.Window]::new(); $d.Title = 'Meu Slime'; $d.Width = 685; $d.Height = 580
    $d.MinWidth=525; $d.MinHeight=430; $d.Background=Brush '#F5F0FA'
    $d.WindowStartupLocation = 'CenterScreen'; $d.ResizeMode = 'CanResize'
    $panel=[Windows.Controls.StackPanel]::new(); $panel.Margin=[Windows.Thickness]::new(12)
    $intro=[Windows.Controls.StackPanel]::new()
    [void]$intro.Children.Add((New-SlimeLabel 'Preferências' 23 '#312044' $true))
    [void]$intro.Children.Add((New-SlimeLabel "Nível $($q.lvl) · $([int]$q.xp) XP · Humor $([int]$q.mood)% · Fome $([int]$q.hunger)%" 13 '#5E4E70'))
    $introCard=New-SlimeCard $intro '#F4EBFA'; $introCard.Margin=[Windows.Thickness]::new(0,0,0,10)
    [void]$panel.Children.Add($introCard)
    $columns=[Windows.Controls.Grid]::new()
    $stacks=@(for ($i=0; $i -lt 2; $i++) {
        [void]$columns.ColumnDefinitions.Add([Windows.Controls.ColumnDefinition]::new())
        $stack=[Windows.Controls.StackPanel]::new()
        if ($i -eq 0) { $stack.Margin=[Windows.Thickness]::new(0,0,8,0) }
        [Windows.Controls.Grid]::SetColumn($stack,$i); [void]$columns.Children.Add($stack)
        $stack
    })
    [void]$panel.Children.Add($columns)
    $groups=@{}
    foreach ($detail in @(@('Perfil e tela',0),@('Acessibilidade',0),@('Som',0),@('Privacidade',1),@('Foco e pausas',1))) {
        $group=[Windows.Controls.StackPanel]::new()
        [void]$group.Children.Add((New-SlimeLabel $detail[0] 16 '#392856' $true))
        $card=New-SlimeCard $group
        $card.Margin=[Windows.Thickness]::new(0,0,0,8)
        [void]$stacks[$detail[1]].Children.Add($card); $groups[$detail[0]]=$group
    }
    $q.wardrobeUI=New-SlimeWardrobe
    foreach ($entry in @(
        @{label='Silêncio manual'; key='manualQuiet'},
        @{label='Reagir à janela ativa'; key='observeWindow'},
        @{label='Reagir à digitação'; key='observeTyping'},
        @{label='Reagir a cópias'; key='observeCopy'},
        @{label='Avisar sobre downloads'; key='observeDownloads'},
        @{label='Reduzir partículas e tremores'; key='reducedMotion'},
        @{label='Alto contraste'; key='highContrast'},
        @{label='Ficar no canto escolhido'; key='fixed'}
    )) {
        $check = [Windows.Controls.CheckBox]::new(); $check.Content = $entry.label; $check.Tag = $entry.key; $check.IsChecked = $q[$entry.key]
        $check.Margin=[Windows.Thickness]::new(0,7,0,3); $check.FontSize=13
        $check.Foreground=Brush '#392856'
        $check.Add_Click({
            param($sender,$eventArgs)
            $key = [string]$sender.Tag
            $q[$key] = [bool]$sender.IsChecked
            if ($key -eq 'observeWindow' -and -not $q.observeWindow) { $q.contextQuiet = $false; $q.ctx = ''; $q.glasses = 0; $q.snack = 0 }
            if ($key -eq 'observeCopy') { $q.clipSeq = 0 }
            if ($key -eq 'observeTyping') { $q.lastKey = -9999 }
            if ($key -eq 'observeDownloads') { $seen.Clear(); $q.seededDl = $false; if (-not $q.observeDownloads) { Stop-DownloadWatcher } }
            if ($key -eq 'highContrast') { Update-SlimeContrast }
            $menuQuiet.Checked = $q.manualQuiet
            Update-Silence
            try { Save-State } catch { [void][Windows.MessageBox]::Show('Não foi possível salvar a preferência.') }
        })
        $groupName=if ($entry.key -like 'observe*') {'Privacidade'} elseif ($entry.key -eq 'manualQuiet') {'Som'} elseif ($entry.key -eq 'fixed') {'Perfil e tela'} else {'Acessibilidade'}
        [void]$groups[$groupName].Children.Add($check)
    }
    foreach ($entry in @(
        @{label='Nome (até 32 caracteres)'; key='name'; values=$null},
        @{label='Personalidade'; key='personality'; values=@('carinhoso','curioso','sonolento')},
        @{label='Tamanho do texto'; key='fontSize'; values=@(12,16,20)},
        @{label='Escala do Slime'; key='scale'; values=@(1.5,2.0,2.5,3.0)},
        @{label='Duração dos balões'; key='speechDuration'; values=@(1.0,2.0,3.0)},
        @{label='Intensidade das brincadeiras'; key='gelIntensity'; values=$slimeIntensities},
        @{label='Volume de som'; key='soundVolume'; values=@(0,25,50,75,100)},
        @{label='Voz do liquidificador'; key='blendVoiceVolume'; values=@(0,25,50,75,100)},
        @{label='Efeitos do liquidificador'; key='blendEffectsVolume'; values=@(0,25,50,75,100)},
        @{label='Foco em minutos'; key='focusDefaultMinutes'; values=@(15,25,30,45,60)},
        @{label='Pausa em minutos'; key='pBreak'; values=@(3,5,10,15)},
        @{label='Ciclos por sessão'; key='cycleCount'; values=@(1,2,3,4,5,6,7,8)},
        @{label='Monitor'; key='monitorName'; values=@([Windows.Forms.Screen]::AllScreens | ForEach-Object {$_.DeviceName})}
    )) {
        $groupName=switch ($entry.key) {
            {$_ -in 'fontSize','speechDuration','gelIntensity'} {'Acessibilidade'}
            {$_ -in 'soundVolume','blendVoiceVolume','blendEffectsVolume'} {'Som'}
            {$_ -in 'focusDefaultMinutes','pBreak','cycleCount'} {'Foco e pausas'}
            default {'Perfil e tela'}
        }
        $label=New-SlimeLabel $entry.label 13 '#392856'
        $label.Margin=[Windows.Thickness]::new(0,8,0,3)
        [void]$groups[$groupName].Children.Add($label)
        if ($entry.key -eq 'name') {
            $control = [Windows.Controls.TextBox]::new(); $control.Text = $q.name; $control.MaxLength = 32
            $control.Add_LostFocus({
                param($sender,$eventArgs)
                $name=$sender.Text.Trim()
                if ($name -and $name -ne $q.name) {
                    $previous=$q.name; $q.name=$name
                    try { Save-State } catch { $q.name=$previous; $sender.Text=$previous; [void][Windows.MessageBox]::Show('Não foi possível salvar o nome.') }
                }
            })
        } else {
            $control = [Windows.Controls.ComboBox]::new(); $control.Tag = $entry.key
            $values=$entry.values
            if ($entry.key -in 'soundVolume','focusDefaultMinutes','pBreak' -and $q[$entry.key] -notin $values) {
                $values=@($values+$q[$entry.key] | Sort-Object -Unique)
            }
            foreach ($value in $values) { [void]$control.Items.Add($value) }
            if ($entry.key -eq 'scale') { $control.SelectedItem = [double]$q.preferredScale }
            elseif ($entry.key -eq 'gelIntensity') { $control.SelectedIndex=$q.gelIntensity }
            else { $control.SelectedItem = $q[$entry.key] }
            $control.Add_SelectionChanged({
                param($sender,$eventArgs)
                switch ($sender.Tag) {
                    'fontSize' { $q.fontSize = [int]$sender.SelectedItem; $bt.FontSize = $q.fontSize }
                    'personality' { $q.personality = [string]$sender.SelectedItem }
                    'scale' { Set-SlimeScale ([double]$sender.SelectedItem) }
                    'speechDuration' { $q.speechDuration=[double]$sender.SelectedItem }
                    'gelIntensity' { $q.gelIntensity=[int]$sender.SelectedIndex }
                    'soundVolume' { $q.soundVolume=[int]$sender.SelectedItem; Play-SlimeSound 660 }
                    'blendVoiceVolume' { $q.blendVoiceVolume=[int]$sender.SelectedItem }
                    'blendEffectsVolume' { $q.blendEffectsVolume=[int]$sender.SelectedItem }
                    'focusDefaultMinutes' { $q.focusDefaultMinutes=[int]$sender.SelectedItem }
                    'pBreak' { $q.pBreak=[int]$sender.SelectedItem }
                    'cycleCount' { $q.cycleCount=[int]$sender.SelectedItem }
                    'monitorName' { Move-SlimeMonitor ([string]$sender.SelectedItem) }
                }
                Update-WardrobePreview
                try { Save-State } catch { [void][Windows.MessageBox]::Show('Não foi possível salvar a preferência.') }
            })
        }
        $control.MinHeight=27; $control.FontSize=13; $control.BorderBrush=Brush '#CABBDD'
        [Windows.Automation.AutomationProperties]::SetName($control,$entry.label)
        [void]$groups[$groupName].Children.Add($control)
    }
    $tabs=[Windows.Controls.TabControl]::new(); $tabs.Margin=[Windows.Thickness]::new(14)
    foreach ($section in @(@('Guarda-roupa',$q.wardrobeUI.root),@('Preferências',$panel))) {
        $tab=[Windows.Controls.TabItem]::new(); $tab.Header=$section[0]
        $scroll=[Windows.Controls.ScrollViewer]::new(); $scroll.VerticalScrollBarVisibility='Auto'; $scroll.Content=$section[1]
        $tab.Content=$scroll; [void]$tabs.Items.Add($tab)
    }
    $q.wardrobeUI.tabs=$tabs
    $q.wardrobeUI.timer=[Windows.Threading.DispatcherTimer]::new()
    $q.wardrobeUI.timer.Interval=[TimeSpan]::FromMilliseconds(65)
    $q.wardrobeUI.timer.Add_Tick({
        if ($q.preferences.IsVisible -and $q.preferences.WindowState -ne 'Minimized' -and $q.wardrobeUI.tabs.SelectedIndex -eq 0) {
            Update-WardrobePreview
        }
    })
    $d.Add_Closed({ $q.wardrobeUI.timer.Stop(); $q.preferences=$null; $q.wardrobeUI=$null })
    $d.Add_KeyDown({ param($sender,$eventArgs) if ($eventArgs.Key -eq 'Escape') { $q.preferences.Close() } })
    $d.Content=$tabs; $q.preferences=$d
    Update-WardrobePreview; $d.Show(); $q.wardrobeUI.timer.Start()
}
function Open-Notes {
    if ($q.notesWindow) { [void]$q.notesWindow.Activate(); return }
    $d = [Windows.Window]::new(); $d.Title = 'Caderno do Slime'; $d.Width = 620; $d.Height = 510; $d.WindowStartupLocation = 'CenterScreen'
    $panel = [Windows.Controls.DockPanel]::new(); $panel.Margin = [Windows.Thickness]::new(14)
    $search = [Windows.Controls.TextBox]::new(); $search.ToolTip = 'Buscar no caderno'; $search.Margin = [Windows.Thickness]::new(0,0,0,8)
    $q.notesSearch = $search; [Windows.Controls.DockPanel]::SetDock($search,'Top'); [void]$panel.Children.Add($search)
    $buttons = [Windows.Controls.WrapPanel]::new(); [Windows.Controls.DockPanel]::SetDock($buttons,'Bottom'); [void]$panel.Children.Add($buttons)
    $editor = [Windows.Controls.TextBox]::new(); $editor.AcceptsReturn = $true; $editor.TextWrapping = 'Wrap'; $editor.VerticalScrollBarVisibility = 'Auto'
    [void]$panel.Children.Add($editor)
    $editor.Text = if (Test-Path $notesFile) {[IO.File]::ReadAllText($notesFile)} else {''}
    $q.notesEditor = $editor
    $search.Add_TextChanged({
        $term = $q.notesSearch.Text
        if ($term) {
            $index = $q.notesEditor.Text.IndexOf($term,[StringComparison]::CurrentCultureIgnoreCase)
            if ($index -ge 0) { $q.notesEditor.Select($index,$term.Length); $q.notesEditor.ScrollToLine($q.notesEditor.GetLineIndexFromCharacterIndex($index)) }
        }
    })
    foreach ($action in 'Salvar','Exportar texto') {
        $button = [Windows.Controls.Button]::new(); $button.Content=$action; $button.Margin=[Windows.Thickness]::new(0,8,6,0); $button.Padding=[Windows.Thickness]::new(8)
        $button.Add_Click({
            param($sender,$eventArgs)
            try {
                if ($sender.Content -eq 'Salvar') { Write-SlimeFile $notesFile $q.notesEditor.Text }
                else {
                    $file = [Microsoft.Win32.SaveFileDialog]::new(); $file.Filter = 'Texto (*.txt)|*.txt'; $file.FileName = 'notas-slime.txt'
                    if ($file.ShowDialog() -eq $true) { [IO.File]::WriteAllText($file.FileName,$q.notesEditor.Text,[Text.UTF8Encoding]::new($true)) }
                }
            } catch { [void][Windows.MessageBox]::Show('Não foi possível gravar o caderno.') }
        })
        [void]$buttons.Children.Add($button)
    }
    $d.Add_Closed({ $q.notesWindow=$null; $q.notesSearch=$null; $q.notesEditor=$null })
    $d.Content=$panel; $q.notesWindow=$d; $d.Show()
}
function Invoke-SlimeCommand([string]$text) {
    $q.commandSpeech = $true
    try { Run-Cmd $text }
    catch { Say 'Não consegui executar o comando. Confira os dados e tente novamente.' 240 }
    finally { $q.commandSpeech = $false }
}
function Run-Cmd($t) {
  if ($t -match '^voz( teste| off)?$') { Invoke-SlimeVoiceCommand $t; return }
  if ($t -match '^alma\s+(importar|exportar)$' -and (Invoke-SlimeSoulCommand $t)) { return }
  if (Invoke-SlimeMindCommand $t) { return }
  if (Invoke-SlimeMovementCommand $t.Trim()) { return }
  if (Invoke-SlimeBrainCommand $t) { return }

  $t = $t.Trim(); if (-not $t) { return }
  if ($t -match '^(?:que horas|qual (?:é o )?horário|quando|a que horas|será que|como|posso|pode)\b') { Send-SlimeTalk $t; return }
  if ($t -match '^(?:me lembra(?:r)?|crie um lembrete|lembrete)\b' -and $t -match '\b(?:ou|talvez|se der)\b|\d(?:h|:\d\d).*\d(?:h|:\d\d)') {
    Say 'Qual é o horário e o que devo lembrar?' 240
    return
  }
  # "15h reunião" e "15h30 reunião": a partir de 7h é horário do dia; abaixo disso segue sendo "daqui a N horas"
  if ($t -match '^(\d{1,2})\s*h\s*(\d{2})\s+(.+)$' -and [int]$Matches[1] -le 23 -and [int]$Matches[2] -le 59) { $t = $Matches[1] + ':' + $Matches[2] + ' ' + $Matches[3] }
  elseif ($t -match '^(\d{1,2})\s*h\s+(.+)$' -and [int]$Matches[1] -ge 7 -and [int]$Matches[1] -le 23) { $t = $Matches[1] + ':00 ' + $Matches[2] }
  if ($t -match '^(\d+)\s*(min(?:utos?)?|m|h(?:oras?)?)?\s+(.+)$') { $n = [double]$Matches[1]; if ($Matches[2] -like 'h*') { $n *= 60 }; if ($n -lt 1 -or $n -gt 525600) { Say 'Escolha de 1 minuto a 1 ano.' 200; return }; if (-not (Add-ChatReminder ([DateTime]::Now.AddMinutes($n)) $Matches[3])) { return }; Say ('Anotado. Aviso em ' + $n + ' min.') 140 }
  elseif ($t -match '^(\d{1,2}):(\d{2})\s+(.+)$') { if ([int]$Matches[1] -gt 23 -or [int]$Matches[2] -gt 59) { Say 'Use um horário válido, de 00:00 a 23:59.' 220; return }; $dt = [DateTime]::Today.AddHours([int]$Matches[1]).AddMinutes([int]$Matches[2]); $day = 'hoje'; if ($dt -le [DateTime]::Now) { $dt = $dt.AddDays(1); $day = 'amanhã' }; if (-not (Add-ChatReminder $dt $Matches[3])) { return }; Say ('Anotado. Aviso ' + $day + ' às ' + $dt.ToString('HH:mm')+'.') 220 }
  elseif ($t -match '^anota\w*:?\s+(.+)$') {
    $line = (Get-Date -Format 'dd/MM HH:mm') + ' ' + $Matches[1]
    $previous = if (Test-Path $notesFile) {[IO.File]::ReadAllText($notesFile)} else {''}
    $updated = if ($previous) {$previous.TrimEnd("`r","`n") + [Environment]::NewLine + $line} else {$line}
    Write-SlimeFile $notesFile $updated
    if ($q.notesEditor) { $q.notesEditor.Text = $q.notesEditor.Text.TrimEnd("`r","`n") + [Environment]::NewLine + $line }
    Say 'Anotado.' 120; Emo ([string][char]0x270E) '#FFD84A' 90
  }
  elseif ($t -match '^notas$') { Open-Notes }
  elseif ($t -match '^tarefas$') { Open-Tasks }
  elseif ($t -match '^(casa|refugio|cantinho|mochila|jardim|album)$') { Open-World }
  elseif ($t -match '^estrelas$') { Open-StarGame }
  elseif ($t -match '^(esconder|ocultar|some)$') { Request-SlimeHide }
  elseif ($t -match '^(n[aã]o (?:ler|leia|olhe) (?:a )?(?:minha )?tela)$') { $q.lerTela = $false; $q.nextSave=[datetime]::Now; Say 'Não leio mais a sua tela.' 220 1 }
  elseif ($t -match '^((?:ler|leia|olhe) (?:a )?(?:minha )?tela)$') { $q.lerTela = $true; $q.nextSave=[datetime]::Now; Say 'Leio a janela em uso. Fica só neste computador.' 260 1 }
  elseif ($t -match '^outra tela$') { if (-not (Try-SlimeCross -1) -and -not (Try-SlimeCross 1)) { Say 'Só tem esta tela.' 180 1 } }
  elseif ($t -match '^(aparecer|mostrar|volta)$') { Show-Slime }
  elseif ($t -match '^liquidificador(?:\s+(on|off))?$') { if ($Matches[1] -eq 'off' -or (-not $Matches[1] -and $q.blenderOpen)) { Hide-Blender } else { Show-Blender } }
  elseif ($t -eq 'soltar' -and $q.st -eq 'blend') { Press-BlenderButton }
  elseif ($t -eq 'soltar' -and $q.st -eq 'toy') { Complete-SlimeToy }
  elseif ($t -match '^(dividir|separar|clonar)$') { Split-Slime }
  elseif ($t -match '^(juntar|unir)$') { Join-Slime }
  elseif ($t -match '^(prensa|pinball|cama(?: el[aá]stica)?)$') {
    $kind=if ($t -eq 'prensa') {'press'} elseif ($t -eq 'pinball') {'pinball'} else {'trampoline'}
    Toggle-SlimeToy $kind
  }
  elseif ($t -eq 'guardar brinquedo') { Close-SlimeToy }
  elseif ($t -match '^intensidade\s+(suave|padr[aã]o|ca[oó]tico)$') {
    $q.gelIntensity=if ($Matches[1] -eq 'suave') {0} elseif ($Matches[1] -like 'padr*') {1} else {2}
    Save-State; Say ("Intensidade: "+$slimeIntensities[$q.gelIntensity]) 105
  }
  elseif ($t -match '^(comida|fruta)$') { if (-not $q.fruit -and $q.st -ne 'eat') { Spawn-Fruit } }
  elseif ($t -match '^tom\s+(suave|normal|[aá]cido)$') {
    $q.tone = if ($Matches[1] -eq 'suave') {0} elseif ($Matches[1] -eq 'normal') {1} else {2}
    Save-State; Say ('Tom: ' + @('suave','normal','ácido')[$q.tone] + '.') 100
  }
  elseif ($t -match '^resumo(\s+(hoje|dia))?$') {
    $key = [DateTime]::Now.ToString('yyyyMMdd')
    $done = @($q.tasks | Where-Object {$_.completed -and $_.completedDay -eq $key}).Count
    $focus = if ($q.world.focusDay -eq $key) {$q.world.focusMinutes} else {0}
    $up = [int]([DateTime]::Now - $q.startAt).TotalMinutes
    Say ("Hoje: $up min ligado, +$([int]($q.xp - $q.xp0)) xp, nível $($q.lvl), $done tarefa(s), $focus min de foco, humor $([int]$q.mood).") 420 3
  }
  elseif ($t -match '^resumo\s+(on|off)$') { $q.world.summaryEnabled = $Matches[1] -eq 'on'; Save-State; Say 'Preferência do resumo salva.' 180 }
  elseif ($t -match '^revis[aã]o\s+(on|off)$') { $q.world.weeklyReview = $Matches[1] -eq 'on'; Save-State; Say 'Preferência da revisão semanal salva.' 180 }
  elseif ($t -match '^expediente\s+(\d{1,2})$') { $hour=[int]$Matches[1]; if ($hour -gt 23) { Say 'Escolha uma hora de 0 a 23.' 160; return }; $q.world.endHour=$hour; Save-State; Say 'Horário atualizado.' 180 }
  elseif ($t -match '^(lembretes|agenda)$') { Open-Agenda }
  elseif ($t -match '^(pomodoro|foco)(?:\s+(.+))?$') { $m = $(if ($Matches[2]) { Parse-Minutes $Matches[2] } else { $q.focusDefaultMinutes }); if ($null -eq $m) { Say 'Não entendi a duração. Exemplos: foco 45, foco 1h30, foco meia hora.' 220; return }; if ($m -lt 1 -or $m -gt 1440) { Say 'Escolha de 1 a 1440 minutos.' 200; return }; Start-SlimeFocus $m; Say ('Foco por ' + $m + ' min. Fico quieto.') 200 }
  elseif ($t -match '^(parar|cancelar)$') { Set-SlimeTaskLink ''; $q.pomo = ''; Update-Silence; Save-State; Refresh-Tasks; Say 'Ok, parei o pomodoro.' 120 }
  elseif ($t -match '^foco por meia hora$') { Run-Cmd 'foco 30' }
  elseif ($t -match '^pausar$' -and $q.pomo -in 'work','break') { $pauseAt=[DateTime]::Now; Sync-SlimeTaskTime $pauseAt; $q.pRemaining = [math]::Max([long]0,($q.pEnd-$pauseAt).Ticks); $q.pPrevious = $q.pomo; $q.pomo = 'paused'; Update-Silence; Save-State; Refresh-Tasks; Say 'Pausado.' 180 }
  elseif ($t -match '^retomar$' -and $q.pomo -eq 'paused') { $q.pomo = $q.pPrevious; $resumeAt=[DateTime]::Now; $q.pEnd = $resumeAt.AddTicks($q.pRemaining); if ($q.taskFocusId) { $q.taskFocusSince=$resumeAt.Ticks }; Update-Silence; Save-State; Refresh-Tasks; Say 'Retomando. Sem enrolar.' 180 }
  elseif ($t -match '^tempo$') { $focus=Get-SlimeFocusStatus; Say $(if ($focus) {"$($focus.title) · $($focus.time) restantes"} else {'Nenhuma sessão de foco em andamento.'}) 250 }
  elseif ($t -match '^pausa\s+(.+)$') { $minutes = Parse-Minutes $Matches[1]; if ($null -eq $minutes) { Say 'Não entendi a duração da pausa. Exemplo: pausa 10.' 200; return }; if ($minutes -lt 1 -or $minutes -gt 1440) { Say 'Escolha de 1 a 1440 minutos.' 160; return }; $q.pBreak = [int]$minutes; Save-State; Say 'Duração da pausa salva.' 160 }
  elseif ($t -match '^ciclos\s+([1-8])$') { $q.cycleCount=[int]$Matches[1]; Save-State; Say 'Quantidade de ciclos salva.' 160 }
  elseif ($t -match '^(?:me lembra de |me lembra )?amanh[ãa] [àa]s (\d{1,2})(?:h|:(\d{2}))\s+(.+)$') { $hour=[int]$Matches[1]; $minute=if ($Matches[2]) {[int]$Matches[2]} else {0}; if ($hour -gt 23 -or $minute -gt 59) { Say 'Horário inválido.' 160; return }; $due=[DateTime]::Today.AddDays(1).AddHours($hour).AddMinutes($minute); if (-not (Add-ChatReminder $due $Matches[3])) { return }; Say ('Anotado para amanhã, ' + $due.ToString('HH:mm') + '.') 180 }
  elseif ($t -match '^me lembra amanh[ãa]$') { Say 'Qual horário e o que devo lembrar? Digite amanhã às 19h estudar.' 320 }
  elseif ($t -match '^(agua|\u00e1gua)\s+(.+)$') { $m = Parse-Minutes $Matches[2]; if ($null -eq $m) { Say 'Não entendi o intervalo. Exemplos: água 45, água 1h, água off.' 200; return }; if ($m -gt 525600) { Say 'Intervalo muito longo.' 160; return }; $q.waterMin = [int]$m; $q.waterAt = $(if ($q.waterMin -gt 0) { [DateTime]::Now.AddMinutes($q.waterMin) } else { [DateTime]::MaxValue }); Save-State; Say ('Certo. Água a cada ' + $q.waterMin + ' min.') 120 }
  elseif ($t -match '^postura\s+(.+)$') { $m = Parse-Minutes $Matches[1]; if ($null -eq $m) { Say 'Não entendi o intervalo. Exemplos: postura 60, postura 1h, postura off.' 200; return }; if ($m -gt 525600) { Say 'Intervalo muito longo.' 160; return }; $q.postMin = [int]$m; $q.postAt = $(if ($q.postMin -gt 0) { [DateTime]::Now.AddMinutes($q.postMin) } else { [DateTime]::MaxValue }); Save-State; Say 'Certo. Vou cobrar a postura.' 120 }
  elseif ($t -match '^anivers\w*\s+(\d{1,2})/(\d{1,2})$') { $day = [int]$Matches[1]; $month = [int]$Matches[2]; if ($month -lt 1 -or $month -gt 12 -or $day -lt 1 -or $day -gt [DateTime]::DaysInMonth(2000,$month)) { Say 'Essa data não existe. Use dia/mês.' 200; return }; $q.bday = ('{0:00}/{1:00}' -f $day,$month); Save-State; Say 'Aniversário registrado. Não vou esquecer.' 160 }
  elseif ($t -match '^silencio\s+(on|off)$') { $q.manualQuiet = ($Matches[1] -eq 'on'); $menuQuiet.Checked = $q.manualQuiet; Update-Silence; Save-State; Say $(if ($q.manualQuiet) {'Modo silencioso ativado.'} else {'Silêncio manual desativado.'}) 180 }
  elseif ($t -match '^(meu slime|configuracoes|preferencias)$') { Open-Preferences }
  elseif ($t -match '^privacidade\s+(janela|digitacao|copia|downloads)\s+(on|off)$') {
    $setting = @{janela='observeWindow';digitacao='observeTyping';copia='observeCopy';downloads='observeDownloads'}[$Matches[1]]
    $q[$setting] = ($Matches[2] -eq 'on')
    if ($setting -eq 'observeWindow' -and -not $q.observeWindow) { $q.contextQuiet = $false; $q.ctx = ''; $q.glasses = 0; $q.snack = 0; Update-Silence }
    if ($setting -eq 'observeTyping') { $q.lastKey = -9999 }
    if ($setting -eq 'observeCopy') { $q.clipSeq = 0 }
    if ($setting -eq 'observeDownloads') { $seen.Clear(); $q.seededDl = $false; if (-not $q.observeDownloads) { Stop-DownloadWatcher } }
    Save-State; Say 'Preferência salva.' 180
  }
  elseif ($t -match '^nome\s+(.{1,32})$') { $q.name = $Matches[1]; Save-State; Say ('Agora me chamo ' + $q.name + '. Se insiste.') 180 }
  elseif ($t -match '^personalidade\s+(carinhoso|curioso|sonolento)$') { $q.personality = $Matches[1]; Save-State; Say 'Personalidade trocada. Veremos se dura.' 180 }
  elseif ($t -match '^cor\s+(verde|azul|roxo|rosa|amarelo)$') { $q.baseHue = @{verde=0;azul=1;roxo=2;rosa=3;amarelo=4}[$Matches[1]]; $q.hue = $q.baseHue; $q.hueUntil = 0; Save-State; Say 'Cor nova. A anterior já estava gasta.' 180 }
  elseif ($t -match '^texto\s+(12|16|20)$') { $q.fontSize = [int]$Matches[1]; $bt.FontSize = $q.fontSize; Save-State; Say 'Tamanho do texto atualizado.' 180 }
  elseif ($t -match '^movimento\s+(reduzido|normal)$') { $q.reducedMotion = ($Matches[1] -eq 'reduzido'); Save-State; Say 'Preferência de movimento salva.' 180 }
  elseif ($t -match '^tamanho\s+(pequeno|normal|grande|gigante)$') { Set-SlimeScale (@{pequeno=1.5;normal=2;grande=2.5;gigante=3}[$Matches[1]]); Save-State; Say 'Tamanho ajustado.' 160 }
  elseif ($t -match '^contraste\s+(on|off)$') { $q.highContrast=$Matches[1] -eq 'on'; Update-SlimeContrast; Save-State; Say 'Contraste atualizado.' 180 }
  elseif ($t -match '^balao\s+(1|2|3)$') { $q.speechDuration=[double]$Matches[1]; Save-State; Say 'Duração atualizada.' 180 }
  elseif ($t -match '^som\s+(\d{1,3})$') { if ([int]$Matches[1] -gt 100) { Say 'Escolha de 0 a 100.' 160; return }; $q.soundVolume=[int]$Matches[1]; Save-State; Play-SlimeSound 660; Say 'Volume atualizado.' 180 }
  elseif ($t -match '^fixar\s+(on|off)$') { $q.fixed=$Matches[1] -eq 'on'; Save-State; Say 'Posição atualizada.' 180 }
  elseif ($t -match '^memorias\s+limpar(\s+agora)?$') { Reset-SlimeRoutine; $q.playMemory=@(0,0); $q.blenderFear=$false; Save-State; Say 'Memórias de preferências limpas.' 180 }
  elseif ($t -match '^memorias$') {
    $favorite=$q.routine.Favorite($mind.X[1])
    $fruit=if ($favorite -ge 0) { @('maçã','laranja','uva','pera')[$favorite] } else { 'a descobrir' }
    $games=($q.playMemory | Measure-Object -Sum).Sum
    $play=if ($q.playMemory[0] -ge $q.playMemory[1]) {'pular'} else {'carinho'}
    Say ("Fruta favorita: $fruit. Brincadeira: $(if ($games) {$play} else {'a descobrir'}).") 280
  }
  elseif ($t -match '^monitor\s+(\d+)$') { $screens=[Windows.Forms.Screen]::AllScreens; $index=[int]$Matches[1]-1; if ($index -lt 0 -or $index -ge $screens.Count) { Say 'Monitor indisponível.' 180; return }; Move-SlimeMonitor $screens[$index].DeviceName; Save-State }
  elseif ($t -match '^acessorio\s+(nenhum|laco|coroa)$') { $q.accessory = @{nenhum=0;laco=1;coroa=2}[$Matches[1]]; Save-State; Say 'Visual aceito.' 160 }
  elseif ($t -match '^chapeu\s+(automatico|nenhum|sono|natal|abobora|festa|palha|inverno|flores|folha)$') { $q.hatChoice=@{automatico=-1;nenhum=0;sono=1;natal=2;abobora=3;festa=4;palha=5;inverno=6;flores=7;folha=8}[$Matches[1]]; Update-WardrobePreview; Save-State; Say 'Chapéu trocado.' 160 }
  elseif ($t -match '^forma\s+(normal|mago|fada|dragao|unicornio|fantasma|cogumelo)$') {
    $form = @{normal=0;mago=1;fada=2;dragao=3;unicornio=4;fantasma=5;cogumelo=6}[$Matches[1]]
    if ($form -ge $q.lvl) { Say 'Essa forma ainda está bloqueada. Consulte o grimório.' 200; return }
    if ($q.drag -or $q.st -in 'fall','wall','ceil','eat','portal','morph') { Say 'Espere eu terminar esta brincadeira.' 180; return }
    $q.mform = $form; Set-State 'morph'
  }
  elseif ($t -match '^grimorio$') { $forms = @('Mago (20 XP)','Fada (60 XP)','Dragão (130 XP)','Unicórnio (250 XP)','Fantasma (400 XP)','Cogumelo (600 XP)'); $lines = for ($i=0; $i -lt $forms.Count; $i++) { $(if ($q.lvl -ge ($i+2)) {'✓ '} else {'🔒 '}) + $forms[$i] }; Say ($lines -join "`n") 600 }
  elseif ($t -match '^xp\s+(\d+)$') { $q.xp = [double]$Matches[1]; $q.lvl = Get-Lvl; Save-State; Say ('Nível ' + $q.lvl + '.') 120 }
  elseif ($t -match '^clima\s+cidade\s+(.+)$') {
    $city = $Matches[1].Trim()
    if ($city -eq 'off') { $city = '' }
    elseif ($city.Length -gt 80 -or $city -notmatch "^[\p{L}]+(?:[ .’'-][\p{L}]+)*$") { Say 'Digite só o nome da cidade.' 180; return }
    $q.world.city = $city
    Reset-SlimeWeather
    Save-State
    if (-not $city) { Say 'Clima por cidade desligado.' 180 }
    elseif (-not $q.internet) { Say 'Cidade salva. Use internet on para consultar o Open-Meteo.' 240 }
    elseif (-not $q.weather) { Say 'Cidade salva. Use clima on para mostrar os efeitos.' 220 }
    else { Say 'Vou consultar o clima no Open-Meteo.' 180 }
  }
  elseif ($t -match '^clima\s+(on|off)$') { $q.weather = ($Matches[1] -eq 'on'); Reset-SlimeWeather; Save-State; Say 'Certo.' 100 }
  elseif ($t -match '^manh[aã]\s+(on|off)$') { $q.world.morning = ($Matches[1] -eq 'on'); Save-State; Say 'Preferência da manhã salva.' 180 }
  elseif ($t -match '^(nivel|n.vel|status)$') { Say ('Nível ' + $q.lvl + ' (' + [int]$q.xp + ' xp) | humor ' + [int]$q.mood + ' | fome ' + [int]$q.hunger) 300 }
  elseif (Add-NaturalRem $t) { }
  elseif ($q.claude -or $brain.channel) { Send-SlimeTalk $t }
  else { Say ('N'+[char]0xE3+'o entendi. Tente: 15 reuni'+[char]0xE3+'o | reuni'+[char]0xE3+'o '+[char]0xE0+'s 15h | daqui a 2 horas ligar | anota pão | pomodoro | notas | lembretes | agua 30 | postura 60') 400 } }
function Open-Ask {
  if ($q.asking) { return }; $q.asking = $true
  $d = [Windows.Window]::new(); $d.Title = 'Assistente'; $d.Width = 400; $d.Height = 170; $d.Topmost = $true; $d.WindowStyle = 'ToolWindow'; $d.ResizeMode = 'NoResize'; $d.ShowInTaskbar = $false
  $d.WindowStartupLocation='Manual'
  $localX=[FX]::Clamp($q.x-200, 10, [math]::Max(10,$sw-420))
  $localY=[math]::Max(10,$gy0-$q.h-280)
  $desktopPoint=$win.PointToScreen([Windows.Point]::new($localX,$localY))
  $d.Add_SourceInitialized({
    $dialogHandle=[Windows.Interop.WindowInteropHelper]::new($d).Handle
    [void][W]::SetWindowPos($dialogHandle,[IntPtr]::Zero,[int]$desktopPoint.X,[int]$desktopPoint.Y,0,0,0x15)
  }.GetNewClosure())
  $sp = [Windows.Controls.StackPanel]::new(); $sp.Margin = [Windows.Thickness]::new(10)
  $hint = [Windows.Controls.TextBlock]::new(); $hint.Text = 'Ex.: 15 reuni'+[char]0xE3+'o  |  reuni'+[char]0xE3+'o '+[char]0xE0+'s 15h | daqui a 2 horas ligar  |  anota comprar p'+[char]0xE3+'o  |  pomodoro  |  notas  |  lembretes  |  agua 30  |  postura 60  |  nivel  |  aniversario 15/03'; $hint.TextWrapping = 'Wrap'; $hint.FontSize = 11; $hint.Margin = [Windows.Thickness]::new(0,0,0,6)
  $tb = [Windows.Controls.TextBox]::new(); $tb.FontSize = 14
  [void]$sp.Children.Add($hint); [void]$sp.Children.Add($tb); $d.Content = $sp; $q.dlg = $d; $q.dtb = $tb
  $tb.Add_KeyDown({ param($snd, $ev) if ($ev.Key -eq 'Return') { $tx = $snd.Text; $q.dlg.Close(); Invoke-SlimeCommand $tx } elseif ($ev.Key -eq 'Escape') { $q.dlg.Close() } })
  $d.Add_Closed({ $q.asking = $false })
  $d.Show(); [void]$d.Activate(); [void]$tb.Focus() }
function Check-Window {
  $h = [W]::GetForegroundWindow(); if ($h -eq [IntPtr]::Zero -or $q.asking -or ($q.agenda -and $q.agenda.IsActive)) { return }
  $sb = New-Object System.Text.StringBuilder 256; [void][W]::GetWindowText($h, $sb, 256); $title = $sb.ToString()
  $sc = New-Object System.Text.StringBuilder 64; [void][W]::GetClassName($h, $sc, 64); $cls = $sc.ToString()
  $p0 = [uint32]0; [void][W]::GetWindowThreadProcessId($h, [ref]$p0); $pn = ''; try { $pn = [Diagnostics.Process]::GetProcessById($p0).ProcessName.ToLower() } catch {}
  $ctx = ''
  if ($pn -eq 'excel' -or $title -match 'Google Sheets|Planilhas') { $ctx = 'sheet' }
  elseif ($pn -in 'vlc','wmplayer' -or $title -match 'YouTube|Netflix|Prime Video|Disney|Twitch|HBO') { $ctx = 'video' }
  elseif ($pn -in 'zoom','teams','ms-teams' -or $title -match 'Meet -|Zoom Meeting|Microsoft Teams') { $ctx = 'meet' }
  elseif ($pn -in 'code','devenv','idea64','pycharm64','windowsterminal','wt','cmd') { $ctx = 'code' }
  elseif ($pn -eq 'winword') { $ctx = 'doc' }
  elseif ($pn -in 'discord','slack','telegram','whatsapp','whatsapp.root' -or $title -match 'WhatsApp|Telegram|Discord|Slack \|') { $ctx = 'chat' }
  if ($cls -eq '#32770' -and $title -match 'erro|error|falha|failed' -and $h -ne $q.lastErrWin) {
    if ($mind -and $pn) {
        if ($q.errorProgram -eq $pn -and $q.fr-$q.lastErrorFrame -lt 36000) { $q.errorRepeats++ }
        else { $q.errorRepeats=1 }
        $q.errorProgram=$pn; $q.lastErrorFrame=$q.fr
        if ($q.errorRepeats -ge 3) { $mind.Feel(4) }
    }
    $q.lastErrWin = $h; Say (@('Apareceu um erro. Respire antes de clicar.','Esse erro não vai se resolver sozinho.','Erro. Previsível, mas ainda irritante.')[$rnd.Next(3)]) 160; Mood (-1)
    if ($q.h -lt 2 -and $q.st -in 'idle','hop','wave','stretch','look','kiss','dance') { Set-State 'startle' } }
  if ($ctx -ne $q.ctx) { $q.ctx = $ctx; $q.glasses = [int]($ctx -eq 'sheet'); $q.snack = [int]($ctx -eq 'video'); $q.contextQuiet = ($ctx -in 'video','meet'); Update-Silence
    $point.Stop()
    if ($ctx -and (-not $q.ctxAt.ContainsKey($ctx) -or ($q.fr - $q.ctxAt[$ctx]) -gt 10800)) { $q.ctxAt[$ctx] = $q.fr
      $wasSpeaking=$q.sayUntil
      Say (@{ sheet=@('Planilha. Que a fórmula esteja do seu lado.','Números. Tente não quebrar a coluna F.'); video=@('Filme? Eu fico quieto.','Intervalo merecido. Vou calar a boca.'); meet=@('Reunião. Vou fingir que não existo.','Reunião de novo? Fico mudo.'); code=@('Código. Quando der erro, a culpa é do cache.','Terminal aberto. Isso vai dar trabalho.'); doc=@('Documento novo. A página em branco olha de volta.','Escrevendo? Eu não revisaria isso às pressas.'); chat=@('Conversando? Eu não vi nada.','Mensagens. Cuidado com o que manda de cabeça quente.') }[$ctx][$rnd.Next(2)]) 160
      if ($q.sayUntil -gt $wasSpeaking) { Start-SlimePoint $h }
    }
  }
}
function Check-Battery {
  $pw = [Windows.Forms.SystemInformation]::PowerStatus; if ([int]$pw.BatteryChargeStatus -band 128) { return }
  $pct = [int]($pw.BatteryLifePercent*100); $on = ($pw.PowerLineStatus -eq 'Online')
  if (-not $on -and $pct -le 20 -and ($q.fr - $q.batAt) -gt 36000) { $q.batAt = $q.fr; Queue-Alert ('Bateria em ' + $pct + '%. O carregador existe por um motivo.') 'weak' }
  if ($on -and $q.wasOff -and $pct -lt 95) { Queue-Alert 'Carregando. Finalmente.' 'cheer' }
  $q.wasOff = -not $on }
function Check-Downloads {
  if (-not (Test-Path $dlDir)) { return }
  $new = @(); $current = New-Object 'System.Collections.Generic.HashSet[string]'
  foreach ($fi in ([IO.DirectoryInfo]$dlDir).EnumerateFiles()) {
    if ($fi.Extension -in '.crdownload','.part','.tmp','.download','.opdownload') { continue }
    $identity = $fi.Name + '|' + $fi.CreationTimeUtc.Ticks
    [void]$current.Add($identity)
    if (-not $seen.Contains($identity)) { $new += $fi.Name }
  }
  $seen.Clear(); $seen.UnionWith($current)
  if ($q.seededDl -and $new.Count -gt 0) { Queue-Alert $(if ($new.Count -gt 1) { [string]$new.Count + ' downloads concluídos.' } else { 'Download concluído: ' + $(if ($new[0].Length -gt 30) { $new[0].Substring(0,30) + '...' } else { $new[0] }) }) 'cheer' }
  $q.seededDl = $true }
function LevelUp($level) { $nm = @('','','Mago','Fada','Dragão','Unicórnio','Fantasma','Cogumelo')[[math]::Min(7,$level)]; Say ('Nível ' + $level + '. Forma nova: ' + $nm + '. Não se acostume.') 450 1; Play-SlimeSound 880; $q.announcedLevel = $level; Save-State }
function Get-Special($n) { $md = $n.Month*100 + $n.Day
  if ($q.bday -and ('{0:00}/{1:00}' -f $n.Day, $n.Month) -eq $q.bday) { return 'aniv' }
  if ($md -ge 1220 -and $md -le 1226) { return 'natal' }
  if ($md -eq 1231 -or $md -eq 101) { return 'anonovo' }
  if ($md -ge 1025 -and $md -le 1031) { return 'halloween' }
  if ($md -eq 612) { return 'namorados' }
  return '' }
function Spawn-Fruit([int]$harvest=-1) {
    $q.fruit = $true; $q.fx = 80 + $rnd.NextDouble()*[math]::Max(0.0,($sw - 160)); $q.fy = $floorY - 14
    $q.fruitColor = if ($harvest -ge 0) { $harvest } elseif ($mind -and $q.routine) { $q.routine.ChooseFood($mind.X[1]) } else { $rnd.Next(4) }
    $q.twinBite = $false
    Set-SlimeFruitBite 0
    $fsc.ScaleX = 1.0; $fsc.ScaleY = 1.0; Start-FruitFall (-14)
    if ($q.reducedMotion) { $q.fy=$gy0-14; $q.fruitFalling=$false }
    $why=if ($harvest -ge 0) { 'Esta veio da minha horta.' } elseif ($mind -and $q.routine) { $q.routine.FoodReason } else { 'Tem comida aí.' }
    Say "$why Arraste até mim." 300
}
function Tick-Assistant {
  try { Update-SlimeHealth } catch { Log-Err 'Estabilidade' $_ }
  $q.refuge.Goals.Paused=[bool]($q.quiet -or $q.pomo -eq 'work' -or $mind.Focus -or $mind.Concentrated -or $q.ctx -in 'meet','video')
  $q.refuge.Advance([datetime]::UtcNow)
  try { Update-SlimeWorkshop } catch { Log-Err 'Atividades do Refúgio' $_ }
  try { Update-SlimeContext } catch { Log-Err 'Update-SlimeContext' $_ }
  $now = [DateTime]::Now; $h = $now.Hour; $key = $now.ToString('yyyyMMdd')
  Move-SlimeMonitor $q.monitorName
  if ($q.observeWindow) { try { Check-Window } catch { Log-Err 'Check-Window' $_ } }
  try { Update-SlimeMeetings $now } catch { Log-Err 'Update-SlimeMeetings' $_ }
  try { Check-Volume } catch { Log-Err 'Check-Volume' $_ }
  if ($activateEvent.WaitOne(0)) { if ($cv.Visibility -eq 'Collapsed') { Show-Slime } else { Open-Agenda } }
  $before = @(Get-SlimePending $rem).Count
  Update-SlimeReminders $rem $now $remFile
  $pending = @(Get-SlimePending $rem)
  if ($pending.Count -ne $before) { Refresh-Agenda }
  $tray.Text = "Slime · $($pending.Count) lembrete(s) pendente(s)"
  # escondido não tem balão: o lembrete sai pela notificação do Windows, senão se perderia
  if ($cv.Visibility -eq 'Collapsed' -and -not ($q.manualQuiet -or $q.contextQuiet -or $q.pomo -eq 'work')) {
    foreach ($item in @($pending | Where-Object { -not $_.announced })) { $item.announced = $true; $tray.ShowBalloonTip(8000, 'Lembrete', [string]$item.text, 'None') }
  }
  if (-not $q.quiet -and ($q.fr -gt $q.sayUntil -or $q.speechPriority -lt 2)) {
    $unannounced = @($pending | Where-Object { -not $_.announced })
    if ($unannounced.Count -gt 0) {
      $message = if ($pending.Count -eq 1) { 'Lembrete: ' + $pending[0].text } else { $pending.Count.ToString() + ' lembretes pendentes.' }
      Say ($message + ' Abra a agenda para concluir ou adiar.') 700 2
      foreach ($item in $unannounced) { $item.announced = $true }
      Emo '!' '#FF5C7A' 100
    }
  }
  # avisos do Claude Code; em silêncio ou foco eles esperam na caixa e vencem em 10 min
  if (-not ($q.manualQuiet -or $q.contextQuiet -or $q.pomo -eq 'work')) {
    try {
      $told = Read-SlimeInbox ([DateTime]::UtcNow)
      Receive-SlimeMcpReminder ([DateTime]::UtcNow)
      if ($told) {
        if ($cv.Visibility -eq 'Collapsed') { $tray.ShowBalloonTip(8000, 'Claude Code', $told, 'None') }
        else { $q.commandSpeech = $true; try { Say $told 500 } finally { $q.commandSpeech = $false } }
      }
    } catch { Log-Err 'Read-SlimeInbox' $_ }
  }
  if (-not $q.quiet -and $q.fr -gt $q.sayUntil -and $q.announcedLevel -lt $q.lvl) { LevelUp ($q.announcedLevel + 1) }
  if (-not $q.greeted -and $q.fr -gt 240) { $q.greeted = $true; Queue-Alert ($(if ($h -lt 5) { 'Madrugada. Dormir também é uma opção.' } elseif ($h -ge 18) { 'Boa noite. Vamos acabar logo com isso?' } elseif ($h -lt 12) { 'Bom dia. Café primeiro, pendências depois.' } else { 'Boa tarde. O dia ainda rende.' }) + ' (Botão do meio em mim ou Ctrl+Alt+L: lembretes e mais.)') 'cheer' }
  if ($h -eq 12 -and -not $done.ContainsKey('l' + $key)) { $done['l' + $key] = 1; Queue-Alert 'Meio-dia. Almoço não é opcional.' 'cheer' }
  if (($h -ge 23 -or $h -lt 4) -and -not $q.quiet -and -not $done.ContainsKey('n' + $now.AddHours(-4).ToString('yyyyMMdd')) -and $q.fr -gt 1800) { $done['n' + $now.AddHours(-4).ToString('yyyyMMdd')] = 1; Queue-Alert (@('Já passou da hora de dormir. Só constatando.','Trabalhar a essa hora rende pouco. Eu avisei.','Madrugada. O que sobrar pode esperar amanhã.')[$rnd.Next(3)]) 'stretch' }
  if ($q.world.summaryEnabled -and $h -ge $q.world.endHour -and $q.world.lastSummary -ne $key -and -not $q.quiet -and $q.fr -gt $q.sayUntil) {
    $completed = @($q.tasks | Where-Object {$_.completed -and $_.completedDay -eq $key}).Count
    $focusMinutes = if ($q.world.focusDay -eq $key) {$q.world.focusMinutes} else {0}
    Say ("Fim do expediente. $completed tarefa(s), $focusMinutes min de foco e $($pending.Count) lembrete(s) pendente(s).") 600 1
    $q.world.lastSummary=$key; Save-State
  }
  $sp = Get-Special $now; $mo = $now.Month; $q.special = $sp
  $q.cap = $(if ($sp -eq 'natal') { 2 } elseif ($sp -eq 'halloween') { 3 } elseif ($sp -in 'aniv','anonovo') { 4 } elseif ($h -ge 22 -or $h -lt 5) { 1 } elseif ($mo -in 12,1,2) { 5 } elseif ($mo -in 3,4,5) { 8 } elseif ($mo -in 6,7,8) { 6 } else { 7 })
  $q.amb = $(if (-not $q.weather) { '' } elseif ($sp -eq 'natal' -or $mo -in 6,7,8) { 'snow' } elseif ($mo -in 3,4,5) { 'leaf' } elseif ($mo -in 9,10,11) { 'petal' } else { '' })
  if ($sp -and -not $done.ContainsKey($sp + $now.Year)) { $done[$sp + $now.Year] = 1; Queue-Alert (@{ natal='Feliz Natal. Sim, eu também ganho presente.'; anonovo='Feliz Ano Novo. As metas de antes continuam valendo.'; halloween='Halloween. Doce ou travessura, escolha com cuidado.'; namorados='Dia dos Namorados. Eu estou bem sozinho.'; aniv='Parabéns. Mais um ano e a lista de tarefas só cresce.' }[$sp]) 'cheer' }
  $q.hunger = $q.routine.Hunger(($now - $q.fedAt).TotalMinutes)
  $canAskForFood = -not $q.refuge.Goals.Paused -and $q.st -notin 'eat','nest','sleep','wake','focus'
  if ($q.hunger -ge 60 -and $canAskForFood -and -not $q.fruit -and -not $q.fdrag -and $cv.Visibility -ne 'Collapsed') {
      $own = Get-SlimeFood; if ($own -ge 0 -and $q.workshop.Take($own)) { Spawn-Fruit $own } }
  if ($q.hunger -ge 60 -and $canAskForFood -and ($q.fr - $q.growlAt) -gt 18000) { $q.growlAt = $q.fr; Say (@('Minha fome já virou assunto.','Estou esperando comida. Sem pressão.','Tem uma fruta aí, ou vai ficar só olhando?')[$rnd.Next(3)]) 160; $q.shake = 10 }
  # o desconto vai também para a mente: ela regrava o humor a cada segundo
  if ($q.hunger -ge 60) { $d = if ($q.hunger -ge 80) { -0.1 } else { -0.05 }; Send-SlimeMood $d; $q.mood = [FX]::Clamp($q.mood + $d, 0, 100) }
  $asleep = ($homeView -and $homeView.what -eq 'dormir') -or $q.st -in 'sleep','cochilar'
  $q.sleepy = Step-SlimeSleepy $q.sleepy $asleep 1
  if ($q.sleepy -ge 60) { Send-SlimeMood -0.05; $q.mood = [FX]::Clamp($q.mood - 0.05, 0, 100) }
  $dk = $now.ToString('yyyyMMdd'); if ($q.lastDay -ne $dk) { if ($q.lastDay) { Queue-Alert 'Novo dia. As pendências continuam onde você deixou.' 'cheer' }; $q.lastDay = $dk; Add-Experience 8; Save-State }
  if ($now -ge $q.nextSave) { if ($q.taskFocusId) { Sync-SlimeTaskTime $now; Refresh-Tasks }; Save-State; $q.nextSave = $now.AddMinutes(1) }
  if ($now -ge $q.waterAt) { $q.waterAt = $now.AddMinutes($(if ($q.quiet) { 5 } else { $q.waterMin })); if (-not $q.quiet) { Queue-Alert (@('Beba água. Você não é um cacto.','Água. Agora, de preferência.','Hidratação em atraso.')[$rnd.Next(3)]) 'water' } }
  if ($now -ge $q.postAt) { $q.postAt = $now.AddMinutes($(if ($q.quiet) { 5 } else { $q.postMin })); if (-not $q.quiet) { Queue-Alert (@('Endireite as costas. Sua coluna agradece.','Ombros. Estão na altura das orelhas.','Levante um minuto. A tela espera.')[$rnd.Next(3)]) 'stretch' } }
  if ($q.pomo -eq 'work' -and $now -ge $q.pEnd) {
    Sync-SlimeTaskTime $now; $q.taskFocusSince=0
    $q.pomo='break'; $q.cycleLeft=[math]::Max(0.0,$q.cycleLeft-1); $q.pEnd=$now.AddMinutes($q.pBreak)
    Add-WorldFocus $q.pWorkMinutes; Update-Silence; Save-State; Refresh-Tasks
    if ($q.st -eq 'focus') { Set-State 'stretch' }
    Queue-Alert "Pausa de $($q.pBreak) min. Alongue as costas e beba água." 'stretch'
  }
  elseif ($q.pomo -eq 'break' -and $now -ge $q.pEnd) {
    if ($q.cycleLeft -gt 0) { $q.pomo='work'; if ($q.taskFocusId) { $q.taskFocusSince=$now.Ticks }; $q.pEnd=$now.AddMinutes($q.pWorkMinutes); Update-Silence; Set-State 'focus' }
    else { $q.pomo=''; Set-SlimeTaskLink ''; Update-Silence; Queue-Alert 'Pausa encerrada. De volta ao trabalho.' 'bell' }
    Save-State; Refresh-Tasks
  }
  if ($now -ge $q.nextBattery) { $q.nextBattery = $now.AddSeconds(10); try { Check-Battery } catch { Log-Err 'Check-Battery' $_ } }
  $downloadsChanged=Update-DownloadWatcher
  if ($q.observeDownloads -and ($downloadsChanged -or $now -ge $q.nextDownloads)) {
      $q.nextDownloads=$now.AddSeconds($(if ($q.downloadWatcher) {30} else {5}))
      try { Check-Downloads } catch { Log-Err 'Check-Downloads' $_ }
  }
  Update-SlimeFocusBadge
  if ($q.soulWork) { Update-SlimeSoul; if ($q.soulRestored) { return } }
  try { Update-SlimeBody } catch { Log-Err 'Update-SlimeBody' $_ }
  try { Update-SlimeMind } catch { Log-Err 'Update-SlimeMind' $_ }
  try { Update-SlimeBrain } catch { Log-Err 'Update-SlimeBrain' $_ }
  if ($q.world.morning) { try { Update-SlimeMorning $now } catch { Log-Err 'Update-SlimeMorning' $_ } }
  Refresh-World }
function Next-State {
  if ($mind -and $mind.ObservingEffect -and $q.st -eq $mindAct) { $mind.FinishEffect($false) }
  if ($q.pomo -eq 'work') { Set-State 'focus'; return }
  if ($q.quiet -or $q.fixed -or $ledgeSpec) { Set-State 'idle'; return }   # com bordas de teste ele fica parado
  # gestos do dia a dia: a mente ainda não os conhece (docs/plano-vontade.md, fase 1)
  if (-not $context.plan.Count -and -not ($q.keySeen -or $q.ctx -in 'meet','video' -or ($mind -and ($mind.Typing -or $mind.Sleeping))) -and $rnd.Next(100) -lt 30) {
      Set-State ('pensar','ver','tocar','ouvir','provar','cochilar','respirar','espiar','farejar','sacudir','derreter','sol')[$rnd.Next(12)]; return }
  if (Invoke-SlimeWill) { return }
  $r = $rnd.Next(100)
  if ($q.personality -eq 'sonolento' -and $r -lt 35) { Set-State 'yawn'; return }
  if ($q.personality -eq 'carinhoso' -and $r -lt 35) { Set-State ('wave','kiss')[$rnd.Next(2)]; return }
  if ($r -lt 20) { Set-State 'hop' } elseif ($r -lt 26) { Set-State 'idle' } elseif ($r -lt 33) { Set-State 'wave' }
  elseif ($r -lt 39) { Set-State 'stretch' } elseif ($r -lt 45) { Set-State 'excited' } elseif ($r -lt 52) { Set-State 'look' }
  elseif ($r -lt 56) { Set-State 'kiss' } elseif ($r -lt 59) { Set-State 'sneeze' } elseif ($r -lt 67) { Set-State 'dance' }
  elseif ($r -lt 73) { Set-State 'inflate' } elseif ($r -lt 95) { Set-State ('pensar','ver','tocar','ouvir','provar','cochilar','respirar','espiar','farejar','sacudir','derreter','sol')[$rnd.Next(12)] } else { Fantasy } }
. (Join-Path $PSScriptRoot 'slime-mind.ps1')
. (Join-Path $PSScriptRoot 'slime-acts.ps1')
Initialize-SlimeMind
if ([IO.File]::Exists((Get-SlimePlanPath))) { Queue-Alert 'Há um plano interrompido. Use plano pendente para conferir os passos.' 'look' }
if ($mind) { Initialize-SlimeMovements }
if ($mind.Child) { Split-Slime -Resume }
Set-State 'fall'; $q.vh = -2.0

# Ler $env: custa ~60 µs, caro demais para repetir a cada quadro.
$simMode = [string]$env:MASCOTE_SIM; $forceMode = [string]$env:MASCOTE_FORCE; $shotMode = [string]$env:MASCOTE_SHOT
if ($simMode -or $forceMode -or $shotMode) { . (Join-Path $PSScriptRoot 'slime-test.ps1') }

$timer = [Windows.Threading.DispatcherTimer]::new(); $timer.Interval = [TimeSpan]::FromMilliseconds(16)
$timer.Add_Tick({ try {
  $ctrlAlt = (([W]::GetAsyncKeyState(0x11) -band 0x8000) -ne 0) -and (([W]::GetAsyncKeyState(0x12) -band 0x8000) -ne 0)
  $hk = $ctrlAlt -and (([W]::GetAsyncKeyState(0x4C) -band 0x8000) -ne 0)
  $hideKey = $ctrlAlt -and (([W]::GetAsyncKeyState(0x48) -band 0x8000) -ne 0)
  $hideClick = $hideKey -and -not $q.phide; $q.phide = $hideKey
  if ($hideClick) { if ($cv.Visibility -eq 'Collapsed') { Show-Slime } else { Request-SlimeHide } }
  $hkc=$hk -and -not $q.phk; $q.phk=$hk
  if ($cv.Visibility -eq 'Collapsed') {
      if ($q.st -eq 'movement') { Set-State 'idle' }
      if ($q.movementWindow) { $q.movementWindow.Close() }
      if ($q.observeTyping -and [W]::AnyKeyDown($keys)) { $q.keySeen=$true }
      if ($hkc) { Open-Ask }
      return
  }
  $q.fr++; $q.t++; $fr = $q.fr
  # --- entradas
  $pt=[W+PT]::new(); [void][W]::GetCursorPos([ref]$pt)
  $m = $win.PointFromScreen([Windows.Point]::new($pt.X,$pt.Y)); $mx = $m.X; $my = $m.Y
  $simDown = $null
  if ($simMode) { $pointer = Get-SimulatedPointer; $mx = $pointer.x; $my = $pointer.y; $simDown = $pointer.down }
  if ($q.drag -and -not $simMode) {   # arrastado para a outra tela, vai junto
      $under=[Windows.Forms.Screen]::FromPoint([Drawing.Point]::new($pt.X,$pt.Y))
      if ($under.DeviceName -ne $q.monitorName) {
          Move-SlimeAcross $under $q.x $true
          $m = $win.PointFromScreen([Windows.Point]::new($pt.X,$pt.Y)); $mx = $m.X; $my = $m.Y
          $q.x = [FX]::Clamp($mx - $q.dox, $minX, $maxX); $q.pmx = $mx; $q.pmy = $my
      }
  }
  $msp = [math]::Abs($mx-$q.pmx) + [math]::Abs($my-$q.pmy)
  if ($msp -gt 2) { $q.lastInput = $fr }
  $q.pmx = $mx; $q.pmy = $my
  $down = if ($null -ne $simDown) { $simDown } else { ([W]::GetAsyncKeyState(1) -band 0x8000) -ne 0 }; $click = $down -and -not $q.pdown; $q.pdown = $down; $rd = ([W]::GetAsyncKeyState(2) -band 0x8000) -ne 0; $rclick = $rd -and -not $q.prd; $q.prd = $rd; $md = ([W]::GetAsyncKeyState(4) -band 0x8000) -ne 0; $mclick = $md -and -not $q.pmd; $q.pmd = $md
  if ($click) { $q.lastInput = $fr }
  if ($q.observeTyping -and $fr % 4 -eq 0 -and [W]::AnyKeyDown($keys)) { $q.lastKey=$fr; $q.lastInput=$fr; $q.keySeen=$true }
  $typing = (($fr - $q.lastKey) -lt 90) -and -not $simMode
  $baseY = $gy0 - $q.h; $cx = $q.x
  $hw = [math]::Max(24, 12*$q.sxv*$S) + 6
  $hov = ($mx -gt $cx-$hw) -and ($mx -lt $cx+$hw) -and ($my -gt $baseY-(19*$q.sy+3)*$S-6) -and ($my -lt $baseY+6)
  if ($q.st -in 'drag','fall','toy','boing','hop','excited','startle' -and -not $gel.transform.Matrix.IsIdentity) {
      $local=$img.PointFromScreen($win.PointToScreen([Windows.Point]::new($mx,$my)))
      $half=[math]::Max(12,12*$q.sxv)*$S
      $hov=([math]::Abs($local.X-$q.cxs*$S) -le $half+5) -and
          ($local.Y -ge (44-19*$q.sy)*$S-7) -and ($local.Y -le 44*$S+5)
  }
  if ($q.st -eq 'wall') { $wd = 19*$q.sy*$S + 14; $hl = 12*$q.sxv*$S + 6
    $hov = ($my -gt $q.py-$hl) -and ($my -lt $q.py+$hl) -and $(if ($q.side -lt 0) { $mx -lt $wd } else { $mx -gt $sw-$wd }) }
  if ($q.st -eq 'ceil') { $hov = ($mx -gt $q.x-$hw) -and ($mx -lt $q.x+$hw) -and ($my -lt 19*$q.sy*$S+10) }
  if ($q.st -in 'inflate','float') { $rb = (11 + 10*$q.ball)*$S + 6; $hov = ([math]::Abs($mx-$cx) -lt $rb) -and ($my -gt $baseY-2*$rb) -and ($my -lt $baseY+6) }
  if ($q.st -eq 'portal') { $hov = $false }
  $petArea = $q.h -lt 2 -and $q.st -in 'idle','hop','wave','stretch','excited','sleep','look','kiss','dance','yawn','movement','pet'
  $left = [Windows.Controls.Canvas]::GetLeft($img)
  $top = [Windows.Controls.Canvas]::GetTop($img)
  if ($petArea -and -not $q.drag) {
      $hov = $blob.Hit($mx-$left, $my-$top, $S, $tg.Value)
  }
  if ($perch.On -and -not $q.drag) { $hov = $perch.Arm($hov, $msp, [Environment]::TickCount) }
  $menuOpen = $q.interactionMenu -and $q.interactionMenu.IsOpen
  if (-not $menuOpen -and $rclick -and $hov -and -not $q.drag -and -not $q.fdrag -and $q.hiddenUntil -le [DateTime]::Now) { $q.openMenuOnRelease = $true }
  if ($q.openMenuOnRelease -and -not $rd) {
      $q.openMenuOnRelease = $false
      Open-SlimeInteractionMenu
      $menuOpen = $q.interactionMenu.IsOpen
  }
  if ($menuOpen) {
      if ($click -or $rclick -or $mclick) { Close-SlimeMenuOutside $pt.X $pt.Y }
      if (([W]::GetAsyncKeyState(0x1B) -band 0x8000) -ne 0) { $q.interactionMenu.IsOpen = $false }
      $hov = $false
      $click = $false
      $mclick = $false
      $hkc = $false
      $typing = $false
      $msp = 0
  }
  if ($hov -and ($fr - $q.lastHover) -gt 72000 -and $q.lvl -ge 2 -and $q.st -in 'idle','hop','wave','stretch','excited') { Say (@('Voltou. Achei que tinha me esquecido.','Ah, você existe.','Sumiu um bom tempo, hein.')[$rnd.Next(3)]) 180 }
  if ($hov) { $q.lastHover = $fr }
  $fhov = $q.fruit -and $q.st -ne 'eat' -and ([math]::Abs($mx-$q.fx) -lt 20) -and ([math]::Abs($my-$q.fy) -lt 20)
  if ($menuOpen) { $fhov = $false }
  if ($q.hiddenUntil -gt [DateTime]::Now) { $hov=$false; $fhov=$false; $q.drag=$false; $q.fdrag=$false }
  if ($click -and $fhov -and -not $q.drag) { $q.fdrag = $true; $q.fruitFalling=$false; $q.fruitAngle=0; $fsc.ScaleX=1; $fsc.ScaleY=1 }
  if ($q.fdrag) { if ($down) { $q.fx = $mx; $q.fy = $my } else { $q.fdrag = $false
      if ([math]::Abs($q.fx-$cx) -lt 70 -and [math]::Abs($q.fy-($baseY-15*$S)) -lt 70 -and $q.h -lt 2 -and $q.st -in 'idle','hop','wave','stretch','excited','look','kiss','dance','nest','sleep','wake','yawn','focus','type') { Set-State 'eat' }
      else { $q.fx=[FX]::Clamp($q.fx, 20, $sw-20); Start-FruitFall ([FX]::Clamp($q.fy, 12, $floorY-14)) } } }
  if ($q.fruitFalling) { Update-FruitFall }
  $blenderControl = $q.blenderOpen -and -not $menuOpen -and (Test-BlenderButton $mx $my)
  $toyControl=if ($q.toy -and -not $menuOpen) {Test-SlimeToyControl $mx $my} else {''}
  $bubbleControl = $false
  if (-not $menuOpen -and -not $q.drag -and -not $q.fdrag -and $fr -le $q.sayUntil -and $bubble.IsVisible) {
      $bubbleLeft = [Windows.Controls.Canvas]::GetLeft($bubble)
      $bubbleTop = [Windows.Controls.Canvas]::GetTop($bubble)
      $bubbleControl = $mx -ge $bubbleLeft -and $mx -lt $bubbleLeft+$bubble.ActualWidth -and
                       $my -ge $bubbleTop -and $my -lt $bubbleTop+$bubble.ActualHeight
  }
  $canPet = $petArea -and -not ($down -or $rd -or $md -or $menuOpen -or $typing -or $q.drag -or $q.fdrag -or
      $fhov -or $bubbleControl -or $blenderControl -or $q.pomo -eq 'work' -or $q.hiddenUntil -gt [DateTime]::Now)
  $petStart = $blob.Touch($mx, $my, $left, $top, $S, $tg.Value, $hov, $canPet, $q.reducedMotion)
  $want = $hov -or $q.drag -or $fhov -or $q.fdrag -or $blenderControl -or $bubbleControl -or [bool]$toyControl -or ($twin -and ($twin.drag -or (Test-TwinHover $mx $my)))
  if ($want -ne $q.interactive) { $q.interactive = $want
    $ex = [W]::GetWindowLong($q.hwnd,-20); $ex = if ($want) { $ex -band (-bnot 0x20) } else { $ex -bor 0x20 }
    [void][W]::SetWindowLong($q.hwnd,-20,$ex); $win.Cursor = if ($want) { [Windows.Input.Cursors]::Hand } else { [Windows.Input.Cursors]::Arrow } }
  $st0 = $q.st
  if ($st0 -ne 'sleep') { if (($fr-$q.lastInput) -gt 900) { $q.mood = [FX]::Clamp($q.mood - 0.012, 0, 100) } else { $q.mood += (55-$q.mood)*0.0002 } }
  if (($mclick -and $hov) -or $hkc) { Open-Ask }
  if ($q.hue -ne $q.baseHue -and $fr -gt $q.hueUntil) { $q.hue = $q.baseHue; Poof $q.x ($gy0 - $q.h - 20*$S) @('#FFFFFF','#CFF3FF') 14; Say 'Efeito passou. De volta à cor normal.' 60 }
  if ($forceMode) { Invoke-ForcedStep }
  # --- transicoes globais
  if ($q.st -eq 'movement' -and ($click -or $rclick -or $mclick -or $typing -or $menuOpen -or
      $blob.PetActive -or $q.fdrag -or $q.alerts.Count -gt 0 -or $q.fixed -or $q.reducedMotion)) {
      Set-State 'idle'
      $st0='idle'
  }
  if ($click -and $bubbleControl) {
      $q.sayUntil = -1
      [FX]::Vis($bubble,$false)
      Send-SlimeEvent 'dismiss'
      $click = $false
  }
  if ($click -and $blenderControl -and -not $q.drag) { Press-BlenderButton }
  elseif ($click -and $toyControl -eq 'stop' -and -not $q.drag) {
    if ($st0 -eq 'toy') { Complete-SlimeToy } else { Close-SlimeToy }
  }
  elseif ($click -and $toyControl -eq 'press' -and $st0 -eq 'toy') { $q.toy.pressing=$true }
  elseif ($st0 -in 'blend','toy') { }
  elseif ($click -and $hov -and -not $q.fdrag -and $st0 -in 'inflate','float') { Start-Pop }
  elseif ($click -and $hov -and $st0 -eq 'wall' -and -not $q.drag -and -not $q.fdrag) {
    $q.drag = $true; $q.woff = $q.py - $my; $q.hold = 0
    $win.Cursor = [Windows.Input.Cursors]::SizeAll
  }
  elseif ($click -and $hov -and -not $q.drag -and -not $q.fdrag -and $st0 -notin 'type','portal','morph','eat') {
    if ($st0 -eq 'ceil') { $q.h = $gy0 - 19*$q.sy*$S; $baseY = $gy0 - $q.h }
    $q.drag = $true; $q.dox = $mx - $q.x; $q.doy = $my - $baseY; $q.moved = 0.0; $q.vx = 0.0; $q.vh = 0.0; Reset-ShakeGesture; $win.Cursor = [Windows.Input.Cursors]::SizeAll; Set-State 'drag'; Say ($(if ($q.mood -ge 70) { 'Pode levar.' } elseif ($q.mood -lt 30) { 'Me solta.' } else { 'Ok, fui pego.' })) 40 }
  elseif ($q.drag) { }
  elseif ($st0 -eq 'flee') { }
  elseif ($q.pomo -eq 'work' -and $st0 -in 'idle','hop','wave','stretch','excited','type','look','kiss','dance','yawn','nest','sleep','wake') { Set-State 'focus' }
  elseif ($q.blenderOpen -and (Test-BlenderFear)) { Start-BlenderEscape }
  elseif (-not $q.quiet -and ($q.fr -gt $q.sayUntil -or $q.speechPriority -lt 2) -and $q.alerts.Count -gt 0 -and $st0 -in 'idle','hop','wave','stretch','excited','look','kiss','dance','sleep','yawn','type','focus' -and $q.h -lt 2) { $a0 = $q.alerts[0]; $q.alerts.RemoveAt(0); $q.atext = $a0.t; $q.akind = $a0.k; Set-State 'alert' }
  elseif ($typing -and $st0 -notin 'type','wall','ceil','fall','land','peel','splat','plop','inflate','float','morph','cast','flutter','breath','gallop','potion','portal','focus','alert','eat','nest','sleep','wake') { Set-State 'type' }
  elseif ($blob.PetActive -and $q.st -ne 'pet') { Set-State 'pet' }
  elseif ($msp -gt 60 -and -not $q.quiet -and -not $hov -and $q.h -lt 2 -and ($fr-$q.lastStartle) -gt 600 -and $st0 -in 'idle','hop','wave','stretch','look','kiss','dance' -and [math]::Abs($mx-$cx) -lt 150 -and [math]::Abs($my-($baseY-20*$S)) -lt 120) {
    $q.lastStartle = $fr; $q.dir = $(if ($mx -lt $cx) { 1 } else { -1 }); Set-State 'startle' }
  elseif ($q.form -ne 0 -and $fr -gt $q.formUntil -and $st0 -in 'idle','hop' -and $q.h -lt 2) { $q.mform = 0; Set-State 'morph' }
  elseif ($st0 -in 'idle','hop' -and ($fr-$q.lastInput) -gt 18000 -and -not ($mind -and $mind.Expecting)) { Set-State 'yawn' }

  # Quieto e sem companhia, um quadro em cada dois (dormindo, três em cada quatro) só escuta o mouse: o corpo mal se mexe e o custo cai junto.
  if ($fr % $(if ($q.st -eq 'sleep') {4} else {2}) -and $q.st -in 'idle','sleep','focus' -and $q.t -gt 60 -and -not ($want -or $life.Thinking -or $life.Orbit -or $life.Reply -or $bubble.Moving -or $thought.Moving -or $blob.PetStrength -or $twin -or $q.fruitFalling -or $rings.Count -or $drops.Count -or $motes.Lively) -and
      $q.h -lt 1 -and $q.shake -le 0 -and $q.wob -lt .25 -and $q.mcs -lt .01 -and $q.pAs -lt .01 -and $q.pBs -lt .01 -and $fr -gt $q.emoUntil) { $q.owed++; return }
  $dt = 1 + $q.owed; $q.owed = 0
  $motes.Off = $q.reducedMotion -or $q.pomo -eq 'work'

  $fxs = $q.x - $q.cxs*$S + $blob.fxX*$S; $fys = $baseY - 45*$S + $blob.fxY*$S; $mxs = $q.x - $q.cxs*$S + $blob.mX*$S; $mys = $baseY - 45*$S + $blob.mY*$S
  if ($perch.On -or $q.st -eq 'fall') { try { Update-Perch } catch { Log-Err 'Update-Perch' $_; Set-FloorSupport }; $baseY = $gy0 - $q.h; $cx = $q.x }
  # --- alvos por estado
  $motionState=$q.st; $motionX=$q.x; $motionHeight=$q.h
  $air=if ($q.reducedMotion) {.015} else {.055}; $syT=1.0 + $air*($life.Breath-.4); $leanT=0.0; $tipT=0.0; $eye=0; $mouth=0; $blush=0; $bias=1.0; $eyeDx=0.0; $armT=0.0; $armA=0.9; $tp=0; $hb=0; $armLT=0.0; $armLA=0.9; $wink=0
  $eyeDy=0.0; $brow=0; $lid=0; $visualLift=0.0; $spriteOpacity=1.0
  $fluidTarget=0.0; $flowTarget=0.0; $volumeTarget=0.0
  if ($q.st -in 'morph','cast','breath','potion','portal','look','kiss','sneeze','dance','yawn','focus' -and $q.h -gt 0) { $q.vh -= 0.6; $q.h += $q.vh; if ($q.h -le 0) { $q.h = 0; $q.vh = 0 } }
  switch ($q.st) {
    'idle'  {
              if ($q.mood -gt 75) { $mouth=3; $blush=1 }
              elseif ($q.mood -lt 30) { $mouth=7; $syT=0.9+$air*($life.Breath-.4); if ($q.mood -lt 22 -and $rnd.Next(70) -eq 0) { Tear ($cx + $(if ($rnd.Next(2)) { 10 } else { -12 })) ($baseY - 9*$q.sy*$S) } }
              if ($q.t -gt $q.left) { Next-State } }
    'hop'   { }
    'excited' { }
    'boing' { }
    'wave'  { $armT=1.0; $armA = 0.95 + 0.4*[math]::Sin($q.t/4); $mouth=3; if ($q.t -gt $q.left) { Next-State } }
    'stretch' { $syT=1.5; $mouth=1; $eyeDx = [math]::Round([math]::Sin($q.t/18)*1.4)
              if ($q.t -gt $q.left) { $q.sy = 0.62; $q.sv = 0; $q.wob = 1.0; Next-State } }
    'inflate' { $eyeDx=0.0; $q.bub=0.0
              if ($q.t -lt 25) { $syT=1.25; $tipT=0.15; $eye=2; $mouth=1 }                      # inspira, esticando
              else { $tt = $q.t-25; $k = [int][math]::Min(2, [math]::Floor($tt/38)); $syT=1.0
                if ($tt % 38 -eq 0 -and $tt -lt 114) { $q.wob = 1.0; $q.bv += 0.04; $q.shake = 6 }
                $q.bv = ($q.bv + (@(0.34,0.67,1.0)[$k] - $q.ball)*0.09)*0.8; $q.ball = [FX]::Clamp($q.ball + $q.bv, 0, 1.04)
                if ($tt -lt 114) { $eye=2; $mouth=1; $blush=1; if ($k -eq 2) { $eye=3 } } else { $eye=0; $mouth=0; $blush=1 }
                if ($q.t -gt 130) { $q.h += ($q.t-130)*0.01 } }
              if ($q.t -ge 150) { Set-State 'float' } }
    'float' { $eye=0; $mouth=0; $blush=1; $syT=1.0; $q.ball=1.0; $q.wob=0.25
              $tgt = $q.fh + 14*[math]::Sin($q.t/32); $q.vh = $q.vh*0.95 + ($tgt-$q.h)*0.0008; $q.h += $q.vh
              $q.vx += (($q.dir*0.8 + 0.5*[math]::Sin($q.t/70)) - $q.vx)*0.03; $q.x += $q.vx
              if ($q.x -gt $maxX - 30) { $q.dir = -1 } elseif ($q.x -lt $minX + 30) { $q.dir = 1 }
              $leanT = $q.vx*0.12
              if ($q.t -gt $q.left) { Start-Pop } }
    'morph' {
        $profile=$slimeMorphs[[int]$q.mform]; $pose=Get-SlimeMorphPose $q.mform $q.t
        $syT=$pose.stretch; $eye=$pose.eye; $mouth=$pose.mouth; $armT=$pose.arm
        $visualLift=$pose.lift*$S/2; $q.spin=$pose.spin; $spriteOpacity=$pose.opacity
        $armA=1.35; $blush=[int]($q.t -ge $profile.change -and $q.mform -in 2,4,6)
        if ($q.t -eq $profile.change) {
            $q.form=$q.mform; $q.formUntil=$fr+1500+$rnd.Next(900)
            $seenBefore=$q.world.formsSeen
            $q.world.formsSeen=$q.world.formsSeen -bor (1 -shl $q.form)
            if (-not $q.reducedMotion) { $q.sy=$syT; $q.sv=0 }
            Mood 2
            if ($seenBefore -ne $q.world.formsSeen) {
                try { Save-State } catch { Write-Warning 'Não foi possível salvar a descoberta no álbum.' }
            }
            Show-SlimeMorphReveal $q.form $q.x ($gy0-$q.h-$visualLift)
        }
        if ($q.t -ge $profile.end) { Set-State 'idle' }
    }
    'cast'  { $armT=1.0; $mouth=3; $eye=0; $q.mct = $(if ($q.t -lt 95) { 1.0 } else { 0.0 })
              $armA = $(if ($q.t -lt 20) { 0.5 + 0.9*($q.t/20) } else { 1.4 + 0.18*[math]::Sin($q.t/4) })
              if ($q.t -eq 20) { Say 'Truque barato, mas funciona.' 80 }
              if ($q.t -ge 20 -and $q.t -lt 90 -and $q.t % 2 -eq 0) { $motes.Add($fxs, $fys, ($rnd.NextDouble()-0.5)*3, -2 - 2*$rnd.NextDouble(), 40, 5, @('#FFD84A','#B58CFF','#FFFFFF')[$rnd.Next(3)], 0.04, $rnd.Next(2) -eq 0)
                $motes.Add($cx + ($rnd.NextDouble()-0.5)*110, $gy0 - 6, 0, -1.5 - 1.5*$rnd.NextDouble(), 45, 4, '#D9C2FF', -0.01, $false) }
              if ($q.t -eq 55) { if ($rnd.Next(2)) { foreach ($i in 1..22) { $motes.Add($rnd.NextDouble()*$sw, -10, 0, 1.5 + 2*$rnd.NextDouble(), 150, 6, @('#FFD84A','#FFFFFF','#B58CFF','#FF8FB3')[$rnd.Next(4)], 0.03, $true) } } else { foreach ($i in 1..9) { Heart ($cx + $rnd.Next(-90,90)) ($baseY - $rnd.Next(20,130)) } } }
              if ($q.t -gt 105) { Next-State } }
    'spores' { $eye=1; $mouth=3; $syT=1+0.08*[math]::Sin($q.t/5)
               if ($q.t -eq 1) { Say 'Esporos. Não respire fundo.' 100 }
               if ($q.t % 3 -eq 0) { $motes.Add($cx+($rnd.NextDouble()-0.5)*34, $baseY-24*$S, ($rnd.NextDouble()-0.5)*2, -1.4, 75, 4, '#FFF2A8', -0.01, $true) }
               if ($q.t -gt 115) { Next-State } }
    'flutter' { $eye=1; $mouth=3; $blush=1; $syT=1.05
              if ($q.t -lt $q.left) { $tgt = $q.fh + 12*[math]::Sin($q.t/20); $q.vh = $q.vh*0.93 + ($tgt-$q.h)*0.0008; $q.h += $q.vh
                $q.vx += (($q.dir*1.1 + 0.5*[math]::Sin($q.t/50)) - $q.vx)*0.04; $q.x += $q.vx; if ($q.x -gt $maxX-30) { $q.dir = -1 } elseif ($q.x -lt $minX+30) { $q.dir = 1 }; $leanT = $q.vx*0.1 }
              else { $q.vx *= 0.95; $q.x += $q.vx; $q.vh = [math]::Max(-1.6, $q.vh - 0.05); $q.h += $q.vh
                if ($q.h -le 0) { $q.h = 0; $q.vh = 0; $q.sy = 0.8; $q.sv = 0.0; $q.wob = 1.0; Say 'Pouso concluído. Sem aplausos.' 60; Set-State 'idle' } }
              if ($q.t % 3 -eq 0) { $motes.Add($fxs, $fys, ($rnd.NextDouble()-0.5)*0.8, 0.3, 45, 5, @('#FFB8F0','#BFFFE0','#FFFFFF','#FFF2A8')[$rnd.Next(4)], 0.02, $rnd.Next(3) -eq 0) } }
    'breath' { $mouth=5; $eye=2
              if ($q.t -lt 30) { $syT=1.4; $tipT=0.3; if ($q.t % 6 -eq 0) { $motes.Add($cx - 6, $baseY - 8*$S, -0.4, -0.8, 30, 7, '#B8B8B8', -0.01, $false); $motes.Add($cx + 6, $baseY - 8*$S, 0.4, -0.8, 30, 7, '#B8B8B8', -0.01, $false) } }
              elseif ($q.t -lt 78) { $syT=0.85; $eye=3; $mouth=10; if ($q.t -eq 30) { Say 'Rawr. Pronto, assustei.' 50; $q.shake = 10 }
                foreach ($i in 1..3) { $motes.Add($mxs + $q.dir*10, $mys, $q.dir*(4 + 3*$rnd.NextDouble()), -0.6 + 1.2*$rnd.NextDouble(), 20 + $rnd.Next(12), 10 + 6*$rnd.NextDouble(), @('#FF5A1F','#FF8A3D','#FFD84A','#FFF2A8')[$rnd.Next(4)], -0.03, $false) } }
              else { $eye=0; $mouth=0 }
              if ($q.t -gt 95) { Mood 1; Next-State } }
    'gallop' { $eye=1; $mouth=3; $blush=1; $q.x += $q.dir*5.0; $q.h = 14*[math]::Abs([math]::Sin($q.t*0.28)); $syT = 1.0 + 0.12*[math]::Cos($q.t*0.56); $leanT = $q.dir*0.28
              if ($q.x -gt $maxX) { if (-not ($rnd.Next(2) -and (Try-SlimeCross 1))) { $q.x = $maxX; $q.dir = -1 } } elseif ($q.x -lt $minX) { if (-not ($rnd.Next(2) -and (Try-SlimeCross -1))) { $q.x = $minX; $q.dir = 1 } }
              if ($q.t % 2 -eq 0) { $rb4 = @('#FF6B6B','#FFD84A','#7BE88B','#6BB8FF'); foreach ($j in 0..3) { $motes.Add($cx - $q.dir*14, $baseY - 10*$S - $q.h*0.3 + ($j-1.5)*7, 0, -0.1, 40, 8, $rb4[$j], 0.0, $false) } }
              if ($q.t % 7 -eq 0) { $motes.Add($fxs, $fys, ($rnd.NextDouble()-0.5)*2, -1, 35, 5, '#FFFFFF', 0.03, $true) }
              if ($q.t -gt $q.left) { $q.h = 0; Set-State 'excited'; Say 'Ok, já deu.' 70 } }
    'potion' { $armT=1.0; $eye=0; $mouth=0; $pc4 = @('#FFFFFF','#5BA8F0','#9B6FE0','#FF8FB3','#FFD84A')[$q.pcol]
              if ($q.t -lt 20) { $armA = 0.4 + 0.9*($q.t/20) }
              elseif ($q.t -lt 55) { $armA = 1.3 + 0.12*[math]::Sin($q.t*0.7); $mouth=1; $eye=2; if ($q.t % 7 -eq 0) { $motes.Add($cx + 8*$S, $baseY - 26*$S, 0.3, -1.2, 28, 5, '#CFF3FF', -0.02, $false) } }
              if ($q.t -eq 55) { $q.bottle = 0; $q.hue = $q.pcol; $q.hueUntil = $fr + 1300 + $rnd.Next(800); $q.sy = 1.6; $q.sv = 0.0; $q.wob = 1.0; $q.shake = 10; Poof $cx ($baseY - 20*$S) @($pc4,'#FFFFFF') 22; Say 'Gosto duvidoso. Mudei de cor, aparentemente.' 80 }
              if ($q.t -gt 55) { $eye=3; $mouth=3 }
              if ($q.t -gt 90) { Set-State 'excited' } }
    'portal' { $eye=3; $mouth=1
              if ($q.t -lt 20) { $eye=0; $mouth=0 }
              elseif ($q.t -lt 70) { $u = ($q.t-20)/50; $e3 = $u*$u*(3-2*$u); $q.x += ($q.pA-$q.x)*0.07; $q.scl = [math]::Max(0.02, 1-$e3); $q.spin = $e3*540 }
              elseif ($q.t -eq 70) { $q.scl = 0.02; $q.pAt = 0.0; $q.x = $q.pB; $q.pBt = 1.0 }
              elseif ($q.t -lt 100) { $q.scl = 0.02 }
              elseif ($q.t -lt 150) { $u = ($q.t-100)/50; $e3 = $u*$u*(3-2*$u); $q.scl = [math]::Max(0.02, $e3); $q.spin = -(1-$e3)*540; $eye=3; $mouth=3 }
              else { $q.scl = 1.0; $q.spin = 0.0; $q.pBt = 0.0; Set-State 'excited'; Say 'Cheguei. Andar é opcional.' 70; $q.shake = 8 } }
    'focus' {
        $tp=2; $eyeDx=1.2; $eyeDy=.65; $syT=.93+.5*$air*($life.Breath-.4)
        $hb=[int](-not $q.reducedMotion -and $q.t%150 -ge 136)
        if ($q.pomo -ne 'work') { Set-State 'idle' }
    }
    'alert' { $k0 = $q.akind
              if ($q.t -eq 1) { Say $q.atext 700 1; if ($k0 -eq 'bell') { Emo '!' '#FF5C7A' 90 } }
              if ($k0 -eq 'water') { $armT=1.0; $eye=0; $mouth=0; if ($q.t -lt 20) { $armA = 0.4 + 0.9*($q.t/20) } else { $armA = 1.3 + 0.12*[math]::Sin($q.t*0.7); $mouth=1; $eye=2 }; if ($q.t -gt 80) { $q.bottle = 0; Mood 1; Next-State } }
              elseif ($k0 -eq 'stretch') { $syT=1.55; $armT=1.0; $armA=1.35; $armLT=1.0; $armLA=1.35; $mouth=5; $eye=2; if ($q.t -gt 110) { Next-State } }
              elseif ($k0 -eq 'weak') { $syT=0.78; $eye=0; $mouth=7; if ($q.t % 30 -eq 5) { Tear ($cx + $(if ($rnd.Next(2)) { 10 } else { -12 })) ($baseY - 9*$q.sy*$S) }; if ($q.t -gt 150) { Next-State } }
              else { $q.h = 12*[math]::Abs([math]::Sin($q.t*0.2)); $armT=1.0; $armA=1.2+0.3*[math]::Sin($q.t/3); $armLT=1.0; $armLA=1.2+0.3*[math]::Sin($q.t/3+2); $eye = $(if ($k0 -eq 'bell') { 3 } else { 1 }); $mouth=3
                if ($k0 -eq 'cheer' -and $q.t -eq 5) { Poof $cx ($baseY - 20*$S) @('#FFD84A','#FF8FB3','#FFFFFF') 14; Heart ($cx + 10) ($baseY - 40*$S) }
                if ($q.t -gt 140) { $q.h = 0; Next-State } } }
    'eat' {
        $fruit=[int]$q.fruitColor; $meal=$slimeMeals[$fruit]
        $bite=[array]::IndexOf($meal.bites,[int]$q.t)
        $eye=if ($q.t -lt $meal.bites[0]-4) {0} else {1}
        $mouth=if ($q.fruit -and $q.t%8 -lt 4) {1} else {3}
        $blush=[int]($q.t -ge $meal.bites[0])
        $eyeDx=[FX]::Clamp(($q.fx-$cx)/(12*$S), -2, 2); $eyeDy=.5
        if ($q.fruit) {
            $pull=if ($q.t -lt 7) {.12} else {.25}
            $q.fx+=($mxs-$q.fx)*$pull; $q.fy+=($mys-$q.fy)*$pull
            $squeeze=if ($fruit -eq 3 -and $q.t -lt $meal.bites[0] -and $q.t -gt 12) {.77} else {1.0}
            $fsc.ScaleY += ($squeeze-$fsc.ScaleY)*.30; $fsc.ScaleX=1+(1-$fsc.ScaleY)*.42
        }
        if ($bite -ge 0) {
            $eye=2; $mouth=10; $syT=if ($fruit -eq 3) {.82} else {.94}
            Play-SlimeSound $meal.note
            $pieces=if ($fruit -eq 1) {7} else {3}
            for ($i=0; $i -lt $pieces; $i++) {
                $motes.Add($mxs, $mys, ($rnd.NextDouble()-.5)*4, -.5-$rnd.NextDouble()*2, 23, 2+$i%3, $meal.crumbs, .12, $false)
            }
            if ($bite -eq 2) { Complete-SlimeMeal $fruit }
            else { Set-SlimeFruitBite ($bite+1) }
        }
        if ($q.t -eq $meal.finish) { Say $meal.text 82; Heart $cx ($baseY-30*$S) }
        if ($q.t -ge $meal.finish+20) { Set-State $(if ($q.pomo -eq 'work') {'focus'} else {'idle'}) }
    }
    'yawn'  {
        $u=[FX]::Clamp($q.t/64, 0, 1)
        $open=[math]::Sin([math]::PI*$u)
        $syT=1+.32*$open-.43*$u*$u
        $eye=if ($open -gt .28 -or $u -gt .83) {2} else {0}
        $mouth=if ($open -gt .55) {5} elseif ($open -gt .20) {1} else {0}
        $armT=.72*$open; $armLT=$armT; $armA=1.3; $armLA=1.3
        if ($q.t -ge 64) { Set-State 'nest' }
    }
    'startle' { }
    'giggle' { $eye=1; $mouth=8; $blush=1; $syT=0.9+0.12*[math]::Sin($q.t*0.9); $leanT=0.18*[math]::Sin($q.t*0.45)
              if ($q.h -gt 0) { $q.vh -= 0.6; $q.h += $q.vh; if ($q.h -le 0) { $q.h=0; $q.vh=0 } }
              if ($q.t -gt $q.left) { Set-State 'idle' } }
    'look'  { $eye=0; $mouth=0; $eyeDx=[math]::Round(2.2*[math]::Sin($q.t/20)); $leanT=0.12*[math]::Sin($q.t/20); if ($q.t -eq 2) { Emo '?' '#FFD84A' 90 }
              if ($q.t -gt $q.left) { Next-State } }
    'kiss'  { $eye=0; $wink=1; $mouth=4; $blush=1; if ($q.t -eq 30) { Heart ($cx + 10*$S) ($baseY - 30*$S); Heart ($cx + 16*$S) ($baseY - 38*$S); Mood 1 }
              if ($q.t -gt $q.left) { Next-State } }
    'sneeze' { if ($q.t -lt 45) { $syT=1.0+0.4*($q.t/45); $eye=2; $mouth=5; $tipT=0.2*($q.t/45) }
              elseif ($q.t -eq 45) { $q.sy=0.5; $q.sv=0.0; $q.wob=1.0; $eye=2; $mouth=1; $q.shake=10; Say 'Atchim. Perdão.' 50; Droplets 8 ($cx + $q.dir*14*$S) ($baseY - 16*$S) '#CFF3FF' $false }
              else { $eye = if ($q.t -lt 75) { 2 } else { 0 }; $mouth = if ($q.t -lt 75) { 1 } else { 0 }; if ($q.t -lt 60) { $q.x = [FX]::Clamp($q.x - $q.dir*1.5, $minX, $maxX) } }
              if ($q.t -gt 95) { Set-State 'idle' } }
    'dance' { $eye=1; $mouth=3; $blush=1; $leanT=0.35*[math]::Sin($q.t/9); $syT=0.88+0.14*[math]::Sin($q.t/4.5+1.0); $q.x = [FX]::Clamp($q.x + 0.9*[math]::Cos($q.t/18), $minX, $maxX)
              if ($q.t % 55 -eq 1) { Emo ([string][char]$(if ($rnd.Next(2)) { 0x266A } else { 0x266B })) '#7FB8FF' 50 }
              if ($q.t -gt $q.left) { Next-State } }
    'espiar' { $syT=1.38; $eye=0; $mouth=0; $eyeDx=[math]::Round(2.5*[math]::Sin($q.t/22)); $leanT=0.3*[math]::Sin($q.t/22); if ($q.t -gt $q.left) { Next-State } }
    'farejar' { $syT=0.8+0.07*[math]::Sin($q.t/3); $leanT=0.22*$q.dir; $eyeDx=1.5*$q.dir; $eyeDy=1.0; $mouth=1; $q.x=[FX]::Clamp($q.x + 0.6*$q.dir, $minX, $maxX); if ($q.t -gt $q.left) { Next-State } }
    'sacudir' { $eye=2; $mouth=5; $leanT=0.45*[math]::Sin($q.t*1.3); if ($q.t -eq 10 -or $q.t -eq 30) { Droplets 6 $cx ($baseY - 18*$S) '#CFF3FF' $false }; if ($q.t -gt $q.left) { Next-State } }
    'derreter' { if ($q.t -lt 180) { $syT=1.0-0.62*[math]::Min(1.0, $q.t/90); $eye=2; $mouth=0 } else { $syT=1.25; $eye=0; $mouth=1; if ($q.t -eq 180) { $q.wob=1.0 } }; if ($q.t -gt $q.left) { Next-State } }
    'sol' { $syT=0.74+0.03*[math]::Sin($q.t/16); $eye=1; $mouth=3; $blush=1; $leanT=0.1; if ($q.t -gt $q.left) { Next-State } }
    'tremer' { $syT=0.86; $eye=2; $mouth=5; $leanT=0.07*[math]::Sin($q.t*2.4); if ($q.t -gt $q.left) { Next-State } }
    'entrar' { $syT=1.15; $eye=1; $mouth=3; $q.scl=[math]::Max(0.05, 1 - $q.t/$q.left); if ($q.t -ge $q.left) { Set-State 'idle'; Enter-SlimeHome ([datetime]::Now) } }
    'pensar' { $eye=0; $mouth=0; $eyeDx=1.5; $eyeDy=-1.0; $leanT=0.08; $syT=1.04+0.02*[math]::Sin($q.t/20); if ($q.t -eq 20) { Emo '...' '#9FF4FF' 90 }; if ($q.t -gt $q.left) { Next-State } }
    'ver' { $eye=0; $mouth=0; $eyeDx=2.5*[math]::Sign($mx-$cx); $eyeDy=-0.6*[int]($my -lt $baseY-60*$S); $leanT=0.14*[math]::Sign($mx-$cx); $syT=1.12; if ($q.t -gt $q.left) { Next-State } }
    'tocar' { $p=[math]::Max(0.0, [math]::Sin($q.t/12.0)); $eye=0; $mouth=1; $eyeDx=2*$q.dir; $leanT=0.5*$p*$q.dir; $syT=1.0-0.12*$p; if ($q.t -eq 19 -or $q.t -eq 94) { Ring ($cx + 15*$S*$q.dir) ($baseY - 8*$S) '#CFF3FF' 40 .5 }; if ($q.t -gt $q.left) { Next-State } }
    'ouvir' { $eye=2; $mouth=0; $leanT=0.28; $syT=1.18+0.02*[math]::Sin($q.t/8); if ($q.t -gt $q.left) { Next-State } }
    'provar' { $eyeDy=1.0; $mouth=$(if (($q.t % 30) -lt 15) { 1 } else { 0 }); $leanT=0.2*$q.dir; $syT=0.78; $eye=$(if ($q.t -gt 70) { 2 } else { 0 }); if ($q.t -gt $q.left) { Next-State } }
    'cochilar' { $eye=2; $mouth=0; $u=($q.t % 100)/100.0; $syT=0.9-0.14*$u; $leanT=0.18*$u; if ($q.t -eq $q.left) { $q.wob=0.8 }; if ($q.t -gt $q.left) { Next-State } }
    'respirar' { $eye=2; $mouth=0; $syT=1.0+0.16*[math]::Sin($q.t/16.0); if ($q.t -gt $q.left) { Next-State } }
    'nest' {
        $u=[FX]::Clamp($q.t/$q.nestFrames, 0, 1); $ease=$u*$u*(3-2*$u)
        $q.x=$q.nestFrom+($q.nestTo-$q.nestFrom)*$ease
        $step=if ($q.reducedMotion -or $q.fixed) {0} else {[math]::Sin($q.t*.42)*(1-$u)}
        $syT=.91-.32*$ease+.045*$step; $eye=if ($u -lt .58) {0} else {2}
        $lid=1; $mouth=0; $armT=.52*[math]::Sin([math]::PI*$u); $armA=1.32
        if (($fr-$q.lastInput) -lt 3) { Set-State 'wake' }
        elseif ($u -ge 1) { Set-State 'sleep' }
    }
    'sleep' {
        if ($night -and $night.Running -and ($fr-$q.lastInput) -lt 3) { $night.Wake(); $life.Dream=$null }
        $syT=.52+1.7*$air*($life.Breath-.5); $eye=2; $mouth=-1; $blush=1
        $zzz.Text=if ($q.reducedMotion) {'zZ'} else {@('z','zZ','zZz')[[int]([math]::Floor($q.t/47))%3]}
        $zzz.Opacity=if ($q.reducedMotion) {.5} else {.42+.22*[math]::Sin($q.t/27)}
        [Windows.Controls.Canvas]::SetLeft($zzz,$q.x+14*$S)
        [Windows.Controls.Canvas]::SetTop($zzz,($gy0-17*$S-16))
        if (($fr-$q.lastInput) -lt 3) { Set-State 'wake' }
    }
    'wake' {
        $u=[FX]::Clamp($q.t/35, 0, 1)
        $syT=.55+.45*$u+.23*[math]::Sin([math]::PI*$u)
        $eye=if ($u -lt .23) {2} else {0}; $lid=[int]($u -lt .6)
        $mouth=if ($u -lt .58) {1} else {0}
        $armT=.7*[math]::Sin([math]::PI*$u); $armLT=$armT; $armA=1.4; $armLA=1.4
        if ($u -ge 1) { Set-State 'idle' }
    }
    'pet'   { $syT=1-.04*$blob.PetStrength; $leanT=$blob.PetLean; $eye = $(if ($q.t -lt 8) { 0 } elseif ($q.t -gt 90 -or $q.mood -gt 80) { 5 } else { 1 }); $mouth=3; $blush=1
              if ($petStart) { Send-SlimeEvent 'pet'; Mood 1.2; $q.playMemory[1]++; Play-SlimeSound 740 }
              if ($hov -and ($petStart -or $fr % 14 -eq 0) -and $blob.PetActive) { Heart ($mx + $rnd.Next(-12,12)) ($my - 18) }
              if ($q.mood -lt 35 -and $fr % 40 -eq 0) { Tear ($cx + $(if ($rnd.Next(2)) { 10 } else { -12 })) ($baseY - 9*$q.sy*$S) }
              if (-not $blob.PetActive) { Set-State 'idle' } }
    'drag'  { $tipT=0.85; $syT = 1.4 + ([FX]::Clamp([math]::Abs($q.vh)*0.02, 0, 0.25)); $leanT = [FX]::Clamp(-$q.vx*0.05, -0.8, 0.8); $eye=3; $mouth=10; $q.wob = 0.6
              if ([math]::Abs($q.vx)+[math]::Abs($q.vh) -lt 3) { $q.mood = [FX]::Clamp($q.mood + 0.02, 0, 100); if ($q.mood -ge 35) { $eye=1; $mouth=3; $blush=1 } else { $eye=0; $mouth=7 } }
              if ($down) { $nx = [FX]::Clamp($mx-$q.dox, 14, $sw-14); $nh = [FX]::Clamp($gy0 - ($my-$q.doy), 0, $gy0 - 22*$S)
                $shaken=Update-ShakeGesture ($nx-$q.x) ($nh-$q.h) ([DateTime]::Now)
                if ($shaken) {
                    Invoke-GelDistress 2 'shake'
                    $q.dizzyUntil=$fr+180
                    $eye=4; $mouth=2; $tipT=.45; $syT=.88+.18*[math]::Sin($fr*1.4); $q.wob=1.5
                    if (-not $q.reducedMotion) { $q.shake=5; $q.spin=18*[math]::Sin($fr*.8) }
                } else { $q.spin=0 }
                $q.vx = ($nx-$q.x)*0.5 + $q.vx*0.5; $q.vh = ($nh-$q.h)*0.5 + $q.vh*0.5; $q.moved += [math]::Abs($nx-$q.x) + [math]::Abs($nh-$q.h); $q.x = $nx; $q.h = $nh
                if ($q.vx -lt -5 -and $q.x -le 20) { Start-Wall (-1) }
                elseif ($q.vx -gt 5 -and $q.x -ge $sw-20) { Start-Wall 1 }
                elseif ($q.vh -gt 5 -and $q.h -ge $gy0 - 24*$S) { Start-Ceil } }
              else { $q.drag = $false; $win.Cursor = [Windows.Input.Cursors]::Hand
                if (Test-BlenderDrop $mx $my) { Start-Blending }
                elseif (Test-SlimeToyDrop $mx $my) { Start-SlimeToy }
                elseif ($q.moved -lt 8) {
                    $gel.pokes=if ($fr-$gel.pokeAt -lt 74) {$gel.pokes+1} else {1}
                    $gel.pokeAt=$fr
                    Send-SlimeEvent 'poke'
                    if ($gel.pokes -ge 3) { Set-State 'flinch'; Invoke-GelDistress ([math]::Min(2,$gel.pokes-2)) 'poke'
                        if ($gel.pokes -eq 6) { Mood (-4); Say 'Última vez que aviso. Depois eu me mudo para outro canto.' 120 2 }
                        elseif ($gel.pokes -ge 9) { Mood (-2); Say 'Ok. Pode continuar. Não vou reagir.' 120 2 } }
                    else { Set-State 'boing' }
                }
                else { $q.vx = [FX]::Clamp($q.vx, -24, 24); $q.vh = [FX]::Clamp($q.vh, -24, 24); if ($q.h -lt 40) { $q.vh = [math]::Max($q.vh, 4 + [math]::Abs($q.vx)*0.2) }
                  $spd = [math]::Abs($q.vx)+[math]::Abs($q.vh); Set-State 'fall'
                  if ($spd -gt 14) { Send-SlimeEvent 'throw'; if ($q.mood -ge 60) { Mood 1; Say 'Velocidade respeitável.' 50 } else { Mood (-2); Say 'Isso foi desnecessário.' 50 } }
                  elseif ($spd -lt 6 -and $q.h -lt 60) { Send-SlimeEvent 'gentle'; Mood 3; Say ($(if ($q.mood -ge 60) { 'Passeio aprovado.' } else { 'Pelo menos foi gentil.' })) 60 } } } }
    'flinch' {
        $syT=Get-GelCompression $(if ($q.t -lt 11) {.48} else {.83})
        $eye=if ($q.t -lt 9) {8} elseif ($q.t -lt 21) {7} else {0}
        $mouth=if ($q.t -lt 11) {11} else {7}; $brow=-1
        if ($q.t -ge 30) { Set-State 'idle' }
    }
    'toy' {
        $toyPose=Update-SlimeToy ($down -and -not $menuOpen)
        $syT=$toyPose.stretch; $eye=$toyPose.eye; $mouth=$toyPose.mouth
        $brow=$toyPose.brow; $armT=$toyPose.arm; $armLT=$toyPose.arm; $armA=$toyPose.armAngle; $armLA=$toyPose.armAngle
        $fluidTarget=$toyPose.gel; $flowTarget=$toyPose.flow; $volumeTarget=$toyPose.volume
        $bias=$toyPose.width
        if (-not $q.reducedMotion) { $q.spin=$toyPose.tilt }
    }
    'blend' {
        $elapsed = $q.blendClock.Elapsed.TotalSeconds
        if ($elapsed -ge $blendDuration -and -not $q.blendReleaseClock) { Press-BlenderButton }
        if ($q.blendReleaseClock) {
            $release = $q.blendReleaseClock.Elapsed.TotalSeconds
            if ($release -ge $blendReleaseDuration) { Finish-Blending }
            else {
                $u = $release / $blendReleaseDuration
                $start = $q.blendRelease
                $q.x = $start.x + ((Get-BlenderExitX)-$start.x)*$u
                $q.h = $start.h*(1-$u)
                if (-not $q.reducedMotion) { $q.h += 125*$ou*[math]::Sin([math]::PI*$u) }
                $q.spin = $start.spin*(1-$u)
                $eye=4; $mouth=1; $syT=.76 - .47*[math]::Pow($u,3)
                $fluidTarget=(1-$u)*.85; $volumeTarget=(1-$u)*.6
                $sclFit = [math]::Min(1.0,2.25*$ou/$S); $q.scl = $sclFit + (1-$sclFit)*$u
                Draw-BlenderMix @{amount=$start.amount*(1-$u); hit=0; power=1-$u; side=1; since=1; spin=$elapsed*5} $elapsed $true
                Update-BlenderAudio $release $true
            }
        } else {
            $pose = Get-BlenderPose $elapsed
            $q.x=$pose.x; $q.h=$pose.h; $q.spin=$pose.angle; $q.blendAmount=$pose.amount
            $eye=if ($pose.hit -gt .56) { 8 } elseif ($pose.voice) { 7 } else { 3 }
            $mouth=if ($pose.voice) { 11 } else { 7 }
            $brow=if ($pose.hit -gt .46) {-1} else {1}
            $tipT=.08+.22*$pose.travel; $syT=$pose.stretch; $bias=$pose.width
            $fluidTarget=[FX]::Clamp(.24+.45*$pose.power+.63*$pose.hit, 0, 1)
            $flowTarget=[math]::Sin($pose.spin)*(.5+.45*$pose.power)
            $volumeTarget=[FX]::Clamp($pose.hit*.95+.17*$pose.amount, 0, 1)
            $armT=.6; $armLT=.6; $armA=1.0; $armLA=1.0
            if ($pose.beat -ge 0 -and $pose.beat -ne $q.blendBeat) {
                $q.blendBeat=$pose.beat
                $force=[FX]::Clamp($blendBeatForce[$pose.beat]*$gelResponse[$q.gelIntensity], 0, 1)
                $q.sy=[FX]::Clamp(1-.85*$force, .14, 1)
                if ($q.reducedMotion) { $q.sy=1+($q.sy-1)*.68 }
                $q.sv=0; $eye=8; $mouth=11; $brow=-1
                if ($pose.beat -in 0,5,9,13,16) {
                    $cries=@('Não.','Isso é geleia minha.','Tire-me daqui.','As lâminas, sério?','Péssima ideia.')
                    Say $cries[@(0,5,9,13,16).IndexOf($pose.beat)] 24 2
                }
            }
            $q.wob=if ($q.reducedMotion) { 0 } else { .6 + 2.0*$pose.hit }
            $q.scl=[math]::Min(1.0,2.25*$ou/$S)
            Draw-BlenderMix $pose $elapsed $false
            Update-BlenderAudio $elapsed $false
        }
    }
    'flee' {
        $eye=3; $mouth=10; $tipT=.25; $syT=.92+.18*[math]::Sin($q.t*.7); $leanT=$q.dir*.35
        if (-not $q.blenderOpen -or -not $q.blenderFear) {
            $q.h=0; Set-State 'idle'
        } else {
            $distance=$q.fleeTarget-$q.x
            $step=if ($q.reducedMotion) {3.5} else {6.5}
            $q.x+=([math]::Sign($distance)*[math]::Min($step,[math]::Abs($distance)))
            $q.h=if ($q.reducedMotion) {0} else {14*[math]::Abs([math]::Sin($q.t*.36))}
            if ([math]::Abs($q.fleeTarget-$q.x) -lt 1) {
                $q.h=0; $q.vx=0; $q.vh=0; Set-State 'idle'
                Say 'Longe daquele liquidificador. Decisão sensata.' 130
            }
        }
    }
    'fall' {
        $previousX=$q.x; $previousH=$q.h
        $half=[FX]::Clamp(12*$S*$q.sxv, 9*$S, 23*$S)
        $impactForecast.Predict($q.x, $q.h, $q.vx, $q.vh, $sw, $half, $gy0-24*$S)
        $q.vh -= .6
        $nextX=$q.x+$q.vx; $nextH=$q.h+$q.vh
        $q.x=[FX]::Clamp($nextX, 14, $sw-14); $q.h=$nextH
        $q.vx*=.99
        $pose=Get-SlimeAirPose $q.vh $q.vx $q.h $false
        $syT=$pose.stretch; $eye=$pose.eye; $mouth=$pose.mouth; $eyeDy=$pose.gaze; $brow=$pose.brow
        $tipT=$pose.tip; $q.spin=$pose.rotation; $leanT=[FX]::Clamp(-$q.vx*.034, -.55, .55)
        if ($impactForecast.Frames -eq 1 -and $impactForecast.Target -in 'left','right') {
            $q.x=$impactForecast.WallX
            $q.h=[math]::Max(0.0,$previousH+$q.vh*$impactForecast.Fraction)
            Start-Wall $(if ($impactForecast.Target -eq 'left') {-1} else {1})
            $syT=$q.sy; $eye=8; $mouth=11; $tipT=0; $leanT=0
        }
        elseif ($impactForecast.Frames -eq 1 -and $impactForecast.Target -eq 'ceil') {
            $q.x=[FX]::Clamp($previousX+($nextX-$previousX)*$impactForecast.Fraction, $minX, $maxX)
            Start-Ceil
            $syT=$q.sy; $eye=8; $mouth=11; $tipT=0; $leanT=0
        }
        elseif ($q.h -le 0) {
            if ($impactForecast.Frames -eq 1) { $q.x=[FX]::Clamp($previousX+($nextX-$previousX)*$impactForecast.Fraction, $minX, $maxX) }
            Start-SlimeLanding (-$q.vh)
            $syT=$q.landing.compression; $eye=2; $mouth=2; $tipT=0; $leanT=0
        }
    }
    {$_ -in 'land','splat'} {
        if (-not $q.landing) { Start-SlimeLanding 17 }
        $pose=Get-SlimeLandingPose $q.t
        $syT=$pose.stretch; $eye=$pose.eye; $mouth=$pose.mouth; $eyeDy=$pose.gaze
        $q.x=[FX]::Clamp($q.landing.origin+$q.landing.slide*$pose.slideProgress, $minX, $maxX)
        if ($q.st -eq 'splat' -and $q.t -eq 54) { Say (@('Remontado. Sem ajuda, aliás.','Continuo inteiro. Quase.','Isso não foi agradável.')[$rnd.Next(3)]) 53 }
        if ($q.t -ge $q.landing.length) { Set-State 'idle' }
    }
    'wall'  { $eye=0; $mouth=2; $impact=$q.wallImpact; $strength=$impact.strength
              $settle = @(15,27,40)[$strength]
              $bodyHalf = (15 + $strength*2)*$S
              if ($q.drag) {
                if ($down) {
                  $q.hold++; $q.t = [math]::Min($q.t,$settle); $eye=3; $mouth=1
                  $distance = if ($q.side -lt 0) { $mx } else { $sw-$mx }
                  if ($impact.pull -lt 1) { $impact.threadStart = $q.py }
                  $impact.pull = [FX]::Clamp(($distance - 9*$S)*0.55, 0, 20*$S)
                  $syT = 0.37 + $impact.pull/(50*$S)
                  $q.py += (([FX]::Clamp($my+$q.woff, 60, $gy0-$bodyHalf)) - $q.py)*0.35
                  if ($impact.pull -ge 20*$S) {
                    $q.x = [FX]::Clamp($(if ($q.side -lt 0) { 24*$S } else { $sw - 24*$S }), $minX, $maxX)
                    $q.h = [math]::Max(0.0,$gy0 - $q.py - 9*$S)
                    $q.dox = $mx - $q.x; $q.doy = $my - ($gy0 - $q.h); $q.vx = 0.0; $q.vh = 0.0
                    $impact.pull = 0
                    Set-State 'drag'; Say 'Ok, de novo.' 30; Play-SlimeSound 370
                  }
                } else {
                  $q.drag = $false; $impact.pull = 0
                  $win.Cursor = [Windows.Input.Cursors]::Hand; $q.t = [math]::Max($q.t,$settle)
                }
              } elseif ($q.t -lt $settle) {
                $settling = $q.t / $settle
                $syT = Get-GelCompression (@(0.49,0.32,0.19)[$strength] + @(0.05,0.14,0.27)[$strength]*$settling)
                if (-not $q.reducedMotion) {
                    $syT += (.045+.055*$strength)*[math]::Sin($q.t*.54)*(1-$settling)
                    if ($strength -eq 2 -and $q.t -ge 6 -and $q.t -le 22) {
                        $syT+=.2*[math]::Sin([math]::PI*($q.t-6)/16)
                    }
                }
                $eye = if ($strength -gt 0) { 4 } else { 0 }
                $slip=if ($q.reducedMotion) {0} else {$impact.tangent*.23*[math]::Exp(-$q.t*.14)}
                $q.py=[FX]::Clamp($q.py+.13+$slip, $bodyHalf, $gy0-$bodyHalf)
              } else {
                $q.vs = [math]::Min(2.1+0.28*$strength, $q.vs + 0.035)
                $pulse = if ($q.reducedMotion) { 0.75 } else { 0.28 + 0.72*[math]::Pow([math]::Sin($q.t/12),2) }
                $spd = $q.vs*$pulse*($S/2)
                $q.py += $spd; $syT = .49 + .19*$pulse; $mouth=1
                $leanT = if ($q.reducedMotion) { 0 } else { $q.side*(0.12 + 0.24*$pulse) }
                if (-not $q.reducedMotion -and $strength -gt 0 -and $q.t -ge $impact.nextDrip -and $q.py -lt $gy0-$bodyHalf) {
                  $impact.nextDrip = $q.t + $rnd.Next(29,48)
                  $px = if ($q.side -lt 0) { 5*$S } else { $sw - 5*$S }
                  Add-WallDrop $px ($q.py + $bodyHalf*0.6) (-$q.side*0.22*$S) (0.35*$S)
                }
              }
              if ($q.st -eq 'wall' -and -not $q.drag -and $q.py + $bodyHalf -ge $gy0) {
                $impact.threadStart = $q.py
                Set-State 'peel'
              } }
    'peel'  { $eye=2; $mouth=2; $syT=0.32 + 0.28*[math]::Sin([math]::PI*$q.t/20); $leanT=0
              if ($q.t -ge 20) { $q.x=if ($q.side -lt 0) {26*$S} else {$sw-26*$S}; $q.h=0; $q.vx=-$q.side*5; Start-SlimeLanding 11 } }
    'ceil'  { $eye=0; $mouth=2
              if ($q.drag) {
                if ($down) { $q.hold++; $q.t = [math]::Min($q.t, 35); $syT = 0.34; $eye = if ($q.hold -lt 40) { 4 } else { 3 }; $mouth = 1
                  $q.x += (([FX]::Clamp($mx + $q.woff, 40, $sw - 40)) - $q.x)*0.35
                  if ($my -gt 19*$q.sy*$S + 90) { $q.h = $gy0 - 19*$q.sy*$S; $q.dox = $mx - $q.x; $q.doy = $my - ($gy0 - $q.h); $q.vx = 0.0; $q.vh = 0.0; Set-State 'drag'; Say 'Ok, de novo.' 30 } }
                else { $q.drag = $false; $win.Cursor = [Windows.Input.Cursors]::Hand; $q.t = [math]::Max($q.t, 30) } }
              elseif ($q.t -lt 40) { $syT = 0.34; $eye = 4; $leanT = 0 }
              else { $syT = 0.34 + ($q.t-40)*0.028; $tipT = 0.6; $eye = 3; $mouth = 1; $q.wob = 0.6
                if (-not $q.reducedMotion -and $rnd.Next(14) -eq 0) { Add-CeilingDrip ($q.x + $rnd.Next(-10,10)) (19*$q.sy*$S) } }
              if (-not $q.drag -and $q.t -gt 75) { $q.h = $gy0 - 24*$S; $q.vh = -1.0; $q.vx = 0.0; $q.sy = 1.3; $q.sv = 0.0; Set-State 'fall' } }
    'plop'  { $syT = if ($q.t -lt 35) { 0.3 } else { 1.0 }; $eye = if ($q.t -lt 35) { 2 } else { 0 }; $blush = 1
              if ($q.t -gt 85) { Set-State 'idle' } }
    'type'  { $tp=1; $eyeDx=1.0; $mouth=1; $hb = if (([int]([math]::Floor($q.t/4)) % 2) -eq 0) {1} else {0}
              if ($q.h -gt 0) { $q.vh -= 0.6; $q.h += $q.vh; if ($q.h -le 0) { $q.h=0; $q.vh=0 } }
              if (-not $typing) { Mood 3; Set-State 'excited'; Say 'Terminou de digitar. Eu esperei.' 70 } }
  }
  # saltos (hop / excited / boing)
  if ($q.st -in 'hop','excited','boing','startle') {
    switch ($q.sub) {
      0 {
        $q.subT++
        $windup=if ($q.st -eq 'boing') {10} elseif ($q.st -eq 'startle') {5} else {8}
        $u=[FX]::Clamp($q.subT/$windup, 0, 1)
        $depth=if ($q.reducedMotion) {.22} elseif ($q.st -eq 'boing') {.48} else {.36}
        $syT=1-$depth*$u*$u; $eye=2; $mouth=2; $brow=-1
        if ($q.subT -ge $windup) {
            if ($q.st -eq 'hop' -and $q.routine.Site -ge 0 -and ($q.fixed -or $q.reducedMotion -or $q.quiet -or
                $mind.Focus -or $mind.Concentrated -or $q.pomo -eq 'work' -or $perch.On)) {
                $q.routine.Cancel()
                $mind.FinishEffect($true)
                Set-State 'idle'
                break
            }
            if ($q.st -eq 'hop' -and $q.routine.Site -ge 0) {
                $distance=$q.routine.Destination-$q.x
                $q.dir=[math]::Sign($distance)
                $q.hopVx=[math]::Min(5.0,[math]::Abs($distance)/(2*$q.hopV/.6+2))
            } elseif ($q.x+$q.dir*60 -gt $maxX -or $q.x+$q.dir*60 -lt $minX) { $q.dir=-$q.dir }
            $q.vh=$q.hopV; $q.vx=$q.dir*$q.hopVx; $q.sub=1
            $syT=if ($q.reducedMotion) {1.13} else {1.41}
            $q.sy=$syT; $q.sv=0; $eye=3; $mouth=1; $brow=1
            if ($q.st -eq 'boing') {
                Play-SlimeSound 660
                Say ($(if ($q.mood -ge 70) {'Gostei.'} elseif ($q.mood -lt 30) {'Hm?'} else {'Boing. Pronto.'})) 60
            }
        }
      }
      1 {
        $q.h+=$q.vh; $q.vh-=.6; $q.x=[FX]::Clamp($q.x+$q.vx, $minX, $maxX)
        $pose=Get-SlimeAirPose $q.vh $q.vx $q.h $q.happy
        $syT=$pose.stretch; $tipT=$pose.tip; $q.spin=$pose.rotation
        $eye=$pose.eye; $mouth=$pose.mouth; $brow=$pose.brow; $eyeDy=$pose.gaze
        $leanT=[FX]::Clamp($q.vx*.1, -.5, .5); $blush=[int]($q.happy -and $q.vh -ge -7)
        if ($q.h -le 0 -and $q.vh -lt 0) {
            if ($q.st -eq 'hop' -and $q.routine.Site -ge 0) {
                $arrived=$q.routine.Land($mind,$q.x,$q.hopV,$q.hunger,$sw)
                if (-not $arrived -and $q.routine.Site -lt 0) { $mind.FinishEffect($true) }
                $q.hunger=$q.routine.Hunger(([datetime]::Now-$q.fedAt).TotalMinutes)
                if ($arrived -or $q.routine.Site -lt 0) { $q.hops=1; $q.nextSave=[datetime]::Now }
            }
            Start-SlimeLanding (-$q.vh) -jump
            $syT=$q.landing.compression; $eye=2; $mouth=2; $tipT=0; $leanT=0
        }
      }
      2 {
        $q.subT++; $pose=Get-SlimeLandingPose $q.subT
        $syT=$pose.stretch; $eye=$pose.eye; $mouth=$pose.mouth
        if ($q.subT -ge $q.landing.length) {
            $q.hops--
            if ($q.hops -gt 0) { $q.sub=0; $q.subT=0 }
            elseif ($q.st -in 'boing','startle') { Set-State 'idle' }
            else { Next-State }
        }
      }
    }
  }
  if ($motionState -in 'fall','hop','excited','boing','startle','flutter','float','type' -and (Test-BlenderLanding $motionX $motionHeight $q.x $q.h)) {
      Start-Blending
      $eye=7; $mouth=7
  }
  elseif ($motionState -in 'fall','hop','excited','boing','startle','flutter','float' -and $q.toy -and (Test-SlimeToyLanding $motionHeight $q.h $q.x)) {
      Start-SlimeToy
  }
  if ($q.st -eq 'excited' -and $q.sub -eq 1 -and [math]::Abs($q.vh) -lt 4) { $eye=6; $mouth=8 }
  if ($q.st -eq 'startle' -and $q.sub -eq 1 -and $q.vh -gt 0) { $eye=3; $mouth=10; $brow=1 }
  if ($q.st -eq 'hop' -and $q.sub -eq 1 -and [math]::Abs($q.vh) -lt 5) {
    if ($q.mood -lt 30) { $mouth=7 } elseif ($q.mood -gt 80) { $eye=1; $mouth=3; $blush=1 }
  }
  $q.wp += $(if ($q.st -eq 'flutter') { 0.7 } elseif ($q.h -gt 2) { 0.55 } elseif ($q.form -eq 2) { 0.14 } else { 0.1 })
  if ($q.st -in 'type','focus') { $q.cxs = 22.0 }
  if ($rnd.Next(300) -eq 0 -and $q.st -eq 'idle') { $q.wob = 0.7 }
  if (-not $q.reducedMotion -and $q.st -in 'idle','look','wave','pet') {
      $nearby=[math]::Abs($mx-$cx) -lt 180*$S -and [math]::Abs($my-$baseY) -lt 126*$S
      if ($nearby -and -not $menuOpen) {
          $eyeDx=[FX]::Clamp(($mx-$cx)/(30*$S), -2.2, 2.2)
          $eyeDy=[FX]::Clamp(($my-($baseY-13*$S))/(43*$S), -1.15, .85)
          if ($q.st -eq 'look' -and $eyeDy -lt -.8) { $brow=1 }
      }
  }
  $q.gazeX += ($eyeDx-$q.gazeX)*.26
  $q.gazeY += ($eyeDy-$q.gazeY)*.30

  # --- molas (squash & stretch)
  if ($q.st -in 'idle','wave','focus','sleep') { $syT *= 1 - .06*$life.Heat; $leanT += $life.Lean }
  if ($q.weatherFlex -ne 1.0 -and $q.st -notin 'toy','blend','wall','peel','ceil') {
      $syT = 1 + ($syT - 1)*$q.weatherFlex
      $q.wob *= $q.weatherFlex*0.1 + 0.9
  }
  $q.sv = ($q.sv + ($syT - $q.sy)*0.22)*0.82; $q.sy = [FX]::Clamp($q.sy + $q.sv, 0.12, 1.9)
  $q.lv = ($q.lv + ($leanT - $q.lean)*0.18)*0.8; $q.lean += $q.lv
  $q.tip += ($tipT-$q.tip)*0.15; $q.wob *= 0.96; $q.edge *= 0.975
  $q.armR += ($armT-$q.armR)*0.15; $q.armRA = $armA; $q.armL += ($armLT-$q.armL)*0.15; $q.armLA = $armLA
  $q.sxv = ([FX]::Clamp(1/[math]::Sqrt($q.sy), 0.68, 2.3)) * $bias
  if ($q.st -in 'wall','peel') { $q.sxv = [FX]::Clamp(0.86/[math]::Pow($q.sy,0.66), 1.0, 2.25) }
  if ($q.st -eq 'toy') { Update-ToyBodyContact }
  $blob.cx=$q.cxs; $blob.sx=$q.sxv; $blob.sy=$q.sy; $blob.tip=$q.tip; $blob.lean=$q.lean; $blob.wob=$q.wob; $blob.wobPh=$fr*0.5; $blob.edge=$q.edge; $blob.t=$fr
  $blob.eye=$eye; $blob.mouth=$mouth; $blob.blush=$blush; $blob.eyeDx=$eyeDx; $blob.typing=$tp; $blob.hb=$hb; $blob.armR=$q.armR; $blob.armRA=$q.armRA; $blob.bub=$q.bub; $blob.armL=$q.armL; $blob.armLA=$q.armLA; $blob.ball=$q.ball; $blob.wink=$wink; $blob.form=$(if ($q.ball -gt 0.001) { 0 } else { $q.form }); $blob.hue=$q.hue; $blob.wf=$q.wp; $blob.bottle=$q.bottle; $blob.cap=$q.cap; $blob.glasses=$q.glasses; $blob.snack=$q.snack
  $blob.eyeDx=$q.gazeX; $blob.eyeDy=$q.gazeY; $blob.brow=$brow; $blob.lid=$lid
  Update-GelDeformation
  $blob.faceLagX=if ($q.reducedMotion) {0} else {$gel.faceX}
  $blob.faceLagY=if ($q.reducedMotion) {0} else {$gel.faceY}
  $blob.highlightLag=$blob.faceLagX*.82
  if ($q.st -in 'drag','fall') {
      $fluidTarget=[math]::Min(.9,([math]::Abs($q.vx)+[math]::Abs($q.vh))/28)
      $flowTarget=[FX]::Clamp($q.vx/20, -1, 1)
  } elseif ($q.st -in 'wall','peel','ceil','splat') {
      $fluidTarget=[math]::Max(.28,$q.wob*.75)
      $volumeTarget=[FX]::Clamp((.68-$q.sy)*1.6, 0, .90)
  }
  if ($q.reducedMotion) { $fluidTarget*=.28; $flowTarget=0; $volumeTarget*=.6 }
  $blob.fluid+=($fluidTarget-$blob.fluid)*.42
  $blob.fluidFlow+=($flowTarget-$blob.fluidFlow)*.32
  $blob.fluidVolume+=($volumeTarget-$blob.fluidVolume)*.45
  $blob.eyeSpread=if ($q.st -eq 'splat' -and -not $q.reducedMotion) { 5*(1-([FX]::Clamp(($q.t-8)/21, 0, 1))) } else { 0 }
  if ($gel.flash -gt 0) {
      $gel.flash--
      if ($q.st -in 'drag','land','splat','wall','ceil','toy','flinch') {
          $blob.eye=if ($gel.flash -gt 7) {8} elseif ($gel.strain -gt .5) {4} else {7}
          $blob.mouth=if ($gel.flash -gt 9) {11} else {9}
          $blob.brow=-1
      }
  }
  if ($q.st -eq 'boing' -and $q.t -eq 1) { $q.playMemory[0]++ }
  if ($gel.flash -le 0 -and $q.dizzyUntil -ge $fr -and $q.st -in 'drag','fall','idle','hop','splat') { $blob.eye=4; $blob.mouth=2 }
  if ($gel.flash -le 0 -and $q.blendSadUntil -ge $fr -and $q.st -in 'fall','idle','hop','splat') { $blob.eye=7; $blob.mouth=7 }
  $blob.accessory = $q.accessory
  if ($q.hatChoice -ge 0) { $blob.cap=$q.hatChoice }
  elseif ($q.st -in 'nest','sleep','wake') { $blob.cap=1 }
  # Keep the flattened silhouette and expression visible until the body recovers.
  $blob.impactBare=($q.st -in 'wall','peel','ceil' -or ($q.st -eq 'blend' -and $q.blendBeat -ge 0) -or ($q.st -in 'land','splat' -and $q.sy -lt .78) -or ($q.st -eq 'toy' -and ($q.toy.reverse -gt 0 -or $q.toy.pressure -ge .48)))
  $life.Fuel = $q.fuel
  $life.Hesitating = $q.hesitateUntil -gt $fr
  $life.HesitationPhase = if ($life.Hesitating) { 1-($q.hesitateUntil-$fr)/24.0 } else { 0 }
  if ($point.Active -or $point.Strength -gt 0) {
      $blocked = $typing -or $q.quiet -or $q.reducedMotion -or $q.st -notin 'idle','look' -or $q.drag -or
          $q.asking -or $q.dormindo -or $q.pomo -eq 'work' -or -not $q.observeWindow -or $menuOpen
      $point.Tick($dt/60.0,$q.dipOrigin.X,$q.dipOrigin.Y,$q.dipScale,$q.x,($gy0-$q.h-10*$S),$S,$mx,$my,$blocked)
      $life.PointX=$point.X; $life.PointY=$point.Y; $life.PointStrength=$point.Strength
  }
  $life.Run($blob, $q.st, $q.x, $q.h, $eyeDx, $eyeDy, $q.dir, $q.reducedMotion)
  if ($q.st -eq 'movement') { $visualLift=Update-SlimeMovement $blob }
  if ($blob.Paint($wb) -and $blob.SplashChanged()) { Update-SplashPalette }

  # --- posicao e overlays
  $baseY = $gy0 - $q.h
  $img.Opacity = $spriteOpacity
  $bx = $q.x; $by = $baseY
  $jx = 0.0; if ($q.shake -gt 0) { $q.shake--; if (-not $q.reducedMotion) { $jx = [math]::Sin($fr*2.7)*[math]::Min(4,$q.shake*0.5) } }; $hd = (19*$q.sy + 23*$q.ball)*$S; $scl.ScaleX = $q.scl; $scl.ScaleY = $q.scl
  if ($q.st -eq 'ceil') { $rot.Angle = 180; [Windows.Controls.Canvas]::SetLeft($img, $q.x - 32*$S); [Windows.Controls.Canvas]::SetTop($img, -44*$S) }
  elseif ($q.st -in 'wall','peel') {
    $px0 = if ($q.side -lt 0) { 0 } else { $sw }; $bx = $px0 - $q.side*$q.wallImpact.pull; $by = $q.py; $ang = if ($q.side -lt 0) { 90 } else { -90 }
    if ($q.st -eq 'peel') { $u = [FX]::Clamp($q.t/20, 0, 1); $e2 = $u*$u*(3-2*$u); $xt = if ($q.side -lt 0) { 26*$S } else { $sw - 26*$S }
      $ang = $ang*(1-$e2); $bx = $px0 + ($xt-$px0)*$e2; $by = $q.py + ($gy0 - $S - $q.py)*$e2
      if (-not $q.reducedMotion) { $by -= 6*$S*[math]::Sin([math]::PI*$e2) } }
    $rot.Angle = $ang; [Windows.Controls.Canvas]::SetLeft($img, $bx - 32*$S); [Windows.Controls.Canvas]::SetTop($img, $by - 44*$S)
  }
  else { $rot.Angle = $q.spin
    [Windows.Controls.Canvas]::SetLeft($img, $q.x - $q.cxs*$S + $jx); [Windows.Controls.Canvas]::SetTop($img, $baseY - 45*$S - $visualLift) }
  if ($q.wallImpact) { Update-WallGel $bx ($by - $(if ($q.st -eq 'peel') { 3*$S } else { 0 })) }
  if ($gel.splash) { Update-GelSurface }
  if ($gel.trail.Count -or $q.st -in 'fall','toy') { Update-GelRibbon }
  if ($gel.marks.Count) { Update-GelContacts }
  if ($q.st -eq 'blend' -or $img.Clip) { Update-BlenderBodyClip }
  $shadowHeight=$q.h+$visualLift
  $shadow.Width = 24*$q.sxv*$S*0.95*(1+0.8*$q.ball)*$q.scl*([FX]::Clamp(1 - $shadowHeight/360, 0.4, 1))
  $shadow.Height = (2.1 + 1.4*([FX]::Clamp(1 - $shadowHeight/180, 0, 1)))*$S
  $shadow.Opacity = if ($q.st -in 'wall','peel','ceil','blend') { 0 } else { 0.28*$spriteOpacity*([FX]::Clamp(1 - $shadowHeight/240, 0.05, 1)) }
  [Windows.Controls.Canvas]::SetLeft($shadow, $q.x - $shadow.Width/2); [Windows.Controls.Canvas]::SetTop($shadow, $gy0 - 3)
  $glow = $life.Halo*(1 - [math]::Min(1.0,$shadowHeight/240))
  if ($q.st -in 'wall','peel','ceil','blend') { $glow = 0 }
  [FX]::Vis($halo, $glow -gt .02)
  if ($glow -gt .02) {
      if ($q.haloColor -ne $blob.LightColor) {
          $q.haloColor = $blob.LightColor; $r = $q.haloColor -shr 16; $g = ($q.haloColor -shr 8) -band 255; $b = $q.haloColor -band 255
          foreach ($i in 0..2) { $haloInk.GradientStops[$i].Color = [Windows.Media.Color]::FromArgb(@(230,120,0)[$i],$r,$g,$b) }
      }
      $halo.Width = 52*$S; $halo.Height = 9*$S; $halo.Opacity = [math]::Round($glow,2)
      [Windows.Controls.Canvas]::SetLeft($halo, $q.x - 26*$S); [Windows.Controls.Canvas]::SetTop($halo, $gy0 - 5.5*$S)
  }
  if ($focusBadge.card.Visibility -eq 'Visible') {
      $badgeX=if ($q.x+143 -lt $sw) {$q.x+34} else {$q.x-139}
      [Windows.Controls.Canvas]::SetLeft($focusBadge.card,([FX]::Clamp($badgeX, 3, [math]::Max(3,$sw-106))))
      [Windows.Controls.Canvas]::SetTop($focusBadge.card,([math]::Max(5,($baseY-40))))
  }
  $speaking = $fr -le $q.sayUntil
  $musing = -not $speaking -and -not $q.quiet -and $q.st -notin 'blend','sleep' -and ($life.Orbit -ge 1 -or ($q.reducedMotion -and $life.Thinking))
  if ($speaking) { [FX]::Vis($thought, $false) } elseif ($musing) { [FX]::Vis($thought, $true) }
  $talk = if ($bubble.Visibility -eq 'Visible') { $bubble } elseif ($thought.Visibility -eq 'Visible') { $thought } else { $null }
  if ($talk) {
    $talk.Tone($(if ($q.highContrast) { $blob.Pale } else { $blob.Outline }))
    $head = ([Blob]::BY - $blob.Top)*$S
    if ($q.st -eq 'blend') { Set-BlenderSpeechPosition; $bubble.PointDown($q.blenderX) }
    elseif ($q.st -eq 'ceil') { $talk.Under($q.x, $head, $sw) }
    elseif ($q.st -eq 'wall') { $talk.Beside($(if ($q.side -lt 0) { 0 } else { $sw }), $head, $q.py, $sw) }
    else { $talk.Place($q.x, $baseY - $visualLift, $head, 12*$q.sxv*$S, $sw) }
    $talk.Tick($(if ($talk -eq $bubble) { $speaking } else { $musing }), $dt, $q.reducedMotion)
  }
  if ($fr -gt $q.emoUntil) { [FX]::Vis($emo, $false) } else { [FX]::Vis($emo, $true); [Windows.Controls.Canvas]::SetLeft($emo, $q.x + 12*$S); [Windows.Controls.Canvas]::SetTop($emo, $baseY - $hd - 36 - 3*[math]::Sin($fr/4)) }
  $fs = (-not $q.reducedMotion -and $q.st -eq 'fall' -and $q.vh -lt -11)
  if ($fs -or $q.fastFall) { $q.fastFall = $fs; foreach ($i in 0..3) { $l = $lines[$i]
    if ($fs) { $ln = [math]::Min(70, -$q.vh*3.2); $l.Height = $ln; $l.Opacity = 0.45; [Windows.Controls.Canvas]::SetLeft($l, $q.x - 27 + 18*$i); [Windows.Controls.Canvas]::SetTop($l, $baseY - $hd - $ln - 4 - (($fr*7 + $i*31) % 30)) } else { $l.Opacity = 0 } } }
  for ($i=$rings.Count-1; $i -ge 0; $i--) { $r = $rings[$i]; $r.life--
    if ($r.life -le 0) { $cv.Children.Remove($r.el); $rings.RemoveAt($i); continue }
    $u = 1 - $r.life/26; $w = 16 + $u*$r.mw; $r.el.Width = $w; $r.el.Height = $w*$r.fl; $r.el.Opacity = (1-$u)*0.7; $r.el.StrokeThickness = 1 + 3*(1-$u)
    [Windows.Controls.Canvas]::SetLeft($r.el, $r.x - $w/2); [Windows.Controls.Canvas]::SetTop($r.el, $r.y - $w*$r.fl/2) }
  if ($q.mct -gt 0 -or $q.pAt -gt 0 -or $q.pBt -gt 0 -or $q.mcs -gt .001 -or $q.pAs -gt .001 -or $q.pBs -gt .001) {
  $q.mcs += ($q.mct - $q.mcs)*0.12; $q.pAs += ($q.pAt - $q.pAs)*0.15; $q.pBs += ($q.pBt - $q.pBs)*0.15
  if ($q.mcs -gt 0.03) { $mw = 170*$q.mcs; $mh = 40*$q.mcs
    $mc[0].Width = $mw; $mc[0].Height = $mh; [Windows.Controls.Canvas]::SetLeft($mc[0], $q.x - $mw/2); [Windows.Controls.Canvas]::SetTop($mc[0], $gy0 - $mh/2 - 2); $mc[0].Opacity = 0.9*$q.mcs; $mc[0].StrokeDashOffset = $fr*0.15
    $mc[1].Width = $mw*0.62; $mc[1].Height = $mh*0.62; [Windows.Controls.Canvas]::SetLeft($mc[1], $q.x - $mw*0.31); [Windows.Controls.Canvas]::SetTop($mc[1], $gy0 - $mh*0.31 - 2); $mc[1].Opacity = 0.9*$q.mcs; $mc[1].StrokeDashOffset = -$fr*0.2 }
  else { $mc[0].Opacity = 0; $mc[1].Opacity = 0 }
  foreach ($i in 0..1) { $pss = $(if ($i -eq 0) { $q.pAs } else { $q.pBs }); $pxp = $(if ($i -eq 0) { $q.pA } else { $q.pB }); $pe = $pEl[$i]
    if ($pss -gt 0.03) { $pw = 56*$pss; $ph = 100*$pss; $pe.Width = $pw; $pe.Height = $ph; [Windows.Controls.Canvas]::SetLeft($pe, $pxp - $pw/2); [Windows.Controls.Canvas]::SetTop($pe, $gy0 - $ph); $pe.Opacity = [math]::Min(1.0, $pss*1.2)
      if ($fr % 2 -eq 0) { $a = $rnd.NextDouble()*6.283; $motes.Add($pxp + [math]::Cos($a)*$pw/2, $gy0 - $ph/2 + [math]::Sin($a)*$ph/2, -[math]::Sin($a)*1.2, [math]::Cos($a)*1.2, 22, 4, @('#C9A8FF','#7FE8FF','#FFFFFF')[$rnd.Next(3)], 0.0, $false) } }
    else { $pe.Opacity = 0 } }
  }
  if ($q.form -in 1,2,4 -and $q.ball -lt 0.01 -and $q.st -notin 'wall','peel','ceil','flutter','cast','morph' -and $fr % 14 -eq 0) { $motes.Add($fxs, $fys, ($rnd.NextDouble()-0.5), -0.4 - 0.4*$rnd.NextDouble(), 36, 4, $formCols[[int]$q.form][$rnd.Next($formCols[[int]$q.form].Count)], 0.01, $rnd.Next(2) -eq 0) }
  if ($q.fruit) {
    [FX]::Vis($fruitEl, $true)
    $bob=if ($q.fdrag -or $q.st -eq 'eat' -or $q.fruitFalling -or $q.pomo -eq 'work' -or $q.reducedMotion) {0} else {2*[math]::Sin($fr/12)}
    $frot.Angle=if ($q.reducedMotion) {0} else {$q.fruitAngle}
    if (-not $q.fruitFalling -and $q.st -ne 'eat') { $fsc.ScaleX+=(1-$fsc.ScaleX)*.2; $fsc.ScaleY+=(1-$fsc.ScaleY)*.2 }
    [Windows.Controls.Canvas]::SetLeft($fruitEl,$q.fx-12); [Windows.Controls.Canvas]::SetTop($fruitEl,$q.fy-12+$bob)
  } else { [FX]::Vis($fruitEl, $false) }
  if ($q.amb -eq 'rain' -and $fr % 4 -eq 0 -and -not $q.reducedMotion) {
    $dropX = $q.x + ($rnd.NextDouble()-.5)*54*$S
    $motes.Add($dropX, $baseY-65*$S, -.35, 4.4, [int](15*$S), 3, '#A6DFFF', 0, $false)
    if ([math]::Abs($dropX-$q.x) -lt 10*$S) {
        $motes.Add($dropX,$baseY-16*$q.sy*$S,0,.35,18,3,'#E5FAFF',0,$false)
    }
  }
  elseif ($q.amb -and $q.amb -ne 'rain' -and $fr % 4800 -lt 1500 -and $fr % 20 -eq 0) {
    $ax0 = $q.x + ($rnd.NextDouble()-.5)*110*$S; $ay0 = $baseY - (62+14*$rnd.NextDouble())*$S; $fallFrames = [int](($floorY-$ay0)/1.1)
    if ($q.amb -eq 'snow') { $motes.Add($ax0, $ay0, ($rnd.NextDouble()-0.5)*0.4, 1.1, $fallFrames, 3 + 2*$rnd.NextDouble(), '#FFFFFF', 0, $false) }
    elseif ($q.amb -eq 'leaf') { $motes.Add($ax0, $ay0, 0.2 + 0.4*$rnd.NextDouble(), 1.1, $fallFrames, 5, @('#E8923A','#C9552B','#D9A441')[$rnd.Next(3)], 0, $false) }
    else { $motes.Add($ax0, $ay0, ($rnd.NextDouble()-0.5)*0.7, 1.1, $fallFrames, 4, @('#FFB8D0','#FFFFFF','#FFD8E8')[$rnd.Next(3)], 0, $false) } }
  if ($q.special -in 'anonovo','aniv' -and $fr % 120 -eq 40) { Poof ($sw*(0.15 + 0.7*$rnd.NextDouble())) (60 + 200*$rnd.NextDouble()) @('#FFD84A','#FF5C7A','#7FE8FF','#B58CFF','#8DF0B4') 28 }
  if ($q.special -eq 'namorados' -and $fr % 90 -eq 0) { Heart ($rnd.NextDouble()*$sw) ($gy0 - 10) }
  $motes.Tick($dt)
  if ($twin) { try { Update-Twin $mx $my $down $click } catch { Log-Err 'Update-Twin' $_; try { Remove-Twin; $q.splitMul = 1.0; Apply-SlimeScale } catch { } } }
  $dizzy = ($q.dizzyUntil -ge $fr) -or ($q.st -eq 'splat' -and $q.t -lt 60) -or ($q.st -in 'wall','ceil' -and $q.hold -lt 40 -and $q.t -lt 40)
  if ($q.st -eq 'wall') { $stx = if ($q.side -lt 0) { 40 } else { $sw - 40 }; $sty = $q.py - 6 } elseif ($q.st -eq 'ceil') { $stx = $q.x; $sty = 19*$S + 24 } else { $stx = $q.x; $sty = $baseY - 30 }
  if ($dizzy -or $q.wasDizzy) { $q.wasDizzy = $dizzy; foreach ($i in 0..2) { $sv2 = $stars[$i]; if ($dizzy) { [FX]::Vis($sv2, $true); $a = $q.t/9 + $i*2.09
      [Windows.Controls.Canvas]::SetLeft($sv2, $stx + 22*[math]::Cos($a) - 7); [Windows.Controls.Canvas]::SetTop($sv2, $sty + 7*[math]::Sin($a)) } else { [FX]::Vis($sv2, $false) } } }
  for ($i=$drops.Count-1; $i -ge 0; $i--) { $d = $drops[$i]; $d.life--
    if ($d.life -le 0) { $cv.Children.Remove($d.el); $drops.RemoveAt($i); continue }
    if (-not $d.on) { $d.x += $d.vx; $d.y += $d.vy; $d.vy += 0.35; if ($d.y -ge $floorY - 5) { if ($d.ret) { $d.on = $true } else { $d.vy = 0; $d.vx = 0; $d.y = $floorY - 5 } } }
    else { $dx = $q.x - $d.x; $d.x += [math]::Sign($dx)*[math]::Min(2.2,[math]::Abs($dx)); if ([math]::Abs($dx) -lt 4) { $d.life = 0 } }
    if ($d.gelTurn) {
        $grounded=$d.on -or ($d.y -ge $floorY-5)
        if ($grounded) {
            $d.el.Width=$d.gelWidth*1.6; $d.el.Height=$d.gelWidth*.46
            $d.gelTurn.Angle=0; $d.flat=$true
        } else {
            $speed=[math]::Sqrt($d.vx*$d.vx+$d.vy*$d.vy)
            $stretch=1+([FX]::Clamp($speed*.10, 0, .8))
            $d.el.Width=$d.gelWidth/[math]::Sqrt($stretch)
            $d.el.Height=$d.gelWidth*$stretch
            if ($speed -gt .4) { $d.gelTurn.Angle=[math]::Atan2($d.vy,$d.vx)*180/[math]::PI-90 }
        }
    }
    $d.x=[FX]::Clamp($d.x, 0, $sw-$d.el.Width)
    $visibleY=[FX]::Clamp($d.y, 0, $floorY-$d.el.Height)
    $d.el.Opacity = [math]::Min(0.9, $d.life/20); [Windows.Controls.Canvas]::SetLeft($d.el,$d.x); [Windows.Controls.Canvas]::SetTop($d.el,$visibleY) }
  if ($shotMode) { Save-SlimeShot }
} catch { Add-Content "$env:TEMP\slime-err.log" ("{0} [{1}] {2} @ {3}" -f $q.fr, $q.st, $_.Exception.Message, $_.InvocationInfo.PositionMessage.Split("`n")[1]) } })
$assistantTimer = [Windows.Threading.DispatcherTimer]::new()
$assistantTimer.Interval = [TimeSpan]::FromSeconds(1)
$assistantTimer.Add_Tick({
    try { Tick-Assistant } catch { Write-Warning 'Falha na atualização da agenda ou das preferências.' }
})
function Show-Slime {
    $context.going = $null
    if ($cv.Visibility -ne 'Collapsed') { return }
    $context.selfHome = $null
    $q.hiddenUntil = [DateTime]::MinValue
    $cv.Visibility = 'Visible'
    $timer.Interval=[TimeSpan]::FromMilliseconds(16)
    $menuHide.Text = 'Esconder'
    Update-Silence
    Close-SlimeHome
}
# Some da tela e continua ativo, até ser chamado de volta: Ctrl+Alt+H, ícone da bandeja, comando "aparecer" ou abrir o Slime de novo.
function Hide-Slime([switch]$self) {
    $context.going = $null
    $context.selfHome = $null   # quem manda esconder manda ficar; se ele foi por conta própria, Enter-SlimeHome marca a volta
    if ($cv.Visibility -eq 'Collapsed') { return }
    Stop-SlimeSpeechReaction
    if (-not $self) {   # indo sozinho para casa, não fecha o que a pessoa está usando
        Close-SlimeFile
        Close-SlimeMeetingPanels
        if ($brain.score) { $brain.score.Close() }
    }
    if ($q.st -eq 'blend') { Hide-Blender }
    if ($q.toy) { Close-SlimeToy }
    $q.hiddenUntil = [DateTime]::MaxValue
    $cv.Visibility = 'Collapsed'
    $timer.Interval=[TimeSpan]::FromMilliseconds(64)
    if ($q.interactionMenu) { $q.interactionMenu.IsOpen=$false }
    $q.openMenuOnRelease=$false
    if ($q.interactive) {
        $q.interactive=$false
        [void][W]::SetWindowLong($q.hwnd,-20,([W]::GetWindowLong($q.hwnd,-20) -bor 0x20))
    }
    $q.drag = $false; $q.fdrag = $false
    if ($twin -and $twin.drag) { $twin.drag = $false; Set-TwinMode 'fall' 99999 }
    if ($q.st -eq 'drag') { Set-State 'fall' }
    $menuHide.Text = 'Mostrar Slime'
    Update-Silence
    Show-SlimeHome
    if (-not $self -and -not $q.hideTip) { $q.hideTip = $true; $tray.ShowBalloonTip(5000, 'Slime escondido', 'Continuo ativo. Ctrl+Alt+H me traz de volta.', 'None') }
}
$tray = [Windows.Forms.NotifyIcon]::new()
$tray.Icon = [Drawing.SystemIcons]::Information
$tray.Text = 'Assistente Slime'
$tray.ContextMenuStrip = [Windows.Forms.ContextMenuStrip]::new()
$menuPreferences = $tray.ContextMenuStrip.Items.Add('Meu Slime')
$menuPreferences.Add_Click({ Open-Preferences })
$menuAgenda = $tray.ContextMenuStrip.Items.Add('Agenda')
$menuAgenda.Add_Click({ Open-Agenda })
$menuTasks = $tray.ContextMenuStrip.Items.Add('Tarefas')
$menuTasks.Add_Click({ Open-Tasks })
$menuNotes = $tray.ContextMenuStrip.Items.Add('Caderno')
$menuNotes.Add_Click({ Open-Notes })
$menuWorld = $tray.ContextMenuStrip.Items.Add('Refúgio')
$menuWorld.Add_Click({ Open-World })
$menuBlender=$tray.ContextMenuStrip.Items.Add('Liquidificador')
$menuBlender.Add_Click({ if ($q.blenderOpen) { Hide-Blender } else { Show-Blender } })
foreach ($kind in 'press','pinball','trampoline') {
    $menuToy=$tray.ContextMenuStrip.Items.Add($slimeToyNames[$kind])
    $menuToy.Tag=$kind
    $menuToy.Add_Click({param($sender,$eventArgs) Toggle-SlimeToy ([string]$sender.Tag)})
}
$menuFood=$tray.ContextMenuStrip.Items.Add('Jogar fruta')
$menuFood.Add_Click({ if (-not $q.fruit -and $q.st -ne 'eat') { Spawn-Fruit } })
$menuCommands = $tray.ContextMenuStrip.Items.Add('Comandos')
$menuCommands.Add_Click({ Open-Ask })
$menuQuiet = $tray.ContextMenuStrip.Items.Add('Modo silencioso')
$menuQuiet.Checked = $q.manualQuiet
$menuQuiet.Add_Click({
    $q.manualQuiet = -not $q.manualQuiet
    $menuQuiet.Checked = $q.manualQuiet
    Update-Silence
    try { Save-State } catch { [void][Windows.MessageBox]::Show('Não foi possível salvar a preferência.') }
})
$menuSplit = $tray.ContextMenuStrip.Items.Add('Dividir ou juntar')
$menuSplit.Add_Click({ if ($twin) { Join-Slime } else { Split-Slime } })
$menuHide = $tray.ContextMenuStrip.Items.Add('Esconder')
$menuHide.Add_Click({ if ($cv.Visibility -eq 'Collapsed') { Show-Slime } else { Request-SlimeHide } })
$menuExit = $tray.ContextMenuStrip.Items.Add('Sair')
$menuExit.Add_Click({ $win.Close() })
$tray.Add_DoubleClick({ if ($cv.Visibility -eq 'Collapsed') { Show-Slime } else { Open-Agenda } })
$win.Add_Closing({
    param($sender,$eventArgs)
    if ($q.soulWork) { $eventArgs.Cancel=$true; Say 'Espere a Alma terminar antes de sair.' 180 1 }
})
$win.Add_Loaded({ $tray.Visible = $true; Set-SlimeScale $q.preferredScale; Update-SlimeContrast; Move-SlimeMonitor $q.monitorName; Update-SlimeFocusBadge; $timer.Start(); $assistantTimer.Start(); if ($env:MASCOTE_TEST) { $tray.Visible = $false } })
try {
    [void]$win.ShowDialog()
} finally {
    $timer.Stop()
    $assistantTimer.Stop()
    if ($night) { $night.Stop() }
    if ($q.asking -and $q.dlg) { $q.dlg.Close() }
    if ($q.agenda) { $q.agenda.Close() }
    if ($q.preferences) { $q.preferences.Close() }
    if ($q.taskWindow) { $q.taskWindow.Close() }
    Close-SlimeFile
    Close-SlimeMeetingPanels
    if ($q.notesWindow) { $q.notesWindow.Close() }
    if ($q.worldWindow) { $q.worldWindow.Close() }
    if ($q.mindWindow) { $q.mindWindow.Close() }
    if ($q.actionWindow) { $q.actionWindow.Close() }
    if ($q.movementWindow) { $q.movementWindow.Close() }
    if ($q.voiceWindow) { $q.voiceWindow.Close() }
    if ($brain.score) { $brain.score.Close() }
    if ($q.starWindow) { $q.starWindow.Close() }
    if (-not $q.soulRestored) {
        try { Save-State } catch { Write-Warning 'Não foi possível salvar o estado ao sair.' }
        try { Save-SlimeMind } catch { Log-Err 'Save-SlimeMind' $_ }
    }
    try { Stop-SlimeBrain } catch { Log-Err 'Stop-SlimeBrain' $_ }
    $tray.Visible = $false
    $tray.Dispose()
    Close-SlimeHome
    Stop-DownloadWatcher
    Stop-BlenderAudio
    if ($q.soundPlayer) { $q.soundPlayer.Dispose() }
    if ($q.soundStream) { $q.soundStream.Dispose() }
    $activateEvent.Dispose()
    $instanceLock.Dispose()
    if ($q.soulRestored) {
        Start-Process powershell.exe -WindowStyle Hidden -WorkingDirectory $PSScriptRoot -ArgumentList ('-STA -NoProfile -ExecutionPolicy Bypass -File "'+$PSCommandPath+'"')
    }
}
} finally {
    if ($slimeDpiContext -ne [IntPtr]::Zero) { [void][W]::SetThreadDpiAwarenessContext($slimeDpiContext) }
}
