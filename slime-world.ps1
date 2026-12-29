function Restore-SlimeWorld([string]$json) {
    $world = @{
        summaryEnabled = $false
        weeklyReview = $false
        city = ''
        morning = $false
        lastMorning = ''
        endHour = 18
        lastSummary = ''
        focusDay = ''
        focusMinutes = 0
        totalFocusMinutes = 0
        starsCollected = 0
        bestStarScore = 0
        bestLargeStarScore = 0
        formsSeen = 1
        refuge = ''
        routine = ''
        goals = ''
        stories = ''
        pauseIntentions = ''
        workshop = ''
        homeTaste = ''
        builds = ''
        quarto = ''
        investigate = $true
    }
    if ($json) {
        $saved = ConvertFrom-Json -InputObject $json -ErrorAction Stop
        foreach ($key in @($world.Keys)) {
            if ($saved.PSObject.Properties[$key]) { $world[$key] = $saved.$key }
        }
    }
    $world
}

function Update-SlimeMorning([DateTime]$now) {
    $day = $now.ToString('yyyyMMdd')
    if (-not $q.world.morning -or $q.world.lastMorning -eq $day -or $now.Hour -ge 12) { return }
    if ($senses.IdleSeconds -ge 300 -or $senses.Typing -or $q.fr -le $q.sayUntil -or (Test-SlimeOpinionBusy)) { return }
    $lines = @()
    if ($brain.discovery) {
        $lines += $brain.discovery
        $brain.discovery = ''
    } elseif ($q.cityWeather) {
        $degrees = [math]::Round($q.cityWeather.temperatura)
        $lines += "Na sua cidade, $degrees °C" + $(if ($q.cityWeather.chuva) { ' e chuva.' } else { '.' })
    }
    if (-not $lines.Count) { return }   # sem nada novo, não há o que avisar
    Say ($lines -join "`n") 420 1
    $q.world.lastMorning = $day
    Save-State
}

$slimeFormNames = @('Normal','Mago','Fada','Dragão','Unicórnio','Fantasma','Cogumelo')
$slimeFormXP = @(0,60,200,500,1000,1800,3000)
$slimeFruitNames = @('Maçã','Laranja','Uva','Pera','Alface','Morango','Cenoura','Tomate','Abóbora','Milho','Salada','Sopa','Torta','Geleia')

function Get-SlimeTraditions {
    if (-not $q.routine) { return $q.refuge.Tradition }
    return "SONO`n$($q.refuge.Tradition)`n`nFRUTAS EM FAMÍLIA`n$($q.routine.FoodTradition)"
}

function New-SlimeLabel([string]$text, [double]$size = 14, [string]$color = '#30253E', [bool]$bold = $false) {
    $label = [Windows.Controls.TextBlock]::new()
    $label.Text=$text; $label.FontSize=$size; $label.Foreground=Brush $color; $label.TextWrapping='Wrap'
    if ($bold) { $label.FontWeight='SemiBold' }
    $label
}

function New-SlimeCard($child, [string]$fill = '#FFFFFF') {
    $card=[Windows.Controls.Border]::new()
    $card.Background=Brush $fill; $card.BorderBrush=Brush '#DDD4EA'; $card.BorderThickness=[Windows.Thickness]::new(1)
    $card.CornerRadius=[Windows.CornerRadius]::new(12); $card.Padding=[Windows.Thickness]::new(14); $card.Child=$child
    $card
}

function New-SlimeButton([string]$text) {
    $button=[Windows.Controls.Button]::new()
    $button.Content=$text; $button.FontSize=14; $button.FontWeight='SemiBold'
    $button.Padding=[Windows.Thickness]::new(12,7,12,7); $button.MinHeight=34
    $button.Background=Brush '#E6D9F6'; $button.Foreground=Brush '#392856'; $button.BorderBrush=Brush '#C8B5E1'
    $button
}

function New-SlimeSpriteImage([int]$form, [double]$scale = 1) {
    $sprite=[Blob]::new()
    $sprite.form=$form; $sprite.eye=1; $sprite.mouth=3; $sprite.wf=1.3
    $image=[Windows.Controls.Image]::new()
    $image.Width=$FW*$scale; $image.Height=$FH*$scale
    [Windows.Media.RenderOptions]::SetBitmapScalingMode($image,'NearestNeighbor')
    $image.Source=[Windows.Media.Imaging.BitmapSource]::Create($FW,$FH,96,96,[Windows.Media.PixelFormats]::Pbgra32,$null,$sprite.Render(),$FW*4)
    $image
}

$slimeFormAbilities = @(
    'Salto gelatinoso','Feitiço da varinha','Voo de fada','Sopro de fogo',
    'Galope arco-íris','Portal espectral','Esporos de luz'
)

function New-SlimeWardrobe {
    $root=[Windows.Controls.StackPanel]::new(); $root.Margin=[Windows.Thickness]::new(12)
    $split=[Windows.Controls.Grid]::new()
    foreach ($weight in 1.35,1.0) {
        $column=[Windows.Controls.ColumnDefinition]::new()
        $column.Width=[Windows.GridLength]::new($weight,'Star'); [void]$split.ColumnDefinitions.Add($column)
    }
    $scene=[Windows.Controls.Grid]::new()
    $scene.Height=218; $scene.ClipToBounds=$true
    $scene.Background=[Windows.Media.LinearGradientBrush]::new((Brush '#2C2047').Color,(Brush '#5B4073').Color,90)
    $shadow=[Windows.Shapes.Ellipse]::new(); $shadow.Width=93; $shadow.Height=22
    $shadow.Fill=Brush '#75423159'; $shadow.VerticalAlignment='Bottom'; $shadow.Margin=[Windows.Thickness]::new(0,0,0,18)
    [void]$scene.Children.Add($shadow)
    $image=[Windows.Controls.Image]::new(); $image.Width=192; $image.Height=144
    [Windows.Media.RenderOptions]::SetBitmapScalingMode($image,'NearestNeighbor')
    $bitmap=[Windows.Media.Imaging.WriteableBitmap]::new($FW,$FH,96,96,[Windows.Media.PixelFormats]::Pbgra32,$null)
    $image.Source=$bitmap
    $motion=[Windows.Media.TranslateTransform]::new()
    $tilt=[Windows.Media.RotateTransform]::new(); $group=[Windows.Media.TransformGroup]::new()
    [void]$group.Children.Add($tilt); [void]$group.Children.Add($motion)
    $image.RenderTransform=$group; $image.RenderTransformOrigin=[Windows.Point]::new(.5,.75)
    [void]$scene.Children.Add($image)
    $effect=New-SlimeLabel '' 23 '#FFF0B8' $true
    $effect.HorizontalAlignment='Center'; $effect.VerticalAlignment='Center'
    $effect.IsHitTestVisible=$false; $effect.Opacity=0
    [void]$scene.Children.Add($effect)
    $sceneTitle=New-SlimeLabel '' 19 '#FFFFFF' $true
    $sceneTitle.VerticalAlignment='Top'; $sceneTitle.Margin=[Windows.Thickness]::new(13,10,13,0)
    [void]$scene.Children.Add($sceneTitle)
    $hint=New-SlimeLabel '' 13 '#F5E6FF'
    $hint.VerticalAlignment='Bottom'; $hint.Margin=[Windows.Thickness]::new(13,0,13,8)
    [void]$scene.Children.Add($hint)
    $sceneCard=New-SlimeCard $scene '#2C2047'; $sceneCard.Padding=[Windows.Thickness]::new(0)
    $sceneCard.Margin=[Windows.Thickness]::new(0,0,12,0)
    [void]$split.Children.Add($sceneCard)
    $forms=[Windows.Controls.ListBox]::new()
    $forms.BorderBrush=Brush '#DDD4EA'; $forms.Background=Brush '#FFFFFF'
    [Windows.Automation.AutomationProperties]::SetName($forms,'Formas do Slime')
    $rows=@(for ($i=0; $i -lt $slimeFormNames.Count; $i++) {
        $line=[Windows.Controls.DockPanel]::new()
        $icon=New-SlimeSpriteImage $i .51
        [Windows.Controls.DockPanel]::SetDock($icon,'Left'); [void]$line.Children.Add($icon)
        $lineText=[Windows.Controls.StackPanel]::new(); $lineText.Margin=[Windows.Thickness]::new(7,0,4,0)
        $status=New-SlimeLabel '' 11 '#685674'
        [void]$lineText.Children.Add((New-SlimeLabel $slimeFormNames[$i] 13 '#392856' $true))
        [void]$lineText.Children.Add($status)
        [void]$line.Children.Add($lineText)
        $item=[Windows.Controls.ListBoxItem]::new(); $item.Content=$line
        $item.Padding=[Windows.Thickness]::new(5,3,5,3)
        [void]$forms.Items.Add($item)
        @{status=$status; image=$icon}
    })
    [Windows.Controls.Grid]::SetColumn($forms,1); [void]$split.Children.Add($forms)
    [void]$root.Children.Add($split)
    $appearance=[Windows.Controls.Primitives.UniformGrid]::new(); $appearance.Columns=3
    $appearance.Margin=[Windows.Thickness]::new(0,12,0,6); [void]$root.Children.Add($appearance)
    $controls=@{}
    foreach ($entry in @(
        @{label='Cor';key='baseHue';values=@('Verde','Azul','Roxo','Rosa','Amarelo','Laranja','Turquesa','Vermelho','Grafite','Neve');index=$q.baseHue},
        @{label='Chapéu';key='hatChoice';values=@('Automático','Sem chapéu','Touca de dormir','Natal','Abóbora','Festa','Palha','Inverno','Flores','Folha');index=$q.hatChoice+1},
        @{label='Acessório';key='accessory';values=@('Nenhum','Laço','Coroa');index=$q.accessory}
    )) {
        $field=[Windows.Controls.StackPanel]::new(); $field.Margin=[Windows.Thickness]::new(0,0,9,0)
        [void]$field.Children.Add((New-SlimeLabel $entry.label 13 '#392856' $true))
        $choice=[Windows.Controls.ComboBox]::new(); $choice.MinHeight=28
        [Windows.Automation.AutomationProperties]::SetName($choice,$entry.label)
        foreach ($option in $entry.values) { [void]$choice.Items.Add($option) }
        $choice.SelectedIndex=$entry.index
        $choice.Add_SelectionChanged({ Update-WardrobePreview })
        $controls[$entry.key]=$choice
        [void]$field.Children.Add($choice); [void]$appearance.Children.Add($field)
    }
    $feedback=New-SlimeLabel '' 13 '#655373'
    $feedback.Margin=[Windows.Thickness]::new(0,3,0,5); [void]$root.Children.Add($feedback)
    $actions=[Windows.Controls.WrapPanel]::new()
    $demo=New-SlimeButton 'Ver habilidade'; $demo.Add_Click({$q.wardrobeUI.clip=[Diagnostics.Stopwatch]::StartNew(); Update-WardrobePreview})
    $apply=New-SlimeButton 'Aplicar detalhes'; $apply.Add_Click({ Save-SlimeWardrobe })
    $wear=New-SlimeButton 'Vestir fantasia'; $wear.Add_Click({ Save-SlimeWardrobe -wear })
    foreach ($button in $demo,$apply,$wear) {
        $button.Margin=[Windows.Thickness]::new(0,0,8,6); [void]$actions.Children.Add($button)
    }
    [void]$root.Children.Add($actions)
    $forms.SelectedIndex=[int]$q.form
    $forms.Add_SelectionChanged({$q.wardrobeUI.clip=$null; $q.wardrobeUI.feedback.Text=''; Update-WardrobePreview})
    @{
        root=$root; forms=$forms; rows=$rows; choices=$controls; image=$image; bitmap=$bitmap
        sprite=[Blob]::new(); title=$sceneTitle; hint=$hint; effect=$effect; feedback=$feedback
        motion=$motion; tilt=$tilt; wear=$wear; clock=[Diagnostics.Stopwatch]::StartNew()
    }
}

function Save-SlimeWardrobe([switch]$wear) {
    $ui=$q.wardrobeUI
    $form=$ui.forms.SelectedIndex
    if ($wear -and ($form -ge $q.lvl -or $form -lt 0)) { return }
    if ($wear -and ($q.drag -or $q.st -in 'fall','land','splat','wall','peel','ceil','eat','portal','morph','blend')) {
        $ui.feedback.Text='Espere o Slime terminar a animação para vestir a fantasia.'
        return
    }
    $prior=@{baseHue=$q.baseHue; hue=$q.hue; hueUntil=$q.hueUntil; hatChoice=$q.hatChoice; accessory=$q.accessory}
    $q.baseHue=$ui.choices.baseHue.SelectedIndex; $q.hue=$q.baseHue; $q.hueUntil=0
    $q.hatChoice=$ui.choices.hatChoice.SelectedIndex-1; $q.accessory=$ui.choices.accessory.SelectedIndex
    $q.outfitAt=[datetime]::Now.AddDays(1).Ticks   # a roupa que a pessoa escolheu dura um dia
    try { Save-State }
    catch {
        foreach ($key in $prior.Keys) { $q[$key]=$prior[$key] }
        $ui.feedback.Text='Não foi possível salvar os detalhes.'
        return
    }
    if ($wear) { $q.mform=$form; Set-State 'morph' }
    $ui.feedback.Text=if ($wear) {"Fantasia $($slimeFormNames[$form]) escolhida."} else {'Detalhes aplicados.'}
}

function Add-SceneTile($scene, [double]$x, [double]$y, [double]$w, [double]$h, [string]$color) {
    $tile=[Windows.Shapes.Rectangle]::new()
    $tile.Width=$w; $tile.Height=$h; $tile.Fill=Brush $color; $tile.IsHitTestVisible=$false
    [Windows.Controls.Canvas]::SetLeft($tile,$x); [Windows.Controls.Canvas]::SetTop($tile,$y)
    [void]$scene.Children.Add($tile)
}

function New-WorldFruitArt([int]$index, [int]$bite = 0) {
    $scene=[Windows.Controls.Canvas]::new(); $scene.Width=50; $scene.Height=42
    $color=@('#D74968','#EC8B2E','#8155B4','#7DAF45','#6FBF5A','#E0405F','#F08A24','#D93A2B','#E8871E','#F2C83B','#7FBF4F','#E0813C','#C98A4B','#B0305A')[$index]
    Add-SceneTile $scene 26 4 5 9 '#4E6443'
    Add-SceneTile $scene 30 4 9 5 '#76A358'
    if ($index -eq 2) {
        $grapes=@(@(14,12),@(25,12),@(10,22),@(21,22),@(31,21),@(19,31))
        for ($i=0; $i -lt (6 - 2*$bite); $i++) {
            $pair=$grapes[$i]
            Add-SceneTile $scene $pair[0] $pair[1] 11 10 $color
            Add-SceneTile $scene ($pair[0]+2) ($pair[1]+2) 3 3 '#C5A6F1'
        }
    } else {
        $topWidth=if ($index -in 3,6,9) {14} elseif ($index -eq 8) {36} else {24}
        Add-SceneTile $scene (25-$topWidth/2) 12 $topWidth 11 $color
        Add-SceneTile $scene 10 21 30 13 $color
        Add-SceneTile $scene 15 34 20 5 $color
        Add-SceneTile $scene 15 23 5 5 '#FFF1BC'
        if ($index -eq 1) {
            Add-SceneTile $scene 32 27 3 3 '#FFC26C'
            Add-SceneTile $scene 27 33 3 2 '#FFC26C'
        }
        if ($bite -gt 0) {
            $width=if ($bite -eq 1) {17} else {28}
            $height=if ($index -eq 3) {22} else {19}
            $x=45-$width; $y=if ($bite -eq 1) {10} else {16}
            $shell=[Windows.Media.RectangleGeometry]::new([Windows.Rect]::new(0,0,50,42))
            $cut=if ($index -eq 1) {
                [Windows.Media.RectangleGeometry]::new([Windows.Rect]::new($x,$y,$width,$height))
            } else {
                [Windows.Media.EllipseGeometry]::new([Windows.Point]::new($x+$width/2,$y+$height/2),$width/2,$height/2)
            }
            $scene.Clip=[Windows.Media.CombinedGeometry]::new('Exclude',$shell,$cut)
        }
    }
    $scene
}

function Add-SlimeBranch($panel, $branch, [string]$status) {
    $row=[Windows.Controls.DockPanel]::new()
    $row.Margin=[Windows.Thickness]::new(0,0,0,10)
    $trunk=[Windows.Controls.Border]::new()
    $trunk.Width=18; $trunk.BorderThickness=[Windows.Thickness]::new(3,0,0,0)
    $trunk.BorderBrush=Brush '#9BBDA7'
    $line=[Windows.Controls.Border]::new()
    $line.Background=Brush '#9BBDA7'; $line.Height=3
    $trunk.Child=$line
    [void]$row.Children.Add($trunk)
    $card=[Windows.Controls.DockPanel]::new()
    $portrait=New-SlimeSpriteImage 0 1.5
    $sprite=[Blob]::new(); $sprite.eye=1; $sprite.mouth=3
    $sprite.skin=[SlimeMind]::Palette($branch.Genome)
    $portrait.Source=[Windows.Media.Imaging.BitmapSource]::Create(64,48,96,96,[Windows.Media.PixelFormats]::Pbgra32,$null,$sprite.Render(),256)
    [void]$card.Children.Add($portrait)
    $info=[Windows.Controls.StackPanel]::new()
    [void]$info.Children.Add((New-SlimeLabel "Geração $($branch.Generation) · $status" 14 '#30253E' $true))
    [void]$info.Children.Add((New-SlimeLabel $branch.Traits 13 '#426955'))
    if ($branch.Phrase) { [void]$info.Children.Add((New-SlimeLabel ('“' + $branch.Phrase + '”') 13 '#60516F')) }
    if ($branch.Comparison) { [void]$info.Children.Add((New-SlimeLabel $branch.Comparison 12 '#514167')) }
    [void]$card.Children.Add($info)
    [void]$row.Children.Add((New-SlimeCard $card '#E8F3EA'))
    [void]$panel.Children.Add($row)
}

function Update-SlimeLineageTree($ui) {
    if (-not $ui.lineage) { return }
    $key="$($mind.Gen):$($mind.Child.Phrase):$($night.Family.Samples):$($night.Family.CurrentSamples):$($brain.familyFacts):$($brain.familyOpinions):$(Get-SlimeTraditions)"
    if ($key -eq $ui.lineageKey) { return }
    $ui.lineageKey=$key
    $panel=$ui.lineage
    $panel.Children.Clear()
    if (-not $mind) { [void]$panel.Children.Add((New-SlimeLabel 'Mente local indisponível.')); return }
    [void]$panel.Children.Add((New-SlimeLabel "Linhagem · $($mind.Gen) fusões" 19 '#30253E' $true))
    [void]$panel.Children.Add((New-SlimeLabel 'Use dividir para criar um novo ramo.' 13 '#60516F'))
    $panel.Children[1].Margin=[Windows.Thickness]::new(0,4,0,12)
    if ($q.refuge) {
        [void]$panel.Children.Add((New-SlimeLabel 'Tradição de sono' 15 '#392856' $true))
        $habit=New-SlimeLabel $q.refuge.Tradition 13 '#514167'
        $habit.Margin=[Windows.Thickness]::new(0,4,0,12)
        [void]$panel.Children.Add($habit)
        if ($q.routine) {
            [void]$panel.Children.Add((New-SlimeLabel 'Frutas em família' 15 '#392856' $true))
            $meal=New-SlimeLabel $q.routine.FoodTradition 13 '#514167'
            $meal.Margin=[Windows.Thickness]::new(0,4,0,12)
            [void]$panel.Children.Add($meal)
        }
    }
    if ($mind.Child) {
        $branch=[SlimeBranch]::new()
        $branch.Generation=$mind.Gen+1; $branch.Genome=$mind.Child.G; $branch.Phrase=$mind.Child.Phrase
        $branch.Comparison=$night.Family.Report
        $days=[int]$night.Family.Days
        $period=if ($days -eq 1) { '1 dia avaliado' } else { "$days dias avaliados" }
        Add-SlimeBranch $panel $branch "Ativo · $period"
        if ($null -ne $brain.familyFacts) {
            $facts=if ($brain.familyFacts -eq 1) { '1 fato' } else { "$($brain.familyFacts) fatos" }
            $opinions=if ($brain.familyOpinions -eq 1) { '1 opinião' } else { "$($brain.familyOpinions) opiniões" }
            $summary=New-SlimeLabel "Herança local · $facts e $opinions" 13 '#60516F'
            $summary.Margin=[Windows.Thickness]::new(18,0,0,10)
            [void]$panel.Children.Add($summary)
        }
    }
    for ($i=$mind.Branches.Count-1; $i -ge 0; $i--) {
        $branch=$mind.Branches[$i]
        $period=if ($branch.Days -eq 1) { '1 dia' } else { "$($branch.Days) dias" }
        Add-SlimeBranch $panel $branch "Rede do $($branch.Winner.ToLowerInvariant()) · $period"
    }
    $rootBranch=[SlimeBranch]::new()
    $rootBranch.Genome=$mind.Genome
    $rootBranch.Generation=$mind.Gen
    Add-SlimeBranch $panel $rootBranch 'Slime atual'
}

function New-SlimeRefugePanel($ui) {
    $panel=[Windows.Controls.StackPanel]::new()
    $ui.refugeStatus=New-SlimeLabel '' 15 '#392856' $true
    $ui.refugeStatus.Margin=[Windows.Thickness]::new(0,0,0,10)
    [void]$panel.Children.Add($ui.refugeStatus)
    $row=[Windows.Controls.Primitives.UniformGrid]::new()
    $row.Columns=3
    $ui.sites=@(foreach ($i in 0..2) {
        $stack=[Windows.Controls.StackPanel]::new()
        $label=New-SlimeLabel ($q.refuge.Name($i)) 15 '#392856' $true
        $info=New-SlimeLabel '' 12 '#534263'
        $info.Margin=[Windows.Thickness]::new(0,7,0,8)
        $lamp=New-SlimeButton 'Luz'
        $lamp.Tag=$i
        $lamp.Add_Click({
            param($sender,$event)
            $q.refuge.ToggleLight([int]$sender.Tag)
            Save-State
            Refresh-World
        })
        $pillow=New-SlimeButton 'Almofada'
        $pillow.Margin=[Windows.Thickness]::new(0,6,0,0)
        $pillow.Tag=$i
        $pillow.Add_Click({
            param($sender,$event)
            $q.refuge.MovePillow([int]$sender.Tag)
            Save-State
            Refresh-World
        })
        foreach ($control in $label,$info,$lamp,$pillow) { [void]$stack.Children.Add($control) }
        $card=New-SlimeCard $stack '#F4EEFD'
        $card.Margin=[Windows.Thickness]::new(3)
        $card.Padding=[Windows.Thickness]::new(9)
        [void]$row.Children.Add($card)
        @{info=$info;card=$card;lamp=$lamp;pillow=$pillow}
    })
    [void]$panel.Children.Add($row)
    $ui.refugeReason=New-SlimeLabel '' 14 '#413253'
    $ui.refugeReason.Margin=[Windows.Thickness]::new(0,10,0,8)
    [void]$panel.Children.Add($ui.refugeReason)
    $water=New-SlimeButton 'Regar'
    $water.HorizontalAlignment='Left'
    $water.Add_Click({ $q.refuge.Refill(); Save-State; Refresh-World })
    $tools=[Windows.Controls.WrapPanel]::new()
    [void]$tools.Children.Add($water)
    $ui.memories=New-SlimeButton 'Minhas lembranças'
    $ui.memories.Margin=[Windows.Thickness]::new(8,0,0,0)
    $ui.memories.Add_Click({ Show-SlimeRefugeMemories })
    [void]$tools.Children.Add($ui.memories)
    $traditions=New-SlimeButton 'Tradições'
    $traditions.Margin=[Windows.Thickness]::new(8,0,0,0)
    $traditions.Add_Click({ Open-SlimeText 'Tradições do Refúgio' (Get-SlimeTraditions) })
    [void]$tools.Children.Add($traditions)
    $ui.routine=New-SlimeButton 'Rotina'
    $ui.routine.Margin=[Windows.Thickness]::new(8,0,0,0)
    $ui.routine.Add_Click({ Open-SlimeText 'Rotina do Refúgio' $q.routine.Report() })
    [void]$tools.Children.Add($ui.routine)
    $ui.goals=New-SlimeButton 'Objetivos'
    $ui.goals.Margin=[Windows.Thickness]::new(8,0,0,0)
    $ui.goals.Add_Click({ Show-SlimeGoals })
    [void]$tools.Children.Add($ui.goals)
    [void]$panel.Children.Add($tools)
    $panel
}

function Update-SlimeRefugePanel($ui) {
    $habitat=$q.refuge
    $ui.refugeStatus.Text="Água $([math]::Round(100*$habitat.Water))%  ·  Broto $([math]::Round(100*$habitat.Growth))%"
    $ui.refugeReason.Text=$habitat.Reason
    $ui.memories.Content="Minhas lembranças · $($habitat.MemoryCount + $habitat.Goals.Stories.Count)"
    if ($mind -and $q.routine) {
        $ui.refugeStatus.Text+="  ·  Disposição $([int](100*$mind.Energy))%  ·  Fome $([int]$q.hunger)%"
        $ui.goals.Content=if (-not $habitat.Goals.Enabled) { 'Objetivos · off' } else { 'Objetivos' }
    }
    foreach ($i in 0..2) {
        $site=$ui.sites[$i]
        $visits=$habitat.Visits($i)
        $score=if ($visits) { 'Recuperação ×'+$habitat.Expected($i).ToString('F2') } else { 'Sem experiência' }
        $light=[math]::Round(100*$habitat.Brightness($i))
        $temperature=[math]::Round($habitat.Temperature($i),1)
        $exposure=[math]::Round(100*$habitat.Interruption($i))
        $info=@("Luz $light% · $temperature °C","Exposição $exposure%","Descansos $visits",$score)
        if ($q.routine) { $info+="Explorações $($q.routine.Visits($i))" }
        $site.info.Text=$info -join [Environment]::NewLine
        $site.lamp.Content=if ($habitat.Lamp -eq $i) { 'Apagar luz' } else { 'Acender luz' }
        $site.pillow.Content=if ($habitat.Pillow -eq $i) { 'Almofada aqui' } else { 'Mover almofada' }
        $site.pillow.IsEnabled=$habitat.Pillow -ne $i
        $site.card.Background=Brush $(if ($habitat.Current -eq $i) { '#D6E9DF' } elseif ($habitat.Lamp -eq $i) { '#FFF0C7' } else { '#F4EEFD' })
    }
}

function Refresh-World {
    if (-not $q.worldWindow) { return }
    $ui=$q.worldUI
    if ($ui.sites) { Update-SlimeRefugePanel $ui }
    Sync-SlimeHomePanel
    Update-SlimeLineageTree $ui
}

function Open-World {
    if ($q.worldWindow) { [void]$q.worldWindow.Activate(); return }
    $window=[Windows.Window]::new()
    $window.Title='Refúgio'; $window.Width=[math]::Min(860,[Windows.SystemParameters]::WorkArea.Width); $window.Height=[math]::Min(620,[Windows.SystemParameters]::WorkArea.Height)
    $window.MinWidth=410; $window.MinHeight=330; $window.Background=Brush '#F5F0FA'; $window.WindowStartupLocation='CenterScreen'
    $panel=[Windows.Controls.DockPanel]::new(); $panel.Margin=[Windows.Thickness]::new(16)
    $heading=New-SlimeLabel 'Refúgio' 24 '#312044' $true
    $heading.Margin=[Windows.Thickness]::new(0,0,0,12)
    [Windows.Controls.DockPanel]::SetDock($heading,'Top'); [void]$panel.Children.Add($heading)
    $tabs=[Windows.Controls.TabControl]::new()
    $ui=@{tabs=$tabs}
    $shelter=New-SlimeRefugePanel $ui
    $ui.lineage=[Windows.Controls.StackPanel]::new()
    $sections=@(@('Abrigo',$shelter),@('Linhagem',$ui.lineage))
    if ($q.workshop) {
        $q.worldUI=$ui   # a aba já nasce com a cena de agora
        $sections+=,@('Casa',(New-SlimeHomePanel $ui))
    }
    foreach ($section in $sections) {
        $tab=[Windows.Controls.TabItem]::new(); $tab.Header=$section[0]
        if ($section[1] -eq $ui.lineage) { $ui.lineageTab=$tab }
        if ($section[0] -eq 'Casa') { $ui.homeTab=$tab }
        $scroll=[Windows.Controls.ScrollViewer]::new(); $scroll.VerticalScrollBarVisibility='Auto'
        $scroll.Padding=[Windows.Thickness]::new(12); $scroll.Content=$section[1]
        $tab.Content=$scroll; [void]$tabs.Items.Add($tab)
    }
    [void]$panel.Children.Add($tabs); $window.Content=$panel
    $window.Add_Closed({ if ($q.worldUI.homeHost) { $q.worldUI.homeHost.Child=$null }; $q.worldWindow=$null; $q.worldUI=$null })
    $q.worldWindow=$window; $q.worldUI=$ui
    Refresh-World
    $window.Show()
}

