# Lê os avisos do Claude Code e devolve uma fala (ou nada). Funciona sem o cérebro.
$inbox = Join-Path $PSScriptRoot 'cerebro\dados\caixa'
$inboxFile = Join-Path $PSScriptRoot 'cerebro\dados\avisos.txt'   # pasta <tab> últimas durações em segundos
$inboxStarts = @{}

function Format-SlimeSpan([int]$s) { if ($s -lt 60) { "$s s" } else { "$([math]::Floor($s / 60)) min $($s % 60) s" } }
function Receive-SlimeMcpReminder([datetime]$now) {
    if ($q.dormindo -or $q.quiet -or $cv.Visibility -eq 'Collapsed' -or -not [IO.Directory]::Exists($inbox)) { return }
    $file=Get-ChildItem -LiteralPath $inbox -Filter 'mcp-*.json' -File | Sort-Object CreationTimeUtc | Select-Object -First 1
    if (-not $file -or $file.Name -notmatch '^mcp-[0-9a-f]{32}\.json$' -or $file.Attributes -band [IO.FileAttributes]::ReparsePoint) { return }
    $claimed=$file.FullName+'.lido'
    [IO.File]::Move($file.FullName,$claimed)
    try {
        if (($now-$file.LastWriteTimeUtc).TotalMinutes -gt 10 -or $file.Length -gt 4096) { return }
        $request=ConvertFrom-Json ([IO.File]::ReadAllText($claimed)) -ErrorAction Stop
        $text=$request.texto
        if ($text -isnot [string] -or -not $text.Trim() -or $text.Length -gt 200 -or $text -match '[\x00-\x1f]') { return }
        $due=[datetime]::ParseExact($request.quando,'yyyy-MM-dd HH:mm',[Globalization.CultureInfo]::InvariantCulture)
        if ($due -le [datetime]::Now) { return }
        $message="Claude Code propôs um lembrete para $($due.ToString('dd/MM/yyyy HH:mm')).$([Environment]::NewLine)$text"
        if ([Windows.MessageBox]::Show($message,'Confirmar lembrete','YesNo','Question','No') -ne 'Yes') { return }
        if ($q.dormindo -or $q.quiet -or $cv.Visibility -eq 'Collapsed' -or $due -le [datetime]::Now -or
            ([datetime]::UtcNow-$file.LastWriteTimeUtc).TotalMinutes -gt 10) { return }
        Add-Rem $due $text
        Say 'Lembrete do Claude Code salvo.' 220 1
    } finally { [IO.File]::Delete($claimed) }
}
function Read-SlimeInbox([DateTime]$now) {
    if (-not [IO.Directory]::Exists($inbox)) { return }
    $files = [IO.Directory]::GetFiles($inbox, '*.txt')
    if (-not $files.Length) { return }
    $items = foreach ($f in $files) {
        try { $p = [IO.File]::ReadAllText($f).Split("`t"); [IO.File]::Delete($f)
              [pscustomobject]@{ event = $p[0]; session = $p[1]; time = [DateTime]::new([long]$p[2], [DateTimeKind]::Utc); folder = $p[3] } } catch { }
    }
    $done = @(); $failed = 0; $waiting = 0
    foreach ($i in @($items | Sort-Object time)) {
        if (($now - $i.time).TotalMinutes -gt 10) { continue }
        switch ($i.event) {
            'UserPromptSubmit' { $inboxStarts[$i.session] = $i.time }
            'StopFailure' { $failed++; $inboxStarts.Remove($i.session) }
            'Notification' { $waiting++ }
            'Stop' {
                if (-not $inboxStarts.ContainsKey($i.session)) { break }
                $seconds = [int]($i.time - $inboxStarts[$i.session]).TotalSeconds; $inboxStarts.Remove($i.session)
                if (Add-SlimeDuration $i.folder $seconds) { $done += "Terminou. $($i.folder), $(Format-SlimeSpan $seconds)." }
            }
        }
    }
    if ($failed) { return 'O Claude parou com erro.' + $(if ($failed -gt 1) { " ($failed)" }) }
    if ($waiting) { return 'O Claude está esperando você.' + $(if ($waiting -gt 1) { " ($waiting)" }) }
    if ($done.Count -gt 1) { return "$($done.Count) tarefas do Claude terminaram." }
    if ($done.Count) { return $done[0] }
}
# Guarda a duração e diz se vale falar: mais de 60 s e, com 5 anteriores na pasta, mais que o triplo da mediana.
function Add-SlimeDuration([string]$folder, [int]$seconds) {
    $all = @{}
    if ([IO.File]::Exists($inboxFile)) { foreach ($l in [IO.File]::ReadAllLines($inboxFile)) { $p = $l.Split("`t"); if ($p.Length -eq 2) { $all[$p[0]] = $p[1] } } }
    $old = @(([string]$all[$folder]).Split(',') | Where-Object { $_ } | ForEach-Object { [int]$_ })
    $all[$folder] = @(@($old) + $seconds | Select-Object -Last 20) -join ','
    [void][IO.Directory]::CreateDirectory((Split-Path $inboxFile))
    [IO.File]::WriteAllLines($inboxFile, [string[]]@($all.Keys | ForEach-Object { "$_`t$($all[$_])" }))
    if ($seconds -le 60) { return $false }
    if ($old.Count -lt 5) { return $true }
    $sorted = @($old | Sort-Object)
    $seconds -gt 3 * $sorted[[math]::Floor($sorted.Count / 2)]
}
