# Nenhuma fala de personagem escrita por nós: o que sobra de texto fixo é aviso do programa.
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path "$root/slime-home.ps1")) { $root=$PSScriptRoot }
function Check($name,$ok) { if (-not $ok) { throw $name }; "  ok   $name" }
$code=(Get-ChildItem $root -Filter 'slime*.ps1' | ForEach-Object { [IO.File]::ReadAllText($_.FullName,[Text.Encoding]::UTF8) }) -join "`n"
$spoken='Bom dia','Boa noite','Madrugada\.','Almoço não é opcional','Feliz Natal','Novo dia\.','Estourou\. Era','Isso teve graça','Apareceu um erro','Que a fórmula','Voltou\. Achei','Pode levar','Velocidade respeitável','Passeio aprovado','Remontado\. Sem','Atchim','Rawr','Truque barato','Esporos\. Não','Pouso concluído','Gosto duvidoso','Última vez que aviso','Ok, de novo','Terminou de digitar','Boing\. Pronto','Finalmente um pouco de paz','volume está agressivo','Surpresa\. Agora somos','Cabo de guerra'
$left=@($spoken | Where-Object { $code -cmatch $_ })
Check "sem falas prontas ($($left -join ', '))" ($left.Count -eq 0)
$fixed="Main-React 'yawn'","-ge .8) { Main-React 'startle' }","Set-State 'yawn' }","Mood 3; Set-State 'excited'","Set-State 'startle' } }"
$left=@($fixed | Where-Object { $code.Contains($_) })
Check "eventos nÃ£o disparam reaÃ§Ã£o pronta ($($left -join ' | '))" ($left.Count -eq 0)
Check 'o sistema antigo de dividir saiu' (-not (Test-Path "$root/slime-twin.ps1") -and $code -notmatch 'slime-twin|\$twin\b|Split-Slime\b')
