function Get-SlimePlanState {
    $notes=if ([IO.File]::Exists($notesFile)) { [IO.File]::ReadAllText($notesFile) } else { '' }
    if ($q.notesEditor -and $q.notesEditor.Text -cne $notes) { throw 'Salve o caderno primeiro.' }
    $events=@($rem | ForEach-Object { Get-SlimeReminderVersion $_ })
    $saved=@(Read-SlimeData $remFile ${function:ConvertFrom-SlimeReminders} | ForEach-Object { Get-SlimeReminderVersion $_ })
    if (($saved -join "`n") -cne ($events -join "`n")) { throw 'A agenda mudou no disco. Confira antes de continuar.' }
    if ([IO.File]::Exists($stateFile)) {
        $disk=Read-SlimeData $stateFile ${function:ConvertFrom-SlimeState}
        $tasks=ConvertTo-Json -InputObject @($q.tasks) -Depth 5 -Compress
        if ($disk.tasks -and $disk.tasks -cne $tasks) { throw 'As tarefas mudaram no disco.' }
        if ($disk.ContainsKey('taskManual') -and ($disk.taskManual -eq '1') -ne [bool]$q.taskManual) {
            throw 'A ordem das tarefas mudou no disco.'
        }
    }
    @{notes=$notes;tasks=@($q.tasks);events=$events;manual=[bool]$q.taskManual}
}

function Get-SlimePlanSnapshot($state) {
    if (-not $state) { $state=Get-SlimePlanState }
    $tasks=ConvertTo-Json -InputObject $state.tasks -Depth 5 -Compress
    Get-SlimeNoteDigest (ConvertTo-Json -InputObject @($state.notes,$tasks,$state.events,$state.manual) -Compress)
}

function Get-SlimePlanPath { Join-Path $brainFolder 'dados\desfazer\plano-pendente.json' }

function Save-SlimePlanJournal($journal) {
    $path=Get-SlimePlanPath
    [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path))
    Write-SlimeFile $path (ConvertTo-Json -InputObject $journal -Depth 7 -Compress)
}

function New-SlimePlanJournal($plan) {
    $state=Get-SlimePlanState
    $journal=@{version=1;id=[guid]::NewGuid().ToString('N');intent=$plan.intent;steps=@()}
    foreach ($step in $plan.steps) {
        $entry=@{id=[guid]::NewGuid().ToString('N');kind=$step.kind;text=$step.text;status='pending'
            before=Get-SlimePlanSnapshot $state}
        switch ($step.kind) {
            draft {
                if ($state.notes) { $state.notes+=[Environment]::NewLine }
                $state.notes+=$step.text
            }
            reminder {
                $item=New-SlimeReminder $step.due $step.text 'scheduled' 'none'
                $item.minutes=$step.minutes
                $entry.due=$step.due.Ticks; $entry.minutes=$step.minutes; $entry.reminder=$item.id
                $state.events+=@(Get-SlimeReminderVersion $item)
            }
            sort {
                $entry.ids=@($step.ids)
                $state.tasks=@(foreach ($id in $entry.ids) { Get-SlimeTaskById $id })
                $state.manual=$true
            }
            default { throw 'Ação inválida.' }
        }
        $entry.after=Get-SlimePlanSnapshot $state
        if ($entry.before -ceq $entry.after) { throw 'O passo não altera o estado.' }
        $journal.steps+=@($entry)
    }
    $journal
}

function Get-SlimePlanRecovery {
    $path=Get-SlimePlanPath
    if (-not [IO.File]::Exists($path)) { return }
    $journal=ConvertFrom-Json ([IO.File]::ReadAllText($path)) -ErrorAction Stop
    if ($journal.version -ne 1 -or $journal.id -notmatch '^[a-f0-9]{32}$' -or -not $journal.steps.Count) {
        throw 'Registro de plano inválido. Confira os dados antes de descartar.'
    }
    $snapshot=Get-SlimePlanSnapshot
    $done=0
    $expected=$journal.steps[0].before
    for ($i=0;$i -lt $journal.steps.Count;$i++) {
        $entry=$journal.steps[$i]
        if ($entry.id -notmatch '^[a-f0-9]{32}$' -or $entry.kind -notin 'draft','reminder','sort' -or
            $entry.status -notin 'pending','writing','done' -or $entry.before -cne $expected) {
            throw 'Registro de plano inválido.'
        }
        if ($entry.status -eq 'done' -or ($entry.status -eq 'writing' -and $entry.after -ceq $snapshot)) {
            if ($done -ne $i) { throw 'Sequência de passos inválida.' }
            $entry.status='done'
            $done++
        }
        $expected=$entry.after
    }
    $expected=if ($done) { $journal.steps[$done-1].after } else { $journal.steps[0].before }
    if ($snapshot -cne $expected) { throw 'O caderno, a agenda ou as tarefas mudaram. Preservei os dados. Confira o plano antes de descartar.' }
    $lines=@("Plano $($journal.id) · $done de $($journal.steps.Count) confirmado(s)")
    foreach ($entry in $journal.steps) {
        $label=if ($entry.status -eq 'done') { 'Confirmado' } else { 'Pendente' }
        $when=if ($entry.kind -eq 'reminder') { [datetime]::new([long]$entry.due).ToString('dd/MM HH:mm')+' · ' } else { '' }
        $lines+="$label · $when$($entry.text)"
    }
    @{journal=$journal;done=$done;preview=($lines -join [Environment]::NewLine);snapshot=$snapshot
        expires=[datetime]::Now.AddMinutes(10);used=$false;recovery=$true;digest=Get-SlimeNoteDigest ([IO.File]::ReadAllText($path))}
}

function New-SlimePlan([string]$text, [datetime]$now=[datetime]::Now) {
    $steps=[Collections.Generic.List[object]]::new()
    $busy=@(foreach ($item in $rem) {
        if ($item.status -in 'completed','cancelled') { continue }
        $start=if (Test-SlimeMeeting $item.text) { $item.originalDue } else { $item.due }
        @{start=$start;end=$start.AddMinutes($item.minutes);text=$item.text}
    })
    $busy=@($busy | Sort-Object start)
    $skipped=@()
    if ($text -match '^(?:planejar|organize)\s+(?:minha\s+)?tarde\??$') {
        $start=$now.Date.AddHours(12)
        $end=$now.Date.AddHours(18)
        if ($now.AddMinutes(5) -gt $start) { $start=$now.AddMinutes(5) }
        if ($start -ge $end) { throw 'A tarde de hoje já terminou.' }
        $tasks=Get-SlimeSortedTasks | Where-Object { -not $_.completed -and $_.adiadaAte -le $now.ToString('yyyyMMdd') }
        foreach ($task in $tasks) {
            $minutes=[int]$task.previsto
            if ($minutes -le 0 -or $minutes -gt 360) { $skipped+=$task.text; continue }
            $slot=$start
            foreach ($event in $busy) {
                if ($slot.AddMinutes($minutes) -le $event.start) { break }
                if ($slot -lt $event.end) { $slot=$event.end }
            }
            if ($slot.AddMinutes($minutes) -gt $end) { $skipped+=$task.text; continue }
            $steps.Add(@{kind='reminder';text=$task.text;due=$slot;minutes=$minutes})
            $start=$slot.AddMinutes($minutes)
        }
    } else {
        $parts=@(($text -replace '^plano\s+','') -split '\s*;\s*')
        if ($parts.Count -lt 2 -or $parts.Count -gt 10) { throw 'Use de 2 a 10 passos separados por ponto e vírgula.' }
        foreach ($part in $parts) {
            if ($part -match '^rascunho\s+(.+)$') {
                $steps.Add(@{kind='draft';text=$Matches[1].Trim()})
            } elseif ($part -eq 'ordenar tarefas') {
                if ($steps.kind -contains 'sort') { throw 'A ordenação já está no plano.' }
                $ids=@(Get-SlimeSortedTasks | ForEach-Object { $_.id })
                if (-not $ids.Count -or ($q.taskManual -and ($q.tasks.id -join ',') -eq ($ids -join ','))) { throw 'As tarefas já estão em ordem.' }
                $steps.Add(@{kind='sort';ids=$ids;text='Ordenar tarefas por prioridade'})
            } elseif ($part -match '^lembrete\s+(.+)$') {
                $value=$Matches[1]
                $when=Find-When $value $now
                if (-not $when -or $when.past -or $when.start -ne 0) { throw 'Use lembrete amanhã às 14h ligar, por exemplo.' }
                $steps.Add(@{kind='reminder';due=$when.due;minutes=30;text=$value.Substring($when.length).Trim()})
            } else { throw 'Use rascunho, lembrete ou ordenar tarefas.' }
        }
    }
    if (-not $steps.Count) { throw 'Nenhuma tarefa com estimativa cabe no restante da tarde.' }
    $lines=@(foreach ($step in $steps) {
        if (-not $step.text.Trim() -or $step.text -match '[\x00-\x1f]') { throw 'Texto inválido no plano.' }
        if ($step.kind -eq 'reminder') {
            $end=$step.due.AddMinutes($step.minutes)
            foreach ($event in $busy) {
                if ($step.due -lt $event.end -and $end -gt $event.start) { throw "Conflito com $($event.text). Escolha outro horário." }
            }
            $busy+=@{start=$step.due;end=$end;text=$step.text}
            "Lembrete $($step.due.ToString('dd/MM HH:mm')) · $($step.minutes) min · $($step.text)"
        } elseif ($step.kind -eq 'draft') { "Caderno · $($step.text)" }
        else { $step.text }
    })
    if ($skipped.Count) { $lines+='Sem horário ou estimativa · '+($skipped -join ', ') }
    $preview=$lines -join [Environment]::NewLine
    if ($preview.Length -gt 2500) { throw 'Divida o plano em partes menores para revisar todos os passos.' }
    @{steps=$steps;intent=$text;preview=$preview;expires=$now.AddMinutes(10);snapshot=Get-SlimePlanSnapshot;used=$false}
}

function Invoke-SlimePlan($plan) {
    if ($plan.used -or $plan.expires -le [datetime]::Now) { throw 'Plano vencido ou já utilizado.' }
    $plan.used=$true
    if ($q.quiet -or $q.dormindo -or $brain.hidden -or $cv.Visibility -eq 'Collapsed') { throw 'Volte ao modo normal para executar.' }
    if ((Get-SlimePlanSnapshot) -cne $plan.snapshot) { throw 'Os dados mudaram. Gere outra prévia.' }
    $path=Get-SlimePlanPath
    if ($plan.recovery) {
        if ((Get-SlimeNoteDigest ([IO.File]::ReadAllText($path))) -cne $plan.digest) { throw 'O plano mudou. Confira a nova prévia.' }
        $journal=$plan.journal
        $done=$plan.done
    } else {
        if ([IO.File]::Exists($path)) { throw 'Há um plano interrompido. Use plano pendente, plano retomar ou plano descartar.' }
        $journal=New-SlimePlanJournal $plan
        $done=0
    }
    foreach ($step in $journal.steps) {
        if ($step.status -ne 'done' -and $step.kind -eq 'reminder' -and [long]$step.due -le [datetime]::Now.Ticks) {
            throw 'Um horário já passou. Confira o plano antes de criar outra prévia.'
        }
    }
    Save-SlimePlanJournal $journal
    try {
        foreach ($step in $journal.steps) {
            if ($step.status -eq 'done') { continue }
            if ((Get-SlimePlanSnapshot) -cne $step.before) { throw 'Os dados mudaram antes da gravação.' }
            if ($step.status -eq 'writing') { Remove-SlimeUnusedUndo $step.id }
            $step.status='writing'
            Save-SlimePlanJournal $journal
            switch ($step.kind) {
                draft { Save-SlimeDraft $step.text $step.id }
                reminder {
                    Add-Rem ([datetime]::new([long]$step.due)) $step.text 'none' $step.minutes -Id $step.reminder -PlanStep $step.id
                }
                sort {
                    $undo=Save-SlimeUndo ordenar_tarefas (Get-SlimeTaskOrder) $step.ids $step.id
                    try { Set-SlimeTaskOrder $step.ids $true } catch { [IO.File]::Delete($undo); throw }
                }
                default { throw 'Ação inválida.' }
            }
            if ((Get-SlimePlanSnapshot) -cne $step.after) { throw 'O estado gravado não corresponde à prévia.' }
            $step.status='done'
            $done++
            Save-SlimePlanJournal $journal
        }
        [IO.File]::Delete($path)
    } catch {
        throw "Interrompi no passo $($done+1). $done confirmado(s). $($_.Exception.Message) Use plano pendente."
    }
    "$done passo(s) confirmado(s). Use desfaz para reverter um por vez."
}

function Show-SlimePlan([string]$text) {
    try {
        $path=Get-SlimePlanPath
        if ($text -eq 'plano descartar') {
            if (-not [IO.File]::Exists($path)) { Say 'Nenhum plano interrompido.' 180 1; return }
            if ([Windows.MessageBox]::Show('Descartar a retomada e manter os passos já gravados?', 'Plano do Slime','YesNo','Question','No') -eq 'Yes') {
                [IO.File]::Delete($path)
                Say 'Retomada descartada.' 180 1
            }
            return
        }
        if ($text -in 'plano pendente','plano retomar') {
            $plan=Get-SlimePlanRecovery
            if (-not $plan) { Say 'Nenhum plano interrompido.' 180 1; return }
            if ($text -eq 'plano pendente') {
                Open-SlimeText 'Plano interrompido' ($plan.preview+"`n`nUse plano retomar ou plano descartar.")
                return
            }
            $question='Retomar somente os passos pendentes?'
        } else {
            if ([IO.File]::Exists($path)) { throw 'Há um plano interrompido. Use plano pendente.' }
            $plan=New-SlimePlan $text
            $question='Executar estes passos em ordem? Cada passo pode ser desfeito separadamente.'
        }
        $message=$plan.preview+[Environment]::NewLine*2+$question
        if ([Windows.MessageBox]::Show($message,'Plano do Slime','YesNo','Question','No') -ne 'Yes') { return }
        Say (Invoke-SlimePlan $plan) 350 1
    } catch { Say $_.Exception.Message 400 1 }
}
