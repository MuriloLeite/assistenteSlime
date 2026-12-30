# Quarto que surpreende: os objetos são dados (slime-quarto.json), a mente é slime-quarto.cs; aqui ficam a mesa e o caderno.
$slimeQuartoVerbs = 'cheirar','lamber','empurrar','apertar'
$slimeQuartoColors = @{ vermelho='#D9483B'; azul='#7FC4F2'; amarelo='#F2C83B'; branco='#F4F6FF'; cinza='#8D899C' }
$slimeQuartoThings = @{}      # nome -> artigo e aparência, para escrever e desenhar

# $null se o texto não presta ou não sobrar objeto algum: a casa segue sem brincar.
function New-SlimeQuarto([string]$json) {
    try { $things = ConvertFrom-Json $json -ErrorAction Stop } catch { return $null }
    $room = [SlimeQuarto]::new([Environment]::TickCount)
    foreach ($t in $things) {
        if ($room.Add([string]$t.nome, [string[]]@($t.aparencia), [string[]]@($t.efeitos))) {
            $slimeQuartoThings[[string]$t.nome] = @{ article=$(if ($t.artigo -eq 'o') { 'o' } else { 'a' }); looks=@($t.aparencia) }
        }
    }
    if ($mind -and $null -ne $mind.Seed) { $room.Reshuffle($mind.Seed) }
    if ($room.Count) { $room }
}
function Get-SlimeQuarto {
    if ($q.quarto) { return $q.quarto }
    $file = Join-Path $PSScriptRoot 'slime-quarto.json'
    if (-not (Test-Path $file)) { return $null }
    $q.quarto = New-SlimeQuarto (Get-Content $file -Raw -Encoding UTF8)
    if ($q.quarto -and $q.world) { $q.quarto.Load([string]$q.world.quarto) }
    if ($q.refuge -and $q.quarto) { $q.refuge.Goals.AttachRoom($q.quarto) }
    $q.quarto
}

function Get-SlimeQuartoWhat([string]$name, [int]$verb) {
    $article = 'a'; if ($slimeQuartoThings[$name]) { $article = $slimeQuartoThings[$name].article }
    "$($slimeQuartoVerbs[$verb]) $article $name"
}
function Format-SlimeQuartoNote([string]$note) {
    $name, $verb, $guess, $effect = $note -split ','
    $guessed = 'não ia dar em nada','ia ser gostoso','ia ser ruim','ia queimar','ia gelar','ia molhar','ia grudar','ia brilhar'
    $happened = 'Nada.','Gostoso.','Ruim.','Queimou.','Gelou.','Molhou.','Grudou.','Brilhou.'
    "Achei que $(Get-SlimeQuartoWhat $name ([int]$verb)) $($guessed[[int]$guess]). $($happened[[int]$effect])"
}
function Format-SlimeNotebook {
    $room = Get-SlimeQuarto
    if (-not $room -or -not $room.Tries) { return 'Caderno em branco. Ele ainda não experimentou nada.' }
    $n = [math]::Min(10, $room.Tries)
    $lines = @($room.Notes(30) | ForEach-Object { Format-SlimeQuartoNote $_ })
    [array]::Reverse($lines)
    "Acertei $([int][math]::Round($room.HitRate($n)*$n)) dos últimos $n ($($room.Tries) experimentos).`r`n`r`n" + ($lines -join "`r`n")
}
function Clear-SlimeNotebook {
    if ($q.refuge) { $q.refuge.Goals.AttachRoom($null) }
    $q.quarto = $null
    if ($q.world) { $q.world.quarto = '' }
    if (Get-Command Save-State -ErrorAction SilentlyContinue) { Save-State }
}

# A escolha inicia o ciclo, o resultado aparece aos 3,1 s. O desenho lê a fase.
function Step-SlimeQuarto($view,[int]$activeMs=100) {
    $room = Get-SlimeQuarto; if (-not $room) { return }
    if ($activeMs -le 0 -or $activeMs -gt 2000) { return }
    $before=[int]$view.playMs
    $view.playMs=$before+$activeMs
    $view.play=[int][math]::Floor($view.playMs/100.0)
    if ($before -lt 100 -and $view.playMs -ge 100) {
        $choice = $room.Choose()
        $view.studyId=0
        if ($room.CurrentStudy -and $room.CurrentStudy.State -eq 'Em execução') { $view.studyId=$room.CurrentStudy.Id }
        $view.toy = [int][math]::Floor($choice / 4); $view.verb = $choice % 4
        $view.guess = $room.Predict($view.toy, $view.verb); $view.outcome = -1
    }
    if ($before -lt 3100 -and $view.playMs -ge 3100) {
        if ($view.studyId -and (-not $room.ValidStudy(4*$view.toy+$view.verb) -or $q.hunger -ge 50 -or $q.sleepy -ge 60 -or $q.manualQuiet -or $q.contextQuiet)) {   # estar em casa não é silêncio
            $room.SuspendStudy()
            $view.studyId=0; $view.playMs=0; $view.play=0
            return
        }
        $view.studyId=0
        if ($view.visit) { $view.visit.tried=$true }
        $view.outcome = $room.Do($view.toy, $view.verb)
        if (-not $room.LastHit) { $view.surprised = $true }
        if ($room.LastDiscovery -and $view.visit) { $view.visit.discovered=$true }
        if ($room.LastDiscovery -and (Get-Command Add-Experience -ErrorAction SilentlyContinue)) { Add-Experience 4 }
        if ($room.LastDiscovery -and $homeLog) {
            $does = 'não dá em nada','é gostoso','é ruim','queima','gela','molha','gruda','brilha'
            $homeLog.discovery = "$(Get-SlimeQuartoWhat $room.Name($view.toy) $view.verb) $($does[$view.outcome])"
        }
        if ($q.world) { $q.world.quarto = $room.Save() }
    }
    if ($view.playMs -ge 6100) {
        $view.playMs-=6100
        $view.play=0
        if ($view.playMs -gt 0) {
            $left=$view.playMs
            $view.playMs=0
            Step-SlimeQuarto $view $left
        }
    }
}

# O objeto na mesa e o balão: palpite antes, resultado depois.
function Draw-SlimeQuarto($view) {
    $room = Get-SlimeQuarto; if (-not $room -or $null -eq $view.toy -or -not $view.play) { return }
    $fx = $view.fx; $x = $view.x; $thing = $slimeQuartoThings[$room.Name($view.toy)]
    $color = '#C98A4B'; foreach ($look in $thing.looks) { if ($slimeQuartoColors[$look]) { $color = $slimeQuartoColors[$look]; break } }
    Add-HomeTile $fx ($x+14) 98 22 3 '#8C5E3C'; Add-HomeTile $fx ($x+24) 101 3 11 '#8C5E3C'
    Add-HomeTile $fx ($x+19) 89 12 9 $color
    if ($thing.looks -contains 'brilha') { Add-HomeTile $fx ($x+22) 91 3 3 '#FFFFFF' }
    if ($room.Body) { Add-HomeTile $fx ($x-26) 78 5 7 (@('','#FF8A3D','#BFE9FF','#4F9BE0','#E7C65A')[$room.Body]) }
    $text = if ($view.outcome -lt 0) { @('nada?','gostoso?','ruim?','queima?','gela?','molha?','gruda?','brilha?')[$view.guess] }
            else { @('nada.','gostoso!','eca!','queimou!','gelou!','molhou!','grudou!','brilhou!')[$view.outcome] }
    $label = New-SlimeLabel $text 11 '#30253E' $true
    $balloon = [Windows.Controls.Border]::new(); $balloon.Background = Brush '#FFFFFF'; $balloon.CornerRadius = [Windows.CornerRadius]::new(7)
    $balloon.Padding = [Windows.Thickness]::new(5,1,5,2); $balloon.Child = $label
    [Windows.Controls.Canvas]::SetLeft($balloon, $x-30); [Windows.Controls.Canvas]::SetTop($balloon, 46); [void]$fx.Children.Add($balloon)
}
