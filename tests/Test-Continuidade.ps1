param()
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path "$root/slime-quarto.cs")) { $root=$PSScriptRoot }
$files=@('slime-quarto.cs','slime-goals.cs','slime-routine.cs','slime-refuge.cs','slime-stories.cs','slime-mind.cs','slime-core.cs') | ForEach-Object { Join-Path $root $_ }
Add-Type -Path $files -ReferencedAssemblies PresentationFramework,PresentationCore,WindowsBase,System.Xaml
. "$root/slime-quarto.ps1"
. "$root/slime-home.ps1"
function Check($label,$ok) { if (-not $ok) { throw $label }; "ok $label" }
$time=[datetime]::new(2026,1,5,12,0,0,[DateTimeKind]::Utc)
$json=Get-Content "$root/slime-quarto.json" -Raw -Encoding UTF8
function New-Room {
    $r=New-SlimeQuarto $json
    $r.AdvanceStudy($time,$true)
    $r
}
function Start-Question($r) {
    [void]$r.Do(3,1)
    [void]$r.Do(0,1)
    [void]$r.Do(3,1)
}
$r=New-Room
Start-Question $r
$s=$r.CurrentStudy
Check 'contraste observável' ($s.FirstId -eq 1 -and $s.Id -eq 3 -and $s.FirstBody -eq 0 -and $s.SecondBody -eq 1 -and $s.FirstEffect -eq 4 -and $s.SecondEffect -eq 5)
Check 'condição incompatível' ($r.StudyChoice -eq -1)
foreach ($i in 1..3) { [void]$r.Do(8,3) }
Check 'condição segura' ($r.StudyChoice -eq 13)
Check 'enum preservado' ([enum]::GetNames([SlimeGoals+Need]).Length -eq 5)
$g=[SlimeGoals]::new($time)
$g.Enabled=$true
$g.AttachRoom($r)
$g.Paused=$true
Check 'pausa inibe a escolha' ($r.StudyChoice -eq -1 -and $s.State -eq 'Suspenso')
$snapshot=$r.Save()
$goals=$g.Save()
$r=New-SlimeQuarto $json
$r.Load($snapshot)
$g=[SlimeGoals]::new($time.AddHours(1))
$g.Load($goals)
$g.AttachRoom($r)
Check 'reabertura exige permissão' ($r.StudyChoice -eq -1 -and $r.CurrentStudy.Id -eq 3)
$g.Enabled=$true
Check 'retoma o contraste' ($r.StudyChoice -eq 13 -and $r.CurrentStudy.FirstId -eq 1)
$g.Advance($time.AddDays(8))
Check 'prazo encerra pergunta' (-not $r.CurrentStudy -and $r.Studies[0].State -eq 'Inconclusivo')
$r=New-Room
Start-Question $r
$g=[SlimeGoals]::new($time)
$g.Enabled=$true
$g.AttachRoom($r)
Check 'veto registrado' ($g.Change(8,'vetar') -and -not $r.CurrentStudy)
$copy=New-Room
$copy.Load($r.Save())
Check 'veto persiste' ($copy.Studies[0].State -eq 'Vetado' -and -not $copy.CurrentStudy)
function Shuffle-Evidence([string]$saved,[int]$seed) {
    $parts=$saved.Split('~')
    $rows=$parts[7].TrimEnd(';').Split(';')
    $effects=@(foreach ($row in $rows) { $row.Split(',')[4] })
    $rng=[Random]::new($seed)
    for ($i=$rows.Length-1;$i -gt 0;$i--) {
        $j=$rng.Next($i+1)
        $temp=$effects[$i]; $effects[$i]=$effects[$j]; $effects[$j]=$temp
    }
    for ($i=0;$i -lt $rows.Length;$i++) {
        $fields=$rows[$i].Split(',')
        $fields[4]=$effects[$i]
        $rows[$i]=$fields -join ','
    }
    $parts[7]=$rows -join ';'
    $parts -join '~'
}
$hits=@(0,0,0)
foreach ($seed in 1..100) {
    $picks=@()
    foreach ($mode in 0..2) {
        $r=[SlimeQuarto]::new($seed)
        foreach ($item in (ConvertFrom-Json $json)) {
            [void]$r.Add($item.nome,[string[]]$item.aparencia,[string[]]$item.efeitos)
        }
        if ($mode -eq 2) { $r.Load((Shuffle-Evidence $snapshot $seed)) }
        else { $r.Load($snapshot) }
        $r.AdvanceStudy($time,$true)
        if ($mode -eq 1) { $r.StudyInfluence=$false }
        $pick=$r.Choose()
        if ($mode -eq 0) {
            $baseline=$r.WithoutRecall
            if (($r.Recalled -join ',') -ne '3,1') { throw 'Episódios recuperados' }
        }
        if ($baseline -ne $r.WithoutRecall -or $r.Tries -ne 6) { throw 'Comparação alterou o sorteio ou executou o teste' }
        if ($pick -eq 13) { $hits[$mode]++ }
    }
}
"escolhas em 100 sementes: $hits"
Check 'evidência pertinente aumenta o retorno' ($hits[0] -gt $hits[1] -and $hits[0] -gt $hits[2])
$facts=@{hour=12;minute=10;hunger=70;stock=1;sleepy=0;free='brincar';study=$true}
Check 'fome não pesa: comer depende do gosto' ((Get-SlimeHomeWeights @{comer=1.0} $facts).comer -gt 5 -and (Get-SlimeHomeWeights @{} $facts).comer -eq 1)
$facts.hunger=0
Check 'lazer aceita o estudo' ((Get-SlimeHomePlan $facts).study)
Check 'repouso continua possível' ((Select-SlimeHomeActivity @{} '' 0 .8) -eq 'descansar')
Check 'vantagem no lazer' ((Select-SlimeHomeActivity @{} '' .65 .8) -eq 'brincar')
$resumed=0
foreach ($seed in 1..100) {
    $r=[SlimeQuarto]::new($seed)
    foreach ($item in (ConvertFrom-Json $json)) {
        [void]$r.Add($item.nome,[string[]]$item.aparencia,[string[]]$item.efeitos)
    }
    $r.Load($snapshot)
    $r.AdvanceStudy($time,$true)
    foreach ($turn in 1..3) {
        [void]$r.Opportunity()
        if ($r.Choose() -eq 13) { $resumed++; break }
    }
}
"retomadas em até três oportunidades: $resumed/100"

Check 'retomada em três oportunidades disponíveis' ($resumed -ge 80)
$changed=New-SlimeQuarto ($json.Replace('"gelou"','"brilhou"'))
$changed.Load($snapshot)
$changed.AdvanceStudy($time,$true)
[void]$changed.Do(3,1)
Check 'resultado contrário refuta a hipótese' ($changed.Studies[0].State -eq 'Refutado' -and $changed.Studies[0].FirstCheck -eq 7 -and $changed.RecallGain() -eq 0)
$bad=New-Room
$bad.Load($snapshot.Substring(0,$snapshot.Length-2))
Check 'fotografia truncada não modifica o quarto' ($bad.Tries -eq 0 -and -not $bad.CurrentStudy)
$expired=New-Room
Start-Question $expired
foreach ($i in 1..30) { [void]$expired.Do(8,3) }
Check 'perda da fonte encerra o estudo' (-not $expired.CurrentStudy -and $expired.Studies[0].State -eq 'Inconclusivo')
. "$root/slime-world.ps1"
. "$root/slime-data.ps1"
. "$root/slime-context.ps1"
function Send-SlimeSaid($line) {}; function Watch-SlimeOther($now) {}; function Get-SlimeOtherText { '' }
function Receive-SlimeGift {}
function Update-SlimeHomeThought($now) {}
$store=[IO.Directory]::CreateDirectory((Join-Path ([IO.Path]::GetTempPath()) ('slime-continuity-'+[guid]::NewGuid().ToString('N')))).FullName
$file=Join-Path $store 'world.json'
$xp=0
function Add-Experience([int]$amount) { $script:xp+=$amount }
function Save-World {
    $q.world.goals=$q.refuge.Goals.Save()
    $q.world.stories=$q.refuge.Goals.Stories.Save()
    $q.world.quarto=$q.quarto.Save()
    Write-SlimeFile $file (ConvertTo-Json $q.world -Compress)
}
function Open-WorldCopy([datetime]$clock) {
    $script:q=@{ world=Restore-SlimeWorld ([IO.File]::ReadAllText($file)); refuge=[SlimeRefuge]::new($clock)
        hunger=0; sleepy=0; quiet=$false; ctx='code'; st='idle'; x=100; h=0 }
    $q.refuge.Goals.Load($q.world.goals)
    $q.refuge.Goals.Stories.Load($q.world.stories,$clock)
    $q.refuge.Goals.Enabled=$q.world.investigate
    $null=Get-SlimeQuarto
}
try {
    $q=@{world=Restore-SlimeWorld ''; refuge=[SlimeRefuge]::new($time); hunger=0; sleepy=0; quiet=$false}
    $q.refuge.Goals.Enabled=$true
    $r=Get-SlimeQuarto
    Start-Question $r
    foreach ($i in 1..3) { [void]$r.Do(8,3) }
    Check 'registro da pergunta na memória' ($q.refuge.Goals.Stories.Count -eq 1)
    $view=@{playMs=0;visit=@{tried=$false;name='brincar';ticks=4}}
    foreach ($i in 1..100) {
        Step-SlimeQuarto $view
        if ($view.studyId) { break }
        $view.playMs=0
    }
    Check 'início do ensaio' ($view.studyId -eq 3 -and $r.CurrentStudy.State -eq 'Em execução')
    $q.hunger=75
    Step-SlimeQuarto $view 1500
    Step-SlimeQuarto $view 1500
    Check 'interrupção sem efeito nem XP' ($r.Tries -eq 6 -and $xp -eq 0 -and $r.CurrentStudy.State -eq 'Suspenso')
    Save-World
    Open-WorldCopy $time.AddHours(2)
    $r=$q.quarto
    Check 'sessão nova preserva condição e evidência' ($r.CurrentStudy.Id -eq 3 -and $r.StudyChoice -eq 13 -and $r.Tries -eq 6)
    $cv=@{Visibility='Visible'}
    $perch=@{On=$false}
    Set-SlimeWillPlan 'casa' $time
    Check 'plano identifica o estudo' ($context.origin -eq 'study' -and $context.studyId -eq 3)
    $q.hunger=80
    Step-SlimePlan $time
    Check 'plano perde validade quando a fome sobe' (-not $context.plan.Count)
    $q.hunger=0
    $view=@{playMs=3000;toy=3;verb=1}
    Step-SlimeQuarto $view
    Check 'observação independente em corpo seco' ($r.CurrentStudy.FirstCheck -eq 7 -and $r.CurrentStudy.NextBody -eq 1)
    Save-World
    Open-WorldCopy $time.AddHours(3)
    $r=$q.quarto
    Check 'efeito aplicado uma única vez' ($r.Tries -eq 7 -and $r.CurrentStudy.FirstCheck -eq 7 -and $r.StudyChoice -eq -1)
    # O calor é fornecido pela agenda do teste, fora da escolha do estudo.
    [void]$r.Do(0,1)
    Check 'oportunidade quente já disponível' ($r.StudyChoice -eq 13)
    [void]$r.Do(3,1)
    Check 'conclusão verificável' ($r.Studies[0].State -eq 'Confirmado' -and $r.Studies[0].SecondCheck -eq 9 -and $r.RecallGain() -eq 0)
    Save-World
    Open-WorldCopy $time.AddHours(4)
    Check 'conclusão e episódios persistem' ($q.quarto.Tries -eq 9 -and $q.refuge.Goals.Stories.Count -eq 2 -and -not $q.quarto.CurrentStudy)
    $r=New-Room
    foreach ($i in 1..100) {
        [void]$r.Do(9,0)
        if ($r.LastDiscovery) { throw 'Confirmação do ruído' }
    }
    Check 'caixa surpresa não garante descoberta' ($r.Tries -eq 100)
    $r=New-Room
    Start-Question $r
    $g=[SlimeGoals]::new($time)
    $g.Enabled=$true
    $g.AttachRoom($r)
    [void]$g.Change(8,'vetar')
    $q.quarto=$r
    $q.refuge=[SlimeRefuge]::new($time)
    $q.refuge.Goals.AttachRoom($r)
    Save-World
    Open-WorldCopy $time.AddHours(5)
    Check 'veto sobrevive ao reinício' ($q.quarto.Studies[0].State -eq 'Vetado' -and $q.quarto.StudyChoice -eq -1)
} finally {
    [IO.File]::Delete($file)
    [IO.Directory]::Delete($store)
}
