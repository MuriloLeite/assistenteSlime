# A leitura fica no processo Python. O corpo só envia a cópia preparada após um clique.
function Close-SlimeFile {
    if ($q.fileWindow) { $q.fileWindow.Close() }
    if ($q.fileRequest) {
        Send-Brain @{ tipo='arquivo'; acao='descartar'; id=$q.fileRequest.id }
        $q.fileRequest=$null
    }
}

function Request-SlimeFile([string]$action, [string]$path='') {
    if (-not $brain.ready -or -not $brain.channel -or $q.dormindo) {
        Say 'Para ler arquivos, preciso do cérebro local acordado.' 240 1
        return
    }
    Close-SlimeFile
    $id=[guid]::NewGuid().ToString('N')
    $q.fileRequest=@{id=$id; action=$action; until=[DateTime]::Now.AddMinutes(2)}
    Send-Brain @{tipo='arquivo';acao=$action;id=$id;caminho=$path}
    if ($action -eq 'anexo') {
        $q.sy=.65; $q.sv=0; $q.wob=1
        Say 'Peguei o arquivo. Vou conferir.' 150 1
    }
}

function Invoke-SlimeFileCommand([string]$text) {
    if ($text -match '^pastas(?:\s+(limpar))?$') {
        if ($Matches[1]) { Request-SlimeFile 'revogar' } else { Request-SlimeFile 'pastas' }
        return $true
    }
    if ($text -match '^(permitir pasta|ler arquivo|git)\s+(.+)$') {
        $path=$Matches[2].Trim().Trim('"')
        $action=switch ($Matches[1]) { 'permitir pasta' {'permitir'} 'ler arquivo' {'ler'} default {'git'} }
        Request-SlimeFile $action $path
        return $true
    }
    $false
}

function Receive-SlimeFile($m) {
    $request=$q.fileRequest
    if (-not $request -or $m.id -ne $request.id) { return }
    if ($cv.Visibility -eq 'Collapsed' -or $q.dormindo -or [DateTime]::Now -gt $request.until) {
        Close-SlimeFile
        return
    }
    $d=[Windows.Window]::new()
    $d.Title='Slime · Arquivos'; $d.Width=480; $d.SizeToContent='Height'
    $d.MaxHeight=[math]::Min(520,[Windows.SystemParameters]::WorkArea.Height-20)
    $d.WindowStartupLocation='CenterScreen'; $d.Background=Brush '#F6F3FA'
    $panel=[Windows.Controls.StackPanel]::new(); $panel.Margin=[Windows.Thickness]::new(16)
    $scroll=[Windows.Controls.ScrollViewer]::new(); $scroll.VerticalScrollBarVisibility='Auto'
    $scroll.Content=$panel; $d.Content=$scroll
    $q.fileWindow=$d
    $d.Add_Closed({
        $q.fileWindow=$null
        if ($q.fileRequest -and $q.fileRequest.action -eq 'anexo') { Close-SlimeFile }
    })
    if ($m.nome -and $request.action -eq 'anexo') {
        [void]$panel.Children.Add((New-SlimeLabel $m.nome 17 '#30253E' $true))
        $scope=if ($m.fora) {'Fora das pastas autorizadas'} else {'Pasta autorizada'}
        [void]$panel.Children.Add((New-SlimeLabel "$scope · $($m.tamanho) bytes" 13))
        $info=New-SlimeLabel 'Destino do envio: Claude (Anthropic). A análise pode gerar custo. A autorização vale apenas para esta cópia.' 14
        $info.Margin=[Windows.Thickness]::new(0,12,0,12); [void]$panel.Children.Add($info)
        $buttons=[Windows.Controls.WrapPanel]::new()
        $cancel=New-SlimeButton 'Descartar'; $cancel.IsCancel=$true
        $send=New-SlimeButton 'Sim, enviar ao Claude'; $send.Margin=[Windows.Thickness]::new(8,0,0,0)
        $send.IsEnabled=$q.claude -and $q.privacidade -eq 'aberto'
        if (-not $send.IsEnabled) {
            [void]$panel.Children.Add((New-SlimeLabel 'Para enviar, use claude on e privacidade aberto.' 13 '#802944'))
        }
        $cancel.Add_Click({ Close-SlimeFile })
        $send.Add_Click({
            if (-not $q.fileRequest -or -not $q.claude -or $q.privacidade -ne 'aberto' -or $q.dormindo) { Close-SlimeFile; return }
            $q.fileRequest.action='enviar'
            Send-Brain @{tipo='arquivo';acao='enviar';id=$q.fileRequest.id}
            $q.fileWindow.Close()
        })
        [void]$buttons.Children.Add($cancel); [void]$buttons.Children.Add($send); [void]$panel.Children.Add($buttons)
    } else {
        $q.fileRequest=$null
        [void]$panel.Children.Add((New-SlimeLabel $m.texto 14))
    }
    $d.Show()
}

function Enable-SlimeFileDrop {
    $img.AllowDrop=$true
    $img.Add_DragOver({
        param($sender,$event)
        $event.Effects='None'
        if ($event.Data.GetDataPresent([Windows.DataFormats]::FileDrop) -and
            ($event.AllowedEffects -band [Windows.DragDropEffects]::Copy)) { $event.Effects='Copy' }
        $event.Handled=$true
    })
    $img.Add_Drop({
        param($sender,$event)
        $event.Handled=$true
        if (-not $event.Data.GetDataPresent([Windows.DataFormats]::FileDrop)) { return }
        $paths=$event.Data.GetData([Windows.DataFormats]::FileDrop)
        if ($paths.Count -eq 1) { Request-SlimeFile 'anexo' $paths[0] }
        else { Say 'Arraste um arquivo de cada vez.' 200 1 }
    })
}
