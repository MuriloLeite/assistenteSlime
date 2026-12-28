# Tarefas e foco pertencem ao corpo. Os cálculos locais funcionam até sem Python.
function Initialize-SlimeTask($task, [DateTime]$now=[DateTime]::Now) {
    $today=$now.ToString('yyyyMMdd')
    if (-not $task.id) { $task | Add-Member NoteProperty id ([guid]::NewGuid().ToString('N')) -Force }
    $defaults=@{ criada=$today; previsto=0; gasto=0.0; adiada=0; adiadaAte=''; priority='Normal'
                 completed=$false; rewarded=[bool]$task.completed; completedDay='' }
    foreach ($k in $defaults.Keys) {
        if ($null -eq $task.$k) { $task | Add-Member NoteProperty $k $defaults[$k] -Force }
    }
    if (-not $task.atividade) { $task | Add-Member NoteProperty atividade $task.criada -Force }
}

function New-SlimeTask([string]$text, [string]$priority, [int]$minutes) {
    $task=[pscustomobject]@{id=[guid]::NewGuid().ToString('N');text=$text;priority=$priority;previsto=$minutes}
    Initialize-SlimeTask $task
    $task
}

function Get-SlimeTaskById([string]$id) {
    if ($id) { $q.tasks | Where-Object { $_.id -eq $id } | Select-Object -First 1 }
}

function Get-SlimeTaskFindings($task, [DateTime]$now=[DateTime]::Now) {
    if ($task.completed) { return }
    if ($task.adiada -ge 3) { "Adiada $($task.adiada) vezes" }
    $last=[datetime]::MinValue
    if ([datetime]::TryParseExact($task.atividade,'yyyyMMdd',[Globalization.CultureInfo]::InvariantCulture,
            [Globalization.DateTimeStyles]::None,[ref]$last)) {
        $days=($now.Date-$last).Days
        if ($days -ge 14) { "Sem avanço há $days dias" }
    }
    if ($task.previsto -gt 240) { 'Mais de 4 h previstas' }
}

function Get-SlimeTaskFactor {
    $ratios=@($q.tasks | Where-Object { $_.completed -and $_.previsto -gt 0 -and $_.gasto -gt 0 } |
        ForEach-Object { [double]$_.gasto / $_.previsto } | Sort-Object)
    if ($ratios.Count -lt 5) { return }
    $mid=[int][math]::Floor($ratios.Count/2)
    if ($ratios.Count%2) { return $ratios[$mid] }
    ($ratios[$mid-1]+$ratios[$mid])/2.0
}

function Get-SlimeTaskEstimate($minutes, $factor) {
    if ($minutes -gt 0 -and $factor -gt 0) { [math]::Max(1.0,[math]::Round($minutes*$factor,0,[MidpointRounding]::AwayFromZero)) }
}

# O marco e o acumulado são salvos juntos. Uma retomada ou segunda leitura não repete o trecho.
function Sync-SlimeTaskTime([DateTime]$now=[DateTime]::Now) {
    if (-not $q.taskFocusId -or $q.pomo -ne 'work' -or -not $q.taskFocusSince) { return }
    $until=[math]::Min($now.Ticks,$q.pEnd.Ticks)
    if ($until -le $q.taskFocusSince) { return }
    $task=Get-SlimeTaskById $q.taskFocusId
    if (-not $task -or $task.completed) { $q.taskFocusId=''; $q.taskFocusSince=0; return }
    $minutes=([timespan]::FromTicks($until-$q.taskFocusSince)).TotalMinutes
    $task.gasto=[math]::Round([double]$task.gasto+$minutes,6)
    $task.atividade=[datetime]::new($until).ToString('yyyyMMdd')
    $task.adiadaAte=''
    $q.taskFocusSince=$until
}

function Set-SlimeTaskLink([string]$id, [DateTime]$now=[DateTime]::Now) {
    Sync-SlimeTaskTime $now
    $q.taskFocusId=$id
    $q.taskFocusSince=if ($id -and $q.pomo -eq 'work') { $now.Ticks } else { 0 }
}

function Start-SlimeFocus([int]$minutes, [string]$id='') {
    $now=[DateTime]::Now
    Set-SlimeTaskLink '' $now
    $q.pomo='work'; $q.pWorkMinutes=$minutes; $q.cycleLeft=$q.cycleCount; $q.pEnd=$now.AddMinutes($minutes)
    Set-SlimeTaskLink $id $now
    Save-State; Update-Silence; Set-State 'focus'
    Refresh-Tasks
}

function Add-SlimeTaskSteps($task, $steps) {
    if (-not $task -or $task.completed -or $steps.Count -notin 2..8) { throw 'Proposta vencida.' }
    $start=$q.tasks.Count
    try {
        foreach ($step in $steps) {
            if ($step -isnot [string] -or -not $step.Trim() -or $step.Length -gt 200 -or $step -match '[\x00-\x1f]') { throw 'Passo inválido.' }
            $child=New-SlimeTask $step.Trim() $task.priority 0
            $child | Add-Member NoteProperty parentId $task.id
            [void]$q.tasks.Add($child)
        }
        Save-State
    } catch {
        $q.tasks.RemoveRange($start,$q.tasks.Count-$start)
        throw
    }
}

function Get-SlimeSelectedTask {
    if ($q.taskList.SelectedItem) { Get-SlimeTaskById $q.taskList.SelectedItem.Tag }
}

function Get-SlimeTaskMinutes($value) {
    $text=$value.Trim()
    if (-not $text) { return 0 }
    $n=Parse-Minutes $text
    if ($null -eq $n -or $n -lt 1 -or $n -gt 525600) { throw 'Use de 1 a 525600 minutos, por exemplo 45 ou 1h30. Deixe em branco para não estimar.' }
    [int][math]::Ceiling($n)
}

function Update-SlimeEstimate {
    $ui=$q.taskUI
    if (-not $ui) { return }
    $ui.hint.Text=''
    $task=Get-SlimeSelectedTask
    try {
        $minutes=if ($task -and -not $ui.description.Text.Trim() -and -not $ui.minutes.Text.Trim()) { Get-SlimeTaskMinutes $ui.edit.Text } else { Get-SlimeTaskMinutes $ui.minutes.Text }
    } catch { return }
    $suggested=Get-SlimeTaskEstimate $minutes $ui.factor
    if ($suggested) {
        $ui.hint.Text="Histórico: $suggested min para $minutes min previstos (mediana ×$([math]::Round($ui.factor,2)))."
    } elseif ($null -eq $ui.factor) {
        $ui.hint.Text='Após 5 conclusões com previsão e foco medido, sugiro um prazo.'
    }
}

function Update-SlimeTaskSelection {
    $ui=$q.taskUI
    if (-not $ui) { return }
    $task=Get-SlimeSelectedTask
    $open=$task -and -not $task.completed
    foreach ($button in $ui.link,$ui.postpone,$ui.edit,$ui.apply,$ui.divide) { $button.IsEnabled=$open }
    $ui.toggle.IsEnabled=[bool]$task
    $ui.toggle.Content=if ($task.completed) { 'Reabrir' } else { 'Concluir' }
    if (-not $ui.edit.IsKeyboardFocusWithin -or $ui.edit.Tag -ne $task.id) {
        $ui.edit.Tag=$task.id
        $ui.edit.Text=if ($task.previsto) { [string]$task.previsto } else { '' }
    }
    $ui.link.Content=if ($open -and $q.taskFocusId -eq $task.id) { 'Desvincular foco' }
        elseif ($q.pomo -in 'work','break','paused') { 'Vincular ao foco' }
        else { "Focar $($q.focusDefaultMinutes) min" }
    $ui.divide.IsEnabled=$open -and -not $ui.request
    $ui.now.IsEnabled=(-not $ui.request -and $ui.available)
    Update-SlimeEstimate
}

function Get-SlimeSortedTasks {
    $today=[DateTime]::Today.ToString('yyyyMMdd')
    $sort=@('completed',@{Expression={ $_.adiadaAte -gt $today }},@{Expression={ switch ($_.priority) {'Alta' {0} 'Normal' {1} default {2}} }})
    $q.tasks | Sort-Object -Property $sort
}

function Refresh-Tasks([string]$selectId='') {
    if (-not $q.taskList) { return }
    $ui=$q.taskUI
    if (-not $selectId) { $selectId=$q.taskList.SelectedItem.Tag }
    $today=[DateTime]::Today.ToString('yyyyMMdd')
    $ui.factor=Get-SlimeTaskFactor
    $ui.available=$false
    $ui.refreshing=$true
    $q.taskList.Items.Clear()
    $visible = if ($q.taskManual) { $q.tasks } else { Get-SlimeSortedTasks }
    foreach ($task in $visible) {
        $row=[Windows.Controls.ListBoxItem]::new(); $row.Tag=$task.id
        $row.HorizontalContentAlignment='Stretch'; $row.Padding=[Windows.Thickness]::new(8,5,8,5)
        $body=[Windows.Controls.StackPanel]::new(); $row.Content=$body
        if (-not $task.completed -and $task.adiadaAte -le $today) { $ui.available=$true }
        $status=if ($task.completed) {'✓ Concluída'} elseif ($q.taskFocusId -eq $task.id) { "● Foco · $($task.priority)" } else {$task.priority}
        $title=New-SlimeLabel "$status  ·  $($task.text)" 14 '#30253E' $true
        [void]$body.Children.Add($title)
        $minutes=if ($task.previsto) {"$($task.previsto) min previstos"} else {'Sem previsão'}
        $spent=if ($task.gasto -gt 0 -and $task.gasto -lt 1) {'<1'} else {[math]::Round($task.gasto,1)}
        $info="$minutes  ·  $spent min de foco"
        $row.ToolTip='Criada em '+[datetime]::ParseExact($task.criada,'yyyyMMdd',$null).ToString('dd/MM/yyyy')+"  ·  Adiamentos: $($task.adiada)"
        if (-not $task.completed -and $task.adiadaAte -gt $today) {
            $info+='  ·  Adiada para '+[DateTime]::ParseExact($task.adiadaAte,'yyyyMMdd',$null).ToString('dd/MM')
        }
        [void]$body.Children.Add((New-SlimeLabel $info 12 '#61576F'))
        $warnings=@(Get-SlimeTaskFindings $task)
        if ($warnings.Count) { [void]$body.Children.Add((New-SlimeLabel ($warnings -join '  ·  ') 12 '#93421B' $true)) }
        [void]$q.taskList.Items.Add($row)
        if ($task.id -eq $selectId) { $q.taskList.SelectedItem=$row }
    }
    $ui.refreshing=$false
    if (-not $q.taskList.SelectedItem -and $q.taskList.Items.Count) { $q.taskList.SelectedIndex=0 }
    Update-SlimeTaskSelection
    if ($q.taskList.SelectedItem) { $q.taskList.ScrollIntoView($q.taskList.SelectedItem) }
}

function Invoke-SlimeTaskChange([string]$action) {
    $ui=$q.taskUI
    $task=Get-SlimeSelectedTask
    if ($action -ne 'add' -and (-not $task -or ($task.completed -and $action -ne 'toggle'))) { return }
    $now=[DateTime]::Now
    Sync-SlimeTaskTime $now
    $ui.status.Text=''
    $old=@{}
    foreach ($key in 'xp','lvl','taskFocusId','taskFocusSince','pomo','cycleLeft','pEnd','pWorkMinutes') { $old[$key]=$q[$key] }
    $before=if ($task) { $task.psobject.Copy() }
    $size=$q.tasks.Count
    try {
        switch ($action) {
            'add' {
                $text=$ui.description.Text.Trim()
                if (-not $text) { throw 'Escreva a tarefa primeiro.' }
                $task=New-SlimeTask $text ([string]$ui.priority.SelectedItem) (Get-SlimeTaskMinutes $ui.minutes.Text)
                [void]$q.tasks.Add($task)
            }
            'estimate' { $task.previsto=Get-SlimeTaskMinutes $ui.edit.Text }
            'postpone' {
                $day=$now.Date
                if ($task.adiadaAte -gt $day.ToString('yyyyMMdd')) { $day=[DateTime]::ParseExact($task.adiadaAte,'yyyyMMdd',$null) }
                $task.adiadaAte=$day.AddDays(1).ToString('yyyyMMdd'); $task.adiada++
                if ($q.taskFocusId -eq $task.id) { Set-SlimeTaskLink '' $now }
            }
            'link' {
                if ($q.pomo -notin 'work','break','paused') {
                    Start-SlimeFocus $q.focusDefaultMinutes $task.id
                    return
                }
                $id=if ($q.taskFocusId -eq $task.id) { '' } else { $task.id }
                Set-SlimeTaskLink $id $now
            }
            'toggle' {
                if ($q.taskFocusId -eq $task.id) { Set-SlimeTaskLink '' $now }
                $task.completed=-not $task.completed
                $task.completedDay=if ($task.completed) { $now.ToString('yyyyMMdd') } else { '' }
                $task.atividade=$now.ToString('yyyyMMdd'); $task.adiadaAte=''
                if ($task.completed -and -not $task.rewarded) { $task.rewarded=$true; $q.xp+=5; $q.lvl=Get-Lvl }
            }
        }
        Save-State
    } catch {
        foreach ($k in $old.Keys) { $q[$k]=$old[$k] }
        if ($size -lt $q.tasks.Count) { $q.tasks.RemoveAt($size) }
        if ($before) {
            $original=Get-SlimeTaskById $before.id
            foreach ($prop in $before.psobject.Properties) { $original.($prop.Name)=$prop.Value }
        }
        Update-Silence
        $ui.status.Text="Não consegui salvar. $($_.Exception.Message)"
        return
    }
    if ($action -eq 'add') { $ui.description.Clear(); $ui.minutes.Clear() }
    if ($action -eq 'toggle' -and $task.completed) { Say 'Tarefa concluída. Uma a menos.' 180 1 }
    Refresh-Tasks $task.id
}

function Test-SlimeTaskAccess {
    $brain.ready -and $brain.channel -and $q.claude -and -not $q.dormindo -and $q.privacidade -eq 'aberto' -and $cv.Visibility -ne 'Collapsed'
}

function Clear-SlimeTaskProposal {
    if (-not $q.taskUI) { return }
    $q.taskUI.request=$null; $q.taskUI.proposal=$null
    $q.taskUI.preview.Visibility='Collapsed'
    $q.taskUI.status.Text=''
    Update-SlimeTaskSelection
}

function Request-SlimeTaskHelp([string]$action) {
    $ui=$q.taskUI
    if ($ui.request) { return }
    Clear-SlimeTaskProposal
    if (-not (Test-SlimeTaskAccess)) {
        $ui.status.Text='A consulta envia tarefas ao Claude. Requer cérebro ativo, Claude ligado e privacidade aberta.'
        return
    }
    if ($action -eq 'dividir') { $items=@(Get-SlimeSelectedTask) }
    else {
        $today=[datetime]::Today.ToString('yyyyMMdd')
        $items=@($q.tasks | Where-Object { -not $_.completed -and $_.adiadaAte -le $today })
    }
    if (-not $items.Count -or -not $items[0] -or $items[0].completed) { $ui.status.Text='Escolha uma tarefa pendente de hoje.'; return }
    if ($items.Count -gt 100) { $ui.status.Text='A consulta aceita até 100 tarefas por vez.'; return }
    $data=@(foreach ($task in $items) {
        @{texto=[string]$task.text;prioridade=[string]$task.priority;previsto=$task.previsto;gasto=[math]::Round($task.gasto,1)}
    })
    $id=[guid]::NewGuid().ToString('N')
    $message=@{tipo='trabalho';acao=$action;id=$id}
    if ($action -eq 'dividir') { $message.tarefa=$data[0] } else { $message.tarefas=$data }
    if ([Text.Encoding]::UTF8.GetByteCount((ConvertTo-Json -InputObject $message -Compress -Depth 4)) -gt 60000) {
        $ui.status.Text='A lista é grande demais para o canal. Reduza as tarefas pendentes.'; return
    }
    $ui.request=@{id=$id;action=$action;items=$items;until=[datetime]::Now.AddSeconds(90)}
    $ui.status.Text='Consultando o Claude…'; $ui.divide.IsEnabled=$false; $ui.now.IsEnabled=$false
    Send-Brain $message
}

function Receive-SlimeTaskHelp($m) {
    $ui=$q.taskUI
    $pending=$ui.request
    if (-not $pending -or $pending.id -ne $m.id -or $pending.action -ne $m.acao) { return }
    Clear-SlimeTaskProposal
    if (-not (Test-SlimeTaskAccess)) { $ui.status.Text='A permissão mudou. Descartei a resposta.'; return }
    if ($m.falha) { $ui.status.Text=[string]$m.falha; return }
    if ($m.acao -eq 'agora') {
        if ($m.numero -lt 1 -or $m.numero -gt $pending.items.Count) { return }
        $task=$pending.items[$m.numero-1]
        if ($task.completed -or $task.adiadaAte -gt [DateTime]::Today.ToString('yyyyMMdd')) {
            $ui.status.Text='A lista mudou. Peça uma nova sugestão.'; return
        }
        Refresh-Tasks $task.id
        $ui.status.Text="Para agora: $($task.text) · $($m.motivo)"
        return
    }
    $task=$pending.items[0]
    if ($task.completed -or -not (Get-SlimeTaskById $task.id)) { $ui.status.Text='Essa tarefa já saiu das pendências.'; return }
    if (@($m.passos).Count -notin 2..8) { $ui.status.Text='Proposta incompleta. Descartei.'; return }
    $ui.proposal=@{id=$task.id;steps=@($m.passos)}
    $ui.previewText.Text=("Passos para «$($task.text)»" + [Environment]::NewLine + '• ' + ($ui.proposal.steps -join ([Environment]::NewLine+'• ')))
    $ui.preview.Visibility='Visible'
}

function Confirm-SlimeTaskSteps {
    $ui=$q.taskUI
    if (-not $ui.proposal) { return }
    $task=Get-SlimeTaskById $ui.proposal.id
    try { Add-SlimeTaskSteps $task $ui.proposal.steps }
    catch { $ui.status.Text='Não salvei os passos. Confira se a tarefa continua aberta.'; return }
    Clear-SlimeTaskProposal
    Refresh-Tasks $task.id
    $ui.status.Text='Passos adicionados. A tarefa original continua aberta.'
}

function Open-Tasks {
    if ($q.taskWindow) { [void]$q.taskWindow.Activate(); return }
    Sync-SlimeTaskTime
    $d=[Windows.Window]::new(); $d.Title='Tarefas do dia'; $d.Width=690; $d.Height=640
    $d.WindowStartupLocation='CenterScreen'; $d.Background=Brush '#F7F5FB'
    $d.MaxHeight=[math]::Max(340,[Windows.SystemParameters]::WorkArea.Height-26)
    $d.MaxWidth=[Windows.SystemParameters]::WorkArea.Width; $d.MinWidth=415
    $panel=[Windows.Controls.DockPanel]::new(); $panel.Margin=[Windows.Thickness]::new(16)
    $top=[Windows.Controls.StackPanel]::new(); $bottom=[Windows.Controls.StackPanel]::new()
    [Windows.Controls.DockPanel]::SetDock($top,'Top'); [Windows.Controls.DockPanel]::SetDock($bottom,'Bottom')
    [void]$panel.Children.Add($top); [void]$panel.Children.Add($bottom)
    $q.taskUI=@{}; $ui=$q.taskUI
    [void]$top.Children.Add((New-SlimeLabel 'Nova tarefa' 16 '#30253E' $true))
    $ui.description=[Windows.Controls.TextBox]::new(); $ui.description.MaxLength=200
    $ui.description.Margin=[Windows.Thickness]::new(0,6,0,4); $ui.description.Padding=[Windows.Thickness]::new(7)
    [void]$top.Children.Add($ui.description)
    $entry=[Windows.Controls.WrapPanel]::new(); [void]$top.Children.Add($entry)
    $ui.priority=[Windows.Controls.ComboBox]::new(); $ui.priority.MinWidth=90; $ui.priority.ToolTip='Prioridade'
    foreach ($label in 'Alta','Normal','Baixa') { [void]$ui.priority.Items.Add($label) }
    $ui.priority.SelectedIndex=1; $ui.priority.Padding=[Windows.Thickness]::new(6)
    [void]$entry.Children.Add($ui.priority)
    $edit=[Windows.Controls.WrapPanel]::new(); $actions=[Windows.Controls.WrapPanel]::new()
    [void]$bottom.Children.Add($edit); [void]$bottom.Children.Add($actions)
    foreach ($k in 'minutes','edit') {
        $line=if ($k -eq 'minutes') {$entry} else {$edit}
        $caption=if ($k -eq 'minutes') {'Previsão (min)'} else {'Alterar previsão (min)'}
        $label=New-SlimeLabel $caption 13; $label.VerticalAlignment='Center'; $label.Margin=[Windows.Thickness]::new(9,0,6,0)
        [void]$line.Children.Add($label)
        $box=[Windows.Controls.TextBox]::new(); $box.Width=80; $box.Padding=[Windows.Thickness]::new(6)
        $box.ToolTip='Ex.: 45 ou 1h30. Em branco = sem previsão.'; $box.MaxLength=22
        $box.Add_TextChanged({ if (-not $q.taskUI.refreshing) { Update-SlimeEstimate } })
        $ui[$k]=$box; [void]$line.Children.Add($box)
    }
    $ui.hint=New-SlimeLabel '' 12 '#605573'; $ui.hint.Margin=[Windows.Thickness]::new(0,4,0,10)
    [void]$top.Children.Add($ui.hint)
    $ai=[Windows.Controls.WrapPanel]::new(); [void]$bottom.Children.Add($ai)
    $warning=New-SlimeLabel 'Claude · só ao clicar' 12 '#61576F'
    $warning.VerticalAlignment='Center'; $warning.Margin=[Windows.Thickness]::new(0,0,10,0); [void]$ai.Children.Add($warning)
    $ui.status=New-SlimeLabel '' 13 '#683D63' $true; [void]$bottom.Children.Add($ui.status)
    $ui.preview=[Windows.Controls.StackPanel]::new(); $ui.preview.Visibility='Collapsed'
    $scroll=[Windows.Controls.ScrollViewer]::new(); $scroll.MaxHeight=125; $scroll.VerticalScrollBarVisibility='Auto'
    $ui.previewText=New-SlimeLabel '' 13; $scroll.Content=$ui.previewText
    $answer=[Windows.Controls.WrapPanel]::new()
    [void]$ui.preview.Children.Add($scroll); [void]$ui.preview.Children.Add($answer); [void]$bottom.Children.Add($ui.preview)
    foreach ($spec in @(
        @('add','Adicionar tarefa',$entry),@('apply','Salvar previsão',$edit),
        @('toggle','Concluir',$actions),@('postpone','Adiar +1 dia',$actions),@('link','Focar',$actions),
        @('divide','Dividir em passos',$ai),@('now','Uma para agora',$ai),
        @('yes','Sim, adicionar passos',$answer),@('no','Descartar',$answer)
    )) {
        $btn=New-SlimeButton $spec[1]; $btn.Margin=[Windows.Thickness]::new(0,5,6,3)
        $ui[$spec[0]]=$btn; [void]$spec[2].Children.Add($btn)
    }
    $ui.add.Background=Brush '#C8F1E3'; $ui.link.Background=Brush '#C8F1E3'
    $ui.add.Add_Click({ Invoke-SlimeTaskChange 'add' })
    $ui.description.Add_KeyDown({ param($sender,$event) if ($event.Key -eq 'Return') { $event.Handled=$true; Invoke-SlimeTaskChange 'add' } })
    $ui.apply.Add_Click({ Invoke-SlimeTaskChange 'estimate' })
    $ui.toggle.Add_Click({ Invoke-SlimeTaskChange 'toggle' })
    $ui.postpone.Add_Click({ Invoke-SlimeTaskChange 'postpone' })
    $ui.link.Add_Click({ Invoke-SlimeTaskChange 'link' })
    $ui.divide.ToolTip='Envia somente a tarefa selecionada ao Claude. Você revisa os passos antes de adicionar.'
    $ui.now.ToolTip='Envia até 100 tarefas abertas e disponíveis hoje ao Claude. Só seleciona uma na lista.'
    $ui.divide.Add_Click({ Request-SlimeTaskHelp 'dividir' })
    $ui.now.Add_Click({ Request-SlimeTaskHelp 'agora' })
    $ui.yes.Add_Click({ Confirm-SlimeTaskSteps })
    $ui.no.Add_Click({ Clear-SlimeTaskProposal })
    $list=[Windows.Controls.ListBox]::new(); $list.HorizontalContentAlignment='Stretch'
    $list.SetValue([Windows.Controls.ScrollViewer]::HorizontalScrollBarVisibilityProperty,[Windows.Controls.ScrollBarVisibility]::Disabled)
    $list.BorderBrush=Brush '#DACFE8'; $list.Margin=[Windows.Thickness]::new(0,0,0,7)
    $list.Add_SelectionChanged({ if (-not $q.taskUI.refreshing) { Update-SlimeTaskSelection } })
    $q.taskList=$list; [void]$panel.Children.Add($list)
    $d.Add_Closed({ $q.taskWindow=$null; $q.taskList=$null; $q.taskUI=$null })
    $d.Content=$panel; $q.taskWindow=$d; Refresh-Tasks; $d.Show(); [void]$ui.description.Focus()
}
