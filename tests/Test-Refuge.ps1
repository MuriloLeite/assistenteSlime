param([string]$Preview='')
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path "$root\slime-refuge.cs")) { $root=$PSScriptRoot }
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.Xaml
$files=@('slime-refuge.cs','slime-routine.cs','slime-goals.cs','slime-stories.cs','slime-mind.cs','slime-core.cs','slime-quarto.cs') | ForEach-Object { Join-Path $root $_ }
Add-Type -Path $files -ReferencedAssemblies PresentationFramework,PresentationCore,WindowsBase,System.Xaml
. "$root\slime-world.ps1"
. "$root\slime-play.ps1"
function Brush($hex) { [Windows.Media.BrushConverter]::new().ConvertFromString($hex) }
function Check($title,$ok) { if (-not $ok) { throw $title }; "  ok   $title" }
$epoch=[datetime]::new(2026,1,1,1,0,0,[DateTimeKind]::Utc)
$world=Restore-SlimeWorld '{"totalFocusMinutes":87,"starsCollected":13,"formsSeen":7}'
$habitat=[SlimeRefuge]::Load($world.refuge,$epoch)
Check 'migração do jardim e do álbum' ($world.totalFocusMinutes -eq 87 -and $world.starsCollected -eq 13 -and $world.formsSeen -eq 7 -and $habitat.Episodes -eq 0)
$habitat.MovePillow(2)
$habitat.ToggleLight(1)
$habitat.Refill()
$world.refuge=$habitat.Save()
$world=Restore-SlimeWorld (ConvertTo-Json $world -Depth 4 -Compress)
$copy=[SlimeRefuge]::Load($world.refuge,$epoch.AddHours(12))
Check 'água evapora, broto cresce e objetos permanecem' ($copy.Water -lt 1 -and $copy.Growth -gt 0 -and $copy.Pillow -eq 2 -and $copy.Lamp -eq 1)
$previous=$copy.Save()
$copy.Advance($epoch.AddHours(-1))
Check 'hora anterior não duplica evolução' ($previous -ceq $copy.Save())
Check 'estado danificado do abrigo' ([SlimeRefuge]::Load('1|inválido',$epoch).Episodes -eq 0)
$mind=[SlimeMind]::new(42)
$habitat=[SlimeRefuge]::new($epoch)
$habitat.Begin(0,.8); $habitat.Tick(10)
Check 'interrupção curta não ensina' (-not $habitat.Finish(.79))
$habitat.Begin(1,.8); $habitat.Tick(3600)
Check 'suspensão não ensina' (-not $habitat.Finish(.2))
function Sleep-Once([datetime]$day) {
    $habitat.Advance($day)
    $site=$habitat.Choose()
    $mind.S=.85
    $habitat.Begin($site,$mind.S)
    foreach ($minute in 1..10) {
        $habitat.Tick(60)
        $mind.Step(60,1,$true,$true,0,$habitat.RecoveryRate)
    }
    if (-not $habitat.Finish($mind.S)) { throw 'Resultado ausente' }
    $site
}
$first=@(foreach ($i in 0..11) { Sleep-Once $epoch.AddDays($i) })
Check 'explora os três cantos e aprende a preferência' (($first[0..2] -join ',') -eq '0,1,2' -and $habitat.Choose() -eq 0)
$habitat.ToggleLight(0)
$second=@(foreach ($i in 12..23) { Sleep-Once $epoch.AddDays($i) })
Check 'luz no canto favorito altera a escolha' ($second[0] -eq 0 -and $second[1] -eq 1 -and $habitat.Choose() -eq 1)
$copy=[SlimeRefuge]::Load($habitat.Save(),$epoch.AddDays(23))
Check 'aprendizado e escolha sobrevivem ao reinício' ($copy.Episodes -eq 24 -and $copy.Choose() -eq $habitat.Choose() -and $copy.Save() -ceq $habitat.Save())
"Antes $($first -join ',') | Depois $($second -join ',')"
$q=@{world=$world;refuge=$copy;x=550;fixed=$false;reducedMotion=$false;quiet=$false}
$sw=1100; $S=2; $minX=40; $maxX=1060
Check 'escolha integrada ao ninho' ((Get-SlimeSleepSpot) -eq 550 -and $q.nestSite -eq 1)
$q.x=75
Check 'a mesma escolha leva ao mesmo canto' ((Get-SlimeSleepSpot) -eq 550)
$q.x=550
$q.fixed=$true
Check 'posição fixa preservada' ((Get-SlimeSleepSpot) -eq 550 -and $q.nestSite -eq -1)
$q.fixed=$false; $q.reducedMotion=$true
Check 'movimento reduzido preservado' ((Get-SlimeSleepSpot) -eq 550 -and $q.nestSite -eq -1)
$ui=@{}
$panel=New-SlimeRefugePanel $ui
Update-SlimeRefugePanel $ui
Check 'painel mostra os três cantos e experiência' ($ui.sites.Count -eq 3 -and $ui.sites[1].info.Text -match 'Descansos' -and -not $ui.sites[0].lamp -and -not $ui.sites[0].pillow)
Check 'painel mostra contagem de lembranças' ($ui.memories.Content -match '24$')
$change=$copy.LastChange()
Check 'mudança baseada nos episódios 13 e 14' ($change -match '#14' -and $change -match '#13' -and $change -match 'Alcova' -and $change -match 'luz acesa' -and $change -match 'Jardim')
Check 'não confunde reavaliação com preferência' ($copy.MemoryText(8) -match 'comparar de novo' -and $copy.MemoryText(23) -match 'primeira vez')
Check 'mostra previsão e resultado separados' ($copy.MemoryText(11) -match 'esperava' -and $copy.MemoryText(11) -match 'recuperação' -and $copy.MemoryText(11) -match '00:10:00')
$textBefore=$copy.MemoryText(11)
$copy.ToggleLight(0)
$copy.MovePillow(2)
Check 'mudanças posteriores não alteram o episódio' ($copy.MemoryText(11) -ceq $textBefore)
$copy.ToggleLight(0)
$copy.MovePillow(0)
$old=$habitat.Save().Split('|')[0..16]
$old[0]='1'
$legacy=[SlimeRefuge]::Load(($old -join '|'),$epoch.AddDays(23))
Check 'versão anterior sem lembranças inventadas' ($legacy.MemoryCount -eq 0 -and $legacy.Episodes -eq 24 -and $legacy.Choose() -eq 1 -and $legacy.LastChoice -match 'detalhes')
$broken=$copy.Save().Split('|')
$broken[29]='inválido'
$damaged=[SlimeRefuge]::Load(($broken -join '|'),$epoch.AddDays(23))
Check 'isola um episódio corrompido sem perder as estimativas' ($damaged.MemoryCount -eq 23 -and $damaged.Expected(1) -eq $copy.Expected(1) -and $damaged.LastChange() -notmatch '#13')
$reloaded=[SlimeRefuge]::Load($damaged.Save(),$epoch.AddDays(23))
Check 'preserva ambos os lados da lacuna ao salvar novamente' ($reloaded.MemoryCount -eq 23 -and $reloaded.MemoryTitle(22) -match '^#1 ' -and $reloaded.MemoryTitle(0) -match '^#24 ')
$broken[-1]='inválido'
$missing=[SlimeRefuge]::Load(($broken -join '|'),$epoch.AddDays(23))
Check 'não substitui o último descanso perdido por outro' ($missing.LastChoice -match 'detalhes' -and $missing.Recall($copy.LastSite) -match 'detalhes')
$tiny=[SlimeRefuge]::new($epoch)
$tiny.Begin($tiny.Choose(),.85)
$tiny.Tick(10)
Check 'sono em curso não entra na biografia' ([SlimeRefuge]::Load($tiny.Save(),$epoch).MemoryCount -eq 0)
$tiny.MovePillow(1); $tiny.ToggleLight(0)
$tiny.Tick(50)
Check 'lembra a condição inicial e a mudança durante o sono' ($tiny.Finish(.81) -and $tiny.MemoryText(0) -match 'luz apagada, com almofada' -and $tiny.MemoryText(0) -match 'mudou durante')
Check 'um sono não produz duas lembranças' (-not $tiny.Finish(.8) -and $tiny.MemoryCount -eq 1)
Check 'canto desconhecido e mudança sem evidência' ($tiny.Recall(2) -match 'Ainda não dormi' -and $tiny.LastChange() -notmatch '#')
$habitat=[SlimeRefuge]::Load($copy.Save(),$epoch.AddDays(23))
foreach ($i in 24..54) { [void](Sleep-Once $epoch.AddDays($i)) }
$long=[SlimeRefuge]::Load($habitat.Save(),$epoch.AddDays(54))
Check 'janela limitada preserva as estatísticas antigas' ($long.MemoryCount -eq 24 -and $long.Episodes -eq 55 -and $long.MemoryTitle(0) -match '^#55 ' -and $long.MemoryTitle(23) -match '^#32 ')
$definition=[Management.Automation.Language.Parser]::ParseFile("$root\slime-mind.ps1",[ref]$null,[ref]$null)
foreach ($fn in $definition.FindAll({param($node) $node -is [Management.Automation.Language.FunctionDefinitionAst] -and
        $node.Name -in 'Show-SlimeRefugeMemories','Reset-SlimeSleepMemory','Get-SlimeWhy','Invoke-SlimeMindCommand','Show-SlimeGoals','Set-SlimeGoalsEnabled'},$true)) {
    . ([scriptblock]::Create($fn.Extent.Text))
}
function Send-SlimeEvent {}
function Say($text) { $script:answer=$text }
function Open-SlimeText($title,$content) { $script:shown=$content }
function Save-State { $script:persisted=$q.refuge.Save(); $q.world.goals=$q.refuge.Goals.Save() }
Check 'pergunta depois de reiniciar' ((Invoke-SlimeMindCommand 'Por que você dormiu no Jardim?') -and $answer -match 'Jardim')
Check 'pergunta sem citar local' ((Invoke-SlimeMindCommand 'Por que dormiu?') -and $answer -ceq $copy.LastChoice)
Check 'mudança de preferência com evidência' ((Invoke-SlimeMindCommand 'Por que mudou de canto?') -and $answer -ceq $change)
Check 'abre lembranças por comando' ((Invoke-SlimeMindCommand 'lembranças do refúgio') -and $shown.IndexOf('#24 ') -lt $shown.IndexOf('#23 ') -and $shown.Contains('#1 '))
Check 'consulta tradição por comando' ((Invoke-SlimeMindCommand 'tradições') -and $shown -ceq $q.refuge.Tradition)
$script:shown=''
$ui.memories.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
Check 'abre lembranças pelo botão' ($shown -match 'Pressão de sono')
$q.st='nest'; $q.nestSite=$copy.Choose()
Check 'por que explica a decisão atual' ((Get-SlimeWhy) -ceq $copy.Reason)
Check 'apagar exige confirmação' ((Invoke-SlimeMindCommand 'esquecer sono') -and $copy.MemoryCount -eq 24)
$q.refuge=$tiny
Check 'esquecer preserva objetos e apaga aprendizado no disco' ((Invoke-SlimeMindCommand 'esquecer sono sim') -and $tiny.Pillow -eq 1 -and $tiny.Lamp -eq 0 -and $tiny.Episodes -eq 0 -and [SlimeRefuge]::Load($persisted,$epoch).MemoryCount -eq 0)
$q.refuge=$copy
"Relato de teste: $change"
if ($Preview) {
    $previewRoot=[Windows.Controls.Grid]::new()
    $previewRoot.Background=Brush '#F5F0FA'
    [void]$previewRoot.Children.Add($panel)
    $panel.Margin=[Windows.Thickness]::new(16)
    $previewRoot.Measure([Windows.Size]::new(510,355))
    $previewRoot.Arrange([Windows.Rect]::new(0,0,510,355))
    $previewRoot.UpdateLayout()
    $bitmap=[Windows.Media.Imaging.RenderTargetBitmap]::new(510,355,96,96,[Windows.Media.PixelFormats]::Pbgra32)
    $bitmap.Render($previewRoot)
    $encoder=[Windows.Media.Imaging.PngBitmapEncoder]::new()
    $encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($bitmap))
    $stream=[IO.File]::Create($Preview)
    try { $encoder.Save($stream) } finally { $stream.Dispose() }
}
$family=[SlimeRefuge]::new($epoch)
function Family-Rest($house,[int]$site,[int]$seconds=60) {
    $house.Begin($site,.8)
    $house.Tick($seconds)
    $house.TickTwin($seconds,$true)
    [void]$house.Finish(.8*[math]::Exp(-$seconds*$house.RecoveryRate/1500))
}
foreach ($i in 1..4) { Family-Rest $family $family.Choose() }
Check 'duas boas noites ainda não formam tradição' ($family.TraditionSite -eq -1)
Family-Rest $family $family.Choose()
Check 'três resultados medidos, com comparação entre cantos' ($family.TraditionSite -eq 0 -and $family.Tradition -match '#1 e #5')
$oldHouse=($family.Save() -split '~')[0]
$migration=[SlimeRefuge]::Load($oldHouse,$epoch)
$migration.SplitFamily(1)
Check 'divisão usa os episódios da versão anterior' ($migration.InheritedSite -eq 0 -and $migration.Confirmations -eq 0)
$weak=[SlimeRefuge]::Load($migration.Save(),$epoch)
foreach ($i in 1..5) {
    $weak.Begin(1,.8)
    $weak.Tick(60)
    $weak.TickTwin(30,$true)
    $weak.ToggleLight(0)
    $weak.TickTwin(30,$true)
    $weak.ToggleLight(0)
    [void]$weak.Finish(.76)
    if ($i -lt 5 -and $weak.InheritedSite -ne 0) { throw 'Abandono prematuro com resultado limítrofe' }
}
Check 'cinco cochilos de baixo retorno encerram o costume' ($weak.InheritedSite -eq -1)
$family.SplitFamily(1)
Family-Rest $family 1 10
Check 'interrupção não confirma a herança' ($family.SharedTests -eq 0)
$family.Begin(1,.8); $family.Tick(60); $family.TickTwin(35,$true); $family.TickTwin(20,$false)
[void]$family.Finish(.76)
Check 'interromper o gêmeo cancela a observação' ($family.SharedTests -eq 0)
Check 'herança isolada não é tradição compartilhada' ($family.SharedTraditionSite -eq -1)
$pair=[SlimeRefuge]::Load($oldHouse,$epoch)
$pair.SplitFamily(1)
foreach ($i in 1..2) {
    $site=$pair.Choose()
    $pair.Begin($site,.8)
    Check 'escolha independente do gêmeo' ($pair.ChooseTwinBed() -eq $site)
    $pair.Tick(60); $pair.TickTwin(60,$true)
    [void]$pair.Finish(.8*[math]::Exp(-60*$pair.RecoveryRate/1500))
    $pair=[SlimeRefuge]::Load($pair.Save(),$epoch)
    Check 'só duas escolhas independentes confirmam' ($pair.TwinVisits($site) -eq $i -and $pair.SharedTraditionSite -eq $(if ($i -eq 1) {-1} else {$site}))
}
$pair.JoinFamily()
Check 'fusão preserva a evidência sem somar visitas' ($pair.SharedTraditionSite -eq $site -and $pair.Episodes -eq 7)
$pair.SplitFamily(2)
Check 'nova dupla não herda a concordância' ($pair.SharedTraditionSite -eq -1 -and $pair.TwinVisits($site) -eq 0)
foreach ($gen in 1..20) {
    $family.SplitFamily($gen)
    $family=[SlimeRefuge]::Load($family.Save(),$epoch)
    $family.SplitFamily($gen)
    if ($family.InheritedSite -ne 0) { throw "Herança ausente na geração $gen" }
    Family-Rest $family 1
    if ($family.ConfirmedByTwin -ne 0) { throw 'Gêmeo ainda não comprovou o próprio costume' }
    $family.JoinFamily()
    if ($family.ConfirmedByTwin -ne -1) { throw 'Fala pessoal sobreviveu à fusão' }
    $family=[SlimeRefuge]::Load($family.Save(),$epoch)
    if ($family.Confirmations -ne $gen -or $family.InheritedSite -ne -1) { throw "Falha na fusão $gen" }
}
Check '20 gerações com divisão, teste, fusão e recarga' ($family.Confirmations -eq 20 -and $family.Tradition -match '20 de 20' -and $family.Tradition -match 'geração 0')
$family.SplitFamily(21)
$family.ToggleLight(0)
Family-Rest $family 1
Check 'gêmeo abandona o costume desfavorável na primeira oportunidade' ($family.InheritedSite -eq -1 -and $family.Tradition -match 'Deixei')
$experiment=[SlimeRefuge]::Load($family.Save(),$epoch)
foreach ($i in 1..3) {
    $experiment.Begin(0,.8)
    if ($experiment.TwinBed -ne 1) { throw 'Gêmeo não variou o canto' }
    $experiment.Tick(60); $experiment.TickTwin(60,$true)
    [void]$experiment.Finish(.8*[math]::Exp(-60*$experiment.RecoveryRate/1500))
    $experiment=[SlimeRefuge]::Load($experiment.Save(),$epoch)
}
Check 'variação pertence ao filho até a fusão' ($experiment.TraditionSite -eq -1 -and $experiment.Confirmations -eq 3)
$experiment.JoinFamily()
$experiment=[SlimeRefuge]::Load($experiment.Save(),$epoch)
Check 'fusão conserva a descoberta do filho e a origem anterior' ($experiment.TraditionSite -eq 1 -and $experiment.Tradition -match 'Jardim na geração 21' -and $experiment.Tradition -match 'Alcova')
Check 'fusão respeita reavaliação periódica' ($experiment.Choose() -eq 2)
Family-Rest $experiment 2
Check 'escolha usa o resultado após reavaliar' ($experiment.Choose() -eq 1)
$experiment.SplitFamily(22)
Check 'nova geração herda a variação comprovada' ($experiment.InheritedSite -eq 1)
$family.JoinFamily()
$family=[SlimeRefuge]::Load($family.Save(),$epoch)
$family.SplitFamily(22)
Check 'evidência vencida não ressuscita ao dividir' ($family.TraditionSite -eq -1)
$family.JoinFamily()
foreach ($i in 1..5) { Family-Rest $family $family.Choose() }
Check 'família adota um canto melhor com novas experiências' ($family.TraditionSite -eq 1)
$family.ForgetSleep()
Check 'esquecer remove a tradição e sua origem' ($family.TraditionSite -eq -1 -and $family.Tradition -notmatch '#')
$bad=[SlimeRefuge]::Load(($oldHouse+'~0~1~0~-1~lixo'),$epoch)
Check 'herança corrompida isolada das lembranças' ($bad.MemoryCount -eq 5 -and $bad.TraditionSite -eq -1)

# Corpo, exploração e alimentação. O mesmo esforço pode ter resultados diferentes.
$shelter=[SlimeRefuge]::new($epoch)
$day=[SlimeRoutine]::new($shelter)
$body=[SlimeMind]::new(81)
$body.S=.1; $body.X[0]=.10; $body.X[1]=.10; $body.X[4]=.80
$oldPosition=$body.Pos
$target=$day.Plan($body,500,0,1000)
Check 'planejar não dá crédito pela descoberta' ($day.Trips -eq 0 -and $body.Pos -eq $oldPosition -and $body.X[4] -eq .8)
$activityBefore=$body.Energy
[void]$day.Land($body,430,10,10,1000)
$day.Cancel()
Check 'trajeto interrompido cobra o trecho percorrido sem inventar chegada' ($body.Energy -lt $activityBefore -and $day.Trips -eq 0 -and $body.X[4] -eq .8 -and $day.Hunger(30) -gt 10 -and $day.Site -eq -1)
Check 'aterrissagem duplicada é ignorada' (-not $day.Land($body,140,10,10,1000) -and $day.Trips -eq 0)
function Visit-Corner($routine,[double]$from) {
    $body.X[0]=.1; $body.X[1]=.12; $body.X[4]=.9
    $choice=$routine.Plan($body,$from,0,1000)
    $to=$routine.Destination
    if (-not $routine.Land($body,$to,10,10,1000)) { throw "Não chegou ao canto $choice" }
    if ($body.Pos -ne [math]::Floor(16*$to/1000) -or $body.X[4] -ge .9) { throw 'Chegada sem efeito' }
    $choice
}
$visited=@(foreach ($i in 1..3) { Visit-Corner $day 310 })
Check 'conhece os três cantos antes de preferir um deles' (($visited | Sort-Object -Unique).Count -eq 3 -and $day.Trips -eq 3)
$fresh=[SlimeRoutine]::new($shelter)
$shelter.ToggleLight(0)
[void](Visit-Corner $fresh 310)
Check 'mais luz na mesma rota aumenta descoberta' ($fresh.Discovery(0) -gt $day.Discovery(0))
$shelter.ToggleLight(0)
$body.X[4]=.9
$best=$day.Plan($body,310,0,1000)
Check 'benefício aprendido supera a primeira escolha' ($best -eq 1)
$day.Cancel()
$body.X[1]=.76
Check 'pouca disposição limita o trajeto' ($day.Plan($body,600,0,1000) -eq 1 -and $day.Hops -eq 2)
$day.Cancel()
$body.X[1]=.9
Check 'exaustão adia a saída' ($day.Plan($body,600,0,1000) -eq -1)
$body.X[1]=.1; $body.X[0]=.73
Check 'fome também reduz o esforço' ($day.Plan($body,600,0,1000) -eq 1 -and $day.Hops -eq 2)
$day.Cancel()
$body.Focus=$true
Check 'foco veta o trajeto' ($day.Plan($body,310,0,1000) -eq -1)
$body.Focus=$false
$body.X[0]=.12
$body.X[4]=.8
$visitsBefore=$day.Visits(2)
foreach ($i in 1..15) { [void](Visit-Corner $day 310) }
Check 'volta a examinar cantos antigos' ($day.Visits(2) -gt $visitsBefore)
$snapshot=$day.Save()
$day=[SlimeRoutine]::Load($shelter,$snapshot)
Check 'custo e curiosidade sobrevivem à recarga' ($snapshot -ceq $day.Save() -and $day.Exertion -gt 0 -and $day.Discovery(1) -gt 0)
$body.S=.5; [void]$day.Eat($body,0,80,$true,.15,0)
Check 'o que a comida faz no sono entra na refeição que ele mede' ([math]::Abs($body.S-.65) -lt .001 -and [math]::Abs($body.X[2]-.65) -lt .001)
$body.X[1]=.60
$half=$day.Eat($body,0,80,$true)
Check 'fruta dividida não vira observação de porção inteira' ($half -gt 40 -and $day.Meals -eq 0 -and $day.Exertion -eq 0)
foreach ($i in 1..8) {
    $body.X[1]=.6
    $fruit=$day.ChooseFood(.6)
    $after=$day.Eat($body,$fruit,80,$false)
    if ($after -ge $half -or [math]::Abs($body.X[0]*100-$after) -gt .001 -or $body.X[1] -ge .6) { throw 'Refeição não altera a mente' }
}
Check 'duas medições de cada fruta' ($day.Meals -eq 8 -and @(0..3 | Where-Object {$day.Tastes($_) -eq 2}).Count -eq 4)
Check 'com a mesma fome, muda a escolha conforme o cansaço' ($day.ChooseFood(.05) -eq 0 -and $day.ChooseFood(.8) -eq 2)
$foodHistory=$day.Save()
$restored=[SlimeRoutine]::Load($shelter,$foodHistory)
Check 'preferência recarregada vem do resultado' ($restored.Favorite(.8) -eq 2 -and $restored.Save() -ceq $foodHistory)
$rows=$foodHistory.Split('|')
$rows[6]='1,4,NaN,0'
$damaged=[SlimeRoutine]::Load($shelter,($rows -join '|'))
Check 'erro em refeição preserva as visitas' ($damaged.Trips -eq $day.Trips -and $damaged.Meals -eq 0)
Check 'versão antiga abre sem inventar evidências' ([SlimeRoutine]::Load($shelter,'').Favorite(.8) -eq -1)
$q.routine=$day
Check 'painel de rotina explica a aprendizagem' ((Invoke-SlimeMindCommand 'rotina do Refúgio') -and $shown -match 'EXPLORAÇÃO' -and $shown -match 'ALIMENTAÇÃO' -and $shown -match 'uva')
Check 'decisão de alimentação consultável' ((Invoke-SlimeMindCommand 'por que essa fruta?') -and $answer -match 'uva')
$day.Forget()
Check 'esquecimento limpa todas as comparações' ($day.Trips -eq 0 -and $day.Meals -eq 0 -and $day.Favorite(.4) -eq -1)

# Investigações locais. O resultado só chega pelo fim real de cada atividade.
$sleep=[SlimeGoals+Need]::Sleep
$hunger=[SlimeGoals+Need]::Hunger
$effort=[SlimeGoals+Need]::Effort
$fatigue=[SlimeGoals+Need]::Fatigue
$curiosity=[SlimeGoals+Need]::Curiosity
function Goal-Rest($house,[double]$rate) {
    $site=$house.Choose()
    $house.Begin($site,.8); $house.Tick(60)
    if (-not $house.Finish(.8*[math]::Exp(-60*$rate/1500))) { throw 'Descanso artificial inválido' }
    $site
}
$house=[SlimeRefuge]::new($epoch)
$goals=$house.Goals
foreach ($i in 1..8) { [void](Goal-Rest $house .63) }
Check 'sem permissão não coleta evidências de projetos' ($goals.Evidence($sleep) -eq 0)
$goals.Enabled=$true
foreach ($i in 1..2) { [void](Goal-Rest $house .63) }
Check 'uma ou duas divergências não iniciam experiência' ($goals.Evidence($sleep) -eq 2 -and -not $goals.Testing($sleep))
[void](Goal-Rest $house 1.28)
Check 'um resultado normal interrompe o padrão' ($goals.Evidence($sleep) -eq 0)
foreach ($i in 1..3) { [void](Goal-Rest $house .64) }
Check 'três descansos fracos geram pergunta e alternativa' ($goals.Testing($sleep) -and $goals.Attempts($sleep) -eq 0 -and $goals.Report() -match 'R1' -and $goals.Why -match '0[.,]64')
$target=$house.Choose()
$house.Begin($target,.8); $house.Tick(4)
[void]$house.Finish(.79)
Check 'planejar e despertar cedo não consomem testes' ($goals.Attempts($sleep) -eq 0 -and $house.Choose() -eq $target)
[void](Goal-Rest $house 1.35)
Check 'uma melhora pede confirmação' ($goals.Attempts($sleep) -eq 1 -and $goals.Preference($sleep) -eq -1)
$savedGoals=$goals.Save()
$house=[SlimeRefuge]::Load($house.Save(),$epoch)
$goals=$house.Goals
$goals.Load($savedGoals)
Check 'recarga mantém a pesquisa, autorização continua sendo da sessão' ($goals.Attempts($sleep) -eq 1 -and -not $goals.Enabled -and $goals.Suggest($sleep) -eq -1)
$goals.Enabled=$true
Check 'confirmação usa o candidato de antes de reabrir' ((Goal-Rest $house 1.32) -eq $target -and $goals.Preference($sleep) -eq $target)
$credit=$goals.ConfirmationCredit($sleep)
Check 'três passos dividem uma única melhora' ($credit.Count -eq 3 -and [math]::Abs(($credit | Measure-Object -Sum).Sum-.68) -lt 1e-8 -and $goals.ConfirmationCredit($hunger).Count -eq 0)
Check 'preferência após confirmação' ($house.Choose() -eq $target)
Check 'conclusão explica a nova escolha' ($goals.Report() -match '1[.,]35' -and $goals.Report() -match '1[.,]32' -and $house.Reason -match 'confirmei')
Check 'revisita atrasada volta depois do primeiro uso' ((Goal-Rest $house 1.3) -eq $target -and $house.Choose() -ne $target)
Check 'reversão tira a preferência adicional' ($goals.Change(1,'desfazer') -and $goals.Suggest($sleep) -eq -1)
$studyHome=[SlimeRefuge]::new($epoch)
$studyHome.Goals.Enabled=$true
foreach ($i in 1..6) { [void](Goal-Rest $studyHome .6) }
Check 'abre investigação por três resultados no mesmo canto' ($studyHome.Goals.Testing($sleep))
foreach ($i in 1..4) { [void](Goal-Rest $studyHome .55) }
Check 'quatro avaliações insuficientes encerram sem preferência' ($studyHome.Goals.Attempts($sleep) -eq 4 -and $studyHome.Goals.Status($sleep) -eq 'Unclear' -and $studyHome.Goals.Suggest($sleep) -lt 0)
$kitchen=[SlimeRefuge]::new($epoch)
$food=[SlimeRoutine]::new($kitchen)
$kitchen.Goals.Enabled=$true
foreach ($i in 1..3) { $body.X[1]=.1; [void]$food.Eat($body,2,70,$false) }
Check 'fome abre teste com fruta diferente' ($kitchen.Goals.Testing($hunger) -and $food.ChooseFood(.1) -eq 0 -and $food.FoodReason -match 'maçã')
[void]$food.Eat($body,0,70,$true)
Check 'refeição compartilhada não confirma a hipótese' ($kitchen.Goals.Attempts($hunger) -eq 0)
foreach ($i in 1..2) {
    $body.X[1]=.1
    [void]$food.Eat($body,$food.ChooseFood(.1),70,$false)
}
Check 'duas refeições completas mudam a escolha com fome' ($kitchen.Goals.Preference($hunger) -eq 0 -and $food.ChooseFood(.1) -eq 0)
foreach ($i in 1..3) { $body.X[1]=.7; [void]$food.Eat($body,0,70,$false) }
Check 'investiga fadiga separadamente da fome' ($kitchen.Goals.Testing($fatigue) -and $food.ChooseFood(.7) -eq 2 -and $food.ChooseFood(.1) -eq 0)
$kitchen.Goals.Paused=$true
Check 'pausa não coleta nem decide por pesquisa' ($kitchen.Goals.Suggest($fatigue) -eq -1)
$kitchen.Goals.Paused=$false
$kitchen.Advance($epoch.AddDays(7))
Check 'prazo encerra hipótese que ficou sem oportunidade' ($kitchen.Goals.Status($fatigue) -eq 'Unclear' -and $kitchen.Goals.Attempts($fatigue) -eq 0)
$q.refuge=$kitchen
Check 'controle local sem cérebro externo' ((Invoke-SlimeMindCommand 'objetivos off') -and -not $kitchen.Goals.Enabled -and (Invoke-SlimeMindCommand 'objetivos on') -and $kitchen.Goals.Enabled)
Check 'veto local aceita código com prefixo sem disputar IDs do cérebro' ((Invoke-SlimeMindCommand 'projetos vetar R4') -and $shown -match 'Vetado')
$veto=[SlimeGoals]::new($epoch)
$veto.Load($kitchen.Goals.Save())
$veto.Enabled=$true
Check 'veto persiste e não apaga outra investigação' ($veto.Status($hunger) -eq 'Vetoed' -and $veto.Status($fatigue) -eq 'Unclear' -and $veto.Suggest($hunger) -eq -1)
$food.Forget()
Check 'limpar experiências mantém o veto' ($kitchen.Goals.Status($hunger) -eq 'Vetoed' -and $kitchen.Goals.Status($fatigue) -eq 'Watching')
Check 'liberar exige três observações novas' ($kitchen.Goals.Change(4,'liberar') -and $kitchen.Goals.Evidence($hunger) -eq 0)

function Finish-Trip($route,[double]$from,[double]$jump) {
    $body.X[0]=.1; $body.X[1]=.1; $body.X[4]=.8
    $site=$route.Plan($body,$from,0,1000)
    if ($site -lt 0 -or -not $route.Land($body,$route.Destination,$jump,10,1000)) {throw 'Trajeto incompleto'}
    $site
}
$garden=[SlimeRefuge]::new($epoch)
$garden.Advance($epoch.AddHours(36))
$walk=[SlimeRoutine]::new($garden)
$garden.Goals.Enabled=$true
# A novidade diminui em visitas repetidas ao mesmo local.
foreach ($i in 1..10) {
    [void](Finish-Trip $walk 310 10)
    if ($garden.Goals.Testing($curiosity)) { break }
}
Check 'curiosidade abre uma investigação por perda de novidade' ($garden.Goals.Testing($curiosity))
$candidate=$garden.Goals.Suggest($curiosity)
$body.X[4]=.85
[void]$walk.Plan($body,310,0,1000)
$walk.Cancel()
Check 'cancelar viagem preserva o teste pendente' ($garden.Goals.Attempts($curiosity) -eq 0)
if ($garden.Lamp -ne $candidate) { $garden.ToggleLight($candidate) }
foreach ($i in 1..2) {
    if ((Finish-Trip $walk 310 10) -ne $candidate) { throw 'Canto de teste ignorado' }
}
Check 'duas visitas mais interessantes confirmam alternativa' ($garden.Goals.Preference($curiosity) -eq $candidate)
$garden.ToggleLight($candidate)
foreach ($i in 1..5) {
    [void](Finish-Trip $walk 310 10)
    if ($garden.Goals.Status($curiosity) -eq 'Unclear') { break }
}
Check 'duas perdas da melhora retiram preferência' ($garden.Goals.Status($curiosity) -eq 'Unclear')
$costHome=[SlimeRefuge]::new($epoch)
$short=[SlimeRoutine]::new($costHome)
foreach ($i in 1..3) { [void](Finish-Trip $short 310 10) }
$costHome.Goals.Enabled=$true
foreach ($i in 1..3) {
    [void](Finish-Trip $short 310 29)
}
Check 'o custo por distância dispara investigação independente' ($costHome.Goals.Testing($effort))
Check 'prioriza descoberta quando duas hipóteses disputam a mesma saída' ($costHome.Goals.Testing($curiosity))
foreach ($i in 1..2) { [void](Finish-Trip $short 310 10) }
Check 'a outra investigação não consome suas tentativas' ($costHome.Goals.Attempts($effort) -eq 0)
[void]$costHome.Goals.Change(2,'vetar')
foreach ($i in 1..2) { [void](Finish-Trip $short 310 10) }
Check 'confirma rota econômica em dois percursos' ($costHome.Goals.Preference($effort) -ge 0 -and $costHome.Goals.Why -match 'pontos por tela')
$q.refuge=$costHome; $q.routine=$short; $q.st='idle'
Check 'por que identifica a decisão recente' ((Get-SlimeWhy) -match 'R3')
$ui.goals.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
Check 'botão do Abrigo abre os objetivos' ($shown -match 'R3' -and $shown -match 'confirmação')
Check 'desligar tem efeito após recarregar preferências' ((Invoke-SlimeMindCommand 'objetivos off') -and -not (Restore-SlimeWorld (ConvertTo-Json $q.world -Compress)).investigate)
Check 'controle separado do sono' ((Invoke-SlimeMindCommand 'objetivos on') -and $costHome.Goals.Enabled)
Check 'a escolha não concede permissão para outros projetos' (-not $q.world.claude -and -not $q.world.internet)
$rows=$costHome.Goals.Save().Split('|')
$rows[3]='lixo'
$restoredGoals=[SlimeGoals]::new($epoch)
$restoredGoals.Load(($rows -join '|'))
$restoredGoals.Enabled=$true
Check 'meta inválida não contamina a investigação de esforço' ($restoredGoals.Preference($effort) -eq $costHome.Goals.Preference($effort) -and $restoredGoals.Evidence($curiosity) -eq 0)

$mealHome=[SlimeRefuge]::new($epoch)
$mealRoutine=[SlimeRoutine]::new($mealHome)
$mealHome.Goals.Enabled=$true
foreach ($i in 1..3) {
    $body.X[1]=.7
    [void]$mealRoutine.Eat($body,0,80,$false)
}
$trial=$mealRoutine.ChooseFood(.7)
$mealHome.Goals.Paused=$true
$mealHome.Goals.Paused=$false
[void]$mealRoutine.Eat($body,$trial,80,$false)
Check 'uma pausa durante a refeição invalida a tentativa' ($mealHome.Goals.Attempts($fatigue) -eq 0)
foreach ($i in 1..2) {
    $body.X[1]=.7
    [void]$mealRoutine.Eat($body,$mealRoutine.ChooseFood(.7),80,$false)
}
Check 'alívio do cansaço confirmado com uva' ($mealHome.Goals.Preference($fatigue) -eq 2 -and $mealHome.Goals.Why -match 'uva')
$mealHome.Goals.Enabled=$false
Check 'desligar suspende a preferência sem apagar a conclusão' ($mealHome.Goals.Suggest($fatigue) -eq -1 -and $mealHome.Goals.Status($fatigue) -eq 'Adopted')
$mealHome.Goals.Enabled=$true
$q.refuge=$mealHome
Check 'explica a investigação por comando' ((Invoke-SlimeMindCommand 'por que investigou?') -and $answer -match 'R5' -and $answer -match 'uva')
$badSleep=[SlimeRefuge]::new($epoch)
$badSleep.Goals.Enabled=$true
foreach ($i in 1..4) { [void](Goal-Rest $badSleep .6) }
$site=$badSleep.Choose()
$badSleep.Begin($site,.8); $badSleep.Tick(60)
$badSleep.ToggleLight($site)
[void]$badSleep.Finish(.78)
Check 'mudança ambiental durante o sono não conta como divergência' ($badSleep.Goals.Evidence($sleep) -eq 2)
[void](Goal-Rest $badSleep .60)
Check 'a próxima medição válida completa o padrão' ($badSleep.Goals.Testing($sleep))
$badSleep.Advance($epoch.AddDays(7))
Check 'experiência expira sem inventar resultados' ($badSleep.Goals.Status($sleep) -eq 'Unclear' -and $badSleep.Goals.Attempts($sleep) -eq 0)
foreach ($i in 1..6) { [void](Goal-Rest $badSleep .60) }
Check 'intervalo após resultado inconclusivo evita repetição imediata' ($badSleep.Goals.Evidence($sleep) -eq 0 -and -not $badSleep.Goals.Testing($sleep))
$q.refuge=$badSleep
Check 'controle de veto sobrevive ao esquecimento do sono' ((Invoke-SlimeMindCommand 'objetivos vetar R1') -and (Invoke-SlimeMindCommand 'esquecer sono sim') -and $badSleep.Goals.Status($sleep) -eq 'Vetoed')

# Relatos pessoais, independentes das médias e da hipótese corrente.
$homeTest=[SlimeRefuge]::new($epoch)
$routineTest=[SlimeRoutine]::new($homeTest)
$journal=$homeTest.Goals.Stories
$trip=[SlimeStories+Kind]::Trip
$meal=[SlimeStories+Kind]::Meal
$study=[SlimeStories+Kind]::Study
Check 'instalação anterior não cria lembranças' ($journal.Count -eq 0 -and $journal.Recall($meal) -match 'Ainda')
[void](Goal-Rest $homeTest 1.1)
$homeTest.Advance($epoch.AddMinutes(1))
$body.X[0]=.1; $body.X[1]=.1; $body.X[4]=.8
[void]$routineTest.Plan($body,310,0,1000)
[void]$routineTest.Land($body,250,10,10,1000)
$routineTest.Cancel()
Check 'uma viagem interrompida não cria episódio' ($journal.Count -eq 0)
[void](Finish-Trip $routineTest 310 10)
$walkText=$journal.Recall($trip)
$homeTest.ToggleLight(0)
Check 'a chegada lembra motivo, esforço e luz original' ($walkText -match 'conhecer' -and $walkText -match 'cansaço' -and $walkText -match 'Luz apagada' -and $journal.Recall($trip) -ceq $walkText)
$homeTest.Advance($epoch.AddMinutes(2))
$body.X[1]=.2
[void]$routineTest.Eat($body,$routineTest.ChooseFood(.2),70,$true)
Check 'metade de uma fruta vira lembrança sem treino' ($journal.Recall($meal) -match 'metade' -and $routineTest.Meals -eq 0)
$homeTest.Goals.Enabled=$true
foreach ($i in 1..3) {
    $body.X[1]=.7
    [void]$routineTest.Eat($body,0,70,$false)
}
Check 'recorda a pergunta e sua origem' ($journal.Recall($study) -match 'R5' -and $journal.Recall($study) -match 'três resultados')
foreach ($i in 1..2) {
    $body.X[1]=.7
    [void]$routineTest.Eat($body,$routineTest.ChooseFood(.7),70,$false)
}
Check 'episódio da confirmação registra o motivo e as duas medidas' ($journal.Recall($study) -match 'confirmação' -and $journal.Recall($study) -match 'preferir uva')
[void]$homeTest.Goals.Change(5,'desfazer')
Check 'reversão conserva a descoberta anterior' ($journal.Recall($study) -match 'desfez' -and $journal.Report('Study',$homeTest) -match 'Confirmei')
$data=$journal.Save()
$reloadedHome=[SlimeRefuge]::Load($homeTest.Save(),$epoch.AddMinutes(3))
$reloadedHome.Goals.Stories.Load($data,$reloadedHome.Goals.Now)
$q.refuge=$reloadedHome
Check 'relatos sobrevivem à reabertura' ($reloadedHome.Goals.Stories.Save() -ceq $data)
Check 'consulta a última exploração' ((Invoke-SlimeMindCommand 'última exploração') -and $answer -ceq $walkText)
Check 'filtro de refeições' ((Invoke-SlimeMindCommand 'lembranças de refeições') -and $shown -match 'metade' -and $shown -notmatch 'Exploração')
Check 'linha do tempo combina os quatro tipos' ((Invoke-SlimeMindCommand 'lembranças do refúgio') -and $shown.IndexOf('Refeição') -lt $shown.IndexOf('Exploração') -and $shown.IndexOf('Exploração') -lt $shown.IndexOf('#1 ') -and $shown -match 'Investigação')
$parts=$data.Split('|')
$parts[2]='inválido'
$reloadedHome.Goals.Stories.Load(($parts -join '|'),$reloadedHome.Goals.Now)
Check 'um registro danificado não apaga os demais' ($reloadedHome.Goals.Stories.Count -eq $journal.Count-1 -and $reloadedHome.Goals.Stories.Recall($trip) -ceq $walkText)
$homeTest.ForgetSleep()
Check 'esquecer o sono preserva outras experiências' ($journal.Save() -ceq $data -and $homeTest.MemoryCount -eq 0)
foreach ($i in 1..30) { [void]$routineTest.Eat($body,1,60,$true) }
Check 'limite independente de 24 refeições' (($journal.Report('Meal',$homeTest) -split 'Refeição   ·').Count -eq 25 -and $journal.Recall($trip) -ceq $walkText)
$routineTest.Forget()
Check 'limpeza da rotina apaga as histórias associadas' ($journal.Count -eq 0)
$history=[SlimeStories]::new()
$rows=@('1')
$text=[Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes('registro'))
foreach ($i in 1..550) {
    $ticks=$epoch.AddDays($i).Ticks
    $rows+="1,$ticks,0,$text,0,0,0.5,0.5,$text"
}
$history.Load(($rows -join '|'),$epoch.AddDays(551))
$summary=$history.Summarize($meal,0,0)
Check '512 episódios e 64 marcos' ($history.Count -eq 512 -and $history.MarkCount -eq 64 -and $summary.Days -eq 512 -and $summary.Neutral -eq 512)
$history.Load($history.Save(),$epoch.AddDays(551))
Check 'limites persistem' ($history.Count -eq 512 -and $history.MarkCount -eq 64)
$history.Load('',$epoch)
Check 'expurgo invalida agregados' (-not $history.Summarize($meal,0,0) -and $history.MarkCount -eq 0)

$room=[SlimeRefuge]::new($epoch)
foreach ($rate in 1.5,1.19,.70) { [void](Goal-Rest $room $rate) }
$room.ToggleLight(0)
[void](Goal-Rest $room .75)
Check 'luz acesa favorece o Jardim' ((Goal-Rest $room 1.19) -eq 1)
$room.ToggleLight(0)
Check 'a lembrança do escuro supera a previsão média' ($room.Expected(0) -lt $room.Expected(1) -and $room.Choose() -eq 0 -and $room.Reason -match '#1')
[void](Goal-Rest $room 1.4)
$q.refuge=[SlimeRefuge]::Load($room.Save(),$epoch)
Check 'a mudança de canto cita o descanso original após recarga' ((Invoke-SlimeMindCommand 'por que mudou de ideia?') -and $answer -match '#6.*#1.*luz apagada')

$table=[SlimeRefuge]::new($epoch)
$menu=[SlimeRoutine]::new($table)
foreach ($round in 0,1) {
    foreach ($fruit in 0..3) {
        $body.X[1]=.7
        $hungerLevel=if ($fruit -eq 2*$round) {100} else {20}
        [void]$menu.Eat($body,$fruit,$hungerLevel,$false)
    }
}
$plain=[SlimeRefuge]::new($epoch)
$averages=[SlimeRoutine]::Load($plain,$menu.Save())
Check 'memória de refeição muda a escolha com a mesma fadiga' ($averages.Favorite(.6) -eq 0 -and $menu.ChooseFood(.6) -eq 2 -and $menu.FoodReason -match 'Lembro.*maçã')
$body.X[1]=.1
[void]$menu.Eat($body,$menu.ChooseFood(.1),80,$false)
$body.X[1]=.7
$choice=$menu.ChooseFood(.6)
Check 'oferta ainda não consumida não cria uma troca' ($table.Goals.Stories.LastChange($meal) -notmatch 'agora escolhi uva')
[void]$menu.Eat($body,$choice,80,$false)
$q.refuge=$plain
$plain.Goals.Stories.Load($table.Goals.Stories.Save(),$epoch)
$loadedMenu=[SlimeRoutine]::Load($plain,$menu.Save())
Check 'escolha e motivo persistem após reabrir' ($loadedMenu.FoodReason -match 'Lembro.*uva' -and $loadedMenu.Favorite(.6) -eq 2)
Check 'a pergunta geral recupera a troca de fruta' ((Invoke-SlimeMindCommand 'por que mudou de ideia?') -and $answer -match 'maçã.*uva.*Lembro')
Check 'a consulta específica recupera a mesma evidência' ((Invoke-SlimeMindCommand 'por que mudou de fruta?') -and $answer -ceq $plain.Goals.Stories.LastDecision($plain))
$oldRow=$table.Goals.Stories.Save().Split('|')[1].Split(',')[0..3] -join ','
$plain.Goals.Stories.Load('1|'+$oldRow,$epoch)
Check 'relato legado permanece legível sem inventar medidas' ($plain.Goals.Stories.Recall($meal) -match 'maçã' -and $averages.Favorite(.6) -eq 0)

$map=[SlimeRefuge]::new($epoch)
$path=[SlimeRoutine]::new($map)
foreach ($i in 1..3) { [void](Finish-Trip $path 310 10) }
$firstSite=Finish-Trip $path 310 10
Check 'a exploração cita uma visita compatível' ($map.Goals.Stories.Recall($trip) -match 'Lembro.*curiosidade.*cansaço')
$map.ToggleLight($firstSite)
$next=Finish-Trip $path 310 10
Check 'a iluminação diferente exclui a lembrança antiga' ($next -ne $firstSite -or $map.Goals.Stories.Recall($trip) -notmatch 'Lembro')
foreach ($i in 1..3) { [void](Finish-Trip $path 500 10) }
$q.refuge=$map
Check 'mudança de rota identifica a visita e o motivo' ((Invoke-SlimeMindCommand 'por que mudou de rota?') -and $answer -match 'Antes visitei.*agora escolhi.*Lembro')
$q.refuge=[SlimeRefuge]::new($epoch)
$q.refuge.Goals.Stories.Load($data,$epoch.AddMinutes(3))
Check 'investigação confirmada preserva evidências da decisão' ((Invoke-SlimeMindCommand 'por que mudou de ideia?') -and $answer -match 'maçã.*uva.*confirmação')
Check 'consultar a mudança não reativa uma preferência desfeita' ($homeTest.Goals.Preference($fatigue) -eq -1)

$room=[SlimeRefuge]::new($epoch)
$room.Goals.Enabled=$true
foreach ($rate in 1.10,.82,.77,1.65,1.50) { [void](Goal-Rest $room $rate) }
Check 'duas experiências ainda não criam uma meta de recuperação' (-not $room.Goals.Testing($sleep))
$goalData=$room.Goals.Save()
$room=[SlimeRefuge]::Load($room.Save(),$epoch)
$room.Goals.Load($goalData)
$room.Goals.Enabled=$true
[void](Goal-Rest $room 1.40)
$q.refuge=$room
Check 'queda acima do mínimo gera objetivo pelos descansos recordados' ($room.Goals.Testing($sleep) -and $room.Goals.Why -match '#4.*#5.*1[.,]40')
Check 'explica a pergunta sem inventar três erros de previsão' ((Invoke-SlimeMindCommand 'por que investigou?') -and $answer -match 'sequência' -and $answer -notmatch 'abaixo da previsão')
$restored=[SlimeGoals]::new($epoch)
$restored.Load($room.Goals.Save())
$restored.Enabled=$true
Check 'origem da investigação persiste' ($restored.Why -ceq $room.Goals.Why -and $restored.Save() -ceq $room.Goals.Save())
[void](Goal-Rest $room 1.7)
Check 'lembrança abre pergunta sem valer como confirmação' ($room.Goals.Attempts($sleep) -eq 1 -and $room.Goals.Preference($sleep) -eq -1)
[void](Goal-Rest $room 1.7)
Check 'só adota o novo canto após duas medições' ($room.Goals.Preference($sleep) -ge 0)

function Compare-Fruit($placeToEat,$previous) {
    $menu=[SlimeRoutine]::new($placeToEat)
    $placeToEat.Goals.Enabled=$true
    $body.X[1]=.1
    [void]$menu.Eat($body,0,80,$false)
    if (-not $previous) { $placeToEat.Goals.Stories.Load('',$epoch) }
    foreach ($i in 1..3) {
        $body.X[1]=.1
        [void]$menu.Eat($body,3,80,$false)
    }
    $menu
}
$pantry=[SlimeRefuge]::new($epoch)
$fruitPlan=Compare-Fruit $pantry $true
Check 'com fome satisfeita, recorda a maçã e decide testar se supera a pera' ($pantry.Goals.Testing($hunger) -and $fruitPlan.ChooseFood(.1) -eq 0 -and $fruitPlan.FoodReason -match 'pera.*maçã.*94')
$control=[SlimeRefuge]::new($epoch)
[void](Compare-Fruit $control $false)
Check 'as mesmas médias sem a lembrança não criam a hipótese' (-not $control.Goals.Testing($hunger))
$blocked=[SlimeRefuge]::new($epoch)
[void]$blocked.Goals.Change(4,'vetar')
[void](Compare-Fruit $blocked $true)
Check 'veto impede que a memória reabra a pergunta' ($blocked.Goals.Status($hunger) -eq 'Vetoed')

$trail=[SlimeRefuge]::new($epoch)
$trail.Goals.Enabled=$true
$tour=[SlimeRoutine]::new($trail)
foreach ($i in 1..2) { [void](Finish-Trip $tour 310 10) }
$body.X[0]=.1; $body.X[1]=.1; $body.X[4]=.8
$destination=$tour.Plan($body,310,0,1000)
$context=if ($trail.Pillow -eq $destination) {2} else {0}
$archive=$trail.Goals.Stories.Save().Split('|')
foreach ($i in 1..2) {
    $row=$archive[$i].Split(',')
    $row[4]=$destination
    $row[5]=$context
    $row[6]=if ($i -eq 1) {'1'} else {'0.94'}
    $row[7]=if ($i -eq 1) {'0.01'} else {'0.055'}
    $archive[$i]=$row -join ','
}
$trail.Goals.Stories.Load(($archive -join '|'),$epoch)
[void]$tour.Land($body,$tour.Destination,29,10,1000)
Check 'duas visitas lembradas e a chegada abrem a pergunta de curiosidade' ($trail.Goals.Testing($curiosity) -and $trail.Goals.Report() -match 'duas visitas')
Check 'o custo por tela gera uma pergunta própria' ($trail.Goals.Testing($effort) -and $trail.Goals.Why -match 'pontos por tela')

$breakRoom=[SlimeRefuge]::new($epoch)
$breakRoom.Goals.Enabled=$true
foreach ($rate in 1.10,.82,.77,1.65,1.50) { [void](Goal-Rest $breakRoom $rate) }
$breakRoom.Goals.Paused=$true
$breakRoom.Goals.Paused=$false
[void](Goal-Rest $breakRoom 1.40)
Check 'não combina dois descansos anteriores à pausa com um posterior' (-not $breakRoom.Goals.Testing($sleep))
$room.Goals.Clear($true)
Check 'esquecer o sono remove a pergunta e sua origem' ($room.Goals.Report() -notmatch '#4' -and $room.Goals.Stories.Recall($study) -notmatch '#4')
$legacy=$goalData.Split('|')
foreach ($i in 2..6) { $legacy[$i]=$legacy[$i].Split(',')[0..12] -join ',' }
$restored.Load(($legacy -join '|'))
Check 'estado anterior preserva a previsão e não inventa a origem' ($restored.Status($sleep) -eq 'Watching' -and $restored.Report() -notmatch 'sequência')

$snack=[SlimeRefuge]::new($epoch)
$snack.Goals.Enabled=$true
$plate=[SlimeRoutine]::new($snack)
foreach ($index in 2,1,1,1) {
    $body.X[1]=.65
    [void]$plate.Eat($body,$index,95,$false)
}
Check 'cansaço abre comparação entre laranja e uva mesmo acima da referência' ($snack.Goals.Testing($fatigue) -and $snack.Goals.Suggest($fatigue) -eq 2 -and $snack.Goals.Why -match 'laranja.*uva')
$oldMeals=[SlimeRefuge]::new($epoch)
$oldMeals.Goals.Enabled=$true
$basket=[SlimeRoutine]::new($oldMeals)
$body.X[1]=.1
[void]$basket.Eat($body,0,80,$false)
$oldMeals.Advance($epoch.AddDays(8))
foreach ($i in 1..3) { $body.X[1]=.1; [void]$basket.Eat($body,3,80,$false) }
Check 'uma lembrança de oito dias não inicia uma comparação' (-not $oldMeals.Goals.Testing($hunger))

function New-FamilyMenu($hut) {
    $menu=[SlimeRoutine]::new($hut)
    foreach ($i in 0,1,2,3,0,1,2,3) {
        $body.X[1]=.3
        [void]$menu.Eat($body,$i,80,$false)
    }
    $hut.Goals.Enabled=$true
    $hut.SplitFamily(1)
    return $menu
}
function Share-Fruit($menu,[double]$fatigueLevel) {
    $body.X[1]=$fatigueLevel
    $chosen=$menu.ChooseFood($fatigueLevel)
    [void]$menu.Eat($body,$chosen,80,$true)
    return $chosen
}
$den=[SlimeRefuge]::new($epoch)
$menu=New-FamilyMenu $den
Check 'o gêmeo recebe a maçã para cansaço moderado' ($menu.ChooseFood(.3) -eq 0 -and $menu.FoodReason -match 'gêmeo.*maçã.*uva')
Check 'oferecer sem concluir não conta' ($menu.ChooseFood(.3) -eq 0 -and $menu.FoodTradition -match '0 de 4')
[void](Share-Fruit $menu .3)
$den.Goals.Paused=$true
[void](Share-Fruit $menu .3)
$den.Goals.Paused=$false
Check 'pausa e contexto de fome não alteram o ensaio de cansaço' ((Share-Fruit $menu .1) -eq 0 -and $menu.FoodTradition -match '1 de 4')
Check 'compara com a uva na segunda metade' ((Share-Fruit $menu .3) -eq 2)
$familyData=$menu.Save()
$den=[SlimeRefuge]::Load($den.Save(),$epoch)
$den.SplitFamily(1)
$den.Goals.Enabled=$true
$menu=[SlimeRoutine]::Load($den,$familyData)
Check 'retoma a comparação do mesmo gêmeo após recarga' ($menu.Save() -ceq $familyData -and $menu.FoodTradition -match '2 de 4')
Check 'repete a fruta herdada e a alternativa antes de ensinar' ((Share-Fruit $menu .3) -eq 0 -and (Share-Fruit $menu .3) -eq 2 -and $menu.FoodTradition -match 'sugerir uva')
Check 'as metades deixam as médias e os testes individuais intactos' ($menu.Meals -eq 8 -and $menu.Tastes(2) -eq 2 -and $den.Goals.Attempts($fatigue) -eq 0)
$q.refuge=$den; $q.routine=$menu
Check 'tradições mostra a autoria e o resultado de alimentação' ((Invoke-SlimeMindCommand 'tradições') -and $shown -match 'FRUTAS EM FAMÍLIA' -and $shown -match 'Geração 1.*maçã.*uva')
$menu.MergeMeals()
$den.JoinFamily()
$menu=[SlimeRoutine]::Load($den,$menu.Save())
Check 'a fusão sugere uma prova pessoal só na situação correta' ($menu.ChooseFood(.1) -eq 0 -and $menu.ChooseFood(.3) -eq 2 -and $menu.FoodReason -match 'ensinou')
$body.X[1]=.3
[void]$menu.Eat($body,2,80,$false)
Check 'uma refeição própria encerra a sugestão' ($menu.Meals -eq 9 -and $menu.FoodTradition -match 'Já fiz' -and $menu.ChooseFood(.3) -eq 0)
$den.SplitFamily(2)
Check 'a segunda geração começa pela alternativa ensinada' ($menu.ChooseFood(.3) -eq 2 -and $menu.FoodReason -match 'Geração 2.*uva')
[void](Share-Fruit $menu .3)
$menu.MergeMeals()
$den.JoinFamily()
Check 'fusão prematura preserva a tradição anterior' ($menu.FoodTradition -match 'Geração 1' -and $menu.FoodTradition -notmatch 'Geração 2')
$menu.Forget()
Check 'esquecimento apaga sugestões e aprendizagens familiares' ($menu.Save().Split('~').Count -eq 1 -and $menu.FoodTradition -notmatch 'Geração')
$den=[SlimeRefuge]::new($epoch)
$menu=New-FamilyMenu $den
[void]$den.Goals.Change(5,'vetar')
[void](Share-Fruit $menu .3)
Check 'veto R5 impede comparação paralela em família' ($menu.FoodTradition -notmatch 'Geração')
[void]$den.Goals.Change(5,'liberar')
foreach ($i in 1..4) { [void](Share-Fruit $menu .1) }
$menu.MergeMeals()
$den.JoinFamily()
Check 'fruta inferior mantém a maçã para a fome' ($menu.FoodTradition -match 'Mantivemos maçã' -and $menu.ChooseFood(.1) -eq 0)
$benefit=@()
foreach ($communication in $true,$false) {
    $den=[SlimeRefuge]::new($epoch)
    $menu=New-FamilyMenu $den
    $den.UseFamilyCommunication=$communication
    foreach ($i in 1..4) { [void](Share-Fruit $menu .3) }
    Check 'proposta ou consumo compartilhado não comprovam concordância' ($menu.SharedFruit -eq -1)
    $menu.MergeMeals()
    $den.JoinFamily()
    $body.X[1]=.3
    $fruit=$menu.ChooseFood(.3)
    [void]$menu.Eat($body,$fruit,80,$false)
    $benefit+=.3-$body.X[1]
    Check 'resultado pessoal registrado uma vez' ($menu.Meals -eq 9 -and $menu.SharedFruit -eq -1)
}
Check 'comparação com controle sem comunicação' ($benefit[0] -gt $benefit[1])
"Alívio com e sem comunicação: $benefit"
$den=[SlimeRefuge]::new($epoch)
$menu=New-FamilyMenu $den
$den.UseFamilyCommunication=$false
$body.Split()
foreach ($i in 1..2) {
    $body.X[1]=.1
    $body.Child.Hunger=.6
    $body.Child.Fatigue=.1
    $choice=$menu.ChooseFood(.1)
    Check 'ambos escolhem a fruta autonomamente' ($choice -eq $menu.ChooseTwinFood($body.Child.Fatigue))
    $menu.TwinBite($body,$choice,$true)
    Check 'a metade altera primeiro o corpo do gêmeo' ($body.Child.Hunger -lt .6 -and $body.X[1] -eq .1)
    [void]$menu.Eat($body,$choice,80,$true)
    $menu=[SlimeRoutine]::Load($den,$menu.Save())
    Check 'consumo vivido pelo gêmeo, sem duplicar médias' ($menu.TwinTastes($choice) -eq $i -and $menu.Meals -eq 8)
}
$menu.MergeMeals()
$den.JoinFamily()
Check 'concordância temporária sobrevive à fusão' ($menu.SharedFruit -eq $choice -and $menu.FoodTradition -match 'independente')
$den.SplitFamily(2)
Check 'troca de dupla elimina a preferência conjunta' ($menu.SharedFruit -eq -1)
$corrupt=[SlimeRoutine]::Load($den,($familyData -replace '~[^~]+$','~1,0,2,4,1,0,0,0.1;NaN;0.1;0.4'))
Check 'arquivo de família inválido preserva as médias e não cria lições' ($corrupt.Meals -eq 8 -and $corrupt.FoodTradition -notmatch 'Geração')
