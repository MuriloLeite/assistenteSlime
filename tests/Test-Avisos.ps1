# Avisos do Claude Code: o gancho grava só o necessário e a caixa vira uma fala.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-caixa.ps1'))) { $root = $PSScriptRoot }
$fail = @()
function Check($name, $ok, $detail = '') { if ($ok) { "  ok   $name $detail" } else { "  FALHA $name $detail"; $script:fail += $name } }
$work = Join-Path ([IO.Path]::GetTempPath()) ('slime-avisos-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory $work | Out-Null
try {
    Copy-Item (Join-Path $root 'slime-avisa.ps1'), (Join-Path $root 'slime-caixa.ps1') $work
    $boxDir = Join-Path $work 'cerebro\dados\caixa'
    function Hook($event, [string]$stdin) {
        $psi = [Diagnostics.ProcessStartInfo]::new('powershell.exe', "-NoProfile -ExecutionPolicy Bypass -File `"$work\slime-avisa.ps1`" $event")
        $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true; $psi.RedirectStandardInput = $true; $psi.RedirectStandardOutput = $true
        $s = [Diagnostics.Stopwatch]::StartNew(); $p = [Diagnostics.Process]::Start($psi)
        $bytes = [Text.Encoding]::UTF8.GetBytes($stdin); $p.StandardInput.BaseStream.Write($bytes, 0, $bytes.Length); $p.StandardInput.Close()
        $out = $p.StandardOutput.ReadToEnd(); $p.WaitForExit()
        @{ code = $p.ExitCode; out = $out; ms = $s.ElapsedMilliseconds }
    }
    $json = '{"session_id":"abc","cwd":"C:\\dev\\projetão","hook_event_name":"UserPromptSubmit","prompt":"SEGREDO ' + ('x' * 3000000) + '"}'
    foreach ($case in @(@('vazia', ''), @('invalida', '{{{ nada'), @('enorme', $json))) {
        $r = Hook 'UserPromptSubmit' $case[1]
        Check "entrada $($case[0]): não falha, não fala, menos de 3 s" ($r.code -eq 0 -and $r.out -eq '' -and $r.ms -lt 3000) "$($r.ms) ms"
    }
    $files = @(Get-ChildItem $boxDir -Filter *.txt)
    $text = if ($files) { [IO.File]::ReadAllText($files[0].FullName) } else { '' }
    Check 'grava um aviso, sem o texto enviado' ($files.Count -eq 1 -and $text -notmatch 'SEGREDO|xxxx' -and $text.Length -lt 300 -and $text -match 'projetão')

    . (Join-Path $work 'slime-caixa.ps1')
    $now = [DateTime]::UtcNow
    function Put($event, $session, $agoSeconds, $folder = 'proj') {
        New-Item -ItemType Directory $boxDir -Force | Out-Null
        [IO.File]::WriteAllText((Join-Path $boxDir ([guid]::NewGuid().ToString('N') + '.txt')), "$event`t$session`t$($now.AddSeconds(-$agoSeconds).Ticks)`t$folder")
    }
    Remove-Item "$boxDir\*"
    Put 'UserPromptSubmit' 's1' 90; Put 'Stop' 's1' 0
    $said = Read-SlimeInbox $now
    Check 'tarefa de mais de 60 s avisa com a duração' ($said -match 'Terminou' -and $said -match '1 min 30 s' -and $said -match 'proj') $said
    Put 'UserPromptSubmit' 's2' 20; Put 'Stop' 's2' 0
    Check 'tarefa curta não avisa' ($null -eq (Read-SlimeInbox $now))
    Put 'Notification' 's3' 700
    Check 'aviso de mais de 10 min é descartado' ($null -eq (Read-SlimeInbox $now) -and -not (Get-ChildItem $boxDir))
    foreach ($i in 1..10) { Put 'Notification' "n$i" 1 }
    $said = Read-SlimeInbox $now
    Check 'dez avisos juntos viram uma fala' (@($said).Count -eq 1 -and $said -match 'esperando' -and $said -match '10') $said
    Put 'StopFailure' 's4' 1
    Check 'erro avisa' ((Read-SlimeInbox $now) -match 'parou com erro')
    foreach ($i in 1..6) { Put 'UserPromptSubmit' "m$i" 100 'p2'; Put 'Stop' "m$i" 0 'p2'; $said = Read-SlimeInbox $now }
    Check 'depois de 5 tarefas, o normal da pasta não é comentado' ($null -eq $said)
    Put 'UserPromptSubmit' 'm7' 400 'p2'; Put 'Stop' 'm7' 0 'p2'
    Check 'mais que o triplo é comentado' ((Read-SlimeInbox $now) -match 'Terminou')
} finally { Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue }
if ($fail.Count) { "$($fail.Count) falha(s): $($fail -join ', ')"; exit 1 } else { 'Avisos: tudo certo.'; exit 0 }
