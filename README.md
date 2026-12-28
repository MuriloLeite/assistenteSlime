# Assistente Slime

Um slime fofo que vive na sua tela do Windows: pula, se espatifa, escorre pelas paredes, vira mago, fada, dragão ou unicórnio — e ainda funciona como assistente do dia a dia.

## Como rodar

```powershell
powershell -STA -NoProfile -ExecutionPolicy Bypass -File slime.ps1
```

Requer Windows com PowerShell 5.1. Mantenha os arquivos `slime*.ps1` e `slime*.cs` juntos na mesma pasta: o `slime.ps1` carrega os outros. Só uma cópia roda por vez; abrir de novo apenas ativa a que já está aberta.

**Para sair:** menu da bandeja do Windows (ícone do Slime) → **Sair**. Pelo mesmo menu você abre Meu Slime, Agenda, Tarefas, Caderno, Refúgio, brinquedos, ativa o modo silencioso e oculta o Slime por 30 min.

## Arquivos

| Arquivo | O que tem |
|---|---|
| `slime.ps1` | programa principal: estados, comandos e bandeja |
| `slime-meetings.ps1` | horários em conflito, preparação e registro das decisões |
| `slime-files.ps1` e `cerebro/arquivos.py` | leitura local, comparação com o índice Git e confirmação de anexos |
| `slime-tasks.ps1` | lista de tarefas, histórico de estimativas e vínculo com o foco |
| `cerebro/trabalho.py` | consulta opcional ao Claude para sugerir passos ou uma tarefa |
| `slime-gel.ps1` | física gelatinosa, manchas, gotas e brinquedos (prensa, pinball, cama elástica) |
| `slime-twin.ps1` | segundo Slime (divisão em dois) e a interação entre eles |
| `slime-when.ps1` | horários e durações em linguagem natural (lembretes, agenda, foco, água, postura) |
| `slime-audio.ps1` | reação ao volume e ao mudo do Windows (só lê o volume mestre; não ouve nem grava áudio) |
| `slime-play.ps1` | pousos, brincadeiras, sons e liquidificador |
| `slime-world.ps1` | Refúgio, guarda-roupa e preferências |
| `slime-data.ps1` | leitura e gravação segura do estado |
| `slime-core.cs` | desenho do Slime, partículas e Windows (C#) |
| `slime-mind.ps1` / `.cs` | impulsos, escolha, aprendizado, genoma |
| `slime-diary.ps1` | diário |
| `slime-body.ps1`, `slime-life.cs`, `slime-habitat.cs` | respiração e olhar, janelas como terreno, clima |
| `slime-test.ps1` | comandos de depuração (só carrega em teste) |
| `tests/Test-Slime.ps1` | testes automáticos (veja abaixo) |
| `PLANO_*.md` | planos de melhorias e da física gelatinosa |

`husky.ps1` e `mascote.ps1` são mascotes antigos, independentes do Slime.

## Forma de vida (7.0)

- **Vontade própria:** não sorteia mais o que faz. Fome, sono, tédio, curiosidade, afeto e medo decidem; `por que` explica a última escolha.
- **Aprende:** o que vale a pena em cada situação, a sua rotina, o que costuma vir depois de quê e quando falar. `aprendeu` mostra, `esquecer` apaga o aprendido.
- **Evolui:** quatro estágios, temperamento que muda com o tratamento, e a luz do corpo cresce e ganha pontos em órbita. Ao dividir, o filho herda parte do que o pai viveu.
- **Corpo:** respira, pisca, olha em volta e tem uma luz que pulsa dentro do gel.
- **Habitat:** sobe no topo das janelas; processador ocupado é calor, bateria é energia, madrugada escurece.
- **Diário:** `diario` conta o que aconteceu; `mente` mostra o que se passa nele.

## O que ele faz

- **Interação:** arraste, jogue contra as bordas (ele se espatifa, escorre e se solta), passe o mouse para carinho, clique para ele pular (cutucar demais o irrita). O tom das falas é seco e irônico, e ele comenta o que você faz (planilha, código, reunião, conversa, erros, madrugada). Os gêmeos também conversam entre si, se emburram e provocam um ao outro. Ao se espatifar, chapéus, asas e acessórios somem até o corpo se recompor.
- **Tamanho:** liquidificador e brinquedos acompanham o tamanho do Slime (`tamanho pequeno`, `grande`, etc.).
- **Gêmeos:** além de abraço, toca aqui, trombada, pulo e torre, eles jogam pega-pega, fazem cabo de guerra com um fio de gel que arrebenta, apostam corrida até a parede, conversam, ficam emburrados e o gêmeo come metade da fruta (às vezes rouba tudo). Assistem o Slime nos brinquedos e no liquidificador, e um fio de gel liga os dois ao dividir e ao juntar. Contornam o liquidificador e os brinquedos. Arremessar um contra o outro funde os dois.
- **Volume:** ele comenta quando você muda o som para mudo, volta o som ou deixa muito alto (respeita o modo silencioso).
- **Dividir:** `dividir` (ou menu do botão direito) cria um segundo Slime de metade do tamanho. Arraste o pequeno para cima do outro, ou use `juntar`, para voltar a um só.
- **Botão direito:** alimentar, trocar skin, liquidificador, surpresa mágica, refúgio, colher estrelas, prensa de gelatina, pinball, cama elástica e esconder.
- **Esconder:** ele some da tela, mas segue ativo; lembretes chegam pela notificação do Windows. Volta com Ctrl+Alt+H, pela bandeja (duplo clique) ou abrindo o Slime de novo.
- **Casa:** fora da tela ele vive dentro de casa, que você vê na aba Casa do Refúgio (comando `casa`), junto com a geladeira. Lá ele anda até os canteiros, semeia, rega e colhe nove culturas, cada uma com seu tempo (alface 20 min, morango 35, cenoura 45, tomate e frutas 60, milho 90, abóbora 120; crescem com o app aberto, mas plantar, regar e colher exigem ele em casa). Com sobra na geladeira ele experimenta misturar e descobre pratos (salada, sopa, torta, geleia), que tiram mais fome. Magia, divisão, liquidificador e brinquedos pedidos por você são sugestões: com sono ou fome ele pode recusar, e pedir de novo ajuda, come da própria despensa quando tem fome, tira sonecas e dorme lá das 23h às 7h. Ninguém precisa cuidar de nada. Para chamá-lo de volta: Ctrl+Alt+H ou o ícone da bandeja.

**A casa por dentro.** Nas horas livres ele escolhe entre cama, computador, mesa, horta e bancada, e aprende o que vale a pena. No computador pesquisa na Wikipédia (só o assunto sai; até 4 por dia; precisa de `internet on` e `privacidade aberto`; `computador off` desliga). Do que lê na tela guarda apenas um assunto de até cinco palavras, por 30 dias: `assuntos` lista, `assuntos apagar 2` ou `assuntos apagar tudo` removem, `assuntos off` para de guardar. Ele inventa movimentos sozinho. `obra` pede a ele um objeto novo para a casa (usa o Claude, com a sua chave e o limite diário); `obra aprovar`, `obra recusar`, `obra remover`.

**Quarto que surpreende.** Sentado à mesa, ele pega um objeto, diz o que acha que vai acontecer, experimenta e aprende; os objetos ficam em `slime-quarto.json`. `caderno` mostra os acertos e erros; `caderno limpar` faz ele esquecer o que aprendeu ali. Nada disso sai da máquina nem usa modelo de linguagem.
- **Vontade própria:** ele só percebe o que está na tela dele. Por isso explora a outra tela, e decide sozinho quando ir para casa (fome e sono pesam na escolha), e volta depois de 12 a 20 minutos (ou às 7h). A horta só anda quando ele está lá. Se você mandar esconder, ele fica escondido até ser chamado.
- **Leitura da tela:** ele lê a janela da frente quando vai pensar e mostra `◉`; o texto fica na memória e neste computador. Nunca lê banco, gerenciador de senhas, janela InPrivate/privativa, WhatsApp, Telegram, Signal, Discord, Outlook ou Gmail; acrescente os seus em `nunca-ler.txt`, um por linha. A janela anônima do Chrome não dá para reconhecer. `não ler tela` desliga tudo.
- **Fome e sono:** pesam no humor e deixam os pulos fracos. A comida vem só da horta, então ele precisa plantar. Com sono, vai dormir em casa.
- **Esconder:** ele vai andando para casa e fica lá até ser chamado. Pedir de novo faz sumir na hora.
- **Ler a tela:** ele lê o texto visível da janela em uso, na tela onde está, para opinar. Vai só para o modelo local e não é gravado; campos de senha são ignorados. Comandos: `não ler tela` e `ler tela`.
- **Duas telas:** arraste, jogue contra a borda ou espere ele pular até lá; `outra tela` leva direto.
- **Iniciativa:** o modelo local (`qwen3.5:4b`, pelo Ollama) decide quando falar, o que dizer e que gesto fazer, a partir do estado dele. Sem o modelo, ele fica calado; só comandos e avisos têm texto pronto. Nada disso sai do computador.
- **Fantasia:** formas de mago, fada, dragão e unicórnio, chapéus por estação, poção que muda a cor, portal e bola de chiclete.
- **Assistente:** lembretes, agenda, tarefas, notas, pomodoro, avisos de água e postura, reação à janela ativa, bateria, downloads e ao copiar.
- **Vínculo:** fome (arraste a frutinha até ele), níveis que liberam formas, estações do ano e datas especiais.

## Caixinha de comandos

Botão do meio sobre o Slime, ou **Ctrl+Alt+L**:

| Comando | Efeito |
|---|---|
| `15 reunião` / `1 h almoço` / `14:30 ligar` | lembrete em N minutos ou em um horário |
| `reunião às 15h` / `reunião com a Ana às 15h30` | horário do dia; se já passou, vira amanhã (ou à tarde, para 1h a 7h) |
| `daqui a 2 horas ligar` / `em 1h30 almoço` / `daqui a meia hora café` | tempo relativo, sem contar minutos |
| `amanhã às 9h dentista` / `sexta 14h reunião` / `meio-dia almoço` | dia e horário (dia da semana, hoje, amanhã, depois de amanhã) |
| `15h reunião` | de 7h a 23h é horário do dia; abaixo disso (`2h x`) continua sendo daqui a 2 horas |
| `anota comprar pão` / `notas` | guarda e abre as notas |
| `lembretes` / `tarefas` | abre a agenda ou as tarefas |
| `rascunho Texto` | acrescenta um rascunho ao caderno |
| `ordenar tarefas` | fixa a ordem atual por conclusão, adiamento e prioridade |
| `desfaz` | reverte a última ação disponível. Lembretes, ordem das tarefas e rascunhos têm prazo de sete dias |
| `abrir calculadora` / `abrir bloco de notas` / `abrir explorador` | pede confirmação para abrir o aplicativo do Windows |
| `abrir programa C:\Pasta\App.exe` | pede confirmação para executar um arquivo em pasta já autorizada, sem argumentos |
| `abrir página https://example.org/guia` | pede confirmação para abrir um endereço HTTPS sem parâmetros no navegador padrão |
| `pomodoro` / `foco 30` / `foco 1h30` / `foco meia hora` / `pausar` / `retomar` / `parar` / `tempo` | ciclo de foco e pausa |
| `pausa 10` / `ciclos 4` | duração da pausa e número de ciclos |
| `agua 30` / `agua 1h` / `postura 60` | intervalo dos avisos (0 ou `off` desliga) |
| `expediente 18` | hora do aviso de fim de expediente |
| `comida` | dá uma fruta da geladeira dele (vazia, ele precisa plantar) |
| `liquidificador on/off` | liga ou guarda o liquidificador |
| `dividir` / `juntar` | o Slime se divide em dois, cada um com metade do tamanho, e eles interagem (abraço, toca aqui, trombada, cochilo juntos) |
| `linhagem` | abre a árvore de gerações no Refúgio |
| `alma exportar` / `alma importar` | cria ou restaura um arquivo cifrado com senha |
| `voz teste` / `voz` / `voz off` | faz a prova local, dita um comando ou desliga a voz |
| `prensa` / `pinball` / `cama elástica` / `guardar brinquedo` | brinquedos de gelatina |
| `intensidade suave/padrão/caótico` | força dos efeitos de impacto |
| `tom suave/normal/ácido` | muda o tom das falas (um complemento ocasional); fica salvo |
| `resumo` ou `resumo hoje` | tempo ligado, xp ganho, nível, tarefas, foco e humor do dia |
| `casa` / `estrelas` | Refúgio e jogo das estrelas |
| `por que` / `mente` / `diario` | a última escolha, o estado da mente e o diário |
| `aprendeu` / `esquecer` | o que ele aprendeu; apaga o aprendizado |
| `cor verde/azul/roxo/rosa/amarelo` | cor do Slime |
| `chapeu natal` / `acessorio coroa` | chapéu e acessório |
| `nome Gelinho` / `personalidade carinhoso/curioso/sonolento` | personalização |
| `tamanho pequeno/normal/grande/gigante` / `texto 12/16/20` / `contraste on` / `movimento reduzido` | acessibilidade |
| `som 0-100` / `silencio on` / `balao 1-3` | som, modo silencioso e tempo do balão |
| `fixar on/off` / `monitor 2` | posição e monitor |
| `aniversario 15/03` | data do seu aniversário |
| `esconder` / `aparecer` | some da tela e continua ativo; **Ctrl+Alt+H** alterna |
| `clima off` | desliga neve, folhas e pétalas |
| `nivel` / `memorias` / `memorias limpar` | progresso e memórias |
| `privacidade janela\|digitacao\|copia\|downloads on/off` | liga ou desliga cada observação |

## Cérebro (8.0, fase 0)

Um processo em Python (3.11 ou mais novo), separado do desenho, ligado por um canal local só do seu usuário. Sem Python ou sem a pasta `cerebro\`, o Slime funciona como antes. As funções de internet e Claude começam desligadas.

| Arquivo | O que faz |
| --- | --- |
| `slime-brain.ps1` / `slime-channel.cs` | inicia, reinicia e encerra o cérebro; troca mensagens |
| `slime-senses.cs` | sentidos com relógio próprio e o registro de momentos |
| `cerebro\` | canal, banco (`vida.db`), portão de permissões e ciclo de pensamento |

- `dorme` desliga o cérebro para tudo que não seja pensar; `acorda` desfaz. A escolha sobrevive ao reinício.
- Os dados ficam em `cerebro\dados\` (fora do git): banco, 7 cópias diárias e momentos (48 números a cada 10 s, sem texto nem título de janela). `memorias limpar` apaga os momentos.

## Conversa local

Com `claude off`, escreva em português na caixa de comandos. O Slime usa o Qwen 3.5 4B instalado no Ollama para conversar, dar opiniões e ajudar em decisões. Use `local <texto>` para escolher a conversa local mesmo com Claude ligado. O serviço pode iniciar em segundo plano na interface local quando necessário. A primeira resposta pode levar alguns segundos. A conversa livre guarda até oito mensagens em memória e expira após 30 minutos de pausa.

- `O que tenho hoje?` consulta os lembretes locais. Depois, experimente `E amanhã à tarde?`.
- `Quais são minhas tarefas?` lista as disponíveis. Depois, use `E se eu tiver só meia hora?` para filtrar pelas estimativas.
- `Lembre que meu cachorro se chama Bento` grava um fato. Pergunte `Qual o nome do meu cão?` e depois `Como você sabe?`. Use `isso está errado` para corrigir.
- `não guarda isso` limpa o contexto local e impede novas anotações nessa conversa. `memorias limpar sim` apaga as memórias persistentes.

O modelo local conversa em texto. Os comandos de ação continuam usando os controles do Slime. Em uma pausa, ele pode comentar um compromisso próximo ou sugerir uma tarefa curta de prioridade alta. O compromisso tem precedência. O modo foco, a digitação e o silêncio suspendem essas sugestões.

## Conversa com Claude (8.0, fase 2)

Usa só o Claude Haiku 5.5, pago à parte na sua conta do Claude Console. Teto padrão: US$ 5 por mês (`cerebro\dados\config.json`: `{"teto_usd": 5}`).

Para ligar, uma vez:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File cerebro\preparar.ps1
```
```powershell
cerebro\.venv\Scripts\python.exe -m keyring set slime-8 anthropic
```

Depois reabra o Slime e digite `claude on`.

| Comando | O que faz |
| --- | --- |
| `? texto`, ou frase terminada em `?` | conversa |
| `conta mais` | o resto da resposta |
| `claude on/off`, `privacidade fechado/resumo/aberto` | as chaves |
| `o que você sabe de mim`, `isso está errado`, `esquece isso`, `não guarda isso` | sua memória |
| `o que saiu`, `quanto gastei` | conferência |
| `memorias limpar sim` | apaga o que ele aprendeu, inclusive cópias |

`esquece isso` apaga a memória e também o texto guardado das conversas e de `o que saiu`. O gasto continua registrado.

### Conselho interno (8.0, fase 3.5)

Com o Claude ligado, digite `me ajuda a decidir se publico hoje ou amanhã?`. Cauteloso avalia riscos, Prático sugere o próximo passo e Do contra questiona a premissa. Cada um recebe só a pergunta. Uma quarta consulta compara as respostas, indica a divergência e explica o que mudaria a conclusão. As quatro consultas usam o orçamento do Claude. Consulte `quanto gastei` para ver o consumo.

Com o gêmeo, os dois balões se alternam. Sem ele, a conclusão vem primeiro e `conta mais` continua o texto. Se uma consulta falhar, o Slime interrompe o conselho.

### Pastas e arquivos (8.0, fase 3.4)

Com o cérebro local ativo, use `permitir pasta C:\Projetos\MeuProjeto` para autorizar uma pasta. `pastas` mostra a lista e `pastas limpar` revoga todas. `ler arquivo C:\Projetos\MeuProjeto\README.md` abre uma prévia local de até 12 mil caracteres. A leitura aceita texto UTF-8, até 200 KB por arquivo e 400 KB por pedido. Links, junções, atalhos, caminhos de rede e arquivos protegidos são recusados.

`git C:\Projetos\MeuProjeto` compara arquivos rastreados com o índice em uma cópia isolada. Mostra modificações e exclusões locais, sem incluir arquivos novos ou mudanças já preparadas para commit. A comparação ignora diferenças entre CRLF e LF e sinaliza resultados parciais.

Arraste um arquivo sobre o Slime para preparar uma cópia filtrada. O painel mostra o nome, o tamanho e o destino. Com `claude on` e `privacidade aberto`, **Sim, enviar ao Claude** permite analisar apenas essa cópia, mesmo fora das pastas autorizadas. A confirmação vale por dois minutos. **Descartar** ou fechar o painel cancela o envio. A análise pode gerar custo.

### Reuniões (8.0, fase 3.3)

Digite `amanhã às 9h reunião de produto` ou abra a **Agenda**. O Slime reconhece as palavras **reunião**, **call**, **daily** e **1:1**. A duração padrão é 30 minutos. Você pode alterá-la em **Editar**. A Agenda marca **Conflito** quando os horários se sobrepõem e **Colada** quando o intervalo é de zero a dez minutos. Adiar o aviso preserva o início da reunião. Para remarcar, edite o horário.

Nos dez minutos antes do início, aparece um cartão com o assunto, as tarefas e os lembretes ainda abertos da última reunião de mesmo nome e uma pergunta para levar. O cartão aparece uma vez por ocorrência. Se o Slime abrir durante a reunião, o aviso de preparação já venceu. Os lembretes normais continuam valendo.

Com a opção **Reagir à janela ativa** habilitada, o Slime usa o tempo em que a janela em primeiro plano ficou na categoria de reunião. Ao sair dela após pelo menos dez minutos, ele pergunta o que ficou decidido. Escolha a reunião se houver mais de uma, escreva uma linha e selecione **Tarefa** ou **Lembrete**. Para lembrete, indique também um horário futuro. Só **Confirmar criação** grava a decisão. Fechar ou dispensar descarta a resposta.

Essas regras funcionam localmente, sem Claude, microfone ou gravação de tela. A categoria da janela é uma aproximação: trocar de aplicativo pode sinalizar o fim da reunião. O modo silencioso, o foco e o Slime escondido suspendem os cartões.

### Tarefas e estimativas (8.0, fase 3.2)

Abra **Tarefas** pela bandeja ou digite `tarefas`. Ao criar uma tarefa, informe uma previsão em minutos, como `45`, ou use uma duração como `1h30`. O campo é opcional. Para ajustar uma tarefa antiga, selecione a linha, altere a previsão e clique em **Salvar previsão**. Na primeira abertura, itens antigos sem data recebem a data local de migração.

**Focar** inicia uma sessão com a duração padrão. Se já houver um pomodoro, **Vincular ao foco** usa a sessão em andamento a partir desse momento. Para mudar de tarefa, selecione a próxima e vincule de novo. Pausas e intervalos ficam fora do tempo medido. Concluir, adiar ou desvincular encerra a contagem da tarefa e mantém o cronômetro geral.

**Adiar +1 dia** desloca a tarefa um dia a partir de hoje ou do adiamento anterior. A lista destaca tarefas abertas com pelo menos três adiamentos, 14 dias sem progresso ou previsão superior a 240 minutos. Após cinco conclusões com previsão e tempo de foco positivos, o Slime multiplica sua previsão pela mediana das razões entre gasto e previsto. Exemplo: com mediana 1,5, uma previsão de 40 minutos sugere reservar 60. A sugestão preserva o valor que você digitou.

As funções acima rodam localmente. Os dois botões do Claude exigem `claude on` e `privacidade aberto` e podem gerar custo na sua conta. **Dividir em passos** envia os dados da tarefa selecionada. Revise a proposta e clique em **Sim, adicionar passos** para criar as subtarefas. **Uma para agora** envia as pendências disponíveis hoje (até 100) e destaca uma delas com o motivo. Cada consulta inclui a descrição, a prioridade e os minutos previstos e gastos.

### Opiniões e placar (8.0, fase 3.1)

Na caixa de comandos, digite `opinião vale reservar a sexta para testar a entrega?`. Com o Claude ligado, o Slime mostra a tese, o motivo, a certeza, o que faria e como verificar o resultado. O pedido usa somente a pergunta e o horário local. O Slime recusa opiniões sobre saúde, direito e investimentos.

- **Útil** e **Irritante** avaliam se a sugestão ajudou. No prazo combinado, **Acertou** ou **Errou** registra o resultado. Depois de dez conferências no mesmo assunto, a certeza exibida passa a mostrar a taxa de acerto observada.
- `placar` abre as dez opiniões mais recentes. Use `placar 2` para a página seguinte. Consultar e votar funciona localmente, mesmo com o Claude desligado.
- As sugestões espontâneas começam desligadas. Com `claude on` e `privacidade aberto`, `opinioes on` permite enviar ao Claude a primeira tarefa pendente quando ela muda ou começa um novo dia. Vale só nesta sessão, com até três sugestões por dia. Use `opinioes off` para desligar. Pedidos explícitos ficam fora desse limite.

### Revisão semanal (8.0, fase 3.6)

Digite `revisão on` para ativar a revisão local. A preferência fica salva e começa desligada. Use `expediente 18` para escolher o horário de sexta-feira. Se o Slime estiver fechado, ele recupera a semana na segunda. Durante foco, reunião ou digitação, espera uma pausa. `revisão off` desativa a rotina.

O cartão mostra as conclusões e o tempo dedicado às tarefas entre segunda e sexta, além das pendências adiadas três vezes ou paradas há 14 dias. A aposta prioriza uma tarefa aberta para a próxima sexta. A revisão entra uma única vez no `placar`, onde você pode votar e conferir o resultado no prazo. A rotina funciona com Claude desligado.

### Instinto local (8.0, tarefas 1.1 a 1.6)

A rede local recebe os 48 valores dos sentidos e produz 39 estimativas. O treino começa em segundo plano após dez minutos de ausência com o computador na tomada. Voltar, desligar da tomada ou fechar o Slime interrompe o treino. A primeira avaliação exige sete dias com registro (não precisam ser seguidos) para comparação e pelo menos um dia anterior para aprender. Até existir uma rede aprovada, a versão 7.0 decide.

Digite `cérebro` para acompanhar a energia, o treino, a última noite e o placar. O Slime só instala uma rede se o erro nos sete dias reservados for igual ou menor. Guarda cinco versões anteriores e volta à anterior após três noites piores. O ajuste breve antes de dormir altera só a saída em memória. O teste local está em `tests\Test-Night.ps1`.

Digite `placar instinto` ou `instinto` para ver quem decide ações, falas, próxima situação e saída ou retorno. Cada decisão precisa de sete dias de ganho seguidos e 30 exemplos para passar à rede. Três dias de perda seguidos devolvem a decisão à versão 7.0. Dias sem exemplos são ignorados. O comando `placar` abre as opiniões. `esquecer` também apaga a rede atual e seu placar.

Clique no balão para fechá-lo. O Slime registra a reação junto aos momentos, sem guardar o texto da fala. Para testar a rede e o treino com dados sintéticos, use `tests\Test-Instinct.ps1` e `tests\Test-Train.ps1`.

O teste `tests\Test-Lives.ps1` compara as previsões em cinco rotinas simuladas usando a trava do aplicativo. O padrão é de 20 dias. Use `-Days 60` para incluir a mudança de horário.

### Linhagem

`dividir` cria um filho com valores aprendidos integrais, uma cor própria e uma cópia da rede com ruído de 2% do desvio dos pesos. Os dois treinam nos mesmos dias, com sorteios independentes. Uma divisão em andamento é retomada ao abrir o Slime novamente.

O filho recebe referências a metade dos fatos elegíveis e a parte das opiniões. A seleção usa uma lista de assuntos não pessoais, exclui fatos externos e respeita correções e exclusões. Quando os dois têm teses diferentes sobre um mesmo assunto, podem conversar sobre elas uma vez por dia.

Ao usar `juntar` ou provocar uma colisão, fica a rede inteira com menor erro nas previsões feitas durante a divisão. O pai permanece em caso de empate, antes de 72 horas ou se faltarem três dias com exemplos comparáveis. A troca de rede reinicia a avaliação do Instinto.

Em **Refúgio → Linhagem**, veja a geração, os traços, a frase escolhida e a rede que prevaleceu. O histórico guarda até 32 ramos. O arquivo `cerebro\dados\redes\filho.bin` guarda o modelo e o placar do filho enquanto a dupla existe.

### Movimentos inventados

Digite `movimento novo` para pedir uma sequência criada localmente. O Slime ensaia a sequência numa cópia invisível do corpo e mostra a prévia. Depois de assistir, escolha **Aprovar**, **Rever** ou **Recusar**. São permitidas duas propostas por semana, incluindo as recusadas.

Use `movimentos` para listar as aprovações e `movimento 12` para repetir a primeira. A mente pode escolher os movimentos aprovados durante as pausas. Cada posição de 12 a 23 guarda um movimento. Quando todas estiverem ocupadas, a próxima aprovação substitui o de pior nota e zera os pesos da posição. As aprovações ficam em `vida.txt`.

Cliques, arrasto, sustos, digitação e alertas interrompem a sequência. O modo de movimento reduzido bloqueia a execução. As falas seguem as regras de silêncio e de conversa espontânea.

### Sonhos e curiosidade

Durante o treino noturno, cinco redes aprendem a prever o próximo estado. A discordância entre elas aumenta a curiosidade em pequenas doses. Quando já há uma pesquisa espontânea autorizada, a curiosidade pode priorizar uma pergunta de projeto. Experimentos ativos registram as reações durante esses momentos.

O Slime simula sequências de até dez passos e interrompe a simulação se as redes discordarem demais. Os passos imaginados ficam limitados a 20% do total de exemplos reais. A versão com imaginação só entra em uso se reduzir o erro nos sete dias de validação. O comando `cérebro` mostra a decisão da última noite.

Enquanto ele dorme e treina, o núcleo muda de cor, brilha com a surpresa e se alonga durante a imaginação. Interagir com o Slime interrompe o treino. Movimento reduzido desliga os efeitos. Depois de uma noite ruim, ele pode ficar arisco por até cinco minutos pela manhã.

O acompanhamento real de três semanas usa dias UTC e atualiza a seção do Instinto em `docs\medidas.md` durante a execução. O registro local em `cerebro\dados\redes\revisao.txt` permite retomar a contagem após reinício. Dias sem uso, sem rede ou sem exemplos aparecem separadamente. A última coluna mostra o resultado das decisões sob comando da rede. `esquecer` reinicia também o acompanhamento.

### Clima, pesquisas e vigias

- `clima cidade São Paulo` seleciona a cidade. Com `internet on` e `clima on`, o Open-Meteo recebe o nome para localizar a cidade e as coordenadas correspondentes para consultar temperatura e chuva a cada 30 minutos. A chuva deixa gotas no corpo. O calor aumenta a deformação e o frio reduz. Após três horas sem resposta, os efeitos voltam à estação do ano. `clima cidade off` remove a cidade. `clima off` desliga os efeitos. A API gratuita do Open-Meteo é para uso não comercial. [Condições](https://open-meteo.com/en/pricing)
- `manhã on` ativa o resumo local na primeira pausa antes do meio-dia. Mostra tarefas, lembretes e até uma novidade. `manhã off` desliga.
- `pesquisa <pergunta>` exige `claude on` e `internet on` e pode gerar custo. A consulta leva a pergunta, tem até três buscas e mantém o resultado fora do histórico de conversa. `proibir pesquisa <termo>` bloqueia termos. `descobertas` mostra as fontes e o motivo. `pesquisas on` permite até duas pesquisas espontâneas por dia durante a sessão, com privacidade aberta, a partir de perguntas da consolidação e dos projetos. `pesquisas off` interrompe a rotina.
- `me avisa quando https://exemplo.org/noticias` mostra o endereço. Digite `vigiar sim` ou `vigiar não`. Com internet ligada, o Slime compara o texto e avisa quando mudar. Até dez páginas, uma consulta por hora no total, limite de 1 MB e pausa após três falhas. Use `vigias` e `vigiar remover <endereço>`.

### Google Agenda em modo somente leitura

O botão **Google Agenda** na Agenda do Slime e o comando `google agenda` consultam os próximos sete dias da agenda principal. A janela mostra no máximo 100 eventos. Compromissos privados aparecem como **Ocupado**. A consulta é manual. O Slime mantém os dados apenas em memória, separados dos lembretes, da conversa e dos projetos.

1. No Google Cloud, ative a API Google Calendar e crie um cliente OAuth do tipo **Aplicativo para computador**. Configure o consentimento para `https://www.googleapis.com/auth/calendar.events.owned.readonly`. Baixe o JSON e guarde-o fora do repositório. [Configuração do Google](https://developers.google.com/workspace/calendar/api/quickstart/python)
2. Com o Slime acordado e visível, use `internet on` e `google agenda conectar`. Selecione o JSON na janela e autorize a leitura no navegador. O Slime confere o escopo na autorização e nas renovações. Se houver permissão extra, rejeita o acesso.
3. Use `google agenda atualizar` para consultar novamente. A credencial de renovação e os dados do cliente ficam no Cofre de Credenciais do Windows, em `Slime-8/GoogleAgenda`. O Slime não copia o JSON para o projeto.
4. Use `google agenda desligar` para apagar a credencial local, limpar a janela e pedir a revogação ao Google. Se estiver offline ou a revogação remota falhar, remova também o acesso em [Conexões da Conta Google](https://myaccount.google.com/connections). `internet off` interrompe a consulta e limpa a janela, mantendo a autorização para uso futuro.

### Ações, projetos e experimentos

- `organize minha tarde` propõe lembretes para tarefas com estimativa entre 12h e 18h de hoje, respeitando a agenda local. A prévia indica o que ficou de fora. `plano rascunho Revisar os testes; lembrete amanhã às 14h ligar; ordenar tarefas` combina ações em uma única confirmação. Se o estado mudar, gere outra prévia. Se houver uma falha, a sequência para e `desfaz` reverte cada passo confirmado em ordem inversa.
- O servidor MCP do Slime oferece `lembrar_me` e `sobre_projeto` ao Claude Code. Cada lembrete exige confirmação na tela. `mcp autorizar <assunto>` libera os fatos declarados para aquele assunto. `mcp revogar` retira as autorizações e cancela a delegação.
- `delegar C:\Projetos\MeuProjeto | explique a estrutura do projeto` pede confirmação antes de iniciar o Claude Code em uma pasta autorizada. Exige internet, Claude e privacidade aberta. As ferramentas disponíveis são Read, Grep e Glob. O orçamento estimado é de US$ 0,30 por pedido. Use `delegar cancelar` para interromper uma consulta de até 15 minutos.

- `mover C:\Projetos\a.txt -> C:\Projetos\b.txt` exige pastas autorizadas e confirmação na janela. Confira os caminhos antes de clicar em **Fazer**. O pedido expira em dez minutos. `desfaz` reverte o último movimento se o arquivo estiver intacto e a origem livre.
- Após dez movimentações confirmadas seguidas dentro da mesma pasta, o Slime propõe registrar confiança. Se você recusar, a próxima oferta exige mais 30 confirmações. Movimentações manuais e pedidos de origem externa sempre exigem confirmação. Erros e `desfaz` suspendem a confiança da pasta.
- `confiança` lista as concessões. `confiança revogar <pasta>` revoga uma e `confiança revogar todas` revoga todas. A revogação cancela pedidos pendentes. `pastas limpar` também remove as autorizações de leitura e as concessões de movimentação.
- `projetos on` permite que o Slime acompanhe até três perguntas da consolidação nesta sessão. Ele verifica uma pergunta por dia quando há energia disponível. Aos domingos, resume o estado dos projetos, incluindo os abandonados. `projetos` lista os projetos, `projetos vetar 1` cancela e `projetos responder 1 <texto>` encerra com uma resposta local.
- `experimentos iniciar` compara a duração das falas espontâneas por até 14 dias. O teste ativo é retomado após reiniciar. Cada amostra aceita uma reação. `experimentos` mostra o resultado. `para` encerra o teste ativo. `capítulos` mostra os resumos mensais locais.

### Avisos do Claude Code

`slime-avisa.ps1`, ligado aos ganchos do Claude Code, faz o Slime avisar quando uma tarefa longa termina, falha ou espera você. Só guarda evento, sessão, hora e nome da pasta.

## Presença e migração

O rosto acompanha humor, excitação e confiança na fala. Ao hesitar, o Slime abre a boca e recua. O diário registra até três hesitações por dia. Com a observação de janelas ligada, ele olha e aponta para a janela que comenta. O gesto termina se ela mudar de posição ou fechar. Use `mente` para ver os traços e `capítulos` para ler os resumos mensais.

Use `alma exportar` para incluir estado, lembretes, notas, diário, vida, banco, momentos e redes em um arquivo `.alma`. Guarde a senha para a restauração. O arquivo exclui credenciais, concessões e autorizações de pastas. `alma importar` verifica o arquivo e pede confirmação antes de substituir os dados e reiniciar. A cópia anterior fica na pasta local `.alma-<identificador>` em formato original, sem a proteção da senha do arquivo exportado.

Use `voz teste` e segure Espaço para cada uma das 20 frases. O Slime usa o reconhecedor de português do Windows ou o Vosk local em `cerebro/dados/vosk-model-small-pt-0.3`. O áudio fica em memória. A aprovação exige 90% de acerto por palavra e resposta em até três segundos por frase. A autorização vale até sair ou usar `voz off`. Com `voz`, revise a transcrição na caixa de comandos e pressione Enter para enviar.

### Onde o Slime dorme

Digite `casa` e abra **Abrigo**. O Slime compara Alcova, Jardim e Janela durante o sono espontâneo. Cada cartão mostra as condições simuladas, quantas vezes ele descansou ali e quanto recuperou por unidade de tempo. O valor ×1 é o ritmo padrão. Use **Acender luz** no canto favorito para observar se ele muda de hábito. A almofada pode ser transferida entre cantos. **Regar** repõe a água do broto, que continua crescendo entre sessões enquanto houver água.

No início ele experimenta os três cantos. Depois volta ao que funcionou melhor e, de tempos em tempos, testa os outros. Durante a escolha, o sono e o despertar, pergunte `por que`. Descansos de menos de 30 segundos e suspensões prolongadas ficam fora da avaliação. A posição fixa e o movimento reduzido preservam o lugar do mascote.

### Lembranças do Refúgio

Abra **casa → Abrigo → Minhas lembranças** ou digite `lembranças do refúgio`. A linha do tempo mostra até 24 episódios de cada tipo, dos mais recentes aos mais antigos. Os descansos incluem horário, duração, condições do canto e recuperação. ×1 é o ritmo normal. O Slime também lembra as viagens concluídas, as refeições e o andamento das investigações.

- `lembranças de sono`, `lembranças de explorações`, `lembranças de refeições` e `lembranças de investigações` filtram a linha do tempo.
- `última exploração`, `última refeição` e `última investigação` recuperam o relato mais recente de cada tipo.

- `Por que dormiu no Jardim?` recupera a última escolha registrada naquele canto. Troque o nome por Alcova ou Janela para consultar os outros.
- `Por que dormiu?` explica a escolha do último descanso concluído. Durante o sono, `por que` explica a escolha em andamento.
- `Por que mudou de canto?` consulta a mudança de preferência mais recente com evidência no histórico. Visitas de exploração ficam separadas.
- `Por que mudou de ideia?` recupera a última mudança registrada no Refúgio. Para consultar uma atividade específica, use `por que mudou de fruta?`, `por que mudou de rota?` ou `por que mudou de canto?`.
- O Slime compara as médias com a última experiência parecida. A luz e a almofada importam para o descanso e a exploração. Para escolher a fruta, ele considera quanto cansaço sentia antes de comer.
- `esquecer sono` pede confirmação. `esquecer sono sim` apaga as lembranças e as estimativas dos três cantos, mantendo os objetos, a água e o broto. Os arquivos de Alma já exportados conservam o estado da data de exportação.

### Tradições de sono e alimentação

Abra **casa → Abrigo → Tradições**, consulte **Linhagem** ou digite `tradições`. O Slime mostra onde a família aprendeu a descansar, em qual geração e com que resultado. O costume surge depois de comparar os três cantos e observar três bons descansos no mesmo lugar.

Ao usar `dividir`, o gêmeo pode procurar o canto herdado enquanto o Slime dorme. Se a recuperação piorar, ele pode testar outro lugar. Depois de três testes favoráveis, `juntar` incorpora a descoberta do gêmeo à preferência da família. A luz e a almofada ficam sob seu controle. O comando `esquecer sono sim` também apaga a tradição e os testes do gêmeo.

Depois que o Slime prova cada fruta duas vezes sozinho, o gêmeo pode comparar a fruta preferida com uma alternativa. Eles dividem quatro refeições, alternando as duas frutas. Digite `tradições` para ver a geração, as porções concluídas e quanto cada fruta aliviou a fome ou o cansaço. Se a alternativa vencer as duas comparações, depois de `juntar` o Slime pode prová-la uma vez sozinho. As refeições individuais continuam formando a preferência pessoal.

`objetivos off` suspende as comparações. Use `objetivos vetar R4` para bloquear os testes de fome ou `objetivos vetar R5` para bloquear os de cansaço. A limpeza geral das lembranças também apaga as tradições alimentares.

### Exploração, energia e frutas

Abra **casa → Abrigo → Rotina** ou digite `rotina do refúgio`. Você pode ver quantas visitas o Slime concluiu em cada canto, quanta curiosidade ele aliviou e quanto esforço fez para cruzar o equivalente a uma tela. O Abrigo também mostra a disposição e a fome. Experimente acender uma luz ou regar o broto e observar o resultado depois da próxima visita.

Com energia, o Slime testa destinos e revisita cantos que ficaram para trás. Quando está cansado ou com fome, encurta o caminho ou adia a saída. Pergunte `por que explorou?` para consultar o resultado.

Arraste a fruta até o Slime para alimentá-lo. A maçã costuma aliviar mais a fome e a uva ajuda mais com o cansaço. Depois de comparar duas refeições inteiras de cada fruta, o Slime usa o cansaço atual e os resultados recentes para escolher a próxima oferta. O comando `por que essa fruta?` explica a escolha e, depois da última mordida, mostra o efeito. A porção dividida com o gêmeo é menor e fica fora da comparação.

O comando `esquecer sono sim` mantém as experiências de exploração e alimentação. A limpeza geral das memórias apaga também essas preferências.

### Objetivos do Refúgio

Abra **casa → Abrigo → Objetivos** ou digite `objetivos`. O Slime investiga por conta própria quando três resultados do mesmo canto ou fruta ficam abaixo da previsão. Ele precisa confirmar a melhora em duas experiências antes de adotar a alternativa. A consulta `por que investigou?` mostra a pergunta e o que ele mediu.

O Slime também cria objetivos a partir das lembranças dos últimos sete dias. Pode investigar por que está recuperando cada vez menos energia no mesmo canto, ou comparar uma fruta que comeu três vezes com outra que já ajudou mais. O painel mostra as medições que motivaram a pergunta e a próxima experiência que ele pretende fazer.

Os códigos são **R1** sono, **R2** curiosidade, **R3** esforço, **R4** fome e **R5** cansaço. A rotina local começa ativa. `objetivos off` desliga e `objetivos on` retoma. A escolha fica salva. `objetivos vetar R3` bloqueia a investigação do esforço e `objetivos desfazer R3` remove a preferência confirmada. `objetivos liberar R3` permite começar de novo. Troque R3 pelo código desejado.

O comando `projetos` inclui os objetivos do Refúgio. `projetos on` e `projetos off` também ajustam a preferência local. O Slime faz essas comparações durante suas atividades normais, mesmo sem internet ou Claude.

## Privacidade

De fábrica, nada sai do computador. `claude on` permite conversar com a Anthropic. `internet on` habilita as consultas de clima e vigias configuradas por você. A pesquisa via Claude exige as duas chaves.

| Nível | O que vai para a Anthropic quando o Claude está ligado |
| --- | --- |
| `privacidade fechado` (padrão) | o que você digitar para ele, a data e a hora, e fatos que você mesmo disse |
| `privacidade resumo` | também fatos deduzidos e a contagem de conversas do dia |
| `privacidade aberto` | também lembretes e tarefas, quando ele pedir para ver |

- `o que saiu` mostra o texto exato de cada envio. Senhas e chaves são barradas antes.
- Sem captura de tela, câmera ou microfone. Título de janela nunca é gravado nem enviado.
- Os dados enviados seguem a política de retenção da Anthropic.

Os dados ficam em `estado.txt`, `notas.txt`, `lembretes.txt`, `vida.txt` e `diario.txt`, ao lado do script (já ignorados pelo git).

## Testes

```powershell
powershell -STA -NoProfile -ExecutionPolicy Bypass -File tests\Test-Slime.ps1          # completo (~2 min)
powershell -STA -NoProfile -ExecutionPolicy Bypass -File tests\Test-Slime.ps1 -Quick   # rápido
python -m unittest discover -s tests\cerebro                               # só o cérebro
```

O teste trabalha numa cópia temporária, então não mexe no seu estado nem no Slime aberto. Ele confere a sintaxe dos scripts, gera a folha de sprites, força estados (queda, espatifar, formas, alertas, comandos) e confere que o `slime-err.log` fica vazio, simula arremessos nas paredes e no teto e verifica a instância única.

Variáveis de depuração: `MASCOTE_PREVIEW=arquivo.png` gera a folha de sprites e sai; `MASCOTE_FORCE=estado1,estado2,...` força um estado a cada 150 quadros; `MASCOTE_SIM=throwleft|throwright|up` simula um arremesso.
