function New-SlimeWorkshopPanel($ui,[bool]$lab) {
    $panel=[Windows.Controls.StackPanel]::new()
    $scene=[Windows.Controls.Canvas]::new()
    $scene.Width=390; $scene.Height=145; $scene.ClipToBounds=$true
    $scene.Background=Brush $(if ($lab) { '#E0E3F7' } else { '#D9F1DF' })
    $text=New-SlimeLabel '' 14 '#392856'
    $text.Margin=[Windows.Thickness]::new(0,10,0,6)
    $toggle=New-SlimeButton 'Pausar atividades'
    $toggle.Add_Click({ Set-SlimeWorkshop (-not $q.workshop.Enabled) })
    foreach ($control in $scene,$text,$toggle) { [void]$panel.Children.Add($control) }
    $view=@{scene=$scene;text=$text;toggle=$toggle}
    if ($lab) { $ui.lab=$view }
    else {
        $ui.crops=$view
        $row=[Windows.Controls.WrapPanel]::new()
        $view.buttons=@(foreach ($i in 0..2) {
            $button=New-SlimeButton $slimeFruitNames[$i]
            $button.Tag=$i
            $button.Margin=[Windows.Thickness]::new(0,4,6,6)
            $button.Add_Click({param($sender,$event) Use-SlimeHarvest ([int]$sender.Tag)})
            [void]$row.Children.Add($button)
            $button
        })
        [void]$panel.Children.Insert(2,$row)
    }
    $panel
}

function Update-SlimeWorkshopPanel($ui) {
    $work=$q.workshop
    $key="$($work.Enabled):$($work.LabStage):$($work.Accidents):$($work.Successes):$($work.LastPlot)"
    foreach ($i in 0..2) { $key+=":$($work.Plot($i)):$($work.Stock($i))" }
    if ($ui.workshopKey -eq $key) { return }
    $ui.workshopKey=$key
    $garden=$ui.crops.scene
    $lab=$ui.lab.scene
    $garden.Children.Clear(); $lab.Children.Clear()
    foreach ($view in $ui.crops,$ui.lab) {
        $view.toggle.Content=if ($work.Enabled) { 'Pausar atividades' } else { 'Retomar atividades' }
    }
    Add-SceneTile $garden 0 113 390 32 '#85B798'
    $stages=@('Terra pronta','Semente','Regada','Brotando','Pronta para colher')
    $lines=@(foreach ($i in 0..2) {
        $x=60+115*$i
        $stage=$work.Plot($i)
        Add-SceneTile $garden ($x-33) 92 66 10 '#985A42'
        Add-SceneTile $garden ($x-27) 102 54 22 '#C17E56'
        Add-SceneTile $garden ($x-23) 122 46 5 '#794E46'
        if ($stage -ge 1) { Add-SceneTile $garden ($x-5) 87 10 5 '#826344' }
        if ($stage -ge 2) {
            Add-SceneTile $garden ($x-3) 65 6 27 '#338C56'
            Add-SceneTile $garden ($x-18) 72 15 10 '#63AE59'
            Add-SceneTile $garden ($x+3) 65 15 10 '#479654'
        }
        if ($stage -ge 3) {
            Add-SceneTile $garden ($x-3) 42 6 24 '#338C56'
            Add-SceneTile $garden ($x-16) 49 14 9 '#63AE59'
        }
        if ($stage -eq 4) {
            $fruit=New-WorldFruitArt $i
            [Windows.Controls.Canvas]::SetLeft($fruit,$x-25); [Windows.Controls.Canvas]::SetTop($fruit,13)
            [void]$garden.Children.Add($fruit)
        }
        $ui.crops.buttons[$i].Content="$($slimeFruitNames[$i]) × $($work.Stock($i))"
        $ui.crops.buttons[$i].IsEnabled=$work.Stock($i) -gt 0
        "$($slimeFruitNames[$i]) · $($stages[$stage])"
    })
    $ui.crops.text.Text=($lines -join "`n")+"`nEscolha uma fruta da colheita para oferecê-la ao Slime."
    Add-SceneTile $lab 0 108 390 37 '#8073A5'
    Add-SceneTile $lab 0 108 390 6 '#A89CCD'
    foreach ($x in 60,130,200) {
        Add-SceneTile $lab $x 40 27 68 '#F7F6FF'
        Add-SceneTile $lab ($x-4) 35 35 6 '#7C83A9'
        $color=if ($work.LabStage -eq 3) { '#65577A' } elseif ($work.LabStage -eq 2) { '#83E2A9' } else { '#C091F8' }
        Add-SceneTile $lab ($x+3) 70 21 34 $color
        Add-SceneTile $lab ($x+5) 74 5 6 '#FFFFFF'
        if ($work.LabStage -eq 1) { Add-SceneTile $lab ($x+12) 24 6 6 '#F5A2CF' }
    }
    if ($work.LabStage -eq 3) {
        foreach ($x in 82,107,141,169,210) {
            Add-SceneTile $lab $x (15+$x%23) 24 16 '#9F92B7'
            Add-SceneTile $lab ($x+6) (6+$x%23) 9 10 '#C2B4D7'
        }
        Add-SceneTile $lab 145 48 36 14 '#FFB149'
        Add-SceneTile $lab 157 36 12 42 '#FFF5A5'
    }
    $sprite=New-SlimeSpriteImage $q.form 1.5
    [Windows.Controls.Canvas]::SetLeft($sprite,268); [Windows.Controls.Canvas]::SetTop($sprite,40)
    [void]$lab.Children.Add($sprite)
    $status=@('Bancada pronta.','Experimentando uma poção de bolhas.','Deu certo! As bolhas ficaram verdes.','Ops! A poção estourou e cobriu a bancada de fumaça.')[$work.LabStage]
    $ui.lab.text.Text="$status`nExperiências bem-sucedidas $($work.Successes) · Acidentes $($work.Accidents)`nChance de estouro na próxima experiência $($work.Risk)%"
}

function Set-SlimeWorkshop([bool]$enabled) {
    $q.workshop.Enabled=$enabled
    Save-State
    Refresh-World
}

function Use-SlimeHarvest([int]$index) {
    if ($q.fruit -or $q.st -eq 'eat' -or $q.dormindo -or $q.quiet) { Say 'Espere a próxima refeição.' 180 1; return }
    if ($q.workshop.Take($index)) {
        Spawn-Fruit $index
        Save-State
        Refresh-World
    }
}

function Update-SlimeWorkshop {
    # em casa (escondido da tela) ele segue trabalhando
    $atHome=$homeView -and -not $night.Running -and (Test-SlimeHomeWorking $q ([datetime]::Now.Hour)) -and
        (-not $q.workshop.Ready -or $homeView.worked -ge 25 -or (Test-SlimeHomeSkip $q.workshop $q.amb))   # a planta só muda depois de ele chegar e fazer o serviço
    $action=$q.workshop.Tick([bool]$atHome)   # longe de casa a horta espera por ele
    if (-not $action) { return }
    $q.nextSave=[datetime]::Now
    Add-SlimeHomeEvent $action
    if ($action -eq 'estouro') {
        Add-SlimeDiary 'Minha poção de bolhas estourou na bancada. Vou tentar de novo.'
        if (-not $q.reducedMotion -and -not $atHome) {
            Poof $q.x ($gy0-24*$S) @('#FFCD66','#FF829E','#AC96E3','#E0F8FF') 19
            $q.shake=7
        }
    } elseif ($action -eq 'horta' -and $q.workshop.LastCropStage -eq 4) {
        Add-SlimeDiary ('Colhi uma fruta na horta. '+$slimeFruitNames[$q.workshop.LastPlot]+'.')
    }
}
