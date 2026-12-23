# Testes do canal e do processo do cérebro, com os dois lados de verdade e sem janela.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-channel.cs'))) { $root = $PSScriptRoot }   # cópia plana feita por Test-Slime.ps1
$fail = @()
function Check($name, $ok, $detail = '') { if ($ok) { "  ok   $name $detail" } else { "  FALHA $name $detail"; $script:fail += $name } }
Add-Type -Path (Join-Path $root 'slime-channel.cs')

$work = Join-Path ([IO.Path]::GetTempPath()) ('slime-brain-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory $work | Out-Null
Copy-Item (Join-Path $root 'slime-brain.ps1'), (Join-Path $root 'slime-channel.cs'), (Join-Path $root 'slime.ps1') $work
New-Item -ItemType Directory (Join-Path $work 'cerebro') | Out-Null
Copy-Item (Join-Path $root 'cerebro\*.py'), (Join-Path $root 'cerebro\*.md'), (Join-Path $root 'cerebro\*.json') (Join-Path $work 'cerebro')
$q = @{ dormindo = $false }; $cv = @{ Visibility = 'Visible' }; $twin = $null
$diary = New-Object Collections.ArrayList
function Add-SlimeDiary($t) { [void]$diary.Add($t) }
function Log-Err($w, $e) { Write-Host "erro em ${w}: $e" }
function Until([scriptblock]$done, [int]$seconds = 20) {
    $s = [Diagnostics.Stopwatch]::StartNew()
    while ($s.Elapsed.TotalSeconds -lt $seconds) { Update-SlimeBrain; if (& $done) { return $true }; Start-Sleep -Milliseconds 100 }
    $false
}
function Gone([int]$id, [int]$seconds = 5) { $p = Get-Process -Id $id -ErrorAction SilentlyContinue; -not $p -or $p.WaitForExit(1000*$seconds) }

try {
    . (Join-Path $work 'slime-brain.ps1')
    Check 'responde ao ola' (Until { $brain.ready })
    $first = $brain.process.Id
    Check 'matar o Python faz reiniciar' $(
        $ok = $true
        foreach ($i in 1..3) { $old = $brain.process.Id; Stop-Process -Id $old -Force; [void](Gone $old); $ok = $ok -and (Until { $brain.process -and $brain.process.Id -ne $old -and $brain.ready }) }
        $ok)
    $old = $brain.process.Id; Stop-Process -Id $old -Force; [void](Gone $old); Update-SlimeBrain; Update-SlimeBrain
    Check 'na 4a queda não reinicia' ($brain.gaveUp -and -not $brain.process -and $diary.Count -eq 1)

    Reset-SlimeBrain
    [void](Until { $brain.ready })
    Check 'dorme é confirmado' $(Set-SlimeBrainSleep $true; Until { $brain.askedAt -eq [DateTime]::MinValue } 5)
    Check 'dorme fica marcado' $q.dormindo
    Set-SlimeBrainSleep $false; [void](Until { $brain.askedAt -eq [DateTime]::MinValue } 5)
    $brain.askedAt = [DateTime]::Now.AddSeconds(-3); $old = $brain.process.Id
    Check 'sem confirmação em 2 s, encerra e reinicia' (Until { $brain.process -and $brain.process.Id -ne $old -and $brain.ready })
    $id = $brain.process.Id; $s = [Diagnostics.Stopwatch]::StartNew(); Stop-SlimeBrain
    Check 'fechar leva menos de 1 s e o Python sai' ($s.ElapsedMilliseconds -lt 1000 -and (Gone $id)) "$($s.ElapsedMilliseconds) ms"

    # intenções: o corpo decide a hora
    $q.quiet = $false; $said = New-Object Collections.ArrayList; $bt = @{ Text='' }; $allow = $true
    function Say($text, $frames, $priority = 0) { if ($allow -and -not $q.quiet) { $bt.Text = $text; [void]$said.Add($text) } }
    $t0 = [DateTime]::Now
    Receive-SlimeIntention ([pscustomobject]@{ id=1; quer='comentar'; texto='tarde demais'; validade=600; porque='teste' })
    $allow = $false; Update-SlimeIntentions $t0
    Check 'segurada quando não é hora' ($said.Count -eq 0 -and $brain.thought -match 'não era hora')
    $allow = $true; Update-SlimeIntentions $t0.AddSeconds(601)
    Check 'validade de 600 s some depois' ($said.Count -eq 0 -and $brain.intentions.Count -eq 0 -and $brain.thought -match 'venceu')
    Receive-SlimeIntention ([pscustomobject]@{ id=2; quer='comentar'; texto='agora sim'; validade=600; porque='teste' })
    Update-SlimeIntentions ([DateTime]::Now)
    Check 'entregue quando pode, com o motivo' ($said[0] -eq 'agora sim' -and $brain.intentions.Count -eq 0 -and $brain.thought -match 'teste')
    $q.quiet = $true; Receive-SlimeIntention ([pscustomobject]@{ id=3; quer='comentar'; texto='no foco'; validade=600; porque='teste' })
    Update-SlimeIntentions ([DateTime]::Now)
    Check 'não fala em silêncio ou foco' ($said.Count -eq 1 -and $brain.thought -match 'silêncio'); $q.quiet = $false; $brain.intentions.Clear()

    # fase 2: chaves, conversa, balão, lembrete pedido pelo cérebro e energia
    $sent = New-Object Collections.ArrayList
    function Send-Brain([hashtable]$m) { [void]$sent.Add($m) }
    function Save-State { }
    $said.Clear(); $bt.Text = ''; $allow = $true; $q.commandSpeech = $false; $q.claude = $false; $q.privacidade = 'fechado'; $brain.channel = 1
    Check 'claude on manda o ajuste e mostra o contrato uma vez' $(
        [void](Invoke-SlimeBrainCommand 'claude on'); [void](Invoke-SlimeBrainCommand 'claude on')
        $q.claude -and @($sent | Where-Object { $_.chave -eq 'claude' }).Count -eq 2 -and @($said | Where-Object { $_ -match 'sai do computador' }).Count -eq 1)
    Check 'privacidade resumo' ((Invoke-SlimeBrainCommand 'privacidade resumo') -and $q.privacidade -eq 'resumo')
    Check 'privacidade janela segue para o comando antigo' (-not (Invoke-SlimeBrainCommand 'privacidade janela off'))
    $sent.Clear(); [void](Invoke-SlimeBrainCommand 'memorias limpar')
    Check 'memorias limpar pede confirmação' ($sent.Count -eq 0)

    $ast = [Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'slime.ps1'), [ref]$null, [ref]$null)
    . ([scriptblock]::Create($ast.Find({ param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Run-Cmd' }, $true).Extent.Text))
    $did = New-Object Collections.ArrayList; $rem = New-Object Collections.ArrayList
    function Invoke-SlimeMindCommand($t) { $t -eq 'por que?' }
    function Open-Notes { [void]$did.Add('cmd') }; function Open-Tasks { [void]$did.Add('cmd') }; function Open-Agenda { [void]$did.Add('cmd') }
    function Open-World { [void]$did.Add('cmd') }; function Hide-Slime { [void]$did.Add('cmd') }
    function Add-NaturalRem($t) { if ($t -match 'amanh|daqui') { [void]$did.Add('lembrete'); $true } else { $false } }
    function Add-Rem($due, $text) { [void]$did.Add('lembrete'); [void]$rem.Add(@{ due=$due; text=$text }) }
    function Emo { }; function Parse-Minutes { 1 }
    $routes = @(
        @('?notas','conversa'), @('? oi','conversa'), @('?15 reunião','conversa'), @('?daqui a 2 horas ligar','conversa'),
        @('notas','cmd'), @('tarefas','cmd'), @('agenda','cmd'), @('jardim','cmd'),
        @('acha que dá tempo amanhã às 15h?','conversa'), @('vai chover?','conversa'), @('o que é isso?','conversa'), @('daqui a pouco chega?','conversa'),
        @('15 reunião','lembrete'), @('daqui a 2 horas ligar','lembrete'), @('me lembra amanhã de ligar','lembrete'), @('reunião daqui a pouco','lembrete'),
        @('estou cansado','conversa'), @('que dia difícil','conversa'), @('obrigado','conversa'), @('pensa comigo','conversa'))
    foreach ($on in $true, $false) {
        $q.claude = $on; $wrong = @()
        foreach ($r in $routes) {
            $sent.Clear(); $did.Clear(); $said.Clear()
            Run-Cmd $r[0]
            $got = if (@($sent | Where-Object { $_.tipo -eq 'fala' }).Count) { 'conversa' } elseif ($did.Count) { $did[0] } else { 'nada' }
            $want = if ($on -or $r[1] -ne 'conversa') { $r[1] } elseif ($r[0] -match 'amanh|daqui' -and $r[0] -notmatch '^\?') { 'lembrete' } elseif ($r[0] -match '^\?') { 'conversa' } else { 'nada' }
            if ($got -ne $want) { $wrong += "$($r[0]) => $got" }
        }
        Check "roteamento de 20 frases com claude $(if ($on) {'on'} else {'off'})" (-not $wrong) ($wrong -join '; ')
    }

    $q.claude = $true; $said.Clear(); $brain.intentions.Clear()
    Receive-SlimeIntention ([pscustomobject]@{ id='c1'; quer='comentar'; texto='antigo'; validade=600; porque='x' })
    Receive-SlimeIntention ([pscustomobject]@{ id='c2'; quer='responder'; texto=(('palavra ' * 60).Trim()); validade=600; porque='você perguntou' })
    Update-SlimeIntentions ([DateTime]::Now)
    Check 'resposta passa na frente e cabe em 220' ($said[0].Length -le 220 -and $said[0] -match '^palavra' -and $said[0] -match 'conta mais')
    [void](Invoke-SlimeBrainCommand 'conta mais')
    Check 'conta mais mostra o resto' ($said[1] -match '^palavra' -and $said[1].Length -le 220)
    $did.Clear(); Receive-SlimeIntention ([pscustomobject]@{ id='c3'; quer='criar_lembrete'; texto='ligar'; quando='2030-01-02 09:00'; validade=600; porque='x' })
    Check 'lembrete pedido pelo cérebro é criado pelo corpo' ($did[0] -eq 'lembrete' -and $rem[$rem.Count-1].due.Year -eq 2030)
    $said.Clear(); $q.mood = 50; $q.hunger = 10
    Receive-SlimeMessage ([pscustomobject]@{ tipo='energia'; nivel=0 }); Receive-SlimeMessage ([pscustomobject]@{ tipo='energia'; nivel=0 })
    Check 'energia zero fala uma vez e não mexe no humor' ($said.Count -eq 1 -and $said[0] -match 'Pensei demais' -and $q.mood -eq 50 -and $q.hunger -eq 10 -and $q.fuel -eq 0)
    Receive-SlimeMessage ([pscustomobject]@{ tipo='pensando'; ligado=$true })
    Check 'pensando liga' $q.thinking
    Receive-SlimeMessage ([pscustomobject]@{ tipo='pensando'; ligado=$false })
    $brain.channel = $null; $brain.intentions.Clear(); Remove-Item Function:\Send-Brain
    . (Join-Path $work 'slime-brain.ps1')

    # um Python que conecta e nunca lê: quem desenha não pode esperar por ele
    $name = 'slime-test-' + [guid]::NewGuid().ToString('N'); $ch = [SlimeChannel]::new($name)
    $mute = Start-Process python -ArgumentList '-c', "`"import time;a=open(r'\\.\pipe\$name-sentidos','rb');b=open(r'\\.\pipe\$name-intencoes','wb');time.sleep(20)`"" -PassThru -WindowStyle Hidden
    $s = [Diagnostics.Stopwatch]::StartNew(); while (-not $ch.Connected -and $s.Elapsed.TotalSeconds -lt 10) { Start-Sleep -Milliseconds 50 }
    $line = '{"v":1,"tipo":"sentido","que":"' + ('x' * 2000) + '"}'; $s.Restart()
    foreach ($i in 1..500) { [void]$ch.Send($line) }
    Check '500 envios sem leitor não travam' ($s.ElapsedMilliseconds -lt 500) "$($s.ElapsedMilliseconds) ms"
    $s.Restart(); $ch.Dispose(); Check 'fechar com envio preso não trava' ($s.ElapsedMilliseconds -lt 1000) "$($s.ElapsedMilliseconds) ms"
    Stop-Process -Id $mute.Id -Force

    # matar o corpo à força encerra o Python
    $child = Join-Path $work 'corpo.ps1'
    [IO.File]::WriteAllText($child, @'
Add-Type -Path (Join-Path $PSScriptRoot 'slime-channel.cs')
$q = @{ dormindo = $false }; $cv = @{ Visibility = 'Visible' }; $twin = $null
function Add-SlimeDiary($t) { }; function Log-Err($w, $e) { }
. (Join-Path $PSScriptRoot 'slime-brain.ps1')
while (-not $brain.ready) { Update-SlimeBrain; Start-Sleep -Milliseconds 100 }
[IO.File]::WriteAllText((Join-Path $PSScriptRoot 'pid.txt'), [string]$brain.process.Id)
Start-Sleep 60
'@, [Text.UTF8Encoding]::new($true))
    $body = Start-Process powershell -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$child`"" -PassThru -WindowStyle Hidden
    $s = [Diagnostics.Stopwatch]::StartNew(); while (-not (Test-Path "$work\pid.txt") -and $s.Elapsed.TotalSeconds -lt 30) { Start-Sleep -Milliseconds 200 }
    Start-Sleep -Milliseconds 300; $id = [int](Get-Content "$work\pid.txt"); Stop-Process -Id $body.Id -Force
    Check 'matar o corpo encerra o Python' (Gone $id)
} finally {
    if ($brain) { Stop-SlimeBrain }
    Start-Sleep -Milliseconds 500
    Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue
}
if ($fail.Count) { "$($fail.Count) falha(s): $($fail -join ', ')"; exit 1 } else { 'Cérebro: tudo certo.'; exit 0 }
