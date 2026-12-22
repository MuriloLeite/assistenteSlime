# Testes de fumaça do Slime. Uso:  powershell -STA -NoProfile -ExecutionPolicy Bypass -File tests\Test-Slime.ps1 [-Quick]
# Roda numa cópia temporária (não mexe no seu estado.txt nem no Slime aberto) e falha se qualquer etapa der erro.
param([switch]$Quick)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$work = Join-Path ([IO.Path]::GetTempPath()) ('slime-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory $work | Out-Null
Copy-Item (Join-Path $root 'slime*.ps1') $work
$fail = @()
function Check($name, $ok, $detail = '') { if ($ok) { "  ok   $name" } else { "  FALHA $name $detail"; $script:fail += $name } }

function Invoke-Slime($envVars, $seconds, $stopEarly) {
    $psi = [Diagnostics.ProcessStartInfo]::new('powershell.exe', "-STA -NoProfile -ExecutionPolicy Bypass -File `"$work\slime.ps1`"")
    $psi.WorkingDirectory = $work; $psi.UseShellExecute = $false; $psi.RedirectStandardError = $true
    $psi.EnvironmentVariables['TEMP'] = $work; $psi.EnvironmentVariables['TMP'] = $work
    foreach ($k in $envVars.Keys) { $psi.EnvironmentVariables[$k] = $envVars[$k] }
    $p = [Diagnostics.Process]::Start($psi)
    $errTask = $p.StandardError.ReadToEndAsync()
    $exited = $p.WaitForExit($seconds * 1000)
    if (-not $exited -and $stopEarly) { $p.Kill() }
    [pscustomobject]@{ Exited = $exited; Code = $(if ($exited) { $p.ExitCode } else { $null }); Stderr = $(if ($exited) { $errTask.Result } else { '' }) }
}

try {
    "1. Sintaxe"
    foreach ($f in Get-ChildItem $work -Filter 'slime*.ps1') {
        $e = $null; $t = $null
        [void][Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$t, [ref]$e)
        Check $f.Name ($e.Count -eq 0) ($e | Select-Object -First 1 | ForEach-Object { "linha $($_.Extent.StartLineNumber): $($_.Message)" })
    }

    "2. Folha de sprites (inclui formas, chapéus e poses de impacto)"
    $png = Join-Path $work 'sheet.png'
    $r = Invoke-Slime @{ MASCOTE_PREVIEW = $png } 60 $true
    Check 'gera o PNG' ((Test-Path $png) -and (Get-Item $png).Length -gt 5000)
    Check 'sem erro no stderr' ([string]::IsNullOrWhiteSpace($r.Stderr)) $r.Stderr

    "3. Estados forçados (o log de erros deve ficar vazio)"
    $states = if ($Quick) { 'idle,hop,fall,splat' } else {
        'idle,hop,excited,boing,wave,stretch,pet,fall,splat,sneeze,giggle,inflate,float,sleep,form1,form2,form3,form4,alertwater,alertcheer,cmdnivel,cmd15_teste,cmdtarefas,cmdliquidificador_on,cmdliquidificador_off,cmdtamanho_grande,cmdmovimento_reduzido,fall,splat,idle' }
    $n = ($states -split ',').Count
    $secs = 60 + 8 * $n
    $r = Invoke-Slime @{ MASCOTE_FORCE = $states } $secs $true
    $errLog = Join-Path $work 'slime-err.log'; $forceLog = Join-Path $work 'slime-force.log'
    $errs = if (Test-Path $errLog) { Get-Content $errLog | Select-Object -First 3 } else { @() }
    Check 'processo não caiu' (-not $r.Exited) "saiu com código $($r.Code)  $($r.Stderr)"
    Check 'slime-err.log vazio' ($errs.Count -eq 0) ($errs -join ' | ')
    $seen = if (Test-Path $forceLog) { Get-Content $forceLog | ForEach-Object { ($_ -split ' ')[1] } | Sort-Object -Unique } else { @() }
    foreach ($s in 'fall', 'splat') { if ($states -match "\b$s\b") { Check "passou pelo estado $s" ($seen -contains $s) } }

    "3b. Arremessos simulados (parede esquerda, direita e teto)"
    foreach ($case in @(@('throwleft','wall'), @('throwright','wall'), @('up','ceil'))) {
        # O arremesso só começa quando o Slime está parado (idle); se um aviso ocupar a vez, tenta de novo.
        for ($try = 1; $try -le 6; $try++) {
            foreach ($f in 'slime-err.log','slime-sim.log') { Remove-Item (Join-Path $work $f) -ErrorAction SilentlyContinue }
            [void](Invoke-Slime @{ MASCOTE_SIM = $case[0] } 45 $true)
            $sim = if (Test-Path (Join-Path $work 'slime-sim.log')) { Get-Content (Join-Path $work 'slime-sim.log') | ForEach-Object { ($_ -split ' ')[1] } | Sort-Object -Unique } else { @() }
            if ($sim -contains 'drag' -or $sim -contains 'fall') { break }
        }
        $errs = if (Test-Path (Join-Path $work 'slime-err.log')) { Get-Content (Join-Path $work 'slime-err.log') | Select-Object -First 2 } else { @() }
        if ($sim -contains 'drag' -or $sim -contains 'fall') { Check "$($case[0]): chega em $($case[1])" ($sim -contains $case[1]) ($sim -join ',') }
        else { "  pulado $($case[0]): o Slime estava ocupado e o arremesso não começou" }
        Check "$($case[0]): sem erros" ($errs.Count -eq 0) ($errs -join ' | ')
    }

    "4. Segunda instância deve sair sozinha (trava de instância única)"
    $a = [Diagnostics.Process]::Start([Diagnostics.ProcessStartInfo]@{ FileName = 'powershell.exe'; Arguments = "-STA -NoProfile -ExecutionPolicy Bypass -File `"$work\slime.ps1`""; WorkingDirectory = $work; UseShellExecute = $false })
    Start-Sleep 12
    $b = Invoke-Slime @{} 40 $true
    Check 'segunda instância encerra' $b.Exited
    if (-not $a.HasExited) { $a.Kill() }
}
finally {
    Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like "*$work*" } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    Start-Sleep 1
    Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue
}
if ($fail.Count) { "`n$($fail.Count) falha(s): $($fail -join ', ')"; exit 1 } else { "`nTudo certo."; exit 0 }
