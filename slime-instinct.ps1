# A rede e o placar pertencem ao corpo. O placar de opiniões continua no cérebro Python.
$instinctFolder = Join-Path $PSScriptRoot 'cerebro\dados\redes'
$instinctFile = Join-Path $instinctFolder 'atual.bin'
$gateFile = Join-Path $instinctFolder 'placar.txt'
$instinct = $null
$instinctId = ''
$night = $null
$adjustBeforeSleep = $false
$reviewFile = Join-Path $instinctFolder 'revisao.txt'
$reviewReport = Join-Path $PSScriptRoot 'docs\medidas.md'
$review = $null
$reviewDay = [DateTime]::MinValue

function Save-SlimeReview {
    if (-not $review -or -not $review.Dirty) { return }
    [void][IO.Directory]::CreateDirectory($instinctFolder)
    Write-SlimeFile $reviewFile $review.Save()
    if ([IO.File]::Exists($reviewReport)) {
        $text = [IO.File]::ReadAllText($reviewReport)
        $start = '<!-- instinto:inicio -->'
        $end = '<!-- instinto:fim -->'
        $first = $text.IndexOf($start,[StringComparison]::Ordinal)
        $last = $text.IndexOf($end,[StringComparison]::Ordinal)
        if ($first -ge 0 -and $last -gt $first) {
            $body = $review.Markdown()
            $new = $text.Substring(0,$first+$start.Length) + "`n" + $body + "`n" + $text.Substring($last)
            if ($new -cne $text) { Write-SlimeFile $reviewReport $new $false }
        }
    }
    $review.Saved()
}

function Initialize-SlimeInstinct {
    if ($night) { $night.Stop() }
    $script:night = [SlimeNight]::new($momentFolder,$instinctFolder,$mind.Seed)
    $script:adjustBeforeSleep = $false
    $script:instinct = $null
    $script:instinctId = ''
    $gate = [SlimeGate]::new()
    $net = $null
    if ([IO.File]::Exists($instinctFile)) {
        try {
            $bytes = [IO.File]::ReadAllBytes($instinctFile)
            $net = [SlimeNet]::Parse($bytes)
            $script:instinctId = [Convert]::ToBase64String($bytes,$bytes.Length-32,32)
            if ([IO.File]::Exists($gateFile)) {
                $record = [IO.File]::ReadAllText($gateFile).Split([char[]]@(10),2)
                if ($record.Length -eq 2 -and $record[0] -ceq $instinctId) {
                    $saved = [SlimeGate]::Parse($record[1])
                    if ($saved -and $saved.Day -le [datetime]::UtcNow.Date) { $gate = $saved }
                    else { Add-SlimeDiary 'Placar do instinto inválido. A avaliação começou de novo.' }
                }
            }
            [void]$gate.Advance([DateTime]::UtcNow)
        } catch {
            $net = $null
            Add-SlimeDiary 'Não consegui carregar o instinto. Voltei às regras da versão 7.0.'
        }
    }
    $script:instinct = [SlimeInstinct]::new($mind,$net,$gate)
    for ($i=12; $i -lt 24; $i++) {
        if ($mind.MovementSince[$i] -gt 0) {
            $night.SetMovement($i,$mind.MovementSince[$i],$mind.MovementData[$i],$mind.Choices[$i].Dur)
            if ($net -and $mind.MovementSince[$i] -gt [IO.File]::GetLastWriteTimeUtc($instinctFile).Ticks) {
                $instinct.ClearMovement($i)
            }
        }
    }
    $script:review = $null
    if ($mind.Child) { $night.BeginFamily(($mind.Gen+1),[DateTime]::UtcNow,$instinct.CopyModel()) }
    elseif ([IO.File]::Exists((Join-Path $instinctFolder 'filho.bin'))) { $night.ClearFamily() }
    if ([IO.File]::Exists($reviewFile)) { $script:review = [SlimeReview]::Parse([IO.File]::ReadAllText($reviewFile)) }
    if (-not $review) { $script:review = [SlimeReview]::new([DateTime]::UtcNow) }
    $review.Watch($mind)
    $night.Review=$review
    if ($q.refuge) {
        $q.refuge.Goals.GoalAborted=[Delegate]::CreateDelegate([Action],$review,'GoalAborted')
    }
    $review.Attach($gate)
    $script:reviewDay = [DateTime]::MinValue
    if ($review.Stalled) { Stop-SlimeInstinctReview }
    else { $night.RestoreWorld($net) }
}

function Stop-SlimeInstinctReview {
    $night.Stop()
    $night.World = $null
    $script:instinct = [SlimeInstinct]::new($mind,$null,[SlimeGate]::new())
}

function Save-SlimeInstinct {
    Save-SlimeReview
    if ($instinct -and $instinct.HasModel) {
        Write-SlimeFile $gateFile ($instinctId + "`n" + $instinct.Gate.Save())
    }
}

function Reset-SlimeInstinct {
    if ($night) { $night.Stop() }
    if ([IO.Directory]::Exists($instinctFolder)) {
        [IO.File]::Delete($gateFile)
        [IO.File]::Delete($reviewFile)
        [IO.File]::Delete($instinctFile)
        [IO.File]::Delete((Join-Path $instinctFolder 'mundo.bin'))
        [IO.File]::Delete((Join-Path $instinctFolder 'noite.txt'))
        [IO.File]::Delete((Join-Path $instinctFolder 'filho.bin'))
        foreach ($path in [IO.Directory]::GetFiles($instinctFolder,'anterior-*.bin')) { [IO.File]::Delete($path) }
    }
    Initialize-SlimeInstinct
    $review.Observe([datetime]::UtcNow,$false)
    Save-SlimeReview
}

function Update-SlimeNight([double]$idleSeconds, [bool]$onPower) {
    if (-not $night -or $review.Stalled) { return }
    $night.Tick([datetime]::UtcNow,$idleSeconds,$onPower)
    $net = $night.TakeInstalled()
    if ($net) {
        # Uma continuação validada mantém a contagem. A reversão exige uma nova avaliação.
        $gate = if ($night.RolledBack) { [SlimeGate]::new() } else { $instinct.Gate }
        $bytes = $net.Save()
        $script:instinctId = [Convert]::ToBase64String($bytes,$bytes.Length-32,32)
        $script:instinct = [SlimeInstinct]::new($mind,$net,$gate)
        $review.Attach($gate)
        Save-SlimeInstinct
    }
}

function Get-SlimeBrainText {
    $energy = [int][math]::Round(100*$mind.Energy)
    $power = [Windows.Forms.SystemInformation]::PowerStatus
    $supply = if ($power.PowerLineStatus -eq 'Online') { 'Na tomada' } else { 'Sem alimentação confirmada' }
    $status = if ($review.Stalled) { 'Treino encerrado após seis semanas sem conquistar uma decisão.' }
              elseif ($night.Running) { 'Treinando em segundo plano.' }
              elseif ($night.LastDay -eq [datetime]::UtcNow.Date) { 'Avaliação de hoje concluída.' }
              else { 'O treino começa após dez minutos de ausência, com o computador na tomada.' }
    $lines = @("Energia do Slime: $energy% · $supply")
    $lines += "Desde a inicialização da revisão: $($review.Opportunities) oportunidades, $($review.Choices) escolhas, $($review.Executions) inícios, $($review.Blocked) bloqueios e $($review.Pauses) pausas."
    $lines += "Estimativas que mudaram o ato com a mesma regra de escolha: $($review.Decisive) de $($review.Compared) comparações."
    if ($q.claude -and $null -ne $q.fuel) { $lines += "Energia para conversar: $([int][math]::Round(100*$q.fuel))%" }
    $lines += @($status, '', 'Última noite', $night.Summary, '', (Get-SlimeInstinctText))
    $lines -join [Environment]::NewLine
}

function Open-SlimeBrainWindow {
    Open-SlimeText 'Cérebro do Slime' (Get-SlimeBrainText)
    $refresh = [Windows.Threading.DispatcherTimer]::new()
    $refresh.Interval = [TimeSpan]::FromSeconds(2)
    $refresh.Tag = $q.mindWindow.Content
    $refresh.Add_Tick({
        param($sender,$event)
        $text = Get-SlimeBrainText
        if ($sender.Tag.Text -cne $text) { $sender.Tag.Text = $text }
    })
    $q.mindWindow.Tag = $refresh
    $q.mindWindow.Add_Closed({ param($sender,$event) $sender.Tag.Stop(); $sender.Tag = $null })
    $refresh.Start()
}

function Get-SlimeInstinctText {
    $lines = @('Instinto local', '')
    if ($review.Stalled) { $lines += 'Seis semanas sem conquistar uma decisão. A versão 7.0 continua no comando.' }
    elseif (-not $instinct.HasModel) { $lines += 'Aguardando uma rede treinada. A versão 7.0 decide por enquanto.' }
    elseif (-not $instinct.Ready) { $lines += 'Aguardando o primeiro momento desta sessão.' }
    $gate = $instinct.Gate
    $names = @('Ações','Falas','Próxima situação','Saída e retorno')
    foreach ($head in 0..3) {
        $enabled = $gate.Rules($head)
        $owner = if ($enabled -and $instinct.Ready) { 'Instinto' } else { 'Versão 7.0' }
        $lines += ''; $lines += "$($names[$head]) · $owner"
        $lines += "Exemplos em dias fechados: $($gate.Total($head)) · Hoje: $($gate.Pending($head))"
        if ($gate.Total($head)) { $lines += ('Ganho médio sobre a versão 7.0: {0:N4}' -f $gate.Gain($head)) }
        if ($enabled) { $lines += "Dias seguidos de perda: $($gate.Streak($head)) de 3" }
        else { $lines += "Dias seguidos de ganho: $($gate.Streak($head)) de 7 · Exemplos: $($gate.Examples($head)) de 30" }
    }
    $lines -join [Environment]::NewLine
}
