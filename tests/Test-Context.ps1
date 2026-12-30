$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path "$root/slime-context.ps1")) { $root=$PSScriptRoot }
. "$root/slime-context.ps1"
function Send-SlimeSaid($line) {}; function Watch-SlimeOther($now) {}; function Get-SlimeOtherText { '' }
function Receive-SlimeGift {}
$slimeLogFile=Join-Path ([IO.Path]::GetTempPath()) "decisoes-ctx-$PID.txt"
. ([scriptblock]::Create((Select-String -Path "$root/slime-mind.ps1" -Pattern '^function Test-SlimeSpeakable').Line))
function Check($name,$ok) { if (-not $ok) { throw $name }; "  ok   $name" }

$now=[datetime]'2026-12-28T15:00:00'
$quiet=@{ away=0; work=10; sees=$true }
Check 'frase pronta à toa não sai; aviso e texto do modelo saem' (-not (Test-SlimeSpeakable 0 $false) -and
    (Test-SlimeSpeakable 1 $false) -and (Test-SlimeSpeakable 0 $true))
Check 'sem situação, fica calado' (-not (Get-SlimeRemark $quiet @{} $now))
Check 'comenta a volta de uma ausência' ((Get-SlimeRemark @{away=25;work=0;sees=$true} @{} $now).fact -match '25 minutos')
Check 'sugere pausa depois de 90 minutos' ((Get-SlimeRemark @{away=0;work=95;sees=$true} @{} $now).key -eq 'pausa')
Check 'não repete antes do intervalo' (-not (Get-SlimeRemark @{away=0;work=95;sees=$true} @{pausa=$now.AddMinutes(-30)} $now))
Check 'intervalo mínimo entre quaisquer comentários' (-not (Get-SlimeRemark @{away=25;work=0;sees=$true} @{colheita=$now.AddMinutes(-5)} $now))
Check 'madrugada: avisa uma vez' ((Get-SlimeRemark $quiet @{} ([datetime]'2026-12-28T23:30:00')).key -eq 'noite' -and
    -not (Get-SlimeRemark $quiet @{noite=[datetime]'2026-12-28T23:30:00'} ([datetime]'2026-12-29T01:00:00')))
Check 'do que não vê, não fala' (-not (Get-SlimeRemark @{away=25;work=95;sees=$false} @{} ([datetime]'2026-12-28T23:30:00')))
Check 'da tela não enxerga a horta' (-not (Get-SlimeRemark @{away=0;work=10;ripe=$true;sees=$true} @{} $now))

function New-Screen([string]$name,[int]$x,[int]$y,[int]$w,[int]$h) { [pscustomobject]@{DeviceName=$name;Bounds=[pscustomobject]@{X=$x;Y=$y;Width=$w;Height=$h}} }
$screens=@((New-Screen 'A' 0 0 1536 960),(New-Screen 'B' -1536 49 1536 864),(New-Screen 'C' 0 2000 800 600))
Check 'acha a tela da esquerda' ((Get-SlimeNeighbor $screens 'A' -1).DeviceName -eq 'B')
Check 'acha a tela da direita' ((Get-SlimeNeighbor $screens 'B' 1).DeviceName -eq 'A')
Check 'sem vizinha, continua parede' (-not (Get-SlimeNeighbor $screens 'A' 1) -and -not (Get-SlimeNeighbor $screens 'B' -1))

Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.Xaml
Add-Type -Path "$root/slime-life.cs","$root/slime-core.cs" -ReferencedAssemblies PresentationFramework,PresentationCore,WindowsBase,System.Xaml
$life=[Life]::new(1); $blob=[Blob]::new()
$life.Advance(.2); $life.Show($blob); $rest=$blob.think
$life.Thinking=$true; $life.Advance(.2); $life.Advance(.2); $life.Show($blob)
Check 'núcleo brilha enquanto pensa' ($rest -eq 0 -and $blob.think -gt .5)
. "$root/slime-home.ps1"
function Get-Plan($hour=15,$minute=0,$hunger=0,$stock=0,$due=$false,$next=0) {
    Get-SlimeHomePlan @{ hour=$hour; minute=$minute; hunger=$hunger; stock=$stock; due=$due; next=$next }
}
Check 'em casa: sem escolha ele só descansa, a qualquer hora' ((Get-Plan -hour 2 -hunger 90 -stock 3).what -eq 'descansar')
Check 'em casa: fome não escolhe por ele; sem comida, comer não existe' ((Get-SlimeHomeWeights @{} @{ hunger=90; stock=1 }).comer -eq 1 -and (Get-SlimeHomeWeights @{} @{ hunger=90 }).comer -eq 0)
Check 'em casa: vai ao canteiro da vez' ((Get-SlimeHomePlan @{ due=$true; next=2; free='horta' }).spot -eq 'canteiro2' -and (Get-SlimeHomePlan @{ due=$true; next=3; free='bancada' }).what -eq 'trabalhar')
$hidden=@{ quiet=$true; manualQuiet=$false; contextQuiet=$false; pomo=''; dormindo=$false }
Check 'escondido, a horta continua' (Test-SlimeHomeWorking $hidden 15)
Check 'silêncio, foco e madrugada param a casa' (-not (Test-SlimeHomeWorking @{manualQuiet=$true} 15) -and
    -not (Test-SlimeHomeWorking $hidden 2))

# ---- sequência composta pelo modelo, passo a passo
Check 'sabe em que parte da tela está' ((Get-SlimePlace 100 40 1500) -eq 'esquerda' -and (Get-SlimePlace 760 40 1500) -eq 'centro' -and (Get-SlimePlace 1400 40 1500) -eq 'direita')
Check 'volta de casa é assunto mesmo logo após outro comentário' ((Get-SlimeRemark @{home=50;away=0;work=0;sees=$true} @{pausa=$now.AddMinutes(-3)} $now).fact -match 'atravessei a porta de volta depois de 50 minutos')
Check 'memória conta há quanto tempo foi' (((Get-SlimeMemory @(@{at=$now.AddMinutes(-7);text='dançou'}) $now) -join '') -eq 'há 7 min: dançou')

$script:states=[Collections.ArrayList]::new(); $script:sent=$null; $script:spoken=$null; $script:crossed=0; $script:released=$false
function Set-State($s) { $q.st=$s; $q.hops=2; $q.hopV=9; $q.hopVx=2; [void]$states.Add($s) }
function Say($text,$frames,$priority,[switch]$generated) { $script:spoken=$text; $q.speechDelivery=[string][guid]::NewGuid() }
function Send-Brain($m) { $script:sent=$m }
function Save-State {}
function Log-Err($where,$e) { throw "$where $e" }
function Try-SlimeCross([int]$side) { $script:crossed=$side; $q.st='hop'; $true }
function Get-SlimeSides { -1 }
function Send-SlimeInvite($step) {}
function Get-SlimeScreenText { 'planilha de vendas' }
function Test-SlimeSees { $script:sees }
function Emo($text,$color,$frames) { $script:emo=$text }
$script:sees=$true
function Complete-SlimeToy { $script:released=$true }
function Get-SlimeHomeReport { 'colheu 2 frutas', 'dormiu' }
$rnd=[Random]::new(1); $mind=$null; $brain=@{channel=1}; $cv=@{Visibility='Visible'}; $perch=@{On=$false}
$minX=40.0; $maxX=1500.0; $sw=1540.0; $ou=1.0
function Reset-Body {
    $context.sight=$null; $context.lookAt=[datetime]::MinValue; $context.blur=0
    $script:q=@{ st='idle'; h=0; x=1400.0; dir=1; quiet=$false; dormindo=$false; drag=$false; fixed=$false; toy=$null; ctx='code'
        lastInput=1; fr=1000; sayUntil=0; mood=60; hunger=10; observeTyping=$true; workshop=$null; speechDelivery='' }
    $context.memory=@(); $context.said=@{}; $states.Clear()
}
function Send-Impulse($steps,$text='') { $context.asked=[datetime]::Now; Receive-SlimeImpulse ([pscustomobject]@{fala=$text;passos=$steps}) }
function Step-Now { $context.wait=[datetime]::MinValue; Step-SlimePlan ([datetime]::Now) }

Reset-Body; Send-Impulse @('ir_esquerda','pular','olhar') 'Que tela.'
Check 'fala do modelo sai e fica na memória' ($spoken -eq 'Que tela.' -and $context.memory[0].line -eq 'Que tela.')
Step-Now
$air=2*$q.hopV/.6+1
Check 'anda até o lugar certo, em vários pulos' ($q.st -eq 'hop' -and $q.dir -eq -1 -and [math]::Abs($q.x - $q.hops*$air*$q.hopVx - 215.2) -lt 1 -and $q.hopVx -le 5)
Step-Now
Check 'espera terminar um passo antes do próximo' ($states.Count -eq 1)
$q.x=215; $q.st='idle'; Step-Now; $q.st='idle'; Step-Now
Check 'faz os passos na ordem' (($states -join ',') -eq 'hop,boing,look' -and -not $context.plan.Count)
Check 'lembra do que fez' ((Get-SlimeMemory $context.memory ([datetime]::Now))[1] -match 'foi para a esquerda')

foreach ($stop in 'quiet','drag','dormindo','fixed') {
    Reset-Body; Send-Impulse @('pular','olhar'); $q[$stop]=$true; Step-Now; $q[$stop]=$false; Step-Now
    Check "para tudo: $stop" (-not $states.Count -and -not $context.plan.Count)
}
Reset-Body; Send-Impulse @('pular'); $cv.Visibility='Collapsed'; Update-SlimeContext
Check 'para tudo ao ser escondido' (-not $states.Count -and -not $context.plan.Count)
$context.hiddenAt=[datetime]::Now.AddMinutes(-50); $cv.Visibility='Visible'; $sent=$null; Update-SlimeContext
Check 'ao voltar para a tela, pensa no que fez em casa' ($sent.estado.fato -match 'atravessei a porta' -and $sent.estado.em_casa -eq 'colheu 2 frutas; dormiu')
Check 'só vão ao modelo os campos previstos' (-not (@($sent.estado.Keys) | Where-Object { $_ -notin 'fato','outro','luz','humor_de_0_a_100','fome_de_0_a_100','minutos_sem_pausa','atividade_da_pessoa','posicao','outras_telas','brinquedo_aberto','memoria','em_casa','personalidade','na_tela','corpo','vestindo' }))
Check 'não sabe o relógio nem o que a pessoa faz; vê a claridade' ($sent.estado.luz -in 'claro','escurecendo','escuro' -and -not $sent.estado.atividade_da_pessoa)
Reset-Body; $sees=$false; $context.next=[datetime]::Now.AddMinutes(-1); $sent=$null; Update-SlimeContext
Check 'sem assunto, não chama o modelo' (-not $sent -and $context.silence -eq 'sem assunto novo')
Reset-Body; $context.asked=$null; Receive-SlimeImpulse ([pscustomobject]@{fala='x';passos=@('pular')})
Check 'resposta que ninguém pediu é ignorada' (-not $context.plan.Count)
Reset-Body; Send-Impulse @('voar','rm -rf','pular'); Step-Now
Check 'passo desconhecido é descartado' (($states -join ',') -eq 'boing')
Reset-Body; $spoken=$null; Send-Impulse @() 'Ateitei a fruta comeida.'
Check 'palavra inventada vira silêncio' (-not $spoken -and -not $context.memory.Count -and (Test-SlimeSpelling 'O Slime está com fome.'))
Reset-Body; $q.x=110; Send-Impulse @('ir_outra_tela'); Step-Now
Check 'atravessa pela borda vizinha' ($crossed -eq -1)
Reset-Body; $q.toy=@{x=640.0;kind='press';active=$false}; Send-Impulse @('usar_brinquedo'); Step-Now
Check 'primeiro chega perto do brinquedo' ($q.st -eq 'hop' -and $context.plan.Count -eq 1)
$q.x=760; $q.st='idle'; Step-Now
Check 'depois pula alto o bastante para entrar nele' ($q.hops -eq 1 -and $q.hopV*$q.hopV/1.2 -gt 57 -and -not $context.plan.Count)
$q.st='toy'; $q.toy.active=$true; $context.toyUntil=[datetime]::Now.AddSeconds(-1); Step-SlimePlan ([datetime]::Now)
Check 'sai sozinho do brinquedo' $released

# ---- vontade própria: ir para casa, voltar e explorar
function Get-Will($hour=15,$hunger=0,$stock=0,$home_=0,$explore=0,$sees=$true,$sides=1) {
    Get-SlimeWill @{ hour=$hour; hunger=$hunger; stock=$stock; sinceHome=$home_; sinceExplore=$explore; sees=$sees; sides=$sides }
}
Check 'sem necessidade, fica' (-not (Get-Will))
Check 'a horta chama' ((Get-Will -home_ 35) -eq 'casa')
Check 'fome com comida guardada leva para casa' ((Get-Will -hunger 60 -stock 1) -eq 'casa' -and -not (Get-Will -hunger 60))
Check 'à noite vai dormir em casa' ((Get-Will -hour 23) -eq 'casa')
Check 'curioso quando não vê ninguém; entediado mesmo vendo' ((Get-Will -explore 5 -sees $false) -eq 'explorar' -and -not (Get-Will -explore 5) -and (Get-Will -explore 9) -eq 'explorar')

$script:shown=0; $script:hidSelf=0
function Hide-Slime([switch]$self) { $script:cv.Visibility='Collapsed'; if ($self) { $script:hidSelf++ } }
function Show-Slime { $script:cv.Visibility='Visible'; $context.selfHome=$null; $script:shown++ }
$forceMode=''; $simMode=''
Reset-Body; $cv.Visibility='Visible'; $q.x=300; $q.pomo=''; $context.hiddenAt=$null; $context.lastHome=[datetime]::Now.AddMinutes(-40)
Start-SlimeWill ([datetime]::Now)
Check 'decide ir e anda até a porta' ($context.plan[0] -eq 'ir_para_casa')
Step-Now
Check 'primeiro caminha' ($q.st -eq 'hop' -and $q.dir -eq 1 -and $hidSelf -eq 0)
$q.x=$maxX-40; $q.st='idle'; Step-Now
Check 'chega e entra' ($q.st -eq 'entrar')
Enter-SlimeHome ([datetime]::Now)
Check 'entrou por conta própria, com hora de voltar' ($hidSelf -eq 1 -and $context.selfHome -gt [datetime]::Now.AddMinutes(9))
Update-SlimeContext
Check 'enquanto não dá a hora, fica em casa' ($shown -eq 0)
$context.selfHome=[datetime]::Now.AddSeconds(-1); Update-SlimeContext
Check 'volta sozinho' ($shown -eq 1 -and $q.x -gt $maxX-100)
$cv.Visibility='Collapsed'; $context.selfHome=$null; Update-SlimeContext
Check 'escondido pela pessoa, não volta' ($shown -eq 1)
$cv.Visibility='Visible'; $context.hiddenAt=$null
Reset-Body; $q.pomo=''; $q.quiet=$true; $context.lastHome=[datetime]::Now.AddMinutes(-40); Start-SlimeWill ([datetime]::Now)
Check 'em silêncio não vai a lugar nenhum' (-not $context.plan.Count)

# ---- esconder vira ir para casa; fome e sono; ler a tela
$script:hid=0
function Hide-Slime([switch]$self) { $script:cv.Visibility='Collapsed'; $context.going=$null; $script:hid++ }
Reset-Body; $cv.Visibility='Visible'; $q.pomo=''; $q.x=300; $hid=0; $context.selfHome=$null; Request-SlimeHide
Check 'mandado esconder, caminha até a casa' ($hid -eq 0 -and $context.plan[0] -eq 'ir_para_casa')
Enter-SlimeHome ([datetime]::Now)
Check 'entra e fica até ser chamado' ($hid -eq 1 -and -not $context.selfHome)
$cv.Visibility='Visible'; Reset-Body; $q.pomo=''; $hid=0; Request-SlimeHide; Request-SlimeHide
Check 'pedir de novo some na hora' ($hid -eq 1)
$cv.Visibility='Visible'; Reset-Body; $q.pomo=''; $hid=0; Request-SlimeHide; $context.goingUntil=[datetime]::Now.AddSeconds(-1); Update-SlimeContext
Check 'se não der para chegar, some assim mesmo' ($hid -eq 1)
$cv.Visibility='Visible'; $context.hiddenAt=$null
$q.sleepy=10
Check 'um sono só: o do corpo é o da mente' ((Get-SlimeSleepy @{ S=0.7 } $false) -eq 70 -and (Get-SlimeSleepy $null $false) -gt 10)
$homeView=@{ what='dormir' }; Check 'dormindo em casa conta como sono' (Test-SlimeAsleep); $homeView=@{ what='plantar' }; $q.st='idle'; Check 'trabalhando em casa não' (-not (Test-SlimeAsleep)); $homeView=$null
Reset-Body; $q.pomo=''; $context.plan=@(); $mind=@{ S=0.1 }; $context.lastHome=[datetime]::Now.AddHours(-2); Start-SlimeWill ([datetime]::Now)
Check 'com mente, nenhuma regra manda para casa' (-not $context.plan.Count)
Set-SlimeWillPlan 'casa' ([datetime]::Now)
Check 'a escolha da mente vira o caminho de casa' ($context.plan[0] -eq 'ir_para_casa')
$context.asked=[datetime]::Now
Receive-SlimeImpulse ([pscustomobject]@{passos=@('pular')})
Check 'resposta atrasada preserva o plano' ($context.plan[0] -eq 'ir_para_casa' -and $context.proposal.steps[0] -eq 'pular')
Request-SlimeHide
Check 'controle explícito vence e cancela a proposta' ($context.origin -eq 'control' -and -not $context.proposal)
$context.going=$null
Stop-SlimePlan
$context.plan=@(); $mind=$null
# o que o modelo sugere passa pelo que ele aprendeu
$mind=[pscustomobject]@{ Choices=@([pscustomobject]@{Name='wave'},[pscustomobject]@{Name='boing'}) }
$mind | Add-Member ScriptMethod Value { param($i) @(-.6,.2)[$i] }
$realRnd=$rnd
$rnd=[pscustomobject]@{}; $rnd | Add-Member ScriptMethod NextDouble { .9 }
Check 'gesto que ele aprendeu a evitar é quase sempre descartado' ((@(Select-SlimeSteps @('acenar','pular','ir_centro')) -join ',') -eq 'pular,ir_centro')
$rnd=[pscustomobject]@{}; $rnd | Add-Member ScriptMethod NextDouble { .05 }
Check 'mas às vezes ele tenta de novo' (@(Select-SlimeSteps @('acenar')).Count -eq 1)
$rnd=$realRnd
$mind=$null

# seus pedidos são sugestões
$script:state=''; function Set-State($s) { $script:state=$s }
$q.sleepy=0; $q.hunger=0; $q.mood=60; $done=0; foreach ($i in 1..40) { $asked.kind=''; Invoke-SlimeSuggestion 'prensa' { $script:done++ } }
Check 'descansado e alimentado, ele topa' ($done -eq 40)
$q.sleepy=95; $q.hunger=90; $done=0; foreach ($i in 1..200) { $asked.kind=''; Invoke-SlimeSuggestion 'prensa' { $script:done++ } }
Check 'com sono e fome, quase sempre recusa e boceja' ($done -lt 60 -and $state -eq 'yawn') "$done"
$was=$q.st; $q.st='toy'; $state=''; $script:state=''; foreach ($i in 1..40) { $asked.kind=''; Invoke-SlimeSuggestion 'magic' { } }
Check 'recusar não interrompe o que ele está fazendo' ($state -eq '')
$q.st=$was
Check 'insistir aumenta a chance' ((Get-SlimeWillingness $true) -gt (Get-SlimeWillingness $false))
$q.quarto=@{CurrentStudy=@{State='Em execução'};StudyChoice=13}
$done=0
Invoke-SlimeSuggestion 'prensa' { $script:done++ }
Check 'teste em curso impede abandono por convite' ($done -eq 0 -and (Get-SlimeWillingness $true) -eq 0)
Invoke-SlimeSuggestion 'prensa' { $script:done++ } -control
Check 'comando explícito tem precedência' ($done -eq 1)
$q.quarto=$null
$q.sleepy=10; $q.hunger=10
Check 'com fome vai plantar mesmo sem comida' ((Get-Will -hunger 60 -home_ 6) -eq 'casa')
Check 'com sono vai para casa' ((Get-SlimeWill @{ hour=15; sleepy=70; hunger=0; stock=0; sinceHome=0; sinceExplore=0; sees=$true; sides=1 }) -eq 'casa')
Check 'o sono sobe acordado e desce dormindo' ((Step-SlimeSleepy 10 $false 360) -eq 11 -and (Step-SlimeSleepy 10 $true 60) -eq 8)
Check 'o que lê é cortado e sem dados sensíveis' ((Limit-SlimeScreenText "ola   mundo`r`n fulano@exemplo.com 123456789 sk9aaaaaaaaaaaaaaaaaaaaaaaa") -eq 'ola mundo [email] [número] [código]' -and
    (Limit-SlimeScreenText ('a ' * 900)).Length -le 600)
Reset-Body; $context.lastHome=$context.lastExplore=[datetime]::Now; $context.next=[datetime]::Now.AddMinutes(-1); $sees=$true; $q.pomo=''; $q.lerTela=$true; Update-SlimeContext
Check 'lê a tela para opinar' ($sent.estado.na_tela -eq 'planilha de vendas')
Reset-Body; $context.next=[datetime]::Now.AddMinutes(-1); $q.pomo=''; $q.lerTela=$true; $sent=$null; Update-SlimeContext
Check 'tela repetida não gera nova chamada' (-not $sent)
Reset-Body; $context.next=[datetime]::Now.AddMinutes(-1); $q.pomo=''; $q.lerTela=$false; $sent=$null; Update-SlimeContext
Check 'desligado, não lê' (-not $sent)

# ---- registro de decisões e ações
Add-SlimeMemory 'pulou'; Add-SlimeLog 'decidiu: ver a janela'
$written=[IO.File]::ReadAllText($slimeLogFile)
Check 'fica registrado o que ele faz e decide' ($written -match 'pulou' -and $written -match 'decidiu: ver a janela')
Check 'e dá para ler com o nome dele' ((Get-SlimeLog) -match 'Slime: decidiu: ver a janela')

# ---- ele se conhece e muda a própria aparência
Reset-Body; $q.hatChoice=3; $blob.cap=3; $q.accessory=0; $q.hue=2; $q.hunger=70; $q.sleepy=10; $q.st='hop'; $context.doing=$null; $context.plan=@()
$self=Get-SlimeSelf
Check 'sabe o que veste, o que faz e o que sente' ($self -match 'na cabeça: abóbora' -and $self -match 'cor: roxo' -and $self -match 'pulando' -and $self -match 'com fome')
Check 'sabe o nome do que está usando' ((Get-SlimeWorn) -join ' ' -eq 'chapeu_abobora enfeite_nenhum cor_roxo')
[void](Invoke-SlimeStep 'chapeu_palha' ([datetime]::Now)); [void](Invoke-SlimeStep 'cor_verde' ([datetime]::Now))
Check 'troca por vontade própria' ($q.hatChoice -eq 5 -and $q.hue -eq 0 -and $q.baseHue -eq 0 -and $slimeDid.ContainsKey('chapeu_palha'))

# ---- ao decidir, ele sabe do que sente falta
$mind=[pscustomobject]@{ X=[double[]](0,0,0,.9,.3,0,0) }; $q.hunger=70; $q.sleepy=70
$self=Get-SlimeSelf
Check 'sente o tédio, e não o que está fraco' ($self -match 'estou entediado' -and $self -notmatch 'curioso|cansado|me sinto só|receio')
Check 'fome e sono continuam' ($self -match 'com fome' -and $self -match 'com sono')
foreach ($need in @(@(1,'estou cansado'),@(3,'estou entediado'),@(4,'estou curioso'),@(5,'me sinto só'),@(6,'estou com receio'))) {
    $mind.X=[double[]]::new(7); $mind.X[$need[0]]=.9
    Check "sabe dizer: $($need[1])" ((Get-SlimeSelf) -match $need[1])
}
$mind.X=[double[]](0,0,0,.9,.9,.95,.6); $self=Get-SlimeSelf
Check 'só as duas mais fortes; tédio e curiosidade comuns não escondem as raras' ($self -match 'me sinto só' -and $self -match 'receio' -and $self -notmatch 'entediado|curioso')
$mind.X=[double[]]::new(7); Check 'satisfeito, não sente falta de nada' ((Get-SlimeSelf) -notmatch 'entediado|curioso|cansado|me sinto só|receio')
$mind=$null; $q.hunger=10; $q.sleepy=10

# ---- o que fizeram com ele não entra na conta do que ele fez
$ast=[Management.Automation.Language.Parser]::ParseFile("$root/slime-mind.ps1",[ref]$null,[ref]$null)
. ([scriptblock]::Create($ast.Find({ param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Send-SlimeState' },$true).Extent.Text))
$mind=$null; $senses=[pscustomobject]@{}; $senses | Add-Member ScriptMethod Mark { param($k) }; $mindTalk=@{ touch=0 }; $q.fr=1
$context.doing=@{ act='dancar' }; $context.plan=@(); Send-SlimeState 'dance' 'drag'
Check 'pego no meio da dança, a medida é descartada' ($null -eq $context.doing)

# ---- o que faz na tela vira aprendizado, venha de onde vier
$mind=[pscustomobject]@{ Seed=7; X=[double[]](0,0,0,.6,.5,.2,.1); S=.2 }; $mind | Add-Member -MemberType ScriptMethod -Name Practice -Value {}; Reset-Body; $context.doing=$null; $sent=$null
$context.plan=@('olhar'); $context.planUntil=[datetime]::Now.AddMinutes(5); $context.wait=[datetime]::MinValue; $context.origin='will'; $q.fixed=$false; $q.h=0
Step-SlimePlan ([datetime]::Now); $mind.X[3]=.1; $mind.X[4]=.9; $q.st='idle'; Complete-SlimeDoing ([datetime]::Now)
Check 'um passo do modelo leva tédio e curiosidade' ($sent.acao -eq 'olhar' -and $sent.tedio -eq -50 -and $sent.curiosidade -eq 40)
$sent=$null; Start-SlimeMindAct 'wave' ([datetime]::Now.AddSeconds(-20)); $q.st='idle'; Finish-SlimeDoingIfOver ([datetime]::Now)
Check 'um ato da mente também' ($sent.acao -eq 'acenar')
$mind=$null

# ---- o atalho leva os dois na mesma direção, mesmo que um já tenha ido sozinho
$script:lines=@(); function Send-SlimeShared($text) { $script:lines+=$text }
function Request-SlimeHideProbe {}; $real=${function:Request-SlimeHide}; $realShow=${function:Show-Slime}
function Request-SlimeHide { $script:did='esconder' }; function Show-Slime { $script:did='aparecer' }
$cv.Visibility='Visible'; Switch-SlimeBoth
Check 'com o primeiro fora, os dois vão para casa' ($did -eq 'esconder' -and $lines[-1] -eq 'esconder')
$cv.Visibility='Collapsed'; Switch-SlimeBoth
Check 'com o primeiro em casa, os dois saem' ($did -eq 'aparecer' -and $lines[-1] -eq 'aparecer')
${function:Request-SlimeHide}=$real; if ($realShow) { ${function:Show-Slime}=$realShow }
$context.selfHome=[datetime]::Now.AddMinutes(10); Request-SlimeHide
Check 'quem já estava em casa por conta própria fica' ($null -eq $context.selfHome)
$cv.Visibility='Visible'

# ---- dormindo, pede para arrumar as lembranças, uma vez por sono
$q.st='sleep'; $script:homeView=$null; $sent=$null; $context.tidied=$false; Request-SlimeTidy
Check 'ao dormir pede a arrumação' ($sent.tipo -eq 'arrumar')
$sent=$null; Request-SlimeTidy
Check 'uma vez só' (-not $sent)
$q.st='idle'; Request-SlimeTidy

# ---- cada vida reage do seu jeito à comida e ao chão
$mind=[pscustomobject]@{ Seed=7; X=[double[]]::new(7) }
$a=Get-SlimeFoodSecret 4; Check 'a mesma comida faz sempre o mesmo nele' ("$(Get-SlimeFoodSecret 4 | Out-String)" -eq "$($a | Out-String)")
$food=@(foreach ($s in 1..20) { $mind.Seed=$s; (Get-SlimeFoodSecret 4).sleepy }) | Sort-Object -Unique
Check 'e coisas diferentes em cada um' ($food.Count -gt 1)
$mind.Seed=7; $ground=@(foreach ($z in 'esquerda','centro','direita') { foreach ($s in 1..5) { $mind.Seed=$s; Get-SlimeGround $z } }) | Sort-Object -Unique
Check 'o chão tem sensações próprias' ($ground.Count -gt 2)
$q.x=100; $minX=40; $maxX=1500; $mind.Seed=1; foreach ($s in 1..30) { $mind.Seed=$s; if (Get-SlimeGround 'esquerda') { break } }
Check 'sente o chão onde está' ((Get-SlimeSelf) -match [regex]::Escape((Get-SlimeGround 'esquerda')))
Check 'pisca sinais sem significado' ((Invoke-SlimeStep 'sinal_dois' ([datetime]::Now)) -and $q.signal.kind -eq 'sinal_dois' -and $slimeDid.ContainsKey('sinal_dois'))
$mind=$null

# ---- o que a ação fez com o corpo dele
Reset-Body; $q.hunger=60; $q.sleepy=20; $q.mood=50; $sent=$null; $context.doing=$null
Start-SlimeDoing 'ir_para_casa' ([datetime]::Now.AddMinutes(-5))
Complete-SlimeDoing ([datetime]::Now); $first=$sent
$q.hunger=15; $q.mood=58; Start-SlimeDoing 'pular' ([datetime]::Now)
Check 'ao começar outra, conta o que a anterior fez' ($first.tipo -eq 'efeito' -and $first.acao -eq 'ir_para_casa')
$sent=$null; Start-SlimeDoing 'ir_para_casa' ([datetime]::Now.AddMinutes(-1)); $q.hunger=5; Complete-SlimeDoing ([datetime]::Now)
Check 'leva a diferença que ele sentiu' ($sent.fome -eq -10 -and $sent.sono -eq 0)
$sent=$null; Complete-SlimeDoing ([datetime]::Now)
Check 'cada ação conta uma vez' (-not $sent)
# dentro de casa o modelo também escolhe
$script:homeView=@{ free='descansar'; freeUntil=[datetime]::MinValue }; $q.workshop=$null; $sent=$null; $context.homeThink=[datetime]::MinValue; $context.asked=$null
$cv.Visibility='Collapsed'; Update-SlimeHomeThought ([datetime]::Now)
Check 'em casa, pergunta ao modelo com o que há lá' ($sent.tipo -eq 'espontaneo' -and 'janela' -in $sent.estado.atividades -and 'comer' -notin $sent.estado.atividades)
Receive-SlimeImpulse ([pscustomobject]@{ passos=@('casa:janela'); vontade='olhar'; fala='' })
Check 'e faz o que ele escolheu' ($homeView.free -eq 'janela' -and $homeView.freeUntil -gt [datetime]::Now.AddMinutes(1))
$script:homeView=$null; $cv.Visibility='Visible'; $sent=$null; $context.homeThink=[datetime]::MinValue

# ---- campo de visão: perto é nítido, longe some
$line={ param($text,$x,$y) @{ text=$text; x=$x; y=$y; w=100; h=10 } }
Check 'perto lê inteiro' ((Limit-SlimeSight @((& $line 'relatorio do mes' 0 0)) 50 5) -eq 'relatorio do mes')
Check 'longe demais não vê nada' ((Limit-SlimeSight @((& $line 'relatorio do mes' 2000 0)) 0 0) -eq '')
$mid=Limit-SlimeSight @((& $line 'um dois tres quatro cinco seis sete oito' 400 0)) 0 0
Check 'no meio do caminho embaça e diz o lado' ($mid -match '▒' -and $mid -match '[a-z]' -and $mid -match 'não distingo à direita')
Check 'o mais perto vem primeiro' ((Limit-SlimeSight @((& $line 'longe' 150 100),(& $line 'perto' 0 0)) 0 0) -eq 'perto longe')
Check 'dado sensível sai antes de embaçar' ((Limit-SlimeSight @((& $line 'ola 1234 5678 9012' 0 0)) 0 0) -eq 'ola [número]')

# ---- proteger a leitura
$terms=Get-SlimeBlockedTerms 'arquivo-que-nao-existe'
Check 'banco, senha, janela privada e mensagem não são lidos' ((Test-SlimeBlocked 'chrome' 'Internet Banking - Itaú' $terms) -and (Test-SlimeBlocked 'bitwarden' 'Cofre' $terms) -and
    (Test-SlimeBlocked 'msedge' 'Nova guia [InPrivate]' $terms) -and (Test-SlimeBlocked 'WhatsApp' '' $terms))
Check 'o resto continua lido' (-not (Test-SlimeBlocked 'excel' 'Custos 2027 - Excel' $terms) -and -not (Test-SlimeBlocked 'code' 'bancodedados.py' $terms))
$list=Join-Path ([IO.Path]::GetTempPath()) "nunca-$PID.txt"; [IO.File]::WriteAllText($list,"# meu`r`nprontuário`r`n`r`n")
Check 'a pessoa acrescenta os dela' ((Test-SlimeBlocked 'chrome' 'Prontuário do paciente' (Get-SlimeBlockedTerms $list)) -and -not (Test-SlimeBlocked 'chrome' 'meu dia' (Get-SlimeBlockedTerms $list)))
[IO.File]::Delete($list)

$fast='param($x) "oi $x"'; $slow='param($x) Start-Sleep -Seconds 3; "tarde"'; $t0=[datetime]::Now
Check 'a leitura começa sem esperar' ($null -eq (Receive-SlimeBackground $fast @('a') $t0))
Start-Sleep -Milliseconds 400
Check 'e chega na passada seguinte' ((Receive-SlimeBackground $fast @('a') $t0.AddSeconds(1)) -eq 'oi a')
$clock=[Diagnostics.Stopwatch]::StartNew(); [void](Receive-SlimeBackground $slow @() $t0)
Check 'leitura demorada é abandonada sem travar' ((Receive-SlimeBackground $slow @() $t0.AddSeconds(2)) -eq '' -and $clock.ElapsedMilliseconds -lt 2000)
Start-Sleep -Seconds 4

# a leitura de verdade, numa janela do próprio teste (nunca a da pessoa)
Add-Type -AssemblyName PresentationFramework
function Read-TestWindow([string]$title) {
    $form=[Windows.Window]::new(); $form.Title=$title; $form.Width=300; $form.Height=100; $form.ShowActivated=$false
    $box=[Windows.Controls.TextBox]::new(); $box.Text='texto de prova'; $form.Content=$box; $form.Show()
    $at=$box.PointToScreen([Windows.Point]::new(0,0))
    $job=[PowerShell]::Create().AddScript((Get-SlimeReadScript)).AddArgument([Windows.Interop.WindowInteropHelper]::new($form).Handle).AddArgument($terms).AddArgument($title).AddArgument($at.X).AddArgument($at.Y)
    $async=$job.BeginInvoke(); $limit=[datetime]::Now.AddSeconds(20)
    while (-not $async.IsCompleted -and [datetime]::Now -lt $limit) {
        [Windows.Threading.Dispatcher]::CurrentDispatcher.Invoke([Action]{}, [Windows.Threading.DispatcherPriority]::Background); Start-Sleep -Milliseconds 10
    }
    $text = if ($async.IsCompleted) { $job.EndInvoke($async) -join '' } else { 'não terminou' }
    foreach ($e in $job.Streams.Error) { Write-Host "erro na leitura: $e" }
    $job.Dispose(); $form.Close(); $text
}
Check 'lê a janela fora da linha da interface' ((Read-TestWindow 'Relatório') -match 'texto de prova')
Check 'janela de banco volta vazia' ((Read-TestWindow 'Meu banco') -eq '')

$script:reads=0; $script:text=$null; function Get-SlimeScreenText { $script:reads++; $script:text }
Reset-Body; $context.lastHome=$context.lastExplore=[datetime]::Now; $context.next=[datetime]::Now.AddMinutes(5); $q.pomo=''; $q.lerTela=$true; $context.said=@{}; $context.away=0; $context.home=$null; Update-SlimeContext
Check 'sem hora de pensar, só olha' ($reads -eq 1 -and -not $sent)
$context.next=[datetime]::Now.AddMinutes(-1); $sent=$null; Update-SlimeContext
Check 'enquanto a leitura não chega, espera' ($reads -eq 2 -and -not $sent)
$script:text='relatório'; $script:emo=''; Update-SlimeContext
Check 'quando chega, pensa sobre ela e mostra que leu' ($sent.estado.na_tela -eq 'relatório' -and $emo)
$script:text='(há algo que não distingo à esquerda) ola'; $context.lookAt=[datetime]::MinValue; Update-SlimeSight ([datetime]::Now)
Check 'o que vê fica na memória de trabalho e aponta o lado borrado' ($context.sight -match 'ola' -and $context.blur -eq -1)
$q.lerTela=$false; Update-SlimeSight ([datetime]::Now)
Check 'sem poder ler, esquece o que via' (-not $context.sight -and -not $context.blur)

