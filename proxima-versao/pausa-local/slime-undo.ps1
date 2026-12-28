# Cada registro é gravado antes da alteração. Só o estado esperado permite desfazer.
function Get-SlimeUndo {
    $folder = Join-Path $brainFolder 'dados\desfazer'
    if (-not [IO.Directory]::Exists($folder)) { return }
    foreach ($file in (Get-ChildItem -LiteralPath $folder -Filter '*.json' -File | Sort-Object Name -Descending)) {
        if ($file.BaseName -notmatch '^\d{18}$') { continue }
        if ([long]$file.BaseName -lt [DateTime]::UtcNow.AddDays(-7).Ticks) {
            [IO.File]::Delete($file.FullName)
        } else { $file }
    }
}

function Save-SlimeUndo($kind, $before, $after, [string]$planStep='') {
    $folder = Join-Path $brainFolder 'dados\desfazer'
    [void][IO.Directory]::CreateDirectory($folder)
    $stamp = [DateTime]::UtcNow.Ticks
    $path = Join-Path $folder "$stamp.json"
    if ([IO.File]::Exists($path)) { throw 'Aguarde um instante.' }
    $record = @{ tipo=$kind; antes=$before; depois=$after; manual=[bool]$q.taskManual }
    if ($planStep) { $record.planStep=$planStep }
    Write-SlimeFile $path (ConvertTo-Json -InputObject $record -Depth 5 -Compress)
    $path
}

function Remove-SlimeUnusedUndo([string]$planStep) {
    foreach ($file in @(Get-SlimeUndo)) {
        $record=ConvertFrom-Json ([IO.File]::ReadAllText($file.FullName)) -ErrorAction Stop
        if ($record.planStep -ceq $planStep) { [IO.File]::Delete($file.FullName) }
    }
}

function Get-SlimeReminderVersion($item) {
    ConvertTo-Json -Compress -InputObject @($item.id,$item.text,$item.due.Ticks,$item.originalDue.Ticks,
        $item.minutes,$item.status,$item.recurrence,$item.preparedAt,$item.lastMeeting,$item.meetingName,$item.meetingAt)
}

function Get-SlimeNoteDigest([string]$text) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { [Convert]::ToBase64String($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($text))) }
    finally { $sha.Dispose() }
}

function Get-SlimeTaskOrder {
    ConvertTo-Json -Compress -InputObject @($q.tasks | ForEach-Object {
        [pscustomobject]@{id=$_.id; priority=$_.priority; completed=$_.completed; adiadaAte=$_.adiadaAte}
    })
}

function Set-SlimeTaskOrder($ids, [bool]$manual=$false) {
    $old = @($q.tasks)
    $oldMode = $q.taskManual
    $ordered = @(foreach ($id in $ids) { Get-SlimeTaskById $id })
    if ($ordered.Count -ne $old.Count -or @($ids | Select-Object -Unique).Count -ne $old.Count) {
        throw 'A lista de tarefas mudou.'
    }
    $q.tasks.Clear()
    $q.tasks.AddRange($ordered)
    $q.taskManual = $manual
    try { Save-State } catch {
        $q.taskManual = $oldMode
        $q.tasks.Clear()
        $q.tasks.AddRange($old)
        throw
    }
    Refresh-Tasks
}

function Save-SlimeDraft([string]$draft, [string]$planStep='') {
    $before = if ([IO.File]::Exists($notesFile)) { [IO.File]::ReadAllText($notesFile) } else { '' }
    if ($q.notesEditor -and $q.notesEditor.Text -cne $before) { throw 'Salve o caderno primeiro.' }
    $after = if ($before) { $before + [Environment]::NewLine + $draft } else { $draft }
    $path = Save-SlimeUndo preparar_rascunho $before.Length (Get-SlimeNoteDigest $after) $planStep
    try { Write-SlimeFile $notesFile $after } catch { [IO.File]::Delete($path); throw }
    if ($q.notesEditor) { $q.notesEditor.Text = $after }
}

function Invoke-SlimeLocalAction([string]$text) {
    if ($text -notmatch '^(rascunho\s+(.+)|ordenar tarefas)$') { return $false }
    $draft = $Matches[2]
    if ($q.dormindo -or $brain.hidden) { Say 'Acorde o Slime para fazer isso.' 180 1; return $true }
    try {
        if ($draft) {
            Save-SlimeDraft $draft
            Say 'Rascunho no caderno. Use desfaz para voltar.' 200 1
        } else {
            $before = Get-SlimeTaskOrder
            $ids = @((Get-SlimeSortedTasks) | ForEach-Object { $_.id })
            if ($q.taskManual -and ($q.tasks.id -join ',') -eq ($ids -join ',')) { Say 'As tarefas já estão em ordem.' 180 1; return $true }
            $path = Save-SlimeUndo ordenar_tarefas $before $ids
            try { Set-SlimeTaskOrder $ids $true } catch { [IO.File]::Delete($path); throw }
            Say 'Tarefas ordenadas. Use desfaz para voltar.' 200 1
        }
    } catch { Say $_.Exception.Message 250 1 }
    return $true
}

function Undo-SlimeLocalAction([string]$stamp) {
    $file = Get-SlimeUndo | Select-Object -First 1
    if (-not $file -or $file.BaseName -ne $stamp) { throw 'O histórico mudou. Confira e tente de novo.' }
    $record = ConvertFrom-Json ([IO.File]::ReadAllText($file.FullName)) -ErrorAction Stop
    $conflict = 'O conteúdo mudou desde a ação. Confira antes de desfazer.'
    switch ($record.tipo) {
        criar_lembrete {
            $item = $rem | Where-Object id -eq $record.antes | Select-Object -First 1
            if (-not $item -or (Get-SlimeReminderVersion $item) -cne $record.depois) { throw $conflict }
            $saved = @(Read-SlimeData $remFile ${function:ConvertFrom-SlimeReminders})
            if ($saved.Count -ne $rem.Count) { throw $conflict }
            for ($i=0; $i -lt $saved.Count; $i++) {
                if ((Get-SlimeReminderVersion $saved[$i]) -cne (Get-SlimeReminderVersion $rem[$i])) { throw $conflict }
            }
            $index = $rem.IndexOf($item)
            $rem.RemoveAt($index)
            try { Save-Rem } catch { $rem.Insert($index,$item); throw }
            Refresh-Agenda
        }
        preparar_rascunho {
            $current = [IO.File]::ReadAllText($notesFile)
            if ((Get-SlimeNoteDigest $current) -cne $record.depois -or
                ($q.notesEditor -and $q.notesEditor.Text -cne $current)) { throw $conflict }
            $original = $current.Substring(0, [int]$record.antes)
            Write-SlimeFile $notesFile $original
            if ($q.notesEditor) { $q.notesEditor.Text = $original }
        }
        ordenar_tarefas {
            $previous = ConvertFrom-Json $record.antes
            $byId = @{}
            foreach ($row in $previous) { $byId[$row.id] = $row }
            $expected = @(foreach ($id in $record.depois) { $byId[$id] })
            if (-not $q.taskManual -or (Get-SlimeTaskOrder) -cne (ConvertTo-Json -InputObject $expected -Compress)) { throw $conflict }
            Set-SlimeTaskOrder $previous.id $record.manual
        }
        default { throw 'Registro de ação inválido.' }
    }
    [IO.File]::Delete($file.FullName)
}
