# A senha só passa pelo PasswordBox e pelo trabalho em segundo plano.
function Get-SlimeSoulPassword([bool]$importing) {
    $dialog=[Windows.Window]::new()
    $dialog.Title=if ($importing) { 'Importar Alma' } else { 'Exportar Alma' }
    $dialog.Owner=$win; $dialog.WindowStartupLocation='CenterScreen'
    $dialog.Width=400; $dialog.SizeToContent='Height'; $dialog.Background=Brush '#F5F0FA'
    $body=[Windows.Controls.StackPanel]::new(); $body.Margin=[Windows.Thickness]::new(18)
    $dialog.Content=$body
    $label=if ($importing) { 'Senha do arquivo' } else { 'Crie uma senha para o arquivo. Guarde-a para a importação.' }
    [void]$body.Children.Add((New-SlimeLabel $label 15 '#392856' $true))
    $box=[Windows.Controls.PasswordBox]::new()
    $box.Margin=[Windows.Thickness]::new(0,12,0,10); $box.Padding=[Windows.Thickness]::new(8)
    [void]$body.Children.Add($box)
    $accept=New-SlimeButton 'Continuar'
    $accept.IsDefault=$true; $accept.IsEnabled=$false
    $box.Tag=$accept
    $box.Add_PasswordChanged({param($sender,$e) $sender.Tag.IsEnabled=$sender.SecurePassword.Length -gt 0})
    $accept.Add_Click({param($sender,$e) [Windows.Window]::GetWindow($sender).DialogResult=$true})
    [void]$body.Children.Add($accept)
    $dialog.Add_Loaded({param($sender,$e) [void]$sender.Content.Children[1].Focus()})
    try {
        if ($dialog.ShowDialog()) { $box.SecurePassword }
    } finally { $box.Clear() }
}

function Invoke-SlimeSoulCommand([string]$text) {
    if ($text -notmatch '^alma\s+(exportar|importar)$') { return $false }
    $importing=$Matches[1] -eq 'importar'
    if ($q.soulWork) { Say 'Já estou preparando a Alma.' 200 1; return $true }
    if (-not $mind -or $night.Running) { Say 'Espere o treino terminar para usar a Alma.' 200 1; return $true }
    if ($importing) {
        $file=[Microsoft.Win32.OpenFileDialog]::new()
    } else {
        $file=[Microsoft.Win32.SaveFileDialog]::new()
        $file.FileName='Slime.alma'; $file.OverwritePrompt=$true
    }
    $file.Filter='Alma do Slime (*.alma)|*.alma'
    if ($file.ShowDialog() -ne $true) { return $true }
    if ([IO.Path]::GetExtension($file.FileName) -ne '.alma') { Say 'Escolha um arquivo .alma.' 180 1; return $true }
    $password=Get-SlimeSoulPassword $importing
    if (-not $password) { return $true }
    try {
        Save-State
        Save-SlimeMind
        $python=Join-Path $brainFolder '.venv\Scripts\python.exe'
        if (-not [IO.File]::Exists($python)) { $python='python.exe' }
        $q.soulWork=@{importing=$importing;task=[SlimeSoul]::Begin($PSScriptRoot,$file.FileName,$python,$password,$importing)}
        Say 'Preparando a Alma em segundo plano.' 200 1
    } catch {
        $password.Dispose()
        Say 'Não consegui preparar a Alma.' 200 1
    }
    return $true
}

function Update-SlimeSoul {
    if (-not $q.soulWork -or -not $q.soulWork.task.IsCompleted) { return }
    $job=$q.soulWork
    $q.soulWork=$null
    if ($job.task.IsFaulted) { Say $job.task.Exception.GetBaseException().Message 350 1; return }
    if (-not $job.importing) { Say 'Alma exportada.' 200 1; return }
    $stage=$job.task.Result
    try {
        $state=Read-SlimeData (Join-Path $stage 'estado.txt') (Get-Item Function:\ConvertFrom-SlimeState).ScriptBlock
        if ($state.tasks) { $null=ConvertFrom-Json $state.tasks -ErrorAction Stop }
        if ($state.world) { $null=Restore-SlimeWorld $state.world }
        $null=Read-SlimeData (Join-Path $stage 'lembretes.txt') (Get-Item Function:\ConvertFrom-SlimeReminders).ScriptBlock
        $proposal='A Alma foi verificada. Substituir o estado atual e reiniciar o Slime? A cópia anterior ficará na pasta do Slime.'
        if ([Windows.MessageBox]::Show($proposal,'Importar Alma','YesNo','Question','No') -ne 'Yes') {
            [SlimeSoul]::Discard($PSScriptRoot,$stage)
            return
        }
        $timer.Stop(); $assistantTimer.Stop()
        $night.Stop()
        Save-State; Save-SlimeMind; Stop-SlimeBrain
        $q.soulBackup=[SlimeSoul]::Apply($PSScriptRoot,$stage,$null)
        $q.soulRestored=$true
        $win.Close()
    } catch {
        if (-not $q.soulRestored) {
            [SlimeSoul]::Discard($PSScriptRoot,$stage)
            $timer.Start(); $assistantTimer.Start()
        }
        [void][Windows.MessageBox]::Show($_.Exception.Message,'Importar Alma')
    }
}
