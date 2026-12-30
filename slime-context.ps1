# Falas por situação e passagem entre telas. As funções Get-* são puras (tests/Test-Context.ps1).
$context = @{ said=@{}; input=-1; lastActive=$null; since=$null; away=0; next=[datetime]::Now.AddMinutes(3); asked=$null
              hiddenAt=$null; home=$null; selfHome=$null; going=$null; goingUntil=[datetime]::MinValue; lastHome=[datetime]::Now; lastExplore=[datetime]::Now; memory=@(); plan=@(); planUntil=[datetime]::MinValue; wait=[datetime]::MinValue; toyUntil=$null; doing=$null; sight=$null; lookAt=[datetime]::MinValue; blur=0 }

# $facts: home (minutos em casa, se acabou de voltar para a tela), away (minutos de ausência que acabou agora), work (minutos sem pausa), sees (a pessoa está ao alcance da vista).
function Get-SlimeRemark($facts, $said, [datetime]$now) {
    if ($facts.home) { return @{ key='casa'; fact="atravessei a porta de volta depois de $([int]$facts.home) minutos do outro lado" } }
    foreach ($at in $said.Values) { if (($now - $at).TotalMinutes -lt 20) { return $null } }
    $ready = { param($key, $minutes) -not $said.ContainsKey($key) -or ($now - $said[$key]).TotalMinutes -ge $minutes }
    if (-not $facts.sees) { return $null }   # ele só comenta o que o corpo dele percebe
    if ($facts.away -ge 10) { return @{ key='volta'; fact="as teclas e o mouse voltaram a se mexer depois de $([int]$facts.away) minutos parados" } }
    if ($facts.work -ge 90 -and (& $ready 'pausa' 60)) { return @{ key='pausa'; fact="as teclas e o mouse não param há $([int]$facts.work) minutos" } }
    if (($now.Hour -ge 23 -or $now.Hour -lt 5) -and (& $ready 'noite' 480)) { return @{ key='noite'; fact='está escuro e as teclas continuam' } }
}

# A vista dele é a tela onde está: a pessoa só existe se o ponteiro ou a janela em uso estiverem nela. Nada além de qual tela.
function Test-SlimeSees {
    $screen = [Windows.Forms.Screen]
    $screen::FromPoint([Windows.Forms.Cursor]::Position).DeviceName -eq $q.monitorName -or
        $screen::FromHandle([W]::GetForegroundWindow()).DeviceName -eq $q.monitorName
}

function Get-SlimeNeighbor($screens, [string]$current, [int]$side) {
    $here = @($screens | Where-Object { $_.DeviceName -eq $current })[0]
    if (-not $here) { return $null }
    $a = $here.Bounds
    @($screens | Where-Object {
        $b = $_.Bounds
        $_.DeviceName -ne $current -and $b.Y -lt $a.Y + $a.Height -and $a.Y -lt $b.Y + $b.Height -and
            $(if ($side -lt 0) { $b.X + $b.Width -eq $a.X } else { $b.X -eq $a.X + $a.Width })
    })[0]
}

# Leva o Slime para a outra tela sem perder o movimento. $side: -1 esquerda, 1 direita.
function Move-SlimeAcross($screen, [double]$x, [bool]$dragged) {
    $h = $q.h; $vx = $q.vx; $vh = $q.vh; $dir = $q.dir
    Move-SlimeMonitor $screen.DeviceName
    if ($q.monitorName -ne $screen.DeviceName) { return }
    $q.x = [FX]::Clamp($x, $minX, $maxX); $q.h = [math]::Max(0.0, [math]::Min($h, $gy0 - 60)); $q.dir = $dir
    if ($dragged) { $q.drag = $true; Set-State 'drag' }
    elseif ($q.h -gt 1 -or [math]::Abs($vx) -gt 1) { $q.vx = $vx; $q.vh = $vh; Set-State 'fall' }
    else { Set-State 'hop' }
}

function Try-SlimeCross([int]$side) {
    if ($q.fixed -or $simMode) { return $false }   # as simulações de arremesso valem para uma tela só
    $screen = Get-SlimeNeighbor ([Windows.Forms.Screen]::AllScreens) $q.monitorName $side
    if (-not $screen) { return $false }
    $edge = [double]::MaxValue; if ($side -gt 0) { $edge = 0 }
    # no chão ele atravessa por uma passagem; arremessado, segue direto
    if ($q.h -lt 2 -and -not $q.reducedMotion) { $q.passage=@{ screen=$screen; edge=$edge }; Set-State 'passar' }
    else { Move-SlimeAcross $screen $edge $false }
    return $true
}

# Os lados que têm outra tela.
function Get-SlimeSides {
    if ($q.fixed -or $simMode) { return }
    foreach ($side in -1,1) { if (Get-SlimeNeighbor ([Windows.Forms.Screen]::AllScreens) $q.monitorName $side) { $side } }
}

function Get-SlimePlace([double]$x, [double]$left, [double]$right) {
    $part = ($x - $left) / [math]::Max(1, $right - $left)
    if ($part -lt .33) { 'esquerda' } elseif ($part -gt .67) { 'direita' } else { 'centro' }
}

# ---- memória curta, só enquanto o programa está aberto: o que ele fez e disse por vontade própria
# Registro do que ele decidiu e fez, só neste computador.
$slimeLogFile=Join-Path $PSScriptRoot 'decisoes.txt'
function Add-SlimeLog([string]$text) {
    try {
        [IO.File]::AppendAllText($slimeLogFile, ('{0:dd/MM HH:mm:ss}  {1}{2}' -f [datetime]::Now, ($text -replace '\s+',' '), "`r`n"))
        if ([IO.FileInfo]::new($slimeLogFile).Length -gt 200000) { [IO.File]::WriteAllLines($slimeLogFile, @([IO.File]::ReadAllLines($slimeLogFile) | Select-Object -Last 1000)) }
    } catch {}
}
# os dois, em ordem
function Get-SlimeLog {
    $other=Join-Path (Split-Path $slimeLogFile) 'perfis\2\decisoes.txt'
    $lines=foreach ($pair in @(@('Slime',$slimeLogFile),@('Slime 2',$other))) {
        if ([IO.File]::Exists($pair[1])) { foreach ($l in @([IO.File]::ReadAllLines($pair[1]) | Select-Object -Last 100)) { if ($l.Length -gt 16) { "$($l.Substring(0,14))  $($pair[0]): $($l.Substring(16))" } else { $l } } }
    }
    if ($lines) { (@($lines) | Sort-Object) -join "`r`n" } else { 'Nada registrado ainda.' }
}
function Add-SlimeMemory([string]$text, [string]$line='') {
    Add-SlimeLog $text
    $context.memory = @(@($context.memory) + @{ at=[datetime]::Now; text=$text; line=$line } | Select-Object -Last 24)
}
# o que aconteceu com ele e vale guardar além de hoje
function Add-SlimeEpisode([string]$text, [int]$force=0) {
    Add-SlimeMemory $text
    if ($brain -and $brain.channel) { Send-Brain @{ tipo='episodio'; texto=$text; forca=$force } }
}
function Get-SlimeMemory($memory, [datetime]$now) {
    foreach ($item in $memory) { "há $([int]($now - $item.at).TotalMinutes) min: $($item.text)" }
}

# Corretor do Windows: palavra que não existe ("Ateitei") vira silêncio. Sem o dicionário instalado, deixa passar.
function Test-SlimeSpelling([string]$text) {
    $box = [Windows.Controls.TextBox]::new()
    $box.Language = [Windows.Markup.XmlLanguage]::GetLanguage('pt-BR'); $box.SpellCheck.IsEnabled = $true
    $box.Text = $text -replace '\bslime\b', ''
    $box.GetNextSpellingErrorCharacterIndex(0, 'Forward') -lt 0
}

# ---- a sequência que o modelo compôs
$slimeSteps = @{ pular='boing'; acenar='wave'; olhar='look'; dancar='dance'; espreguicar='stretch'; inflar='inflate'
                 espiar='espiar'; farejar='farejar'; sacudir='sacudir'; derreter='derreter'; sol='sol'; tremer='tremer'
                 pensar='pensar'; ver='ver'; tocar='tocar'; ouvir='ouvir'; provar='provar'; cochilar='cochilar'; respirar='respirar' }
$slimeDid = @{ pular='pulou'; acenar='acenou'; olhar='olhou em volta'; dancar='dançou'; espreguicar='se espreguiçou'; inflar='inflou e flutuou'
    espiar='espiou'; farejar='farejou o chão'; sacudir='se sacudiu'; derreter='escorreu no chão'; sol='achatou o corpo'; tremer='vibrou o corpo'
    pensar='ficou pensando'; ver='ficou olhando'; tocar='cutucou a tela'; ouvir='ficou escutando'; provar='provou o chão'; cochilar='fechou os olhos e amoleceu'; respirar='respirou fundo'
    ir_para_casa='atravessou a porta do canto'; esperar='ficou parado'; ir_ao_outro='foi até o outro'; ir_esquerda='foi para a esquerda'; ir_centro='foi para o centro'; ir_direita='foi para a direita'
    ir_outra_tela='foi para a outra tela'; usar_brinquedo='entrou no objeto'
    sinal_um='piscou o núcleo uma vez'; sinal_dois='piscou o núcleo duas vezes'; sinal_longo='acendeu o núcleo por um tempo'; sinal_rapido='piscou o núcleo depressa' }

function Test-SlimeBusy { $q.quiet -or $q.dormindo -or $q.drag -or $cv.Visibility -eq 'Collapsed' }
function Stop-SlimePlan {
    $context.plan=@()
    $context.asked=$null
    $context.origin=$null
    $context.studyId=0
    $context.proposal=$null
}

# Vai pulando até $to. Falso se já está perto.
function Start-SlimeWalk([double]$to) {
    $distance = $to - $q.x
    if ([math]::Abs($distance) -lt 60) { return $false }
    Set-State 'hop'
    $q.hopV = 10.5; $air = 2*$q.hopV/.6 + 1   # quadros no ar por pulo
    $q.hops = [int][math]::Ceiling([math]::Abs($distance)/(5*$air)); $q.hopVx = [math]::Abs($distance)/($q.hops*$air)
    $q.dir = [math]::Sign($distance)
    $true
}

# Guarda como estava antes de agir; a diferença depois é o que a ação fez com ele.
function Start-SlimeDoing([string]$act, [datetime]$now) {
    Complete-SlimeDoing $now
    $q.painPeak=0.0
    $context.doing=@{ act=$act; at=$now; hunger=$q.hunger; sleepy=$q.sleepy; mood=$q.mood; x=$(if ($mind) { $mind.X.Clone() }) }
}
function Complete-SlimeDoing([datetime]$now) {
    $d=$context.doing; if (-not $d) { return }
    $context.doing=$null
    $felt=@{ tipo='efeito'; acao=$d.act; fome=[int]($q.hunger-$d.hunger); sono=[int]($q.sleepy-$d.sleepy); humor=[int]($q.mood-$d.mood); dor=[int](100*[double]$q.painPeak) }
    if ($d.x -and $mind) { foreach ($s in @(@('cansaco',1),@('tedio',3),@('curiosidade',4),@('contato',5),@('receio',6))) { $felt[$s[0]]=[int](100*($mind.X[$s[1]]-$d.x[$s[1]])) } }
    if ($brain.channel) { Send-Brain $felt }
}

# Verdadeiro quando o passo terminou de ser iniciado; falso quando ainda precisa chegar perto e tentar de novo.
function Invoke-SlimeStep([string]$step, [datetime]$now) {
    if ($step -eq 'esperar') { $context.wait = $now.AddSeconds(4) }
    elseif ($step -like 'sinal_*') { $q.signal=@{ kind=$step; from=$q.fr }; $context.signalSent=$now; $context.signalKind=$step; $context.wait=$now.AddSeconds(2); Send-SlimeSaid $step }
    elseif ($slimeHats.Contains($step) -or $slimeTrims.Contains($step) -or $slimeColors.Contains($step)) { Set-SlimeLook $step }
    elseif ($slimeSteps[$step]) {
        if ($step -eq 'acenar' -and $mind -and -not $mind.CanContact([SlimeMind+Contact]::Gesture)) { return $true }
        Set-State $slimeSteps[$step]
        if ($mind) { $mind.Practice($slimeSteps[$step]) }
        if ($step -eq 'acenar' -and $mind -and $q.st -eq 'wave') { Confirm-SlimeGesture ([guid]::NewGuid().ToString('N')) }
    }
    elseif ($step -eq 'ir_ao_outro') {
        $o=Get-SlimeOtherBody
        if (-not $o -or $perch.On) { return $true }
        if (Start-SlimeWalk ($o.x + $(if ($o.x -lt $q.x) { 50 } else { -50 }))) { return $false }
    }
    elseif ($step -eq 'ir_outra_tela') {
        $side = Get-SlimeSides | Sort-Object { [math]::Abs($q.x - $(if ($_ -lt 0) { $minX } else { $maxX })) } | Select-Object -First 1
        if (-not $side -or $perch.On) { return $true }
        if (Start-SlimeWalk $(if ($side -lt 0) { $minX + 70 } else { $maxX - 70 })) { return $false }
        if (Try-SlimeCross $side) { $q.dir = $side; if ($context.origin -ne 'convite') { Send-SlimeInvite $step } }
    }
    elseif ($step -eq 'ir_para_casa') {
        if ($perch.On) { return $true }
        if (Start-SlimeWalk ($maxX - 20)) { return $false }   # a casa fica no canto direito
        Set-State 'entrar'
        if ($context.origin -ne 'convite') { Send-SlimeInvite $step }
    }
    elseif ($step -eq 'usar_brinquedo') {
        $toy = $q.toy
        if (-not $toy -or $toy.active -or $perch.On) { return $true }
        $distance = $toy.x - $q.x; $side = [math]::Sign($distance)
        if ([math]::Abs($distance) -gt 150*$ou -and (Start-SlimeWalk ($toy.x - $side*120*$ou))) { return $false }
        # sobe acima da borda e desce dentro dele; a borda é a de Test-SlimeToyLanding
        $rim = 148*$ou
        Set-State 'hop'
        $q.hops = 1; $q.hopV = [math]::Sqrt(1.2*($rim + 24*$ou)); $q.dir = $(if ($side) { $side } else { 1 })
        $q.hopVx = [math]::Abs($distance)/($q.hopV/.6 + [math]::Sqrt(48*$ou/.6))
        $context.toyUntil = $now.AddSeconds(14)
    }
    else {
        $part = @{ ir_esquerda=.12; ir_centro=.5; ir_direita=.88 }[$step]
        if ($part) { [void](Start-SlimeWalk ($minX + $part*($maxX - $minX))) }
    }
    $true
}

# Uma vez por segundo: começa o próximo passo quando o anterior acabou.
function Step-SlimePlan([datetime]$now) {
    if ($context.toyUntil -and $now -gt $context.toyUntil) {
        # a prensa só solta quando alguém manda; se ele entrou sozinho, sai sozinho
        if ($q.st -eq 'toy' -and -not $q.toy.pressing) { Complete-SlimeToy }
        $context.toyUntil = $null
    }
    if (-not $context.plan.Count) { return }
    if ((Test-SlimeBusy) -or $q.fixed -or $now -gt $context.planUntil) { Stop-SlimePlan; return }
    if ($context.origin -eq 'study' -and (-not $q.quarto -or $q.quarto.CurrentStudy.Id -ne $context.studyId -or
        $q.quarto.StudyChoice -lt 0 -or $q.hunger -ge 50 -or $q.sleepy -ge 60 -or $q.ctx -in 'meet','video')) {
        Stop-SlimePlan
        return
    }
    if ($now -lt $context.wait -or $q.st -ne 'idle' -or $q.h -ge 2) { return }
    $step = $context.plan[0]
    Complete-SlimeDoing $now   # o corpo está parado: o que fazia acabou
    $before=@{ act=$step; at=$now; hunger=$q.hunger; sleepy=$q.sleepy; mood=$q.mood; x=$(if ($mind) { $mind.X.Clone() }) }
    if (Invoke-SlimeStep $step $now) {
        $context.doing=$before
        $context.plan = @($context.plan | Select-Object -Skip 1)
        Add-SlimeMemory $slimeDid[$step]
    }
}

# o que a mente faz sozinha entra na mesma conta, com o mesmo nome de passo
function Start-SlimeMindAct([string]$state, [datetime]$now) {
    $name=@($slimeSteps.Keys | Where-Object { $slimeSteps[$_] -eq $state })[0]
    if ($name) { Start-SlimeDoing $name $now }
}
# ato curto: oito segundos depois, parado, já dá para medir
function Finish-SlimeDoingIfOver([datetime]$now) {
    if ($context.doing -and -not $context.plan.Count -and $q.st -eq 'idle' -and ($now - $context.doing.at).TotalSeconds -ge 8) { Complete-SlimeDoing $now }
}

# ---- vontade própria, movida por necessidade: limitado ao corpo, ele precisa ir até as coisas
function Get-SlimeWill($facts) {
    if ($facts.hour -ge 23 -or $facts.hour -lt 7) { return 'casa' }
    if ($facts.sleepy -ge 60) { return 'casa' }
    # com fome vai comer; sem comida, volta logo para plantar
    if ($facts.sinceHome -ge 30 -or ($facts.hunger -ge 50 -and ($facts.stock -gt 0 -or $facts.sinceHome -ge 5))) { return 'casa' }
    if ($facts.sinceExplore -ge 8 -or ($facts.sinceExplore -ge 4 -and -not $facts.sees)) { return 'explorar' }
}

function Start-SlimeWill([datetime]$now) {
    if ($mind) { return }   # com mente, ir ou não é escolha dela (Decide)
    if ($forceMode -or $simMode -or (Test-SlimeBusy) -or $q.fixed -or $perch.On -or $q.st -ne 'idle' -or $context.plan.Count) { return }
    $stock = 0; if ($q.workshop) { foreach ($i in 0..13) { $stock += $q.workshop.Stock($i) } }
    $will = Get-SlimeWill @{ hour=$now.Hour; sleepy=$q.sleepy; hunger=$q.hunger; stock=$stock; sees=(Test-SlimeSees); sides=@(Get-SlimeSides).Count
        sinceHome=($now - $context.lastHome).TotalMinutes; sinceExplore=($now - $context.lastExplore).TotalMinutes }
    if ($will) { Set-SlimeWillPlan $will $now }
}

# A escolha vira passos do corpo; a regra acima só vale sem mente.
function Set-SlimeWillPlan([string]$will, [datetime]$now) {
    # ensaio, brinquedo, foco ou silêncio: a vontade fica para depois
    if ($forceMode -or $simMode -or (Test-SlimeBusy) -or $q.toy -or $q.fixed -or $perch.On) { return }
    if ($context.plan.Count -and $now -le $context.planUntil) { return }
    $context.origin='will'
    $context.studyId=0
    if ($will -eq 'casa' -and $q.quarto -and $q.quarto.RecallGain() -gt 0 -and $q.hunger -lt 50 -and $q.sleepy -lt 60) {
        $context.origin='study'
        $context.studyId=$q.quarto.CurrentStudy.Id
    }
    $proposal=$context.proposal
    $context.proposal=$null
    if ($proposal -and $now -le $proposal.until -and $will -ne 'casa' -and $rnd.Next(2) -eq 0) {
        $context.plan=@($proposal.steps)
        $context.origin='language'
        $context.planUntil=$proposal.until
        $context.wait=[datetime]::MinValue
        return
    }
    if ($will -eq 'casa') { $context.plan = @('ir_para_casa') }
    else {
        $context.lastExplore = $now
        $far = 'ir_esquerda'; if ($q.x -lt ($minX + $maxX)/2) { $far = 'ir_direita' }
        if (@(Get-SlimeSides).Count) { $far = 'ir_outra_tela' }
        if ($context.blur) { $far = @{ -1='ir_esquerda'; 1='ir_direita' }[[int]$context.blur] }   # para perto do que não distinguiu
        $context.plan = @($far)   # o que fazer lá, ele decide lá
    }
    $context.planUntil = $now.AddMinutes(2); $context.wait = [datetime]::MinValue
}

# Mandado esconder, ele vai andando para casa. Sem como andar, ou pedindo de novo, some na hora.
function Request-SlimeHide {
    if ($cv.Visibility -eq 'Collapsed') { $context.selfHome=$null; return }   # já estava em casa: agora fica
    Stop-SlimePlan
    if ($context.going -or $forceMode -or $simMode -or (Test-SlimeBusy) -or $q.fixed -or $perch.On -or $q.st -in 'blend','toy') { Hide-Slime; return }
    $context.going = $true; $context.goingUntil = [datetime]::Now.AddSeconds(15)
    $context.origin='control'
    $context.plan = @('ir_para_casa'); $context.planUntil = $context.goingUntil; $context.wait = [datetime]::MinValue
    if ($q.h -lt 2) { Set-State 'idle' }
}

# Ctrl+Alt+H: o primeiro decide a direção e o segundo vai junto. Cada um invertendo o seu, eles se desencontravam.
function Switch-SlimeBoth {
    $go=$cv.Visibility -ne 'Collapsed'
    Send-SlimeShared $(if ($go) { 'esconder' } else { 'aparecer' })
    if ($go) { Request-SlimeHide } else { Show-Slime }
}

# 0 a 100: sobe 1 a cada 6 minutos acordado, desce 2 por minuto dormindo.
# Um sono só: o da mente, que é quem o guarda.
function Get-SlimeSleepy($mind, [bool]$asleep) {
    if ($mind) { return 100.0 * $mind.S }
    Step-SlimeSleepy $q.sleepy $asleep 1
}
function Test-SlimeAsleep { ($homeView -and $homeView.what -eq 'dormir') -or $q.st -in 'sleep','cochilar' }

function Step-SlimeSleepy([double]$sleepy, [bool]$asleep, [double]$seconds) {
    $change = $seconds/360; if ($asleep) { $change = -$seconds/30 }
    [math]::Max(0.0, [math]::Min(100.0, $sleepy + $change))
}

# ---- ler a janela em uso, só para o modelo local: em memória, nunca gravado, nunca enviado para fora
function Limit-SlimeScreenText([string]$text) {
    $clean = $text -replace '[\w.+-]+@[\w-]+(\.[\w-]+)+', '[email]' -replace '\b(?=\S*\d)[A-Za-z0-9_\-]{24,}\b', '[código]' -replace '\d[\d .\-/]{5,}\d', '[número]' -replace '\s+', ' '
    $clean = $clean.Trim()
    $clean.Substring(0, [math]::Min(600, $clean.Length))
}

# Campo de visão, em pixels da tela: até 250 ele lê; daí até 700 as palavras vão sumindo; além, nada.
function Limit-SlimeSight($lines, [double]$eyeX, [double]$eyeY) {
    $seen=@(); $blurred=0; $blurX=0.0
    foreach ($line in $lines) {
        $text=Limit-SlimeScreenText $line.text; if (-not $text) { continue }
        $words=$text.Split(' '); $at=0; $out=@(); $near=[double]::MaxValue
        $dy=[math]::Max(0.0, [math]::Max($line.y - $eyeY, $eyeY - $line.y - $line.h))
        foreach ($word in $words) {
            $x=$line.x + $line.w*($at + $word.Length/2.0)/$text.Length
            $at+=$word.Length+1
            $d=[math]::Sqrt(($x-$eyeX)*($x-$eyeX) + $dy*$dy)
            $near=[math]::Min($near, $d)
            $lost=($d-250)/450
            # sorteio fixo por palavra: a mesma vista dá o mesmo texto
            if ($lost -le 0 -or ((($at*0.618034) % 1) -ge $lost)) { $out+=$word; continue }
            if ($lost -lt 1) { $blurred++; $blurX+=$x-$eyeX; $out+='▒' }
        }
        if ($out.Count) { $seen+=[pscustomobject]@{ near=$near; text=($out -join ' ') } }
    }
    $result=(@($seen | Sort-Object near | ForEach-Object { $_.text }) -join ' ')
    if ($blurred) { $result="(há algo que não distingo à $(if ($blurX -lt 0) { 'esquerda' } else { 'direita' })) $result" }
    $result.Substring(0, [math]::Min(600, $result.Length)).Trim()
}

# Olha de tempos em tempos e guarda só na memória o que está vendo agora.
function Update-SlimeSight([datetime]$now) {
    if (-not $q.lerTela -or $q.ctx -in 'meet','video' -or $cv.Visibility -eq 'Collapsed' -or -not (Test-SlimeSees)) {
        $context.sight=$null; $context.blur=0; return
    }
    if ($now -lt $context.lookAt) { return }
    $text=Get-SlimeScreenText
    if ($null -eq $text) { return }   # ainda lendo
    $context.sight=$text; $context.lookAt=$now.AddSeconds(4)
    $context.blur=0
    if ($text -match 'não distingo à (esquerda|direita)') { $context.blur=$(if ($Matches[1] -eq 'esquerda') { -1 } else { 1 }) }
}

# Programas e janelas que ele nunca lê. A pessoa acrescenta os dela em nunca-ler.txt, um por linha.
function Get-SlimeBlockedTerms([string]$file) {
    'banco','bank','banking','nubank','itaú','itau','bradesco','santander','sicredi','sicoob','caixa econômica','mercado pago','paypal',
    '1password','bitwarden','keepass','keepassxc','lastpass','senha','password',
    'inprivate','incognito','incógnito','anônima','privativa','private browsing',
    'whatsapp','telegram','signal','discord','outlook','gmail'
    if ([IO.File]::Exists($file)) { [IO.File]::ReadAllLines($file) | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_[0] -ne '#' } }
}

function Test-SlimeBlocked([string]$process, [string]$title, $terms) {
    foreach ($term in $terms) {
        if ("$process | $title" -match "(?<!\p{L})$([regex]::Escape($term))(?!\p{L})") { return $true }
    }
    $false
}

# Roda fora da linha da interface. $null: ainda lendo; texto (ou '') quando terminou ou foi abandonado.
$screenRead = @{ job=$null; async=$null; since=[datetime]::MinValue; gaveUp=$false }
function Receive-SlimeBackground([string]$script, $arguments, [datetime]$now) {
    $r = $screenRead
    if ($r.job) {
        if (-not $r.async.IsCompleted) {
            if ($r.gaveUp) { return '' }   # presa ainda: não empilha outra
            if (($now - $r.since).TotalMilliseconds -lt 1500) { return $null }
            $r.gaveUp = $true; [void]$r.job.BeginStop($null, $null)
            return ''
        }
        $text = ''; try { $text = $r.job.EndInvoke($r.async) -join '' } catch { }
        $fresh = -not $r.gaveUp -and ($now - $r.since).TotalSeconds -lt 10
        $r.job.Dispose(); $r.job = $null
        if ($fresh) { return $text }
    }
    $r.job = [PowerShell]::Create().AddScript($script)
    foreach ($value in $arguments) { [void]$r.job.AddArgument($value) }
    $r.since = $now; $r.gaveUp = $false; $r.async = $r.job.BeginInvoke()
    $null
}

# $title vem do Windows: o nome que a automação dá à janela nem sempre é o título.
function Read-SlimeWindowText([IntPtr]$handle, $terms, [string]$title) {
    Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
    $auto = [Windows.Automation.AutomationElement]
    $window = $auto::FromHandle($handle); if (-not $window) { return '' }
    $process = [Diagnostics.Process]::GetProcessById($window.Current.ProcessId).ProcessName
    if (Test-SlimeBlocked $process "$title | $($window.Current.Name)" $terms) { return '' }
    $pattern = $null
    $element = $auto::FocusedElement
    if ($element -and $element.Current.IsPassword) { return '' }
    if (-not $element -or $element.Current.ProcessId -ne $window.Current.ProcessId -or
        -not $element.TryGetCurrentPattern([Windows.Automation.TextPattern]::Pattern, [ref]$pattern)) {
        $text = [Windows.Automation.PropertyCondition]::new($auto::IsTextPatternAvailableProperty, $true)
        $element = $window.FindFirst([Windows.Automation.TreeScope]::Subtree, $text)
        if (-not $element -or $element.Current.IsPassword -or -not $element.TryGetCurrentPattern([Windows.Automation.TextPattern]::Pattern, [ref]$pattern)) { return '' }
    }
    $unit=[Windows.Automation.Text.TextUnit]::Line
    $start=[Windows.Automation.Text.TextPatternRangeEndpoint]::Start; $end=[Windows.Automation.Text.TextPatternRangeEndpoint]::End
    $count=0
    foreach ($visible in $pattern.GetVisibleRanges()) {
        $range=$visible.Clone(); $range.MoveEndpointByRange($end, $range, $start); $range.ExpandToEnclosingUnit($unit)
        while ($count -lt 80 -and $range.CompareEndpoints($start, $visible, $end) -lt 0) {
            $count++
            $box=@($range.GetBoundingRectangles())[0]
            if ($box) { @{ text=$range.GetText(300); x=$box.X; y=$box.Y; w=$box.Width; h=$box.Height } }
            if ($range.Move($unit, 1) -eq 0) { break }
        }
    }
}

# Só a janela da frente, e só se ela estiver na tela dele.
# As funções de leitura viajam para a outra linha junto com o pedido.
function Get-SlimeReadScript {
    $code = 'param($handle,$terms,$title,$eyeX,$eyeY)' + "`n"
    foreach ($name in 'Test-SlimeBlocked','Limit-SlimeScreenText','Limit-SlimeSight','Read-SlimeWindowText') {
        $code += (Get-Item "function:$name").ScriptBlock.Ast.Extent.Text + "`n"
    }
    $code + 'Limit-SlimeSight @(Read-SlimeWindowText $handle $terms $title) $eyeX $eyeY'
}

function Get-SlimeScreenText {
    try {
        $handle = [W]::GetForegroundWindow()
        if ([Windows.Forms.Screen]::FromHandle($handle).DeviceName -ne $q.monitorName) { return '' }
        $terms = @(Get-SlimeBlockedTerms (Join-Path $PSScriptRoot 'nunca-ler.txt'))
        $title = [Text.StringBuilder]::new(300); [void][W]::GetWindowText($handle, $title, 300)
        # escrevendo para ele, a janela da frente é a conversa: ele continua com o que via antes
        if ("$title" -like 'Conversa com o Slime*') { return [string]$context.sight }
        $eye=$win.PointToScreen([Windows.Point]::new($q.x, $gy0 - $q.h - 12*$S))
        Receive-SlimeBackground (Get-SlimeReadScript) @($handle, $terms, "$title", $eye.X, $eye.Y) ([datetime]::Now)
    } catch { '' }
}

# Seus pedidos de brincadeira são sugestões: cansado ou com fome ele recusa mais, e insistir pesa a favor.
$asked = @{ kind=''; at=[datetime]::MinValue }
function Get-SlimeWillingness([bool]$insisting, [string]$step='') {
    $p = 1.0 - [math]::Max(0, $q.sleepy - 40)/80.0 - [math]::Max(0, $q.hunger - 60)/80.0
    # o que ele já sentiu indo lá pesa na resposta
    $slot=@{ ir_para_casa=36; ir_outra_tela=37 }[$step]
    if ($slot -and $mind) { $p += $mind.EffectAdjustment($slot) }
    if ($q.mood -lt 30) { $p -= .3 }
    if ($q.quarto -and $q.quarto.CurrentStudy -and $q.quarto.StudyChoice -ge 0) {
        if ($q.quarto.CurrentStudy.State -eq 'Em execução') { return 0.0 }
        $p-=.65
    }
    if ($insisting) { $p += .35 }
    [math]::Max(.1, [math]::Min(1.0, $p))
}
function Invoke-SlimeSuggestion([string]$kind, [scriptblock]$do, [switch]$control) {
    if ($control -or $forceMode -or $simMode) { & $do; return }
    if ((Test-SlimeBusy) -or $q.ctx -in 'meet','video' -or $q.st -eq 'focus') { return }
    $now = [datetime]::Now
    $insisting = $asked.kind -eq $kind -and ($now - $asked.at).TotalSeconds -lt 30
    $asked.kind = $kind; $asked.at = $now
    if ($rnd.NextDouble() -lt (Get-SlimeWillingness $insisting)) { & $do; return }
    # recusa que se lê no corpo: boceja de sono, ou desvia o olhar
    if ($q.st -in 'idle','hop','wave','stretch','look','kiss','dance') { Set-State $(if ($q.sleepy -ge 60) { 'yawn' } else { 'look' }) }
    Emo '…' '#C9C3D6' 90
}

# Chegou na porta: entra por conta própria e sabe quando sai.
function Enter-SlimeHome([datetime]$now) {
    if ($context.going) { Hide-Slime; return }   # foi a pedido: fica até ser chamado
    Hide-Slime -self
    $until = $now.AddMinutes($rnd.Next(12, 20))
    if ($now.Hour -ge 23) { $until = $now.Date.AddDays(1).AddHours(7) } elseif ($now.Hour -lt 7) { $until = $now.Date.AddHours(7) }
    $context.selfHome = $until
}

# Chamada uma vez por segundo: só pensa quando há um motivo ou de tempos em tempos.
# uma arrumação das lembranças por sono
function Request-SlimeTidy {
    $asleep=[bool](Test-SlimeAsleep)
    if ($asleep -and -not $context.tidied -and $brain.channel) { Send-Brain @{ tipo='arrumar' } }
    $context.tidied=$asleep
}
function Update-SlimeContext {
    $now = [datetime]::Now
    Request-SlimeTidy
    Step-SlimePlan $now
    Receive-SlimeGift
    if ($context.going -and $now -gt $context.goingUntil) { Hide-Slime }
    if ($cv.Visibility -eq 'Collapsed' -and $context.selfHome -and $now -ge $context.selfHome -and $q.sleepy -le 30) {
        Show-Slime; $q.x = $maxX - 20; $context.lastHome = $now   # sai pela mesma porta
    }
    if ($cv.Visibility -eq 'Collapsed') {
        if (-not $context.hiddenAt) { $context.hiddenAt = $now; Stop-SlimePlan }
        Watch-SlimeHomeOther $now
        Update-SlimeHomeThought $now
        return
    }
    Watch-SlimeOther $now
    Update-SlimeGround $now
    Finish-SlimeDoingIfOver $now
    if ($context.hiddenAt) {
        $minutes = ($now - $context.hiddenAt).TotalMinutes; $context.hiddenAt = $null
        # escondido, ele não via a pessoa: esse tempo não é ausência dela
        $context.input = $q.lastInput; $context.lastActive = $now
        if ($minutes -ge 5 -or -not $context.since) { $context.since = $now }
        if ($minutes -ge 2) {
            $did = ''
            if (Get-Command Get-SlimeHomeReport -ErrorAction SilentlyContinue) {
                try { $did = @(Get-SlimeHomeReport) -join '; ' } catch { Log-Err 'Get-SlimeHomeReport' $_ }
            }
            $context.home = @{ minutes=$minutes; at=$now; did=$did.Substring(0, [math]::Min(300, $did.Length)) }
        }
    }
    if ($context.home -and ($now - $context.home.at).TotalMinutes -gt 5) { $context.home = $null }
    # a última ação do plano: parado e à vista há um instante, já dá para sentir o que ela fez
    if ($context.doing -and $q.st -eq 'idle' -and ($now - $context.doing.at).TotalSeconds -ge 3) { Complete-SlimeDoing $now }
    Start-SlimeWill $now
    if (Get-Command Request-SlimeInvention -ErrorAction SilentlyContinue) { Request-SlimeInvention $now }
    Update-SlimeSight $now
    if ($context.input -ne $q.lastInput) {
        if ($context.lastActive) {
            $gap = ($now - $context.lastActive).TotalMinutes
            if ($gap -ge 5) { $context.since = $now }
            if ($gap -ge 10 -and $q.observeTyping) { $context.away = $gap }
        }
        if (-not $context.since) { $context.since = $now }
        $context.input = $q.lastInput; $context.lastActive = $now
    }
    if (-not $context.lastActive -or ($now - $context.lastActive).TotalMinutes -ge 5) { return }
    if ((Test-SlimeBusy) -or $context.plan.Count -or -not $brain.channel -or $q.fr -le $q.sayUntil) { return }
    $sees = Test-SlimeSees
    $work = 0; if ($sees) { $work = ($now - $context.since).TotalMinutes }
    $remark = Get-SlimeRemark @{ home=$(if ($context.home) { $context.home.minutes }); away=$context.away; work=$work; sees=$sees } $context.said $now
    # Uma oportunidade sem assunto termina localmente.
    if (-not $remark -and $now -lt $context.next) { return }
    if ($q.ctx -in 'meet','video' -or $q.st -in 'focus','type' -or $q.keySeen -or $q.thinking -or
        $q.actionWindow -or ($mind -and -not $mind.MaySpeak())) {
        $context.silence='bloqueado'
        return
    }
    $screen = ''
    if ($sees -and $q.lerTela -and $q.ctx -notin 'meet','video') {
        if ($null -eq $context.sight) { return }   # ainda lendo: pensa na próxima passada
        $screen = $context.sight
        if ($screen -and $screen -ceq $context.lastScreenTopic) { $screen='' }
    }
    if (-not $remark -and -not $screen) {
        $context.silence='sem assunto novo'
        $context.next=$now.AddMinutes(5)
        return
    }
    if ($screen) {
        $context.lastScreenTopic=$screen
        Emo '◉' '#9FF4FF' 90
    }
    $context.silence=''
    # nada daqui sai do computador, e mesmo assim: sem títulos de janela, arquivos, notas ou lembretes
    $state = @{
        fato=$(if ($remark) { $remark.fact } else { 'mudou o que vejo escrito' })
        luz=$(if ($now.Hour -lt 6 -or $now.Hour -ge 19) { 'escuro' } elseif ($now.Hour -ge 17) { 'escurecendo' } else { 'claro' })
        humor_de_0_a_100=[int]$q.mood; fome_de_0_a_100=[int]$q.hunger; minutos_sem_pausa=[int]$work
        posicao=(Get-SlimePlace $q.x $minX $maxX); outras_telas=@(Get-SlimeSides).Count -gt 0
        brinquedo_aberto=$(if ($q.toy) { [string]$slimeToyNames[$q.toy.kind] } else { '' })
        na_tela=$screen
        outro=(Get-SlimeOtherText)
        corpo=(Get-SlimeSelf); vestindo=@(Get-SlimeWorn)
        personalidade=@(if ($mind) { $mind.Traits() })
        memoria=@(Get-SlimeMemory @($context.memory | Select-Object -Last 8) $now) }
    if ($remark) {
        if ($remark.key -eq 'casa' -and $context.home.did) { $state.em_casa = $context.home.did }
        $context.said[$remark.key] = $now; $context.away = 0; $context.home = $null
    }
    $context.next = $now.AddMinutes($rnd.Next(5, 12)); $context.asked = $now
    Send-Brain @{ tipo='espontaneo'; estado=$state; falas=@($context.memory | Where-Object { $_.line } | ForEach-Object { $_.line }) }
}

# ---- o que ele é agora, e o que pode mudar em si
$slimeHats=[ordered]@{ chapeu_nenhum='nada'; chapeu_sono='touca de dormir'; chapeu_natal='gorro de Natal'; chapeu_abobora='abóbora'; chapeu_festa='chapéu de festa'; chapeu_palha='chapéu de palha'; chapeu_inverno='touca de inverno'; chapeu_flores='flores'; chapeu_folha='folha' }
$slimeTrims=[ordered]@{ enfeite_nenhum='nenhum'; enfeite_laco='laço'; enfeite_coroa='coroa' }
$slimeColors=[ordered]@{ cor_verde='verde'; cor_azul='azul'; cor_roxo='roxo'; cor_rosa='rosa'; cor_amarelo='amarelo'; cor_laranja='laranja'; cor_turquesa='turquesa'; cor_vermelho='vermelho'; cor_grafite='grafite'; cor_neve='neve' }
function Get-SlimeWorn {
    $hat=$(if ($blob) { $blob.cap } else { [math]::Max(0,$q.hatChoice) })
    @($slimeHats.Keys)[$hat]; @($slimeTrims.Keys)[[int]$q.accessory]; @($slimeColors.Keys)[[int]$q.hue]
}
# O que a mente sente além de fome e sono: a partir de quanto se nota, e como ele diria. Nunca o que fazer a respeito.
$slimeNeeds=@(@{ i=1; from=.4; text='estou cansado' }, @{ i=3; from=.6; text='estou entediado' }, @{ i=4; from=.6; text='estou curioso' }
              @{ i=5; from=.5; text='me sinto só' }, @{ i=6; from=.2; text='estou com receio' })
# As duas que mais passam do comum: tédio e curiosidade sobem em um minuto e, sozinhos, esconderiam as outras.
function Get-SlimeNeeds {
    if (-not $mind -or -not $mind.X) { return }
    $slimeNeeds | Where-Object { $mind.X[$_.i] -ge $_.from } | Sort-Object { $mind.X[$_.i]/$_.from } -Descending | Select-Object -First 2 | ForEach-Object { $_.text }
}
function Get-SlimeSelf {
    $worn=@(Get-SlimeWorn)
    $parts=@("na cabeça: $($slimeHats[$worn[0]])", "enfeite: $($slimeTrims[$worn[1]])", "cor: $($slimeColors[$worn[2]])")
    $now=@{ idle='parado'; hop='pulando'; fall='caindo'; drag='sendo carregado'; sleep='dormindo'; cochilar='cochilando' }[[string]$q.st]
    if ($now) { $parts+="agora: $now" }
    $act=$(if ($context.doing) { $context.doing.act } elseif ($context.plan.Count) { $context.plan[0] })
    if ($act -and $slimeDid[$act]) { $parts+="o que fiz por último: $($slimeDid[$act])" }
    if ($q.hunger -ge 50) { $parts+='com fome' }
    if ($q.pain -gt .15) { $parts+='meu corpo dói' }
    if ($q.sleepy -ge 60) { $parts+='com sono' }
    $parts+=@(Get-SlimeNeeds)
    if ($null -ne $minX -and $maxX -gt $minX) { $g=Get-SlimeGround (Get-SlimePlace $q.x $minX $maxX); if ($g) { $parts+=$g } }
    # o clima da máquina é sentido no corpo
    if ($life -and $life.Heat -gt .6) { $parts+='meu corpo está quente' }
    if ($climate -and $climate.Battery -lt .3) { $parts+='estou sem força' }
    $parts -join '; '
}
# Cada trecho da tela se sente de um jeito, sorteado por vida. Vazio: nada de especial.
$slimeGrounds=@{ 'aqui o chão é morno'=@{sleepy=2}; 'aqui o chão é fresco'=@{sleepy=-2}; 'aqui é gostoso de ficar'=@{mood=1}
                 'aqui o chão formiga'=@{bored=-.03}; 'aqui o corpo pesa'=@{mood=-1} }
function Get-SlimeGround([string]$zone) {
    if (-not $mind -or $null -eq $mind.Seed) { return '' }
    $r=[Random]::new([int](([long]$mind.Seed*131 + @('esquerda','centro','direita').IndexOf($zone)) % 1000003)); [void]$r.Next()
    $names=@('') + @($slimeGrounds.Keys | Sort-Object) + ''
    $names[$r.Next($names.Count)]
}
# uma vez por minuto, o lugar age no corpo
function Update-SlimeGround([datetime]$now) {
    if ($now -lt $context.groundAt) { return }
    $context.groundAt=$now.AddMinutes(1)
    $g=Get-SlimeGround (Get-SlimePlace $q.x $minX $maxX); if (-not $g) { return }
    $e=$slimeGrounds[$g]
    if ($e.sleepy) { Add-SlimeSleepy $e.sleepy }
    if ($e.mood) { Mood $e.mood }
    if ($e.bored) { $mind.X[3]=[math]::Max(0,[math]::Min(1,$mind.X[3]+$e.bored)) }
}
function Set-SlimeLook([string]$id) {
    if ($slimeHats.Contains($id)) { $q.hatChoice=@($slimeHats.Keys).IndexOf($id) }
    elseif ($slimeTrims.Contains($id)) { $q.accessory=@($slimeTrims.Keys).IndexOf($id) }
    else { $q.baseHue=@($slimeColors.Keys).IndexOf($id); $q.hue=$q.baseHue; $q.hueUntil=0 }
    Save-State
}
foreach ($id in @($slimeHats.Keys)+@($slimeTrims.Keys)+@($slimeColors.Keys)) { $slimeDid[$id]='mudei minha aparência' }

# O modelo sugere; o que ele aprendeu a evitar ou já o machucou, quase nunca faz. Às vezes tenta, para poder desaprender.
function Select-SlimeSteps($passos) {
    foreach ($step in $passos) {
        if (-not $step) { continue }
        $name = $slimeSteps[[string]$step]; $liked = $true
        if ($mind -and $name) { for ($i=0; $i -lt $mind.Choices.Count; $i++) { if ($mind.Choices[$i] -and $mind.Choices[$i].Name -eq $name) { $v = $mind.Value($i); $liked = $v -gt -.25 -or $rnd.NextDouble() -lt [math]::Max(.1, 1 + $v); break } } }
        $hurt=0.0; if ($liked -and $slimePain -and $name -and $slimePain.Aversion.TryGetValue($name,[ref]$hurt) -and $hurt -gt 0) { $liked=$rnd.NextDouble() -lt [math]::Max(.1,1-$hurt) }
        if ($liked) { [string]$step }
    }
}

# O que o modelo decidiu: dizer, fazer, os dois ou nada.
function Receive-SlimeImpulse($m) {
    if (-not $context.asked -or ([datetime]::Now - $context.asked).TotalMinutes -gt 2) { return }
    $context.asked = $null
    $house=@($m.passos | Where-Object { $_ -like 'casa:*' })
    if ($house.Count) { Receive-SlimeHomeChoice $house[0] ([string]$m.vontade); return }
    if ((Test-SlimeBusy) -or $q.ctx -in 'meet','video' -or $q.st -in 'focus','type' -or $q.keySeen) { return }
    if ($m.vontade -or @($m.passos).Count) { Add-SlimeLog "decidiu: $($m.vontade) [$(@($m.passos) -join ', ')]" }
    if ($m.fala -and (-not $mind -or $mind.MaySpeak()) -and (Test-SlimeSpelling ([string]$m.fala))) {
        $before = $q.speechDelivery
        Say ([string]$m.fala) 320 0 -generated
        if ($q.speechDelivery -ne $before) { Add-SlimeMemory "disse `"$($m.fala)`"" ([string]$m.fala); Send-SlimeSaid ([string]$m.fala) }
    }
    $steps=@(Select-SlimeSteps $m.passos | Where-Object { $slimeDid.ContainsKey($_) } | Select-Object -First 4)
    if (-not $steps.Count -or $context.going) { return }
    $until=[datetime]::Now.AddMinutes(2)
    if ($context.plan.Count) {
        $context.proposal=@{steps=$steps;until=$until}
        return
    }
    $context.origin='language'
    $context.plan=$steps
    $context.planUntil=$until; $context.wait=[datetime]::MinValue
}
