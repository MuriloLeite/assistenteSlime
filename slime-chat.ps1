# Conversa escrita com os dois Slimes. O primeiro abre a janela; o segundo só lê o que você falou e responde.
# Carregado por slime.ps1 (dot-source).
$chatFile=Join-Path $(if ($env:MASCOTE_PERFIL) { Split-Path (Split-Path $PSScriptRoot) } else { $PSScriptRoot }) 'chat.txt'

# os dois escrevem no mesmo arquivo; se o outro estiver gravando, tenta de novo
function Add-SlimeChatLine([string]$who,[string]$text) {
    $line="$([datetime]::Now.Ticks)`t$who`t$($text -replace '\s+',' ')`r`n"
    foreach ($try in 1..10) {
        try { [IO.File]::AppendAllText($chatFile,$line,[Text.UTF8Encoding]::new($false)); return } catch { Start-Sleep -Milliseconds 30 }
    }
}
function Read-SlimeChat {
    try { $all=[IO.File]::ReadAllLines($chatFile) } catch { return }
    if ($all.Count -gt 200) {
        $all=$all[-150..-1]
        if (-not $env:MASCOTE_PERFIL) { try { [IO.File]::WriteAllLines($chatFile,$all,[Text.UTF8Encoding]::new($false)) } catch {} }
    }
    foreach ($l in $all) {
        $p=$l.Split("`t")
        if ($p.Count -eq 3) { @{ ticks=[long]$p[0]; who=$p[1]; text=$p[2] } }
    }
}
# o que o segundo repete de um comando seu: só ajustes e apagamentos já confirmados
$slimeSharedCommands='^(assuntos|computador)(\s+(on|off))?$|^assuntos\s+apagar\s+(\d+|tudo)$|^proibir pesquisa\s+.+$|^mem[oó]rias\s+limpar\s+sim$|^caderno\s+limpar$|^esquecer\s+sim$'
function Get-SlimeChatNew([long]$since) { Read-SlimeChat | Where-Object { $_.ticks -gt $since -and ($_.who -eq 'Você' -or ($_.who -eq 'Comando' -and $_.text.Trim() -match $slimeSharedCommands)) } }
function Clear-SlimeChat { try { [IO.File]::Delete($chatFile) } catch {} }

function Update-SlimeChatView {
    if (-not $q.dlg) { return }
    $text=(@(Read-SlimeChat | ForEach-Object { "$($_.who): $($_.text)" })) -join "`r`n"
    if ($q.chatView.Text -ne $text) { $q.chatView.Text=$text; $q.chatView.ScrollToEnd() }
}
function Send-SlimeChat([string]$text) {
    if ([string]::IsNullOrWhiteSpace($text)) { return }
    $asked=$brain.asked
    $q.chatting=$true
    try { Invoke-SlimeCommand $text } finally { $q.chatting=$false }
    if ($brain.asked -eq $asked) { Add-SlimeChatLine 'Comando' $text }   # comando o segundo não repete
    Update-SlimeChatView
}
function Open-Ask {
    if ($env:MASCOTE_PERFIL) { return }   # uma janela só, a do primeiro
    if ($q.dlg) { [void]$q.dlg.Activate(); [void]$q.dtb.Focus(); return }
    $d=[Windows.Window]::new(); $d.Title='Conversa com os Slimes'; $d.Width=420; $d.Height=380; $d.Topmost=$true; $d.WindowStyle='ToolWindow'; $d.ShowInTaskbar=$false
    $d.WindowStartupLocation='Manual'
    $area=[Windows.SystemParameters]::WorkArea
    $d.Left=$area.Right-440; $d.Top=$area.Bottom-400
    $grid=[Windows.Controls.DockPanel]::new(); $grid.Margin=[Windows.Thickness]::new(10)
    $clear=[Windows.Controls.Button]::new(); $clear.Content='Limpar conversa'; $clear.HorizontalAlignment='Right'; $clear.Margin=[Windows.Thickness]::new(0,6,0,0)
    $clear.Add_Click({ Clear-SlimeChat; Update-SlimeChatView })
    $tb=[Windows.Controls.TextBox]::new(); $tb.FontSize=14; $tb.MaxLength=4000; $tb.Margin=[Windows.Thickness]::new(0,8,0,0)
    $view=[Windows.Controls.TextBox]::new(); $view.IsReadOnly=$true; $view.TextWrapping='Wrap'; $view.VerticalScrollBarVisibility='Auto'; $view.FontSize=13
    [Windows.Controls.DockPanel]::SetDock($clear,'Bottom'); [Windows.Controls.DockPanel]::SetDock($tb,'Bottom')
    [void]$grid.Children.Add($clear); [void]$grid.Children.Add($tb); [void]$grid.Children.Add($view)
    $d.Content=$grid; $q.dlg=$d; $q.dtb=$tb; $q.chatView=$view
    $tb.Add_KeyDown({ param($snd,$ev)
        if ($ev.Key -eq 'Return') { $tx=$snd.Text; $snd.Clear(); Send-SlimeChat $tx }
        elseif ($ev.Key -eq 'Escape') { $q.dlg.Close() } })
    $timer=[Windows.Threading.DispatcherTimer]::new(); $timer.Interval=[TimeSpan]::FromSeconds(1)
    $timer.Add_Tick({ Update-SlimeChatView }); $q.chatTimer=$timer
    # enquanto você escreve ele fica parado; com a janela só aberta, a vida segue
    $d.Add_Activated({ $q.asking=$true }); $d.Add_Deactivated({ $q.asking=$false })
    $d.Add_Closed({ $q.chatTimer.Stop(); $q.asking=$false; $q.dlg=$null })
    $d.Show(); [void]$d.Activate(); [void]$tb.Focus(); Update-SlimeChatView; $timer.Start()
}
