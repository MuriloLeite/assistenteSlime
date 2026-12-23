# Mascote (Clawd): anda, voa de jetpack, cai de paraquedas e digita num notebook quando voce digita. Esc para sair.
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
Add-Type @'
using System; using System.Runtime.InteropServices;
public class W { [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h,int i);
 [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h,int i,int v);
 [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int k); }
'@

$S = 6
$core = @(
 "....OOOOOOOOO....",
 "....OOEOOOEOO....",
 "....OOOOOOOOO....",
 "....OOOOOOOOO....",
 "....OOOOOOOOO....")
$legsA = @("....O.O...O.O....","....O.O...O.O....")
$legsB = @(".....O.O.O.O.....",".....O.O.O.O.....")

function Brush($hex) { [Windows.Media.BrushConverter]::new().ConvertFromString($hex) }
function Box($c, [double]$x, [double]$y, [double]$w, [double]$h, $fill) {
  $r=[Windows.Shapes.Rectangle]::new(); $r.Width=$w*$S; $r.Height=$h*$S; $r.Fill=$fill
  [Windows.Controls.Canvas]::SetLeft($r,$x*$S); [Windows.Controls.Canvas]::SetTop($r,$y*$S)
  [void]$c.Children.Add($r); $r }
function Px($c, $grid, $y0, $fill) {
  for ($r=0; $r -lt $grid.Count; $r++) { for ($i=0; $i -lt $grid[$r].Length; $i++) {
    $ch = $grid[$r][$i]; if ($ch -eq '.') { continue }
    $b = if ($ch -eq 'E') { Brush '#2B1A14' } else { $fill }
    [void](Box $c $i ($y0+$r) 1 1 $b) } } }
function Grp($parent) { $g=[Windows.Controls.Canvas]::new(); [void]$parent.Children.Add($g); $g }

$orange = Brush '#E8704F'; $grey = Brush '#9AA0A6'; $dark = Brush '#5F6368'
$spr = [Windows.Controls.Canvas]::new(); $spr.Width=17*$S; $spr.Height=7*$S

# jetpack (dois tanques) + chamas
$jet = Grp $spr
foreach ($cx in 0,15) { [void](Box $jet $cx 1 2 5 $grey); [void](Box $jet $cx 0.5 2 0.8 $dark) }
$flames = Grp $spr
$fl = @(); foreach ($cx in 0,15) { [void](Box $flames $cx 6 2 1 (Brush '#FFC857')); $fl += Box $flames $cx 7 2 1.5 (Brush '#F25C2A') }

Px $spr $core 0 $orange
$cA = Grp $spr; Px $cA $legsA 5 $orange
$cB = Grp $spr; Px $cB $legsB 5 $orange
$arms = Grp $spr; [void](Box $arms 2 2 2 2 $orange); [void](Box $arms 13 2 2 2 $orange)

# notebook: tampa (vista de tras), base e maos digitando
$lap = Grp $spr
$lid = Box $lap 3 2 11 4 (Brush '#C5CAD1'); [void](Box $lap 8 3.2 1.2 1.2 $dark)
[void](Box $lap 2 6 13 0.8 $dark)
$handL = Box $lap 4 5 2 1 $orange; $handR = Box $lap 11 5 2 1 $orange

# paraquedas
$chute = [Windows.Controls.Canvas]::new()
$p = [Windows.Shapes.Path]::new()
$p.Data = [Windows.Media.Geometry]::Parse("M 0,-30 A 51,40 0 0 1 102,-30 Q 76,-20 51,-30 Q 26,-20 0,-30 Z")
$p.Fill = Brush '#F6B59E'; $p.Stroke = Brush '#A34A2E'; $p.StrokeThickness = 3
[void]$chute.Children.Add($p)
foreach ($pair in @(@(0,6),@(51,51),@(102,96))) {
  $l=[Windows.Shapes.Line]::new(); $l.X1=$pair[0]; $l.Y1=-30; $l.X2=$pair[1]; $l.Y2=0
  $l.Stroke = Brush '#A34A2E'; $l.StrokeThickness=2; [void]$chute.Children.Add($l) }
[void]$spr.Children.Add($chute)

$cv = [Windows.Controls.Canvas]::new(); [void]$cv.Children.Add($spr)
$win = [Windows.Window]::new()
$win.WindowStyle='None'; $win.AllowsTransparency=$true; $win.Background=[Windows.Media.Brushes]::Transparent
$win.Topmost=$true; $win.ShowInTaskbar=$false; $win.Content=$cv
$win.Left=0; $win.Top=0
$win.Width=[Windows.SystemParameters]::PrimaryScreenWidth; $win.Height=[Windows.SystemParameters]::PrimaryScreenHeight
$win.Add_SourceInitialized({
  $h = [Windows.Interop.WindowInteropHelper]::new($win).Handle
  [void][W]::SetWindowLong($h,-20,([W]::GetWindowLong($h,-20) -bor 0x20 -bor 0x80 -bor 0x08000000)) })

$wa = [Windows.SystemParameters]::WorkArea
$sw = $win.Width; $sprW = 17*$S; $sprH = 7*$S
$ground = $wa.Bottom - $sprH
$st = ''; $x = $sw*0.3; $y = -150.0; $dir = 1; $t = 0; $fr = 0; $lastKey = -9999; $flyY = 150; $left = 0
$rnd = [Random]::new()
$keys = @(8,9,13) + (32..90) + (96..111) + (186..226)   # sem mouse, Esc nem modificadores

function Vis($el, $on) { $el.Visibility = if ($on) {'Visible'} else {'Collapsed'} }
function Set-State($new) {
  $script:st=$new; $script:t=0
  Vis $chute ($new -eq 'chute'); Vis $flames ($new -in 'fly','land'); Vis $lap ($new -eq 'type')
  Vis $arms ($new -ne 'type'); Vis $cA $true; Vis $cB $false
  if ($new -eq 'walk') { $script:left = 180 + $rnd.Next(240) }
  if ($new -eq 'fly') { $script:flyY = 80 + $rnd.Next([int]($ground*0.4)); $script:left = 240 + $rnd.Next(200) }
}
Set-State 'chute'

$timer = [Windows.Threading.DispatcherTimer]::new(); $timer.Interval=[TimeSpan]::FromMilliseconds(16)
$timer.Add_Tick({
  if ([W]::GetAsyncKeyState(0x1B) -band 0x8000) { $win.Close(); return }
  $script:fr++; $script:t++
  foreach ($k in $keys) { if ([W]::GetAsyncKeyState($k) -band 0x8000) { $script:lastKey = $script:fr; break } }
  $typing = ($script:fr - $script:lastKey) -lt 90
  if ($typing -and $script:st -ne 'type' -and $script:st -ne 'land') {
    if ($script:y -lt $ground - 2) { Set-State 'land' } else { $script:y = $ground; Set-State 'type' } }
  switch ($script:st) {
    'walk' {
      $script:x += 2.5*$script:dir; $script:y = $ground
      $f = [int]([math]::Floor($script:t/8)) % 2
      Vis $cA ($f -eq 0); Vis $cB ($f -eq 1)
      if ($script:x -gt $sw-$sprW) { $script:dir=-1 } elseif ($script:x -lt 0) { $script:dir=1 }
      if ($script:t -gt $script:left) { Set-State 'fly' } }
    'fly' {
      if ($script:y -gt $script:flyY) { $script:y -= 3 } else { $script:y = $script:flyY + 12*[math]::Sin($script:t/10); $script:x += 4*$script:dir }
      if ($script:x -gt $sw-$sprW) { $script:dir=-1 } elseif ($script:x -lt 0) { $script:dir=1 }
      if ($script:t -gt $script:left) { Set-State 'chute' } }
    'chute' {
      $script:y += 1.6; $script:x += 0.9*[math]::Sin($script:t/25) + 0.4*$script:dir
      $script:x = [math]::Max(0,[math]::Min($sw-$sprW,$script:x))
      if ($script:y -ge $ground) { $script:y=$ground; Set-State 'walk' } }
    'land' {
      $script:y += 7
      if ($script:y -ge $ground) { $script:y=$ground; Set-State 'type' } }
    'type' {
      $a = ([int]([math]::Floor($script:t/4)) % 2) -eq 0
      [Windows.Controls.Canvas]::SetTop($handL, $(if ($a) {5} else {4.5})*$S)
      [Windows.Controls.Canvas]::SetTop($handR, $(if ($a) {4.5} else {5})*$S)
      if (-not $typing) { Set-State 'walk' } }
  }
  if ($flames.Visibility -eq 'Visible') { foreach ($f in $fl) { $f.Height = (1 + $rnd.NextDouble()*1.5)*$S } }
  [Windows.Controls.Canvas]::SetLeft($spr,$script:x); [Windows.Controls.Canvas]::SetTop($spr,$script:y)
})
$timer.Start()
[void]$win.ShowDialog()
