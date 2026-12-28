# Corpo vivo e habitat: liga as camadas de vida (slime-life.cs) e as janelas como terreno (slime-habitat.cs).
# Chão atual: $gy0, $minX, $maxX (mudam quando ele sobe numa janela). Chão da tela: $floorY, $floorMinX, $floorMaxX.
$floorY = $gy0; $floorMinX = $minX; $floorMaxX = $maxX
$life = [Life]::new([Environment]::TickCount); $climate = [Climate]::new(); $perch = [Perch]::new()
$point = [Terrain+Point]::new()
$impactForecast = [Terrain+Flight]::new()
function Start-SlimePoint([IntPtr]$window) {
    if (-not $habitatOn -or -not $q.observeWindow -or $q.quiet -or $q.reducedMotion -or $q.dormindo -or
        $q.st -notin 'idle','look' -or $q.drag -or $q.asking -or $senses.Typing -or $q.pomo -eq 'work') { return }
    if (-not $ledgeSpec) {
        $q.dipOrigin = $win.PointFromScreen([Windows.Point]::new(0,0))
        $q.dipScale = ($win.PointFromScreen([Windows.Point]::new(1000,0)).X-$q.dipOrigin.X)/1000
    }
    [void]$point.Start($window)
}
$q.weatherFlex = 1.0
$q.ledges = $null; $q.ledgesAt = 0; $q.noLandUntil = [int]::MinValue; $q.nextClimb = [DateTime]::Now.AddSeconds($rnd.Next(240, 720))
$q.dipOrigin = [Windows.Point]::new(0, 0); $q.dipScale = 1.0; $q.forceNight = $null; $q.forceHeat = $null

# Em teste, só as bordas de MASCOTE_LEDGES="x0,x1,y;..." (DIP; y <= 0 conta a partir do chão). Nada de janelas reais.
$ledgeSpec = [string]$env:MASCOTE_LEDGES
$habitatOn = -not $env:MASCOTE_TEST -or $ledgeSpec
function Initialize-FakeLedges {
    $list = [Collections.Generic.List[Terrain+Win]]::new(); $id = 1
    foreach ($part in $ledgeSpec -split ';' | Where-Object { $_ }) {
        $v = [double[]]($part -split ',')
        $y = if ($v[2] -le 0) { $floorY + $v[2] } else { $v[2] }
        $r = [Terrain+RC]::new(); $r.L = [int]$v[0]; $r.R = [int]$v[1]; $r.T = [int]$y; $r.B = [int]$y + 200
        $w = [Terrain+Win]::new(); $w.H = [IntPtr]$id; $w.R = $r; $w.Solid = $true; $list.Add($w); $id++
    }
    [Terrain]::Fake = $list
}

function Get-SlimeLedges {
    if (-not $habitatOn) { return }
    if ($ledgeSpec) { if ($null -eq [Terrain]::Fake) { Initialize-FakeLedges } }
    else {
        $q.dipOrigin = $win.PointFromScreen([Windows.Point]::new(0, 0))
        $q.dipScale = $win.PointFromScreen([Windows.Point]::new(1000, 0)).X/1000 - $q.dipOrigin.X/1000
    }
    $q.ledges = [Terrain]::Scan($q.dipOrigin.X, $q.dipOrigin.Y, $q.dipScale, $sw, $floorY, 30*$S, 40*$S)
    $q.ledgesAt = [Environment]::TickCount
}

# Troca o chão sem tirar o Slime do lugar: a altura compensa a mudança de $gy0.
function Set-Support([double]$y, [double]$x0, [double]$x1) {
    if ($gy0 -ne $y) { $impactForecast.Clear() }
    $q.h = [math]::Max(0.0, $q.h + $y - $gy0)
    $script:gy0 = $y
    $margin = [math]::Min(12*$S, ($x1-$x0)/2 - 1)
    $script:minX = $x0 + $margin; $script:maxX = $x1 - $margin
}

function Set-FloorSupport {
    if (-not $perch.On) { return }
    $impactForecast.Clear()
    $perch.On = $false
    $q.h += $floorY - $gy0
    $script:gy0 = $floorY; $script:minX = $floorMinX; $script:maxX = $floorMaxX
}

# Solta da borda: quem estava apoiado cai.
function Exit-SlimePerch {
    if (-not $perch.On) { return }
    Set-FloorSupport
    if ($q.h -gt .5 -and $q.st -notin 'fall','drag','float','flutter') { $q.vh = 0.0; $q.vx = 0.0; Set-State 'fall' }
}

# Nunca em foco, silêncio ou modo fixo; com gêmeo, liquidificador ou brinquedo, fica no chão.
function Test-PerchBlocked { [bool]($q.quiet -or $q.fixed -or $q.pomo -eq 'work' -or $twin -or $q.blenderOpen -or $q.toy) }

function Start-SlimeClimb {
    if ((Test-PerchBlocked) -or $q.reducedMotion -or $q.drag -or $perch.On -or $q.h -ge 1) { return }
    Get-SlimeLedges
    if (-not $q.ledges -or -not $q.ledges.Count) { return }
    $ledge = $q.ledges[$rnd.Next($q.ledges.Count)]
    $margin = [math]::Min(14*$S, ($ledge.X1-$ledge.X0)/2)
    $x = [FX]::Clamp($q.x, $ledge.X0 + $margin, $ledge.X1 - $margin)
    $x = [FX]::Clamp($x + $rnd.Next(-60, 61), $ledge.X0 + $margin, $ledge.X1 - $margin)
    $jump = [Terrain]::Plan($x - $q.x, $floorY - $ledge.Y, $S)
    Set-State 'fall'
    $q.vh = $jump[0]; $q.vx = $jump[1]; $q.sy = 1.25; $q.sv = 0.0
}

# Por quadro, só quando está numa borda ou caindo.
function Update-Perch {
    if ($perch.On) {
        if ((Test-PerchBlocked) -or $q.st -in 'drag','wall','peel','ceil','toy','blend','flee','float','flutter','inflate') {
            if ($q.st -in 'idle','hop','wave','stretch','excited','type','look','kiss','dance','yawn','nest','sleep','wake','focus','eat','alert','pet','land','splat') { Exit-SlimePerch } else { Set-FloorSupport }
            return
        }
        if ($q.st -in 'gallop','portal') { Exit-SlimePerch; return }
        $now = [Environment]::TickCount
        if ($now - $q.ledgesAt -gt 2000) {
            Get-SlimeLedges
            if (-not $perch.Refresh($q.ledges, $q.x)) { Exit-SlimePerch; return }
            Set-Support $perch.Y $perch.X0 $perch.X1
        }
        $moved = $perch.Follow($q.dipScale, $now)
        # a janela fugiu ou sumiu: cai até o chão, sem se agarrar de novo no caminho
        if ($moved -eq 0) { $q.ledges = $null; $q.noLandUntil = $now + 2500; Exit-SlimePerch; return }
        if ($moved -eq 2) {
            $q.x += $perch.DX; $q.nestFrom += $perch.DX; $q.nestTo += $perch.DX
            if ($q.landing) { $q.landing.origin += $perch.DX }
            Set-Support $perch.Y $perch.X0 $perch.X1
        }
    }
    if ($q.st -ne 'fall' -or $q.vh -gt .6 -or -not $habitatOn -or [Environment]::TickCount -lt $q.noLandUntil -or (Test-PerchBlocked)) {
        if ($q.st -eq 'fall' -and $q.vh -gt .6) { Set-FloorSupport }
        return
    }
    # descendo: a borda sob os pés vira o chão (as janelas são plataforma de mão única)
    if (-not $q.ledges -or [Environment]::TickCount - $q.ledgesAt -gt 1000) { Get-SlimeLedges }
    $ledge = [Terrain]::Pick($q.ledges, $q.x, $gy0 - $q.h)
    if (-not $ledge) { Set-FloorSupport }
    elseif ($perch.Attach($ledge, [Environment]::TickCount)) { Set-Support $perch.Y $perch.X0 $perch.X1 }
}

# 1 vez por segundo: humor, clima, pele e a vontade de subir.
function Update-SlimeBody {
    $vitals = Get-SlimeVitals
    $climate.Sample()
    $life.A = $vitals.arousal; $life.V = $vitals.valence
    if ($mind) { $life.Confidence = $mind.Talk; $life.Emotion = $mind.Emotion }
    $life.Energy = [FX]::Clamp([math]::Min([double]$vitals.energy, $climate.Battery), 0, 1)
    $life.Heat = if ($null -ne $q.forceHeat) { $q.forceHeat } else { $climate.Heat }
    $q.weatherFlex = 1.0
    if ($q.cityWeather -and $q.cityWeather.validade -le [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()) { $q.cityWeather = $null }
    if ($q.cityWeather -and $q.weather -and $q.internet -and -not $q.dormindo) {
        $degrees = [double]$q.cityWeather.temperatura
        $q.weatherFlex = [FX]::Clamp(1 + ($degrees-20)*0.012,0.72,1.25)
        if ($q.cityWeather.chuva) { $q.amb = 'rain' } else { $q.amb = '' }
    }
    $hour = [DateTime]::Now.TimeOfDay.TotalHours
    if ($null -ne $q.forceNight) { $life.Night = [double][int]$q.forceNight; $life.Dusk = 0 }
    else { $life.Night = [Life]::NightAt($hour); $life.Dusk = [Life]::DuskAt($hour) }
    $life.Dream = if ($q.st -eq 'sleep' -and -not $q.reducedMotion -and $senses.IdleSeconds -ge 600 -and $night.Running) { $night.Dream } else { $null }
    $blob.skin = Get-SlimeSkin 0
    # o que viveu aparece na luz: maior a cada estágio, um ponto em órbita por hábito aprendido
    $blob.stage = [int]$vitals.stage; $blob.orbit = [int]$vitals.learned
    if ($twin) { $twin.blob.skin = Get-SlimeSkin 1; $twin.blob.night = $life.Night; $twin.blob.dusk = $life.Dusk }
    if ([DateTime]::Now -ge $q.nextClimb -and $q.st -eq 'idle' -and -not $q.drag) {
        $q.nextClimb = [DateTime]::Now.AddSeconds($rnd.Next(240, 720))
        # lá em cima, a vontade seguinte é descer
        if ($perch.On) { Exit-SlimePerch } else { Start-SlimeClimb }
    }
}
