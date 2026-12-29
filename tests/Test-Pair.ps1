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

    $slimeInviteFile="$work\chama.txt"; $slimeInviteSeen=0
    $env:MASCOTE_PERFIL=$null; Send-SlimeInvite 'ir_para_casa'
    Check 'quem chamou não atende a si mesmo' (-not (Receive-SlimeInvite 1.0))
    $env:MASCOTE_PERFIL='2'
    Check 'o outro pode ir junto' ((Receive-SlimeInvite 1.0) -eq 'ir_para_casa')
    Check 'o mesmo chamado não se repete' (-not (Receive-SlimeInvite 1.0))
    $env:MASCOTE_PERFIL=$null; Send-SlimeInvite 'ir_outra_tela'; $env:MASCOTE_PERFIL='2'
    Check 'e pode recusar' (-not (Receive-SlimeInvite 0.0))
    $env:MASCOTE_PERFIL=$null

    Check 'sabe se o primeiro está aberto' (Test-SlimeParentAlive $PID)
    $done=Start-Process cmd.exe '/c exit' -WindowStyle Hidden -PassThru; $done.WaitForExit()
    Check 'e quando já fechou' (-not (Test-SlimeParentAlive $done.Id))

    Set-Content "$from\estado.txt" "version=1`r`nmanualQuiet=1`r`ninternet=1`r`nclaude=0`r`nprivacidade=aberto`r`nlerTela=1`r`nobserveCopy=1"
    $s=Get-SlimeSharedSettings "$from\estado.txt"
    Check 'obedece aos ajustes do primeiro' ($s.manualQuiet -and $s.internet -and -not $s.claude -and $s.privacidade -eq 'aberto' -and $s.lerTela -and $s.observeCopy -and -not $s.observeTyping)
    $s=Get-SlimeSharedSettings "$work\nada.txt"
    Check 'sem conseguir ler, tudo fechado' ($s.manualQuiet -and -not $s.internet -and -not $s.claude -and $s.privacidade -eq 'fechado' -and -not $s.lerTela)
} finally { Remove-Item -LiteralPath $work -Recurse -Force }
