# Testes do Slime. Uso:  powershell -STA -NoProfile -ExecutionPolicy Bypass -File tests\Test-Slime.ps1 [-Quick]
# Cada caso roda numa cópia temporária própria (não mexe no seu estado.txt nem no Slime aberto) e vários rodam ao mesmo tempo.
param([switch]$Quick)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$work = Join-Path ([IO.Path]::GetTempPath()) ('slime-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory $work | Out-Null
$fail = @(); $clock = [Diagnostics.Stopwatch]::StartNew()
function Check($name, $ok, $detail = '') { if ($ok) { "  ok   $name" } else { "  FALHA $name $detail"; $script:fail += $name } }

function New-SlimeCopy([string]$name) {
    $dir = Join-Path $work $name; New-Item -ItemType Directory $dir | Out-Null
    Copy-Item (Join-Path $root 'slime*.ps1'), (Join-Path $root 'slime*.cs'), (Join-Path $root 'slime*.json') $dir
    if ($name -eq 'Test-Train') { Copy-Item (Join-Path $PSScriptRoot 'SlimeTrainChecks.cs') $dir }
    if ($name -eq 'Test-Lives') { Copy-Item (Join-Path $PSScriptRoot 'SlimeLives.cs') $dir }
    if ($name -eq 'Test-Effects') { Copy-Item (Join-Path $PSScriptRoot 'SlimeEffects.cs') $dir }
    if ($name -eq 'Test-Soul') {
        [void][IO.Directory]::CreateDirectory("$dir\cerebro")
        Copy-Item "$root\cerebro\alma.py","$root\cerebro\banco.py" "$dir\cerebro"
    }
    $dir
}
# Inicia sem esperar. $done recebe a pasta do caso e diz se ele já mostrou o que precisava.
function Start-Case([string]$name, [hashtable]$vars, [int]$seconds, [scriptblock]$done = { $false }, [string]$script = 'slime.ps1', [string]$dir = '') {
    if (-not $dir) { $dir = New-SlimeCopy $name }
    $psi = [Diagnostics.ProcessStartInfo]::new('powershell.exe', "-STA -NoProfile -ExecutionPolicy Bypass -File `"$dir\$script`"")
    $psi.WorkingDirectory = $dir; $psi.UseShellExecute = $false; $psi.CreateNoWindow = $true; $psi.RedirectStandardError = $true; $psi.RedirectStandardOutput = $true
    $psi.EnvironmentVariables['MASCOTE_TEST'] = '1'; $psi.EnvironmentVariables['TEMP'] = $dir; $psi.EnvironmentVariables['TMP'] = $dir
    foreach ($k in $vars.Keys) { $psi.EnvironmentVariables[$k] = $vars[$k] }
    $p = [Diagnostics.Process]::Start($psi)
    @{ name=$name; dir=$dir; process=$p; done=$done; limit=[DateTime]::Now.AddSeconds($seconds); finished=$false; stderr=$p.StandardError.ReadToEndAsync(); stdout=$p.StandardOutput.ReadToEndAsync() }
}
function Wait-Cases($cases) {
    while (@($cases | Where-Object { -not $_.finished }).Count) {
        foreach ($c in $cases) {
            if ($c.finished) { continue }
            $c.exited = $c.process.HasExited; $c.reached = [bool](& $c.done $c.dir)
            if ($c.exited -or $c.reached -or [DateTime]::Now -gt $c.limit) { if (-not $c.exited) { $c.process.Kill(); $c.process.WaitForExit() }; $c.finished = $true }
        }
        Start-Sleep -Milliseconds 400
    }
}
# No máximo metade dos núcleos: o computador continua usável enquanto testa.
function Invoke-Cases($plans) {
    $slots = [math]::Max(2, [math]::Min(8, [int]([Environment]::ProcessorCount/2))); $done = @()
    for ($i = 0; $i -lt $plans.Count; $i += $slots) { $batch = @($plans[$i..([math]::Min($plans.Count,$i+$slots)-1)] | ForEach-Object { & $_ }); Wait-Cases $batch; $done += $batch }
    $done
}
function Read-Log($case, [string]$file) { $path = Join-Path $case.dir $file; if (Test-Path $path) { @(Get-Content $path) } else { @() } }
function Test-NoErrors($case) { $errs = @(Read-Log $case 'slime-err.log' | Select-Object -First 2); Check "$($case.name): sem erros" ($errs.Count -eq 0) ($errs -join ' | ') }

$groups = [ordered]@{
    corpo      = 'idle,hop,excited,boing,wave,stretch,pet,fall,splat,sneeze,giggle,espiar,farejar,sacudir,derreter,sol,tremer,pensar,ver,tocar,ouvir,provar,cochilar,respirar'
    cerebro    = 'idle,cmddorme,idle,cmdacorda,idle'
    movimento  = 'movementtest,movementstop,idle'
    esconder   = 'idle,cmddividir,hide,hidetyping,idle'
    formas     = 'inflate,float,sleep,form1,form2,form3,form4,alertwater,alertcheer'
    comandos   = 'cmdnivel,cmd15_teste,cmdtarefas,cmdtamanho_grande,cmdmovimento_reduzido,cmdtamanho_pequeno,cmdtom_acido,cmdresumo,cmdtom_normal,cmdtamanho_normal,fall,splat'
    brinquedos = 'cmdliquidificador_on,idle,cmdliquidificador_off,cmdprensa,idle,cmdpinball,idle,cmdcama_elástica,idle,cmdguardar_brinquedo,idle'
    dupla1     = 'cmddividir,idle,twinstack,idle,idle,twinleap,idle,twinhug,idle,twinchat,idle'
    dupla2     = 'cmddividir,idle,twinsulk,idle,twintug,idle,twinrace,idle,twinfruit,idle,idle'
    dupla3     = 'cmddividir,idle,cmdcama,twintoy,idle,idle,cmdguardar_brinquedo,flinch,idle,cmdjuntar,idle'
    dupla4     = 'cmddividir,idle,twincrash,idle,idle,fall,splat,idle'
}
if ($Quick) { foreach ($k in 'formas','brinquedos','dupla2','dupla3') { $groups.Remove($k) } }

try {
    "1. Sintaxe"
    foreach ($f in Get-ChildItem $root -Filter 'slime*.ps1') {
        $e = $null; $t = $null
        [void][Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$t, [ref]$e)
        Check $f.Name ($e.Count -eq 0) ($e | Select-Object -First 1 | ForEach-Object { "linha $($_.Extent.StartLineNumber): $($_.Message)" })
    }

    "2. Casos em paralelo"
    $plans = @()
    $plans += { Start-Case 'sprites' @{ MASCOTE_PREVIEW = "$work\sprites\sheet.png" } 60 }
    foreach ($name in $groups.Keys) {
        $plans += {
            $n = ($groups[$name] -split ',').Count
            $end = [scriptblock]::Create("param(`$dir) `$log = Get-Content `"`$dir\slime-force.log`" -Tail 1 -ErrorAction SilentlyContinue; `$log -and [int](`$log -split ' ')[0] -ge $(60+150*$n)")
            $dir = ''
            if ($name -eq 'cerebro') { $dir = New-SlimeCopy $name; Copy-Item (Join-Path $root 'cerebro') $dir -Recurse -Exclude dados,.venv,__pycache__ }
            Start-Case $name @{ MASCOTE_FORCE = $groups[$name] } (40 + 8*$n) $end 'slime.ps1' $dir
        }.GetNewClosure()
    }
    foreach ($throw in @(@('throwleft','wall'), @('throwright','wall'), @('up','ceil'))) {
        $plans += { Start-Case $throw[0] @{ MASCOTE_SIM = $throw[0] } 60 ([scriptblock]::Create("param(`$dir) `$log = `"`$dir\slime-sim.log`"; (Test-Path `$log) -and (Get-Content `$log -ErrorAction SilentlyContinue | Where-Object { `$_ -match ' $($throw[1]) ' })")) }.GetNewClosure()
    }
    foreach ($extra in Get-ChildItem $PSScriptRoot -Filter 'Test-*.ps1' | Where-Object Name -ne 'Test-Slime.ps1') {
        $plans += { $dir = New-SlimeCopy $extra.BaseName; Copy-Item $extra.FullName $dir; if ($extra.BaseName -eq 'Test-Brain') { New-Item -ItemType Directory "$dir\cerebro" | Out-Null; Copy-Item (Join-Path $root 'cerebro\*.py'), (Join-Path $root 'cerebro\*.md'), (Join-Path $root 'cerebro\*.json') "$dir\cerebro" }; Start-Case $extra.BaseName @{} 150 { $false } $extra.Name $dir }.GetNewClosure()
    }
    foreach ($case in (Invoke-Cases $plans)) {
        $name = $case.name
        if ($name -eq 'sprites') {
            $png = Join-Path $case.dir 'sheet.png'
            Check 'sprites: gera o PNG' ((Test-Path $png) -and (Get-Item $png).Length -gt 5000)
            Check 'sprites: sem erro' ([string]::IsNullOrWhiteSpace($case.stderr.Result)) $case.stderr.Result
        } elseif ($name -like 'Test-*') {
            $text = $case.stdout.Result.Trim(); Check $name ($case.exited -and $case.process.ExitCode -eq 0) "`n$text`n$($case.stderr.Result)"
        } elseif ($name -in 'throwleft','throwright','up') {
            $seen = @(Read-Log $case 'slime-sim.log' | ForEach-Object { ($_ -split ' ')[1] } | Sort-Object -Unique)
            Check "${name}: chega em $(if ($name -eq 'up') {'ceil'} else {'wall'})" $case.reached ($seen -join ','); Test-NoErrors $case
        } else {
            Check "${name}: vai até o fim" ($case.reached -and -not $case.exited) "$(if ($case.exited) { "saiu com código $($case.process.ExitCode)  $($case.stderr.Result)" } else { "parou em: $(Read-Log $case 'slime-force.log' | Select-Object -Last 1)" })"
            Test-NoErrors $case
            $log = (Read-Log $case 'slime-force.log') -join "`n"
            if ($name -eq 'movimento') {
                Check 'movimento: corpo executa e reflexo interrompe' ($log -match 'movement:started=True' -and
                    $log -match '(?m)^\d+ movement x=' -and $log -match 'movement:interrupted=True')
            }
            foreach ($s in 'fall','splat') { if ($groups[$name] -match "\b$s\b") { Check "${name}: passa por $s" ($log -match "(?m)^\d+ $s ") } }
            if ($groups[$name] -match 'cmddividir') { Check "${name}: os dois se separam" ($log -match 'twin:split') }
            if ($groups[$name] -match '\bhide\b') { Check "${name}: some, avisa lembrete e volta" ($log -match 'hide:escondeu=True,avisou=True,voltou=True,falando=True') ($log -split "`n" -match 'hide:') }
            if ($groups[$name] -match 'hidetyping') { Check "${name}: escondido não fica digitando para sempre" ($log -match 'hidetyping:digitando=False') }
            if ($name -eq 'cerebro') {
                Check 'cerebro: o processo subiu e criou o banco' (Test-Path (Join-Path $case.dir 'cerebro\dados\vida.db'))
                Check 'cerebro: dorme fica gravado no estado' ([bool]((Get-Content (Join-Path $case.dir 'estado.txt') -ErrorAction SilentlyContinue) -match '^dormindo='))
            }
            if ($groups[$name] -match 'hidetyping') {
                $moments = @(Get-ChildItem (Join-Path $case.dir 'cerebro\dados\momentos') -Filter '*.bin' -ErrorAction SilentlyContinue)
                Check "${name}: grava momentos de 64 bytes" ($moments.Count -gt 0 -and $moments[0].Length -ge 64 -and $moments[0].Length % 64 -eq 0)
            }
            if ($groups[$name] -match 'twincrash') { Check "${name}: os dois se juntam na batida" ($log -match 'twin:join-crash') }
        }
    }

    "2b. Cérebro em Python"
    if (Get-Command python -ErrorAction SilentlyContinue) {
        $out = cmd /c "python -B -m unittest discover -s `"$PSScriptRoot\cerebro`" 2>&1"
        Check 'testes do cérebro' ($LASTEXITCODE -eq 0) (($out | Select-Object -Last 12) -join "`n")
    } else { "  (sem Python: pulado)" }

    "3. Segunda instância deve sair sozinha (trava de instância única)"
    $first = Start-Case 'trava' @{} 90 { param($dir) Test-Path "$dir\slime.lock" }
    while (-not (Test-Path "$($first.dir)\slime.lock") -and [DateTime]::Now -lt $first.limit) { Start-Sleep -Milliseconds 300 }
    $second = Start-Case 'trava2' @{} 60 { $false } 'slime.ps1' $first.dir
    [void]$second.process.WaitForExit(60000)
    Check 'segunda instância encerra' $second.process.HasExited
    Check 'primeira continua aberta' (-not $first.process.HasExited)
    foreach ($c in $first, $second) { if (-not $c.process.HasExited) { $c.process.Kill() } }
}
finally {
    Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like "*$work*" } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    Start-Sleep 1
    Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue
}
$took = [int]$clock.Elapsed.TotalSeconds
if ($fail.Count) { "`n$($fail.Count) falha(s) em ${took}s: $($fail -join ', ')"; exit 1 } else { "`nTudo certo em ${took}s."; exit 0 }
