# Melhorias do Slime (29/12/2026)

Base: `2026-12-29-estado-atual.md` (problemas) e `2026-12-29-pesquisa-vida.md` (mecanismos). Cada problema foi conferido **por leitura do código** na branch `segundo-slime`. Não rodei o Slime nem a suíte e não alterei código. As linhas valem para o estado atual da branch.

**Esforço:** P (poucas linhas), M (vários arquivos), G (funcionalidade nova). **Risco:** chance de quebrar outra coisa.

## 1. Veredito sobre a análise

| Item | Problema | Veredito |
|---|---|---|
| 6.1 | Modelo não escolhe dentro de casa | **Confirmado** |
| 6.2 | `memorias limpar` apaga antes de confirmar | **Confirmado** |
| 6.3 | Sono de comida e chão é sobrescrito | **Confirmado** |
| 6.4 | Quarto não embaralha depois de reiniciar | **Confirmado** |
| 6.5 | Ações na tela quase não viram aprendizado | **Confirmado para o modelo de linguagem.** A mente em C# mede o efeito dos próprios atos (`slime-mind.cs:688-741`); quem não recebe é a memória `efeito:` do Python |
| 6.6 | O segundo não recebe parte dos controles | **Confirmado** |
| 6.7 | Não há como dar comida na tela | **Confirmado** (`Spawn-Fruit` só aparece na própria definição) |
| 7 | `identidade.md`, `criar_lembrete`, frases prontas, README | **Confirmado** (o que conferi) |
| 8 | Contexto do modelo perto de 4096 | **Exagerado** (ver abaixo) |
| 8 | Proposta usada em 50%, presente que some, `não guarda isso`, `medidas.md`, `proxima-versao/` | **Confirmado** |
| 8 | Um Ollama com `OLLAMA_NUM_PARALLEL=1` | **Parcial:** o valor só é definido quando o próprio app inicia o Ollama (`cerebro/local.py:29`) |

**Sobre o contexto:** montei um pedido de decisão com estado cheio (tela com 600 caracteres, 8 lembranças, efeitos preenchidos, 50 ações). Deu cerca de 6.600 caracteres, algo como 2.000 a 2.200 tokens (estimativa por caracteres, não medida no Ollama). Com os 256 de resposta, sobra folga em 4096.

## 2. Correções

### 6.1 Escolha dentro de casa

**Causa.** `slime-home.ps1:699` envia sem marcar `$context.asked`, e `slime-context.ps1:614` descarta a resposta. Além disso, `cerebro/__main__.py:110` ignora o pedido com `escondido`.

**Correção.**
- `slime-home.ps1:699`: antes do `Send-Brain`, `$context.asked=$now`.
- `cerebro/__main__.py:110`: levar a condição para uma função em `espontaneo.py`, por exemplo `pode(chaves, estado)`: falso se `dormindo`; falso se `escondido` e o estado não tiver `atividades`.

**Teste.** Em `tests/Test-Context.ps1:251`, zerar `$context.asked` antes de `Update-SlimeHomeThought`. Hoje o teste passa com o valor deixado por um teste anterior. Em `test_espontaneo.py`, os quatro casos de `pode`.

**Esforço P. Risco baixo.** Passa a haver uma chamada ao modelo a cada 3 a 7 minutos com ele em casa, inclusive de madrugada. Vale medir o custo na máquina.

### 6.2 Apagar sem confirmar

**Causa.** `slime.ps1:858` chama o comando da mente antes do cérebro, e `slime-mind.ps1:554` aceita `memorias limpar` sem `sim`.

**Correção.**
- `slime-mind.ps1:554`: aceitar só `^mem[oó]rias\s+limpar\s+agora$`.
- `slime.ps1:906`: a mesma regra (hoje, sem o canal do cérebro, apaga preferências sem perguntar).
- `slime-brain.ps1:762-766`: pedir `sim` também sem canal; enviar `tipo='memoria'` só se houver canal.

**Teste.** `tests/Test-Mind.ps1:424` hoje **exige** o defeito. Inverter: `memorias limpar` mantém `vida.txt` e `diario.txt`; `memorias limpar agora` apaga. Acrescentar um teste que passe por `Run-Cmd`, não só pelas funções soltas.

**Esforço P. Risco baixo.**

**Mesmo problema, não citado na análise:** `esquecer` (`slime-mind.ps1:550`) apaga rotina, sono, aprendizado e instinto **sem confirmação**. Corrigir junto, com `esquecer sim`, no mesmo padrão de `esquecer sono sim` (linha 542).

### 6.3 Sono de comida e chão

**Causa.** `slime.ps1:1042` regrava `$q.sleepy` a partir de `$mind.S`. As somas em `slime-context.ps1:590` e `slime-home.ps1:303` se perdem. Humor e tédio persistem.

**Correção.** Uma função `Add-SlimeSleepy([double]$delta)`: com mente, soma `delta/100` em `$mind.S` (limitado a 0..1) e atualiza `$q.sleepy`; sem mente, soma só em `$q.sleepy`. Usar nas duas linhas. Em `slime-home.ps1:317`, mandar também `sono`, `humor` e `tedio`.

**Teste.** Em `Test-Context.ps1`, com uma mente falsa (`S`, `Seed`, `X`): aplicar o chão morno e conferir que `Get-SlimeSleepy` devolve o valor novo. Em `Test-Home.ps1`, conferir os campos do `efeito` de `casa:comer`.

**Esforço P. Risco baixo a médio:** o sono passa a mudar de verdade. Um chão morno (+2 por minuto) leva ao reflexo de ir para casa bem mais cedo. Observar ao vivo.

**Ligado a isso, não citado na análise:** o efeito secreto da comida é aplicado **depois** que a mente fecha a medição da refeição (`slime-routine.cs:410-416`; `slime-home.ps1:290-293`). A mente nunca aprende o que cada fruta faz. Correção: passar `sono` e `tedio` para `Eat` e aplicá-los antes de `EndMeal`. Teste: duas sementes com efeitos opostos devem produzir `LastMeal.Net` diferentes. **Esforço M. Risco médio** (muda o que a mente aprende sobre comida). As culturas 4 a 9 e os pratos nem passam por `Eat` (`slime-home.ps1:290`).

### 6.4 Quarto embaralhado

**Causa.** `slime.ps1:218` cria o quarto antes de `Initialize-SlimeMind` (`slime.ps1:1069`). Sem `$mind`, `slime-quarto.ps1:15` não embaralha, e o objeto fica em cache.

**Correção.** Mover a linha 218 para depois da 1069.

**Teste.** Verificação em `Test-Quarto.ps1` de que, em `slime.ps1`, a chamada a `Get-SlimeQuarto` vem depois de `Initialize-SlimeMind`; e de que duas criações com a mesma semente dão os mesmos efeitos. A prova completa é abrir, fechar e reabrir numa cópia temporária.

**Esforço P. Risco baixo.** Cadernos escritos em sessões reiniciadas aprenderam o mundo não embaralhado; vão errar no começo e reaprender.

**Ligado a isso, não citado na análise:** `memorias limpar sim` cria uma mente nova, mas **não apaga o caderno do quarto nem o gosto da casa** (`slime-mind.ps1:560-567`). A vida nova nasce sabendo coisas, contra a regra do projeto. Correção: chamar `Clear-SlimeNotebook` (já existe) e zerar `$q.world.homeTaste` ali. Teste: depois de limpar, `world.quarto` e `world.homeTaste` vazios. **P, risco baixo.**

### 6.5 Sentir o que fez na tela

**Causa.** `slime-context.ps1:208` monta o registro sem `x`, e os atos da mente não mandam `efeito`.

**Correção.**
- Linha 208: acrescentar `x=$(if ($mind) { $mind.X.Clone() })` (o clone é feito antes de `Invoke-SlimeStep`, que já altera `X`).
- `slime-mind.ps1:264`: quando o ato começar, chamar `Start-SlimeDoing`, que já existe e hoje só é usada em teste. Traduzir o estado para o nome do passo (o inverso de `$slimeSteps`), para as duas origens somarem na mesma chave.

**Teste.** Em `Test-Context.ps1`: executar `Step-SlimePlan` (não `Start-SlimeDoing` direto), mudar `X` e conferir `tedio` e `curiosidade` no que foi enviado. Em `Test-Mind.ps1`: um ato da mente gera um `efeito`.

**Esforço P/M. Risco baixo.** A janela de medição é de poucos segundos, então fome e sono continuarão quase sem mudar; o que passa a aparecer são os impulsos.

**Também não mandam `efeito`:** trabalhar na horta, na bancada e cozinhar (`slime-home.ps1:160` devolve o plano sem `leisure`).

### 6.6 Controles do segundo

**Causa.** `slime-pair.ps1:181` não lista `dormindo`; `slime-chat.ps1:23` só lê linhas `Você`.

**Correção.**
- `slime-pair.ps1:177-202`: incluir `dormindo` e, quando mudar, chamar `Set-SlimeBrainSleep`. Fazer `dorme`/`acorda` salvar o estado (`slime-brain.ps1:779-780`), senão o segundo só vê em até um minuto.
- `slime-chat.ps1:23` e `slime-pair.ps1:203`: o segundo também executa linhas `Comando` de uma **lista fechada**: `assuntos`/`computador` (`on`, `off`, `apagar`), `proibir pesquisa`, `memorias limpar sim`, `caderno limpar`, `esquecer sim`. A linha `Comando` é gravada depois da limpeza da conversa (`slime-chat.ps1:35-36`), então sobrevive a ela.

**Teste.** `Test-Pair.ps1`: `dormindo=1` no estado do primeiro chega ao segundo. `Test-Chat.ps1`: o segundo recebe `computador off` e não recebe `casa`.

**Esforço M. Risco médio:** comando repetido no segundo pode ter efeito colateral; por isso a lista fechada. Comandos dados fora da janela de conversa continuam sem chegar.

### 6.7 Comida na tela

É decisão do dono. **Recomendo religar** com um comando `comida` (ou item de menu) que chame `Spawn-Fruit`: é um modo de a pessoa sugerir. Antes, conferir ao vivo se arrastar e dividir ainda funcionam, já que o trecho está órfão, e trocar a frase pronta por só o desenho da fruta. A alternativa é apagar o código órfão. Teste: o comando põe `$q.fruit` verdadeiro. **P/M, risco médio** (código parado há algum tempo).

### Itens das seções 7 e 8

| Item | Correção mais simples | Teste | Esforço / risco |
|---|---|---|---|
| `não guarda isso` grava em `chat.txt` e `decisoes.txt` | `slime-brain.ps1:508-511`: marcar a conversa como não guardada e pular `Add-SlimeMemory`; a janela pode continuar mostrando, sem gravar em disco | frase dita depois não aparece em `decisoes.txt` | M / médio (o segundo lê o `chat.txt`) |
| Presente some com geladeira cheia | `slime-home.ps1:338`: se não couber, devolver a linha ao arquivo; `Put` (`slime-workshop.cs:128`) precisa dizer se coube | geladeira cheia mantém o presente | P / baixo |
| `criar_lembrete` não existe | tirar a frase de `cerebro/identidade.md:16` | todo nome de ferramenta citado está em `BASICAS` | P / nulo |
| Tom e valores ditados no caminho do Claude | decisão do dono: enxugar `identidade.md` para privacidade e honestidade, e mandar corpo e lembranças como no local (`slime-brain.ps1:502`) | o pedido ao Claude leva o estado | M / médio: corpo e lembranças passariam a **sair do computador** |
| README cita `slime-twin.ps1` e `personalidade` | corrigir linhas 21 e 87 | nenhum | P / nulo |

`perfis\2` guarda arquivos que saíram do projeto, como `slime-twin.ps1`, porque `Update-SlimeProfile` só copia (`slime-pair.ps1:7-9`). Vale lembrar disso ao buscar no código.

## 3. Melhorias ligadas à pesquisa

### O que já existe (não refazer)

| Mecanismo da pesquisa | Onde já está |
|---|---|
| Recompensa como queda de desconforto | `MeasureReturn` compara com "ter ficado parado" (`slime-mind.cs:494-509`) |
| Contas fora do modelo | efeito por ato e situação, hábitos, cansaço de repetir (`slime-mind.cs`) |
| Corpo sempre vivo | respiração, piscar, olhar (`slime-life.cs`) |
| Habituação | repetição pesa menos, `saturation`, resposta a chamados (`Resp`), gesto do outro só a cada 10 min |
| Curiosidade por progresso | quarto de objetos (`slime-quarto.cs`) |
| Antecipação | palpite do quarto e modelo de mundo (`slime-dream.cs`), este ainda sem rede treinada em uso |
| Consolidação no sono | replay no treino noturno (`slime-night.cs`), só para a rede |
| Crescimento e herança | `Grow`, genoma com mutação, linhagem (`slime-mind.cs`, `slime-lineage.cs`) |

O que falta é principalmente **ligar** essas peças ao modelo de linguagem e à casa.

### M1. Uma régua só para o que sentiu (pesquisa #1; liga 6.3 e 6.5)
O gosto da casa usa uma tabela escrita por nós: computador que achou algo vale 1, horta que cresceu 0,6, bancada 0,5 (`slime-home.ps1:53-65`). A análise não citou, e isso contraria "escolhe pelo que sentiu". Trocar tudo pelo ramo `default`, que só olha o corpo. **Teste:** mesma mudança no corpo dá o mesmo ganho em qualquer atividade. **P, risco médio:** horta e computador podem ser abandonados. Se forem, é sinal de que não mudam nada no corpo dele, e a saída é o mundo responder, não voltar a tabela.

### M2. Dizer ao modelo quantas vezes tentou (pesquisa #2; liga 6.5)
`efeitos()` (`cerebro/assuntos.py:143`) entrega a média sem o número de vezes, que já está gravado. Passar "fiz 1 vez: ..." deixa o modelo distinguir palpite de experiência. **Teste:** `test_assuntos.py`. **P, risco baixo.**

### M3. Lembrar pelo tamanho do que sentiu (pesquisa #7)
`vivido` escolhe por palavras em comum (`assuntos.py:118-124`), e o limite de 400 descarta sempre o mais antigo. Guardar junto da lembrança a maior mudança sentida (já calculada em `sentir`), usar no desempate e descartar primeiro o fraco e antigo. Aceitar o formato antigo (só texto). **Teste:** uma lembrança forte e antiga sobrevive a 400 fracas. **M, risco baixo.** Depende de 6.5 para haver o que pesar.

### M4. Perceber o outro em casa (pesquisa #9; liga 6.1)
O estado de casa não tem `outro` (`slime-home.ps1:696-698`). O primeiro já lê o que o convidado faz em `em-casa.txt` (`slime-home.ps1:351-355`); incluir isso no estado e registrar episódio. Depois, ver o outro num objeto pode aumentar a chance de ir a ele (realce de estímulo), **sem copiar o resultado**. O segundo não recebe arquivo do primeiro; precisaria publicar nos dois sentidos. **Teste:** com o arquivo do convidado, o estado traz `outro`. **P para perceber, M para o resto. Risco baixo.**

### M5. Sinais que ganham sentido pela resposta (pesquisa #9)
Hoje o sinal do outro vira só "vi: o outro piscou". Registrar também "pisquei e o outro respondeu" quando houver resposta em até uns 30 segundos, e somar isso em `efeito:sinal_*` com o que sentiu (`contato`). Sem significado escrito por nós. **Teste:** resposta dentro do prazo gera o episódio; fora, não. **M, risco baixo.** A medida depende de os dois estarem perto.

### M6. Sono que também arruma a memória de linguagem (pesquisa #8; depois de M3)
Quando a mente dorme, escolher em Python as lembranças mais fortes e juntar as repetidas em uma contagem ("mexi na terra 6 vezes: descansei"), **sem pedir texto ao modelo**, para não inventar. **Teste:** toda conclusão aponta para episódios que existem. **M, risco médio** (apaga detalhe).

### M7. Provar que aprende (pesquisa, seção 3; liga o risco de "parece vivo")
- Um teste por mensagem que vá do PowerShell ao Python e volte. Teria pego o 6.1.
- Trocar os efeitos (semente diferente) e ver se o comportamento se ajusta. O modelo já sabe o que "engolir" ou "deitar no pano macio" costumam fazer.
- Reaproveitar `tests/Test-Lives.ps1`, que já simula dias com semente fixa, para comparar ligado e desligado. Hoje ele mede a rede do instinto, não o modelo.

**M, risco nulo para o app.**

## 4. Ordem de execução

Cada bloco é entregável sozinho, com seus testes. Onde houver dependência, está dito.

| Bloco | Conteúdo | Esforço |
|---|---|---|
| 1 | Não perder a vida dele: 6.2 e `esquecer` com confirmação | P |
| 2 | Controles valem nos dois: 6.6 | M |
| 3 | Ele escolhe em casa: 6.1 | P |
| 4 | Sono de verdade: 6.3 e `casa:comer` completo | P |
| 5 | Sentir o que faz na tela: 6.5 | P/M |
| 6 | Mundo estável e vida nova limpa: 6.4 e caderno/gosto no limpar | P |
| 7 | Medir: primeiro item de M7 (ida e volta) | M |
| 8 | A mente aprende a comida (efeito dentro de `Eat`); melhor depois do 4 | M |
| 9 | M2, depois M1; observar ao vivo antes de seguir | P |
| 10 | M3, depois M6; depois do 5 | M |
| 11 | M4 e M5; M4 depois do 3 | M |
| 12 | Pequenos: presente que some, `não guarda isso`, `criar_lembrete`, README | P/M |

**Decisões do dono, fora dos blocos:** comida na tela (6.7) e `identidade.md` no caminho do Claude.

## 5. Observação à parte

A diferença não commitada de `docs/medidas.md` mostra o período do placar do instinto recomeçando em 28/12 (antes começava em 25/12, com quatro dias registrados; agora são dois). Não investiguei a causa. `esquecer` e `memorias limpar` reiniciam o instinto; se o dono não usou nenhum dos dois, vale olhar.
