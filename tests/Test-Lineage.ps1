$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-lineage.cs'))) { $root=$PSScriptRoot }
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.Xaml
$files=@('slime-core.cs','slime-mind.cs','slime-senses.cs','slime-instinct.cs','slime-gate.cs','slime-trainer.cs','slime-night.cs','slime-lineage.cs','slime-dream.cs','slime-review.cs') | ForEach-Object { Join-Path $root $_ }
Add-Type -Path $files -ReferencedAssemblies PresentationFramework,PresentationCore,WindowsBase,System.Xaml
. "$root\slime-world.ps1"
function Brush($hex) { [Windows.Media.BrushConverter]::new().ConvertFromString($hex) }
function Check($name,$ok) { if (-not $ok) { throw $name }; "  ok   $name" }
$FW=64; $FH=48
$work=[IO.Directory]::CreateDirectory((Join-Path $env:TEMP ('slime-family-'+[guid]::NewGuid().ToString('N')))).FullName
$folder=Join-Path $work 'redes'
$mom=Join-Path $work 'momentos'
$start=[datetime]::new(2026,1,5,0,0,0,[DateTimeKind]::Utc)
$mind=[SlimeMind]::new(10)
$net=[SlimeNet]::new(10)
$night=[SlimeNight]::new($mom,$folder,10)
$brain=@{familyFacts=2;familyOpinions=1}
try {
    $mind.Q[2]=0.7; $mind.Wt[24]=0.3; $mind.L[8]=0.85; $mind.Mood=0.45
    $mind.Split()
    Check 'herança integral sem compartilhar vetores' ($mind.Child.Q[2] -eq 0.7 -and $mind.Child.Wt[24] -eq 0.3 -and
        $mind.Child.L[8] -eq 0.85 -and $mind.Child.Mood -eq 0.45 -and -not [object]::ReferenceEquals($mind.Q,$mind.Child.Q))
    $mind.RecordPhrase('Vamos explorar?',4)
    $mind.RecordPhrase('Outra frase',1)
    $night.BeginFamily(1,$start,$net)
    $bytes=$net.Save(); $fork=$night.Family.ChildCopy().Save()
    $variance=0.0; $delta=0.0; $sum=0.0
    for ($i=0; $i -lt $net.ParameterCount; $i++) {
        $offset=8+$i*8
        $a=[BitConverter]::ToDouble($bytes,$offset); $b=[BitConverter]::ToDouble($fork,$offset)
        $sum+=$a; $variance+=$a*$a; $delta+=($a-$b)*($a-$b)
    }
    $ratio=[math]::Sqrt($delta/($variance-$sum*$sum/$net.ParameterCount))
    Check "ruído da rede do filho $ratio" ($ratio -gt .019 -and $ratio -lt .021)
    Check 'semente independente' ($night.Family.TrainingSeed -ne 10)
    $mind.Child.Q[2]=-0.4
    $mind=[SlimeMind]::Parse($mind.Save())
    Check 'reinício com filho ativo' ($mind.Child.Phrase -eq 'Vamos explorar?' -and $mind.Child.Q[2] -eq -0.4)
    $ui=@{lineage=[Windows.Controls.StackPanel]::new()}
    Update-SlimeLineageTree $ui
    Check 'árvore mostra o ramo ativo' ($ui.lineage.Children.Count -eq 4)
    $parent=[SlimeNet]::Parse($bytes); $child=[SlimeNet]::Parse($fork)
    foreach ($day in 0..2) {
        $first=[SlimeMoment]::new(); $first.Time=$start.AddDays($day)
        $parent.Reset(); $child.Reset()
        $a=$parent.Step($first.State); $b=$child.Step($first.State)
        $best=0
        foreach ($i in 1..11) { if ($b[25+$i]-$a[25+$i] -gt $b[25+$best]-$a[25+$best]) { $best=$i } }
        $second=[SlimeMoment]::new(); $second.Time=$first.Time.AddSeconds(10); $second.Situation=$best
        $night.Observe($first); $night.Observe($second)
    }
    Check 'três dias com previsões independentes' ($night.Family.Days -eq 3 -and $night.Family.Samples -eq 3 -and
        $night.Family.ChildLoss -lt $night.Family.ParentLoss)
    $night.SaveFamily()
    $night=[SlimeNight]::new($mom,$folder,10)
    $night.BeginFamily(1,$start.AddDays(3),$net)
    Check 'placar persiste e exige 72 horas' ($night.Family.Days -eq 3 -and -not $night.Family.ChildWins($start.AddHours(71)))
    $winner=$night.EndFamily($start.AddDays(3))
    $mind.Join($winner,3)
    $chosen=$night.TakeInstalled()
    Check 'filho vence sem misturar pesos' ($winner -and $mind.Q[2] -eq -0.4 -and $mind.Gen -eq 1 -and
        [Convert]::ToBase64String($chosen.Save()) -eq [Convert]::ToBase64String($fork) -and
        -not (Test-Path "$folder\filho.bin"))
    $mind=[SlimeMind]::Parse($mind.Save())
    Update-SlimeLineageTree $ui
    Check 'ramo mantém traços, frase e vencedor' ($mind.Branches[0].Winner -eq 'Filho' -and
        $mind.Branches[0].Phrase -eq 'Vamos explorar?' -and $mind.Branches[0].Traits -match '·' -and $ui.lineage.Children.Count -eq 3)
    $mind.Split()
    $night.BeginFamily(2,$start,$chosen)
    $mind.Child.Q[2]=1
    $winner=$night.EndFamily($start.AddDays(2))
    $mind.Join($winner,0)
    Check 'menos de três dias mantém o pai' (-not $winner -and $mind.Q[2] -eq -0.4 -and
        $mind.Branches[1].Winner -eq 'Pai' -and -not $night.TakeInstalled())
    $compareFolder=Join-Path $work 'comparacao'
    $compare=[SlimeNight]::new($mom,$compareFolder,10)
    $compare.BeginFamily(1,$start,$net)
    $install=[SlimeLineage].GetMethod('Install',[Reflection.BindingFlags]'NonPublic,Instance')
    function Score-Day([int]$day) {
        $a=[SlimeMoment]::new(); $a.Time=$start.AddDays($day)
        $b=[SlimeMoment]::new(); $b.Time=$a.Time.AddSeconds(10); $b.Situation=$best
        $compare.Observe($a); $compare.Observe($b)
    }
    foreach($day in 0..5) { Score-Day $day }
    $family=$compare.Family
    $archive=Join-Path $compareFolder 'filho.bin'
    $saved=[IO.File]::ReadAllBytes($archive)
    Check 'filho lidera antes de trocar os pesos' ($family.ChildWins($start.AddDays(6)))
    $oldChild=$family.ChildCopy()
    $pending=[SlimeMoment]::new(); $pending.Time=$start.AddDays(6)
    $compare.Observe($pending)
    [void]$install.Invoke($family,@($oldChild,$net,$true))
    $pending=[SlimeMoment]::new(); $pending.Time=$start.AddDays(6).AddSeconds(10)
    $compare.Observe($pending)
    Check 'troca descarta a previsão pendente e preserva o histórico' ($family.Samples -eq 6 -and $family.CurrentSamples -eq 0 -and
        $family.ChildLoss -lt $family.ParentLoss -and -not $family.ChildWins($start.AddDays(6)))
    foreach($day in 7..9) { Score-Day $day }
    Check 'o pai vence na dupla atual apesar da vantagem histórica do filho' ($family.CurrentDays -eq 3 -and
        $family.CurrentParentLoss -lt $family.CurrentChildLoss -and $family.ParentLoss -gt $family.ChildLoss -and
        -not $family.ChildWins($start.AddDays(10)))
    $compare=[SlimeNight]::new($mom,$compareFolder,10)
    $compare.BeginFamily(1,$start,$oldChild)
    $family=$compare.Family
    Check 'reinício conserva os dois placares' ($family.CurrentSamples -eq 3 -and $family.Samples -eq 9)
    $comparison=$family.Report
    $merged=[SlimeMind]::new(10)
    $merged.Split()
    $merged.Join($compare.EndFamily($start.AddDays(10)),$family.Days,$comparison)
    $merged=[SlimeMind]::Parse($merged.Save())
    Check 'ramo preserva o histórico e a decisão da dupla' ($merged.Branches[0].Winner -eq 'Pai' -and
        $merged.Branches[0].Comparison -eq $comparison -and $comparison -match 'Histórico' -and $comparison -match 'Dupla atual')
    [IO.File]::WriteAllBytes($archive,$saved)
    $compare.BeginFamily(1,$start,$oldChild)
    Check 'outra rede no disco preserva só o histórico' ($compare.Family.Samples -eq 6 -and $compare.Family.CurrentSamples -eq 0)
    $legacy=[byte[]]($saved[0..52]+$saved[117..($saved.Length-33)])
    $legacy[0]=1
    [IO.File]::WriteAllBytes($archive,$legacy)
    $compare.BeginFamily(1,$start,$net)
    Check 'placar antigo vira histórico e exige evidência nova' ($compare.Family.Samples -eq 6 -and
        $compare.Family.CurrentSamples -eq 0 -and -not $compare.Family.ChildWins($start.AddDays(10)))
    foreach($day in 7..9) { Score-Day $day }
    [void]$install.Invoke($compare.Family,@($net,$null,$true))
    Check 'mesmos pesos mantêm a evidência comparável' ($compare.Family.CurrentSamples -eq 3 -and
        $compare.Family.ChildWins($start.AddDays(10)))
    $compare.SetMovement(12,$start.Ticks)
    Check 'troca de movimento invalida apenas a dupla atual' ($compare.Family.Samples -eq 9 -and $compare.Family.CurrentSamples -eq 0)
    [void]$compare.EndFamily($start.AddDays(10))
    foreach ($age in 1..10) {
        for ($i=0;$i -lt 64;$i++) {
            $m=[SlimeMoment]::new(); $m.Time=$start.AddDays(-$age).AddSeconds($i*10)
            $m.State[0]=0.5; $m.Situation=5; $m.Act=1; $m.Reward=0.9
            [SlimeMoments]::Append($mom,$m)
        }
    }
    $night.BeginFamily(3,$start.AddDays(-3),$chosen)
    foreach ($age in 3,2,1) {
        $a=[SlimeMoment]::new(); $a.Time=$start.AddDays(-$age)
        $b=[SlimeMoment]::new(); $b.Time=$a.Time.AddSeconds(10); $b.Situation=5
        $night.Observe($a); $night.Observe($b)
    }
    $before=$night.Family.ChildCopy().Save()
    $night.Tick($start,600,$true)
    $clock=[Diagnostics.Stopwatch]::StartNew()
    while ($night.Running -and $clock.Elapsed.TotalSeconds -lt 15) { Start-Sleep -Milliseconds 20 }
    Check 'treino do filho com os mesmos dias' (-not $night.Running -and
        [Convert]::ToBase64String($before) -ne [Convert]::ToBase64String($night.Family.ChildCopy().Save()))
    Check 'treino noturno preserva as perdas e exige nova comparação' ($night.Family.Samples -eq 3 -and
        $night.Family.CurrentSamples -eq 0 -and -not $night.Family.ChildWins($start))
    $night.EndFamily($start) | Out-Null
    [void]$night.TakeInstalled()
    Check 'arquivos temporários removidos' (-not (Test-Path "$folder\filho.bin") -and
        @(Get-ChildItem $folder -Filter '*.tmp').Count -eq 0)
    $lifePath=Join-Path $work 'vida.txt'
    $modelPath=Join-Path $folder 'atual.bin'
    $limit=0
    foreach ($cycle in 1..20) {
        $day=$start.AddDays($cycle)
        for ($i=0; $i -lt 32; $i++) {
            $m=[SlimeMoment]::new(); $m.Time=$day.AddDays(-1).AddSeconds($i*10)
            $m.State[0]=0.5; $m.Act=1; $m.Situation=5; $m.Reward=0.8
            [SlimeMoments]::Append($mom,$m)
        }
        $mind.Split()
        $net=[SlimeNet]::Parse([IO.File]::ReadAllBytes($modelPath))
        $night.BeginFamily(($mind.Gen+1),$day.AddDays(-3),$net)
        $night.Tick($day,600,$true)
        $clock=[Diagnostics.Stopwatch]::StartNew()
        while ($night.Running -and $clock.Elapsed.TotalSeconds -lt 15) { Start-Sleep -Milliseconds 10 }
        if ($night.Running -or $night.LastDay -ne $day -or $night.Summary -notmatch 'lote') { throw "Treino no ciclo $cycle" }
        $mind.Join($night.EndFamily($day),0)
        [IO.File]::WriteAllText($lifePath,$mind.Save())
        $mind=[SlimeMind]::Parse([IO.File]::ReadAllText($lifePath))
        $night=[SlimeNight]::new($mom,$folder,10)
        if ($mind.Child -or $mind.Gen -ne ($cycle+2) -or $night.LastDay -ne $day -or (Test-Path "$folder\filho.bin")) {
            throw "Reinício no ciclo $cycle. Geração $($mind.Gen), última noite $($night.LastDay), esperado $day. Filho $($null -ne $mind.Child), arquivo $(Test-Path "$folder\filho.bin")"
        }
        $models=@(Get-ChildItem $folder -Filter '*.bin' | Where-Object Name -ne 'mundo.bin')
        if (Test-Path "$folder\mundo.bin") {
            $night.RestoreWorld([SlimeNet]::Parse([IO.File]::ReadAllBytes($modelPath)))
            if (-not $night.World) { throw "Modelos incompatíveis no ciclo $cycle" }
        }
        if ($models.Count -gt 6 -or @(Get-ChildItem $folder -Filter '*.tmp').Count) { throw 'Acúmulo em disco' }
        $limit=[math]::Max($limit,($models | Measure-Object -Property Length -Sum).Sum)
    }
    Check "20 ciclos completos. Máximo de $limit bytes em redes" ($limit -le 6*$net.Save().Length)
    foreach ($i in 1..40) { $mind.Split(); $mind.Join() }
    Check 'histórico da árvore limitado a 32 ramos' ($mind.Branches.Count -eq 32 -and
        [SlimeMind]::Parse($mind.Save()).Branches.Count -eq 32)
} finally {
    $night.Stop()
    [IO.Directory]::Delete($work,$true)
}
