function Invoke-SlimeVoiceCommand([string]$text) {
    if ($text -eq 'voz off') {
        $q.voiceApproved=$false
        Say 'Voz desligada.' 150 1
        return
    }
    $test=$text -eq 'voz teste'
    if ($test) { $q.voiceApproved=$false }
    if (-not $test -and -not $q.voiceApproved) { Say 'Use voz teste para fazer a prova local.' 230 1; return }
    try {
        Add-Type -AssemblyName System.Speech -ErrorAction Stop
        $language=[System.Speech.Recognition.SpeechRecognitionEngine]::InstalledRecognizers() |
            Where-Object { $_.Culture.TwoLetterISOLanguageName -eq 'pt' } | Select-Object -First 1
        $python=Join-Path $brainFolder '.venv\Scripts\python.exe'
        $script=Join-Path $brainFolder 'voz_local.py'
        if (-not $language -and (-not [IO.File]::Exists($python) -or -not [IO.Directory]::Exists((Join-Path $brainFolder 'dados\vosk-model-small-pt-0.3')))) {
            Say 'Falta um reconhecedor local de português.' 260 1; return
        }
        if (-not ('SlimeVoiceWindow' -as [type])) {
            $refs=@('PresentationFramework','PresentationCore','WindowsBase','System.Xaml','System.Core',
                [System.Speech.Recognition.SpeechRecognitionEngine].Assembly.Location)
            Add-Type -Path @((Join-Path $PSScriptRoot 'slime-voice.cs'),(Join-Path $brainFolder 'voz.cs')) -ReferencedAssemblies $refs -ErrorAction Stop
        }
        $q.voiceWindow=[SlimeVoiceWindow]::new($language,$test,$python,$script)
        [void]$q.voiceWindow.ShowDialog()
        if ($test) { $q.voiceApproved=$q.voiceWindow.Approved }
        elseif ($q.voiceWindow.Command) {
            Open-Ask
            $q.dtb.Text=$q.voiceWindow.Command
            $q.dtb.SelectAll()
        }
    } catch { Say 'Voz local indisponível.' 200 1 }
    finally { $q.voiceWindow=$null }
}
