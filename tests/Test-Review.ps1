$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-gate.cs'))) { $root=$PSScriptRoot }
$files=@('slime-mind.cs','slime-senses.cs','slime-instinct.cs','slime-gate.cs','slime-review.cs') | ForEach-Object { Join-Path $root $_ }
Add-Type -Path $files
function Check($name,$ok) { if (-not $ok) { throw "FALHA: $name" }; "  ok   $name" }
$start=[datetime]::new(2026,12,25,0,0,0,[DateTimeKind]::Utc)
$review=[SlimeReview]::new($start)
$gate=[SlimeGate]::new()
$review.Attach($gate)
$review.Observe($start,$false)
$review.Observe($start.AddDays(2),$true)
[void]$gate.Advance($start.AddDays(2))
$gate.Score(0,0.2,0.5)
$gate.Score(0,0.4,0.3)
$report=$review.Markdown()
Check 'dia sem rede, ausente e dia com exemplos' ($report -match 'Sem rede' -and $report -match 'Sem registro' -and $report.Contains('2 / +0,1000'))
$review=[SlimeReview]::Parse($review.Save())
$review.Attach($gate)
$gate.Score(0,0.3,0.6)
Check 'reinício no mesmo dia preserva os exemplos' ($review.Markdown().Contains('3 / +0,1667'))
$review.Observe($start.AddDays(21),$true)
Check '21 dias limitados e fim em janeiro' ($review.Markdown() -match '14/01/2027' -and $review.Markdown() -notmatch '15/01/2027')
Check 'não confunde dias sem uso com vitória' ($review.Markdown() -match '2 de 21')
Check 'arquivo inválido recusado' ($null -eq [SlimeReview]::Parse('lixo'))
$review=[SlimeReview]::new($start)
foreach ($i in 0..41) { $review.Observe($start.AddDays($i),$true) }
Check 'último dia parcial não encerra a avaliação' (-not $review.Stalled)
$review.Observe($start.AddDays(42),$true)
Check 'seis semanas sem conquista exigem aviso' ($review.Stalled -and [SlimeReview]::Parse($review.Save()).Stalled)
'Registro: tudo certo.'
