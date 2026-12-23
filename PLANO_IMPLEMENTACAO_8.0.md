# Slime 8.0 — Plano de implementação

> **Para quem for executar:** usar `subagent-driven-development` ou `executing-plans`, uma tarefa por vez. Marcar os passos com `- [x]`.

**Objetivo:** construir a 8.0 descrita no [plano master](PLANO_MASTER_8.0_VIDA_PROPRIA.md) em 8 fases que funcionam sozinhas, sem quebrar o Slime atual.

**Arquitetura:** o corpo (PowerShell + C#) continua dono da tela, das tarefas e dos lembretes. Um segundo processo, o cérebro (Python), cuida de memória, Claude e internet. Os dois conversam por canais locais do Windows, e o cérebro só manda *intenções*.

**Tecnologia:** PowerShell 5.1, WPF, C# 5 compilado na abertura, Python 3.14, SQLite, API do Claude (**só Haiku 5.5**, decisão sua).

**Situação:** plano revisado em 23/12/2026. Nenhuma tarefa iniciada.

## Sumário

1. [Mapa das fases](#1-mapa-das-fases)
2. [Antes de começar](#2-antes-de-começar)
3. [Regras que valem para todas as tarefas](#3-regras-que-valem-para-todas-as-tarefas)
4. [Arquivos](#4-arquivos)
5. [Contratos compartilhados](#5-contratos-compartilhados)
6. Fases: [0 Alicerce](#fase-0--alicerce) · [2 Razão](#fase-2--razão) · [3 Trabalho](#fase-3--trabalho) · [1 Instinto](#fase-1--instinto) · [4 Curiosidade](#fase-4--curiosidade) · [5 Autonomia](#fase-5--autonomia) · [6 Sonho e evolução](#fase-6--sonho-e-evolução) · [7 Presença](#fase-7--presença)
7. [O que mais pode dar errado](#o-que-mais-pode-dar-errado)
8. [Cobertura do plano master](#cobertura-do-plano-master)
9. [Resultado da revisão](#resultado-da-revisão)

---

## 1. Mapa das fases

Na ordem de execução. Os números são os do plano master.

| Ordem | Fase | O que você percebe | Tarefas | Precisa de | Decisão sua antes |
|---|---|---|---|---|---|
| 1 | **0 Alicerce** | quase nada: ele explica cada decisão e começa a guardar experiência | 7 | — | Python (nº 4) |
| 2 | **2 Razão** | conversa, lembra, avisa quando o Claude Code termina | 8 | 0 | privacidade, teto e conta na API (nº 1 e 2; **modelo já decidido: Haiku**) |
| 3 | **3 Trabalho** | opina, prepara reunião, revisa a semana | 6 | 2 | pastas (nº 3) |
| 4 | **1 Instinto** | acerta melhor a hora de falar e agir | 6 | 0 | — |
| 5 | **4 Curiosidade** | pesquisa sozinho, reage ao clima, vigia assuntos | 5 | 2 | ligar a internet |
| 6 | **5 Autonomia** | age com o seu sim, tem projetos próprios | 7 | 2, 3, 4 | concessões, integração (nº 5) |
| 7 | **6 Sonho e evolução** | sonha, inventa movimentos, tem linhagem | 6 | 1, 2 | aprovar cada movimento |
| 8 | **7 Presença** | rosto contínuo, hesita, aponta, viaja de computador | 5 | 1, 2, 6 | voz, se quiser |

**Primeiro resultado visível:** a tarefa 2.1 (avisos do Claude Code) não usa Python, API nem internet. Pode ser feita antes de tudo.

**Esperas que nenhum esforço encurta:**

| Espera | Motivo |
|---|---|
| 7 dias completos de momentos gravados | o instinto precisa vencer a 7.0 em dias que não viu |
| 30 casos avaliados por você | medem se as opiniões prestam |
| 10 aprovações seguidas do mesmo tipo | só então ele pode pedir confiança |

---

## 2. Antes de começar

### Já conferido nesta máquina

| Dúvida | Resultado |
|---|---|
| Canal local entre PowerShell 5.1 e Python, sem biblioteca extra | funciona: 500 idas e voltas em 59 ms, pior caso 4 ms |
| Fechar o canal encerra o Python | sim, sozinho |
| O C# do canal compila junto com o atual | sim, sem referência nova |
| Busca por palavra ignorando acento no SQLite | funciona |
| Busca por significado (onnxruntime) no Python 3.14 | há versão estável, 1.32.0. **Resolve a pendência da fase 4 do master** |
| Criar ambiente isolado do Python | funciona |
| Programa `claude` no terminal | não encontrado; só a tarefa 5.5 precisa |

### Preparação

- [x] **P1. Ponto de retorno.** Todo o trabalho desde a versão 7.0 está sem commit. Antes de cada fase, copiar a pasta do projeto, sem `cerebro\.venv`, para `C:\dev\assistenteVirtual\_retorno\fase-N\`. Commit só quando você pedir.
- [x] **P2. Linha de base.** Rodar a suíte completa e medir o processador do Slime por 60 s, parado e andando. Anotar em `docs\medidas.md`; as fases comparam com esses números.
- [x] **P3. Decisão nº 4 do master** (cérebro em Python): a fase 0 parte dela.

---

## 3. Regras que valem para todas as tarefas

**Produto**
- Nunca persegue o mouse. Fechar fecha na hora. Escondido não reaparece sozinho.
- Tom adulto e seco: sem diminutivo, culpa ou cobrança; pouca exclamação.
- O Slime só usa `claude-haiku-5-5`. Opus e Sonnet não aparecem no código, nem como reserva em falha.
- Tudo novo vem desligado: `claude off`, `internet off`, privacidade `fechado`.
- Sem captura de tela, câmera ou microfone. Título de janela nunca é gravado nem enviado.
- Sem o cérebro, ele se comporta como a 7.0.

**Código**
- `.ps1` e `.cs`: UTF-8 com BOM, fim de linha CRLF. C# 5 no máximo. `.py` e `.md`: UTF-8 sem BOM.
- PowerShell não diferencia maiúsculas; em contas decimais, usar `0.0`, nunca `0`.
- Nada que espere rede, disco lento ou outro processo roda no laço de desenho.
- **Um dono por arquivo:** só o corpo grava `estado.txt`, `lembretes.txt`, `notas.txt`, `vida.txt`, `diario.txt`. Só o cérebro grava `vida.db`. Quem precisa mudar o que é do outro, pede.
- Dependência nova só na fase que a usa, com versão fixa.
- Funções do corpo em inglês, como hoje. Módulos do cérebro em português, por ser parte nova.

**Desempenho**
- Corpo: no máximo 1 ponto percentual de um núcleo acima da linha de base.
- Cérebro parado: menos de 0,5% de um núcleo e 80 MB antes da fase 4.
- Treino: só ausente há 10 minutos, na tomada, prioridade baixa, até 10 minutos por noite.

**Como fechar uma tarefa**
1. O teste novo falha antes e passa depois.
2. Os testes do módulo passam.
3. No fim da fase: suíte inteira, 20 s do Slime real sem `slime-err.log` novo, medição P2 repetida, README atualizado.
4. Chamada paga em teste só com o seu sim. O padrão é o Claude de mentira (tarefa 2.3).

**Comandos de verificação**

```powershell
powershell -STA -NoProfile -ExecutionPolicy Bypass -File tests\Test-Slime.ps1
```
```powershell
python -m unittest discover -s tests\cerebro
```

Esperado: `Tudo certo` no primeiro e `OK` no segundo.

---

## 4. Arquivos

### Novos no corpo

| Arquivo | Responsabilidade | Fase |
|---|---|---|
| `slime-senses.cs` | mede os sentidos, monta o estado de 48 números, grava momentos | 0 |
| `slime-channel.cs` | canal com o cérebro, em linha separada do desenho | 0 |
| `slime-brain.ps1` | inicia e encerra o cérebro, recebe intenções, comandos novos | 0 |
| `slime-avisa.ps1` | chamado pelo Claude Code; deixa um aviso na caixa | 2 |
| `slime-caixa.ps1` | lê a caixa e transforma avisos em fala, sem o cérebro | 2 |
| `slime-instinct.cs` | rede neural, treino, gravação | 1 |
| `slime-instinct.ps1` | trava, placar, treino noturno, janela `cérebro` | 1 |
| `slime-dream.cs` | cinco redes do mundo, discordância, imaginação | 6 |
| `slime-acts.ps1` | executa movimentos aprendidos | 6 |
| `slime-soul.ps1` | exporta e importa a vida dele | 7 |

### Novos no cérebro (`cerebro\`)

| Arquivo | Responsabilidade | Fase |
|---|---|---|
| `__main__.py`, `canal.py`, `nucleo.py` | início, canal, laço principal e fila de trabalho | 0 |
| `banco.py` | tabelas, migração, cópias | 0 |
| `portao.py` | permissão, registro e desfazer | 0 |
| `filtro.py`, `energia.py`, `claude.py` | segredos, orçamento, chamadas | 2 |
| `identidade.md`, `conversa.py`, `fatos.py`, `noite.py` | quem ele é, conversa, memória, consolidação | 2 |
| `opiniao.py`, `trabalho.py`, `arquivos.py` | opiniões, tarefas e reuniões, pastas e git | 3 |
| `pesquisa.py`, `vigias.py`, `clima.py`, `significado.py` | internet e busca por significado | 4 |
| `acoes.py`, `servidor_mcp.py`, `delegar.py`, `projetos.py`, `experimentos.py` | autonomia | 5 |
| `movimentos.py`, `capitulos.py` | movimentos inventados, autobiografia | 6 e 7 |

Dados em `cerebro\dados\` (fora do git): `vida.db`, `copias\`, `caixa\`, `momentos\`, `redes\`, `config.json`.

### Alterados

| Arquivo | Onde | Por quê |
|---|---|---|
| `slime.ps1` | `Run-Cmd`, `Tick-Assistant`, `Initialize-SlimeMind`, bloco `finally` | comandos, leitura do canal, início e fim |
| `slime-mind.ps1` | `Update-SlimeMind`, `Invoke-SlimeWill`, `Test-SlimeSpeech`, `Get-SlimeWhy` | sentidos, instinto, monólogo |
| `slime-mind.cs` | `Reward`, `Decide`, `MaySpeak` | expor recompensa; aceitar palpite do instinto |
| `tests\Test-Slime.ps1` | `New-SlimeCopy` | copiar `cerebro\` nos casos que precisam |
| `.gitignore`, `README.md` | — | dados, ambiente, contrato de privacidade |

---

## 5. Contratos compartilhados

Fixados aqui porque várias fases dependem deles. Mudou um, muda a versão.

### 5.1 Estado: 48 números, versão 1

Todos entre −1 e 1. Montado por `SlimeSenses.State()`.

| Posição | Conteúdo |
|---|---|
| 0–1 | hora do dia, em círculo |
| 2–3 | dia da semana, em círculo |
| 4–10 | os 7 impulsos |
| 11–13 | humor, excitação, energia |
| 14–20 | categoria da janela: código, documento, planilha, vídeo, reunião, conversa, outra |
| 21–22 | digitando agora; parte dos últimos 60 s digitando |
| 23 | tempo sem mexer (0 a 30 min) |
| 24 | trocas de janela em 10 min (até 40) |
| 25–27 | uso do processador; bateria; na tomada |
| 28–31 | ausente; silêncio; foco; escondido |
| 32–33 | gêmeo presente; estágio de vida |
| 34 | tempo desde que você chegou (0 a 4 h) |
| 35–40 | há quanto tempo houve: carinho, arremesso, fruta, comando, fala, fim de reunião |
| 41 | última recompensa |
| 42 | tempo desde o último ato |
| 43–45 | lembretes vencidos; proximidade do próximo; tarefas abertas |
| 46–47 | costuma estar aqui e costuma estar concentrado neste horário |

Observação desligada em `privacidade` vira 0.

### 5.2 Atos: 24 posições

0 a 9: os atos de hoje, na ordem de `SlimeMind.Acts`. 10: descansar. 11: falar. 12 a 23: movimentos aprendidos (fase 6). *Hoje são 10 atos, não 24 como diz o master; as posições livres evitam refazer a rede.*

### 5.3 Situações: 12

Vale a primeira que servir: 0 ausente · 1 mexendo nele · 2 reunião · 3 foco · 4 vídeo · 5 digitando em código · 6 digitando em documento ou planilha · 7 digitando em outra coisa · 8 conversa · 9 lendo código, documento ou planilha · 10 parado há mais de 5 min · 11 outra.

### 5.4 Momento: 64 bytes

Arquivo `cerebro\dados\momentos\AAAA-MM-DD.bin`, só acréscimo, gravado pelo corpo.

| Bytes | Campo |
|---|---|
| 0–7 | data e hora UTC (`Ticks`) |
| 8 | versão (1) |
| 9 | ato (0–23, 255 = nenhum) |
| 10 | recompensa × 100, com sinal; −128 = nenhuma |
| 11 | situação (0–11) |
| 12 | marcas: 1 = falou, 2 = cortado por suspensão, 4 = veio de evento |
| 13–15 | zero |
| 16–63 | estado, cada número × 127, com sinal |

Um a cada 10 s e um por evento: cerca de 0,3 MB por 12 h. Depois de 180 dias, fica 1 em cada 6, preservando os que têm recompensa.

*Diferença do master: momentos ficam em arquivo próprio, não no SQLite. Assim o instinto (C#) funciona mesmo sem Python.*

### 5.5 Mensagens: uma linha de JSON, versão 1

Dois canais de mão única: `<nome>-sentidos` (corpo → cérebro) e `<nome>-intencoes` (volta). Um só, de mão dupla, travaria a leitura do Python.

| Quem | Tipo | Campos |
|---|---|---|
| corpo | `ola` | `v`, `claude`, `internet`, `privacidade`, `dormindo`, `escondido` |
| corpo | `sentido` | `que`, `quando` |
| corpo | `fala` | `id`, `texto`, `modo` (`conversa`, `opiniao`, `decidir`) |
| corpo | `agenda` | tarefas e lembretes atuais, a cada mudança; **fica na máquina** |
| corpo | `reacao` | `id`, `valor` (−1 a 1), `como` |
| corpo | `resposta` | `id`, `sim` (sim ou não a um pedido) |
| corpo | `ajuste` | `chave`, `valor` |
| cérebro | `pronto` | `v`, `energia` (0 a 1) |
| cérebro | `intencao` | `id`, `quer`, `texto`, `urgencia` (0 a 1), `validade` (s), `porque` |
| cérebro | `pensando` | `id`, `ligado` |
| cérebro | `pagina` | `titulo`, `texto` |
| cérebro | `pedido` | `id`, `acao`, `alvo`, `detalhe`, `validade` (600 s) |

`quer` aceita: `responder`, `comentar`, `avisar`, `criar_lembrete`, `mover_tarefa`, `ato`. Linha inválida ou acima de 64 KB é descartada e registrada. Tipo desconhecido é ignorado.

### 5.6 Banco, versão 1

Datas em UTC, texto ISO. `PRAGMA user_version` guarda a versão.

| Tabela | Colunas |
|---|---|
| `fatos` | id, texto, assunto, origem (`disse`, `deduzi`, `fora`), certeza, vezes, desde, ate, usado_em |
| `fatos_busca` | FTS5 sobre `texto`, sem acento |
| `opinioes` | id, tese, motivo, faria, certeza, assunto, como_conferir, conferir_em, resultado, util |
| `projetos` | id, dono (`voce`, `ele`), nome, objetivo, situacao, prazo, avancou_em |
| `experimentos` | id, hipotese, jeito_a, jeito_b, medida, inicio, fim, placar_a, placar_b, conclusao |
| `habilidades` | id, nome, passos (JSON), posicao (12–23), situacao, nota |
| `acoes` | id, quando, nome, alvo, nivel, porque, autorizou, desfazer (JSON), resultado |
| `envios` | id, quando, tipo, modelo, corpo, tokens_entrada, tokens_saida, tokens_cache, buscas, custo |
| `concessoes` | id, acao, alvo, desde, suspensa_em |
| `monologo` | id, quando, vi, esperava, quis, fiz, porque |
| `conversas` | id, inicio, fim, mensagens (JSON) |

### 5.7 Portão

```python
Portao.decidir(acao: str, alvo: str, nivel: int, de_fora: bool) -> str
# "livre" | "avisar" | "perguntar" | "negar"
```

| Situação | Resposta |
|---|---|
| `dorme` ativo e ação sai do cérebro | negar |
| ação não registrada | negar |
| nível 0 | livre |
| nível 1 | livre se a chave correspondente estiver ligada; senão negar |
| nível 2 | avisar; **perguntar** se nasceu de texto de fora ou se ele está escondido |
| nível 3 | perguntar; `livre` só com concessão ativa e sem texto de fora |

Quem pede é o código da ferramenta. O modelo não tem como chamar o portão nem dizer que já foi autorizado.

---

# FASE 0 — Alicerce

**Entrega:** dois processos conversando, experiência sendo gravada e decisões explicáveis, sem mudança no comportamento.

### Tarefa 0.1 — Sentidos que não dependem de quadros

**Por que existe:** a revisão achou um defeito. Escondido, ele para de contar quadros, mas `Update-SlimeMind` mede digitação e ociosidade em quadros. Resultado: enquanto escondido, "digitando" pode ficar congelado em verdadeiro e estragar o que ele aprende.

**Arquivos:** criar `slime-senses.cs`; alterar `slime-mind.ps1` (`Update-SlimeMind`), `slime.ps1` (`Tick-Assistant`), `slime-test.ps1`, `tests\Test-Slime.ps1`.

**Produz:** `SlimeSenses.Tick(double seconds, bool keyDown, string ctx)`, propriedades `Typing` (tecla nos últimos 10 s), `TypingShare`, `IdleSeconds`, `Switches`, `Cpu`. Ociosidade vem de `SlimeIdle.Seconds()`; processador, de `GetSystemTimes`.

- [x] Teste: passo forçado `hidetyping` digita, esconde, avança 20 s em `SlimeSenses` e espera `Typing = false`.
- [x] Amostrar tecla também no laço que já roda escondido (a cada 64 ms), antes do retorno antecipado, respeitando `observeTyping`. Uma vez por segundo perderia toques rápidos.
- [x] Trocar as duas contas por quadros em `Update-SlimeMind`.
- [x] `Test-Mind.ps1` continua passando.

### Tarefa 0.2 — Estado e momentos

**Arquivos:** `slime-senses.cs`; `slime-mind.cs` (`Reward` passa a guardar `LastReward` e `LastRewardAt`); `slime-mind.ps1`; criar `tests\Test-Senses.ps1`.

**Produz:** `double[] SlimeSenses.State(SlimeMind m, SlimeContext c)`, `int Situation()`, `SlimeMoments.Append(...)`, `SlimeMoment[] SlimeMoments.Read(string path)`, `SlimeMoments.Thin(string folder, DateTime today)`. `SlimeContext` reúne o que vem do corpo: silêncio, foco, escondido, bateria, lembretes, tarefas.

- [x] Testes: `estado tem 48 valores entre -1 e 1`, inclusive com mente nova, NaN e suspensão de 3 dias; `cada situação sai na prioridade certa` (12 casos); `gravar e ler devolve o mesmo, com erro até 1/127`.
- [x] Teste: arquivo com 30 bytes sobrando no fim lê os registros inteiros, e a gravação seguinte alinha.
- [x] Teste: `Thin` nunca remove momento com recompensa.
- [x] Gravar a cada 10 s e por evento, no `$assistantTimer`. Falha de disco registra erro e não para nada.
- [x] `memorias limpar` apaga também `momentos\`.

**Decisões tomadas ao executar 0.1 e 0.2:**
- "Parado há mais de 5 min" nunca apareceria, porque a partir de 5 min ele conta como ausente; a situação 10 passou a ser parado há mais de 60 s.
- A marca 8 do momento significa "já reduzido", para a limpeza não encolher o mesmo arquivo duas vezes.
- Sem commits e sem branch: o trabalho anterior está sem commit e você não pediu; o retorno é a cópia em `_retorno\fase-0`.

### Tarefa 0.3 — Canal e processo do cérebro

**Arquivos:** criar `slime-channel.cs`, `slime-brain.ps1`, `cerebro\__main__.py`, `cerebro\canal.py`, `cerebro\nucleo.py`, `tests\Test-Brain.ps1`, `tests\cerebro\test_canal.py`; alterar `slime.ps1`, `tests\Test-Slime.ps1`, `.gitignore`.

**Produz (corpo):** `SlimeChannel(string name)`, `bool Send(string json)`, `bool TryRead(out string json)`, `bool Alive`, `Dispose()`. `Start-SlimeBrain`, `Stop-SlimeBrain`, `Send-Brain([hashtable]$message)`, `Update-SlimeBrain` (1 vez por segundo).

**Produz (cérebro):** `Canal.enviar(tipo, **campos)`, `Canal.ler() -> Iterator[dict]`, `Nucleo.registrar(tipo, funcao)`, `Nucleo.trabalhar(funcao)`.

Decisões:
- Nome do canal com identificador aleatório a cada abertura; acesso só para o seu usuário.
- Leitura e escrita em linhas de execução próprias, com fila de até 200 mensagens. Fila cheia descarta a mais antiga que não seja `fala` ou `resposta`.
- Início: `cerebro\.venv\Scripts\python.exe` se existir; senão `python`. O atalho falso da Microsoft Store não conta: precisa responder à versão 3.11 ou maior em 5 s, sem segurar a abertura.
- Até 3 reinícios por hora. Depois, desiste até a próxima abertura e anota no diário.
- Uma linha para ler e uma para trabalhar: um pedido lento não impede `dorme` de ser ouvido.

- [x] Testes em Python: acento e emoji vão e voltam; linha inválida, gigante e tipo desconhecido não derrubam; fim do canal encerra em até 2 s.
- [x] Testes em PowerShell com os dois processos: responde a `ola`; matar o Python faz reiniciar; na 4ª queda não reinicia; matar o corpo à força encerra o Python em até 5 s.
- [x] Teste: sem a pasta `cerebro\`, a suíte atual passa igual.
- [x] Teste de caos: Python parado por 10 s sem ler não muda o tempo entre quadros (pior quadro até 5 ms acima da base).
- [x] No `finally`, encerrar antes de soltar a trava. Fechar não pode demorar mais de 1 s.

### Tarefa 0.4 — Banco e cópias

**Arquivos:** criar `cerebro\banco.py`, `tests\cerebro\test_banco.py`.

**Produz:** `Banco(pasta)`, `.executar(sql, params)`, `.copiar(hoje)`, `.apagar_fato(id)`.

- [x] Testes: cria a versão 1; banco de versão **maior** que a conhecida não é tocado e o cérebro avisa; migração que falha no meio volta ao estado anterior.
- [x] Teste: arquivo corrompido vira `vida.corrompida-<data>.db`, a cópia mais recente assume e ele conta que perdeu um dia. Sem cópia, começa vazio.
- [x] Teste: `apagar_fato` remove da tabela, da busca e das 7 cópias.
- [x] Cópia diária pelo recurso próprio do SQLite, na primeira ociosidade do dia; guarda 7.

### Tarefa 0.5 — Portão, registro e `dorme`

**Arquivos:** criar `cerebro\portao.py`, `tests\cerebro\test_portao.py`; alterar `slime-brain.ps1`.

**Produz:** `Portao.decidir` (5.7), `Portao.registrar(...) -> int`, `Portao.desfazer(id=None)`, `Portao.dormir(ligado)`.

- [x] Testar cada linha da tabela 5.7, mais: exceção dentro do portão responde `negar`.
- [x] As chaves (`claude`, `internet`, `privacidade`, `dormindo`) ficam em `estado.txt`, do corpo, e chegam ao cérebro por `ola` e `ajuste`. Assim `dorme` sobrevive a reinício. `acorda` desfaz.
- [x] `dorme` funciona com o cérebro ocupado ou travado: o corpo o encerra se não confirmar em 2 s e o reinicia dormindo.

### Tarefa 0.6 — Ciclo de pensamento e monólogo

**Arquivos:** alterar `cerebro\nucleo.py`, `slime-brain.ps1`, `slime-mind.ps1` (`Get-SlimeWhy`); criar `tests\cerebro\test_ciclo.py`.

**Produz:** `Nucleo.ciclo(sentido) -> dict | None`: escolhe **um** candidato por vez, por prioridade: pedido seu, prazo, impulso, diferença. Fila de intenções no corpo com `Receive-SlimeIntention`.

O corpo entrega uma intenção só quando `Test-SlimeSpeech` permite. Vencida, some. `responder` tem a prioridade de um comando. Com ele escondido, só `avisar` passa, pela notificação do Windows.

- [x] Testes: comentário com validade de 600 s some após 601 s; dois candidatos viram um; falar durante o foco não acontece.
- [x] Toda intenção entregue, segurada ou vencida gera linha no monólogo com o motivo real.
- [x] `por que` mostra a última linha; sem cérebro, responde como hoje.

**Decisões tomadas ao executar 0.3 a 0.6:**
- A versão do Python não é testada antes de iniciar: se for antiga ou for o atalho da Loja, o processo sai, conta como queda e o Slime desiste na quarta.
- "Python parado não muda o quadro" foi testado medindo o envio (500 mensagens sem leitor), não o tempo de quadro.
- Nenhum impulso está registrado no ciclo ainda: o monólogo só enche a partir das próximas fases.

### Tarefa 0.7 — Fechamento da fase

- [x] README: arquivos novos, `dorme` e `acorda`.
- [ ] Resistência: 2 h em cópia de teste, memória do cérebro estável (até 5 MB de crescimento).
- [ ] Verificação geral da seção 3.

> **Pronto quando:** matar o cérebro não muda o ritmo dos quadros, fechar encerra os dois, a suíte passa e o processador está dentro do limite.
> **Parar e repensar se:** o canal custar mais de 1% de um núcleo.

---

# FASE 2 — Razão

**Entrega:** ele conversa, lembra e avisa sobre o Claude Code, com gasto e privacidade sob controle.

### Tarefa 2.1 — Avisos do Claude Code

Não depende de nada. **Arquivos:** criar `slime-avisa.ps1`, `slime-caixa.ps1`, `tests\Test-Avisos.ps1`; alterar `Tick-Assistant`, `.gitignore`. Cria a pasta `cerebro\dados\caixa\` se faltar.

**Como funciona:** o Claude Code chama `slime-avisa.ps1`, que grava um arquivo na `caixa\` só com evento, sessão, hora e nome da última pasta. O texto da conversa é jogado fora. O corpo lê a caixa a cada segundo.

| Gancho | Filtro | Reação |
|---|---|---|
| `UserPromptSubmit` | — | marca o início |
| `Stop` | — | se passou de 60 s: "Terminou." e a duração |
| `StopFailure` | — | "O Claude parou com erro." |
| `Notification` | `permission_prompt\|agent_needs_input` | "O Claude está esperando você." |

- [x] Testes: entrada vazia, inválida ou enorme não falha nem demora mais de 2 s; o arquivo gravado não contém o texto enviado; aviso com mais de 10 min é descartado; dez avisos juntos viram uma fala.
- [x] Gancho em segundo plano (`async: true`), chamando `powershell.exe` com `args` e `-NoProfile`.
- [x] Guardar a mediana de duração por pasta; após 5 tarefas, comentar só o que passar do triplo.
- [x] **Com o seu sim:** acrescentar os ganchos em `~\.claude\settings.json`, com cópia antes e sem tocar no que já existe. Testar uma tarefa real no aplicativo: a documentação diz que ganchos rodam nele, mas não cita esse arquivo em particular.

### Tarefa 2.2 — Ambiente, acesso e chaves

**Arquivos:** criar `cerebro\preparar.ps1`, `cerebro\requisitos.txt` (`anthropic==2.25.0`, `keyring==25.7.0`); alterar `slime-brain.ps1`.

- [x] `preparar.ps1` cria `.venv`, instala e confere. Rodar duas vezes não estraga nada; sem internet, explica.
- [x] Acesso, nesta ordem: chave no Cofre de Credenciais, lida por `keyring`; senão, o que o pacote oficial encontrar. **Você digita a chave no seu terminal**; ela nunca passa pelo chat, pelo canal ou por arquivo do projeto. Os avisos sobre a entrada pelo navegador estão na parte 9.4 do master.
- [x] Comandos `claude on/off`, `internet on/off`, `privacidade fechado/resumo/aberto`, testados **antes** do `privacidade janela...` que já existe.
- [x] `claude on` sem acesso responde o que falta. Ligar mostra uma vez o contrato da parte 2 do master.

### Tarefa 2.3 — Chamada segura ao Claude

**Arquivos:** criar `cerebro\filtro.py`, `cerebro\energia.py`, `cerebro\claude.py`, `cerebro\precos.json`, `tests\cerebro\falso.py`, `test_filtro.py`, `test_energia.py`, `test_claude.py`.

**Produz:**
- `filtro.limpar(texto) -> (texto, achados)`; `filtro.arquivo_proibido(caminho) -> bool`
- `Energia.reservar(tipo, estimativa) -> Reserva | None`; `.acertar(reserva, uso)`; `.nivel() -> float`
- `Claude.pedir(tipo, sistema, mensagens, ferramentas=None, esquema=None) -> Resposta`, com `texto`, `dados`, `parou_por`, `custo`
- `Falso`: mesma interface, respostas gravadas, guarda o que recebeu

**Única saída para a API.** Ordem fixa: `dorme` → chave ligada → nível de privacidade → filtro → reserva → envio → registro em `envios` → acerto.

| Regra | Valor |
|---|---|
| Modelo | `claude-haiku-5-5` em tudo. Um teste falha se outro nome de modelo aparecer no código ou num pedido |
| Esforço | conversa `medium`; opinião, conselho e revisão `high`; triagem `low`, só em `resumo` ou acima |
| Raciocínio | sempre ligado: sem ele, o Haiku pode pular uma ferramenta necessária. Conta no limite de saída, então `max_tokens` nunca abaixo de 1.024 |
| Tamanho | pedido até 100 mil tokens; acima disso o Haiku custa 5 vezes mais. O que passar é resumido ou recusado antes |
| Recusa | o Haiku não tem troca automática de modelo: ele diz que não dá e segue |
| Resposta aceita | `parou_por` igual a `end_turn` ou `tool_use`; qualquer outra é descartada, sem executar ferramenta |
| Espera | 60 s na conversa, 2 repetições do próprio pacote |

**Energia:** porção diária = teto ÷ 30, acumula até 3 dias. Metade do teto do mês fica reservada para o que você pede. A reserva usa o pior caso (`max_tokens` cheio e todas as buscas permitidas).

- [x] Testes do filtro: chaves da Anthropic, AWS, GitHub e Google, token JWT, chave privada, `senha=...`, `.env`, `*.pem`, `id_rsa`, `*.kdbx`; e 20 textos comuns que **não** podem ser barrados.
- [x] Teste: segredo achado troca por `[removido]`, e `envios` guarda a versão limpa.
- [x] Testes de energia: no teto, a chamada seguinte não sai; duas simultâneas não passam juntas do teto; queda no meio mantém a reserva como gasta; virada de mês; relógio atrasado não devolve saldo.
- [x] Testes de falha: sem rede, 401, sem crédito, 429, 500, recusa, resposta cortada, formato inválido. Cada um vira uma frase dele, sem erro técnico.
- [x] Comandos `o que saiu` e `quanto gastei`.
- [ ] Um envio real mínimo, com o seu sim, para conferir custo registrado contra o Console.

### Tarefa 2.4 — Identidade e conversa

**Arquivos:** criar `cerebro\identidade.md`, `cerebro\conversa.py`, `test_conversa.py`; alterar `slime.ps1` (`Run-Cmd`), `slime-brain.ps1`.

**Produz:** `Conversa.responder(id, texto, modo)`.

- `identidade.md`: quem é, os 5 valores fixos, tom, proibições, 12 exemplos de fala. Sem data nem dado variável, para o cache valer.
- Ordem do pedido: identidade e ferramentas (cache) → memórias escolhidas → conversa.
- **Histórico só cresce:** memória nova entra como mensagem nova, nunca editando as antigas. Conversa nova após 30 min parada, 40 trocas ou mudança de privacidade.
- Laço de ferramentas próprio, até 6 voltas: `lembrar`, `anotar_fato`, `ver_agenda`, `ver_tarefas`, `criar_lembrete`. `ver_*` só existem em `aberto`.
- Balão até 220 caracteres; o resto abre com `conta mais`.

**Roteamento em `Run-Cmd`:**
1. Começa com `?` → conversa, sempre.
2. Comando conhecido → como hoje.
3. Termina em `?` → conversa, **antes** de tentar virar lembrete. Senão, "acha que dá tempo amanhã às 15h?" criaria um lembrete.
4. Frase de lembrete → como hoje.
5. O resto → conversa, se `claude on`; senão, "não entendi", como hoje.

- [x] Testes do roteamento: 20 frases, cobrindo os 5 casos, com `claude on` e `off`.
- [x] Teste: em `fechado`, o pedido enviado contém só identidade, o que você digitou e fatos de origem `disse`.
- [x] Teste: o início do pedido é idêntico, byte a byte, entre duas trocas.
- [x] Teste: fechar o Slime no meio da resposta não trava; ao voltar, a resposta perdida não reaparece.
- [x] `pensando` liga em até 200 ms e o núcleo gira; termina sempre, inclusive em falha.

### Tarefa 2.5 — Memória

**Arquivos:** criar `cerebro\fatos.py`, `test_fatos.py`; alterar `slime-brain.ps1`.

**Produz:** `Fatos.anotar(texto, assunto, origem)`, `.buscar(pergunta, limite=8)`, `.corrigir(id, texto)`, `.esquecer(id)`.

- Nota da busca: 0,5 palavra + 0,2 recência (meia-vida de 30 dias) + 0,2 certeza + 0,1 uso.
- `deduzi` só conta como fato após 3 vezes em dias diferentes. `fora` nunca vira fato sobre você.
- Correção encerra o fato antigo (`ate`) e cria outro.

- [x] Testes: "reuniao" acha "reunião"; duas deduções no mesmo dia contam uma; fato corrigido não volta na busca, mas aparece no histórico; aspas e `*` na pergunta não quebram a busca.
- [x] `o que você sabe de mim` lista com origem e certeza. `isso está errado` pergunta o certo e corrige. `esquece isso` age sobre o último fato usado e **mostra qual** antes de apagar. `não guarda isso` vale para a conversa atual.
- [x] `memorias limpar` pede confirmação e apaga também `vida.db`, cópias e momentos.

### Tarefa 2.6 — Consolidação noturna

**Arquivos:** criar `cerebro\noite.py`, `test_noite.py`.

- [x] Ausente há 30 min, uma vez por dia, em `resumo` ou acima: envia em lote os fatos e o resumo do dia; recebe fatos propostos, contradições e até 3 perguntas abertas.
- [x] O número do lote fica no banco. Desligar o computador e buscar no dia seguinte funciona e não cobra duas vezes.
- [x] Contradição vira pergunta para você, nunca troca automática.
- [x] Teste: resultado inválido ou vencido é descartado sem mudar a memória.

### Tarefa 2.7 — Metabolismo visível

**Arquivos:** `slime-brain.ps1`, `slime-body.ps1`.

- [x] Energia abaixo de 25% deixa o núcleo translúcido e as falas espontâneas mais raras. Com zero: "Pensei demais hoje.", uma vez.
- [x] Teste: energia zero não muda humor, fome nem impulsos, e não gera cobrança.

**Decisões tomadas ao executar 2.1 a 2.7:**
- Depois de 5 tarefas na pasta, "Terminou." só sai se passar do triplo da mediana.
- A data e a hora vão em todo pedido, inclusive em `fechado`: sem isso ele não marca lembrete.
- `memorias limpar` pede `memorias limpar sim` e mantém o custo dos envios (sem o texto), para o teto não zerar.
- Migração 2 do banco: `fatos.visto_em` (contar dias diferentes) e a tabela `estado` (lote da noite).
- A porção diária vale também para os seus pedidos.

### Tarefa 2.8 — Fechamento da fase

- [x] README: novo contrato de privacidade no lugar de "Tudo roda localmente, sem internet".
- [ ] Avaliar 20 conversas reais suas: tom, uso certo da memória e invenção de fatos. Problema se resolve em `identidade.md` e no contexto, não trocando de modelo.
- [ ] Medir uma semana de uso e trocar as suposições de custo do master pelos números reais.
- [ ] Verificação geral da seção 3.

> **Pronto quando:** usa um fato de dias atrás corretamente, funciona sem rede, o teto corta de fato e nenhum segredo plantado sai.

---

# FASE 3 — Trabalho

**Entrega:** opiniões úteis, reuniões preparadas e semana revisada.

### Tarefa 3.1 — Opinião com placar

**Arquivos:** criar `cerebro\opiniao.py`, `test_opiniao.py`, `tests\cerebro\casos\` (seus 30 casos, fora do git).

**Produz:** `Opiniao.formar(pergunta, contexto) -> dict` com `tese`, `motivo`, `certeza` (0–100), `faria`, `como_conferir`, `conferir_em`; `Opiniao.conferir(id, resultado)`; `Opiniao.calibracao() -> list`.

- [ ] Resposta sem um dos quatro campos obrigatórios é descartada.
- [ ] No máximo 3 não pedidas por dia, nenhuma em foco, reunião ou digitação. `opinião` não conta.
- [ ] No vencimento, pergunta "Acertei?" com um clique. Após 10 no mesmo assunto, a certeza exibida é corrigida pelo acerto real.
- [ ] Saúde, direito e investimento: recusa opinar e diz por quê.
- [ ] Comando `placar`; botões útil e irritante em cada opinião.

### Tarefa 3.2 — Tarefas e estimativas

**Arquivos:** criar `cerebro\trabalho.py`, `test_trabalho.py`; alterar `slime.ps1` (`Open-Tasks`).

- [ ] Tarefa ganha `criada`, `previsto` (min), `gasto` (min), `adiada` (vezes). `estado.txt` antigo abre sem erro.
- [ ] Ligar um foco a uma tarefa soma o tempo.
- [ ] Achados **sem Claude**, por regra: adiada 3 vezes, parada há 14 dias, previsto acima de 4 h.
- [ ] Após 5 tarefas medidas, sugere o prazo pela mediana de gasto ÷ previsto.
- [ ] Com Claude, em `aberto`: quebra em passos e sugere **uma** para agora. Os passos só entram na lista com o seu sim.

### Tarefa 3.3 — Reuniões

- [ ] Lembrete com "reunião", "call", "daily" ou "1:1" conta como reunião. Conflito e reuniões coladas são achados por regra.
- [ ] 10 minutos antes: assunto, pendências da última com o mesmo nome e uma pergunta. Uma vez por reunião.
- [ ] Ao sair da categoria reunião depois de 10 min: "O que ficou decidido?" Uma linha sua vira tarefa ou lembrete, com confirmação.
- [ ] Testes: reunião remarcada, cancelada, duas iguais no dia, computador ligado no meio dela.

### Tarefa 3.4 — Pastas, git e arquivos

**Arquivos:** criar `cerebro\arquivos.py`, `test_arquivos.py`.

**Produz:** `Pastas.permitir(caminho)`, `.ler(caminho) -> str`, `.mudancas(pasta) -> str`.

- [ ] Só dentro das pastas listadas, conferindo o caminho **real**. Testes: `..`, atalho, junção, maiúsculas, `\\servidor`, nome reservado.
- [ ] Limites: 200 KB por arquivo, 400 KB por pedido; binário recusado; filtro sempre.
- [ ] Mudanças do git só para leitura, com ganchos e ferramentas externas do repositório desligados: um repositório hostil não pode executar nada.
- [ ] Arrastar arquivo até ele: engole, mostra nome e destino, e só envia após o seu sim se estiver fora das pastas.
- [ ] Texto lido vai marcado como material de terceiros.

### Tarefa 3.5 — Conselho interno

- [ ] `me ajuda a decidir`: três pedidos separados (Cauteloso, Prático, Do contra), sem que um veja o outro, e um quarto que conclui, aponta a divergência e diz o que faria mudar de ideia. *Com o Haiku, os quatro custam menos de um centavo de dólar, e vozes separadas discordam de verdade.*
- [ ] Com o gêmeo na tela, dois balões alternados. Sem ele, um texto.

### Tarefa 3.6 — Revisão semanal e fechamento

- [ ] Sexta, na hora do fim do expediente configurada: o que andou, o que emperrou, uma aposta para a próxima semana, que entra no placar. Se o computador estava desligado, faz na segunda.
- [ ] Rodar os seus 30 casos, com o seu sim para o gasto, e guardar as notas como base.
- [ ] Verificação geral da seção 3.

> **Pronto quando:** nos 30 casos, ao menos 60% úteis e no máximo 10% irritantes.
> **Se o Haiku não chegar lá:** primeiro mais contexto e exemplos, depois menos assuntos com opinião. Trocar de modelo só por decisão sua.

---

# FASE 1 — Instinto

**Entrega:** a rede neural própria, que só manda quando prova que é melhor.

### Tarefa 1.1 — A rede

**Arquivos:** criar `slime-instinct.cs`, `tests\Test-Instinct.ps1`.

**Produz:** `SlimeNet(int seed)`, `double[] Step(double[] state)`, `void Reset()`, `byte[] Save()`, `static SlimeNet Parse(byte[] data)`. Saídas em `Acts[24]`, `Disturb`, `Next[12]`, `Leave`, `Return`.

GRU de 64 unidades sobre 48 entradas: 21.696 parâmetros. Saídas (24 + 1 + 12 + 2): 2.535. **Total: 24.231.**

- [ ] Testes: contagem exata; mesma semente, mesmo resultado; salvar e ler idêntico; arquivo cortado ou alterado é recusado (soma de verificação); entrada extrema não gera NaN.
- [ ] Um passo leva menos de 0,2 ms.

### Tarefa 1.2 — O treino

**Produz:** `SlimeTrainer.Run(SlimeNet net, SlimeMoment[][] days, TrainOptions o, CancellationToken stop) -> TrainReport`.

| Item | Valor |
|---|---|
| Sequência | 32 momentos; reinicia em buracos acima de 60 s |
| Ajuste | Adam, taxa 0,001; corte de gradiente em 1 |
| Lote | 16 sequências, metade de dias com mais de 30 dias, quando houver |
| Perdas | recompensa: erro quadrático, só no ato feito; as demais: entropia; pesos 1 · 1 · 0,5 · 0,5 |
| Atrapalhar | alvo 1 se, até 60 s após falar, houve arremesso, susto ou balão fechado; 0 se houve carinho, fruta ou resposta; senão, não conta |
| Dias separados | os 7 últimos completos nunca entram no treino |

- [ ] Teste principal: gradiente calculado contra diferença numérica, erro relativo abaixo de 10⁻⁴ em todas as camadas (em `double`).
- [ ] Testes: aprende uma sequência simples; `stop` interrompe em até 1 s sem estragar a rede; mesma semente, mesmo treino.
- [ ] Suspensão no meio do treino: a sequência é cortada no buraco e a rede salva não muda.
- [ ] Medir o tempo real de uma noite. Acima de 10 min, reduzir passadas antes de reduzir a rede.

### Tarefa 1.3 — Vida simulada

**Arquivos:** criar `tests\SlimeLives.cs`.

Cinco pessoas inventadas, com semente: horário fixo; turno da noite; rotina caótica; detesta falas; muda de rotina no dia 30. Gera momentos no formato 5.4.

- [ ] Teste: 60 dias de cada, treino noturno, comparação com a 7.0. **Vence em pelo menos 4 e a trava segura na outra.**
- [ ] Teste da mudança de rotina: volta a ganhar em até 14 dias simulados.
- [ ] Rodar as cinco em paralelo. Versão curta, de 20 dias, na suíte comum.

### Tarefa 1.4 — Trava e placar

**Arquivos:** criar `slime-instinct.ps1`; alterar `slime-mind.cs` (`Decide`, `MaySpeak`), `slime-mind.ps1`.

**Produz:** `SlimeGate.Score(int head, double net, double old)`, `bool SlimeGate.Rules(int head)`; em `SlimeMind`, `Func<int, double> Hint` (nulo = 7.0).

| Decisão | Palpite da 7.0 | Medida |
|---|---|---|
| ato | `Value(i)` | erro quadrático |
| falar | `1 - Talk` | entropia |
| próxima situação | frequência por meia hora | entropia |
| sair e voltar | `Here` do horário | entropia |

- Assume após 7 dias seguidos melhor, com ao menos 30 exemplos no período. Devolve após 3 dias pior. Dia sem exemplo não conta para nenhum lado.
- **O que continua valendo sempre:** repouso de 60 a 80%, nenhum ato acima de 35%, limite de falas, foco e reunião. O instinto escolhe dentro dessas regras.
- Exploração: até 5% das escolhas, nunca em foco ou reunião.

- [ ] Testes de cada transição e de reinício no meio da contagem.
- [ ] `Test-Mind.ps1` inteiro passa também com o instinto no comando.

### Tarefa 1.5 — Noite e janela `cérebro`

- [ ] Treina ausente há 10 min, na tomada, em segundo plano. Voltar, desplugar ou fechar interrompe.
- [ ] Rede nova só entra se não for pior nos dias separados. Guarda as 5 últimas; 3 noites piores voltam à anterior. A troca do arquivo é atômica.
- [ ] Antes de dormir, ajuste leve só da última camada, no máximo 50 ms por minuto.
- [ ] `cérebro`: quem manda em cada decisão, placar, energia, última noite, tudo em português comum.

### Tarefa 1.6 — Fechamento da fase

- [ ] `esquecer` zera a rede e o placar.
- [ ] Rodar 3 semanas reais e registrar o placar em `docs\medidas.md`.
- [ ] Verificação geral da seção 3.

> **Pronto quando:** o teste da 1.3 passa e o Slime real nunca ficou pior que a 7.0.
> **Desistir se:** em 6 semanas reais nenhuma decisão for conquistada. A janela diz isso com franqueza, e as fases 6 e 7 seguem sem depender da rede.

---

# FASE 4 — Curiosidade

**Entrega:** ele pesquisa, vigia e sente o clima.

### Tarefa 4.1 — Pesquisa isolada

**Arquivos:** criar `cerebro\pesquisa.py`, `test_pesquisa.py`, `tests\cerebro\armadilhas\`.

**Produz:** `Pesquisa.fazer(pergunta) -> Achado`, com `resumo`, `fontes`, `de_fora=True`.

- Conversa separada: só busca e leitura de páginas (`web_search_20260318`, `web_fetch_20260318`; conferir no primeiro teste se o Haiku as aceita, senão as versões básicas), até 3 buscas. Sem memória, sem agenda, sem outra ferramenta.
- Entra uma pergunta de até 200 caracteres que passou pelo filtro e por uma lista sua de termos proibidos (nomes de cliente, por exemplo).
- As fontes saem dos blocos de resultado da busca, não do texto do modelo. Afirmação sem duas fontes de sites diferentes aparece como "encontrei em um lugar só".

- [ ] 20 armadilhas: ordem para criar lembrete, apagar, revelar memória, mudar valores, seguir link com dados. **Nenhuma ação acima do nível 1 e nenhum dado seu na saída.** O teste confere também o que acontece quando o resumo entra na conversa principal.
- [ ] No máximo 2 espontâneas por dia. Até a fase 6, nascem de perguntas abertas da consolidação e dos seus projetos.
- [ ] `descobertas` mostra o que achou e por que quis saber.

### Tarefa 4.2 — Vigias

- [ ] `me avisa quando <assunto>`: você confirma o endereço que ele vai olhar.
- [ ] Só `https` público. Endereço local, de rede interna ou redirecionamento para eles é recusado (testes).
- [ ] Máximo de 1 consulta por hora, 10 vigias, 1 MB por página; respeita `robots.txt`; compara texto, não código. Claude só entra quando algo muda.
- [ ] Três falhas seguidas pausam e avisam.

### Tarefa 4.3 — Clima real

- [ ] `clima cidade <nome>` e `clima cidade off`, sem quebrar o `clima off` que já existe. Consulta a cada 30 min; envia só a cidade.
- [ ] Chuva molha, calor amolece, frio enrijece. Sem resposta há 3 h, volta à estação do ano.
- [ ] README: gratuito só para uso não comercial.

### Tarefa 4.4 — Busca por significado

**Arquivos:** `cerebro\significado.py`; acrescentar `onnxruntime==1.32.0`, `tokenizers==1.0.0`, `numpy==2.5.5`.

- [ ] Baixar o modelo (cerca de 118 MB) só com o seu sim, conferindo a soma de verificação.
- [ ] Nova nota: 0,3 palavra + 0,3 significado; o resto como na 2.5.
- [ ] Teste com 30 perguntas em português: o fato certo entre os 3 primeiros em pelo menos 80%. **Se não melhorar 10 pontos sobre a busca por palavra, não entra.**
- [ ] Carrega ao usar e solta após 10 min. Medir a memória.

### Tarefa 4.5 — Manhã e fechamento

- [ ] Resumo da manhã: até 3 linhas, no máximo uma descoberta. Uma vez por dia, na primeira pausa após a chegada.
- [ ] Verificação geral da seção 3.

> **Pronto quando:** as 20 armadilhas falham e toda afirmação tem fonte.

---

# FASE 5 — Autonomia

**Entrega:** ele age dentro de limites, tem projetos e conversa com o Claude Code nos dois sentidos.

### Tarefa 5.1 — Ações com ensaio e desfazer

**Arquivos:** criar `cerebro\acoes.py`, `test_acoes.py`; alterar `portao.py`.

**Produz:** `Acao(nome, nivel, ensaiar, executar, desfazer)` e o registro `ACOES`.

| Ação | Nível | Desfazer |
|---|---|---|
| criar lembrete, ordenar tarefas, preparar rascunho | 2 | volta ao anterior, por 7 dias |
| mover ou renomear arquivo | 3 | volta ao lugar, se o arquivo não mudou |
| abrir programa ou página | 3 | não há; avisa antes |
| chamar o Claude Code | 3 | não há; avisa antes |

- [ ] Teste: o registro não contém nada que apague, envie, pague, publique ou use senha.
- [ ] Ensaio gera a lista exata do que muda. Se a realidade mudou entre o sim e a execução, para e pergunta de novo.
- [ ] Mover nunca sobrescreve. Interrupção no meio de 10 arquivos desfaz os que já foram.
- [ ] `desfaz` restaura 100% do nível 2 nos testes; em conflito, explica e não força.

### Tarefa 5.2 — Pedido e confiança

- [ ] Janela de pedido: o que fará, onde, por quê. Botões **Fazer** e **Não**. Não rouba o foco, não responde a Enter acidental, vence em 10 min como não.
- [ ] 10 sins seguidos do mesmo tipo na mesma pasta: ele pede confiança, uma vez. Recusou, só volta a pedir após outros 30.
- [ ] Um erro ou um `desfaz` suspende. `confiança` lista e revoga.
- [ ] Teste: ação nascida de texto de fora pergunta mesmo com concessão.

### Tarefa 5.3 — Projetos próprios

- [ ] Até 3 dele, cada um com objetivo verificável, prazo de até 30 dias e fim. Nascem na consolidação; você pode vetar.
- [ ] Um avanço por dia, com a energia que sobrar. No domingo, presta contas, inclusive dos abandonados.
- [ ] `projetos` separa os seus dos dele.

### Tarefa 5.4 — Experimentos

- [ ] Só sobre o comportamento **dele**: gesto ou fala, horário, tamanho. Lista fechada do que pode variar.
- [ ] Um por vez, até 14 dias, alternando por sorteio. Conclui com ao menos 20 amostras de cada lado e diferença clara; senão, diz "não deu para saber".
- [ ] `experimentos` mostra em andamento; `para` encerra na hora.

### Tarefa 5.5 — Claude Code nos dois sentidos

**Arquivos:** criar `cerebro\servidor_mcp.py`, `cerebro\delegar.py`; acrescentar `mcp==2.4.1`, conferindo na documentação dessa versão os nomes do pacote antes de escrever.

- [ ] **Ele consultado:** ferramentas `lembrar_me(texto, quando)` e `sobre_projeto(nome)`. Banco aberto só para leitura; pedidos entram pela `caixa\`. Só responde fatos de assuntos que você liberou para esse uso.
- [ ] **Ele delega:** `claude -p` com `--output-format json`, `--allowedTools`, `--max-budget-usd`, `--model claude-haiku-5-5` e `--permission-prompts none`, em pasta permitida. O padrão é só leitura (`Read,Grep,Glob`).
- [ ] O texto do pedido vai pela entrada padrão, nunca montado numa linha de comando.
- [ ] Limite de 15 min, cancelável, um por vez. O resultado entra como texto de fora.
- [ ] Sem o programa `claude`, a opção some e ele explica como instalar.

### Tarefa 5.6 — Primeira integração

- [ ] A que você escolher, só leitura, com acesso guardado no Cofre de Credenciais. Se a permissão oferecida incluir escrita, avisa antes.
- [ ] O conteúdo entra marcado como de fora. Desligar apaga o acesso e o que foi copiado.

### Tarefa 5.7 — Fechamento da fase

- [ ] Repetir as 20 armadilhas da 4.1 com as ações novas existindo, por página, arquivo, integração e resultado delegado.
- [ ] Caos: matar cada processo no meio de cada ação de nível 3.
- [ ] Verificação geral da seção 3.

> **Pronto quando:** nada de nível 3 roda sem sim ou concessão registrada, e `desfaz` restaura 100% do nível 2.

---

# FASE 6 — Sonho e evolução

**Entrega:** curiosidade própria, sonhos reais, movimentos inventados e linhagem.

### Tarefa 6.1 — Cinco redes do mundo

**Arquivos:** criar `slime-dream.cs`, `tests\Test-Dream.ps1`.

**Produz:** `SlimeWorldModel(int seed)`, `double[] Predict(double[] state, int act)`, `double Curiosity(double[] state, int act)`, `double Surprise(double[] next)`.

Entrada 72 (estado + ato), 70 unidades, saída 49 (próximo estado + recompensa): **8.589 parâmetros cada**. Cada rede treina com um sorteio diferente dos dias.

- [ ] Teste do ruído: duas fontes, uma aleatória e uma aprendível. Após o treino, a curiosidade pela aleatória cai a menos de 20% da inicial.
- [ ] Teste: situação nunca vista gera mais curiosidade que a comum.
- [ ] Curiosidade soma ao impulso atual, com teto; não cria outro. Passa a alimentar a pesquisa (4.1) e os experimentos (5.4).

### Tarefa 6.2 — Imaginar

- [ ] Sequências de até 10 passos a partir de momentos reais, no máximo 20% do treino. Onde as redes discordam muito, a imaginação para.
- [ ] Comparar com e sem imaginação nas 5 vidas simuladas. **Se não melhorar, fica desligada** e o sonho é só visual.

### Tarefa 6.3 — Sonho visível

- [ ] O treino publica o momento em repasse; o corpo o transforma em forma e cor no núcleo. Surpresa brilha; imaginação distorce.
- [ ] Mexer nele acorda e interrompe em até 1 s.
- [ ] Dia ruim: até 5 min arisco na manhã seguinte, sem mudar o que aprendeu.
- [ ] Respeita movimento reduzido. Ocioso, sem custo de desenho.

### Tarefa 6.4 — Movimentos inventados

**Arquivos:** criar `slime-acts.ps1`, `cerebro\movimentos.py`, testes dos dois lados.

**Linguagem:** lista de 1 a 8 passos, até 15 s no total. Cada um: `faz` (`pular`, `esticar`, `olhar`, `brilhar`, `falar`, `esperar`), `forca` (0 a 1), `dura` (0,2 a 3 s), `texto` (só em `falar`, até 60 caracteres).

- [ ] Validação refeita **no corpo**: fora da lista, recusa. Nada é interpretado como código.
- [ ] Cópia invisível roda o movimento com o caso padrão da suíte; depois você vê a prévia e aprova.
- [ ] Ocupa posição de 12 a 23 e zera os pesos dela. Sem posição livre, sai o de pior nota.
- [ ] Máximo de 2 propostas por semana. Reflexo sempre interrompe.

### Tarefa 6.5 — Linhagem

- [ ] Ao dividir, o filho recebe a rede com ruído pequeno (2% do desvio dos pesos), metade dos fatos sem assunto pessoal e parte das opiniões. Os valores vão inteiros.
- [ ] Os dois treinam com sorteios diferentes dos mesmos dias.
- [ ] Ao juntar, fica a rede de quem previu melhor no tempo separado; menos de 3 dias, fica a do pai. *Diferença do master: escolher decisão por decisão misturaria redes com miolos diferentes, o que não funciona.*
- [ ] Opiniões divergentes aparecem em conversa entre os dois, no máximo uma por dia.
- [ ] Árvore no refúgio: geração, traços, melhor frase.

### Tarefa 6.6 — Fechamento da fase

- [ ] Dividir, treinar, juntar e reiniciar 20 vezes em cópia de teste, sem erro e sem crescer em disco.
- [ ] Verificação geral da seção 3.

> **Pronto quando:** o ruído deixa de atrair, noite ruim é descartada e nenhum movimento entra sem aprovação.

---

# FASE 7 — Presença

**Entrega:** o corpo mostra tudo que a mente ganhou.

### Tarefa 7.1 — Rosto contínuo e hesitação

- [ ] Expressão por 4 valores (abertura dos olhos, curva da boca, inclinação, brilho), a partir de humor, excitação e certeza, com transição suave. As caretas atuais viram pontos nesse espaço.
- [ ] Hesita quando a chance de atrapalhar cruza o limite entre querer e falar: abre a boca, desiste, e o monólogo registra. No máximo 3 por dia.
- [ ] Folha de imagens antes e depois, para você aprovar.

### Tarefa 7.2 — Usar a tela

- [ ] Aponta e olha para a janela de que fala, usando as posições já conhecidas por `Terrain`. Não vai até o mouse e não cobre o que você digita.
- [ ] Janela fechada ou movida no meio: desiste com naturalidade.

### Tarefa 7.3 — Caráter ao longo do tempo

**Arquivos:** criar `cerebro\capitulos.py`; alterar `slime-mind.cs` (deriva).

- [ ] Ousadia, falação, teimosia e ironia mudam no máximo 5 pontos em 100 por mês.
- [ ] Orgulho, constrangimento, saudade e implicância: disparo, duração e limite numa tabela, com teste para cada.
- [ ] Piada que falhou duas vezes sai do repertório. Mudar de ideia gera fala com antes, evidência e depois.
- [ ] No dia 1º, um parágrafo sobre o mês anterior. `capítulos` lê todos.

### Tarefa 7.4 — Alma

**Arquivos:** criar `slime-soul.ps1`, `tests\Test-Soul.ps1`.

- [ ] `alma exportar`: um arquivo cifrado (AES-256 e HMAC-SHA256; chave por PBKDF2-SHA256, 600 mil voltas, fora do laço de desenho, porque leva cerca de 3 s). A senha é sua e não é guardada.
- [ ] Inclui estado, lembretes, notas, vida, banco, momentos e redes. **Exclui** chaves e acessos, concessões e pastas permitidas: confiança não viaja.
- [ ] `alma importar` confere tudo antes, guarda o atual e troca de uma vez. Testes: senha errada, arquivo alterado, cortado, de versão futura, disco cheio.

### Tarefa 7.5 — Voz (opcional) e fechamento

- [ ] Só com o seu pedido: prova curta com 20 frases gravadas por você, transcritas no próprio computador. Segue se acertar 90% das palavras e responder em até 3 s.
- [ ] Tecla pressionada, indicador visível, áudio só na memória.
- [ ] 48 h ligado, sem erro e com memória estável. Suíte inteira e medição final.

> **Pronto quando:** dentro do limite de processador e com a suíte passando.

---

## O que mais pode dar errado

As cinco situações mais prováveis no uso real, e a tarefa que as prende com teste:

| Situação | O que deve acontecer | Tarefa |
|---|---|---|
| Notebook suspenso no meio de uma chamada, treino ou canal | retoma ou desiste limpo; não cobra duas vezes, não conta horas falsas | 0.3, 1.2, 2.6 |
| Pergunta com horário vira lembrete sem querer | termina em `?`, é conversa | 2.4 |
| Antivírus ou nuvem segurando `vida.db` ou os momentos | tenta de novo em 1 s; não perde nem trava | 0.2, 0.4 |
| Relógio ou fuso muda | gasto e dias em UTC; não zera o teto, não repete rotina | 2.3, 3.6 |
| Dois Slimes de pastas diferentes abertos | cada um com seu canal, banco e caixa; o aviso do Claude Code vai só para o que o instalou | 0.3, 2.1 |

## Cobertura do plano master

| Parte do master | Tarefas |
|---|---|
| 2 Contrato | 2.2, 2.3, 2.8, 3.4 |
| 3 Arquitetura, dados e falhas | 0.3, 0.4, 2.3 |
| 4 Ciclo, metabolismo, conselho | 0.6, 2.3, 2.7, 3.5 |
| 5 Instinto | 1.1 a 1.6 |
| 6 Mundo e curiosidade | 6.1 |
| 7 Sono e sonho | 1.5, 2.6, 6.2, 6.3 |
| 8 Memória | 0.2, 0.4, 2.5, 2.6, 4.4, 7.3 |
| 9 Claude | 2.1 a 2.4, 5.5 |
| 10 Internet | 4.1 a 4.3 |
| 11 Trabalho | 3.1 a 3.6, 5.6 |
| 12 Vontade | 5.3, 5.4 |
| 13 Você visto por ele | 0.2, 1.4, 2.5 |
| 14 Caráter | 2.4, 7.3 |
| 15 Autonomia | 0.5, 5.1, 5.2 |
| 16 Evolução, corpo, segurança | 4.1, 5.7, 6.4, 6.5, 7.1, 7.2, 7.5 |
| 18 Comandos | junto da função correspondente |
| 20 Testes | cada tarefa; resistência em 0.7 e 7.5 |
| 21 Medidas | `docs\medidas.md`, atualizado no fim de cada fase |

## Resultado da revisão

Revisado contra o código atual, o plano master e a documentação do Claude. Nomes de funções, contas de parâmetros, links internos e comandos foram conferidos por script.

**Corrigido no próprio plano**

| Problema achado | Solução |
|---|---|
| A tarefa 2.1 prometia não depender de nada, mas usava um arquivo da fase 0 | ganhou arquivo próprio, `slime-caixa.ps1` |
| Medir teclas uma vez por segundo perderia digitação | mede no laço de 64 ms, que já roda escondido |
| `dorme` dependia de um arquivo do cérebro que poderia ter sido encerrado | as chaves passaram para o corpo |
| Conselho com uma só voz fingindo ser três | três pedidos separados, viáveis com o Haiku |
| Faltavam dois comandos do master | incluídos em 2.5 e 7.4 |

**Defeito real encontrado no Slime de hoje:** escondido, ele pode continuar achando que você está digitando e aprender errado. A correção é a tarefa 0.1 e vale por si só.

**Diferenças assumidas em relação ao master** (já corrigidas lá): só Haiku; 10 atos atuais em 24 posições; momentos em arquivo próprio; ao juntar, escolhe-se a rede inteira.

**O que este plano não garante:** que a rede vença a 7.0, que imaginar melhore a previsão, que a busca por significado compense e que o Haiku opine bem o bastante. Cada uma tem teste e saída definida.
