param([ValidateSet(20,60)][int]$Days=20)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-instinct.cs'))) { $root=$PSScriptRoot }
$files=@('slime-mind.cs','slime-senses.cs','slime-instinct.cs','slime-trainer.cs','slime-gate.cs','slime-dream.cs') | ForEach-Object { Join-Path $root $_ }
Add-Type -Path ($files + (Join-Path $PSScriptRoot 'SlimeLives.cs'))
[SlimeLives]::Run($Days)
