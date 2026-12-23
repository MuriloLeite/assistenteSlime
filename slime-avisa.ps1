# Chamado pelos ganchos do Claude Code. Guarda só evento, sessão, hora e nome da pasta: o texto é jogado fora.
# Não pode escrever nada na saída: no UserPromptSubmit ela entraria no contexto do Claude.
param([string]$Evento)
try {
    $stdin = [Console]::OpenStandardInput(); $buffer = New-Object byte[] 65536; $rest = New-Object byte[] 65536; $n = 0
    while ($n -lt $buffer.Length -and ($r = $stdin.Read($buffer, $n, $buffer.Length - $n)) -gt 0) { $n += $r }
    while ($stdin.Read($rest, 0, $rest.Length) -gt 0) { }
    $head = [Text.Encoding]::UTF8.GetString($buffer, 0, $n)
    $field = { param($name) if ($head -match ('"' + $name + '"\s*:\s*"((?:[^"\\]|\\.){0,500})"')) { [regex]::Unescape($Matches[1]) } else { '' } }
    $session = (& $field 'session_id') -replace '[^\w-]', ''
    if ($session -and $Evento -in 'UserPromptSubmit', 'Stop', 'StopFailure', 'Notification') {
        $folder = @((& $field 'cwd') -split '[\\/]' | Where-Object { $_ })[-1] -replace '[\x00-\x1f]', ''
        if ($folder.Length -gt 60) { $folder = $folder.Substring(0, 60) }
        $box = Join-Path $PSScriptRoot 'cerebro\dados\caixa'; [void][IO.Directory]::CreateDirectory($box)
        $file = Join-Path $box ([guid]::NewGuid().ToString('N'))
        [IO.File]::WriteAllText("$file.tmp", "$Evento`t$session`t$([DateTime]::UtcNow.Ticks)`t$folder")
        [IO.File]::Move("$file.tmp", "$file.txt")
    }
} catch { }
exit 0
