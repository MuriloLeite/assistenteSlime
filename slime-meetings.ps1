# Reuniões locais. A hora do aviso pode mudar ao adiar; o início da reunião é originalDue.
function Test-SlimeMeeting([string]$text) {
    $text -match '(?<![\p{L}\p{N}_])(?:reuni[aã]o|call|daily|(?<!:)1:1(?!:\d))(?![\p{L}\p{N}_])'
}

function Get-SlimeMeetingOccurrence($item) {
    $start=$item.originalDue
    $minutes=if ($item.minutes) { $item.minutes } else { 30 }
    @{id=$item.id; title=$item.text; name=((Fold-Text $item.text).Trim() -replace '\s+',' ')
      start=$start; end=$start.AddMinutes($minutes); minutes=$minutes}
}

function Get-SlimeMeetings($items) {
    foreach ($item in $items) {
        if ($item.status -notin 'completed','cancelled' -and (Test-SlimeMeeting $item.text)) {
            Get-SlimeMeetingOccurrence $item
        }
    }
}

function Get-SlimeMeetingFindings($items) {
    $found=@{}
    $events=@(Get-SlimeMeetings $items | Sort-Object { $_.start })
    for ($i=0;$i -lt $events.Count;$i++) {
        $a=$events[$i]
        for ($j=$i+1;$j -lt $events.Count;$j++) {
            $b=$events[$j]; $gap=($b.start-$a.end).TotalMinutes
            if ($gap -gt 10) { break }
            $label=if ($gap -lt 0) { 'Conflito' } else { 'Colada' }
            foreach ($pair in @(@($a,$b),@($b,$a))) {
                $other=$pair[1]
                $message="$label · $($other.start.ToString('HH:mm')) $($other.title)"
                $key=$pair[0].id
                if (-not $found[$key] -or ($label -eq 'Conflito' -and $found[$key] -notlike 'Conflito*')) {
                    $found[$key]=$message
                }
            }
        }
    }
    $found
}

function Get-SlimeMeetingBrief($item) {
    $event=Get-SlimeMeetingOccurrence $item
    $cut=$event.start.Ticks; $previous=0L
    $open=@()
    foreach ($r in $rem) {
        if ($r.status -eq 'cancelled') { continue }
        if ($r.originalDue.Ticks -lt $cut -or $r.lastMeeting) {
            if ((Test-SlimeMeeting $r.text) -and ((Fold-Text $r.text).Trim() -replace '\s+',' ') -eq $event.name) {
                foreach ($ticks in $r.originalDue.Ticks,$r.lastMeeting) {
                    if ($ticks -lt $cut -and $ticks -gt $previous) { $previous=$ticks }
                }
            }
        }
        if ($r.meetingName -eq $event.name -and $r.meetingAt -lt $cut) {
            $previous=[math]::Max([long]$previous,[long]$r.meetingAt)
            if ($r.status -ne 'completed') { $open+=$r }
        }
    }
    foreach ($task in $q.tasks) {
        if ($task.meetingName -eq $event.name -and $task.meetingAt -lt $cut) {
            $previous=[math]::Max([long]$previous,[long]$task.meetingAt)
            if (-not $task.completed) { $open+=$task }
        }
    }
    $pending=@($open | Where-Object { $_.meetingAt -eq $previous } | ForEach-Object { $_.text })
    $question=if ($pending.Count) { 'O que ainda falta resolver e quem vai cuidar disso?' } else { 'Que decisão precisa sair desta conversa?' }
    @{event=$event; pending=$pending; question=$question}
}

function Update-SlimeMeetingBriefs([DateTime]$now) {
    $cards=@(foreach ($item in $rem) {
        if ($item.status -notin 'scheduled','snoozed' -or $item.originalDue -le $now -or
            $item.originalDue -gt $now.AddMinutes(10) -or $item.preparedAt -eq $item.originalDue.Ticks) { continue }
        if (Test-SlimeMeeting $item.text) { Get-SlimeMeetingBrief $item }
    })
    if (-not $cards.Count) { return }
    Show-SlimeBriefs $cards
    foreach ($card in $cards) {
        $source=$rem | Where-Object { $_.id -eq $card.event.id } | Select-Object -First 1
        $source.preparedAt=$card.event.start.Ticks
    }
    Save-SlimeReminders $remFile $rem
}

function Update-SlimeMeetingSession([DateTime]$now) {
    if (-not $q.observeWindow) { $q.meetingSession=$null; $q.meetingReview=$null; return }
    if ($q.ctx -eq 'meet') {
        if (-not $q.meetingSession) {
            $events=@(Get-SlimeMeetings $rem | Where-Object { $_.start -le $now.AddMinutes(10) -and $_.end -gt $now } |
                Sort-Object { [math]::Abs(($_.start-$now).TotalSeconds) })
            $q.meetingSession=@{since=$now; events=$events}
        }
        return
    }
    $session=$q.meetingSession
    if (-not $session) { return }
    $q.meetingSession=$null
    if (($now-$session.since).TotalMinutes -lt 10) { return }
    $events=@(foreach ($event in $session.events) {
        $current=$rem | Where-Object { $_.id -eq $event.id } | Select-Object -First 1
        if ($current -and $current.status -ne 'cancelled' -and
            ($current.originalDue -eq $event.start -or $current.lastMeeting -eq $event.start.Ticks)) { $event }
    })
    if ($session.events.Count -and -not $events.Count) { return }
    if (-not $events.Count) {
        $events=@(@{title='Reunião sem lembrete';name='';start=$session.since;id=''})
    }
    $q.meetingReview=@{events=$events;until=$now.AddMinutes(10)}
}

function Save-SlimeDecision($event, [string]$text, [string]$kind, [string]$when, [bool]$confirmed) {
    if (-not $confirmed) { return }
    $text=$text.Trim()
    if (-not $text -or $text.Length -gt 200 -or $text -match '[\x00-\x1f]') { throw 'Digite uma decisão de até 200 caracteres, em uma linha.' }
    if ($kind -eq 'task') {
        $task=New-SlimeTask $text 'Normal' 0
        $task | Add-Member NoteProperty meetingName $event.name
        $task | Add-Member NoteProperty meetingAt $event.start.Ticks
        [void]$q.tasks.Add($task)
        try { Save-State } catch { $q.tasks.Remove($task); throw }
        Refresh-Tasks $task.id
    } elseif ($kind -eq 'reminder') {
        $due=Resolve-DueText $when
        if (-not $due -or $due -le [datetime]::Now) { throw 'Indique um horário futuro. Ex.: amanhã às 9h.' }
        $new=New-SlimeReminder $due $text 'scheduled' 'none'
        $new.meetingName=$event.name; $new.meetingAt=$event.start.Ticks
        [void]$rem.Add($new)
        try { Save-SlimeReminders $remFile $rem } catch { $rem.Remove($new); throw }
        Refresh-Agenda
    } else { throw 'Escolha tarefa ou lembrete.' }
}

function New-SlimeMeetingPanel([string]$title) {
    $window=[Windows.Window]::new()
    $window.Title="Slime · $title"; $window.Width=400; $window.SizeToContent='Height'
    $window.ShowActivated=$false; $window.Topmost=$true; $window.ResizeMode='NoResize'
    $window.WindowStartupLocation='Manual'; $window.Background=Brush '#F5F0FA'
    $area=[Windows.SystemParameters]::WorkArea
    $window.Width=[math]::Min($window.Width,$area.Width-12)
    $window.MaxHeight=[math]::Min(520,$area.Height-24)
    $window.Left=$area.Right-$window.Width-12
    $window.Top=$area.Top+12
    $scroll=[Windows.Controls.ScrollViewer]::new(); $scroll.VerticalScrollBarVisibility='Auto'
    $body=[Windows.Controls.StackPanel]::new(); $body.Margin=[Windows.Thickness]::new(14)
    $scroll.Content=$body; $window.Content=$scroll
    [void]$body.Children.Add((New-SlimeLabel $title 20 '#392856' $true))
    @{window=$window;body=$body}
}

function Show-SlimeBriefs($cards) {
    if (-not $q.meetingBrief) {
        $ui=New-SlimeMeetingPanel 'Antes da reunião'
        $ui.cards=[Collections.ArrayList]::new()
        $ui.window.Add_Closed({$q.meetingBrief=$null})
        $q.meetingBrief=$ui
    }
    $ui=$q.meetingBrief
    foreach ($card in $cards) {
        $occ=$card.event
        $stack=[Windows.Controls.StackPanel]::new()
        $subject=$occ.start.ToString('HH:mm')+'  ·  '+$occ.title
        [void]$stack.Children.Add((New-SlimeLabel $subject 15 '#33274A' $true))
        $pending=if ($card.pending.Count) { 'Pendências da última: '+($card.pending -join ' · ') } else { 'Sem pendências registradas da última reunião.' }
        [void]$stack.Children.Add((New-SlimeLabel $pending 13 '#60516F'))
        $question=New-SlimeLabel $card.question 14 '#185D50' $true
        $question.Margin=[Windows.Thickness]::new(0,8,0,0); [void]$stack.Children.Add($question)
        $box=New-SlimeCard $stack; $box.Margin=[Windows.Thickness]::new(0,10,0,0)
        [void]$ui.body.Children.Add($box)
        [void]$ui.cards.Add(@{event=$occ;box=$box})
    }
    if (-not $ui.window.IsVisible) { $ui.window.Show() }
}

function Show-SlimeDecision($review) {
    $ui=New-SlimeMeetingPanel 'O que ficou decidido?'
    $ui.events=$review.events; $ui.eventsList=[Windows.Controls.ComboBox]::new()
    foreach ($occ in $review.events) { [void]$ui.eventsList.Items.Add($occ.start.ToString('HH:mm')+' · '+$occ.title) }
    $ui.eventsList.SelectedIndex=0; $ui.eventsList.IsEnabled=$review.events.Count -gt 1
    $ui.line=[Windows.Controls.TextBox]::new(); $ui.line.MaxLength=200
    $ui.type=[Windows.Controls.ComboBox]::new()
    foreach ($choice in 'Tarefa','Lembrete') { [void]$ui.type.Items.Add($choice) }
    $ui.type.SelectedIndex=0
    $ui.when=[Windows.Controls.TextBox]::new(); $ui.when.Text='amanhã às 9h'
    foreach ($field in @(@('Reunião',$ui.eventsList),@('Decisão em uma linha',$ui.line),@('Criar como',$ui.type),@('Quando',$ui.when))) {
        $label=New-SlimeLabel $field[0] 13 '#392856' $true
        $label.Margin=[Windows.Thickness]::new(0,9,0,4)
        $field[1].Padding=[Windows.Thickness]::new(6)
        [Windows.Automation.AutomationProperties]::SetName($field[1],$field[0])
        [void]$ui.body.Children.Add($label); [void]$ui.body.Children.Add($field[1])
    }
    $ui.whenLabel=$label; $ui.whenLabel.Visibility='Collapsed'; $ui.when.Visibility='Collapsed'
    $ui.type.Add_SelectionChanged({
        $ui=$q.meetingDecision
        $ui.whenLabel.Visibility=$ui.when.Visibility=if ($ui.type.SelectedIndex -eq 1) { 'Visible' } else { 'Collapsed' }
    })
    $ui.error=New-SlimeLabel '' 13 '#802944'; [void]$ui.body.Children.Add($ui.error)
    $actions=[Windows.Controls.WrapPanel]::new(); $actions.Margin=[Windows.Thickness]::new(0,10,0,0)
    $ui.cancel=New-SlimeButton 'Dispensar'; $ui.cancel.Margin=[Windows.Thickness]::new(0,0,8,0)
    $ui.save=New-SlimeButton 'Confirmar criação'; $ui.save.Background=Brush '#C8F1E3'
    $ui.cancel.Add_Click({ $q.meetingDecision.window.Close() })
    $ui.save.Add_Click({
        $ui=$q.meetingDecision
        if (-not $ui -or $ui.busy) { return }
        $ui.busy=$true
        try {
            $occ=$ui.events[$ui.eventsList.SelectedIndex]
            $kind=if ($ui.type.SelectedIndex -eq 0) {'task'} else {'reminder'}
            Save-SlimeDecision $occ $ui.line.Text $kind $ui.when.Text $true
            $ui.window.Close()
        } catch { $ui.error.Text=$_.Exception.Message; $ui.busy=$false }
    })
    [void]$actions.Children.Add($ui.cancel); [void]$actions.Children.Add($ui.save); [void]$ui.body.Children.Add($actions)
    $ui.window.Add_Closed({$q.meetingDecision=$null})
    $q.meetingDecision=$ui; $ui.window.Show()
}

function Close-SlimeMeetingPanels {
    if ($q.meetingBrief) { $q.meetingBrief.window.Close() }
    if ($q.meetingDecision) { $q.meetingDecision.window.Close() }
}

function Update-SlimeMeetings([DateTime]$now) {
    Update-SlimeMeetingSession $now
    if ($q.quiet -or $cv.Visibility -eq 'Collapsed' -or $q.ctx -eq 'meet') {
        if ($q.meetingBrief) { $q.meetingBrief.window.Close() }
        return
    }
    if ($q.meetingBrief) {
        $ui=$q.meetingBrief
        foreach ($card in @($ui.cards)) {
            if ($now -ge $card.event.start -or -not ($rem | Where-Object {
                $_.id -eq $card.event.id -and $_.originalDue -eq $card.event.start -and $_.status -in 'scheduled','snoozed'
            } | Select-Object -First 1)) {
                $ui.body.Children.Remove($card.box); $ui.cards.Remove($card)
            }
        }
        if (-not $ui.cards.Count) { $ui.window.Close() }
    }
    if ($q.meetingReview -and $now -gt $q.meetingReview.until) { $q.meetingReview=$null }
    if ($q.asking -or $q.drag -or ($q.agenda -and $q.agenda.OwnedWindows.Count) -or $q.meetingDecision) { return }
    if ($rem.Count) { Update-SlimeMeetingBriefs $now }
    if ($q.meetingReview -and -not $q.meetingBrief) {
        Show-SlimeDecision $q.meetingReview
        $q.meetingReview=$null
    }
}
