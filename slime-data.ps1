function Write-SlimeFile([string]$path, [string]$content, [bool]$bom=$true) {
    $path = [IO.Path]::GetFullPath($path)
    $temporary = $path + '.' + [guid]::NewGuid().ToString('N') + '.tmp'
    try {
        [IO.File]::WriteAllText($temporary, $content, [Text.UTF8Encoding]::new($bom))
        if ([IO.File]::Exists($path)) {
            [IO.File]::Replace($temporary, $path, [NullString]::Value)
        } else {
            [IO.File]::Move($temporary, $path)
        }
    } finally {
        [IO.File]::Delete($temporary)
    }
}

function Read-SlimeData([string]$path, [scriptblock]$parser) {
    if ([IO.File]::Exists($path)) { & $parser ([IO.File]::ReadAllText($path)) }
}

function ConvertFrom-SlimeState([string]$content) {
    $state = @{}
    foreach ($line in ($content -split '\r?\n')) {
        if ($line -match '^([^=]+)=(.*)$') { $state[$Matches[1]] = $Matches[2] }
    }
    $state
}

function New-SlimeReminder([DateTime]$due, [string]$text, [string]$status, [string]$recurrence) {
    @{
        id = [guid]::NewGuid().ToString('N')
        due = $due
        originalDue = $due
        minutes = 30
        preparedAt = 0
        lastMeeting = 0
        meetingName = ''
        meetingAt = 0
        text = $text
        status = $status
        recurrence = $recurrence
        announced = $false
    }
}

function ConvertFrom-SlimeReminders([string]$content) {
    if (-not $content.Trim()) { return }
    foreach ($record in (ConvertFrom-Json -InputObject $content -ErrorAction Stop)) {
        if ($record.status -notin 'scheduled','pending','snoozed','completed','cancelled' -or
            $record.recurrence -notin 'none','daily','weekly','weekdays' -or
            -not $record.id -or -not $record.text) {
            throw 'Arquivo de lembretes inválido.'
        }
        $due = [DateTime]::new([long]$record.due)
        $item = New-SlimeReminder $due $record.text $record.status $record.recurrence
        $item.id = [string]$record.id
        $item.originalDue = [DateTime]::new([long]$record.originalDue)
        if ($record.minutes -ge 1 -and $record.minutes -le 1440) { $item.minutes = [int]$record.minutes }
        $item.preparedAt = [long]$record.preparedAt
        $item.lastMeeting = [long]$record.lastMeeting
        $item.meetingName = [string]$record.meetingName
        $item.meetingAt = [long]$record.meetingAt
        $item
    }
}

function Save-SlimeReminders([string]$path, $items) {
    $records = @(foreach ($item in $items) {
        @{
            id = $item.id
            due = $item.due.Ticks
            originalDue = $item.originalDue.Ticks
            minutes = $item.minutes
            preparedAt = $item.preparedAt
            lastMeeting = $item.lastMeeting
            meetingName = $item.meetingName
            meetingAt = $item.meetingAt
            text = $item.text
            status = $item.status
            recurrence = $item.recurrence
        }
    })
    Write-SlimeFile $path (ConvertTo-Json -InputObject $records -Compress)
}

function Get-SlimePending($items) {
    $items | Where-Object { $_.status -eq 'pending' } | Sort-Object { $_.due }
}

function Update-SlimeReminders($items, [DateTime]$now, [string]$path) {
    $changed = @($items | Where-Object { $_.status -in 'scheduled','snoozed' -and $_.due -le $now })
    if (-not $changed.Count) { return }
    $previous = @($changed | ForEach-Object { $_.status })
    foreach ($item in $changed) { $item.status = 'pending' }
    try { Save-SlimeReminders $path $items }
    catch {
        for ($i = 0; $i -lt $changed.Count; $i++) { $changed[$i].status = $previous[$i] }
        throw
    }
}

function Set-SlimeReminderStatus($items, [string]$id, [string]$status, [DateTime]$snoozeUntil, [string]$path) {
    $item = $items | Where-Object { $_.id -eq $id } | Select-Object -First 1
    if (-not $item -or $item.status -in 'completed','cancelled') { return }
    $previous = $item.Clone()
    $item.status = $status
    $item.announced = $false
    if ($status -eq 'snoozed') { $item.due = $snoozeUntil }
    if ($status -eq 'completed' -and $item.recurrence -ne 'none') {
        $now = [DateTime]::Now
        $date = $item.originalDue
        $item.lastMeeting = $date.Ticks
        if ($item.recurrence -eq 'weekly') {
            $weeks = [math]::Max(1, [math]::Floor(($now - $date).TotalDays / 7) + 1)
            $date = $date.AddDays(7 * $weeks)
        } else {
            $date = $date.AddDays([math]::Max(1, [math]::Floor(($now - $date).TotalDays) + 1))
            while ($item.recurrence -eq 'weekdays' -and $date.DayOfWeek -in 'Saturday','Sunday') {
                $date = $date.AddDays(1)
            }
        }
        $item.originalDue = $date
        $item.due = $date
        $item.status = 'scheduled'
    }
    try { Save-SlimeReminders $path $items }
    catch {
        foreach ($key in $previous.Keys) { $item[$key] = $previous[$key] }
        throw
    }
    $item
}

# ---- cópia diária (7 dias) dos arquivos sem os quais ele perde a vida
function Copy-SlimeDaily([string]$path, [string]$folder, [datetime]$now=[datetime]::Now) {
    if (-not [IO.File]::Exists($path)) { return }
    $name=[IO.Path]::GetFileNameWithoutExtension($path)
    [void][IO.Directory]::CreateDirectory($folder)
    $target=Join-Path $folder ($name+'-'+$now.ToString('yyyy-MM-dd')+'.txt')
    if ([IO.File]::Exists($target)) { return }
    [IO.File]::Copy($path,$target)
    @([IO.Directory]::GetFiles($folder,"$name-*.txt") | Sort-Object -Descending | Select-Object -Skip 7) | ForEach-Object { [IO.File]::Delete($_) }
}

# Traz de volta a cópia mais nova que o $parser consegue ler. Devolve o que ele leu.
function Restore-SlimeCopy([string]$path, [string]$folder, [scriptblock]$parser) {
    if (-not [IO.Directory]::Exists($folder)) { return }
    $name=[IO.Path]::GetFileNameWithoutExtension($path)
    foreach ($copy in @([IO.Directory]::GetFiles($folder,"$name-*.txt") | Sort-Object -Descending)) {
        $value=& $parser ([IO.File]::ReadAllText($copy))
        if ($value) { [IO.File]::Copy($copy,$path,$true); return $value }
    }
}

function Remove-SlimeOldMoments([string]$folder, [datetime]$now=[datetime]::Now) {
    if (-not [IO.Directory]::Exists($folder)) { return }
    $oldest=$now.AddYears(-1).ToString('yyyy-MM-dd')
    foreach ($file in [IO.Directory]::GetFiles($folder,'*.bin')) {
        $day=[IO.Path]::GetFileNameWithoutExtension($file)
        if ($day -match '^\d{4}-\d{2}-\d{2}$' -and $day -lt $oldest) { [IO.File]::Delete($file) }
    }
}
