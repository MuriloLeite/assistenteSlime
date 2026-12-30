function Write-SlimeFile([string]$path, [string]$content, [bool]$bom=$true) {
    $path = [IO.Path]::GetFullPath($path)
    $temporary = $path + '.' + [guid]::NewGuid().ToString('N') + '.tmp'
    try {
        [IO.File]::WriteAllText($temporary, $content, [Text.UTF8Encoding]::new($bom))
        # antivírus ou indexador podem segurar o arquivo por um instante
        for ($try = 1; ; $try++) {
            try {
                if ([IO.File]::Exists($path)) { [IO.File]::Replace($temporary, $path, [NullString]::Value) }
                else { [IO.File]::Move($temporary, $path) }
                break
            } catch [Management.Automation.MethodInvocationException] {
                if ($try -ge 10) { throw }
                Start-Sleep -Milliseconds 50
            }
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

# Só devolve o estado que o Slime consegue abrir: valor inválido aqui derrubaria a abertura.
function ConvertFrom-SlimeSavedState([string]$content) {
    $state = ConvertFrom-SlimeState $content
    if ($state.version -ne '1') { return }
    try {
        if ($state.xp) { $null = [double]::Parse($state.xp,[Globalization.CultureInfo]::InvariantCulture) }
        if ($state.fed) { $null = [DateTime]::new([int64]$state.fed) }
        $null = [double]$state.mood; $null = [long]$state.outfitAt
        $null = Restore-SlimeWorld $state.world
    } catch { return }
    $state
}

# Estragado, volta da cópia. O original fica junto das cópias, onde "memorias limpar" também apaga.
function Read-SlimeState([string]$path, [string]$folder) {
    if (-not [IO.File]::Exists($path)) { return }
    $state = ConvertFrom-SlimeSavedState ([IO.File]::ReadAllText($path))
    if ($state) { return $state }
    [void][IO.Directory]::CreateDirectory($folder)
    [IO.File]::Copy($path, (Join-Path $folder ('estado.corrompida-' + [DateTime]::Now.ToString('yyyyMMddHHmmss') + '.txt')), $true)
    Restore-SlimeCopy $path $folder ${function:ConvertFrom-SlimeSavedState}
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
    foreach ($file in [IO.Directory]::GetFiles($folder)) {
        if ([IO.Path]::GetExtension($file) -notin '.bin','.dec','.sum') { continue }
        $day=[IO.Path]::GetFileNameWithoutExtension($file)
        if ($day -match '^\d{4}-\d{2}-\d{2}$' -and $day -lt $oldest) { [IO.File]::Delete($file) }
    }
}
