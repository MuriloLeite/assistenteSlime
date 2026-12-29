# A conversa escrita com os dois: um arquivo só, na pasta principal.
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path "$root/slime-chat.ps1")) { $root=$PSScriptRoot }
function Check($name,$ok) { if (-not $ok) { throw $name }; "  ok   $name" }
$env:MASCOTE_PERFIL=$null
. "$root/slime-chat.ps1"
$chatFile=Join-Path ([IO.Path]::GetTempPath()) ("chat-"+[guid]::NewGuid().ToString('N')+".txt")
try {
    $since=[datetime]::Now.Ticks-1
    Add-SlimeChatLine 'Você' "oi`r`nos dois`tagora"
    Add-SlimeChatLine 'Slime' 'Estou aqui.'
    Add-SlimeChatLine 'Comando' 'casa'
    $lines=@(Read-SlimeChat)
    Check 'guarda quem disse e o que, em uma linha' ($lines.Count -eq 3 -and $lines[0].who -eq 'Você' -and $lines[0].text -eq 'oi os dois agora')
    $new=@(Get-SlimeChatNew $since)
    Check 'o segundo só responde o que você falou' ($new.Count -eq 1 -and $new[0].text -eq 'oi os dois agora')
    Add-SlimeChatLine 'Comando' 'computador off'
    Check 'e repete os ajustes, não o resto' ((@(Get-SlimeChatNew $since | ForEach-Object { $_.text }) -join '|') -eq 'oi os dois agora|computador off')
    $new=@(Get-SlimeChatNew $since)
    Check 'e uma vez só' (@(Get-SlimeChatNew $new[-1].ticks).Count -eq 0)
    foreach ($n in 1..230) { Add-SlimeChatLine 'Você' "linha $n" }
    Check 'a conversa não cresce sem fim' (@(Read-SlimeChat).Count -le 200)
    Clear-SlimeChat
    Check 'dá para limpar' (@(Read-SlimeChat).Count -eq 0)
} finally { [IO.File]::Delete($chatFile) }

$env:MASCOTE_PERFIL='2'
$q=@{}; Open-Ask
Check 'o segundo não abre outra janela' (-not $q.dlg)
$env:MASCOTE_PERFIL=$null
