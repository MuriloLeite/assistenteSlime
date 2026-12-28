# Testes locais do treino. Os dias são sintéticos, em UTC.
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-instinct.cs'))) { $root=$PSScriptRoot }
$files=@('slime-mind.cs','slime-senses.cs','slime-instinct.cs','slime-trainer.cs') | ForEach-Object { Join-Path $root $_ }
Add-Type -Path ($files + (Join-Path $PSScriptRoot 'SlimeTrainChecks.cs'))
[SlimeTrainChecks]::Run()
'Trabalho de treino: tudo certo.'
