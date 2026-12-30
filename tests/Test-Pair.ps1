# Segundo Slime: pasta própria, mente diferente, obediência à privacidade do primeiro.
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path "$root/slime-pair.ps1")) { $root=$PSScriptRoot }
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.Xaml
Add-Type -Path "$root/slime-mind.cs"
. "$root/slime-data.ps1"
. "$root/slime-pair.ps1"
function Check($name,$ok) { if (-not $ok) { throw $name }; "  ok   $name" }
$work=Join-Path ([IO.Path]::GetTempPath()) ('slime-pair-' + [guid]::NewGuid().ToString('N'))
try {
    $from="$work\um"; $to="$work\um\perfis\2"
    $null=New-Item -ItemType Directory "$from\cerebro\dados","$to\cerebro\dados" -Force
    Set-Content "$from\slime.ps1" 'novo'; Set-Content "$from\slime-mind.cs" '//'; Set-Content "$from\nunca-ler.txt" 'banco'
    Set-Content "$from\cerebro\banco.py" 'novo'; Set-Content "$from\cerebro\dados\segredo" 'x'; Set-Content "$from\vida.txt" 'do primeiro'
    Set-Content "$to\slime.ps1" 'velho'; Set-Content "$to\vida.txt" 'do segundo'; Set-Content "$to\cerebro\dados\vida.db" 'memória'
    Update-SlimeProfile $from $to
    Check 'o código é atualizado' ((Get-Content "$to\slime.ps1") -eq 'novo' -and (Test-Path "$to\slime-mind.cs") -and (Test-Path "$to\cerebro\banco.py") -and (Test-Path "$to\nunca-ler.txt"))
    Check 'os dados do segundo ficam, os do primeiro não vão junto' ((Get-Content "$to\vida.txt") -eq 'do segundo' -and
        (Test-Path "$to\cerebro\dados\vida.db") -and -not (Test-Path "$to\cerebro\dados\segredo"))

    $a=[SlimeMind]::new(7); $b=[SlimeMind]::new(7); $b.Diverge()
    Check 'o segundo nasce diferente' (($a.Genome.B -join ',') -ne ($b.Genome.B -join ','))

    # o que você mandou apagar com o segundo fechado chega quando ele abre
    . "$root/slime-chat.ps1"
    $slimeCommandFile="$work\comandos.txt"; $slimeSeenFile="$work\comandos-lidos.txt"; $ran=[Collections.Generic.List[string]]::new()
    function Invoke-SlimeCommand($t) { $ran.Add($t) }
    $brain=@{ channel=$true }
    [IO.File]::WriteAllText($slimeSeenFile,'10')
    [IO.File]::WriteAllText($slimeCommandFile,"5`tesquecer sim`r`n20`tmemorias limpar sim`r`n21`tesconder`r`n")
    Start-SlimeCommands; Sync-SlimeCommands
    Check 'recebe os apagamentos perdidos, e só eles' (($ran -join '|') -eq 'memorias limpar sim')
    $ran.Clear(); Start-SlimeCommands; Sync-SlimeCommands
    Check 'e não repete' ($ran.Count -eq 0)

    $slimeInviteFile="$work\chama.txt"; $slimeInviteSeen=0
    $env:MASCOTE_PERFIL=$null; Send-SlimeInvite 'ir_para_casa'
    Check 'quem chamou não atende a si mesmo' (-not (Receive-SlimeInvite 1.0))
    $env:MASCOTE_PERFIL='2'
    Check 'o outro pode ir junto' ((Receive-SlimeInvite 1.0) -eq 'ir_para_casa')
    Check 'o mesmo chamado não se repete' (-not (Receive-SlimeInvite 1.0))
    $env:MASCOTE_PERFIL=$null; Send-SlimeInvite 'ir_outra_tela'; $env:MASCOTE_PERFIL='2'
    Check 'e pode recusar' (-not (Receive-SlimeInvite 0.0))
    $env:MASCOTE_PERFIL=$null

    $b={ param($x,$h,$vx,$vh,$held=0) @{ x=$x; h=$h; vx=$vx; vh=$vh; r=20.0; held=$held } }
    Check 'longe não batem' ($null -eq (Get-SlimeBump (& $b 0 0 5 0) (& $b 100 0 -5 0)))
    $hit=Get-SlimeBump (& $b 0 0 8 0) (& $b 30 0 -8 0)
    Check 'de frente, cada um volta' ($hit.a.vx -lt 0 -and $hit.b.vx -gt 0 -and $hit.force -ge 10)
    $hit=Get-SlimeBump (& $b 0 0 10 0 1) (& $b 30 0 0 0)
    Check 'o que está na mão empurra e não é empurrado' ($hit.a.vx -eq 10 -and $hit.b.vx -gt 10)
    $hit=Get-SlimeBump (& $b 0 30 0 -9) (& $b 0 0 0 0)
    Check 'cair em cima quica para o alto' ($hit.a.vh -gt 0 -and $hit.b.vh -lt 0)
    $hit=Get-SlimeBump (& $b 0 0 0 0) (& $b 30 0 0 0)
    Check 'encostados parados só se afastam' ($hit.force -eq 0 -and $hit.a.dx -lt 0 -and $hit.b.dx -gt 0)

    $slimeBodiesName="SlimeTeste$PID"; $slimeBodies=$null
    Write-SlimeBody 2 @(1, 10.0, 20.0, 3.0, 4.0, 22.0, 0)
    $seen=Read-SlimeBody 2
    [GC]::Collect(); [GC]::WaitForPendingFinalizers(); [GC]::Collect()
    $found=$true; try { [IO.MemoryMappedFiles.MemoryMappedFile]::OpenExisting($slimeBodiesName).Dispose() } catch { $found=$false }
    Check 'o outro ainda acha o espaço depois da limpeza de memória' $found
    Write-SlimeBody 2 @(1, 400.0, 0.0, 0, 0, 24.0, 0, 3, 0)
    $q=@{ monitorName='1'; x=600.0; h=0.0 }; $env:MASCOTE_PERFIL=''
    Check 'percebe o outro e o que ele faz' ((Get-SlimeOtherText) -match 'à esquerda; ele acaba de balançar')
    $script:heard=@(); function Add-SlimeEpisode($t) { $script:heard+=$t }
    $slimeEarFile="$work\ouvi.txt"; $slimeMouthFile=$slimeEarFile; Send-SlimeSaid 'oi'
    Watch-SlimeOther ([datetime]::Now)
    Check 'ouve a fala e vê o gesto' (($heard -join '|') -match '«oi»' -and ($heard -join '|') -match 'vi o outro balançar')
    $context=@{ signalSent=[datetime]::Now.AddSeconds(-10) }; $brain=@{ channel=1 }; $script:sent=@(); function Send-Brain($m) { $script:sent+=,$m }
    $slimeDid=@{ sinal_dois='piscou o núcleo duas vezes' }; $slimeOtherSeen.ticks=0; Send-SlimeSaid 'sinal_dois'; $heard=@()
    $q.sinal=1; $context.signalKind='sinal_um'; Watch-SlimeOther ([datetime]::Now)
    Check 'resposta ao sinal dentro do prazo conta' (($heard -join '|') -match 'o outro respondeu' -and $sent[-1].acao -eq 'sinal_um' -and $sent[-1].respondeu -eq 1)
    $context.signalSent=[datetime]::Now.AddMinutes(-5); $slimeOtherSeen.ticks=0; $heard=@(); Watch-SlimeOther ([datetime]::Now)
    Check 'fora do prazo, não' (($heard -join '|') -notmatch 'respondeu')
    Check 'um vê o corpo do outro' ($seen.x -eq 10 -and $seen.h -eq 20 -and $seen.vx -eq 3 -and $seen.monitor -eq 1)
    Start-Sleep -Milliseconds 400
    Check 'corpo parado há tempo não conta' ($null -eq (Read-SlimeBody 2))

    Add-Type 'public static class FX { public static double Clamp(double v,double a,double b){ return v<a?a:v>b?b:v; } }'
    function Set-State($new) { $q.st=$new }
    function Ring {}
    $S=2.0; $gy0=900.0; $minX=40.0; $maxX=1500.0; $q=@{ st='hop'; x=500.0; h=0.0; drag=$false; monitorName='\\.\DISPLAY1'; wob=0.0; shake=0; vx=0.0; vh=0.0 }
    $slimeBumpState.x=488.0; $slimeBumpState.h=0.0
    Write-SlimeBody 2 @(1, 530.0, 0.0, -10.0, 0.0, 24.0, 0)
    Update-SlimeBump
    Check 'na batida ele sai voando para trás e avisa o outro' ($q.st -eq 'fall' -and $q.vx -lt 0 -and $q.vh -gt 0 -and @(Read-SlimeSlot 3 4)[1] -gt 0)
    # de novo, agora comigo parado e o outro vindo
    $script:heard=@(); $slimeBumpState.frame=0; $slimeBumpState.x=500.0; $slimeBumpState.h=0.0; $q.x=500.0; $q.h=0.0; $q.st='hop'
    Write-SlimeBody 2 @(1, 530.0, 0.0, -10.0, 0.0, 24.0, 0)
    Update-SlimeBump
    Check 'a culpa é de quem se movia' ($heard[-1] -eq 'o outro bateu em mim')

    # o encolhimento do outro se vê, de perto; o que isso significa, ele não recebe
    $heard=@(); $script:heard=@(); $slimeOtherSeen.hurt=[datetime]::MinValue; $slimeOtherSeen.ticks=[datetime]::Now.Ticks
    Write-SlimeBody 2 @(1, 530.0, 0.0, 0.0, 0.0, 24.0, 0, -1, 0, 0.6); $q.x=100.0; $q.monitorName='1'
    Watch-SlimeOther ([datetime]::Now)
    Check 'vê o outro se encolher a menos de 600 px' (($heard -join '|') -match 'vi o outro se encolher')
    $script:heard=@(); $slimeOtherSeen.hurt=[datetime]::MinValue; $q.x=-200.0; Watch-SlimeOther ([datetime]::Now)
    Check 'longe, não' (($heard -join '|') -notmatch 'encolher')

    Check 'sabe se o primeiro está aberto' (Test-SlimeParentAlive $PID)
    $done=Start-Process cmd.exe '/c exit' -WindowStyle Hidden -PassThru; $done.WaitForExit()
    Check 'e quando já fechou' (-not (Test-SlimeParentAlive $done.Id))

    Set-Content "$from\estado.txt" "version=1`r`nmanualQuiet=1`r`ninternet=1`r`nclaude=0`r`nprivacidade=aberto`r`nlerTela=1`r`nobserveCopy=1"
    $s=Get-SlimeSharedSettings "$from\estado.txt"
    Add-Content "$from\estado.txt" "dormindo=1"; Check 'inclusive dormir' ((Get-SlimeSharedSettings "$from\estado.txt").dormindo)
    $s=Get-SlimeSharedSettings "$from\estado.txt"
    Check 'obedece aos ajustes do primeiro' ($s.manualQuiet -and $s.internet -and -not $s.claude -and $s.privacidade -eq 'aberto' -and $s.lerTela -and $s.observeCopy -and -not $s.observeTyping)
    $s=Get-SlimeSharedSettings "$work\nada.txt"
    Check 'sem conseguir ler, tudo fechado' ($s.manualQuiet -and -not $s.internet -and -not $s.claude -and $s.privacidade -eq 'fechado' -and -not $s.lerTela)
} finally { Remove-Item -LiteralPath $work -Recurse -Force }
