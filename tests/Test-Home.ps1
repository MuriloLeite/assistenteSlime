# Casa do Slime: relato, luz, clima, colheita e desenho, sem abrir janela. -Folha salva os quadros em PNG.
param([string]$Folha)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path "$root/slime-workshop.cs")) { $root=$PSScriptRoot }
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.Xaml
Add-Type -Path "$root/slime-core.cs","$root/slime-workshop.cs" -ReferencedAssemblies PresentationFramework,PresentationCore,WindowsBase,System.Xaml
. "$root/slime-world.ps1"
. "$root/slime-workshop.ps1"
. "$root/slime-home.ps1"
function Check($name,$ok) { if (-not $ok) { throw $name }; "  ok   $name" }
function Brush($hex) { [Windows.Media.BrushConverter]::new().ConvertFromString($hex) }
function Save-State {}; function Mood($n) {}; function Add-Experience($n) {}; function Add-SlimeDiary($t) {}; function Log-Err($a,$b) { throw $b }
$env:MASCOTE_TEST='1'
$FW=[Blob]::W; $FH=[Blob]::H; $sw=1200; $gy0=700; $floorY=700
$win=[Windows.Window]::new(); $win.Left=0; $win.Top=0
$night=@{Running=$false}; $mind=$null; $blob=[Blob]::new(); $cv=@{Visibility='Collapsed'}
# slots: 0-2 canteiros, 3 bancada; seconds=179 deixa a próxima ação a um tique
function New-Work([string]$plots='0,0,0',[string]$stock='0,0,0',[int]$turn=0,[int]$lab=0) {
    $q.workshop=[SlimeWorkshop]::Load("1,5,1,179,$turn,$lab,0,0,-1,0,$plots,$stock",5)
}
$q=@{ form=0; hue=0; hunger=0; fedAt=[datetime]::Now; fruitMemory=@(0,0,0,0,0,0,0,0,0,0); reducedMotion=$false; amb=''; dormindo=$false }
function Step($clock,[int]$n=1) { foreach ($i in 1..$n) { Update-SlimeHome $clock } }
$noon=[datetime]'2026-12-28T14:05:00'

Check 'sem casa aberta, não há relato' ((Get-SlimeHomeReport) -eq '')
New-Work '4,0,0'
Show-SlimeHome; $homeView.timer.Stop()
Check 'nada aconteceu, relato vazio' ((Get-SlimeHomeReport) -eq '')
Step $noon 100
Check 'chegou ao canteiro e trabalhou' ($homeView.spot -eq 'canteiro0' -and $homeView.worked -ge 25)
# o relógio da oficina usa a hora real; a casa só trabalha de dia
function Test-SlimeHomeWorking($state,[int]$hour) { $true }
Update-SlimeWorkshop
Check 'colheu e está com a fruta na mão' ($q.workshop.Stock(0) -eq 1 -and $homeView.carry -eq 0)
Step $noon
Check 'leva a colheita à despensa' ($homeView.spot -eq 'despensa' -and $homeView.carry -eq 0)
Step $noon 100
Check 'a fruta entra na despensa' ($homeView.carry -eq -1)
$q.hunger=80
Step $noon 100
Check 'comeu o que colheu' ($q.workshop.Stock(0) -eq 0 -and $q.hunger -eq 0)
$homeLog.accidents=2; $homeLog.successes=1; $homeLog.harvest[2]=3
Close-SlimeHome
$report=Get-SlimeHomeReport
Check 'relato vale depois de fechar a casa' ($report -match 'colheita: 1 maçã, 3 uvas' -and $report -match 'refeições: 1 maçã' -and
    $report -match 'deram certo: 1' -and $report -match 'estouraram: 2')
Show-SlimeHome; $homeView.timer.Stop()
Check 'abrir de novo começa outro relato' ((Get-SlimeHomeReport) -eq '')

New-Work '1,0,0' '0,0,0' 3 1
Add-SlimeHomeEvent 'laboratorio'
Check 'começar uma experiência ainda não é resultado' ((Get-SlimeHomeReport) -eq '')
Check 'apagar as memórias apaga o relato' ($(New-Work; Get-SlimeHomeReport) -eq '')

# chuva
New-Work '1,0,0'; $q.amb='rain'
Show-SlimeHome; $homeView.timer.Stop()
Step $noon 60
Check 'na chuva ele não rega: fica na cadeira' ($homeView.what -eq 'descansar' -and $homeView.spot -eq 'mesa')
Update-SlimeWorkshop
Check 'a chuva rega por ele' ($q.workshop.Plot(0) -eq 2)
New-Work '4,0,0'; Step $noon
Check 'na chuva ele ainda colhe' ($homeView.what -eq 'trabalhar')
$q.amb=''; New-Work '4,0,0' '6,0,0'; Step $noon
Check 'despensa cheia: não finge colher, vai a outro canteiro' ($homeView.spot -ne 'canteiro0')
Step $noon 90   # anda até o outro canteiro antes de mexer
Update-SlimeWorkshop
Check 'despensa cheia não trava a oficina' ($q.workshop.Plot(1) -eq 1 -and $q.workshop.Plot(0) -eq 4)

# luz
Check 'manhã, dia, tarde e noite têm luz própria' (@(6,12,18,22 | ForEach-Object { (Get-SlimeHomeLight $_).name } | Select-Object -Unique).Count -eq 4)
Check 'lampião só à noite' ((Get-SlimeHomeLight 22).lamp -and (Get-SlimeHomeLight 2).lamp -and -not (Get-SlimeHomeLight 12).lamp)
Check 'de dia a cor não muda; à noite escurece' ((Get-SlimeHomeColor '#808080' (Get-SlimeHomeLight 12)) -eq '#808080' -and
    (Get-SlimeHomeColor '#808080' (Get-SlimeHomeLight 23)) -ne '#808080')

# movimento reduzido: nada se mexe sozinho
New-Work '3,4,2' '1,2,0' 1 1; $q.amb='rain'; $q.reducedMotion=$true
Step $noon 3
$tilt=$homeView.plants[0].RenderTransform.AngleX
$drops=$homeView.fx.Children.Count
Step $noon 9
Check 'movimento reduzido para plantas e efeitos' ($tilt -eq 0 -and $homeView.plants[0].RenderTransform.AngleX -eq 0 -and
    $homeView.fx.Children.Count -eq $drops -and $homeView.fall.Children.Count -gt 0 -and $homeView.fall.RenderTransform.Y -eq 0)
$q.reducedMotion=$false; Step $noon 5
Check 'as plantas balançam e a chuva cai' ($homeView.plants[0].RenderTransform.AngleX -ne 0 -and $homeView.fall.RenderTransform.Y -ne 0)

# a casa fica no menu, não na tela
Check 'a casa não abre janela nenhuma' (-not $homeView.ContainsKey('window'))
$q.worldUI=@{}; $panel=New-SlimeHomePanel $q.worldUI
New-Work '0,0,0' '2,0,1'; Step $noon
Check 'a aba mostra a cena e o que há na geladeira' ($q.worldUI.homeHost.Child -eq $homeView.scene -and $q.worldUI.fridge.Text -match 'Maçã × 2' -and $q.worldUI.fridge.Text -match 'Uva × 1' -and $q.worldUI.fridge.Text -notmatch 'Laranja')
function Spawn-Fruit([int]$harvest=-1) { $script:fruit=$harvest }
function Say($text,$frames) { $script:said=$text }
New-Work '0,0,0' '0,1,0'; $q.fruit=$null; $script:fruit=-9; Give-SlimeFruit
Check 'a fruta sai da geladeira dele' ($fruit -eq 1 -and $q.workshop.Stock(1) -eq 0)
$script:fruit=-9; Give-SlimeFruit
Check 'geladeira vazia: não nasce fruta de graça' ($fruit -eq -9 -and $said -match 'plantar')
$q.fruit=$null; New-Work '0,0,0'; $q.workshop=[SlimeWorkshop]::Load('2,5,1,0,0,0,0,0,-1,0,0,0,0,0,0,0,1,0,0,2,0,0,0,0,0,0,0,0,0,0,2,0',5)
Step $noon
Check 'a geladeira mostra as comidas novas' ($q.worldUI.fridge.Text -match 'Abóbora × 2') $q.worldUI.fridge.Text
$q.hunger=80; Complete-SlimeHomeMeal 8
Check 'abóbora é refeição inteira' ($q.hunger -eq 0 -and $q.fruitMemory.Count -ge 4 -and $q.workshop.Stock(8) -eq 1)
$x=$homeView.x; New-Work '4,0,0'; Step $noon 3
Check 'sem ninguém olhando ele continua andando lá dentro' ($homeView.x -ne $x)
Close-SlimeHome
Check 'fora de casa a aba diz que ele saiu, e a geladeira continua' ($q.worldUI.homeHost.Child.Text -match 'passeando' -and $q.worldUI.fridge.Text -match 'vazia')
$q.worldUI=$null
Show-SlimeHome; $homeView.timer.Stop()

if ($Folha) {
    $W=396; $H=130; $z=2
    $shots=@(
        @{at='2026-12-28T14:05';amb='';plots='4,4,4';stock='3,5,1';turn=1;lab=1;n=60},
        @{at='2026-12-28T06:30';amb='petal';plots='2,2,2';stock='0,1,2';turn=0;lab=0;n=60},
        @{at='2026-12-28T18:00';amb='';plots='3,3,3';stock='6,6,6';turn=3;lab=2;n=120},
        @{at='2026-12-28T21:00';amb='';plots='4,3,4';stock='2,2,0';turn=9;lab=3;n=60},
        @{at='2026-12-28T15:00';amb='rain';plots='3,1,4';stock='2,0,0';turn=0;lab=3;n=60},
        @{at='2026-12-28T21:00';amb='snow';plots='4,3,2';stock='2,2,0';turn=9;lab=1;n=60},
        @{at='2026-12-28T23:30';amb='';plots='4,4,4';stock='1,1,1';turn=9;lab=0;n=150},
        @{at='2026-12-28T14:05';amb='leaf';plots='0,1,0';stock='2,2,3';turn=9;lab=2;n=20;carry=2},
        @{at='2026-12-28T14:05';amb='';plots='3,3,1';stock='2,2,3';turn=9;lab=0;n=70;hunger=80})
    $dv=[Windows.Media.DrawingVisual]::new(); $dc=$dv.RenderOpen()
    $dc.DrawRectangle((Brush '#6E8FA8'),$null,[Windows.Rect]::new(0,0,2*$W,5*$H))
    for ($i=0; $i -lt $shots.Count; $i++) {
        $s=$shots[$i]; $turn=$s.turn; $seconds=179; if ($turn -eq 9) { $turn=0; $seconds=0 }
        $q.workshop=[SlimeWorkshop]::Load("1,5,1,$seconds,$turn,$($s.lab),0,0,-1,0,$($s.plots),$($s.stock)",5)
        $q.amb=$s.amb; $q.hunger=[int]$s.hunger
        Show-SlimeHome; $homeView.timer.Stop()
        if ($null -ne $s.carry) { $homeView.carry=$s.carry; $homeView.x=200 }
        Step ([datetime]$s.at) $s.n
        $scene=$homeView.scene
        $scene.Measure([Windows.Size]::new($W,$H)); $scene.Arrange([Windows.Rect]::new(0,0,$W,$H)); $scene.UpdateLayout()
        $rt=[Windows.Media.Imaging.RenderTargetBitmap]::new($W*$z,$H*$z,96*$z,96*$z,[Windows.Media.PixelFormats]::Pbgra32); $rt.Render($scene)
        $dc.DrawImage($rt,[Windows.Rect]::new(($i%2)*$W,[math]::Floor($i/2)*$H,$W,$H))
    }
    $dc.Close()
    $all=[Windows.Media.Imaging.RenderTargetBitmap]::new(2*$W*$z,5*$H*$z,96*$z,96*$z,[Windows.Media.PixelFormats]::Pbgra32); $all.Render($dv)
    $png=[Windows.Media.Imaging.PngBitmapEncoder]::new(); $png.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($all))
    $file=[IO.File]::Create($Folha); $png.Save($file); $file.Close()
}
Close-SlimeHome
