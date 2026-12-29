# Slime · Plano de implementação da continuidade cognitiva

**Estado** — Fases 0 a 6 implementadas. O checklist registra a validação e os limites ainda pendentes.

**Base** — main em `8f98c51` · [Investigação, medições e justificativas](investigacao-cognitiva-8f98c51.md) · [Plano geral do projeto](pendencias.md)

## 1. Entrega que orienta o trabalho

O primeiro marco funcional será uma investigação que sobreviva a uma interrupção e a um reinício. O Slime deverá observar uma diferença, formular uma pergunta a partir dos dados, escolher quando voltar à mesa, testar uma explicação e encerrar o estudo. Tudo isso deve funcionar com Python e Ollama desligados.

**Começar por 0.1 e 0.2.** Antes de treinar outra rede, provar que a amostra preserva o que era conhecido no momento da escolha. Antes de valorizar um projeto, provar que a atividade ocorreu. As fases 0 a 3 entregam o primeiro marco. As fases 4 a 6 ampliam a duração e o alcance do aprendizado.

Os números entre parênteses remetem às 18 oportunidades da seção 6 do levantamento. Cada caixa representa uma alteração que pode ser revisada isoladamente. Marcar apenas depois de anexar o resultado do teste e a revisão correspondente.

|Fase|Depende de|Entrega verificável|Itens|
|---|---|---|---|
|0|Base atual|Comparação reproduzível e testes que expõem os erros atuais|Instrumentação|
|1|0|Experiências com ordem temporal e execução confirmadas|01–03|
|2|1|Resultado durável, interrupções e descoberta validada|04–06|
|3|2|Pergunta local que altera uma decisão futura|07–10|
|4|3|Identidade, esquecimento, hábitos e mudança de contexto|11–14|
|5|4|Vínculo, silêncio, recusa e transmissão familiar|15–16|
|6|1–5|Reflexão limitada e avaliação da política em execução|17–18|

## 2. Contratos de implementação

Os tipos e arquivos indicados como novos são propostas. Manter Windows PowerShell 5.1, WPF e C# compatível com o compilador de Add-Type atual. O [carregador](../slime.ps1#L4) inclui os arquivos `slime-*.cs` da raiz. Os testes compilam subconjuntos explícitos. Atualizar cada lista afetada na mesma alteração que introduzir uma dependência.

### Responsabilidades

|Componente atual|Alteração prevista|Limite|
|---|---|---|
|[SlimeMind](../slime-mind.cs) e [integração](../slime-mind.ps1)|Selecionar alternativas, registrar contexto prévio e atribuir resultados|Só a mente atualiza seus valores aprendidos|
|[Casa](../slime-home.ps1), [quarto](../slime-quarto.cs) e [oficina](../slime-workshop.ps1)|Confirmar início, tempo efetivo, resultado físico e interrupção|O desenho não dispara aprendizado|
|[SlimeGoals](../slime-goals.cs) e [SlimeStories](../slime-stories.cs)|Referenciar perguntas, recuperar evidências e preservar veto|Manter compatibilidade dos cinco estudos existentes|
|[SlimeTrainer](../slime-trainer.cs), [SlimeNight](../slime-night.cs) e [SlimeGate](../slime-gate.cs)|Treinar, validar e decidir quando aplicar previsões|A aprovação de uma saída não libera outra|
|[Python](../cerebro/__main__.py) e [contexto local](../slime-context.ps1)|Expressar fatos permitidos e propor passos com prazo|Nenhuma resposta tardia substitui projeto ativo ou altera permissões|

### Estruturas novas mínimas

|Tipo proposto|Campos indispensáveis|Invariante|
|---|---|---|
|`DecisionRecord` em `slime-experience.cs`|Versão, indivíduo, sessão, sequência, UTC, tempo ativo, origem, ação estável, revisão do movimento, contexto, ponteiro para amostra prévia, previsões, projeto opcional|Imutável após a seleção. Guardar cópia dos vetores mutáveis|
|`OutcomeRecord` no mesmo arquivo|ID da decisão, início confirmado, duração efetiva, estado terminal, causa, efeitos observados, horizontes disponíveis e origem da evidência|Um encerramento por ID. Medição ausente não equivale a zero|
|`RoomStudy` em `slime-study.cs`|ID, objeto, verbo, condição comparada, evidências, previsão simples e condicionada, próxima observação, orçamento, validade, estado, última sequência aplicada|Nunca guardar código executável, comandos ou texto livre como condição|
|`MemoryCue` em `slime-stories.cs`|Referência ao episódio, objeto, lugar, condição, agente, origem, data e força|Recuperar uma lembrança não adiciona evidência|

**Identidade dos dados.** Usar a tupla indivíduo, sessão e sequência para correlacionar eventos. Para movimentos recicláveis, combinar nome ou slot com versão. Para objetos, usar chave estável e versão do catálogo. Não persistir a posição do objeto no JSON como identidade. Preservar ordem das sete necessidades, 48 entradas, 39 saídas e leitura dos registros legados de 64 bytes.

**Estados da execução**

```text
selecionada → iniciada → concluída | parcial | interrompida | desconhecida
selecionada → inviável
```

Uma escolha inviável pode informar o modelo de disponibilidade. Só uma experiência iniciada fornece evidência de efeito. Acompanhamentos de 60 segundos e da próxima oportunidade são anexos identificados por ID e horizonte. Não reabrem o desfecho. Sem associação confiável, guardar o evento como contexto e não atribuir prêmio ao último ato por proximidade.

## 3. Sequência de trabalho

### Fase 0 · Fixar a referência

- [x] **0.1 — Reproduzir a base.** Executar os comandos da seção 6 em processos separados. Registrar revisão, versão do PowerShell, sementes, duração, saída e falhas. Comparar com os cinco perfis e seis sementes do levantamento. Usar somente dados sintéticos.
  - [Saída da base](fase-0-referencia.txt) · 6/6 passaram. Os seis perfis corporais e os cinco perfis da rede reproduziram o levantamento, inclusive a recuperação em três dias.
- [x] **0.2 — Criar três testes de regressão.** Em [SlimeTrainChecks.cs](../tests/SlimeTrainChecks.cs), testar dois futuros diferentes partindo do mesmo estado. Em [Test-Home.ps1](../tests/Test-Home.ps1), forçar lazer substituído por sono. Em [Test-Quarto.ps1](../tests/Test-Quarto.ps1) e no teste da casa, repetir o mesmo minuto ativo com intervalos de 100 e 250 ms. Registrar a falha atual antes da correção correspondente.
  - Com `-Phase0`, os três testes falharam como previsto em 8f98c51. Train registrou +1 e −1 na entrada 41 para o mesmo ato. Home reduziu o gosto de 0,50 para 0,44 durante sono. Quarto realizou 10 e 4 experimentos por minuto a 100 e 250 ms. Os testes exigem o comportamento corrigido na fase 1.
- [x] **0.3 — Separar as fontes de acaso.** Em [SlimeLives.cs](../tests/SlimeLives.cs) e [SlimeEffects.cs](../tests/SlimeEffects.cs), controlar sementes do indivíduo, ambiente e política separadamente. Injetar relógio de teste. A instrumentação não pode consumir números aleatórios da política.
  - Effects aceita `-FirstSeed`, Lives aceita `-IndividualSeed`. Ambos recebem `-EnvironmentSeed`, `-PolicySeed` e `-StartDate` (calendário virtual). Informar `-PolicySeed` ativa fluxos independentes, com incremento por indivíduo. Sem parâmetros novos, os resultados de 30 e 60 dias coincidiram com a base. Effects reproduziu duas vezes o mesmo dia com política 811. Lives passou em 60 dias com indivíduo 57, ambiente 173 e política 811.
- [x] **0.4 — Observar sem interferir.** Em [SlimeReview](../slime-review.cs), contar oportunidades, escolhas, execuções, bloqueios, pausas voluntárias e previsões decisivas. Uma previsão é decisiva quando removê-la muda a escolha mantendo o mesmo sorteio.
  - [Test-Review.ps1](../tests/Test-Review.ps1) reproduziu as 10 mil decisões e o estado final com e sem observador. Foram 6.129 pausas, 3.871 atos simulados e 1.584 trocas em 1.665 comparações sob previsões sintéticas. A comparação usa valores locais, preserva destino e exploração e exclui planos de imaginação. A janela Cérebro exibe totais da sessão. Execução conta início aceito ou plano enfileirado. O desfecho físico entra na fase 1.

**Aceite:** 10 mil decisões idênticas com coleta ligada e desligada. Os casos de regressão devem detectar seus respectivos defeitos na base. **Reversão:** desligar a coleta e conservar apenas os testes.

### Fase 1 · Corrigir a evidência

- [x] **1.1 — Congelar a previsão.** Integrar `SlimeMind.Begin`, `SlimeInstinct.CaptureAct` e `Write-SlimeMoment`. Registrar o instante e o índice da entrada realmente usada pela rede, inclusive se anterior à escolha. Se não houver previsão válida, marcar indisponível. Não chamar `SlimeNet.Step` uma segunda vez só para registrar.
  - `Test-Gate` e `Test-Train` passaram no PowerShell 5.1. A seleção guarda a referência UTC e o índice do momento, a cópia do vetor e a saída já calculada. A ausência de previsão usa NaN.
- [x] **1.2 — Unir ação e resultado.** Associar `Reward`, `FinishEffect`, `Send-SlimeState` e `Send-SlimeEvent` ao ID correto. Manter a última recompensa anterior como sinal legítimo. Impedir que a nova recompensa apareça em `State[41]` ou em qualquer outra entrada da própria previsão. Testar dois atos entre amostras, reação tardia, troca de movimento, suspensão e virada de dia.
  - `Test-Train -Phase0` passou com duas reações opostas, dois atos entre leituras, entrega tardia, movimento substituído, suspensão, meia-noite e veto. `Test-Mind` também passou. O vínculo usa sessão e sequência, com duração e desfecho no arquivo diário `.dec` de 96 bytes por evento.
- [x] **1.3 — Corrigir todos os consumidores.** Em `SlimeNet.Batch.Evaluate/Loss`, `SlimeNet.AdjustHeads`, `SlimeNight.Work` e [SlimeWorldModel.Train](../slime-dream.cs), definir explicitamente qual estado precede a ação e qual a sucede. Reproduzir os mesmos cortes da sequência recorrente. Excluir alvos de atos legados ambíguos do treino corrigido. Preservar usos válidos para presença e situação. Nunca usar um resultado de validação para rotular uma janela de treino.
  - `Test-Train -Phase0`, `Night`, `Dream`, `Gate`, `Lineage`, `Senses` e `Soul` passaram. A perda usa a entrada vinculada, a previsão de mundo exige uma transição inequívoca e as amostras reais registram cortes de 32 entradas. O conjunto de validação fica separado por dia.
- [x] **1.4 — Confirmar atividade doméstica.** Em `Update-SlimeHome`, separar lazer sugerido, plano efetivo e execução após chegada. Atualizar `Step-SlimeHomeTaste` uma vez por atividade efetiva. Se o trabalho ocupou toda a janela de lazer, o gosto anterior permanece intacto.
  - `Test-Home -Phase0` confirmou sono aos 0, 45 e 90 segundos e gosto por brincar estável em 0,50. A visita começa na chegada e usa o lazer efetivo. O computador só conta se houve consulta e o quarto exige experimento.
- [x] **1.5 — Separar tempo e apresentação.** Em `Update-SlimeHome`, [Step-SlimeQuarto](../slime-quarto.ps1) e `Update-SlimeWorkshop`, converter deslocamento e marcos de execução em tempo ativo. Preservar o ritmo visível de referência no piloto. Um atraso pode cruzar um marco uma única vez. Suspensão longa interrompe a tentativa e não acumula trabalho fictício.
  - `Test-Home -Phase0`, `Test-Quarto -Phase0` e `Test-Workshop` passaram. Os dois intervalos produziram dez experimentos em 60 segundos. Os testes cobrem o marco de 3,1 s, a interrupção de uma hora e a reabertura. A simulação acumula tempo ativo em passos de 100 ms e descarta atrasos superiores a dois segundos.

**Aceite da fase 1.** Os 19 scripts executados no Windows PowerShell 5.1 passaram. As três regressões agora rodam por padrão. A comparação dos 48 bytes de entrada deu igualdade para retornos +1 e −1. A reabertura preservou um único crédito e o caderno manteve a contagem de experimentos. Uma janela de 90 s ocupada por trabalho preservou o gosto por brincar e o progresso da oficina. O teste de backup confirmou a retenção dos arquivos .dec.

**Simulações.** Em 60 dias a rede venceu em 2 de 5 perfis e a trava em 5 de 5, com recuperação em três dias. Em 30 dias o tempo crítico aumentou em cinco das seis sementes. A maior diferença foi de 4.862 segundos em 864.000 na semente 3, ou 0,56 ponto percentual. A nova regra aceita um crédito por decisão. A contribuição de cada mudança para essa diferença ainda precisa de comparação isolada.

**Reversão.** Suspender treino dos atos com dados duvidosos, restaurar o modelo anterior e manter a decisão local disponível.

### Fase 2 · Aprender com consequências

- [x] **2.1 — Medir retorno sustentado.** Em `Drive`, `Begin`, `FinishEffect`, [SlimeRoutine.Land/Eat](../slime-routine.cs) e [SlimeRefuge.Finish](../slime-refuge.cs), registrar diferença entre desconforto esperado em repouso e desconforto observado. Usar o estado anterior e o mesmo intervalo. Separar esforço, alívio, reação social e informação. Censurar o horizonte se outra ação impedir atribuição.
  - `Test-Effects`, `Test-Refuge` e `Test-Habitat` passaram. O corpo e a espera usam a mesma evolução fisiológica. O saldo separa alívio, custo, reação e informação. A medição de 60 s é censurada por nova ação ou interrupção. A refeição usa a fome sem ingestão e o sono compara com recuperação normal no mesmo intervalo.
- [x] **2.2 — Separar falha de interrupção.** Estimar chance de concluir e resultado dado que concluiu. Reunião altera disponibilidade. Rota concluída com esforço alto altera custo. Não punir preferência por interrupção externa. Limitar crédito compartilhado aos três últimos passos necessários do mesmo projeto, sem multiplicar o prêmio.
  - `Test-Mind`, `Test-Effects`, `Test-Refuge`, `Test-Train` e `Test-Gate` passaram. A interrupção altera disponibilidade e deixa Q intacto. A falha física fica separada. O estudo confirmado divide a melhoria entre referência, ensaio e confirmação em 20%, 30% e 50%. O registro de crédito do estudo é explicativo e não cria pagamentos adicionais. O teste de dança mediu conclusão de 1,00 em contexto livre e 0,06 em reunião.
- [x] **2.3 — Validar descobertas.** Em `SlimeQuarto.Predict/Do/Progress/Choose`, capturar corpo inicial e as probabilidades dos oito efeitos antes de aprender. Comparar erro quadrático multiclasse do modelo simples e do condicionado ao corpo em observações futuras. Reservar exemplos de confirmação diferentes dos que geraram a hipótese. Separar surpresa visual, descoberta confirmada e XP.
  - Quarto e Home passaram. A previsão precede o aprendizado. Quatro ocorrências propõem a hipótese e outras quatro a confirmam se o erro quadrático somado for até 0,35 e exceder o modelo simples em até 0,05. A confirmação por corpo persiste no salvo q1. O teste de 4.000 escolhas ficou em 7.601 caracteres.
- [x] **2.4 — Implementar controles.** Comparar objeto previsível, caixa surpresa e objeto alterado no meio do ensaio. Na caixa, controlar também o estado corporal, pois ele transforma certos resultados sorteados. Medir falsas confirmações por mil oportunidades equivalentes.
  - Test-Quarto passou em 20 sementes. Na caixa, 4.000 tentativas distribuídas igualmente entre cinco corpos deram 25 falsas confirmações por mil no controle e zero com validação. Ambos identificaram 20 de 20 regras estáveis e 20 de 20 alteradas, com 40 previsões finais corretas.

**Aceite proposto:** reduzir falsas confirmações em pelo menos 50% sem perder mais de cinco pontos percentuais na identificação de regras reais. As 38 marcações anteriores são referência de investigação, não 38 falsos positivos comprovados. **Reversão:** desligar os novos termos de valor mantendo os registros para comparação.

**Investigação do tempo crítico.** O [simulador](../tests/SlimeEffects.cs) conta segundos em que pelo menos uma necessidade passa de 0,8. Cada semente tem 30 dias de oito horas avaliadas, totalizando 864.000 segundos. As 16 horas de sono diárias ficam fora da pontuação. A agenda de alimentação, carinho e digitação é igual nos pares. Os períodos de necessidades distintas podem se sobrepor.

Na fase 1, testei quatro versões com as mesmas seis sementes. Retirar somente a trava de crédito único reproduziu os seis totais da fase 0. Permitir crédito para qualquer ato iniciado, mantendo a trava de duplicação, reproduziu os seis totais da fase 1. Retirar ambas as restrições também reproduziu a fase 0. A mudança no crédito explica a diferença observada nesse ensaio. Na semente 3, o tédio crítico passou de 38.504 para 49.155 segundos, enquanto a fome caiu de 21.699 para 18.433. O tempo crítico de sono permaneceu igual.

| Semente | Fase 0 | Fase 1 | Fase 2 |
|---|---:|---:|---:|
| 1 | 357.475 | 358.323 | 361.353 |
| 2 | 373.868 | 377.716 | 367.426 |
| 3 | 227.749 | 232.611 | 235.001 |
| 4 | 348.479 | 348.013 | 347.927 |
| 5 | 210.059 | 210.308 | 210.111 |
| 6 | 204.926 | 205.677 | 207.303 |

**Comparação ampliada.** Nas primeiras seis sementes, a fase 2 reduziu o tempo crítico em média 588 s frente à fase 1. Nas 30 sementes contra a fase 0, a diferença média foi de −14,4 s, com aumento em 17 sementes. O intervalo t pareado de 95% para a média foi de −0,224 a +0,221 ponto percentual. A fome aumentou em média 706 s, o tédio caiu 870 s e o sono permaneceu igual. As outras quatro necessidades tiveram zero segundos críticos em ambas as versões.

O limite de um ponto percentual ficou abaixo do teto para a média. A avaliação por perfil continua aberta. As sementes 16 e 30 excederam um ponto percentual individualmente, com aumentos de 8.703 e 9.789 s. Nas duas, a fome caiu e o tédio aumentou. A semente 30 teve o maior aumento total, de 1,13 ponto percentual.

| Política de pausa | Semente 16 | Semente 30 |
|---|---:|---:|
| Fase 0 | 278.230 | 236.339 |
| Fase 2 | 286.933 | 246.128 |
| Sem favorecer gestos que aliviaram o tédio | 279.466 | 254.490 |
| Sem aumentar a chance de gesto na pausa | 278.838 | 262.237 |
| Sem os dois ajustes | 293.996 | 265.863 |
| Com `UseConsequences=false` | 279.510 | 239.414 |

Mantive os dois ajustes porque retirar qualquer um piorou o resultado da semente 30. O teste de repouso da mente passou com o acréscimo máximo de 0,12 na probabilidade de gesto. O acréscimo de 0,55 reduziu demais o repouso. A comparação usa agendas sintéticas e a janela de sono fixa explica a igualdade da pressão de sono.

**Reprodução.** Em processos separados, execute [Test-Effects.ps1](../tests/Test-Effects.ps1) com `-Days 30 -FirstSeed 1` e repita com 7, 13, 19 e 25. Para o controle, acrescente `-Baseline` apontando para o diretório com os seis arquivos C# da revisão 8f98c51. O campo `critico` conta a união dos intervalos e `porNecessidade` mostra os tempos individuais.

**Regressão.** Passaram Acts, Context, Dream, Effects, Gate, Home, Impact, Lives em 60 dias, Mind, Night, Quarto, Refuge, Review, Train e Workshop. O teste da brasa também confirmou erro menor com o corpo inicial na previsão de oito tentativas futuras.

### Fase 3 · Primeiro projeto retomável

- [x] **3.1 — Formar uma pergunta.** Implementar `RoomStudy` sem aumentar o enum `SlimeGoals.Need`. Diante de resultados divergentes para o mesmo objeto e verbo, comparar uma condição por vez. Exigir oportunidade segura, evidência identificável e hipótese que admita refutação.
  - Test-Continuidade passou com a pedra de gelo real. Os episódios 1 e 3 registraram gelo no corpo seco e água no quente. A pergunta só oferece o ensaio com corpo compatível e previsão segura. O enum continua com cinco necessidades.
- [x] **3.2 — Persistir e retomar.** Integrar `SlimeGoals.Advance/Change/Save/Load`, [estado do mundo](../slime-world.ps1) e `SlimeStories`. Começar com uma pergunta ativa e até duas suspensas. Salvar a próxima condição útil. Ao reiniciar, revalidar ambiente, prazo e permissão antes de atribuir prioridade.
  - Continuidade, Refuge e Quarto passaram. O salvo do quarto preserva pergunta, episódios, próxima condição e veto. A reabertura exige permissão, confere o objeto e encerra a pergunta após sete dias. O registro de objetivos recupera a pergunta somente na mesma sequência de efeitos.
- [x] **3.3 — Recuperar evidência.** Buscar no máximo três episódios pertinentes e um contrário quando disponível. Registrar quais mudaram a estimativa. Comparar a decisão com e sem lembrança, preservando o mesmo sorteio e sem executar a alternativa.
  - Test-Continuidade e Quarto passaram. Em 100 sementes, a escolha do contraste ocorreu 46 vezes com lembranças pertinentes, uma vez sem influência e duas com efeitos embaralhados. A comparação reutiliza o sorteio e não executa a alternativa. O registro limita a recuperação a três episódios e um contrário.
- [x] **3.4 — Dar influência à pergunta.** Em `SlimeMind.Rank/Choose`, oferecer vantagem limitada para voltar à casa quando houver oportunidade. Em `Get-SlimeHomePlan` e `Select-SlimeHomeActivity`, considerar o estudo no lazer. Em `SlimeQuarto.Choose`, priorizar o teste compatível. Preservar opção de esperar. Não somar três vezes o mesmo ganho no cálculo de um único passo.
  - Continuidade, Home e Mind passaram. O bônus de ida à casa é limitado a 0,15. Lazer e quarto usam decisões separadas. O primeiro ensaio retomou 78 de 100 perguntas em três oportunidades no quarto. Com ajuste do peso do teste, foram 83 de 100. Fome e repouso seguem disponíveis.
- [x] **3.5 — Proteger a continuidade.** Em `Set-SlimeWillPlan`, `Step-SlimePlan` e `Receive-SlimeImpulse`, identificar origem e validade do plano. Uma proposta de linguagem pode competir na próxima decisão. Uma ação explícita de controle tem precedência imediata.
  - Context, Home e Impact passaram. O plano registra origem, prazo e ID de estudo. Uma resposta atrasada fica disponível para a próxima decisão. Esconder por comando cancela imediatamente o plano e a proposta anterior.
- [x] **3.6 — Criar teste de integração proposto** `tests/Test-Continuidade.ps1`. Executar o roteiro da seção 4 com gravação em diretório temporário, sem interface, Python ou rede.
  - Test-Continuidade passou com os objetos de slime-quarto.json e fotografias temporárias do mundo. A interrupção manteve seis tentativas e zero XP. A reabertura preservou o ensaio 7 e a confirmação 9, sem reaplicar efeitos. A caixa surpresa e o veto foram verificados sem janela, Python ou rede.

|Estado do estudo|Evento|Próximo estado|
|---|---|---|
|Candidato|Há contraste testável e orçamento|Aguardando oportunidade|
|Aguardando oportunidade|Corpo compatível e teste escolhido|Em execução|
|Em execução|Interrupção ou condição perdida antes do teste|Suspenso, sem resultado inventado|
|Suspenso|Condições revalidadas|Aguardando oportunidade|
|Em execução|Observação nova e válida|Aguardando confirmação ou encerrado|
|Aguardando confirmação|Contraste independente disponível|Em execução|
|Qualquer estado aberto|Evidência suficiente, prazo vencido ou orçamento esgotado|Encerrado com conclusão ou inconclusivo|
|Qualquer estado aberto|Veto do usuário|Vetado, sem retomada automática|

**Aceite proposto:** retomar pelo menos 80% dos estudos ainda úteis nas três próximas oportunidades elegíveis. Medir oportunidades pela disponibilidade da condição antes da escolha, inclusive quando o Slime preferir outra coisa. **Reversão:** desligar a influência dos estudos e manter a rotina anterior.

**Resultado do piloto.** [Test-Continuidade](../tests/Test-Continuidade.ps1) reutiliza a mesma fotografia de uma pergunta suspensa. Em 100 sementes, 83 escolheram o teste em até três oportunidades com corpo compatível no quarto. O contador avança antes da escolha, mesmo quando outro objeto é escolhido. A medição cobre a escolha na mesa. A ida à casa e o lazer foram verificados separadamente. A troca do efeito do gelo refutou a hipótese e uma fotografia truncada foi rejeitada. A chave `StudyInfluence` desliga a vantagem mantendo o registro.

**Investigação das sementes 16 e 30.** A instrumentação do simulador separou digitação, pausa sem ação, deslocamento e outras ações. Na semente 16, o tédio crítico durante pausa sem ação passou de 15.383 s na fase 0 para 23.197 s na fase 2. Na semente 30 passou de 40.835 para 50.297 s. Os deslocamentos responderam por mais 4.404 e 2.432 s, respectivamente.

| Política testada | Semente 16 | Semente 30 |
|---|---:|---:|
| Referência 8f98c51 | 278.230 | 236.339 |
| Fase 2 | 286.933 | 246.128 |
| Crédito de refeição restaurado | 284.761 | 240.662 |
| Punição por interrupção restaurada | 277.265 | 229.539 |
| Disponibilidade em todos os contextos da escolha principal | 288.905 | 239.005 |
| Disponibilidade na escolha de gestos durante a pausa | 277.674 | 242.170 |

A punição por interrupção melhorou os totais, mas alterava a preferência aprendida. Mantive o crédito único e apliquei a estimativa de disponibilidade apenas à seleção dos gestos da pausa. A penalidade depende da proporção de interrupções no contexto atual e não altera Q. A semente 16 ficou 556 s abaixo da referência. A 30 ficou 5.831 s acima, ou 0,67 ponto percentual.

**Validação em 30 sementes.** A pior diferença frente à fase 0 foi de 6.976 s na semente 2, ou 0,81 ponto percentual. Houve aumento em 16 sementes. A média caiu 418 s, com intervalo t pareado de 95% entre −0,252 e +0,155 ponto percentual. Em média, a fome aumentou 693 s, o tédio caiu 1.377 s e o sono permaneceu igual. A comparação usou o mesmo protocolo de 30 dias da fase 2. O simulador não inclui visitas ao quarto, portanto esta comparação mede o ajuste dos gestos de pausa.

**Regressão.** Passaram os 16 scripts Continuidade, Quarto, Refuge, Context, Home, Impact, Effects em 30 dias, Mind, Train, Gate, Night, Dream, Lives em 60 dias, Review, Acts e Workshop.

### Fase 4 · Identidade ao longo do tempo

- [x] **4.1 — Consolidar e esquecer.** Em `SlimeStories`, `SlimeMoments.Thin`, `SlimeNight.Work` e [SlimeSoul](../slime-soul.cs), manter episódio recente, resumo verificável e marco de mudança. Testar limites iniciais de 512 episódios e 64 marcos por indivíduo. Preservar exceções e amostras neutras.
  - Senses, Refuge, Soul, Night e Backup passaram. A memória mantém até 512 episódios e 64 mudanças, com 24 relatos visíveis por tipo. Os agregados usam fontes de pelo menos dois dias e são recalculados após expurgo. O resumo diário é verificado contra os momentos retidos. Dias reduzidos ficam fora do treino e da validação.
- [x] **4.2 — Tornar a personalidade testável.** Em `Grow`, `CharacterDay`, `DriftTrait` e `Rank`, ajustar confiança por domínio com histórico de tentativas controláveis. Preservar limites mensais. Comparar indivíduos de mesmo estado inicial com histórias diferentes e depois trocar as histórias.
  - Effects, Mind e Expression passaram. Dois indivíduos da mesma semente receberam oito conclusões ou oito falhas. A troca do histórico transferiu o ajuste de movimento sem alterar o de exploração. A interrupção externa preservou a confiança. A recarga e o expurgo foram testados, com limite mensal de cinco pontos.
- [x] **4.3 — Aprender hábitos.** Em `LearnHabit`, `UpdateHabit` e `RestFraction`, detectar pares e trincas ligados a pistas recorrentes. Comparar o benefício com espera e alternativas. Aplicar saturação por resultado. Testar extinção quando o benefício desaparecer.
  - Effects, Refuge e Mind passaram. Dois dias com a mesma sequência formaram dois pares e uma trinca. A influência depende do contexto, do ganho frente à espera e às alternativas e da saciedade por família de resultados. O ensaio de falha removeu as duas sequências que terminavam no ato desvalorizado. A recarga e o expurgo foram verificados.
- [x] **4.4 — Detectar mudança.** Em `Sense`, `Usual` e [Update-SlimeCuriosity](../slime-brain.ps1), comparar médias de erro rápida e lenta por faixa horária. Tratar sensor indisponível como desconhecido. Testar feriado, mudança de turno e retorno.
  - Mind, Curiosity, Senses, Dream e Effects passaram. Presença e digitação usam tempos observados independentes. A divergência entre as médias rápida e lenta exige dois erros consecutivos no mesmo sentido. Um feriado e sete leituras indisponíveis preservaram a rotina. A troca de turno e o retorno foram detectados após recarga.

**Aceite proposto:** identificar a opção vantajosa em 80% dos cenários identificáveis e adaptar-se à inversão em até dez oportunidades na mediana. Nenhuma referência ativa a dado eliminado. **Reversão:** desativar recuperação nova e reconstruir índices apenas de fontes permitidas.

**Identificação e inversão.** [Test-Identidade.ps1](../tests/Test-Identidade.ps1) comparou dois movimentos de mesma duração, com resultados opostos e alternância da opção vantajosa entre 40 sementes. O teste mede a ordem de preferência entre os dois movimentos antes do sorteio. Foram 40 acertos em 40 casos. A mediana de adaptação caiu de 13 para cinco oportunidades após exigir dois erros consecutivos no mesmo sentido para acelerar a atualização dos movimentos personalizados. A perda dos episódios de origem encerra um estudo aberto. Os controles `UseIdentity`, `UseHabits`, `UseChange` e `UseSummaries` permitem comparar a influência de cada mecanismo.

**Semente 2.** A fase 3 acrescentou 6.976 segundos críticos frente à revisão 8f98c51. O tédio aumentou 6.953 s, sendo 5.895 s durante pausas sem ação e 1.532 s em deslocamentos. As demais categorias de tédio diminuíram 474 s. A fome caiu 4.533 s e o sono ficou igual. As necessidades podem se sobrepor. O total de gestos de pausa caiu de 30.207 para 24.881, apesar de a fração global de pausa cair de 0,595 para 0,584.

| Peso das interrupções na escolha de gestos | Semente 2 | Semente 16 | Semente 30 |
|---|---:|---:|---:|
| 0 | 367.426 | 286.933 | 246.128 |
| 0,15 | 375.379 | 285.832 | 240.780 |
| 0,30 | 376.306 | 277.424 | 239.991 |
| 0,45 · fase 3 | 380.844 | 277.674 | 242.170 |
| 0,60 | 383.278 | 282.512 | 241.156 |
| Fase 4 · peso 0,30 e novos mecanismos | 372.938 | 282.443 | 243.403 |

O peso 0,30 manteve as três sementes dentro da margem de um ponto percentual antes dos novos mecanismos. Com o ajuste de confiança inicial de 0,08, a semente 1 chegou a 367.116 s, 9.641 s acima da referência. Reduzi esse coeficiente a 0,04 e repeti as 30 sementes. Na semente 2, o tempo crítico caiu 7.906 s frente à fase 3 e 930 s frente à referência. O tédio ficou em 58.149 s, a fome em 27.650 s e o sono em 337.565 s.

**Validação em 30 sementes.** Frente a 8f98c51, 19 sementes tiveram aumento. A diferença média foi de +1.126 s por 864.000 s avaliados, com intervalo t pareado de 95% de −0,022 a +0,283 ponto percentual. O pior caso foi a semente 30, com +7.064 s ou +0,82 ponto percentual. Em média, o tédio subiu 1.369 s, a fome caiu 29 s e o sono ficou igual. A curiosidade teve três segundos críticos em uma semente. O simulador fixa o sono e não percorre o quarto.

**Horizonte longo.** A semente 2 completou 180 dias com 2.222.675 s críticos e 365 dias com 4.511.849 s críticos. Para repetir, execute `Test-Effects.ps1 -FirstSeed 2 -SeedCount 1 -Days 180` e depois com `-Days 365`. São ensaios de duração em uma semente, sem comparação pareada de longo prazo.

**Regressão.** Passaram Curiosity, Identidade, Effects, Mind, Expression, Refuge, Continuidade, Quarto, Senses, Backup, Soul, Night, Train, Gate, Review, Impact, Home, Context, Dream e Lives em 60 dias. A trava venceu nos cinco perfis do teste Lives e a recuperação após mudança levou três dias.

### Fase 5 · Relações sociais

- [x] **5.1 — Separar modalidades.** Em `MaySpeak`, `DeliveredSpeech`, `ReactToSpeech` e [fila de intenções](../slime-intentions.ps1), distinguir convite, gesto, fala, ausência de resposta e recusa. Vincular reação à entrega confirmada.
  - Mind, Brain, Context, Expression e Gate passaram. A entrega confirmada abre uma janela de 60 s por modalidade. Reações fora da janela, duplicadas ou de outra modalidade são ignoradas. A ausência de resposta preserva a preferência e a recusa impede nova tentativa na janela. Reunião e vídeo bloqueiam os três tipos de contato.
- [x] **5.2 — Permitir silêncio e recusa.** Em `Get-SlimeWillingness`, `Invoke-SlimeSuggestion` e [pensar](../cerebro/espontaneo.py), considerar o custo de abandonar um projeto e vetar fala espontânea de propensão zero. Filtrar localmente a falta de assunto antes de chamar o modelo. Não aplicar recusa a comandos de controle.
  - Context, Brain, Mind e os nove testes de test_espontaneo.py passaram. Sem assunto elegível ou com a mesma tela, nenhuma chamada é feita. Propensão zero impede a redação da fala. O convite opcional perde prioridade diante do estudo e o comando explícito de prensa tem precedência.
- [x] **5.3 — Testar tradição familiar.** Em `SplitFamily`, `TickTwin`, `MergeMeals` e [Update-Twin](../slime-twin.ps1), diferenciar observação herdada e resultado diretamente vivido. Exigir escolha independente dos dois para classificar uma prática como tradição compartilhada.
  - Refuge, Lineage, Mind, Home e Impact passaram. A herança e as propostas alternadas ficam separadas de duas escolhas independentes concluídas. O gêmeo registra a própria fome e o próprio cansaço. A fusão preserva os relatos e a troca da dupla encerra a concordância. No controle de refeição, o alívio do cansaço foi 0,1485 com comunicação e 0,0486 sem comunicação.

**Aceite:** nenhum contato espontâneo bloqueado chega ao usuário. Nenhum pedido ao modelo quando falta assunto elegível. Comparar a dupla com controle sem comunicação. **Reversão:** desativar influência social adicional sem alterar permissões ou fundir históricos.

**Investigação da semente 30.** Na fase 4, o tempo crítico foi de 243.403 s contra 236.339 s em 8f98c51. O tédio subiu de 65.012 para 74.656 s. Desse aumento de 9.644 s, 7.898 ocorreram em pausas sem ação, 1.490 em deslocamentos e 256 nas demais situações. A fome caiu 1.361 s e o sono ficou igual. Houve 1.249 gestos de pausa a menos. A fração total de pausa caiu de 0,611 para 0,608. Os intervalos críticos de necessidades distintas podem se sobrepor.

| Peso das interrupções na escolha de gestos | Semente 30 | Semente 2 | Semente 16 |
|---|---:|---:|---:|
| 0 | 240.683 | 378.083 | 280.782 |
| 0,15 | 234.985 | 378.174 | 285.965 |
| 0,30 · fase 4 | 243.403 | 372.938 | 282.443 |
| 0,45 | 242.056 | 378.161 | 283.823 |
| 0,60 | 240.686 | 376.637 | 285.124 |

Mantive o peso 0,15 após repetir as 30 sementes. Na semente 30, o tempo crítico caiu 8.418 s frente à fase 4 e 1.354 s frente à referência. O tédio caiu para 62.967 s, com 40.650 s durante pausas sem ação. A fome ficou em 21.415 s. O ajuste afeta a seleção por disponibilidade e preserva o valor aprendido dos gestos.

**Comparação pareada.** Frente a 8f98c51, 16 das 30 sementes tiveram aumento. A diferença média foi de +1.133 s por 864.000 s avaliados, com intervalo t pareado de 95% entre −0,015 e +0,277 ponto percentual. A pior diferença foi de +7.735 s na semente 16, ou +0,90 ponto percentual. A média ficou 6,4 s acima da fase 4. A simulação de necessidades fixa a agenda de eventos e não percorre a fila de intenções nem a vida da dupla. Os testes sociais usam cenários próprios.

**Controle social.** Em duas cópias com o mesmo histórico de alimentação, o ensaio de quatro refeições gerou uma sugestão de uva após a fusão. A prova individual aliviou 0,1485 de cansaço com comunicação e 0,0486 com a escolha de maçã no controle sem comunicação. A sugestão sozinha não caracteriza tradição. O registro compartilhado exige duas escolhas independentes concluídas na mesma geração. `UseSocial` controla a influência das reações sobre a preferência de fala e `UseFamilyCommunication` controla a transmissão de escolhas. O bloqueio por recusa continua ativo nos dois modos.

**Regressão.** Passaram 22 scripts PowerShell e nove testes Python de fala espontânea. O primeiro ensaio de Lives reutilizava o identificador de entrega e pontuava reações a falas descartadas. Depois de atribuir um ID por instante e exigir a entrega confirmada, o teste de 60 dias passou nos cinco perfis com a trava ativa. O perfil avesso a falas manteve zero exemplos de fala liberados pela trava. A recuperação após mudança levou três dias.

### Fase 6 · Reflexão e validação da política

- [x] **6.1 — Rever a própria rotina.** Em `SlimeReview.Observe/Markdown` e `SlimeNight.Work`, detectar erro recorrente, ciclo improdutivo ou meta abortada. Abrir no máximo uma pergunta por revisão ociosa. Usar [Experimentos](../cerebro/experimentos.py) apenas como integração opcional. Restringir comparações aleatórias ao mundo virtual.
  - Review, Night, Acts, Lineage e Refuge passaram. A revisão considera sete dias, prioriza duas metas abortadas, três repetições sem alívio no mesmo contexto ou três perdas recorrentes por cabeça. A pergunta fica registrada na revisão ociosa e sobrevive ao reinício. A observação preservou as 10 mil decisões e o estado final.
- [x] **6.2 — Comparar políticas em mundos independentes.** Em `SlimeLives.Slot/Run`, deixar cada agente executar suas próprias decisões sob agenda externa pareada. Preservar também o ensaio atual de previsão. Medir separadamente as quatro cabeças da rede.
  - Test-Lives passou em 60 dias com 30 trios de sementes por perfil. O ensaio de previsão continua separado. Em sete dias adicionais, cada política recebeu a mesma agenda em um mundo próprio, com estado, rede e gerador independentes. O resultado primário é o saldo de recompensas e reações por oportunidade permitida.
- [x] **6.3 — Avaliar promoção.** Em `SlimeGate.Score`, `Head.Close`, `SlimeInstinct.Hint` e `SlimeNight.CheckCandidate`, manter a trava vigente como controle. Testar regras candidatas sem influência antes de promover. Reportar exemplos disponíveis, aplicados e decisivos por perfil.
  - Gate, Night, Review, Dream, Train, Instinct e Lives passaram. A candidata usa margem de 0,01 por exemplo e recua após dois dias de perda. A trava vigente continua autorizando as previsões. O teste de sete dias rejeitou empates e ganhos inconclusivos. A candidata empatou com a vigente nos cinco perfis e não foi promovida.

**Aceite proposto:** intervalo de confiança pareado de 95% acima de zero no benefício primário, sem violar os limites da seção 6. **Reversão:** manter trava e modelo anteriores sempre que a vantagem for inconclusiva.

**Ensaio de políticas.** Execute `tests/Test-Lives.ps1 -Days 60 -PolicyTrials 30`. O ensaio de previsão manteve duas vitórias da rede e cinco da trava, com recuperação em três dias após mudança de turno. A simulação comportamental usou pesos congelados e sete dias adicionais com agendas pareadas. Cada oportunidade permite receber +1 por resultado positivo ou −1 por resultado negativo de um ato ou fala. A espera contribui com zero. O saldo é dividido pelas oportunidades permitidas. Os intervalos usam 4.000 reamostragens dos pares, sem contar instantes como réplicas independentes.

| Perfil | Atos | Falas | Situação | Presença |
|---|---:|---:|---:|---:|
| Fixo | 840 / 0 / 0 | 840 / 0 / 0 | 840 / 840 / 0 | 10.080 / 10.080 / 2.400 |
| Noturno | 840 / 0 / 0 | 840 / 0 / 0 | 840 / 840 / 0 | 10.080 / 10.080 / 2.400 |
| Caótico | 1.573 / 279 / 97 | 1.573 / 1.523 / 184 | 1.573 / 1.523 / 0 | 10.080 / 10.080 / 4.876 |
| Avesso a falas | 840 / 0 / 0 | 840 / 0 / 0 | 840 / 480 / 0 | 10.080 / 10.080 / 2.400 |
| Mudança | 840 / 0 / 0 | 840 / 0 / 0 | 840 / 840 / 0 | 10.080 / 10.080 / 2.400 |

Cada célula mostra oportunidades disponíveis, aplicações e decisões alteradas na política vigente. A candidata teve os mesmos totais. O ganho pareado da candidata contra a vigente foi zero em todos os perfis, com IC95 de zero a zero. O tempo crítico também empatou. A candidata ficou em sombra. No perfil caótico, a cabeça de atos isolada ganhou 0,00576 por oportunidade frente à política sem rede, com IC95 entre −0,01979 e +0,03212. A trava completa teve ganho de −0,00853, com IC95 entre −0,03843 e +0,02123. Os demais perfis empataram com a política sem rede. A cobertura de presença inclui a previsão de chegada, mesmo quando a antecipação não altera o saldo de atos e falas.

**Semente 16.** Frente à revisão 8f98c51, a fase 5 teve +7.735 s críticos. O tédio passou de 25.035 para 37.951 s, com +7.938 s de pausa sem ação e +3.831 s em deslocamentos. Os demais estados somaram +1.147 s de tédio. A fome caiu de 23.638 para 18.979 s e a pressão de sono permaneceu em 256.303 s. Os períodos se sobrepõem. Houve 2.586 gestos de pausa a menos, mesmo com a fração total de pausa caindo de 0,633 para 0,630.

| Variação isolada na fase 5 | Segundos críticos na semente 16 |
|---|---:|
| Controle vigente | 285.965 |
| Sem confiança por domínio | 286.733 |
| Sem influência dos hábitos | 281.613 |
| Sem detecção de turno | 285.965 |
| Sem penalidade por interrupção nos gestos | 280.782 |
| Sem aumento de chance de gesto na pausa | 297.414 |
| Sem preferência pelo alívio de tédio | 280.217 |
| Peso do alívio de tédio 0,20 | 275.270 |
| Peso do alívio de tédio 0,28 | 273.024 |

Retirar a preferência pelo alívio fez as sementes 3 e 30 excederem a referência em 22.287 e 22.303 s. O peso 0,20 piorou a semente 21 em 9.460 s. O peso 0,28 reduziu o tempo crítico da semente 16 em 12.941 s frente à fase 5 e manteve todos os 30 casos dentro da margem. O ganho médio frente ao controle foi de 674 s, mediana de −269 s e IC95 de −1.159 a +2.609 s em 10.000 reamostragens. O intervalo inclui zero. Mantive o peso 0,35. A repetição da semente 16 com a política vigente confirmou 285.965 s. A simulação de necessidades usa agendas fixas e não ativa a rede.

**Limites da avaliação.** A avaliação de política mantém modelos e travas congelados no início do ensaio. A validação noturna de modelos compara perdas diárias de sete dias separados do treino. Os testes não cobrem todos os limites de desempenho visual, memória e execução local da seção 6. Não houve promoção da regra candidata.

**Regressão.** Passaram os 25 scripts Review, Gate, Night, Instinct, Train, Dream, Acts, Lineage, Mind, Effects, Refuge, Home, Quarto, Context, Brain, Continuidade, Identidade, Curiosity, Backup, Soul, Senses, Impact, Expression, Workshop e Lives. A verificação de diferenças do Git passou.

## 4. Teste de ponta a ponta do primeiro marco

Usar os objetos reais de [slime-quarto.json](../slime-quarto.json). O roteiro controla as condições do teste, sem inserir no código de produção uma preferência por gelo.

|Passo|Preparação e estímulo|Resultado verificável|
|---|---|---|
|1|Apresentar o mesmo verbo sobre a pedra de gelo com corpo seco e quente, em oportunidades distintas|Registrar corpo anterior e efeitos divergentes. O estudo nasce dos episódios|
|2|Oferecer lazer com a condição adequada e interromper antes de aplicar o efeito|Preservar pergunta. Nenhuma observação nova nem XP|
|3|Salvar, fechar e carregar com outro relógio de sessão|Preservar ID, evidência e condição buscada. Não restaurar um quadro intermediário|
|4|Simular fome prioritária e, depois, uma oportunidade segura|Atender a fome e reavaliar a pergunta. Não provocar dano para fabricar o estado quente|
|5|Comparar cópias com pergunta ativa, pergunta sem influência e memórias embaralhadas|Comprovar em várias sementes que o retorno informativo aumenta especificamente com a evidência correta|
|6|Fornecer dados independentes até confirmar ou refutar a relação|Encerrar com justificativa verificável. A visita seguinte perde o bônus do estudo|
|7|Repetir com caixa surpresa, veto e reinício após aplicação do efeito|Ruído não garante descoberta. Veto persiste. Nenhum efeito é aplicado duas vezes|

## 5. Persistência e recuperação

1. **Versão inicial.** Propor um registro complementar numérico de experiências em subdiretório separado dos arquivos diários legados. Não introduzir novos arquivos compatíveis com o padrão de leitura dos binários antigos. Manter os estudos locais na mesma fotografia versionada do estado de quarto sempre que forem atualizados juntos.
2. **Gravação.** Usar o padrão de [Write-SlimeFile](../slime-data.ps1#L1) para fotografias. Para eventos, validar versão, tamanho e ID antes de aceitar. Não presumir atomicidade entre arquivos. Guardar a última sequência aplicada junto do estado que ela alterou.
3. **Falha.** Se houver desfecho já aplicado, ignorar duplicata. Se só existir início sem confirmação de resultado, marcar desconhecido e reavaliar. Nunca repetir efeito físico para preencher a lacuna. Testar truncamento, queda antes e depois da troca, disco indisponível e versão desconhecida.
4. **Privacidade.** Guardar categorias permitidas e IDs locais. Excluir conteúdo de janela, teclas, áudio e texto pessoal da nova telemetria. Ao apagar dados, invalidar índices, estudos e resumos dependentes. Retirar de uso modelos afetados quando não houver como isolar a contribuição removida. Verificar exportação, restauração e esquecimento.
5. **Ativação.** Cada mecanismo deve admitir desligado, observação sem influência e ativo. No modo de observação, não consumir sorteios da política nem executar uma segunda ação. Se um arquivo novo falhar, manter o núcleo anterior disponível.

## 6. Validação antes de promover uma fase

Comandos existentes, a partir da raiz. Rodar cada teste em um processo novo para evitar colisões de tipos C#.

```powershell
powershell.exe -NoProfile -STA -File .\tests\Test-Train.ps1
powershell.exe -NoProfile -STA -File .\tests\Test-Senses.ps1
powershell.exe -NoProfile -STA -File .\tests\Test-Home.ps1
powershell.exe -NoProfile -STA -File .\tests\Test-Quarto.ps1
powershell.exe -NoProfile -STA -File .\tests\Test-Effects.ps1 -Days 30
powershell.exe -NoProfile -STA -File .\tests\Test-Lives.ps1 -Days 60
```

|Mudança|Cobertura complementar já disponível em tests/|
|---|---|
|Corpo e rotina|Test-Mind.ps1, Test-Impact.ps1, Test-Refuge.ps1, Test-Workshop.ps1|
|Instinto e imaginação|Test-Instinct.ps1, Test-Gate.ps1, Test-Review.ps1, Test-Dream.ps1, Test-Night.ps1|
|Identidade e recuperação|Test-Backup.ps1, Test-Soul.ps1, Test-Lineage.ps1|
|Interação|Test-Context.ps1, Test-Brain.ps1, cerebro/test_espontaneo.py|

**Simulações propostas.** Começar com 30 conjuntos de sementes por cenário. Comparar base, correções isoladas, curiosidade, projeto e sistema completo. Rodar 30 e 60 dias para regressão e mudança de rotina. Projetar ensaio adicional para 180 e 365 dias com retenção, falhas e reinícios. O script Test-Lives atual aceita somente 20 ou 60 dias. Reservar sementes inéditas para a comparação final.

**Limites de validação.** Os resultados das medições estão na seção de desempenho visual e memória.

- Zero violações de permissão, efeitos duplicados e experiências imaginadas contadas como reais.
- Limite superior do intervalo de 95% para aumento do tempo crítico inferior a um ponto percentual por perfil. Medir cada necessidade separadamente.
- Sem Python e Ollama, preservar pelo menos 95% da taxa de conclusão das tarefas locais, com base de comparação diferente de zero.
- Medir diversidade por contexto, ciclos improdutivos, silêncio voluntário, adaptação, erros de previsão, cobertura da rede e autonomia por oportunidade. Registrar pior perfil além da média.
- Acréscimo p95 de até 1 ms por decisão no thread visual, piora p99 de quadro até 5%, até 8 MiB adicionais de memória residente e 16 MiB de dados novos compactados por indivíduo. Respeitar o limite de CPU do plano geral. Medir com cena visível e invisível.
- Manter treino cancelável, em prioridade baixa, sob alimentação externa e com ociosidade suficiente. Nenhum acesso ao modelo ou ao banco por quadro.

### Verificação de desempenho visual e memória

Referência `8f98c51` e versão local após a fase 6. Os resultados abaixo verificam os limites em cenários sintéticos. Uma caixa marcada indica que a medição foi executada. O resultado de cada limite é indicado separadamente.

- [x] **Dados compactados por indivíduo.** [Measure-SlimeStorage.ps1](../tests/Measure-SlimeStorage.ps1) mediu a gravação e a compactação de um dia sintético usando os serializadores de produção. A projeção usa 365 dias de oito horas, uma amostra a cada dez segundos, 180 dias recentes e 185 compactados. Cada ato tem seleção, início e conclusão, com um crédito a cada quatro atos. A diferença inclui os arquivos `.dec`, os resumos `.sum` e a retenção adicional de momentos em `.bin` frente à regra legada de um em seis. Os dados pessoais e o histórico do usuário ficaram fora do ensaio.
  - **Limite de 16 MiB excedido** com 480 atos por dia. O registro diário de 149.760 bytes resulta em 26.956.800 bytes de decisões recentes, 5.695.040 bytes de momentos adicionais e 10.545 bytes de resumos, totalizando 31,15 MiB adicionais. Com 240 atos por dia, o total projetado foi de 15,59 MiB. Com 96, foi de 6,25 MiB. Esses valores cobrem a série temporal. A margem disponível para os demais arquivos é de 0,41 MiB no caso intermediário.
- [x] **Cena visível e invisível.** [Measure-Slime.ps1](../tests/Measure-Slime.ps1) rodou 60 segundos por cena em cinco processos por versão, referência `8f98c51` contra a versão `a931118`. Os valores abaixo são medianas entre processos.
- [x] **Decisão no thread visual.** O p95 do ensaio no dispatcher passou de 0,005 para 0,020 ms. **Dentro do limite** de 1 ms adicional.
- [x] **Quadros.** O p99 do intervalo entre chamadas de pintura visíveis passou de 77,27 para 77,93 ms na mediana das três amostras. A maior piora entre pares foi de 1,34%, abaixo de 5%. O contador mede o ciclo de pintura do mascote no dispatcher WPF. Ele não mede o compositor do Windows.
- [x] **Memória residente.** Diferença mediana par a par de +2,7 MiB visível e +0,2 MiB invisível; após coleta de lixo, +2,0 e +0,4 MiB. **Dentro do limite** de 8 MiB. Amostras de um mesmo processo não servem como repetições: a primeira medição, com um processo por versão, indicou +9 MiB e não se confirmou.
- [x] **CPU.** Visível: 16,6% antes e 16,2% depois, de um núcleo. **Limite de 14,7% excedido nas duas versões.** Invisível: 5,0% e 6,9%, dentro do limite. Modelos externos ficaram desligados e não foram medidos.

### Registro de conclusão de cada alteração

```text
Tarefa e revisão:
Hipótese e métrica primária:
Arquivos e formatos alterados:
Teste que demonstrou o problema:
Comandos, sementes e ambiente:
Resultado antes e depois, incluindo o pior cenário:
Impacto de desempenho e privacidade:
Procedimento de reversão testado:
Decisão de ativar, manter em observação ou rejeitar:
```

**Critério final.** A implementação terá demonstrado continuidade quando uma experiência real mudar uma escolha futura, a mudança sobreviver ao reinício, a influência desaparecer ao retirar a evidência pertinente e o Slime conseguir parar sem precisar de ordem ou de uma fala gerada.

## Segundo Slime (parte 1), medido em 2026-12-29

60 s com os dois abertos, em 16 núcleos. CPU em % de um núcleo; memória privada do corpo mais o cérebro.

| Slime | CPU | Memória |
|---|---|---|
| primeiro | 12,2% | 213 MiB |
| segundo | 13,6% | 206 MiB |
| os dois | 25,8% (1,6% da máquina) | 419 MiB |

Não inclui o modelo local de linguagem. Uma única medição, sem controlar o que cada um fazia. Fechar o primeiro fechou o segundo.
