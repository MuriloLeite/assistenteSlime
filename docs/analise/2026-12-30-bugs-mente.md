# Bugs da mente, da memória, do cérebro e do par — 30/12/2026

Leitura de `slime-mind.*`, `slime-pain.cs`, dos outros `.cs` de aprendizado, de `cerebro\*.py`, de `slime-pair.ps1`, `slime-chat.ps1`, `slime-brain.ps1` e da gravação de arquivos. Inclui o código novo da dor. O Slime e a suíte não foram executados, e nenhum dado do usuário foi aberto.

As linhas valem para a árvore de trabalho de 30/12, já com a dor terminada e ainda sem commit. Os defeitos já descritos em `2026-12-29-estado-atual.md` ficaram de fora.

- **Teste:** reproduzido com as classes ou funções do projeto, isoladas em pasta temporária e com dados inventados.
- **Leitura:** caminho seguido no código, sem executar.
- **Suspeita:** depende de uma condição que não foi verificada.

| # | Gravidade | Achado | Verificação |
|---|---|---|---|
| 1 | Alta | "Não guarda isso" se desfaz na mensagem seguinte | Teste |
| 2 | Alta | "Esquece isso" deixa o que foi dito nas lembranças e nas cópias | Teste |
| 3 | Alta | `memorias limpar` deixa cópias e lembranças para trás | Leitura; parte do segundo Slime em teste |
| 4 | Alta | Depois de uma pancada, o próximo ato ganha crédito por um alívio que viria sozinho | Teste |
| 5 | Média | Empurrado pelo outro, ele passa a ter receio da sua mão | Teste |
| 6 | Média | `esquecer sim` não apaga os receios nem os efeitos | Teste + leitura |
| 7 | Média | Resposta some da conversa quando ele está em casa | Leitura |
| 8 | Média | Um arquivo preso trava a gravação e para a mente e o cérebro | Teste parcial + leitura |
| 9 | Média | Sinal antigo do outro conta como resposta | Teste |
| 10 | Média | `cochilar` nunca é aprendido | Teste |
| 11 | Média | `o que saiu` pode não abrir nada | Teste |
| 12 | Média | `assuntos apagar N` apaga outro assunto no segundo Slime | Teste |
| 13 | Média | Com 400 lembranças fortes, conversa nova é apagada na hora | Teste |
| 14 | Média | Pedidos em andamento nunca são cancelados | Leitura |
| 15 | Baixa | A Alma não leva a dor | Leitura |
| 16 | Baixa | Outros achados menores | Ver a seção |

O erro antigo de `File.Replace` está no fim.

## 1. "Não guarda isso" se desfaz na mensagem seguinte

**Onde:** `cerebro/conversa.py:44` (`_nova`), `:67-77` (`responder`), `:148-151` (`memoria`); quem guarda é `cerebro/__main__.py`, em `fala`.

**O que acontece:** `responder` abre uma conversa nova quando a última terminou há mais de 30 minutos ou quando a privacidade mudou. Abrir conversa nova desliga `nao_guardar`. A data usada é a da última conversa com o Claude, lida do banco ao iniciar; a conversa local não a atualiza. Quem já conversou com o Claude alguma vez e hoje usa o modelo local cai nisso: o pedido é aceito e a mensagem seguinte vira lembrança.

O pedido também se perde quando o cérebro reinicia. E, mesmo com ele ligado, a conversa com o Claude continua indo para a tabela `conversas` (`_guardar`, linha 54).

**Como reproduzir:** com uma conversa de ontem no banco, chamar `memoria('nao_guarda')` e depois `responder`. No teste, `nao_guardar` passou de `True` para `False` na primeira mensagem. Sem conversa antiga, ficou `True`. Repetido na mesma conversa, também ficou.

**Correção sugerida:** ao receber "não guarda isso", se a conversa estiver vencida, chamar `_nova()` antes de ligar a marca. Em `responder`, preservar a marca quando a troca de conversa vier só da mudança de privacidade. Em `_guardar`, sair sem gravar quando a marca estiver ligada.

## 2. "Esquece isso" deixa o que foi dito nas lembranças e nas cópias

**Onde:** `cerebro/banco.py:160-176` (`apagar_fato`); `cerebro/assuntos.py:100-105` (`viver`).

**O que acontece:** o fato, as conversas e os envios são apagados. As lembranças `vivi:*` da tabela `estado`, que guardam "A pessoa disse «…» e eu respondi «…»", ficam no banco e nas cópias diárias. Depois de dizer "Esquecido.", ele ainda pode citar a frase. `corrigir` tem o mesmo problema com a versão errada.

**Como reproduzir:** no teste, o fato "Meu gato se chama Tobias" foi esquecido. A lista de fatos ficou vazia, mas `vivido('como chama meu gato')` devolveu a frase inteira. A cópia do dia também a tinha.

**Correção sugerida:** em `apagar_fato`, no mesmo laço que passa pelas cópias, apagar também as chaves `vivi:%`. Apagar todas é coerente com o que já se faz com as conversas; se for demais, apagar as que têm palavras em comum com o fato. Avisar disso no texto de confirmação (`conversa.py:187`).

## 3. `memorias limpar` deixa cópias e lembranças para trás

**Onde:** `slime-mind.ps1:615-633`; `cerebro/conversa.py:152-164`; `slime-pair.ps1:219`; `slime-context.ps1:84-87`.

**O que acontece:** o comando promete apagar "inclusive cópias". Sobram:

- `vida.corrompida-*.txt` na pasta principal e `cerebro\dados\vida.corrompida-*.db`, criados quando um arquivo estraga. O segundo é um banco inteiro, com fatos e conversas.
- `$context.memory`, as últimas 24 lembranças em memória. Elas continuam indo para o modelo até ele fechar.
- `dor.txt` e `ouvi.txt`. O `dor-estado.txt` é apagado corretamente.
- Tudo do segundo Slime, se ele não estiver aberto. Ele só lê comandos dados depois de iniciar (`chatSeen` começa em "agora"). O mesmo vale para `proibir pesquisa`, `caderno limpar` e `esquecer sim`.

A ordem também é frágil: os arquivos são apagados antes de a mente ser trocada (linha 625) e antes de o treino da noite parar (`Reset-SlimeInstinct`, linha 632). Um arquivo preso interrompe no meio, e a gravação seguinte devolve a mente antiga ao disco.

**Como reproduzir:** no teste, um `memorias limpar sim` dado antes de o segundo iniciar não foi recebido. Os outros itens foram conferidos na leitura: não há código que os apague.

**Correção sugerida:** parar a noite e trocar a mente primeiro; depois apagar cada arquivo com seu próprio `try` e contar os que falharam. Incluir os `corrompida-*`, `dor.txt`, `ouvi.txt` e zerar `$context.memory`. Para o segundo, guardar no perfil dele a data do último comando lido, em vez de começar em "agora".

## 4. Depois de uma pancada, o próximo ato ganha crédito por um alívio que viria sozinho

**Onde:** `slime-mind.cs:552-556` (`MeasureReturn`), com `slime-pain.cs:30-34` (`Pass`).

**O que acontece:** para saber se um ato aliviou a dor, a conta compara a dor sentida com a que haveria sem fazer nada, supondo que ela cai em 90 s. Mas a dor forte cai em 8 s; só a fraca leva de 60 a 150 s. Nos primeiros segundos a dor cai sozinha muito mais depressa que o previsto, e a diferença vira mérito do ato em curso. O limite de metade da dor inicial não basta. O comentário diz que "machucar-se nunca compensa", mas o ato seguinte à pancada aprende um retorno muito acima do normal.

**Como reproduzir:** mesmo ato de 5 s, com e sem dor antes. Nenhum dos dois atos mexe na dor.

| Ato | Sem dor | Dor 0,5, começa 1 s depois | Dor 0,9, 1 s depois | Dor 0,9, 5 s depois | Dor 0,9, 15 s depois |
|---|---:|---:|---:|---:|---:|
| `look` | 0,002 a 0,036 | 0,156 | 0,501 | 0,183 | 0,036 |
| `respirar` | -0,001 | 0,153 | 0,498 | 0,166 | -0,001 |

**Correção sugerida:** a previsão sem ato deve vir da própria `SlimePain`, que conhece as duas dores e a postura. Por exemplo, um método que diga quanto se sentiria depois de N segundos sem alterar nada, guardado no início do ato. Teste: um ato neutro logo após a pancada deve ter o mesmo retorno que sem dor.

## 5. Empurrado pelo outro, ele passa a ter receio da sua mão

**Onde:** `slime-pain.cs:63` (`Hit`); `slime-pair.ps1:115` (`Step-SlimeHit`); `slime-mind.ps1:39` e `:69`.

**O que acontece:** a trombada liga `$q.hurled`, a mesma marca do arremesso com a mão. Quando ele cai ou bate na parede por causa disso, `Hit` recebe `others=true` com origem `chao` ou `parede`, e tudo que não é `outro` é anotado como `mao`. Dali em diante o receio volta quando o cursor chega perto, e não quando o outro chega.

**Como reproduzir:** `Hit('outro',14,…)` seguido de `Hit('chao',30,…,true)`. No teste, os receios ficaram `outro=0,03` e `mao=0,12`. No uso normal, precisa de uma queda com velocidade acima de 18 ou de uma parede acima de 12; derrubado de cima de uma janela, ele chega a isso.

**Correção sugerida:** guardar em `$q.hurled` quem jogou (`mao` ou `outro`) e passar isso para `Hit` no lugar do sim ou não.

## 6. `esquecer sim` não apaga os receios nem os efeitos

**Onde:** `slime-mind.ps1:607-608`; `slime-mind.cs:1631` (`Unlearn`); `cerebro/assuntos.py:155-174` (`sentir`).

**O que acontece:** o comando diz que apaga tudo o que ele aprendeu a fazer. Ficam:

- os receios por ato e por lugar, em memória e em `dor-estado.txt`;
- o progresso de entendimento (`grasp`), que `Unlearn` não limpa;
- as médias `efeito:*` no banco do cérebro, que não recebe aviso nenhum e continua mandando esses efeitos ao modelo.

**Como reproduzir:** no teste, a aversão a `boing` continuou 0,23 depois de `Unlearn`.

**Correção sugerida:** no comando, criar uma `SlimePain` nova e apagar `dor-estado.txt`, como `memorias limpar agora` já faz. Limpar `grasp` em `Unlearn` e mandar ao Python uma mensagem que apague `efeito:%`.

## 7. Resposta some da conversa quando ele está em casa

**Onde:** `slime-brain.ps1:200-205` (`Update-SlimeIntentions`), `:221-224` e `:400`.

**O que acontece:** com ele escondido ou em casa, a resposta sai só no aviso do Windows, e a função volta antes de `Add-SlimeChatLine`. Na janela de conversa aparece a pergunta sem resposta. O aviso do Windows também corta textos longos, e `conta mais` não funciona, porque `Split-SlimeReply` não foi chamado.

Se ele entra ou sai de casa enquanto pensa, `Clear-SlimeTalks` descarta a pergunta sem dizer nada. Ele vai para casa por conta própria, então isso acontece no uso normal.

**Como reproduzir:** abrir a conversa, mandar `esconder`, fazer uma pergunta e esperar o aviso.

**Correção sugerida:** registrar a resposta na conversa antes de olhar se ele está visível. Na linha 400, não descartar conversas pedidas; se for preciso descartar, escrever isso na conversa.

## 8. Um arquivo preso trava a gravação e para a mente e o cérebro

**Onde:** `slime.ps1:1044-1045` (`Tick-Assistant`); `slime-mind.ps1:112-120` (`Save-SlimeMind`); `slime-data.ps1:1-20` (`Write-SlimeFile`).

**O que acontece:** cada tentativa de gravar num arquivo preso espera meio segundo na linha que desenha. A hora da próxima gravação só é marcada se tudo der certo, então a tentativa se repete a cada segundo.

- Com `estado.txt` preso, `Save-State` lança erro sem `try` próprio, e `Tick-Assistant` para ali. `Update-SlimeMind` e `Update-SlimeBrain` vêm depois e não rodam: ele para de sentir, de aprender e de receber respostas. O erro não vai para o log.
- Com `dor-estado.txt`, `placar.txt`, `revisao.txt` ou `docs\medidas.md` preso, a gravação completa recomeça a cada segundo. Como `dor-estado.txt` agora vem antes de `vida.txt`, um problema nele impede salvar a mente.

**Como reproduzir:** no teste, com outro leitor segurando o arquivo, a tentativa levou 589 ms e falhou. O resto do caminho foi conferido na leitura.

**Correção sugerida:** marcar a próxima gravação antes de gravar. Pôr `try` com `Log-Err` em `Save-State` dentro de `Tick-Assistant` e em cada arquivo de `Save-SlimeMind`, com `vida.txt` primeiro.

## 9. Sinal antigo do outro conta como resposta

**Onde:** `slime-pair.ps1:171-183` (`Watch-SlimeOther`).

**O que acontece:** a fala só é lida quando os dois estão perto e na mesma tela. Não há idade máxima, e a hora do sinal lido não é comparada com a do meu. Um sinal de horas atrás, lido logo depois de eu piscar, vira "pisquei e o outro respondeu" e soma uma resposta em `efeito:sinal_*`. É justamente a evidência usada para ele descobrir o sentido dos sinais. Falas antigas também são "ouvidas" como se fossem de agora.

Além disso, `ouvi.txt` guarda uma mensagem só: a segunda apaga a primeira se o outro ainda não leu.

**Como reproduzir:** no teste, um sinal gravado 2 h antes gerou o episódio e a mensagem `respondeu=1`.

**Correção sugerida:** ignorar mensagens com mais de 30 s, como `Receive-SlimeInvite` já faz, e exigir que a hora do sinal seja maior que a de `$context.signalSent`.

## 10. `cochilar` nunca é aprendido

**Onde:** `slime-context.ps1:305` (`Test-SlimeAsleep`), `slime-mind.ps1:361`, `slime-mind.cs:430` (`Step`).

**O que acontece:** `cochilar` conta como dormindo. A cada segundo `Step` recebe isso e chama `CutExperience`, que cancela a medição e apaga a decisão em curso. O ato nunca ganha efeito medido, e um carinho durante o cochilo não dá crédito.

**Como reproduzir:** no teste, com 5 s de ato e um carinho: `respirar` e `look` registraram 1 efeito completo e aceitaram o crédito; `cochilar` não registrou nada e recusou.

**Correção sugerida:** cortar a experiência só no sono de verdade. `Step` pode receber o cochilo como descanso sem chamar `CutExperience`.

## 11. `o que saiu` pode não abrir nada

**Onde:** `cerebro/conversa.py:170`; limite em `slime-channel.cs` (`LIMIT = 65536`, `Reader`).

**O que acontece:** o texto é cortado em 60.000 caracteres, mas o canal descarta linhas acima de 65.536 bytes. Acentos, aspas e quebras de linha aumentam o tamanho. A janela não abre e nada é avisado, bem no comando que mostra o que saiu do computador.

**Como reproduzir:** no teste, com 50 envios de texto com acentos e aspas, a linha ficou com 75.901 bytes.

**Correção sugerida:** o Python gravar `dados\o-que-saiu.txt` e mandar só o aviso para abrir. Se preferir manter o canal, cortar pelo tamanho em bytes da linha já convertida.

## 12. `assuntos apagar N` apaga outro assunto no segundo Slime

**Onde:** `slime-chat.ps1:26` (`$slimeSharedCommands`); `slime-pair.ps1:232`; `cerebro/assuntos.py:189-197` (`apagar`).

**O que acontece:** o comando é repetido com o número, mas cada um tem a sua lista. O segundo perde um assunto que ninguém pediu para apagar e pode ficar com o que você queria tirar.

**Como reproduzir:** no teste, com as listas `jardim, musica` e `xadrez, jardim`, `apagar 1` deixou `musica` no primeiro e `jardim` no segundo.

**Correção sugerida:** compartilhar só `assuntos apagar tudo`. Para um assunto só, mandar o texto em vez do número.

## 13. Com 400 lembranças fortes, conversa nova é apagada na hora

**Onde:** `cerebro/assuntos.py:136-141` (`_lembrar`).

**O que acontece:** passando de 400, sai primeiro a mais fraca. Toda conversa entra com força 0. Quando houver 400 lembranças com força maior que zero, cada conversa nova é gravada e apagada na mesma chamada. A dor e as trombadas agora também gravam episódios com força, o que aproxima esse limite.

**Como reproduzir:** no teste, com 400 episódios de força 50, a conversa seguinte não ficou guardada.

**Correção sugerida:** não deixar sair as lembranças dos últimos dias, ou descontar a força com a idade.

## 14. Pedidos em andamento nunca são cancelados

**Onde:** `cerebro/nucleo.py:15-28`, `:75-76` e `:101-104`.

**O que acontece:** existe um número de época que deveria invalidar pedidos quando ele dorme, se esconde ou muda a privacidade. Ele só é anotado na mensagem para tipos registrados com `rapida`, e nenhum registro usa esse parâmetro. Por isso `valido(msg)` é sempre verdadeiro. As outras barreiras (`portao.chaves`) continuam valendo no início de cada trabalho, mas a resposta de um pedido já em curso ainda é entregue.

**Como reproduzir:** procurar `rapida` em `cerebro`: só aparece em `nucleo.py`.

**Correção sugerida:** anotar a época em toda mensagem, antes de pôr na fila, e remover `_rapidas`.

## 15. A Alma não leva a dor

**Onde:** `slime-soul.cs:16` (`Files`).

**O que acontece:** `dor-estado.txt` não está na lista. Exportar perde os receios e a convivência com o outro. Ao importar, o arquivo que já estava na pasta continua, e a mente importada fica com os receios da anterior.

**Correção sugerida:** incluir o arquivo como opcional, para aceitar Almas antigas, e apagá-lo na importação quando a Alma não o trouxer. **Leitura.**

## 16. Achados menores

- **Carinho que desfaz castigo não chega ao registro.** `slime-mind.cs:586`: o ramo `consolo` muda o resultado sem chamar `RecordDecision`, `OnReward` nem atualizar `LastReward`. O treino da noite aprende o castigo. No teste, depois do carinho, `LastReward` continuou -0,4. **Teste.**
- **`now` e `actnow` não são mais salvos.** `slime-mind.cs:1658`: as duas gravações estão dentro do comentário, na mesma linha. O efeito prático é pequeno, porque os valores são recalculados. Quebrar a linha resolve. **Leitura.**
- **`vida.txt` ausente ignora as cópias.** `slime-mind.ps1:87-102`: só o arquivo estragado procura cópia. Se ele sumir, nasce uma mente nova e as cópias antigas vão saindo com os dias. **Leitura.**
- **Um registro ruim para o treino de todas as noites.** `slime-night.cs:330`: um único momento inválido lança erro e aborta o treino inteiro, sempre. Pular o dia e anotar. **Leitura.**
- **Leitura presa fecha tudo no segundo Slime.** `slime-pair.ps1:204-211`: se `estado.txt` estiver ocupado naquele instante, privacidade, internet e silêncio voltam ao fechado por 2 s, e a conversa em curso muda de privacidade. Manter o último valor por algumas tentativas. **Teste.**
- **Memórias perdidas após falha do Claude.** `cerebro/conversa.py:105`: os fatos são marcados como ditos antes do envio. Se falhar, não voltam a ser anexados naquela conversa. **Leitura.**
- **`ollama serve` fica aberto.** `cerebro/local.py:30`: o servidor iniciado por ele nunca é encerrado. **Leitura.**
- **"Receio vencido" pode ser contado sem fim.** `slime-pain.cs:103` e `slime-mind.cs:1444`: cada ida e volta em torno de 0,1 soma um hábito aprendido, e isso faz crescer de fase. Contar uma vez por ato. **Leitura; pode ser intencional.**
- **`chao`, `parede` e `teto` são anotados e nunca usados.** `slime-pain.cs:63`: `Near` só consulta `mao`, `outro` e `regiao:*`. **Leitura.**
- **Relógio atrasado congela a dor.** `slime-pain.cs:30-32`: a conta usa a hora do Windows e nunca anda para trás. Se o relógio for corrigido para trás, a dor para de passar até ele alcançar a hora antiga ou o programa reabrir. **Leitura.**
- **Duas lembranças no mesmo instante se sobrescrevem.** `cerebro/assuntos.py:103` e `:111` usam só a hora como chave, sem a checagem que `anotar` tem. O relógio repetiu valores em leituras seguidas, mas 300 gravações reais não colidiram. **Suspeita.**
- **Erro de disco tratado como banco estragado.** `cerebro/banco.py:57-60`: qualquer erro que não diga `locked`, inclusive falha passageira de leitura, troca o banco pela cópia. **Suspeita.**

## O erro antigo de `File.Replace`

`%TEMP%\slime-err.log` tem uma só entrada, de 28/12 às 15:39: `[Update-SlimeMind] … "Replace" … "Não foi possível remover o arquivo a ser substituído."`

**Causa provável:** outro programa (antivírus, indexador ou editor) segurou por um instante um dos arquivos salvos ali. Na época eram `vida.txt`, `placar.txt`, `revisao.txt` e `docs\medidas.md`; o log não diz qual. A mensagem corresponde ao erro 1175 do Windows. **Suspeita:** não consegui provocar esse código. Um arquivo aberto por outro programa sem permitir exclusão dá outro erro, 0x80070020, e somente leitura dá 0x80070005.

**Situação hoje:** naquele dia `Write-SlimeFile` não tentava de novo. As dez tentativas entraram em 29/12 (`b1402e1`), e o erro não reapareceu no log. O original não se perde nesse erro.

**O que falta:**

- pôr o caminho do arquivo na mensagem de erro de `Write-SlimeFile`;
- resolver o item 8, para uma falha não se repetir a cada segundo;
- tentar de novo também no C#, que falha na primeira: `slime-night.cs:214`, `slime-senses.cs:311` e `:315`, `slime-soul.cs:203`;
- não apagar o temporário no `finally` quando o destino não existir. Pela documentação do Windows, no erro 1176 o original pode já ter saído, e o temporário seria a única cópia.

## O que não foi verificado

O programa inteiro, com janelas e os dois Slimes juntos, não foi executado. Os itens marcados como leitura merecem um teste antes da correção.
