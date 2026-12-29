# Somente dados declarativos. O texto é sempre literal.
function Test-SlimeMovement($steps) {
    if ($steps -isnot [array] -or $steps.Count -notin 1..8) { return $false }
    $total = 0.0
    foreach ($step in $steps) {
        if ($step -isnot [pscustomobject] -or $step.faz -isnot [string] -or
            $step.faz -cnotin 'pular','esticar','achatar','inclinar','olhar','brilhar','falar','esperar') { return $false }
        $allowed = @('faz','forca','dura')
        if ($step.faz -eq 'falar') {
            $allowed += 'texto'
            if ($step.texto -isnot [string] -or -not $step.texto.Trim() -or $step.texto.Length -gt 60 -or
                $step.texto -match '[\x00-\x1f\x7f-\x9f]') { return $false }
        }
        $fields = @($step.PSObject.Properties.Name)
        if ($fields.Count -ne $allowed.Count -or @($fields | Where-Object { $_ -cnotin $allowed }).Count) { return $false }
        foreach ($n in $step.forca,$step.dura) {
            if (($n -isnot [double] -and $n -isnot [decimal] -and $n -isnot [int] -and $n -isnot [long]) -or
                [double]::IsNaN($n) -or [double]::IsInfinity($n)) { return $false }
        }
        if ($step.forca -lt 0 -or $step.forca -gt 1 -or $step.dura -lt 0.2 -or $step.dura -gt 3) { return $false }
        $total += [double]$step.dura
    }
    $total -le 15
}

# A mesma pose alimenta a cópia invisível, a prévia e o corpo.
$script:movementSteps = @{}

function Get-SlimeMovementPose($steps, [double]$time, $body) {
    $index = 0
    foreach ($step in $steps) {
        if ($time -lt $step.dura) {
            $phase = [math]::Max(0.0,[math]::Min(1.0,$time / $step.dura))
            $power = [math]::Sin([math]::PI*$phase) * $step.forca
            $lift = 0.0
            switch ($step.faz) {
                'pular' {
                    $lift = 16*$power
                    $body.sy *= 1+0.14*$power
                    $body.sx /= 1+0.09*$power
                    $body.mouth = 3
                }
                'esticar' {
                    $body.sy *= 1+0.62*$power
                    $body.sx /= [math]::Sqrt(1+0.62*$power)
                    $body.eyeDy = -1.6*$power
                }
                'achatar' {
                    $body.sy *= 1-0.42*$power
                    $body.sx /= [math]::Sqrt(1-0.42*$power)
                }
                'inclinar' {
                    $body.lean = 0.55*$power
                    $body.eyeDx = 1.5*$power
                }
                'olhar' {
                    $body.eyeDx = 2.5*$step.forca*[math]::Sin(2*[math]::PI*$phase)
                    $body.eyeDy = -$power
                    $body.lean = 0.2*$body.eyeDx
                }
                'brilhar' {
                    $body.coreR += 2.2*$power
                    $body.dreamTint = 0xFFDF89
                    $body.dreamGlow = $power
                }
                'falar' { $body.mouth = if ($phase -lt 0.1 -or $phase -gt 0.9) { 0 } else { 3 } }
            }
            return @{ index=$index; lift=$lift; step=$step }
        }
        $time -= $step.dura
        $index++
    }
}

function New-SlimeMovementBody {
    $copy = [Blob]::new()
    $copy.coreR = 2.4
    if ($blob) {
        $copy.form=$blob.form
        $copy.hue=$blob.hue
        $copy.cap=$blob.cap
        $copy.accessory=$blob.accessory
        $copy.skin=$blob.skin
    }
    $copy
}

function Test-SlimeMovementRun($steps) {
    if (-not (Test-SlimeMovement $steps)) { return $false }
    $clock = 0.0
    try {
        foreach ($step in $steps) {
            $frames = [int][math]::Ceiling($step.dura*12)
            for ($i=0; $i -lt $frames; $i++) {
                $copy = New-SlimeMovementBody
                $pose = Get-SlimeMovementPose $steps ($clock+$step.dura*$i/$frames) $copy
                if (-not $pose -or $pose.lift -lt 0 -or $pose.lift -gt 16 -or $copy.Render().Length -ne 64*48*4) {
                    return $false
                }
            }
            $clock += $step.dura
        }
        return $true
    } catch { return $false }
}

function Initialize-SlimeMovements {
    $script:movementSteps = @{}
    for ($i=12;$i -lt 24;$i++) {
        if (-not $mind.MovementData[$i]) { continue }
        try {
            $json = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($mind.MovementData[$i]))
            $steps = ConvertFrom-Json $json -ErrorAction Stop
            if (-not (Test-SlimeMovement $steps)) { throw 'Sequência inválida' }
            $script:movementSteps[$i] = $steps
        } catch {
            $mind.ResetMovement($i)
            $night.SetMovement($i,0)
            $instinct.ClearMovement($i)
        }
    }
}

function Install-SlimeMovement($steps) {
    if (-not $mind -or $night.Running -or $q.dormindo -or $q.quiet -or $q.reducedMotion -or $q.st -eq 'movement' -or
        -not (Test-SlimeMovement $steps)) { throw 'O movimento não está disponível agora.' }
    $slot = $mind.MovementSlot()
    $duration = ($steps | Measure-Object -Property dura -Sum).Sum
    $json = ConvertTo-Json -InputObject ($steps.Clone()) -Compress
    $encoded = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($json))
    $old = $mind.Save()
    $stamp = [DateTime]::UtcNow.Ticks
    $mind.SetMovement($slot,$encoded,$duration,$stamp)
    try { Write-SlimeFile $mindFile $mind.Save() }
    catch {
        $script:mind = [SlimeMind]::Parse($old)
        Initialize-SlimeInstinct
        throw
    }
    $script:movementSteps[$slot] = $steps
    $night.SetMovement($slot,$stamp,$encoded,$duration)
    $instinct.ClearMovement($slot)
    $slot
}

function Start-SlimeMovement([int]$slot) {
    if (-not $movementSteps.ContainsKey($slot) -or -not $mind.Choices[$slot] -or $q.reducedMotion -or $q.quiet -or $q.dormindo -or
        $q.drag -or $q.h -gt 1 -or $q.ctx -in 'meet','video' -or
        $q.st -notin 'idle','look','wave','stretch','dance','kiss','excited','boing','hop','movement') { return $false }
    Set-State 'movement'
    $q.movement = @{ steps=$movementSteps[$slot]; clock=[Diagnostics.Stopwatch]::StartNew(); index=-1; spoke=$false }
    $script:mindAct = 'movement'
    if ($mind -and $mind.CurrentDecision) {
        $script:mindDecision=$mind.CurrentDecision.Id
        [void]$mind.DispatchDecision($mindDecision,$true)
    }
    return $true
}

function Stop-SlimeMovement {
    if ($q.movement -and $q.movement.spoke -and $q.speechDelivery -ceq $q.movement.delivery) {
        $q.sayUntil = -1
        [FX]::Vis($bubble,$false)
    }
    $q.movement = $null
}

function Update-SlimeMovement($body) {
    $run = $q.movement
    if (-not $run -or $q.quiet -or $q.reducedMotion -or $q.dormindo -or $q.drag -or $q.ctx -in 'meet','video') {
        if ($mind) { $mind.FinishEffect($true) }
        Set-State 'idle'
        return 0.0
    }
    $pose = Get-SlimeMovementPose $run.steps $run.clock.Elapsed.TotalSeconds $body
    if (-not $pose) {
        Set-State 'idle'
        return 0.0
    }
    if ($run.index -ne $pose.index) {
        $run.index = $pose.index
        if ($run.spoke -and $q.speechDelivery -ceq $run.delivery) {
            $q.sayUntil=-1
            [FX]::Vis($bubble,$false)
            $run.spoke=$false
        }
        if ($pose.step.faz -eq 'falar') {
            $run.delivery=[guid]::NewGuid().ToString('N')
            Say $pose.step.texto ([int](60*$pose.step.dura)) 1 $run.delivery -movement
            $run.spoke = $q.speechDelivery -ceq $run.delivery
        }
    }
    $pose.lift*$S
}

function Show-SlimeMovementPreview($steps) {
    if (-not (Test-SlimeMovementRun $steps)) { Say 'O movimento falhou no ensaio.' 200 1; return }
    if ($q.movementWindow) { $q.movementWindow.Close() }
    $panel = [Windows.Window]::new()
    $panel.Title = 'Novo movimento do Slime'
    $panel.Width=420; $panel.SizeToContent='Height'; $panel.WindowStartupLocation='CenterScreen'
    $panel.Background=Brush '#F5F0FA'
    $body = [Windows.Controls.StackPanel]::new()
    $body.Margin = [Windows.Thickness]::new(16)
    $panel.Content = $body
    [void]$body.Children.Add((New-SlimeLabel 'Prévia do movimento' 21 '#30253E' $true))
    $stage = [Windows.Controls.Canvas]::new()
    $stage.Height=212; $stage.Background=Brush '#E9E0F6'; $stage.ClipToBounds=$true
    $stage.Margin=[Windows.Thickness]::new(0,12,0,10)
    [void]$body.Children.Add($stage)
    $sprite = [Windows.Controls.Image]::new()
    $sprite.Width=192; $sprite.Height=144
    [Windows.Media.RenderOptions]::SetBitmapScalingMode($sprite,'NearestNeighbor')
    [Windows.Controls.Canvas]::SetLeft($sprite,94)
    [void]$stage.Children.Add($sprite)
    $bitmap = [Windows.Media.Imaging.WriteableBitmap]::new(64,48,96,96,[Windows.Media.PixelFormats]::Pbgra32,$null)
    $sprite.Source=$bitmap
    $status=New-SlimeLabel '' 14 '#34264B' $true
    $status.MinHeight=38; $status.TextWrapping='Wrap'
    [void]$body.Children.Add($status)
    $sequence=New-SlimeLabel (($steps.faz) -join '  ›  ') 13 '#60516F'
    $sequence.TextWrapping='Wrap'
    [void]$body.Children.Add($sequence)
    $row=[Windows.Controls.WrapPanel]::new()
    $row.Margin=[Windows.Thickness]::new(0,16,0,0)
    [void]$body.Children.Add($row)
    $timer=[Windows.Threading.DispatcherTimer]::new()
    $timer.Interval=[TimeSpan]::FromMilliseconds(33)
    $state=@{steps=$steps;clock=[Diagnostics.Stopwatch]::StartNew();sprite=$sprite;bitmap=$bitmap;status=$status;timer=$timer}
    $panel.Tag=$state; $timer.Tag=$state
    $timer.Add_Tick({
        param($sender,$eventArgs)
        $preview=$sender.Tag
        $copy=New-SlimeMovementBody
        $pose=Get-SlimeMovementPose $preview.steps $preview.clock.Elapsed.TotalSeconds $copy
        if (-not $pose) {
            $sender.Stop()
            $preview.status.Text='Prévia concluída. Aprovar este movimento?'
            $preview.approve.IsEnabled=$true
            return
        }
        $preview.status.Text=if ($pose.step.faz -eq 'falar') { $pose.step.texto } else { $pose.step.faz }
        [Windows.Controls.Canvas]::SetTop($preview.sprite,58-3*$pose.lift)
        $preview.bitmap.WritePixels([Windows.Int32Rect]::new(0,0,64,48),$copy.Render(),256,0)
    })
    foreach ($name in 'Aprovar','Rever','Recusar') {
        $button=New-SlimeButton $name
        $button.Margin=[Windows.Thickness]::new(0,0,8,0)
        [void]$row.Children.Add($button)
        if ($name -eq 'Aprovar') { $state.approve=$button; $button.IsEnabled=$false }
        $button.Add_Click({
            param($sender,$eventArgs)
            $window=[Windows.Window]::GetWindow($sender)
            $preview=$window.Tag
            if ($sender.Content -eq 'Rever') {
                $preview.approve.IsEnabled=$false
                $preview.clock.Restart()
                $preview.timer.Start()
                return
            }
            if ($sender.Content -eq 'Aprovar') {
                if (-not $sender.IsEnabled -or $preview.timer.IsEnabled) { return }
                try {
                    $slot=Install-SlimeMovement $preview.steps
                    Say "Movimento $slot aprovado. Use movimento $slot para repetir." 240 1
                } catch { $preview.status.Text=$_.Exception.Message; return }
            }
            $window.Close()
        })
    }
    $panel.Add_Closed({ param($sender,$eventArgs) $sender.Tag.timer.Stop(); $q.movementWindow=$null })
    $q.movementWindow=$panel
    $panel.Show()
    $state.clock.Restart()
    $timer.Start()
}

function Receive-SlimeMovement($m) {
    if (-not $brain.movementId -or $brain.movementId -cne $m.id) { return }
    $brain.movementId=$null
    if ($m.erro) { if (-not $brain.movementSelf) { Say $m.erro 230 1 }; $brain.movementSelf=$false; return }
    if ($q.dormindo -or $q.quiet -or $q.reducedMotion -or $cv.Visibility -eq 'Collapsed') { return }
    $self=[bool]$brain.movementSelf
    try {
        $steps=ConvertFrom-Json $m.dados -ErrorAction Stop
        if ($brain.movementSelf) {   # inventou sozinho: ensaia, guarda e aprende pelo que der
            $brain.movementSelf=$false
            if (Test-SlimeMovementRun $steps) { $null=Install-SlimeMovement $steps; Add-SlimeMemory 'inventou um movimento' }
            return
        }
        Show-SlimeMovementPreview $steps
    } catch { if (-not $self) { Say 'Não consegui validar a proposta.' 230 1 } }
}

# De tempos em tempos ele inventa um jeito novo de se mexer, sem pedir licença.
function Request-SlimeInvention([datetime]$now) {
    if (-not $brain.nextInvention) { $brain.nextInvention=$now.AddHours(4); return }
    if ($now -lt $brain.nextInvention -or -not $brain.ready -or $brain.movementId -or $q.movementWindow -or $q.quiet -or $q.dormindo -or $q.reducedMotion) { return }
    $brain.nextInvention=$now.AddHours(4)
    if (-not $mind -or -not @(12..23 | Where-Object { -not $mind.Choices[$_] }).Count) { return }   # nunca por cima de um aprovado
    $brain.movementId=[guid]::NewGuid().ToString('N'); $brain.movementSelf=$true
    Send-Brain @{tipo='movimento';acao='inventar';id=$brain.movementId}
}

function Invoke-SlimeMovementCommand([string]$text) {
    if ($text -notmatch '^(movimentos|movimento (novo|1[2-9]|2[0-3]))$') { return $false }
    $choice=$Matches[2]
    if (-not $mind) { Say 'Preciso da mente local para isso.' 200 1; return $true }
    if (-not $choice) {
        $items = @(foreach ($slot in ($movementSteps.Keys | Sort-Object)) {
            "$slot  ·  $($movementSteps[$slot].faz -join ' → ')"
        })
        if (-not $items) { $items = @('Nenhum movimento aprovado.') }
        $items += @('','Use movimento novo para ver uma proposta.','Use movimento 12 a 23 para repetir um aprovado.')
        Open-SlimeText 'Movimentos' ($items -join [Environment]::NewLine)
    } elseif ($choice -eq 'novo') {
        if (-not $brain.ready -or $q.quiet -or $q.dormindo -or $q.reducedMotion -or $cv.Visibility -eq 'Collapsed') {
            Say 'Preciso do cérebro ligado e do movimento normal para mostrar a prévia.' 240 1
        } elseif ($q.movementWindow) {
            [void]$q.movementWindow.Activate()
        } elseif (-not $brain.movementId) {
            $brain.movementSelf=$false
            $brain.movementId=[guid]::NewGuid().ToString('N')
            Send-Brain @{tipo='movimento';acao='inventar';id=$brain.movementId}
        }
    } else {
        $slot=[int]$choice
        if (-not $movementSteps.ContainsKey($slot)) { Say 'Esse movimento ainda não foi aprovado.' 200 1 }
        elseif ($q.quiet -or $q.reducedMotion -or $q.dormindo -or $q.drag -or $q.h -gt 1 -or
                $q.st -ne 'idle' -or $q.ctx -in 'meet','video' -or -not $mind.PlayMovement($slot) -or -not (Start-SlimeMovement $slot)) {
            Say 'Vou esperar uma pausa para me mexer.' 200 1
        }
    }
    return $true
}
