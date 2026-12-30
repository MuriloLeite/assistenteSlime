# A conversa escrita com os dois: um arquivo só, na pasta principal.
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path "$root/slime-chat.ps1")) { $root=$PSScriptRoot }
function Check($name,$ok) { if (-not $ok) { throw $name }; "  ok   $name" }
$env:MASCOTE_PERFIL=$null
. "$root/slime-chat.ps1"
$temp=[IO.Path]::GetTempPath(); $id=[guid]::NewGuid().ToString('N')
$chatFile=Join-Path $temp "chat-$id.txt"; $slimeCommandFile=Join-Path $temp "comandos-$id.txt"
try {
    Add-SlimeChatLine 'Você' "oi`r`nsó você`tagora"
    Add-SlimeChatLine 'Slime' 'Estou aqui.'
    $lines=@(Read-SlimeChat)
    Check 'guarda quem disse e o que, em uma linha' ($lines.Count -eq 2 -and $lines[0].who -eq 'Você' -and $lines[0].text -eq 'oi só você agora')
    $since=[datetime]::Now.Ticks-1
    Send-SlimeShared 'o meu segredo'; Send-SlimeShared 'casa'
    Check 'o que você fala não passa para o outro' (@(Get-SlimeSharedNew $since).Count -eq 0)
    Send-SlimeShared 'computador off'; Send-SlimeShared 'esconder'
    $new=@(Get-SlimeSharedNew $since)
    Check 'ajustes e esconder valem para os dois' (($new.text -join '|') -eq 'computador off|esconder')
    Check 'e uma vez só' (@(Get-SlimeSharedNew $new[-1].ticks).Count -eq 0)
    foreach ($n in 1..230) { Add-SlimeChatLine 'Você' "linha $n" }
    Check 'a conversa não cresce sem fim' (@(Read-SlimeChat).Count -le 200)
    Clear-SlimeChat
    Check 'dá para limpar' (@(Read-SlimeChat).Count -eq 0)
} finally { [IO.File]::Delete($chatFile); [IO.File]::Delete($slimeCommandFile) }

$env:MASCOTE_PERFIL='2'; . "$root/slime-chat.ps1"
Check 'cada um tem o seu arquivo de conversa' ($chatFile -eq (Join-Path $root 'chat.txt'))
$slimeCommandFile=Join-Path ([IO.Path]::GetTempPath()) 'comandos-nenhum.txt'; Send-SlimeShared 'esconder'
Check 'o segundo não manda no primeiro' (-not (Test-Path $slimeCommandFile))
$env:MASCOTE_PERFIL=$null
