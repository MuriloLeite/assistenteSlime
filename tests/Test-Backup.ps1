$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path "$root/slime-data.ps1")) { $root=$PSScriptRoot }
. "$root/slime-data.ps1"
function Check($name,$ok) { if (-not $ok) { throw $name }; "  ok   $name" }
$dir=Join-Path $env:TEMP ('slime-backup-'+[guid]::NewGuid().ToString('N')); $copies="$dir\copias"; $moments="$dir\momentos"
[void][IO.Directory]::CreateDirectory($dir); [void][IO.Directory]::CreateDirectory($moments)
try {
    $file="$dir\vida.txt"; $day=[datetime]'2026-12-01'
    Copy-SlimeDaily $file $copies $day
    Check 'sem arquivo, sem cópia' (-not (Test-Path "$copies\vida-*.txt"))
    foreach ($i in 0..9) { Set-Content $file "dia $i"; Copy-SlimeDaily $file $copies $day.AddDays($i) }
    Check 'guarda as 7 mais novas' (@(Get-ChildItem $copies).Count -eq 7)
    Set-Content $file 'outro'; Copy-SlimeDaily $file $copies $day.AddDays(9)
    Check 'uma por dia: não sobrescreve a do dia' ((Get-Content "$copies\vida-2026-12-10.txt") -eq 'dia 9')
    Set-Content "$copies\vida-2026-12-11.txt" 'lixo'
    $value=Restore-SlimeCopy $file $copies { param($text) if ($text -match 'dia') { $text.Trim() } }
    Check 'volta da cópia mais nova que dá para ler' ($value -eq 'dia 9' -and (Get-Content $file) -eq 'dia 9')
    Check 'sem cópia boa, devolve nada' (-not (Restore-SlimeCopy $file $copies { $null }))
    Set-Content "$moments\2025-11-30.bin" 'a'; Set-Content "$moments\2026-06-01.bin" 'b'; Set-Content "$moments\anotacao.bin" 'c'
    Set-Content "$moments\2025-11-30.dec" 'a'
    Set-Content "$moments\2026-06-01.dec" 'b'
    Remove-SlimeOldMoments $moments ([datetime]'2026-12-28')
    Check 'decisões seguem a retenção dos momentos' (-not (Test-Path "$moments\2025-11-30.dec") -and (Test-Path "$moments\2026-06-01.dec"))
    Check 'momentos com mais de um ano saem' (-not (Test-Path "$moments\2025-11-30.bin") -and (Test-Path "$moments\2026-06-01.bin") -and (Test-Path "$moments\anotacao.bin"))
} finally { Remove-Item $dir -Recurse -Force }
