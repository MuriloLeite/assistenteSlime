# Estado atual do Slime (29/12/2026)

Branch `segundo-slime`, commit `e24ee1a`. Tudo aqui vem da **leitura do código**. Não rodei o Slime nem a suíte, não li dados da pessoa e não alterei código. Onde escrevo "confirmado no código", segui o caminho de ponta a ponta. Onde é estimativa, digo.

## 1. Resumo

A base é rica: dois corpos, mente local, casa, horta, memória, modelo local. Mas várias novidades recentes **não se ligam até o fim**, e os testes passam porque chamam as funções direto, pulando o trecho quebrado.

| # | Problema | Efeito |
|---|---|---|
| 1 | A escolha do modelo dentro de casa é descartada duas vezes | Em casa vale só o sorteio por gosto |
| 2 | `memorias limpar` apaga a mente **antes** de pedir confirmação | Perda de dados |
| 3 | O sono causado por comida e chão é sobrescrito em até 1 s | O "efeito secreto" no sono não existe |
| 4 | O embaralhamento do quarto não acontece depois de reiniciar | Os objetos mudam de efeito entre sessões |
| 5 | Ações escolhidas na tela quase não geram sensação registrada | O modelo não aprende o que cada gesto faz |
| 6 | Desligar `computador`/`assuntos`, `dorme` e limpar memórias não chegam ao segundo | Privacidade e controle |

## 2. O que eles percebem

- **Tela:** texto visível da janela em uso, se estiver na mesma tela. Perto lê, longe vira `▒` (`slime-context.ps1:297-318`). Ligado por padrão (`slime.ps1:193`), com lista de bloqueio. Fica em memória; dele sai um assunto de até 5 palavras.
- **Pessoa:** teclado/mouse ativos ou parados, tipo de janela (planilha, vídeo, reunião, código), erros, bateria, downloads, o que se digita no chat.
- **Corpo:** fome, sono, humor, sete impulsos da mente, roupa, calor e bateria da máquina, "sensação do chão" em três faixas da tela (`slime-context.ps1:576-593`).
- **O outro:** lado, gesto, se dorme, a última fala espontânea e os sinais de luz, a até 600 px (`slime-pair.ps1:138-170`).

## 3. O que eles fazem

- **Mente (`slime-mind.cs`)** escolhe atos, movimentos, ir para casa ou explorar. Agora pesa o que sentiu; o reflexo de ir para casa em sono/fome/cansaço altos continua.
- **Modelo local (`cerebro/espontaneo.py`)** recebe o estado e devolve vontade, até 4 passos (gestos, lugares, aparência, sinais) e, às vezes, uma frase de até 90 caracteres.
- **Só pensa quando algo acontece:** volta, pausa longa, noite ou texto novo na tela (`slime-context.ps1:522-526`). Com a pessoa parada há 5 min ou mais, não pensa (`slime-context.ps1:504`). Não há iniciativa do modelo por tédio ou curiosidade.
- **Em casa:** horta, cozinha, bancada, computador, quarto de objetos, cama, janela, tapete, planta, comer, deixar comida para o outro.
- **Obras e movimentos:** propõe objeto em blocos (só com Claude) e movimento novo a cada 4 h.

## 4. O que lembram e aprendem

| Onde | O quê | Dura |
|---|---|---|
| `vida.txt` | mente: impulsos, hábitos, associações, genoma, semente | permanente |
| banco, `fatos` | o que a pessoa contou | permanente |
| banco, `vivi:` | conversas locais e episódios (máx. 400) | permanente |
| banco, `efeito:` | média do que cada ação fez no corpo | permanente |
| banco, `assunto:` | temas vistos na tela | 30 dias |
| `estado.txt` | gosto da casa, caderno do quarto, obras, horta | permanente |
| processo | últimas 24 lembranças e 8 mensagens de conversa | até fechar |
| rede do instinto | previsões treinadas na tomada | ainda "Sem rede" (`docs/medidas.md`) |

Só a conversa **local** vira lembrança (`cerebro/__main__.py:101`). Pelo Claude, nada entra em `vivi:`.

## 5. Corpo, casa e relação

- **Corpo:** gelatina em pixel art, cores, chapéus, enfeites, formas por XP, física de queda, parede e teto.
- **Casa:** uma só, desenhada pelo primeiro; beliche com uma cama para cada um; cada um tem horta, geladeira e gostos próprios, e o convidado aparece copiado por `em-casa.txt`.
- **Relação:** colidem (memória compartilhada; o primeiro calcula), veem gestos, ouvem falas, chamam um ao outro (`chama.txt`), trocam comida (`presente.txt`), piscam sinais. **Dentro de casa não se percebem:** o estado enviado ali não tem o campo `outro` (`slime-home.ps1:696-698`).

## 6. Defeitos confirmados no código

### 6.1 O modelo não escolhe dentro de casa

Duas travas independentes:

1. `Update-SlimeHomeThought` envia o pedido sem marcar `$context.asked` (`slime-home.ps1:691-700`). `Receive-SlimeImpulse` descarta toda resposta sem essa marca (`slime-context.ps1:614`). O único lugar que a preenche é o pensamento na tela (`slime-context.ps1:548`), e esconder a apaga (`slime-context.ps1:470` chama `Stop-SlimePlan`).
2. O PowerShell avisa `escondido=true` quando ele entra em casa (`slime-brain.ps1:399-400`), e o Python ignora todo pedido `espontaneo` nesse estado (`cerebro/__main__.py:110`).

Logo, `Receive-SlimeHomeChoice` nunca roda em uso real. Por que o teste passa: `tests/Test-Context.ps1:251-254` roda logo depois de outros testes deixarem `$context.asked` preenchido e não passa pelo Python.

### 6.2 `memorias limpar` apaga antes de confirmar

`Run-Cmd` chama `Invoke-SlimeMindCommand` (`slime.ps1:858`) antes do cérebro (`slime.ps1:860`). O padrão em `slime-mind.ps1:554` aceita `memorias limpar` sem `sim` e apaga `vida.txt`, diário, cópias, momentos, rotina e instinto. Só então aparece "Confirme com: memorias limpar sim". `tests/Test-Brain.ps1:137` confere só o lado do cérebro; `tests/Test-Mind.ps1:424` até exige que a mente seja apagada.

### 6.3 Sono de comida e chão não tem efeito

`Update-SlimeGround` e `Complete-SlimeFoodSecret` somam em `$q.sleepy` (`slime-context.ps1:590`, `slime-home.ps1:303`). Logo depois, todo segundo, `slime.ps1:1042` faz `$q.sleepy = Get-SlimeSleepy $mind ...`, que devolve `100 * $mind.S` (`slime-context.ps1:279`). Humor e tédio persistem; sono não. Ele ainda grava a lembrança "comi X e fiquei com sono", que passa a ser falsa.

Além disso, o efeito `casa:comer` manda ao Python só a fome (`slime-home.ps1:317`), sem sono nem humor.

### 6.4 Quarto embaralhado só em algumas sessões

`slime.ps1:218` cria o quarto ao carregar o estado, se já houver caderno. A mente só é criada em `slime.ps1:1069`. Ali `$mind` é nulo, então `Reshuffle` (`slime-quarto.ps1:15`) não roda e o quarto fica em cache. Resultado: na primeira sessão os efeitos são os embaralhados; depois de reiniciar, voltam os do JSON. O que ele aprendeu passa a parecer errado, e todos os Slimes ficam com o mesmo mundo.

### 6.5 Ações na tela quase não viram aprendizado

- `Start-SlimeDoing`, que guarda os impulsos antes da ação, **não é chamada em lugar nenhum** fora de `tests/Test-Context.ps1`.
- `Step-SlimePlan` monta o registro sem o campo `x` (`slime-context.ps1:208-210`). Então `tedio`, `curiosidade`, `cansaco`, `contato` e `receio` nunca são enviados para os passos do modelo, embora `Practice` mude justamente esses valores. Restam fome, sono e humor, que quase não mudam em segundos: a tendência é registrar "não senti diferença".
- Os atos que a mente escolhe (`slime-mind.ps1:264`) não mandam `efeito` nenhum ao Python.

As atividades da casa mandam os impulsos corretamente (`slime-home.ps1:48-51`).

### 6.6 O segundo não recebe parte dos controles

- `dormindo` não está na lista sincronizada (`slime-pair.ps1:177-183`).
- Comandos do chat são gravados como `Comando`, que o segundo não lê (`slime-chat.ps1:36` e `:23`). Assim, `computador off`, `assuntos off`, `proibir pesquisa`, `dorme` e `memorias limpar sim` valem só para o primeiro.
- Com internet e privacidade aberta, o segundo continua pesquisando na Wikipédia mesmo depois de `computador off`.
- "Apagado. Não sei mais nada sobre você" não é verdade: banco e mente em `perfis\2` ficam.

### 6.7 Não há como dar comida na tela

`Spawn-Fruit` (`slime.ps1:998`) não tem nenhum chamador nos `slime*.ps1`. A entrega automática foi retirada de `Tick-Assistant` e nada a substituiu. Comer agora só acontece em casa, da própria geladeira. A lógica de arrastar a fruta, o dividir com o outro e o texto "Comida na tela: arraste até o Slime" ficaram órfãos.

## 7. Contradições com a ideia ("sem ações nem falas prontas, só o que viveu")

- **Caminho do Claude:** `cerebro/identidade.md` dita valores, tom e proibições; manda dizer que é um modelo da Anthropic (linha 14) e usar `criar_lembrete` (linha 16), ferramenta que não existe (`cerebro/conversa.py`, `BASICAS`). Esse caminho também não recebe corpo, tela nem lembranças vividas.
- **Frases prontas que restam:** avisos de bateria, download, nível, "Efeito passou", "Estou dormindo. Use acorda.", "Pensei demais hoje.", "Pensei em ter X em casa".
- **Mundo escrito por nós:** cinco sensações de chão, três valores por efeito de comida, lista fixa de oito desejos de obra, gatilhos fixos de comentário. O que varia por vida é o sorteio, não o conteúdo.
- **Sorteios que decidem por ele:** na casa (hoje sempre, ver 6.1), em `Next-State` sem mente e na vontade de falar (`falar` de 0 a 10 vira probabilidade).
- **A pessoa ainda manda na aparência** (`cor`, `chapeu`, `acessorio`, `forma`, guarda-roupa). `chapeu automatico` e a opção "Automático" agora significam nada na cabeça, porque `$q.cap = 0` (`slime.ps1:1034`).
- **XP e formas desbloqueáveis** são um sistema de jogo, separado do que ele aprende.
- **README desatualizado:** cita `slime-twin.ps1`, que não existe (linha 21), e o comando `personalidade`, removido (linha 87). Sobrou `Personality` em `slime-mind.cs:346` e `:1067`.

## 8. Frágil ou incompleto

- **Contexto do modelo (estimativa, não medida):** o pedido de decisão leva o estado e cerca de 50 ações descritas. Pode chegar perto de `num_ctx` 4096 (`cerebro/local.py`, função `conversar`); se passar, o Ollama corta o começo sem avisar, justamente as instruções.
- **Dois processos, um Ollama** com `OLLAMA_NUM_PARALLEL=1`: um espera o outro, e o pensamento espontâneo divide a fila com a conversa (comentário em `cerebro/__main__.py`).
- **Passos sugeridos durante um plano** viram "proposta" que só é usada se a mente escolher explorar, e com 50% de chance (`slime-context.ps1:245-253`).
- **Presente de comida:** se a geladeira do outro estiver cheia, a comida some (`slime-workshop.cs:128-130`). Ler e apagar `presente.txt` pode perder uma linha gravada no meio.
- **`não guarda isso`** não impede o chat de ir para `chat.txt` e `decisoes.txt` (`slime-brain.ps1:508-511`).
- **`docs/medidas.md` é reescrito pelo app** (`slime-instinct.ps1:10`); por isso aparece modificado no git.
- **`proxima-versao/`** guarda uma cópia antiga de boa parte do código e dos testes, o que confunde buscas e manutenção.

## 9. Ligações que parecem certas (pela leitura)

- Efeitos das atividades da casa → `assuntos.sentir` → "já fiz: ..." na próxima decisão.
- Conversa local → `vivi:` → volta no `lembro` e no prompt.
- Aparência, sinais de luz e nomes de passos batem entre Python e PowerShell.
- Troca de comida: os caminhos de saída e entrada dos dois perfis se cruzam corretamente.
- Episódios de batida, gesto e fala do outro chegam ao Python.

## 10. Conferido só por teste, ou sem registro de ter sido visto

Não tenho como saber o que o dono já viu. Não encontrei registro de observação ao vivo para:

- camas separadas e o desenho do convidado na casa;
- colisão depois da última correção;
- troca de comida, sinais de luz, chamar para ir junto;
- chão com sensações e efeito secreto das comidas;
- as quatro coisas novas do quarto e o embaralhamento por vida;
- pensamento dentro de casa (pelo item 6.1, nunca pode ter funcionado);
- escolha sem tabela de "para que serve cada ação": não se sabe se o resultado ainda parece vivo.

`docs/pendencias.md` marca várias etapas como "falta ver ao vivo". A resistência de 48 h e as três semanas do instinto seguem pendentes.

## 11. Riscos

1. **Perder a vida dele** com um comando de limpar sem confirmação (6.2).
2. **Acreditar que algo está vivo quando não está:** testes unitários verdes com ligações mortas. Vale um teste por mensagem que passe pelo caminho real, PowerShell → Python → resposta.
3. **Aprendizado enviesado:** "não senti diferença" em quase tudo e lembranças falsas de sono empurram o modelo para decisões sem base.
4. **Privacidade:** controles que só valem em um dos dois, com leitura de tela ligada por padrão.
5. **Custo na máquina:** dois PowerShell, dois Python e um modelo de 4B; o efeito das mudanças recentes não foi medido.

## 12. Ordem sugerida de correção

1. Item 6.2 (perda de dados).
2. Item 6.6 (controles do segundo).
3. Itens 6.1, 6.5, 6.3 e 6.4 (o que torna o aprendizado real).
4. Decidir o que fazer com a comida na tela e com `identidade.md`.
