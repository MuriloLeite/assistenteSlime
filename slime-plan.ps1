function Get-SlimePlanSnapshot {
    $notes=if ([IO.File]::Exists($notesFile)) { [IO.File]::ReadAllText($notesFile) } else { '' }
    if ($q.notesEditor -and $q.notesEditor.Text -cne $notes) { throw 'Salve o caderno primeiro.' }
    $tasks=ConvertTo-Json -InputObject @($q.tasks) -Depth 5 -Compress
    $events=@($rem | ForEach-Object { Get-SlimeReminderVersion $_ })
    Get-SlimeNoteDigest (ConvertTo-Json -InputObject @($notes,$tasks,$events,$q.taskManual) -Compress)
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
    @{steps=$steps;preview=$preview;expires=$now.AddMinutes(10);snapshot=Get-SlimePlanSnapshot;used=$false}
}

function Invoke-SlimePlan($plan) {
    if ($plan.used -or $plan.expires -le [datetime]::Now) { throw 'Plano vencido ou já utilizado.' }
    $plan.used=$true
    if ($q.quiet -or $q.dormindo -or $brain.hidden -or $cv.Visibility -eq 'Collapsed') { throw 'Volte ao modo normal para executar.' }
    if ((Get-SlimePlanSnapshot) -cne $plan.snapshot) { throw 'Os dados mudaram. Gere outra prévia.' }
    if (@($plan.steps | Where-Object { $_.kind -eq 'reminder' -and $_.due -le [datetime]::Now }).Count) { throw 'Um horário já passou. Gere outra prévia.' }
    $done=0
    try {
        foreach ($step in $plan.steps) {
            switch ($step.kind) {
                draft {
                    Save-SlimeDraft $step.text
                    if (-not [IO.File]::ReadAllText($notesFile).EndsWith($step.text,[StringComparison]::Ordinal)) { throw 'Rascunho não confirmado.' }
                }
                reminder {
                    Add-Rem $step.due $step.text 'none' $step.minutes
                    $saved=@(Read-SlimeData $remFile ${function:ConvertFrom-SlimeReminders})
                    if ($saved[-1].id -ne $rem[-1].id -or (Get-SlimeReminderVersion $saved[-1]) -cne (Get-SlimeReminderVersion $rem[-1])) { throw 'Lembrete não confirmado.' }
                }
                sort {
                    $path=Save-SlimeUndo ordenar_tarefas (Get-SlimeTaskOrder) $step.ids
                    try { Set-SlimeTaskOrder $step.ids $true } catch { [IO.File]::Delete($path); throw }
                    $saved=Read-SlimeData $stateFile ${function:ConvertFrom-SlimeState}
                    $tasks=ConvertFrom-Json $saved.tasks -ErrorAction Stop
                    if (($tasks.id -join ',') -ne ($step.ids -join ',')) { throw 'Ordem não confirmada.' }
                }
                default { throw 'Ação inválida.' }
            }
            $done++
        }
    } catch {
        throw "Interrompi no passo $($done+1). $done confirmado(s). $($_.Exception.Message) Confira o histórico antes de repetir."
    }
    "$done passo(s) confirmado(s). Use desfaz para reverter um por vez."
}

function Show-SlimePlan([string]$text) {
    try {
        $plan=New-SlimePlan $text
        $message=$plan.preview+[Environment]::NewLine*2+'Executar estes passos em ordem? Cada passo pode ser desfeito separadamente.'
        if ([Windows.MessageBox]::Show($message,'Plano do Slime','YesNo','Question','No') -ne 'Yes') { return }
        Say (Invoke-SlimePlan $plan) 350 1
    } catch { Say $_.Exception.Message 400 1 }
}
