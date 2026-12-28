# Corpo vivo e habitat: regras em C# e um Slime numa cópia temporária subindo em janelas inventadas (MASCOTE_LEDGES).
#   powershell -STA -NoProfile -ExecutionPolicy Bypass -File tests\Test-Habitat.ps1
$ErrorActionPreference = 'Stop'
$root = if (Test-Path (Join-Path $PSScriptRoot 'slime.ps1')) { $PSScriptRoot } else { Split-Path $PSScriptRoot -Parent }
$fail = @()
function Check($name, $ok, $detail = '') { if ($ok) { "  ok   $name" } else { "  FALHA $name $detail"; $script:fail += $name } }
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Xaml
Add-Type -Path (Get-ChildItem $root -Filter 'slime-*.cs').FullName -ReferencedAssemblies PresentationFramework, PresentationCore, WindowsBase, System.Xaml

# --- terreno
function New-Win($l,$t,$r,$b,$solid=$true) { $rc=[Terrain+RC]::new(); $rc.L=$l; $rc.T=$t; $rc.R=$r; $rc.B=$b; $w=[Terrain+Win]::new(); $w.R=$rc; $w.Solid=$solid; $w }
function Get-Text($wins) { $list=[Collections.Generic.List[Terrain+Win]]::new(); foreach ($w in $wins) { $list.Add($w) }
    (([Terrain]::Ledges($list,150,120,0,0,1920,1140)) | ForEach-Object { "$($_.Y):$($_.X0)-$($_.X1)" }) -join ' ' }
$t = Get-Text @((New-Win 300 200 900 700),(New-Win 100 400 1200 1000),(New-Win 0 0 1920 1140))
Check 'janela da frente cobre o meio da de trás' ($t -eq '200:308-892 400:108-300 400:900-1192') $t
Check 'maximizada na frente não deixa borda' ((Get-Text @((New-Win 0 0 1920 1140),(New-Win 300 200 900 700))) -eq '')
Check 'barra de tarefas não é chão' ((Get-Text @(,(New-Win 0 1140 1920 1200 $false))) -eq '')
$bad = 0; $rnd = [Random]::new(2)
for ($i=0; $i -lt 300; $i++) {
    $dy = $rnd.NextDouble()*700; $dx = ($rnd.NextDouble()*2-1)*600; $j = [Terrain]::Plan($dx,$dy,2)
    $h=0.0; $x=0.0; $vh=$j[0]; $vx=$j[1]
    for ($f=0; $f -lt 400; $f++) { $vh -= .6; $prev=$h; $h += $vh; $x += $vx; $vx *= .99; if ($vh -lt 0 -and $prev -ge $dy-.5 -and $h -le $dy) { break } }
    if ([math]::Abs($x-$dx) -gt .5) { $bad++ }
}
Check 'salto cai no lugar planejado' ($bad -eq 0) "$bad de 300"
$perch = [Perch]::new()
Check 'clique só depois de 250 ms parado' (-not $perch.Arm($true,20,1000) -and -not $perch.Arm($true,0,1100) -and $perch.Arm($true,0,1260) -and $perch.Arm($true,30,1300) -and -not $perch.Arm($false,0,1400))

# --- camadas de vida (30 minutos simulados)
$w=New-Win 100 100 500 450
$w.H=[IntPtr]7
[Terrain]::Fake=[Collections.Generic.List[Terrain+Win]]::new()
[Terrain]::Fake.Add($w)
$point=[Terrain+Point]::new()
Check 'aponta para a janela, sem deslocar o corpo' ($point.Start($w.H))
$point.Tick(.2,0,0,1,620,380,2,0,0,$false)
Check 'aponta para esquerda' ($point.X -lt 0 -and $point.Strength -gt 0)
$r=$w.R; $r.L+=40; $w.R=$r
$point.Tick(.1,0,0,1,620,380,2,0,0,$false)
Check 'janela movida interrompe' (-not $point.Active)
[void]$point.Start($w.H)
$point.Tick(.2,0,0,1,620,380,2,0,0,$true)
Check 'digitação interrompe sem esperar' (-not $point.Active -and $point.Strength -eq 0)
[void]$point.Start($w.H)
[Terrain]::Fake.Clear()
$point.Tick(.1,0,0,1,620,380,2,0,0,$false)
Check 'janela fechada interrompe' (-not $point.Active)
[Terrain]::Fake=$null
foreach ($a in .1, .9) {
    $life = [Life]::new(3); $life.A = $a; $hz=@(); $blinks=@(); $fixes=@(); $seenB=0; $seenF=0.0; $durations=@()
    for ($i=0; $i -lt 36000; $i++) { $life.Advance(.05)
        if ($i % 20 -eq 0) { $hz += $life.BreathHz }
        if ($life.Blinks -ne $seenB) { $seenB=$life.Blinks; $durations += $life.LastBlink }
        if ($life.LastFix -ne $seenF) { $seenF=$life.LastFix; $fixes += $seenF } }
    $meanHz = ($hz | Measure-Object -Average).Average; $want = .16+.40*$a
    Check "ativação ${a}: respiração perto de $want Hz" ([math]::Abs($meanHz-$want) -lt .04) $meanHz
    $gap = 1800.0/$seenB; $median = 5.0-2.2*$a
    Check "ativação ${a}: intervalo das piscadas" ($gap -gt $median*.85 -and $gap -lt $median*1.5) $gap
    Check "ativação ${a}: piscada de 120 a 170 ms" (($durations | Measure-Object -Minimum).Minimum -ge .12 -and ($durations | Measure-Object -Maximum).Maximum -le .17)
    $mid = ($fixes | Sort-Object)[[int]($fixes.Count/2)]
    Check "ativação ${a}: fixação do olhar" ([math]::Abs($mid-(1.7-.8*$a)) -lt .3) $mid
}
$life = [Life]::new(5); $life.Still = $true; 1..400 | ForEach-Object { $life.Advance(.05) }
Check 'movimento reduzido: sem olhar solto nem núcleo andando' ($life.GazeX -eq 0 -and $life.CoreX -eq 0 -and $life.Lean -eq 0)

# --- pele: só vale na cor e forma originais
function Get-Pixel($blob) { $p = $blob.Render(); $i = (38*64+22)*4; '{0:X2}{1:X2}{2:X2}' -f $p[$i+2],$p[$i+1],$p[$i] }
$skin = [int[]](0xC01020,0xE05060,0x801018,0x400008)
$plain = Get-Pixel ([Blob]::new()); $b=[Blob]::new(); $b.skin=$skin; $skinned = Get-Pixel $b
$b=[Blob]::new(); $b.skin=$skin; $b.hue=1; $c=[Blob]::new(); $c.hue=1
Check 'pele muda o corpo' ($skinned -ne $plain) "$plain $skinned"
Check 'cor escolhida vale mais que a pele' ((Get-Pixel $b) -eq (Get-Pixel $c))

# --- no aplicativo
$dir = Join-Path ([IO.Path]::GetTempPath()) ('slime-habitat-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory $dir | Out-Null
Copy-Item (Join-Path $root 'slime*.ps1'), (Join-Path $root 'slime*.cs') $dir
Set-Content "$dir\estado.txt" "version=1`r`nobserveWindow=0`r`nobserveTyping=0`r`nobserveCopy=0`r`nobserveDownloads=0" -Encoding utf8
$steps = 'calm','climb','ledgemove_40_0','ledgemove_300_0','calm','restoreledge','climb','loseledge','calm','restoreledge','climb','cmddividir','climb'
$psi = [Diagnostics.ProcessStartInfo]::new('powershell.exe', "-STA -NoProfile -ExecutionPolicy Bypass -File `"$dir\slime.ps1`"")
$psi.WorkingDirectory = $dir; $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true
foreach ($k in @{ MASCOTE_TEST='1'; TEMP=$dir; TMP=$dir; MASCOTE_LEDGES='100,1100,-260'; MASCOTE_FORCE=($steps -join ','); MASCOTE_SIM='' }.GetEnumerator()) { $psi.EnvironmentVariables[$k.Key] = $k.Value }
$p = [Diagnostics.Process]::Start($psi)
try {
    $limit = [DateTime]::Now.AddSeconds(80); $end = 60 + 150*$steps.Count
    do { Start-Sleep -Milliseconds 500; $last = Get-Content "$dir\slime-force.log" -Tail 1 -ErrorAction SilentlyContinue
    } while (-not $p.HasExited -and [DateTime]::Now -lt $limit -and -not ($last -and [int](($last -split ' ')[0]) -ge $end))
    $log = @(Get-Content "$dir\slime-force.log" -ErrorAction SilentlyContinue | Where-Object { $_ -match ' x=' } | ForEach-Object {
        $f = $_ -split '[ =]'; [pscustomobject]@{ fr=[int]$f[0]; st=$f[1]; x=[int]$f[3]; h=[int]$f[5]; gy=[int]$f[11]; floor=[int]$f[13]; perch=[int]$f[15] } })
    function Get-Step([int]$i) { @($log | Where-Object { $_.fr -ge 60+150*$i -and $_.fr -lt 210+150*$i }) }
    function Get-End([int]$i) { Get-Step $i | Select-Object -Last 1 }
    Check 'roteiro até o fim' ($log.Count -and $log[-1].fr -ge $end - 15) "parou em $($log | Select-Object -Last 1)"
    $a = Get-End 1; Check 'sobe na janela' ($a.perch -eq 1 -and $a.gy -lt $a.floor -and $a.h -le 12) "$a"
    $b = Get-End 2; Check 'anda junto com a janela (40 px)' ($b.perch -eq 1 -and [math]::Abs($b.x-$a.x-40) -le 2) "$a -> $b"
    $c = Get-End 3; Check 'cai quando a janela foge' ($c.perch -eq 0 -and $c.gy -eq $c.floor -and $c.h -eq 0 -and @(Get-Step 3 | Where-Object st -in 'fall','splat','land').Count) "$c"
    $d = Get-End 6; Check 'sobe de novo' ($d.perch -eq 1 -and $d.gy -lt $d.floor) "$d"
    $e = Get-End 7; Check 'cai quando a janela some' ($e.perch -eq 0 -and $e.gy -eq $e.floor -and $e.h -eq 0) "$e"
    $f = Get-End 10; Check 'sobe antes de dividir' ($f.perch -eq 1) "$f"
    $g = @(Get-Step 11) + @(Get-Step 12); Check 'com gêmeo fica no chão' ($g.Count -and -not @($g | Where-Object { $_.perch -or $_.gy -ne $_.floor }).Count) "$($g | Select-Object -Last 1)"
    $errors = @(Get-Content "$dir\slime-err.log" -ErrorAction SilentlyContinue)
    Check 'sem erros' ($errors.Count -eq 0) (($errors | Select-Object -First 3) -join ' | ')
}
finally {
    if (-not $p.HasExited) { $p.Kill(); $p.WaitForExit() }
    Start-Sleep -Milliseconds 500
    if ($env:HABITAT_KEEP) { "pasta: $dir" } else { Remove-Item $dir -Recurse -Force -ErrorAction SilentlyContinue }
}
if ($fail.Count) { "$($fail.Count) falha(s): $($fail -join ', ')"; exit 1 } else { 'Habitat certo.'; exit 0 }
