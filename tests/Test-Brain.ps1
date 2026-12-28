# Testes do canal e do processo do cérebro, com os dois lados de verdade e sem janela.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-channel.cs'))) { $root = $PSScriptRoot }   # cópia plana feita por Test-Slime.ps1
$fail = @()
function Check($name, $ok, $detail = '') { if ($ok) { "  ok   $name $detail" } else { "  FALHA $name $detail"; $script:fail += $name } }
Add-Type -Path (Join-Path $root 'slime-channel.cs')

$work = Join-Path ([IO.Path]::GetTempPath()) ('slime-brain-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory $work | Out-Null
Copy-Item (Join-Path $root 'slime-brain.ps1'), (Join-Path $root 'slime-undo.ps1'), (Join-Path $root 'slime-channel.cs'), (Join-Path $root 'slime.ps1') $work
Copy-Item (Join-Path $root 'slime-plan.ps1') $work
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
    . (Join-Path $root 'slime-acts.ps1')
    $mind=@{}
    function Show-SlimeMovementPreview($steps) { $brain.movementTest = Test-SlimeMovement $steps }
    [void](Invoke-SlimeMovementCommand 'movimento novo')
    Check 'proposta local chega pelo canal e é validada' (Until { $brain.movementTest })
    $mind=$null
    $brain.lastScore=$null
    function Show-SlimeScore($m) { $brain.lastScore=$m }
    [void](Invoke-SlimeBrainCommand 'placar')
    Check 'placar responde pelo canal com Claude desligado' (Until { $brain.lastScore -and $brain.lastScore.total -eq 0 })
    $bt=@{Text=''}
    function Say($text) { $bt.Text=$text }
    . (Join-Path $root 'slime-data.ps1')
    $q.tasks=@(@{text='Revisar';previsto=20},@{text='Planejar';previsto=60})
    $rem=@(@{status='scheduled';due=[datetime]::Today.AddHours(15);text='Reunião'})
    Send-SlimeTalk 'O que tenho hoje?'
    Check 'agenda local via canal' (Until { $bt.Text -match '15:00 Reunião' })
    $brain.intentions.Clear()
    Send-SlimeTalk 'Quais são minhas tarefas?'
    Check 'tarefas locais via canal' (Until { $bt.Text -match 'Planejar' })
    $brain.intentions.Clear()
    Send-SlimeTalk 'E se eu tiver só meia hora?'
    Check 'continuação da pergunta anterior' (Until { $bt.Text -match 'Revisar' -and $bt.Text -notmatch 'Planejar' })
    $brain.intentions.Clear()
    Send-Brain @{tipo='sentido';que='pausa';proximo='16:00';tarefa='Revisar'}
    Check 'prazo tem prioridade sobre impulso' (Until { $bt.Text -match '16:00' })
    $brain.intentions.Clear()
    $rem=$null
    $q.world = @{ weeklyReview=$true; endHour=18 }
    $q.tasks = @(@{ text='Revisar'; priority='Alta' })
    $friday = [datetime]::new(2026,1,2,18,0,0)
    Update-SlimeWeeklyReview $friday.AddMinutes(-1)
    Check 'revisão espera o fim do expediente' (-not $brain.weeklyDay)
    $q.quiet=$true
    Update-SlimeWeeklyReview $friday
    Check 'revisão espera o fim do silêncio' (-not $brain.weeklyDay)
    $q.quiet=$false
    Update-SlimeWeeklyReview $friday
    Check 'revisão envia sexta no horário configurado' ($brain.weeklyDay -eq '20260102')
    Update-SlimeWeeklyReview $friday.AddDays(3)
    Check 'revisão verifica a segunda-feira' ($brain.weeklyDay -eq '20260105')
    $q.world.weeklyReview=$false
    $q.tasks=$null
    Add-Type -AssemblyName PresentationFramework
    $mindAst = [Management.Automation.Language.Parser]::ParseFile("$root\slime-mind.ps1",[ref]$null,[ref]$null)
    $textFunction = $mindAst.Find({param($node) $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Open-SlimeText'},$true)
    . ([scriptblock]::Create($textFunction.Extent.Text))
    $q.internet=$true
    Receive-SlimeMessage @{tipo='google_agenda';externo=$true;texto='Reunião simulada'}
    Check 'Google abre em janela somente leitura' ($q.googleAgenda.Content.IsReadOnly -and
        $q.googleAgenda.Content.Text -eq 'Reunião simulada')
    $googleWindow=$q.googleAgenda
    Receive-SlimeMessage @{tipo='google_agenda';limpar=$true}
    Check 'Google limpa o conteúdo ao desligar' (-not $q.googleAgenda -and -not $googleWindow.Content.Text -and -not $googleWindow.IsVisible)
    $q.internet=$false
    Receive-SlimeMessage @{tipo='google_agenda';externo=$true;texto='Resposta atrasada'}
    Check 'Google ignora resposta com internet desligada' (-not $q.googleAgenda)
    $brain.fileReply=$null
    function Receive-SlimeFile($m) { $brain.fileReply=$m }
    Send-Brain @{ tipo='arquivo'; id='a1'; acao='permitir'; caminho=$work }
    Check 'autoriza somente a pasta de teste' (Until { $brain.fileReply.id -eq 'a1' -and $brain.fileReply.texto -match 'autorizada' })
    $program = Join-Path $work 'Teste local.exe'
    $marker = Join-Path $work 'abriu.txt'
    Add-Type -OutputAssembly $program -OutputType WindowsApplication -TypeDefinition @'
using System;
using System.IO;
public class TesteAbertura {
    public static void Main() {
        File.WriteAllText(Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "abriu.txt"), "ok");
    }
}
'@
    function Say($text) { $brain.actionReply=$text }
    function Confirm-TestAction($command, $choice) {
        $brain.actionReply=$null
        [void](Invoke-SlimeBrainCommand $command)
        if (-not (Until { $q.actionWindow })) { return $false }
        $body = $q.actionWindow.Content
        if ($body.Children[0].Text -notmatch 'não pode ser desfeita' -or (Test-Path $marker)) { return $false }
        $button = $body.Children[1].Children[$choice]
        $button.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
        Until { $brain.actionReply }
    }
    Check 'página recusada na janela' ((Confirm-TestAction 'abrir página https://example.org/guia' 1) -and $brain.actionReply -eq 'Cancelado.')
    Check 'programa recusado na janela' ((Confirm-TestAction "abrir programa $program" 1) -and $brain.actionReply -eq 'Cancelado.')
    Check 'programa confirmado executa' ((Confirm-TestAction "abrir $program" 0) -and (Until { Test-Path $marker }))
    function Open-SlimeText($title, $text) { $brain.trustList=$text }
    function Click-TestAction($choice) {
        $button = $q.actionWindow.Content.Children[1].Children[$choice]
        $button.RaiseEvent([Windows.RoutedEventArgs]::new([Windows.Controls.Button]::ClickEvent))
    }
    $source = Join-Path $work 'teste.txt'
    $target = Join-Path $work 'teste-renomeado.txt'
    [IO.File]::WriteAllText($source, 'teste')
    foreach ($round in 1..10) {
        $brain.actionReply=$null
        [void](Invoke-SlimeBrainCommand "mover $source -> $target")
        if (-not (Until { $q.actionWindow }) -or $q.actionWindow.Tag.acao -ne 'confirmar') { throw 'Faltou confirmação.' }
        Click-TestAction 0
        if (-not (Until { $brain.actionReply -or $q.actionWindow }) -or -not (Test-Path $target)) { throw 'Falha ao mover.' }
        $source,$target=$target,$source
    }
    Check 'confiança só após dez confirmações' ($q.actionWindow.Tag.acao -eq 'conceder')
    Click-TestAction 0
    Check 'concessão confirmada' (Until { $brain.actionReply -match 'Confiança registrada' })
    [void](Invoke-SlimeBrainCommand 'confiança')
    Check 'lista a pasta autorizada' (Until { $brain.trustList -like "*$work*" })
    [void](Invoke-SlimeBrainCommand "mover $source -> $target")
    Check 'confiança mantém confirmação manual' (Until { $q.actionWindow })
    [void](Invoke-SlimeBrainCommand "confiança revogar $work")
    Check 'revogação fecha o pedido sem mover' ((Until { $brain.actionReply -eq 'Confiança revogada.' }) -and
        -not $q.actionWindow -and (Test-Path $source) -and -not (Test-Path $target))
    [void](Invoke-SlimeBrainCommand 'confiança')
    Check 'lista vazia após revogar' (Until { $brain.trustList -match 'Nenhuma concessão' })
    Send-Brain @{ tipo='arquivo'; id='a2'; acao='ler'; caminho=(Join-Path $work 'cerebro\identidade.md') }
    Check 'leitura local com Claude desligado' (Until { $brain.fileReply.id -eq 'a2' -and $brain.fileReply.texto -match 'Material de terceiros' })
    Send-Brain @{ tipo='arquivo'; id='a3'; acao='revogar' }
    Check 'revoga a pasta de teste' (Until { $brain.fileReply.id -eq 'a3' -and $brain.fileReply.texto -match 'removidas' })
    $brain.taskReply=$null
    function Receive-SlimeTaskHelp($m) { $brain.taskReply=$m }
    Send-Brain @{ tipo='trabalho'; id='r1'; acao='agora'; tarefas=@(@{texto='Revisar'}) }
    Check 'a consulta de tarefas volta pelo canal e recusa sem permissão' (Until {
        $brain.taskReply.id -eq 'r1' -and $brain.taskReply.falha -and -not $brain.taskReply.numero })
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
    $brain.channel = 1
    $q.internet=$true
    [void](Invoke-SlimeBrainCommand 'google agenda')
    Check 'Google pede leitura local' ($sent[-1].tipo -eq 'google_agenda' -and $sent[-1].acao -eq 'ler')
    [void](Invoke-SlimeBrainCommand 'google agenda desligar')
    Check 'Google pede revogação' ($sent[-1].acao -eq 'desligar')
    $sent.Clear()
    $q.internet=$false
    $said.Clear(); $bt.Text = ''; $allow = $true; $q.commandSpeech = $false; $q.claude = $false; $q.privacidade = 'fechado'; $brain.channel = 1
    Check 'claude on manda o ajuste e mostra o contrato uma vez' $(
        [void](Invoke-SlimeBrainCommand 'claude on'); [void](Invoke-SlimeBrainCommand 'claude on')
        $q.claude -and @($sent | Where-Object { $_.chave -eq 'claude' }).Count -eq 2 -and @($said | Where-Object { $_ -match 'sai do computador' }).Count -eq 1)
    Check 'privacidade resumo' ((Invoke-SlimeBrainCommand 'privacidade resumo') -and $q.privacidade -eq 'resumo')
    Check 'privacidade janela segue para o comando antigo' (-not (Invoke-SlimeBrainCommand 'privacidade janela off'))
    $sent.Clear(); [void](Invoke-SlimeBrainCommand 'memorias limpar')
    Check 'memorias limpar pede confirmação' ($sent.Count -eq 0)

    $sent.Clear()
    [void](Invoke-SlimeBrainCommand 'me ajuda a decidir: publico hoje?')
    Check 'conselho usa o modo decidir' ($sent.Count -eq 1 -and $sent[0].modo -eq 'decidir' -and $sent[0].texto -eq 'publico hoje?')
    $q.fr=100; $q.speechDuration=1
    $council=[pscustomobject]@{id='f1';quer='responder';texto='Conclusão';vozes=@('Risco','Passo','Alternativa','Conclusão');validade=600;porque='pedido'}
    $said.Clear(); Receive-SlimeIntention $council; Update-SlimeIntentions $t0
    Check 'sem gêmeo, um texto com a conclusão e as três vozes' ($said.Count -eq 1 -and $said[0] -eq 'Conclusão Risco Passo Alternativa')
    $twin=@{sayUntil=0}
    function Twin-Say($text,$frames) { [void]$said.Add("Gêmeo $text") }
    $said.Clear(); Receive-SlimeIntention $council; Update-SlimeIntentions $t0
    foreach ($frame in 420,740,1060) { $q.fr=$frame; Update-SlimeIntentions $t0 }
    Check 'balões alternados e conclusão' (($said -join '|') -eq 'Risco|Gêmeo Passo|Alternativa|Conclusão' -and -not $brain.council)
    $said.Clear(); Receive-SlimeIntention $council; Update-SlimeIntentions $t0
    $twin=$null; Update-SlimeIntentions $t0
    Check 'se o gêmeo some, entrega a conclusão' ($said[-1] -eq 'Conclusão' -and -not $brain.council)
    $said.Clear(); $sent.Clear()

    $sent.Clear()
    Check 'opinião com pergunta é um pedido, mesmo com data' $(
        [void](Invoke-SlimeBrainCommand 'opinião termino amanhã?')
        $sent.Count -eq 1 -and $sent[0].modo -eq 'opiniao' -and $sent[0].texto -eq 'termino amanhã?')
    $sent.Clear(); [void](Invoke-SlimeBrainCommand 'placar 2')
    Check 'placar é local e paginado' ($sent.Count -eq 1 -and $sent[0].acao -eq 'placar' -and $sent[0].pagina -eq 2)
    $sent.Clear(); [void](Invoke-SlimeBrainCommand 'opinioes on')
    Check 'privacidade resumo bloqueia envio espontâneo de tarefas' (-not $brain.opinions -and -not $sent.Count)
    $senses = @{ Typing=$true }
    Check 'segura opinião enquanto digita' (Test-SlimeOpinionBusy)
    $senses.Typing=$false; $q.ctx='meet'
    Check 'segura opinião durante reunião' (Test-SlimeOpinionBusy)
    $q.ctx=''; $q.pomo='work'
    Check 'segura opinião no foco' (Test-SlimeOpinionBusy)
    $q.pomo=''; $senses=$null
    $q.world.city='São Paulo'; $q.weather=$true; $q.internet=$false
    $brain.ready=$true; $sent.Clear()
    Reset-SlimeWeather
    Update-SlimeWeather $t0
    Check 'clima respeita internet desligada' (-not $sent.Count)
    $q.internet=$true
    Update-SlimeWeather $t0
    Update-SlimeWeather $t0.AddMinutes(29)
    Check 'clima consulta só a cidade a cada meia hora' ($sent.Count -eq 1 -and $sent[0].cidade -eq 'São Paulo')
    $oldWeather=$brain.weatherId
    Update-SlimeWeather $t0.AddMinutes(30)
    Receive-SlimeMessage @{tipo='clima';id=$oldWeather;tempo=@{chuva=$true}}
    Check 'ignora resposta antiga' ($sent.Count -eq 2 -and -not $q.cityWeather)
    Receive-SlimeMessage @{tipo='clima';id=$brain.weatherId;tempo=@{chuva=$true;temperatura=28}}
    Check 'aplica clima atual' $q.cityWeather.chuva
    $q.internet=$false; $q.world.city=''; Reset-SlimeWeather; $sent.Clear()
    . (Join-Path $root 'slime-world.ps1')
    $q.world = Restore-SlimeWorld ''
    $q.world.morning=$true; $q.sayUntil=-1
    $senses=@{Typing=$true;IdleSeconds=0}
    $said.Clear()
    $am=[datetime]::new(2026,12,25,9,0,0)
    Update-SlimeMorning $am
    Check 'manhã espera uma pausa' (-not $said.Count)
    $senses.Typing=$false
    Update-SlimeMorning $am
    Update-SlimeMorning $am.AddMinutes(30)
    Check 'manhã uma vez por dia' ($said.Count -eq 1 -and $said[0] -match 'Bom dia')
    $said.Clear(); $senses=$null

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
            $want = $r[1]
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
    Check 'confirmação depois de salvar' ($sent[-1].como -eq 'salvo')
    $before=$rem.Count
    Receive-SlimeIntention @{id='c4';quer='criar_lembrete';texto='ligar';quando='inválido'}
    Check 'falha de gravação não vira sucesso' ($sent[-1].como -eq 'falhou' -and $rem.Count -eq $before)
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
