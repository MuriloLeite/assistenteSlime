# Ganchos de teste. Só é carregado com MASCOTE_SIM, MASCOTE_FORCE ou MASCOTE_SHOT; no uso normal nada daqui existe.

# MASCOTE_SIM: finge um mouse que pega o Slime e o arremessa (throwleft, throwright) ou o leva ao teto (up).
function Get-SimulatedPointer {
    if ($null -eq $q.simT) {
        if ($fr -ge 200 -and $q.st -ne 'idle' -and $q.h -lt 1 -and -not $q.drag -and $q.st -notin 'fall','land','splat','wall','ceil','peel') { Set-State 'idle' }
        if ($fr -ge 220 -and $q.st -eq 'idle' -and $q.h -lt 1) { $q.simT = $fr }
    }
    $throw = $simMode -like 'throw*'; $age = if ($null -eq $q.simT) { -1 } else { $fr - $q.simT }
    $pointer = @{ x=-500.0; y=-500.0; down=$false }
    if ($age -lt 0) {
        if ($simMode -eq 'throwleft') { $q.x = $minX + 250*$S } elseif ($simMode -eq 'throwright') { $q.x = $maxX - 250*$S }
        $q.sx0 = $q.x; $q.sy0 = $gy0 - $q.h - 20
    } else {
        $last = if ($throw) { 14 } else { 30 }
        # O arremesso solta com o mouse ainda andando: um passo a mais no quadro da soltura.
        if (($age -gt 3 -and $age -le $last) -or ($throw -and $age -eq 15)) {
            if ($simMode -like '*left') { $q.sx0 = [math]::Max(0.0, $q.sx0 - 30) } elseif ($simMode -like '*right') { $q.sx0 = [math]::Min($sw, $q.sx0 + 30) }
            elseif ($simMode -eq 'up') { $q.sy0 = [math]::Max(0.0, $q.sy0 - 30) }
        }
        $pointer.x = $q.sx0; $pointer.y = $q.sy0; $pointer.down = $age -le $last
    }
    if ($fr -ge 215 -and $fr % 8 -eq 0 -and $fr -lt 520) {
        Add-Content "$env:TEMP\slime-sim.log" ("{0} {1} x={2} h={3} side={4} down={5} mx={6}" -f $fr,$q.st,[int]$q.x,[int]$q.h,$q.side,$pointer.down,[int]$pointer.x)
    }
    $pointer
}

# Com janelas inventadas, nada de vontade própria: o roteiro decide quando ele sai do lugar.
if ($env:MASCOTE_LEDGES) { function Next-State { Set-State 'idle'; $q.left = 99999 } }

# MASCOTE_FORCE='idle,hop,cmddividir,...': um passo a cada 150 quadros, a partir do quadro 60.
function Invoke-ForcedStep {
    if ($fr -ge 60 -and ($fr-60) % 150 -eq 0) {
        $step = @($forceMode -split ',')[[int](($fr-60)/150)]
        switch -Wildcard ($step) {
            $null       { break }
            'mood*'     { $q.mood = [double]$step.Substring(4); break }
            'hungry'    { $q.fedAt = [DateTime]::Now.AddMinutes(-200); break }
            'xp*'       { $q.xp = [double]$step.Substring(2); $q.lvl = Get-Lvl; break }
            'alert*'    { Queue-Alert 'Teste de alerta' $step.Substring(5); break }
            'cmd*'      { Run-Cmd ($step.Substring(3) -replace '_',' '); break }
            'movementtest' {
                $q.h=0; $q.vh=0; $q.drag=$false; $q.ctx=''; $q.observeWindow=$false; $q.contextQuiet=$false
                Update-Silence
                Set-State 'idle'
                $moves=ConvertFrom-Json '[{"faz":"pular","forca":1,"dura":1},{"faz":"brilhar","forca":0.7,"dura":2}]'
                $slot=Install-SlimeMovement $moves
                Run-Cmd "movimento $slot"
                Add-Content "$env:TEMP\slime-force.log" "$fr movement:started=$($q.st -eq 'movement')"
                break
            }
            'movementstop' {
                Set-State 'startle'
                Add-Content "$env:TEMP\slime-force.log" "$fr movement:interrupted=$(-not $q.movement)"
                break
            }
            'form*'     { $q.mform = [int]$step.Substring(4); Set-State 'morph'; break }
            'hide'      {   # os quadros param enquanto ele está escondido, então tudo é conferido no mesmo passo
                # Este cenário testa a notificação fora de reuniões e vídeos.
                $observing = $q.observeWindow
                $q.observeWindow = $false
                $q.contextQuiet = $false
                $q.ctx = ''
                Update-Silence
                Run-Cmd 'esconder'; Add-Rem ([DateTime]::Now.AddMinutes(-1)) 'teste'; Tick-Assistant; Tick-Assistant
                $hidden = $cv.Visibility -eq 'Collapsed'; $told = @(Get-SlimePending $rem | Where-Object { -not $_.announced }).Count -eq 0 -and @(Get-SlimePending $rem).Count -eq 1
                Run-Cmd 'aparecer'
                $q.observeWindow = $observing
                Add-Content "$env:TEMP\slime-force.log" "$fr hide:escondeu=$hidden,avisou=$told,voltou=$($cv.Visibility -eq 'Visible'),falando=$(-not $q.quiet)"; break
            }
            'hidetyping' {   # escondido os quadros param: "digitando" tem de vencer pelo relógio
                $q.lastKey = $q.fr; Run-Cmd 'esconder'
                if ($senses) { $senses.Tick(1, $true, ''); foreach ($i in 1..20) { $senses.Tick(1, $false, '') } }
                Update-SlimeMind
                Add-Content "$env:TEMP\slime-force.log" "$fr hidetyping:digitando=$($mind.Typing)"
                Run-Cmd 'aparecer'; break
            }
            'calm'      { $q.h = 0; $q.vh = 0; Set-State 'idle'; $q.left = 99999; break }
            'climb'     { Start-SlimeClimb; break }
            'ledgemove*' { $d = $step -split '_'; foreach ($w in [Terrain]::Fake) { $r = $w.R; $r.L += [int]$d[1]; $r.R += [int]$d[1]; $r.T += [int]$d[2]; $r.B += [int]$d[2]; $w.R = $r }; break }
            'loseledge' { [Terrain]::Fake.Clear(); break }
            'restoreledge' { Initialize-FakeLedges; break }
            'night'     { $q.forceNight = $true; break }
            'hot'       { $q.forceHeat = 1.0; break }
            'twincrash' { if ($twin) { $side = if ($q.x -lt $sw/2) {1} else {-1}; $twin.x = $q.x + $side*130*$S; $twin.h = 4.0; $twin.vx = -20.0*$side; $twin.vh = 2.0; $twin.held = $true; Set-TwinMode 'fall' 99999 }; break }
            'twinstack' { Start-TwinMove 'stack'; break }
            'twinleap'  { Start-TwinMove 'leap'; break }
            'twintoy'   { if ($twin -and $q.toy) { $twin.raceDir = 1; Set-TwinMode 'toyplay' 240 }; break }
            'twintug'   { if ($twin) { Set-TwinMode 'tug' 220 }; break }
            'twinrace'  { if ($twin) { $twin.raceDir = 1; Set-TwinMode 'race' 130 }; break }
            'twinfruit' { if ($twin) { if (-not $q.fruit) { Spawn-Fruit }; Set-TwinMode 'fruit' 300 }; break }
            'twinchat'  { if ($twin) { Set-TwinMode 'chat' 170 }; break }
            'twinsulk'  { if ($twin) { Set-TwinMode 'sulk' 170 }; break }
            'twinhug'   { if ($twin) { Set-TwinMode 'hug' 90 }; break }
            default     { Set-State $step; Add-Content "$env:TEMP\slime-force.log" "$fr $($q.st) forced" }   # estados curtos somem entre duas amostras
        }
    }
    if ($fr % 15 -eq 0) { Add-Content "$env:TEMP\slime-force.log" ("{0} {1} x={2} h={3} ball={4} mood={5} gy={6} floor={7} perch={8}" -f $fr,$q.st,[int]$q.x,[int]$q.h,$q.ball,[int]$q.mood,[int]$gy0,[int]$floorY,[int]$perch.On) }
}

# MASCOTE_SHOT='pasta|quadros': fotografa só o desenho do próprio Slime (nunca a tela), a cada tantos quadros.
$shotFolder, $shotEvery = "$env:MASCOTE_SHOT|75".Split('|')[0,1]
function Save-SlimeShot {
    if (-not $shotFolder -or $fr % [int]$shotEvery) { return }
    $w = 460; $h = 340; $left = [FX]::Clamp($q.x-$w/2, 0, $sw-$w); $top = [FX]::Clamp($gy0-$q.h-$h*.72, 0, [math]::Max(0.0,$gy0+40-$h))
    $visual = [Windows.Media.DrawingVisual]::new(); $dc = $visual.RenderOpen()
    $dc.DrawRectangle((Brush '#3A4150'), $null, [Windows.Rect]::new(0,0,$w,$h))
    $brush = [Windows.Media.VisualBrush]::new($cv); $brush.Stretch='None'; $brush.AlignmentX='Left'; $brush.AlignmentY='Top'
    $brush.ViewboxUnits='Absolute'; $brush.Viewbox=[Windows.Rect]::new($left,$top,$w,$h); $brush.ViewportUnits='Absolute'; $brush.Viewport=[Windows.Rect]::new(0,0,$w,$h)
    $dc.DrawRectangle($brush, $null, [Windows.Rect]::new(0,0,$w,$h)); $dc.Close()
    $bitmap = [Windows.Media.Imaging.RenderTargetBitmap]::new($w,$h,96,96,[Windows.Media.PixelFormats]::Pbgra32); $bitmap.Render($visual)
    $encoder = [Windows.Media.Imaging.PngBitmapEncoder]::new(); $encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bitmap))
    $file = [IO.File]::Create((Join-Path $shotFolder ('{0:D5}-{1}.png' -f $fr,$q.st))); try { $encoder.Save($file) } finally { $file.Dispose() }
}
