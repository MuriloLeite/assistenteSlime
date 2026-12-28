# Diário: só fatos contados pelo próprio Slime. Nunca títulos de janela, nomes de arquivo ou texto de lembrete.
function Add-SlimeDiary([string]$fact) {
    try {
        $lines = @(if ([IO.File]::Exists($diaryFile)) { [IO.File]::ReadAllLines($diaryFile) })
        $lines += [DateTime]::Now.ToString('dd/MM/yyyy HH:mm') + '  ' + $fact
        Write-SlimeFile $diaryFile ((@($lines | Select-Object -Last 400) -join [Environment]::NewLine) + [Environment]::NewLine)
    } catch { Log-Err 'Add-SlimeDiary' $_ }
}
# Na virada do dia, registra o que de fato aconteceu no anterior.
function Update-SlimeDiaryDay {
    $today = [DateTime]::Now.ToString('yyyy-MM-dd')
    if ($mind.Day -eq $today) { return }
    if ($mind.Day -and ($mind.Pets -or $mind.Throws)) {
        Add-SlimeDiary ('Em ' + [DateTime]::ParseExact($mind.Day, 'yyyy-MM-dd', $null).ToString('dd/MM') + ": carinhos $($mind.Pets), arremessos $($mind.Throws).")
    }
    $mind.Day = $today; $mind.Pets = 0; $mind.Throws = 0; $mind.Hesitations = 0
}
function Get-SlimeDiaryText {
    if (-not [IO.File]::Exists($diaryFile)) { return 'Nada registrado ainda.' }
    $lines = [IO.File]::ReadAllLines($diaryFile); [array]::Reverse($lines)
    $lines -join [Environment]::NewLine
}
