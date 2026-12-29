$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime.ps1'))) { $root = $PSScriptRoot }
. (Join-Path $root 'slime-data.ps1')
$file = Join-Path ([IO.Path]::GetTempPath()) ('slime-save-' + [guid]::NewGuid().ToString('N') + '.txt')
try {
    Write-SlimeFile $file 'antes'
    # outro programa (antivírus, indexador) segura o arquivo por um instante
    $held = [IO.File]::Open($file, 'Open', 'Read', 'Read')
    $release = [powershell]::Create().AddScript({ param($s) Start-Sleep -Milliseconds 150; $s.Dispose() }).AddArgument($held)
    $pending = $release.BeginInvoke()
    Write-SlimeFile $file 'depois'
    [void]$release.EndInvoke($pending); $release.Dispose()
    if ([IO.File]::ReadAllText($file) -ne 'depois') { throw 'não gravou' }
    '  ok   arquivo preso por um instante: espera e grava'
} finally { [IO.File]::Delete($file) }
