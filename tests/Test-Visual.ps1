param([string]$Preview='')
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path "$root/slime-core.cs")) { $root=$PSScriptRoot }
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.Xaml
Add-Type -Path "$root\slime-core.cs","$root\slime-life.cs" -ReferencedAssemblies PresentationFramework,PresentationCore,WindowsBase,System.Xaml
$fail=[Collections.ArrayList]::new()
function Check($name,[bool]$ok) { if ($ok) { "  ok   $name" } else { "  FALHOU  $name"; [void]$fail.Add($name) } }
function Same($a,$b) { [Convert]::ToBase64String($a) -ceq [Convert]::ToBase64String($b) }
function Get-Changed($a,$b) { $n=0; for ($i=0; $i -lt $a.Length; $i+=4) { if ($a[$i] -ne $b[$i] -or $a[$i+1] -ne $b[$i+1] -or $a[$i+2] -ne $b[$i+2]) { $n++ } }; $n }
function Get-Alpha($a) { $n=0; for ($i=3; $i -lt $a.Length; $i+=4) { if ($a[$i]) { $n++ } }; $n }

# --- luz do núcleo
function Get-Lit([double]$think,[double]$pulse=0,[double]$wave=0) { $b=[Blob]::new(); $b.coreR=2.5; $b.think=$think; $b.pulse=$pulse; $b.wave=$wave; , $b.Render() }
$dark=Get-Lit 0; $half=Get-Lit .5; $full=Get-Lit 1
Check 'a luz se espalha com a intensidade' ((Get-Changed $dark $full) -gt (Get-Changed $dark $half) -and (Get-Changed $dark $full) -gt 150)
Check 'a luz fica dentro do corpo' ((Get-Alpha $dark) -eq (Get-Alpha $full))
Check 'o pulso da resposta anda para fora' (-not (Same (Get-Lit 0 1 .2) (Get-Lit 0 1 .8)))
$life=[Life]::new(2); $blob=[Blob]::new()
$life.Show($blob)
Check 'sem pensar não há halo' ($life.Halo -eq 0 -and $blob.pulse -eq 0)
$life.Thinking=$true; $life.Advance(.25); $life.Show($blob)
Check 'pensando acende o halo' ($life.Halo -gt .5)
$life.Thinking=$false; $life.Advance(.25); $life.Delivered(); $life.Advance(.2); $life.Show($blob)
Check 'resposta pulsa' ($blob.pulse -gt .5 -and $life.Halo -gt .5)
$life.Advance(.25); $life.Advance(.25); $life.Show($blob)
Check 'o pulso termina' ($blob.pulse -eq 0 -and $life.Halo -eq 0)
$life.Still=$true; $life.Thinking=$true; $life.Advance(.25); $life.Show($blob)
Check 'movimento reduzido não pulsa' ($life.Halo -eq 0 -and $blob.think -eq 0)

# --- chapéu com peso: uma queda de verdade, a 60 quadros por segundo
function Get-HatPath([bool]$reduced,[string]$state='fall') {
    $l=[Life]::new(3); $b=[Blob]::new(); $h=0.0; $v=9.0; $landed=0
    for ($i=0; $i -lt 160; $i++) {
        if ($landed -eq 0) { $v-=.6; $h+=$v; if ($h -le 0 -and $i) { $h=0; $v=0; $landed=$i } }
        $l.Move(100,$h,1/60.0,$state,$reduced); $l.Advance(1/60.0); $l.Show($b)
        [pscustomobject]@{i=$i;y=$b.hatY;x=$b.hatX;h=$h;landed=$landed}
    }
}
$path=@(Get-HatPath $false)
$air=@($path | Where-Object { -not $_.landed }); $ground=@($path | Where-Object { $_.landed })
Check 'na subida o chapéu fica para trás' ((@($air | Select-Object -First 8).y | Measure-Object -Maximum).Maximum -ge 1)
Check 'no ar ele flutua' (($air.y | Measure-Object -Minimum).Minimum -le -1)
Check 'no impacto ele desce' ((@($ground | Select-Object -First 10).y | Measure-Object -Maximum).Maximum -ge 1)
Check 'depois assenta' (@($ground | Select-Object -Skip 60 | Where-Object { $_.y -or $_.x }).Count -eq 0)
Check 'no máximo 3 px' (@($path | Where-Object { [math]::Abs($_.y) -gt 3 -or [math]::Abs($_.x) -gt 3 }).Count -eq 0)
Check 'movimento reduzido: chapéu fixo' (@(Get-HatPath $true | Where-Object { $_.y -or $_.x }).Count -eq 0)
Check 'na parede: chapéu fixo' (@(Get-HatPath $false 'wall' | Where-Object { $_.y -or $_.x }).Count -eq 0)
foreach ($wear in @{cap=2},@{form=1},@{accessory=2}) {
    $b=[Blob]::new(); foreach ($k in $wear.Keys) { $b.$k=$wear[$k] }
    $a=$b.Render(); $b.hatY=-2; $c=$b.Render()
    Check "o adereço $($wear.Keys) se move" (-not (Same $a $c))
}
$b=[Blob]::new(); $a=$b.Render(); $b.hatY=-2; $b.hatX=2
Check 'sem chapéu nada muda' (Same $a $b.Render())

# --- luz por hora
Check 'meio-dia é neutro' ([Life]::NightAt(12) -eq 0 -and [Life]::DuskAt(12) -eq 0)
Check 'fim de tarde é quente' ([Life]::DuskAt(18.5) -gt .9 -and [Life]::NightAt(18.5) -lt .2)
Check 'madrugada é noite plena' ([Life]::NightAt(2) -eq 1 -and [Life]::DuskAt(2) -eq 0)
$jump=0.0
for ($m=0; $m -lt 1440; $m++) { foreach ($f in 'NightAt','DuskAt') { $jump=[math]::Max($jump,[math]::Abs([Life]::$f($m/60.0)-[Life]::$f((($m+1)%1440)/60.0))) } }
Check "sem degrau em nenhum minuto do dia ($([math]::Round($jump,3)))" ($jump -lt .03)
$b=[Blob]::new(); $a=$b.Render(); $b.dusk=1
Check 'o entardecer tinge o corpo' ((Get-Changed $a $b.Render()) -gt 100)

# --- balão
$cv=[Windows.Controls.Canvas]::new(); $cv.Width=800; $cv.Height=400
$text=[Windows.Controls.TextBlock]::new(); $text.FontSize=12; $text.FontWeight='Bold'; $text.TextWrapping='Wrap'; $text.MaxWidth=260
$balloon=[SpeechBubble]::new(); $balloon.Background=[Windows.Media.Brushes]::White; $balloon.Padding=[Windows.Thickness]::new(6,1,6,1); $balloon.BorderThickness=[Windows.Thickness]::new(1.5); $balloon.Child=$text
$balloon.Visibility='Collapsed'; [void]$cv.Children.Add($balloon)
$cv.Measure([Windows.Size]::new(800,400)); $cv.Arrange([Windows.Rect]::new(0,0,800,400))
$text.Text='Uma frase comprida o bastante para o balão ocupar a largura toda.'
$balloon.Visibility='Visible'
Check 'começa invisível' ($balloon.Opacity -eq 0 -and $balloon.Moving)
foreach ($at in 5,400,795) {
    $balloon.Place($at,380,40,24,800)
    $left=[Windows.Controls.Canvas]::GetLeft($balloon)
    Check "cabe na tela em x=$at" ($left -ge 0 -and $left+$balloon.ActualWidth -le 800)
    Check "rabicho aponta para ele em x=$at" ($balloon.Side -eq 1 -and [math]::Abs($left+$balloon.Tip-$at) -le 16)
}
Check 'fica acima da cabeça' ([Windows.Controls.Canvas]::GetTop($balloon)+$balloon.ActualHeight -le 340)
$balloon.Place(400,60,40,24,800)
Check 'sem espaço em cima, fala de lado' ($balloon.Side -eq 3 -and [Windows.Controls.Canvas]::GetLeft($balloon) -ge 424 -and [Windows.Controls.Canvas]::GetTop($balloon) -ge 0)
$balloon.Place(780,60,40,24,800)
Check 'de lado, troca de lado na borda' ($balloon.Side -eq 4 -and [Windows.Controls.Canvas]::GetLeft($balloon)+$balloon.ActualWidth -le 756)
$peak=0.0; foreach ($i in 1..20) { $balloon.Tick($true,1,$false); $peak=[math]::Max($peak,$balloon.RenderTransform.ScaleX) }
Check 'entra com um salto curto e para' ($peak -gt 1 -and $peak -lt 1.1 -and $balloon.Opacity -eq 1 -and $balloon.RenderTransform.ScaleX -eq 1 -and -not $balloon.Moving)
$balloon.Tick($false,1,$false); $first=$balloon.Opacity
foreach ($i in 1..20) { $balloon.Tick($false,1,$false) }
Check 'sai desbotando' ($first -lt 1 -and $first -gt 0 -and $balloon.Visibility -eq 'Collapsed' -and -not $balloon.Moving)
$balloon.Visibility='Visible'; $scales=foreach ($i in 1..12) { $balloon.Tick($true,1,$true); $balloon.RenderTransform.ScaleX }
Check 'movimento reduzido: sem salto' (@($scales | Where-Object { $_ -ne 1 }).Count -eq 0 -and $balloon.Opacity -eq 1)

if ($Preview) {
    $zoom=5
    $visual=[Windows.Media.DrawingVisual]::new(); [Windows.Media.RenderOptions]::SetBitmapScalingMode($visual,'NearestNeighbor')
    $dc=$visual.RenderOpen(); $dc.DrawRectangle([Windows.Media.Brushes]::SlateGray,$null,[Windows.Rect]::new(0,0,1280,960))
    $poses=@{},@{think=.5},@{think=1},@{pulse=1;wave=.45},@{cap=2},@{cap=2;hatY=-3},@{cap=4;hatY=2;hatX=-2},@{accessory=2;hatY=-3},@{dusk=1},@{dusk=.5;night=.4},@{night=1},@{hue=3;think=1},@{hue=4;think=1},@{form=1;hatY=-3},@{form=1;think=1},@{dusk=1;hue=1}
    for ($i=0; $i -lt $poses.Count; $i++) {
        $b=[Blob]::new(); $b.coreR=2.5; foreach ($k in $poses[$i].Keys) { $b.$k=$poses[$i][$k] }
        $bmp=[Windows.Media.Imaging.BitmapSource]::Create(64,48,96,96,[Windows.Media.PixelFormats]::Pbgra32,$null,$b.Render(),256)
        $dc.DrawImage($bmp,[Windows.Rect]::new(($i%4)*320,[math]::Floor($i/4)*240,320,240))
    }
    $dc.Close()
    $target=[Windows.Media.Imaging.RenderTargetBitmap]::new(1280,960,96,96,[Windows.Media.PixelFormats]::Pbgra32); $target.Render($visual)
    $encoder=[Windows.Media.Imaging.PngBitmapEncoder]::new(); $encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($target))
    $stream=[IO.File]::Create($Preview); try { $encoder.Save($stream) } finally { $stream.Dispose() }
}
if ($fail.Count) { "$($fail.Count) falha(s): $($fail -join ', ')"; exit 1 }
'Visual: tudo certo.'
