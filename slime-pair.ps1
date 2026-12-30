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
    $step=Receive-SlimeInvite 1.0
    if ($step -and $rnd.NextDouble() -ge (Get-SlimeWillingness $false $step)) { return }
    if (-not $step) { return }
    $context.plan=@($step); $context.planUntil=[datetime]::Now.AddSeconds(60); $context.wait=[datetime]::MinValue; $context.origin='convite'
    Add-SlimeEpisode 'o outro me chamou para ir junto'
}

# ---- um corpo esbarra no outro
# Cada um publica onde está em memória compartilhada; o primeiro calcula a batida e avisa o segundo.
$slimeBodiesName='SlimeCorpos'; $slimeBodies=$null
function Get-SlimeBodies {
    if (-not $script:slimeBodies) {
        # o arquivo fica guardado: sem ele o coletor de lixo apaga o nome e o outro cria uma memória só dele
        $script:slimeBodiesFile=[IO.MemoryMappedFiles.MemoryMappedFile]::CreateOrOpen($slimeBodiesName,512)
        $script:slimeBodies=$slimeBodiesFile.CreateViewAccessor()
    }
    $script:slimeBodies
}
# slot 1 e 2: corpos. slot 3: empurrão para o segundo.
function Write-SlimeSlot([int]$slot, [double[]]$values) {
    $view=Get-SlimeBodies; $at=128*($slot-1)
    for ($i=0; $i -lt $values.Count; $i++) { $view.Write([long]($at+8+8*$i), $values[$i]) }
    $view.Write([long]$at, [double][datetime]::Now.Ticks)   # o carimbo por último
}
function Write-SlimeBody([int]$slot, $values) { Write-SlimeSlot $slot $values }
function Read-SlimeSlot([int]$slot, [int]$count) {
    $view=Get-SlimeBodies; $at=128*($slot-1)
    $stamp=$view.ReadDouble([long]$at)
    if ([datetime]::Now.Ticks - $stamp -gt 3000000) { return }
    $stamp
    for ($i=0; $i -lt $count; $i++) { $view.ReadDouble([long]($at+8+8*$i)) }
}
function Read-SlimeBody([int]$slot) {
    $v=@(Read-SlimeSlot $slot 10)
    if ($v.Count) { @{ monitor=$v[1]; x=$v[2]; h=$v[3]; vx=$v[4]; vh=$v[5]; r=$v[6]; held=$v[7]; gesture=$v[8]; asleep=$v[9]; hurt=$v[10] } }
}

# Choque de dois corpos redondos de mesmo peso; quem está na mão pesa como parede. $null: não encostam.
function Get-SlimeBump($a, $b) {
    $dx=$a.x-$b.x; $dh=$a.h-$b.h; $d=[math]::Sqrt($dx*$dx+$dh*$dh); $reach=$a.r+$b.r
    if ($d -ge $reach) { return }
    if ($d -lt 1) { $nx=1.0; $nh=0.0 } else { $nx=$dx/$d; $nh=$dh/$d }
    $closing=-(($a.vx-$b.vx)*$nx + ($a.vh-$b.vh)*$nh)
    $force=[math]::Max(0.0, $closing)
    $free=[int](-not $a.held) + [int](-not $b.held)
    $j=if ($free) { 1.75*$force/$free } else { 0 }
    $push=($reach-$d)/[math]::Max(1,$free)
    # quanto da aproximação foi de $a: a culpa é de quem se movia
    $mine=[math]::Max(0.0, -([double]$a.vx*$nx + [double]$a.vh*$nh)); $theirs=[math]::Max(0.0, [double]$b.vx*$nx + [double]$b.vh*$nh)
    $share=if ($mine+$theirs) { $mine/($mine+$theirs) } else { .5 }
    $out=@{ force=$force; share=$share; x=($a.x+$b.x)/2; h=($a.h+$b.h)/2 }
    foreach ($side in @(@('a',$a,1),@('b',$b,-1))) {
        $body=$side[1]; $k=$side[2]*$(if ($body.held) { 0 } else { 1 })
        $out[$side[0]]=@{ vx=$body.vx+$k*$j*$nx; vh=$body.vh+$k*$j*$nh; dx=$k*$push*$nx }
    }
    $out
}

function Add-SlimeBumpMemory([double]$share, [double]$force) {
    if ($force -lt 3 -or -not (Get-Command Add-SlimeEpisode -ErrorAction SilentlyContinue)) { return }
    $text=if ($share -gt .6) { 'bati no outro' } elseif ($share -lt .4) { 'o outro bateu em mim' } else { 'batemos um no outro' }
    Add-SlimeEpisode $text ([int][math]::Min(100, $force*5))
}

# O efeito no meu corpo: batida forte me joga; encostão só me afasta.
function Step-SlimeHit($mine, [double]$force) {
    if ($q.drag -or $q.st -in 'blend','toy','wall','peel','ceil','portal','passar','entrar','morph') { return }
    if ($force -lt 3) {
        # encostar de leve faz a dor passar mais depressa e conta como companhia
        if ($slimePain -and [datetime]::Now -ge $slimeOtherSeen.touch) { $slimeOtherSeen.touch=[datetime]::Now.AddSeconds(10); $slimePain.Touch([datetime]::Now.Ticks/1e7); if ($mind) { $mind.Company() } } $q.x=[FX]::Clamp($q.x+$mine.dx*.3, $minX, $maxX); if ($force -gt .5) { $q.wob=.5 }; return }
    $q.vx=[FX]::Clamp($mine.vx, -18, 18); $q.vh=[FX]::Clamp($mine.vh, -14, 14)
    if ($q.h -lt 2) { $q.vh=[math]::Max($q.vh, 2 + $force*.3) }   # no chão, sai do chão
    $q.x=[FX]::Clamp($q.x+$mine.dx, $minX, $maxX)
    if ($context) { $context.doing=$null }
    $q.hurled='outro'
    if (Get-Command Note-SlimeImpact -ErrorAction SilentlyContinue) { Note-SlimeImpact 'outro' $force }
    Set-State 'fall'
    $q.wob=[math]::Min(1.25, .5+$force/16); if ($force -ge 8) { $q.shake=8 }
}

$slimeBumpState=@{ x=0.0; h=0.0; frame=0; push=0.0 }
# Chamada a cada quadro.
function Update-SlimeBump {
    $me=1+[int][bool]$env:MASCOTE_PERFIL; $last=$slimeBumpState
    $vx=$q.x-$last.x; $vh=$q.h-$last.h; $last.x=$q.x; $last.h=$q.h
    if ([math]::Abs($vx) -gt 60 -or [math]::Abs($vh) -gt 60) { $vx=0; $vh=0 }   # pulou de tela, não voou
    $monitor=[double]("$($q.monitorName)" -replace '\D','' -replace '^$','0')
    Write-SlimeBody $me @($monitor, $q.x, $q.h, $vx, $vh, (12*$S), [int][bool]$q.drag, [array]::IndexOf($slimeGestureStates,[string]$q.st), [int][bool]$q.dormindo, [double]$q.pain)
    if ($me -eq 2) {
        $p=@(Read-SlimeSlot 3 5)
        if ($p.Count -and $p[0] -ne $last.push) {
            $last.push=$p[0]; Step-SlimeHit @{ vx=$p[1]; vh=$p[2]; dx=$p[3] } $p[4]
            Add-SlimeBumpMemory (1-$p[5]) $p[4]
        }
        return
    }
    if ($last.frame -gt 0) { $last.frame-- }
    $other=Read-SlimeBody 2
    if (-not $other -or $other.monitor -ne $monitor) { return }
    $hit=Get-SlimeBump @{ x=$q.x; h=$q.h; vx=$vx; vh=$vh; r=12*$S; held=[int][bool]$q.drag } $other
    if (-not $hit -or $last.frame) { return }
    $last.frame=$(if ($hit.force -ge 3) { 18 } else { 3 })
    Write-SlimeSlot 3 @($hit.b.vx, $hit.b.vh, $hit.b.dx, $hit.force, $hit.share)
    Step-SlimeHit $hit.a $hit.force
    Add-SlimeBumpMemory $hit.share $hit.force
    if ($hit.force -ge 3) {
        Ring $hit.x ($gy0-$hit.h-10*$S) '#FFFFFF' 80 .5
    }
}

# ---- um percebe o outro: onde está, o que faz e o que diz
$slimeGestureStates='wave','boing','look','dance','stretch','inflate','espiar','farejar','sacudir','derreter','sol','tremer','pensar','ver','tocar','ouvir','provar','cochilar','respirar'
$slimeGestureSeen=@('acenar','pular','olhar em volta','balançar o corpo','esticar o corpo','inflar','esticar para um lado','encostar o rosto no chão','sacudir o corpo','escorrer no chão','achatar o corpo','vibrar','parar com o núcleo aceso','fixar os olhos','tocar o vidro','virar o corpo','encostar a boca no chão','fechar os olhos e amolecer','respirar devagar')
$slimeEarFile=Join-Path $PSScriptRoot 'ouvi.txt'
$slimeMouthFile=Join-Path $PSScriptRoot $(if ($env:MASCOTE_PERFIL) { '..\..\ouvi.txt' } else { 'perfis\2\ouvi.txt' })
$slimeOtherSeen=@{ ticks=[datetime]::Now.Ticks; gestures=@{}; hurt=[datetime]::MinValue; touch=[datetime]::MinValue }

function Get-SlimeOtherBody {
    $o=Read-SlimeBody $(if ($env:MASCOTE_PERFIL) { 1 } else { 2 })
    $monitor=[double]("$($q.monitorName)" -replace '\D','' -replace '^$','0')
    if ($o -and $o.monitor -eq $monitor -and [math]::Abs($o.x-$q.x) -le 600) { $o }
}
function Get-SlimeOtherText {
    $o=Get-SlimeOtherBody; if (-not $o) { return '' }
    $text="há outro corpo como o meu perto, à $(if ($o.x -lt $q.x) { 'esquerda' } else { 'direita' })"
    if ($o.asleep) { "$text, dormindo" } elseif ($o.gesture -ge 0) { "$text; ele acaba de $($slimeGestureSeen[[int]$o.gesture])" } else { $text }
}
function Send-SlimeSaid([string]$line) {
    try { [IO.File]::WriteAllText($slimeMouthFile,"$([datetime]::Now.Ticks)`t$line") } catch {}
}
function Watch-SlimeOther([datetime]$now) {
    $o=Get-SlimeOtherBody; if (-not $o) { return }
    $p=$null; try { $p=[IO.File]::ReadAllText($slimeEarFile).Split("`t") } catch {}
    if ($p.Count -eq 2 -and [long]$p[0] -gt $slimeOtherSeen.ticks) {
        $slimeOtherSeen.ticks=[long]$p[0]
        Add-SlimeEpisode $(if ($p[1] -like 'sinal_*') { "vi: o outro $($slimeDid[$p[1]])" } else { "o outro disse «$($p[1])»" })
        # um sinal que volta logo depois do meu: o sentido, se houver, é ele quem descobre
        if ($p[1] -like 'sinal_*' -and $context.signalSent -and ($now - $context.signalSent).TotalSeconds -le 30) {
            Add-SlimeEpisode 'pisquei e o outro respondeu'
            if ($brain.channel) { Send-Brain @{ tipo='efeito'; acao=$context.signalKind; respondeu=1 } }
            $context.signalSent=$null
        }
    }
    if ($slimePain) { $slimePain.Together+=1 }   # convivência: chamado uma vez por segundo
    # ver o outro encolhido mexe um pouco, mais quanto mais conviveram; nunca vira dor própria
    if ($o.hurt -gt .25 -and -not $q.dormindo -and $now -ge $slimeOtherSeen.hurt) {
        $slimeOtherSeen.hurt=$now.AddMinutes(1)
        Add-SlimeEpisode 'vi o outro se encolher'
        if ($mind -and $slimePain) { $mind.Echo(.10*[math]::Min(1,$slimePain.Together/72000)*$o.hurt) }
    }
    if ($o.gesture -lt 0 -or $o.asleep) { return }
    # o mesmo gesto só volta a chamar atenção depois de um tempo
    $seen=$slimeGestureSeen[[int]$o.gesture]
    if ($now -lt $slimeOtherSeen.gestures[$seen]) { return }
    $slimeOtherSeen.gestures[$seen]=$now.AddMinutes(10)
    Add-SlimeEpisode "vi o outro $seen"
}

function Test-SlimeParentAlive([int]$id) {
    try { -not [Diagnostics.Process]::GetProcessById($id).HasExited } catch { $false }
}

# O que você liga ou desliga no primeiro vale no segundo. Sem conseguir ler, tudo fechado.
function Get-SlimeSharedSettings([string]$file) {
    $sv=@{}
    try { $sv=ConvertFrom-SlimeState ([IO.File]::ReadAllText($file)) } catch {}
    $s=@{ manualQuiet=($sv.manualQuiet -ne '0'); privacidade=$(if ($sv.privacidade) { [string]$sv.privacidade } else { 'fechado' }) }
    if ($sv.ContainsKey('dormindo')) { $s.dormindo=$sv.dormindo -eq '1' }
    foreach ($k in 'internet','claude','weather','lerTela','observeWindow','observeTyping','observeCopy','observeDownloads') { $s[$k]=$sv[$k] -eq '1' }
    $s
}

# O segundo guarda até onde leu: o que você mandou apagar com ele fechado chega quando abre.
$slimeSeenFile=Join-Path $PSScriptRoot 'comandos-lidos.txt'
function Start-SlimeCommands {
    $script:chatStart=[datetime]::Now.Ticks; $script:chatSeen=$chatStart; $script:chatSaved=0
    try { $script:chatSeen=[long][IO.File]::ReadAllText($slimeSeenFile) } catch {}
}
function Sync-SlimeCommands {
    # espera o cérebro ligar (até 30 s) para o apagamento chegar também à memória dele
    if (-not ($brain -and $brain.channel) -and [datetime]::Now.Ticks - $chatStart -lt 300000000) { return }
    foreach ($line in @(Get-SlimeSharedNew $chatSeen)) {
        $script:chatSeen=$line.ticks
        # esconder ou aparecer antigo já não vale
        if ($line.ticks -lt $chatStart -and $line.text -match '^(esconder|ocultar|some|aparecer|mostrar|volta)$') { continue }
        Invoke-SlimeCommand $line.text
    }
    if ($chatSaved -ne $chatSeen) { try { [IO.File]::WriteAllText($slimeSeenFile,"$chatSeen"); $script:chatSaved=$chatSeen } catch {} }
}

# No segundo, a cada 2 s: fecha junto com o primeiro e segue os ajustes dele.
function Initialize-SlimeCompanion {
    $script:pairState=Join-Path $PSScriptRoot '..\..\estado.txt'
    $script:pairTimer=[Windows.Threading.DispatcherTimer]::new()
    $pairTimer.Interval=[TimeSpan]::FromSeconds(2)
    $pairTimer.Add_Tick({ Sync-SlimeCompanion })
    Start-SlimeCommands
    Sync-SlimeCompanion
    $pairTimer.Start()
}
function Sync-SlimeCompanion {
    if (-not (Test-SlimeParentAlive ([int]$env:MASCOTE_PAI))) { $win.Close(); return }
    $s=Get-SlimeSharedSettings $pairState
    foreach ($k in @($s.Keys)) {
        if ($q[$k] -eq $s[$k]) { continue }
        $q[$k]=$s[$k]
        if ($k -like 'observe*') { Reset-SlimeObservation $k }
        if ($k -eq 'dormindo') { Set-SlimeBrainSleep $s[$k] }
        if ($k -in 'privacidade','internet','claude' -and $brain -and $brain.channel) { Send-Brain @{ tipo='ajuste'; chave=$k; valor=$s[$k] } }
    }
    Sync-SlimeCommands
    Update-Silence
}
