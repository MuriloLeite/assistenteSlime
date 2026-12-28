# Medidas

## Antes da fase 0 (23/12/2026)

- Suíte: tudo certo em 126 s.
- Slime aberto, 60 s: 11,0% de um núcleo, 168 MB (uma amostra, parado e andando misturados).

## Depois da fase 0 (23/12/2026)

- Suíte: tudo certo em 135 s.
- Corpo, 3 amostras de 60 s alternadas: antes 12,4 / 13,3 / 16,9% (média 14,2%); depois 13,9 / 13,2 / 14,0% (média 13,7%). Sem diferença acima do ruído. Memória igual (~200 MB).
- Cérebro parado: 0,00% de um núcleo, 19 MB.
- Resistência de 2 h: `docs/resistencia.csv` (amostra a cada 5 min).

## Fase 3 (24/12/2026)

- Suíte completa em 196 s e 80 testes Python aprovados. O teste da janela WPF com relógio simulado confirmou o cartão semanal e a persistência do voto no placar.
- P2 em cópia temporária, janela oculta com `MASCOTE_TEST`, 60,01 s. Corpo a 13,64% de um núcleo e 235,7 MiB. Limite de CPU de 14,7% sobre a referência de 13,7%.
- Cérebro ocioso a 0,00% de um núcleo e 22,3 MiB. Ambos os valores ficaram abaixo dos limites de 0,5% e 80 MB.
- O Slime e o cérebro permaneceram ativos durante a amostra, sem novo `slime-err.log`.

## Instinto, tarefa 1.1

- Windows PowerShell 5.1, 200 passos de aquecimento e 5.000 passos medidos. Média de 0,0197 ms por passo, incluindo a chamada pelo PowerShell. Limite de 0,2 ms.

## Instinto, tarefa 1.2

- `tests/Test-Train.ps1` verificou três direções por porta e por saída com diferenças centrais. Maior erro relativo de 1,50 × 10⁻⁵. A perda da sequência de teste caiu de 64,25 para 48,84 em 24 passadas.
- Ensaio sintético com 37 dias de 8.640 momentos cada, um a cada 10 s. Uma passada levou 17,11 s, com 777 lotes, 12.420 sequências e metade de dados antigos. Os sete dias mais recentes ficaram reservados. O grupo antigo foi reutilizado para balancear os lotes.
- Cancelamento solicitado após 250 ms. Retorno em 261 ms desde o início, após 12 lotes, com a rede idêntica byte a byte. A medição de uma noite real depende do histórico local e do agendamento da tarefa 1.5.

## Instinto, tarefa 1.3

Cinco simulações em paralelo, cada uma com 60 dias, 48 intervalos diários de meia hora e 32 momentos a cada intervalo. Os primeiros oito dias dão tempo para o primeiro treino com sete dias reservados. Cada noite usa até quatro dias elegíveis recentes e quatro com mais de 30 dias. Foram avaliados 52 dias e treinados 978 lotes por rotina.

O ganho é a redução média da perda em relação à 7.0, com peso igual para ações, falas, situações e presença. Um valor positivo indica melhora. Os modelos recebem os mesmos acontecimentos. A versão 7.0 escolhe os atos da simulação. A trava de referência só usa o placar de dias encerrados e mantém a previsão da 7.0 quando a rede ainda está em avaliação.

| Rotina | Rede sozinha | Com trava simulada |
| --- | ---: | ---: |
| Horário fixo | −0,0584 | +0,0171 |
| Turno noturno | −0,0668 | +0,0165 |
| Caótica | +0,5461 | +0,4683 |
| Detesta falas | −0,1371 | +0,0169 |
| Mudança de horário | +0,2572 | +0,2754 |

O perfil que detesta falas teve sete exemplos avaliados e a trava manteve todas as decisões de fala na 7.0. No perfil com mudança de horário, o ganho antes da troca foi +0,0080. Os três primeiros dias no novo turno tiveram ganho positivo. O ensaio curto de 20 dias teve uma vitória e quatro empates com a trava simulada.

## Instinto, tarefa 1.5

Suíte completa em 213 s. Após a inicialização, a instância real ficou ativa por pelo menos 22 s, sem novos bytes em `slime-err.log`, com janela visível e gravação de momentos locais.

Em uma cópia temporária com dez dias simulados de 96 momentos, o treino em segundo plano levou 0,08 s. O erro médio nos sete dias reservados caiu de 2,4617 para 2,3824. A janela `cérebro` atualizou o resultado e a rede foi recuperada na reabertura. O teste de reversão usou três perdas controladas e reinício após a segunda. O ajuste breve ficou abaixo de 50 ms e preservou a memória e os pesos recorrentes. A primeira noite com histórico pessoal permanece pendente.

## Instinto, tarefa 1.6 — acompanhamento real

- Suíte completa em 209 s. A trava venceu nas cinco rotinas de 60 dias. A recuperação após a troca de turno levou três dias.
- P2 em 25/12/2026, três amostras de 60 s com a janela visível. Corpo a 15,67%, 12,49% e 10,39% de um núcleo, média de 12,85% ante o limite de 14,7%. A primeira amostra excedeu o limite. O cérebro ficou em 0% de CPU e até 20,7 MiB. Nenhum erro novo.
- O Slime foi reaberto após uma pausa entre 00h32 e 18h22. A gravação retomou no mesmo dia. As medições foram feitas antes de haver uma rede treinada.

<!-- instinto:inicio -->
Período UTC de 25/12/2026 a 14/01/2027. Dias com registro: 4 de 21. Dias com comparação: 0. Dias com decisões do Instinto avaliadas: 0. Dias com perda no comando: 0.

Cada célula mostra exemplos / ganho médio sobre a versão 7.0. A última coluna inclui só previsões sob comando da rede. Enquanto o período estiver aberto, o dia atual é parcial. Um traço indica ausência de exemplos.

| Dia | Estado | Ações | Falas | Situação | Presença | No comando |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 25/12/2026 | Sem rede | — | — | — | — | — |
| 26/12/2026 | Sem rede | — | — | — | — | — |
| 27/12/2026 | Sem rede | — | — | — | — | — |
| 28/12/2026 | Sem rede | — | — | — | — | — |
<!-- instinto:fim -->

## Implementações parciais das fases 4 a 7 (25/12/2026)

- Suíte completa em 224 s e 107 testes Python aprovados. A segunda execução isolou o cenário de notificação da janela em primeiro plano. Testes com serviços simulados, sem chamadas pagas.
- Instância real após reinício, 60,01 s. Corpo a 7,32% de um núcleo, cérebro a 0% e 25,7 MiB. Nenhum novo erro. O acompanhamento do Instinto segue no primeiro dia, ainda sem rede treinada.
- Teste de ruído das redes do mundo com semente 123. A discordância passou de 0,08380 a 0,01546, cerca de 18,45% do valor inicial. O teste de imaginação conferiu os limites de passos e proporção, sem ativar treino com dados imaginados.
- O comparador simulado da busca por significado verificou o cálculo em 30 perguntas. A precisão e o uso de memória do modelo real estão pendentes.

## Desfazer e recuperação de arquivos (25/12/2026)

- Suíte completa em 224 s. Os 109 testes Python passaram. O teste de ações locais conferiu a restauração após recarregar tarefas e lembretes, a preservação de uma edição posterior e a expiração do histórico.
- O processo de teste encerrou após a quinta movimentação de um lote de dez arquivos. A recuperação devolveu o lote ao estado anterior tanto ao mover quanto ao desfazer.
- Após reiniciar, em 60,01 s o corpo usou 12,60% de um núcleo e o cérebro usou 0% e 24,8 MiB. Nenhum novo erro. O registro de momentos chegou a 62.848 bytes.

## Abertura de programas e páginas (26/12/2026 UTC)

- Suíte completa em 216 s, com 112 testes Python. A janela WPF recusou a página e o programa nos testes de cancelamento. A confirmação iniciou um executável temporário que gravou um marcador. O teste de abertura de página simulou o navegador padrão.
- Após o reinício, em 60,01 s o corpo usou 9,66% de um núcleo e o cérebro usou 0% e 24,7 MiB. Nenhum novo erro. O placar registrou o segundo dia em UTC.

## Confiança, permissões e retomada de experimentos (26/12/2026 UTC)

- Suíte completa em 218 s, com 120 testes Python. A janela WPF confirmou dez movimentações, ofereceu confiança, exibiu a concessão e cancelou um pedido pendente ao revogá-la. O teste usou apenas arquivos temporários.
- Testes de suspensão após erro e desfazer, separação de pastas, recusa, expiração e pedidos externos. As 20 entradas de teste foram verificadas por página simulada e arquivo local.
- A interrupção durante as aberturas foi simulada no ponto de chamada ao Windows. A recuperação marcou as ações como incertas, sem nova execução. O resumo de domingo e a retomada de experimentos foram testados com datas simuladas.
- Após reiniciar, em 60,01 s o corpo usou 9,89% de um núcleo e o cérebro usou 0% e 25,3 MiB. Nenhum novo erro. O arquivo do segundo dia do placar continuou crescendo.

## Google Agenda (26/12/2026 UTC)

- Suíte completa em 218 s, com 130 testes Python. O teste do Cofre do Windows gravou, leu e removeu uma credencial temporária. O retorno OAuth foi testado em loopback com verificação de estado e PKCE.
- Respostas simuladas do Google cobriram leitura, escopos excessivos, renovação, revogação, falta de rede e cancelamento durante a leitura. A janela WPF exibiu eventos somente para leitura e limpou o texto ao desligar. As 20 entradas externas permaneceram texto, sem executar ações.
- A conta real ainda precisa de um cliente OAuth para computador e de consentimento no navegador.
- Após reiniciar, o corpo usou 9,45% de um núcleo em 60,01 s. O cérebro usou 0% e 26,4 MiB. Nenhum novo erro. O placar continuou gravando o segundo dia.

## Fase 6 — Redes do mundo e imaginação

O teste `tests\Test-Lives.ps1 -Days 60` comparou redes com a mesma semente e quatro passagens sobre os mesmos quatro dias de treino. A segunda rede recebeu passos imaginados adicionais. Os sete dias finais ficaram reservados para calcular a raiz do erro quadrático médio do próximo estado.

| Rotina | Exemplos reais por rede, mínimo | Passos imaginados | Validações | Erro sem imaginação | Erro com imaginação |
| --- | ---: | ---: | ---: | ---: | ---: |
| Fixo | 1.088 | 217 | 476 | 0,1877454 | 0,1862372 |
| Noturno | 1.088 | 217 | 476 | 0,1819619 | 0,1785595 |
| Caótico | 2.254 | 450 | 923 | 0,1981306 | 0,1933051 |
| Odeia falas | 1.017 | 203 | 449 | 0,1816097 | 0,1790558 |
| Mudança | 1.088 | 217 | 476 | 0,1861989 | 0,1839550 |

- A primeira execução com uma passagem não gerou amostras imaginadas suficientes. Com quatro passagens, as cinco rotinas melhoraram. A seleção noturna compara novamente as duas versões antes de aceitar a imaginação.
- O teste de despertar interrompeu o treino em menos de um segundo. Os testes do núcleo verificaram brilho, cor, distorção, movimento reduzido e retorno ao desenho normal. A manhã arisca durou no máximo 300 segundos, sem mudar a serialização do aprendizado.

## Fechamento da fase 5 e regressão da fase 6 (26/12/2026 UTC)

- Suíte completa em 216 s, com 132 testes Python. Os testes de nível 3 rejeitaram identificadores inválidos, confirmações reutilizadas e o inteiro 1 como resposta afirmativa. O Claude Code e os testes de delegação ficaram adiados.
- Após o reinício, o corpo usou 10,16% de um núcleo em 60,01 s. O cérebro usou 0% e 26,7 MiB. Nenhum novo erro. O placar continuou gravando o segundo dia, ainda sem treino real.

## Movimentos inventados (26/12/2026 UTC)

- Suíte completa em 215 s, com 133 testes Python. A proposta local passou pelo canal, pelo validador e pelo ensaio invisível. A janela WPF recusou, repetiu e aprovou sequências. A aprovação persistiu após recarregar o arquivo da mente.
- O teste ocupou as posições 12 a 23 e substituiu a de pior nota, zerando os pesos. O corpo em cópia temporária iniciou o movimento no quadro 60 e o reflexo de susto interrompeu a sequência no quadro 210. O movimento reduzido bloqueou a execução.
- Após o reinício, o Slime usou 11,64% de um núcleo em 60 s. O cérebro usou 0% e 26,7 MiB. Nenhum novo erro. O registro de momentos continuou crescendo.

## Linhagem e fechamento da fase 6 (26/12/2026 UTC)

- Suíte completa em 220 s, com 135 testes Python. A herança preservou os valores aprendidos e criou cópias independentes dos vetores. O ruído medido foi de 1,989% do desvio dos pesos. A seleção da rede exigiu 72 horas e três dias com previsões comparáveis. O teste de vitória do filho comparou os bytes da rede escolhida com a cópia integral.
- A árvore exibiu a geração, traços, frase e vencedor após a recarga. A seleção de fatos excluiu assuntos pessoais e externos. O diálogo sobre opiniões divergentes respeitou uma conversa por dia.
- Em 20 ciclos com dados sintéticos, o teste dividiu, treinou, juntou e recarregou os arquivos da mente e das redes. O armazenamento das redes após cada fusão ficou em até 1.166.400 bytes, com uma rede atual e até cinco anteriores. O arquivo do filho foi removido após a fusão. O histórico de ramos ficou limitado a 32.
- Após o reinício, em 60,02 s o corpo usou 9,42% de um núcleo e o cérebro usou 0% e 26,7 MiB. Nenhum novo erro. O placar continuou recebendo momentos no segundo dia.

## Fase 7 — Presença (26/12/2026 UTC)

- Suíte completa aprovada em 233 s, incluindo 136 testes Python. A comparação visual mostra as caretas fixas na primeira linha e o rosto contínuo na segunda. Os testes cobriram a hesitação, o limite diário, o cancelamento do gesto, as quatro emoções, a variação mensal e a retirada das piadas.
- A Alma passou pelos testes de senha incorreta, alteração, corte, versão futura e falha simulada de escrita. A restauração de teste preservou a cópia anterior. A janela de voz compilou e os limites foram testados com texto. O Windows informou zero reconhecedores. A prova de voz aguarda suporte local e adesão.
- Após reiniciar, em 60,01 s o corpo usou 9,43% de um núcleo, abaixo do limite de 14,7%. O cérebro usou 0% e 26,82 MiB. Nenhum erro novo. O arquivo do segundo dia do Instinto cresceu de 53.760 para 54.080 bytes.
- A coleta de 48 h começou às 02:21:18 UTC em `cerebro/dados/estabilidade.csv`. A primeira amostra registrou 229,81 MiB para o corpo e 26,82 MiB para o cérebro. A estabilidade de longo prazo segue em avaliação.

## Conversa local e iniciativa (26/12/2026 UTC)

- Qwen 3.5 4B no Ollama local. Primeira resposta em 7,44 s, com 3,1 GB na GPU. O modelo liberou a memória após dois minutos de inatividade. A recuperação de uma conexão recusada foi testada com simulação.
- Em 30 perguntas sintéticas, a busca por palavras acertou 4 e a seleção pelo Qwen acertou 29. Três perguntas sem resposta receberam o identificador zero. A conversa real recuperou um nome de teste na mensagem seguinte.
- A verificação de 30 perguntas sobre agenda e tarefas passou após corrigir a distinção entre amanhã e manhã. A suíte completa passou em 234 s. A execução separada de 139 testes Python passou.
- O Slime voltou a registrar os momentos e iniciou uma nova coleta de estabilidade às 13:13:27 UTC. Em 60,02 s, o corpo usou 12,39% de um núcleo e o cérebro usou 0% e 26,96 MiB. Nenhum erro novo. A coleta anterior, com 6h51min, ficou em `cerebro/dados/estabilidade-anterior.csv`.

## Planejamento, voz e Claude Code (26/12/2026 UTC)

- A partir do serviço ocioso, o teste encerrou o Ollama e a primeira consulta iniciou outra instância local. O Qwen respondeu “pronto”.
- A suíte passou em 232 s, incluindo 141 testes Python. A prévia de um plano de três passos foi seguida de execução, verificação e reversão. Conflitos, prévias desatualizadas, repetição e falha parcial foram cobertos.
- O Claude Code conectou ao servidor MCP local. O teste por stdio listou e chamou as duas ferramentas em ambiente temporário. A delegação usou um processo simulado. A conta do Google Agenda segue sem autorização.
- O Vosk em português iniciou em 0,78 s. O teste de silêncio sintético usou apenas memória. A prova pessoal de 20 frases continua pendente.
- A instalação do ambiente virtual introduziu um iniciador Python. O monitor passou a identificar o processo real pelo PID enviado pelo cérebro. O teste de canal passou novamente após a correção.
- Nova coleta contínua iniciada às 14:00:50 UTC. Em 60,01 s, o Slime usou 10,86% de um núcleo e o cérebro usou 0% e 26,87 MiB. Nenhum erro novo. A gravação de momentos continuou no segundo dia do Instinto.

## Interrupção da sessão e retomada em 27/12/2026 UTC

O último registro da primeira janela foi às 02:27:13, com 44.783 segundos e 150 amostras. O log do supervisor termina sem registrar a saída do mascote. O Windows registrou o evento 23 de TerminalServices-LocalSessionManager às 02:30:24, na sessão 10 do usuário. O evento 42 de Kernel-Power veio às 02:30:29. Às 14:29:49, o evento 21 registrou a entrada do mesmo usuário na sessão 11. A última inicialização do sistema era de 14/12. A sequência é compatível com encerramento dos dois processos na saída da sessão. A pesquisa de eventos não recuperou códigos de saída individuais.

O supervisor retomou às 14:40:57, com a primeira amostra às 14:41:02. A sessão inclui o aprendizado alimentar do gêmeo. A verificação às 16:27 confirmou a mesma janela respondendo, 22 amostras, 6.310 segundos, zero lacunas, zero bytes novos de erro e zero reinícios do cérebro. O placar conservou 25/12/2026 como primeiro dia, com três dias registrados e zero dias com rede. O fechamento continua em 15/01/2027 UTC.

O novo monitor foi testado em pasta descartável. O atalho abriu uma única instância mesmo com uma segunda chamada. O teste preservou o CSV anterior, aguardou a nova medição e retirou o atalho ao receber a parada. A simulação de duas lacunas gerou dois arquivos de sessão independentes. Em produção, a chamada de retomada encontrou a trava ocupada e saiu. O Slime permaneceu aberto durante a investigação.

O estudo da seção 7.4 ficou em uma versão separada. Na cópia com dados temporários, a suíte completa passou em 242 segundos. A primeira execução restrita de Python falhou em dois testes de arquivos e permissões. A suíte executada no Windows com os mesmos arquivos passou, incluindo os 149 testes do cérebro e a comunicação entre o aplicativo e o processo local.
