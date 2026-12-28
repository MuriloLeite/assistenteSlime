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
    $due = @($rem | Where-Object { $_.status -in 'pending','scheduled','snoozed' -and $_.due.Date -le $now.Date }).Count
    $open = @($q.tasks | Where-Object { -not $_.completed -and $_.adiadaAte -le $day }).Count
    $lines = @("Bom dia. $open tarefa(s) disponíveis.", "$due lembrete(s) até o fim do dia.")
    if ($brain.discovery) {
        $lines += $brain.discovery
        $brain.discovery = ''
    } elseif ($q.cityWeather) {
        $degrees = [math]::Round($q.cityWeather.temperatura)
        $lines += "Na sua cidade, $degrees °C" + $(if ($q.cityWeather.chuva) { ' e chuva.' } else { '.' })
    }
    Say ($lines -join "`n") 420 1
    $q.world.lastMorning = $day
    Save-State
}

function Add-WorldFocus([int]$minutes) {
    $today = [DateTime]::Today.ToString('yyyyMMdd')
    if ($q.world.focusDay -ne $today) {
        $q.world.focusDay = $today
        $q.world.focusMinutes = 0
    }
    $q.world.focusMinutes += $minutes
    $q.world.totalFocusMinutes += $minutes
}

$slimeFormNames = @('Normal','Mago','Fada','Dragão','Unicórnio','Fantasma','Cogumelo')
$slimeFormXP = @(0,20,60,130,250,400,600)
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
        @{label='Cor';key='baseHue';values=@('Verde','Azul','Roxo','Rosa','Amarelo');index=$q.baseHue},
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

function New-WorldGardenArt {
    $scene=[Windows.Controls.Canvas]::new()
    $scene.Width=420; $scene.Height=142; $scene.Background=Brush '#DFD5F0'; $scene.ClipToBounds=$true
    Add-SceneTile $scene 320 14 28 28 '#FFF4C7'
    Add-SceneTile $scene 312 22 44 12 '#FFF4C7'
    foreach ($cloud in @(@(28,31),@(127,22),@(361,53))) {
        Add-SceneTile $scene $cloud[0] $cloud[1] 48 8 '#F6F0FB'
        Add-SceneTile $scene ($cloud[0]+12) ($cloud[1]-6) 19 7 '#F6F0FB'
    }
    Add-SceneTile $scene 0 91 420 51 '#9AC6AD'
    Add-SceneTile $scene 0 109 420 33 '#689F88'
    Add-SceneTile $scene 0 130 420 12 '#528575'
    foreach ($x in 18,59,94,130,271,311,352,394) {
        Add-SceneTile $scene $x (111+$x%13) 4 4 '#CEE7B3'
        Add-SceneTile $scene ($x+4) (115+$x%13) 5 3 '#3F766C'
    }
    Add-SceneTile $scene 164 116 92 15 '#4F7667'
    Add-SceneTile $scene 175 100 70 24 '#834D6B'
    Add-SceneTile $scene 169 95 82 9 '#BC7482'
    Add-SceneTile $scene 177 96 66 3 '#734756'
    $stages=@(for ($stage=0; $stage -lt 4; $stage++) {
        $plant=[Windows.Controls.Canvas]::new()
        $plant.IsHitTestVisible=$false; $plant.Visibility='Collapsed'
        [void]$scene.Children.Add($plant)
        if ($stage -eq 0) {
            Add-SceneTile $plant 206 91 9 5 '#FFDA81'
            Add-SceneTile $plant 210 88 4 4 '#FFF4BC'
        } else {
            $top=@(96,74,49,33)[$stage]
            Add-SceneTile $plant 207 $top 6 (97-$top) '#388372'
            Add-SceneTile $plant 191 ($top+13) 18 7 '#549D78'
            Add-SceneTile $plant 187 ($top+9) 14 6 '#78B88B'
            Add-SceneTile $plant 213 ($top+20) 15 6 '#549D78'
            Add-SceneTile $plant 223 ($top+15) 12 7 '#78B88B'
            if ($stage -ge 2) {
                $petals=if ($stage -eq 2) {'#F5A3B8'} else {'#FFD477'}
                Add-SceneTile $plant 201 ($top-12) 19 27 $petals
                Add-SceneTile $plant 197 ($top-7) 27 17 $petals
                Add-SceneTile $plant 206 ($top-4) 10 10 '#FFF3B8'
            }
            if ($stage -eq 3) {
                Add-SceneTile $plant 185 65 13 11 '#F8A4BB'
                Add-SceneTile $plant 223 53 13 11 '#F8A4BB'
                Add-SceneTile $plant 189 68 5 5 '#FFF3B8'
                Add-SceneTile $plant 227 56 5 5 '#FFF3B8'
            }
        }
        $plant
    })
    $view=[Windows.Controls.Viewbox]::new(); $view.Child=$scene
    $view.MaxHeight=170; $view.HorizontalAlignment='Stretch'
    @{view=$view; stages=$stages}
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
    if ($ui.crops) { Update-SlimeWorkshopPanel $ui }
    Sync-SlimeHomePanel
    Update-SlimeLineageTree $ui
    $today=[DateTime]::Today.ToString('yyyyMMdd')
    $focus=if ($q.world.focusDay -eq $today) { $q.world.focusMinutes } else {0}
    $total=[int]$q.world.totalFocusMinutes
    $stage=if ($total -ge 120) {3} elseif ($total -ge 60) {2} elseif ($total -ge 25) {1} else {0}
    for ($i=0; $i -lt $ui.garden.stages.Count; $i++) { [FX]::Vis($ui.garden.stages[$i], $i -eq $stage) }
    $ui.gardenTitle.Text=@('Semente','Brotando','Em flor','Jardim em plena floração')[$stage]
    $next=@(25,60,120,120)[$stage]
    $ui.gardenText.Text="$focus min de foco hoje · $total min no total"
    $ui.gardenGoal.Text=if ($stage -eq 3) {'O jardim chegou ao último estágio.'} else {"Faltam $($next-$total) min de foco para o próximo estágio."}
    $ui.gardenProgress.Maximum=$next; $ui.gardenProgress.Value=[math]::Min($total,$next)
    $ui.albumTitle.Text="Nível $($q.lvl) · $([int]$q.xp) XP · $($q.world.starsCollected) estrelas"
    $ui.albumRecords.Text="Recordes — Clássico $($q.world.bestStarScore) · Alvos grandes $($q.world.bestLargeStarScore)"
    for ($i=0; $i -lt $slimeFormNames.Count; $i++) {
        $seen=($q.world.formsSeen -band (1 -shl $i)) -ne 0
        $ui.album[$i].image.Opacity=if ($seen) {1} else {.30}
        $ui.album[$i].status.Text=if ($seen) {'Vista'} elseif ($i -lt $q.lvl) {'Disponível'} else {"$($slimeFormXP[$i]) XP"}
    }
    for ($i=0; $i -lt $slimeFruitNames.Count; $i++) {
        $count=$q.fruitMemory[$i]
        $ui.fruits[$i].art.Opacity=if ($count -gt 0) {1} else {.48}
        $ui.fruits[$i].status.Text=if ($count -gt 0) {"Provada × $count"} else {'A provar'}
    }
}

function Open-World {
    if ($q.worldWindow) { [void]$q.worldWindow.Activate(); return }
    $window=[Windows.Window]::new()
    $window.Title='Refúgio'; $window.Width=535; $window.Height=455
    $window.MinWidth=410; $window.MinHeight=330; $window.Background=Brush '#F5F0FA'; $window.WindowStartupLocation='CenterScreen'
    $panel=[Windows.Controls.DockPanel]::new(); $panel.Margin=[Windows.Thickness]::new(16)
    $heading=New-SlimeLabel 'Refúgio' 24 '#312044' $true
    $heading.Margin=[Windows.Thickness]::new(0,0,0,12)
    [Windows.Controls.DockPanel]::SetDock($heading,'Top'); [void]$panel.Children.Add($heading)
    $game=New-SlimeButton 'Colher estrelas'
    $game.HorizontalAlignment='Right'; $game.Margin=[Windows.Thickness]::new(0,10,0,0)
    $game.Add_Click({Open-StarGame})
    [Windows.Controls.DockPanel]::SetDock($game,'Bottom'); [void]$panel.Children.Add($game)
    $tabs=[Windows.Controls.TabControl]::new()
    $ui=@{tabs=$tabs}
    $shelter=New-SlimeRefugePanel $ui
    $garden=[Windows.Controls.StackPanel]::new()
    $ui.garden=New-WorldGardenArt
    $ui.gardenTitle=New-SlimeLabel '' 18 '#533B6F' $true
    $ui.gardenTitle.Margin=[Windows.Thickness]::new(0,9,0,4)
    $ui.gardenText=New-SlimeLabel ''
    $ui.gardenGoal=New-SlimeLabel '' 12 '#60516F'
    $ui.gardenProgress=[Windows.Controls.ProgressBar]::new()
    $ui.gardenProgress.Height=8; $ui.gardenProgress.Margin=[Windows.Thickness]::new(0,9,0,4)
    $ui.gardenProgress.Foreground=Brush '#4E9270'
    foreach ($control in $ui.garden.view,$ui.gardenTitle,$ui.gardenText,$ui.gardenProgress,$ui.gardenGoal) { [void]$garden.Children.Add($control) }
    $album=[Windows.Controls.StackPanel]::new()
    $ui.albumTitle=New-SlimeLabel '' 16 '#533B6F' $true
    $ui.albumRecords=New-SlimeLabel '' 13 '#60516F'
    $ui.albumRecords.Margin=[Windows.Thickness]::new(0,4,0,9)
    [void]$album.Children.Add($ui.albumTitle); [void]$album.Children.Add($ui.albumRecords)
    $forms=[Windows.Controls.WrapPanel]::new()
    $ui.album=@(for ($i=0; $i -lt $slimeFormNames.Count; $i++) {
        $stack=[Windows.Controls.StackPanel]::new()
        $image=New-SlimeSpriteImage $i .84
        $status=New-SlimeLabel '' 12 '#60516F'
        foreach ($control in $image,(New-SlimeLabel $slimeFormNames[$i] 13 '#392856' $true),$status) { [void]$stack.Children.Add($control) }
        $card=New-SlimeCard $stack '#F5ECFA'; $card.Width=101; $card.Padding=[Windows.Thickness]::new(8)
        $card.Margin=[Windows.Thickness]::new(0,0,8,8); [void]$forms.Children.Add($card)
        @{image=$image; status=$status}
    })
    [void]$album.Children.Add($forms)
    $bag=[Windows.Controls.WrapPanel]::new()
    $ui.fruits=@(for ($i=0; $i -lt $slimeFruitNames.Count; $i++) {
        $stack=[Windows.Controls.StackPanel]::new(); $art=New-WorldFruitArt $i
        $status=New-SlimeLabel '' 12 '#60516F'
        foreach ($control in $art,(New-SlimeLabel $slimeFruitNames[$i] 14 '#392856' $true),$status) { [void]$stack.Children.Add($control) }
        $card=New-SlimeCard $stack '#FBF2E7'; $card.Width=104; $card.Padding=[Windows.Thickness]::new(10)
        $card.Margin=[Windows.Thickness]::new(0,0,8,8); [void]$bag.Children.Add($card)
        @{art=$art; status=$status}
    })
    $ui.lineage=[Windows.Controls.StackPanel]::new()
    $sections=@(@('Abrigo',$shelter),@('Jardim',$garden),@('Álbum',$album),@('Mochila',$bag),@('Linhagem',$ui.lineage))
    if ($q.workshop) {
        $q.worldUI=$ui   # a aba já nasce com a cena de agora
        $sections+=,@('Casa',(New-SlimeHomePanel $ui))
        $sections+=,@('Horta',(New-SlimeWorkshopPanel $ui $false))
        $sections+=,@('Laboratório',(New-SlimeWorkshopPanel $ui $true))
    }
    foreach ($section in $sections) {
        $tab=[Windows.Controls.TabItem]::new(); $tab.Header=$section[0]
        if ($section[1] -eq $ui.lineage) { $ui.lineageTab=$tab }
        if ($section[0] -eq 'Horta') { $ui.cropTab=$tab }
        if ($section[0] -eq 'Laboratório') { $ui.labTab=$tab }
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

function Move-StarTarget {
    $ui=$q.starUI
    $width=[math]::Max(1,$ui.field.ActualWidth-$ui.target.Width-24)
    $height=[math]::Max(1,$ui.field.ActualHeight-$ui.target.Height-24)
    $oldX=[Windows.Controls.Canvas]::GetLeft($ui.target); $oldY=[Windows.Controls.Canvas]::GetTop($ui.target)
    $x=12+$rnd.NextDouble()*$width; $y=12+$rnd.NextDouble()*$height
    if ([math]::Abs($x-$oldX) -lt 58 -and [math]::Abs($y-$oldY) -lt 46) {
        $x=12+$width*(1-($oldX-12)/$width); $y=12+$height*(1-($oldY-12)/$height)
        if ([math]::Abs($x-$oldX) -lt 58) { $x=if ($oldX -gt 12+$width/2) {12} else {12+$width} }
    }
    [Windows.Controls.Canvas]::SetLeft($ui.target,([FX]::Clamp($x, 12, 12+$width)))
    [Windows.Controls.Canvas]::SetTop($ui.target,([FX]::Clamp($y, 12, 12+$height)))
}

function Update-StarHUD {
    $ui=$q.starUI
    $record=if ($ui.mode.SelectedIndex -eq 1) {$q.world.bestLargeStarScore} else {$q.world.bestStarScore}
    $ui.score.Text="Estrelas $($ui.points)"
    $ui.record.Text=if ($ui.mode.SelectedIndex -eq 2) {'Sem recorde'} else {"Recorde $record"}
    $ui.clock.Text=if ($ui.mode.SelectedIndex -eq 2) {'Sem tempo'} elseif ($ui.running) {
        "$([math]::Max(0.0,[math]::Ceiling(15-$ui.elapsed.Elapsed.TotalSeconds))) s"
    } else {'15 s'}
}

function Start-StarGame {
    $ui=$q.starUI
    $ui.points=0; $ui.running=$true; $ui.mode.IsEnabled=$false
    $size=if ($ui.mode.SelectedIndex -eq 1) {64} else {42}
    $ui.target.Width=$size; $ui.target.Height=$size; $ui.target.FontSize=$size*.66
    $ui.target.Visibility='Visible'
    $ui.banner.Visibility='Collapsed'; $ui.spark.Visibility='Collapsed'
    $ui.start.Content=if ($ui.mode.SelectedIndex -eq 2) {'Encerrar treino'} else {'Cancelar rodada'}
    $ui.elapsed=[Diagnostics.Stopwatch]::StartNew()
    $ui.caughtAt=-2
    Move-StarTarget; Update-StarHUD
    [void]$ui.target.Focus()
    $ui.timer.Start()
}

function Finish-StarGame([switch]$cancelled) {
    $ui=$q.starUI
    if (-not $ui.running) { return }
    $ui.running=$false
    $ui.timer.Stop(); $ui.elapsed.Stop(); $ui.mode.IsEnabled=$true
    $ui.target.Visibility='Collapsed'; $ui.spark.Visibility='Collapsed'
    $ui.start.Content='Jogar de novo'
    $ui.banner.Visibility='Visible'
    $ui.banner.Text=if ($ui.points -eq 1) {'Você coletou 1 estrela.'} else {"Você coletou $($ui.points) estrelas."}
    if ($cancelled) { $ui.banner.Text='Rodada cancelada.' }
    elseif ($ui.mode.SelectedIndex -ne 2) {
        $key=if ($ui.mode.SelectedIndex -eq 1) {'bestLargeStarScore'} else {'bestStarScore'}
        $before=@{record=$q.world[$key]; total=$q.world.starsCollected; xp=$q.xp; level=$q.lvl}
        $q.world[$key]=[math]::Max($before.record,$ui.points)
        $q.world.starsCollected+=$ui.points
        $q.xp+=$ui.points; $q.lvl=Get-Lvl
        try {
            Save-State
            if ($ui.points -gt $before.record) { $ui.banner.Text+=" Novo recorde!" }
        } catch {
            $q.world[$key]=$before.record; $q.world.starsCollected=$before.total; $q.xp=$before.xp; $q.lvl=$before.level
            $ui.banner.Text+=' A pontuação não pôde ser salva.'
        }
    }
    Update-StarHUD; Refresh-World
    [void]$ui.start.Focus()
}

function Catch-Star {
    $ui=$q.starUI
    if (-not $ui.running) { return }
    if ($ui.mode.SelectedIndex -ne 2 -and $ui.elapsed.Elapsed.TotalSeconds -ge 15) { Finish-StarGame; return }
    $ui.points++
    $ui.caughtAt=$ui.elapsed.Elapsed.TotalSeconds
    $ui.sparkX=[Windows.Controls.Canvas]::GetLeft($ui.target)+$ui.target.Width/2
    $ui.sparkY=[Windows.Controls.Canvas]::GetTop($ui.target)+$ui.target.Height/2
    [Windows.Controls.Canvas]::SetLeft($ui.spark,$ui.sparkX-8)
    [Windows.Controls.Canvas]::SetTop($ui.spark,$ui.sparkY-12)
    $ui.spark.Opacity=1; $ui.spark.Visibility='Visible'
    Move-StarTarget; Update-StarHUD
}

function Tick-StarGame {
    $ui=$q.starUI
    if (-not $ui.running) { return }
    $elapsed=$ui.elapsed.Elapsed.TotalSeconds
    if ($ui.mode.SelectedIndex -ne 2 -and $elapsed -ge 15) { Finish-StarGame; return }
    Update-StarHUD
    if ($ui.spark.Visibility -eq 'Visible') {
        $age=$elapsed-$ui.caughtAt
        if ($age -ge .42) { $ui.spark.Visibility='Collapsed' }
        elseif (-not $q.reducedMotion) {
            $ui.spark.Opacity=1-$age/.42
            [Windows.Controls.Canvas]::SetTop($ui.spark,$ui.sparkY-12-37*$age)
        }
    }
}

function Open-StarGame {
    if ($q.starWindow) { [void]$q.starWindow.Activate(); return }
    $window=[Windows.Window]::new()
    $window.Title='Colher estrelas'; $window.Width=536; $window.Height=440
    $window.MinWidth=392; $window.MinHeight=360; $window.WindowStartupLocation='CenterScreen'
    $window.Background=Brush '#F1ECFA'
    $panel=[Windows.Controls.DockPanel]::new(); $panel.Margin=[Windows.Thickness]::new(16)
    $ui=@{running=$false; points=0}
    $header=[Windows.Controls.StackPanel]::new()
    $heading=New-SlimeLabel 'Colher estrelas' 23 '#312044' $true
    [void]$header.Children.Add($heading)
    $hud=[Windows.Controls.Primitives.UniformGrid]::new(); $hud.Columns=3
    $hud.Margin=[Windows.Thickness]::new(0,8,0,8)
    foreach ($key in 'score','clock','record') {
        $ui[$key]=New-SlimeLabel '' 14 '#392856' $true
        $ui[$key].HorizontalAlignment='Center'
        $chip=New-SlimeCard $ui[$key] '#FFFFFF'; $chip.Padding=[Windows.Thickness]::new(6)
        $chip.Margin=[Windows.Thickness]::new(2,0,2,0); [void]$hud.Children.Add($chip)
    }
    [void]$header.Children.Add($hud)
    [Windows.Controls.DockPanel]::SetDock($header,'Top'); [void]$panel.Children.Add($header)
    $controls=[Windows.Controls.DockPanel]::new(); $controls.Margin=[Windows.Thickness]::new(0,10,0,0)
    $ui.start=New-SlimeButton 'Começar'
    $ui.start.Margin=[Windows.Thickness]::new(8,0,0,0)
    $ui.start.Add_Click({
        if ($q.starUI.running) {
            if ($q.starUI.mode.SelectedIndex -eq 2) { Finish-StarGame }
            else { Finish-StarGame -cancelled }
        } else { Start-StarGame }
    })
    [Windows.Controls.DockPanel]::SetDock($ui.start,'Right'); [void]$controls.Children.Add($ui.start)
    $ui.mode=[Windows.Controls.ComboBox]::new(); $ui.mode.FontSize=14
    [Windows.Automation.AutomationProperties]::SetName($ui.mode,'Modo de jogo')
    foreach ($name in 'Clássico · 15 segundos','Alvos grandes · 15 segundos','Treino sem cronômetro') { [void]$ui.mode.Items.Add($name) }
    $ui.mode.SelectedIndex=0
    $ui.mode.Add_SelectionChanged({ $q.starUI.points=0; Update-StarHUD })
    [void]$controls.Children.Add($ui.mode)
    [Windows.Controls.DockPanel]::SetDock($controls,'Bottom'); [void]$panel.Children.Add($controls)
    $sky=[Windows.Controls.Grid]::new(); $sky.ClipToBounds=$true
    $sky.Background=Brush '#201A39'
    $ui.field=[Windows.Controls.Canvas]::new()
    foreach ($point in @(@(3,26),@(82,140),@(133,31),@(211,70),@(262,161),@(330,44),@(366,134),@(415,91),@(466,33),@(496,165))) {
        Add-SceneTile $ui.field $point[0] $point[1] 3 3 '#78639F'
        Add-SceneTile $ui.field ($point[0]+5) ($point[1]+8) 2 2 '#A18AC2'
    }
    $ui.target=[Windows.Controls.Button]::new(); $ui.target.Content='★'
    $ui.target.FontFamily=[Windows.Media.FontFamily]::new('Segoe UI Symbol')
    $ui.target.Background=Brush '#FFDF85'; $ui.target.Foreground=Brush '#3B2441'
    $ui.target.BorderBrush=Brush '#FFF0BB'; $ui.target.BorderThickness=[Windows.Thickness]::new(2)
    $ui.target.HorizontalContentAlignment='Center'; $ui.target.VerticalContentAlignment='Center'
    $ui.target.Template=[Windows.Markup.XamlReader]::Parse(@"
<ControlTemplate xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
 xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" TargetType="Button">
 <Border x:Name="Frame" CornerRadius="12" Background="{TemplateBinding Background}"
         BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}">
  <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
 </Border>
 <ControlTemplate.Triggers>
  <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Frame" Property="Background" Value="#FFF1B6"/></Trigger>
  <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Frame" Property="BorderBrush" Value="#C95273"/></Trigger>
  <Trigger Property="IsPressed" Value="True"><Setter TargetName="Frame" Property="Background" Value="#F4AC73"/></Trigger>
 </ControlTemplate.Triggers>
</ControlTemplate>
"@)
    [Windows.Automation.AutomationProperties]::SetName($ui.target,'Colher estrela')
    $ui.target.Visibility='Collapsed'; $ui.target.Add_Click({Catch-Star})
    [void]$ui.field.Children.Add($ui.target)
    $ui.spark=New-SlimeLabel '+1' 17 '#FFE894' $true
    $ui.spark.IsHitTestVisible=$false; $ui.spark.Visibility='Collapsed'; [void]$ui.field.Children.Add($ui.spark)
    $ui.field.Add_SizeChanged({ if ($q.starUI -and $q.starUI.running) { Move-StarTarget } })
    [void]$sky.Children.Add($ui.field)
    $ui.banner=New-SlimeLabel 'Clique nas estrelas ou use a tecla Espaço.' 17 '#F5ECFF' $true
    $ui.banner.TextAlignment='Center'; $ui.banner.VerticalAlignment='Center'; $ui.banner.Margin=[Windows.Thickness]::new(22)
    $ui.banner.IsHitTestVisible=$false; [void]$sky.Children.Add($ui.banner)
    [void]$panel.Children.Add($sky)
    $ui.timer=[Windows.Threading.DispatcherTimer]::new()
    $ui.timer.Interval=[TimeSpan]::FromMilliseconds(75); $ui.timer.Add_Tick({ Tick-StarGame })
    $window.Add_Closed({ $q.starUI.timer.Stop(); $q.starWindow=$null; $q.starUI=$null })
    $window.Content=$panel; $q.starWindow=$window; $q.starUI=$ui
    Update-StarHUD; $window.Show()
}
