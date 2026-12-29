# O segundo Slime é o mesmo programa rodando de perfis\2: mente, memória e rede são só dele.
# Carregado por slime.ps1 (dot-source).

# Só o código vai para lá; os dados do segundo nunca são tocados.
function Update-SlimeProfile([string]$root,[string]$dir) {
    $null=[IO.Directory]::CreateDirectory("$dir\cerebro")
    Copy-Item "$root\slime*.ps1","$root\slime*.cs","$root\slime*.json" $dir -Force
    if (Test-Path "$root\nunca-ler.txt") { Copy-Item "$root\nunca-ler.txt" $dir -Force }
    Copy-Item "$root\cerebro\*.py","$root\cerebro\*.md","$root\cerebro\*.json" "$dir\cerebro" -Force
}

function Start-SlimeCompanion {
    try {
        $dir=Join-Path $PSScriptRoot 'perfis\2'
        Update-SlimeProfile $PSScriptRoot $dir
        $psi=[Diagnostics.ProcessStartInfo]::new('powershell.exe', "-STA -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$dir\slime.ps1`"")
        $psi.UseShellExecute=$false; $psi.CreateNoWindow=$true; $psi.WorkingDirectory=$dir
        $psi.EnvironmentVariables['MASCOTE_PERFIL']='2'
        $psi.EnvironmentVariables['MASCOTE_PAI']=[string]$PID
        $psi.EnvironmentVariables['MASCOTE_VENV']=Join-Path $PSScriptRoot 'cerebro\.venv\Scripts\python.exe'
        $null=[Diagnostics.Process]::Start($psi)
    } catch { Log-Err 'segundo Slime' $_ }
}

# Quem resolve ir para casa ou mudar de tela chama o outro; ir ou não é com ele.
$slimeInviteFile=Join-Path $(if ($env:MASCOTE_PERFIL) { Split-Path (Split-Path $PSScriptRoot) } else { $PSScriptRoot }) 'chama.txt'
$slimeInviteSeen=[datetime]::Now.Ticks
function Send-SlimeInvite([string]$step) {
    try { [IO.File]::WriteAllText($slimeInviteFile,"$(1+[int][bool]$env:MASCOTE_PERFIL)`t$step`t$([datetime]::Now.Ticks)") } catch {}
}
function Receive-SlimeInvite([double]$chance) {
    try { $p=[IO.File]::ReadAllText($slimeInviteFile).Split("`t") } catch { return }
    if ($p.Count -ne 3 -or $p[0] -eq [string](1+[int][bool]$env:MASCOTE_PERFIL)) { return }
    $ticks=[long]$p[2]
    if ($ticks -le $slimeInviteSeen -or [datetime]::Now.Ticks-$ticks -gt 300000000) { return }   # vale por 30 s
    $script:slimeInviteSeen=$ticks
    if ((Get-Random -Maximum 1000)/1000.0 -lt $chance) { $p[1] }
}
function Update-SlimeInvite {
    if ((Test-SlimeBusy) -or $q.fixed -or $context.plan.Count) { return }
    $step=Receive-SlimeInvite (Get-SlimeWillingness $false)
    if (-not $step) { return }
    $context.plan=@($step); $context.planUntil=[datetime]::Now.AddSeconds(60); $context.wait=[datetime]::MinValue; $context.origin='convite'
    Add-SlimeMemory 'o outro me chamou para ir junto'
}

function Test-SlimeParentAlive([int]$id) {
    try { -not [Diagnostics.Process]::GetProcessById($id).HasExited } catch { $false }
}

# O que você liga ou desliga no primeiro vale no segundo. Sem conseguir ler, tudo fechado.
function Get-SlimeSharedSettings([string]$file) {
    $sv=@{}
    try { $sv=ConvertFrom-SlimeState ([IO.File]::ReadAllText($file)) } catch {}
    $s=@{ manualQuiet=($sv.manualQuiet -ne '0'); privacidade=$(if ($sv.privacidade) { [string]$sv.privacidade } else { 'fechado' }) }
    foreach ($k in 'internet','claude','weather','lerTela','observeWindow','observeTyping','observeCopy','observeDownloads') { $s[$k]=$sv[$k] -eq '1' }
    $s
}

# No segundo, a cada 2 s: fecha junto com o primeiro e segue os ajustes dele.
function Initialize-SlimeCompanion {
    $script:pairState=Join-Path $PSScriptRoot '..\..\estado.txt'
    $script:pairTimer=[Windows.Threading.DispatcherTimer]::new()
    $pairTimer.Interval=[TimeSpan]::FromSeconds(2)
    $pairTimer.Add_Tick({ Sync-SlimeCompanion })
    $script:chatSeen=[datetime]::Now.Ticks
    Sync-SlimeCompanion
    $pairTimer.Start()
}
function Sync-SlimeCompanion {
    if (-not (Test-SlimeParentAlive ([int]$env:MASCOTE_PAI))) { $win.Close(); return }
    $s=Get-SlimeSharedSettings $pairState
    foreach ($k in @($s.Keys)) {
        if ($q[$k] -eq $s[$k]) { continue }
        $q[$k]=$s[$k]
        if ($k -in 'privacidade','internet','claude' -and $brain -and $brain.channel) { Send-Brain @{ tipo='ajuste'; chave=$k; valor=$s[$k] } }
    }
    foreach ($line in @(Get-SlimeChatNew $chatSeen)) { $script:chatSeen=$line.ticks; Send-SlimeTalk $line.text 'local' }
    Update-Silence
}
