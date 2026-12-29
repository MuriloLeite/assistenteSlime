# Testes dos sentidos e dos momentos, sem janela.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-senses.cs'))) { $root = $PSScriptRoot }   # cópia plana feita por Test-Slime.ps1
$fail = @()
function Check($name, $ok, $detail = '') { if ($ok) { "  ok   $name $detail" } else { "  FALHA $name $detail"; $script:fail += $name } }
Add-Type -Path (Join-Path $root 'slime-mind.cs'), (Join-Path $root 'slime-senses.cs')

# ---- digitação e trocas pelo relógio
$s = [SlimeSenses]::new()
$s.Tick(1, $true, 'code'); Check 'tecla recente conta como digitando' $s.Typing
foreach ($i in 1..11) { $s.Tick(1, $false, 'code') }
Check 'parou há mais de 10 s: não está digitando' (-not $s.Typing)
Check 'parte digitando nos últimos 60 s' ($s.TypingShare -gt 0 -and $s.TypingShare -lt 0.2) $s.TypingShare
foreach ($i in 1..60) { $s.Tick(1, $false, 'code') }
Check 'depois de 60 s a parte zera' ($s.TypingShare -eq 0)
foreach ($c in 'doc','chat','doc','chat') { $s.Tick(1, $false, $c) }
Check 'conta trocas de janela' ($s.Switches -eq 4) $s.Switches
$s.Tick(700, $false, 'chat'); Check 'trocas antigas saem da conta' ($s.Switches -eq 0) $s.Switches

# ---- estado de 48 números
function Ctx($c = 'code') { $x = [SlimeContext]::new(); $x.Ctx = $c; $x.SeeWindow = $true; $x.SeeTyping = $true; $x.Hour = 14.5; $x.Day = 3; $x.Battery = 0.8; $x.OnPower = $true; $x.NextMinutes = -1; $x }
function InRange($v) { $v.Length -eq 48 -and -not ($v | Where-Object { [double]::IsNaN($_) -or $_ -lt -1 -or $_ -gt 1 }) }
$m = [SlimeMind]::new(5); $s = [SlimeSenses]::new(); $s.Tick(1, $true, 'code')
$v = $s.State($m, (Ctx)); Check 'estado tem 48 valores entre -1 e 1' (InRange $v)
$m.Step(3*86400, 3, $true, $true, 0.5); $s.Tick(3*86400, $false, 'code')
Check 'três dias suspenso não estoura o estado' (InRange $s.State($m, (Ctx)))
$m.Mood = [double]::NaN; $x = Ctx; $x.Battery = [double]::NaN; $x.Hour = [double]::PositiveInfinity
Check 'NaN e infinito viram número válido' (InRange $s.State($m, $x))
$m = [SlimeMind]::new(5); $x = Ctx; $x.SeeTyping = $false; $x.SeeWindow = $false; $v = $s.State($m, $x)
Check 'observação desligada vira 0' ($v[21] -eq 0 -and $v[22] -eq 0 -and -not ($v[14..20] | Where-Object { $_ -ne 0 }))
$v = $s.State($m, (Ctx 'meet')); Check 'reunião marca só a posição 18' (($v[14..20] -join '') -eq '0000100') ($v[14..20] -join '')

# ---- 12 situações, na prioridade
function Sit($ctx, [scriptblock]$prep = {}, [string]$mode = '', [double]$idle = 0, [bool]$key = $false) {
    $s = [SlimeSenses]::new(); $s.IdleOverride = $idle; $s.Tick(1, $key, $ctx); & $prep $s; $x = Ctx $ctx
    if ($mode -eq 'focus') { $x.Focus = $true }
    $s.Situation($x)
}
$cases = @(
    @(0, (Sit 'meet' {} '' 400 $true)),            # ausente vence tudo
    @(1, (Sit 'meet' { param($s) $s.Mark('pet') })),
    @(2, (Sit 'meet' {} 'focus')),
    @(3, (Sit 'video' {} 'focus')),
    @(4, (Sit 'video' {} '' 0 $true)),
    @(5, (Sit 'code' {} '' 0 $true)),
    @(6, (Sit 'sheet' {} '' 0 $true)),
    @(7, (Sit '' {} '' 0 $true)),
    @(8, (Sit 'chat')),
    @(9, (Sit 'doc')),
    @(10, (Sit '' {} '' 90)),
    @(11, (Sit '')))
$wrong = @($cases | Where-Object { $_[0] -ne $_[1] } | ForEach-Object { "esperava $($_[0]), veio $($_[1])" })
Check 'cada situação sai na prioridade certa' (-not $wrong) ($wrong -join '; ')

# ---- momentos
$dir = Join-Path ([IO.Path]::GetTempPath()) ('slime-mom-' + [guid]::NewGuid().ToString('N'))
try {
    $v = [SlimeSenses]::new().State([SlimeMind]::new(2), (Ctx)); $v[0] = -1; $v[1] = 1; $v[2] = 0.5
    $now = [DateTime]::new(2026, 12, 23, 10, 0, 0, [DateTimeKind]::Utc)
    $a = [SlimeMoment]::new(); $a.Time = $now; $a.Act = 3; $a.Reward = -0.4; $a.Situation = 5; $a.Flags = 1; $a.State = $v
    [SlimeMoments]::Append($dir, $a)
    $file = (Get-ChildItem $dir)[0].FullName
    Check 'um momento ocupa 64 bytes' ((Get-Item $file).Length -eq 64)
    $b = [SlimeMoments]::Read($file)
    $near = -not (0..47 | Where-Object { [math]::Abs($b[0].State[$_] - $v[$_]) -gt 1/127.0 })
    Check 'gravar e ler devolve o mesmo' ($b.Length -eq 1 -and $b[0].Time -eq $now -and $b[0].Act -eq 3 -and [math]::Abs($b[0].Reward + 0.4) -lt 0.01 -and $b[0].Situation -eq 5 -and $b[0].Flags -eq 1 -and $near)
    $n = [SlimeMoment]::new(); $n.Time = $now; $n.State = $v; [SlimeMoments]::Append($dir, $n)
    Check 'sem recompensa continua sem recompensa' ([double]::IsNaN([SlimeMoments]::Read($file)[1].Reward) -and [SlimeMoments]::Read($file)[1].Act -eq 255)
    # sobra no fim (queda no meio da gravação): lê os inteiros e a próxima alinha
    $f = [IO.File]::Open($file, 'Append'); $f.Write((New-Object byte[] 30), 0, 30); $f.Close()
    Check 'arquivo com sobra lê os registros inteiros' ([SlimeMoments]::Read($file).Length -eq 2)
    [SlimeMoments]::Append($dir, $a)
    Check 'gravação seguinte alinha' ((Get-Item $file).Length -eq 192 -and [SlimeMoments]::Read($file).Length -eq 3)
    Check 'arquivo que não existe lê vazio' ([SlimeMoments]::Read((Join-Path $dir 'nada.bin')).Length -eq 0)
    # limpeza: depois de 180 dias fica 1 em cada 6, sem perder os com recompensa
    $old = $now.AddDays(-200); Remove-Item (Join-Path $dir '*')
    foreach ($i in 0..59) { $k = [SlimeMoment]::new(); $k.Time = $old.AddSeconds(10*$i); $k.State = $v; if ($i % 20 -eq 7) { $k.Reward = 1 }; [SlimeMoments]::Append($dir, $k) }
    [SlimeMoments]::Thin($dir, $now)
    $path=(Get-ChildItem $dir -Filter '*.bin').FullName
    $left = [SlimeMoments]::Read($path)
    Check 'resumo verificável' ([SlimeMoments]::CheckedSummary($path,$left) -eq [SlimeMoments]::Summary($left))
    [IO.File]::WriteAllText([IO.Path]::ChangeExtension($path,'.sum'),'inválido')
    Check 'resumo adulterado é ignorado' (-not [SlimeMoments]::CheckedSummary($path,$left))
    Check 'limpeza reduz o antigo e guarda as recompensas' ($left.Length -lt 20 -and @($left | Where-Object { -not [double]::IsNaN($_.Reward) }).Count -eq 3) "$($left.Length)"
    $size = (Get-ChildItem $dir)[0].Length; [SlimeMoments]::Thin($dir, $now)
    Check 'limpar de novo não encolhe mais' ((Get-ChildItem $dir)[0].Length -eq $size)
} finally { Remove-Item $dir -Recurse -Force -ErrorAction SilentlyContinue }

if ($fail.Count) { "$($fail.Count) falha(s): $($fail -join ', ')"; exit 1 } else { 'Sentidos: tudo certo.'; exit 0 }
