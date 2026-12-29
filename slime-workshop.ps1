function Set-SlimeWorkshop([bool]$enabled) {
    $q.workshop.Enabled=$enabled
    Save-State
    Refresh-World
}

function Update-SlimeWorkshop {
    # em casa (escondido da tela) ele segue trabalhando
    $atHome=$homeView -and -not $night.Running -and (Test-SlimeHomeWorking $q ([datetime]::Now.Hour)) -and
        (-not $q.workshop.Ready -or ($homeView.what -eq 'trabalhar' -and $homeView.stationMs -ge 2500) -or (Test-SlimeHomeSkip $q.workshop $q.amb))   # a planta só muda depois de ele chegar e fazer o serviço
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
    } elseif ($action -eq 'cozinha' -and $q.workshop.LastCrop -ge 0) {
        Add-SlimeDiary ('Cozinhei: '+$slimeFruitNames[$q.workshop.LastCrop]+'.')
    } elseif ($action -eq 'horta' -and $q.workshop.LastCropStage -eq 4) {
        Add-SlimeDiary ('Colhi uma fruta na horta. '+$slimeFruitNames[$q.workshop.LastCrop]+'.')
    }
}
