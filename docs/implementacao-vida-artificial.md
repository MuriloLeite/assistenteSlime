# Slime · Plano de implementação da vida artificial

**Revisão de 26/12/2026.** A proposta é dar ao Slime continuidade entre experiências. Quando ele fala, se move ou fica quieto, deve haver um motivo observável. Quando algo acontece em resposta, ele pode aprender com o resultado e mudar a próxima escolha.

A primeira prioridade é tornar confiável o que ele percebe e registra. Uma frase que nunca apareceu no balão, por exemplo, não pode contar como uma interação rejeitada. A segunda é usar melhor o corpo para expressar os estados da mente. A terceira é aprender quais ações funcionam e transmitir hábitos úteis ao gêmeo.

Este documento reúne o diagnóstico, os critérios de implementação e os testes das doze propostas do [levantamento dos agentes](vida-artificial.md). A revisão usou leitura do código, dados agregados e ensaios isolados. A instância em uso permaneceu ligada.

## 1. Estado atual verificado

| Componente | Comportamento atual | Consequência para o plano |
|---|---|---|
| Corpo | O mascote já respira, pisca, muda de humor, deforma o gel, aponta e reage ao toque. O núcleo pulsa, acompanha o olhar e gira durante a consulta. | Usar o corpo como primeira forma de expressão. Reservar a fala para acrescentar algo à cena. |
| Mente | Sete necessidades influenciam a escolha entre dez atos básicos, descanso e movimentos aprovados. Há recompensa por interação, preferências por contexto e quatro traços que mudam devagar. | Aproveitar as decisões existentes. Medir o efeito de cada ação antes de ajustar o alívio esperado. |
| Instinto | A rede tem treino e avaliação próprios. O histórico ainda é insuficiente. A mente da versão 7.0 decide durante essa etapa. | Identificar no painel qual mecanismo tomou cada decisão. Preservar a comparação com a versão anterior. |
| Conversa | O Qwen local responde em português. Agenda, tarefas e lembranças têm rotas específicas. O Claude é opcional. | Manter a consulta aos dados locais rápida mesmo quando o modelo está ocupado. |
| Planejamento | A prévia exige confirmação. Cada passo é conferido após gravar e pode ser desfeito individualmente. | Persistir o andamento antes da primeira alteração. Recuperar a execução sem duplicar ações. |
| Família | A divisão cria um filho, e a fusão seleciona uma rede inteira. O Refúgio mostra a linhagem. | Transmitir hábitos cujo efeito foi observado e conservar seu histórico na fusão. |
| Recuperação | O supervisor externo está ativo e já reiniciou uma cópia de teste. | Preservar a coleta atual e validar os sinais de travamento com uma janela descartável. |

**Configuração encontrada.** Personalidade curiosa, tom normal, água a cada 45 minutos, postura a cada 60 minutos, observação de janela, digitação, cópia e downloads ligada. O estado salvo indica Claude e internet desligados, sem foco ativo nem silêncio manual.

**Amostra real.** Entre 14h00m50s e 14h15m52s UTC, o arquivo de momentos continha 93 registros, 15 com a marca de fala. Em 12, o ato registrado era falar. Nos outros três, havia também uma ação corporal. Essa marca indica que houve fala desde o registro anterior. Ela não contém a frase nem permite contar exatamente quantos balões apareceram. A amostra inclui a inicialização e não representa a frequência de um dia inteiro.

A coleta de estabilidade tinha quatro amostras, 902 segundos, zero novos bytes de erro e zero reinícios do cérebro. O placar tinha dois dias de registro e nenhum dia com rede. [Monitor](../cerebro/dados/monitor.json) · [Medições](medidas.md) · [Formato dos momentos](../slime-senses.cs) · [Gravação e decisão](../slime-mind.ps1)

## 2. O que o Slime diz hoje

Há quatro caminhos principais. O corpo escolhe frases prontas, os alertas montam mensagens com dados reais, o cérebro envia intenções e o gêmeo tem um repertório próprio. O Qwen participa das conversas solicitadas. A maior parte das reações automáticas abaixo vem diretamente do código.

### 2.1 Rotina e observação

As frases são exemplos literais do código. A coluna de gatilho indica quando podem ser propostas. A exibição depende do estado, da prioridade e da disponibilidade do balão.

| Gatilho | Exemplos atuais | Decisão proposta |
|---|---|---|
| Primeiros 240 quadros da sessão | “Bom dia. Café primeiro, pendências depois.”, “Boa tarde. O dia ainda rende.” | Cumprimentar uma vez por dia. Ensinar o atalho só na primeira utilização. |
| Meio-dia ou madrugada | “Meio-dia. Almoço não é opcional.”, “Trabalhar a essa hora rende pouco. Eu avisei.” | Oferecer pausa opcional. O horário sozinho não revela se a pessoa comeu ou está trabalhando. |
| Virada do dia e datas especiais | “Novo dia. As pendências continuam onde você deixou.”, “Parabéns. Mais um ano e a lista de tarefas só cresce.” | Manter a comemoração. Evitar cobrança e repetir somente quando mudar a data relevante. |
| Água e postura | “Beba água. Você não é um cacto.”, “Ombros. Estão na altura das orelhas.” | Preservar os intervalos configurados. Usar gesto em avisos repetidos e texto quando necessário. |
| Bateria em 20% ou menos, ou retorno à tomada | “O carregador existe por um motivo.”, “Carregando. Finalmente.” | Mostrar a porcentagem real. A mudança para carregamento pode aparecer no núcleo. |
| Planilha, código, documento ou chat | “Tente não quebrar a coluna F.”, “Quando der erro, a culpa é do cache.”, “Documento novo. A página em branco olha de volta.” | Usar o contexto para escolher um gesto. A categoria da janela não confirma a coluna, o erro ou o conteúdo. |
| Vídeo ou reunião | “Filme? Eu fico quieto.”, “Reunião de novo? Fico mudo.” | A entrada nesses contextos já ativa silêncio antes da tentativa de fala. Substituir a tentativa por uma mudança discreta de postura. |
| Cópia e download | “Copiou algo. Não li, juro.”, “Download concluído” seguido do nome do arquivo. | A cópia pode gerar um brilho discreto. Para downloads, resumir a quantidade e ocultar nomes por padrão. |
| Erro de aplicativo | “Apareceu um erro. Respire antes de clicar.”, “Esse erro não vai se resolver sozinho.” | Reagir à janela de erro e oferecer ajuda, sem presumir causa ou solução. |
| Fim da digitação | “Terminou de digitar. Eu esperei.” | Retomar o movimento interrompido. Uma pausa nas teclas pode ser apenas uma pausa para pensar. |
| Cursor volta após 72 mil quadros sem passar sobre o Slime, a partir do nível 2 | “Ah, você existe.”, “Voltou. Achei que tinha me esquecido.”, “Sumiu um bom tempo, hein.” | Trocar por um aceno. Reservar o reencontro para uma transição real de ausência para presença. |
| Agenda, Pomodoro e resumo opcional | “Pausa encerrada. De volta ao trabalho.”, “Fim do expediente” seguido das contagens. | Preservar a informação útil, agrupar avisos próximos e impedir que um lembrete seja perdido numa disputa de balões. |

[Rotina e alertas](../slime.ps1#L1303) · [Reconhecimento de janelas](../slime.ps1#L1240) · [Resumo da manhã](../slime-world.ps1#L26)

### 2.2 Humor, gelatina e brincadeiras

| Cena | Falas atuais | Direção de implementação |
|---|---|---|
| Repouso | “Dia aceitável.”, “Tudo calmo. Suspeito.”, “Se quiser brincar, é agora.” | A tentativa ocorre no quadro 45 de repouso, com chance de 1 em 4. Priorizar uma ação visível antes de comentar. |
| Humor abaixo de 35 | “Um descanso cairia bem.”, “Ninguém repara em mim há um tempo.”, “Sigo aqui. Como sempre.” | Fazer o humor modificar a reação ao evento. Evitar frases que cobram atenção. |
| Carinho | “Pode continuar.”, “Isso é agradável, admito.”, “Hm. Tolerável.” | Usar o gesto, a velocidade e o humor. A reação de carinho deve continuar reconhecível mesmo com humor baixo. |
| Fome | “Minha fome já virou assunto.”, “Tem uma fruta aí, ou vai ficar só olhando?” | O limiar 60 corresponde a cerca de três horas desde a alimentação. Dar prioridade à animação e à fruta. |
| Alimentação | “Maçã. Aceitável.”, “Laranja. Até que é fresca.”, “Uva. Sem pressa.”, “Essa pera estava bem macia.” | Manter as diferenças entre frutas e usar preferências reais depois de experiências repetidas. |
| Sono, susto e recuperação | “Bocejo. Não leve para o lado pessoal.”, “Atchim. Perdão.”, “Continuo inteiro. Quase.” | Sincronizar a frase com a recuperação. Se o corpo já comunica o evento, deixar a cena respirar. |
| Arrasto, arremesso e cutucadas | “Me solta.”, “Velocidade respeitável.”, “Isso foi desnecessário.”, “Última vez que aviso.” | Preservar o exagero cômico e fazer o comportamento após a frase corresponder à promessa. |
| Prensa, pinball e trampolim | “Isso aperta.”, “De novo não.”, “Subir é fácil. O resto, nem tanto.” | Manter reações dramáticas e gritos sincronizados. Variar conforme força, repetição e fase do impacto. |
| Liquidificador | “Não.”, “Isso é geleia minha.”, “Tire-me daqui.”, “As lâminas, sério?”, “Péssima ideia.” | Preservar os cinco pontos de fala nas batidas 0, 5, 9, 13 e 16. Separar a reação visual da vocalização e do balão. |
| Transformações | “Mágica barata.”, “Brilho excessivo, eu sei.”, “Rugido. Satisfeito?”, “Sim, um unicórnio. Prossiga.”, “Buu. Assustador, não?”, “Virei cogumelo. Segue o dia.” | Manter cada forma reconhecível. Usar a fala na primeira transformação e variar as seguintes. |
| Gêmeo | “Preciso de companhia.”, “Isso doeu em mim também.”, “Você acha que ele repara na gente?” | Relacionar pergunta e resposta pelo mesmo assunto. O diálogo de linhagem pode usar fatos elegíveis. Na alternativa pronta, as duas falas são sorteadas separadamente. |

[Falas por humor](../slime.ps1#L537) · [Gelatina](../slime-gel.ps1#L160) · [Frutas e formas](../slime-play.ps1#L587) · [Diálogo dos gêmeos](../slime-twin.ps1#L298)

### 2.3 Personalidade, tom e aprendizado

A personalidade curiosa acrescenta perguntas sobre o ambiente. A carinhosa acrescenta companhia e afeto. A sonolenta favorece cochilos. O tom suave e o ácido acrescentam frases ao repertório e podem anexar um final curto. No tom normal, esses finais extras ficam desligados, mas as frases originais ainda podem ser irônicas.

O histórico de cinco frases recentes só se aplica a `Speak`. Os quatro finais de piada, “Sem pressão.”, “Seguimos.”, “Que surpresa.” e “Genial.”, têm um mecanismo de aposentadoria após duas rejeições. As demais frases não passam pelo mesmo mecanismo.

Quando a fala é espontânea, a mente usa uma reserva de até duas oportunidades, um intervalo de referência de seis minutos ajustado pela receptividade e pelo caráter, e a previsão de interrupção quando disponível. Reações ao toque usam uma regra própria. Alertas e comandos têm prioridade. Um movimento inventado pode carregar até 60 caracteres de texto aprovado.

[Regras de fala](../slime-mind.ps1#L58) · [Decisão e aprendizado](../slime-mind.cs#L718) · [Movimentos aprovados](../slime-acts.ps1#L1)

## 3. Verificação prática e correções prioritárias

As funções reais `Speak`, `Say` e `Test-SlimeSpeech` foram executadas com a classe `SlimeMind`, relógio controlado, semente 42 e um balão substituto em memória. A instância real não recebeu os eventos de teste.

| Ensaio | Resultado observado | Correção |
|---|---|---|
| 120 tentativas com humor 20, personalidade curiosa e tom normal | Seis frases apareceram 20 vezes cada. Nenhuma veio da lista triste passada pela cena. | O argumento de humor baixo é ignorado. Usar a lista da cena e reservar o repertório geral para quando ela estiver vazia. |
| Dois carinhos próximos | O primeiro apareceu. O segundo foi bloqueado, mas a frase já estava na lista de recentes. | Atualizar a memória de repetição somente após a entrega. |
| Balão de comando ocupado | A nova fala não apareceu. Mesmo assim, `SpokeAt` avançou de 120000 para 121000 e `Waiting` ficou em 121000. | Conferir prioridade e espaço antes de consumir a oportunidade. Iniciar a janela de reação somente após a entrega. |
| Silêncio manual | A fala de prioridade 2 foi bloqueada. A resposta marcada como comando apareceu. | Manter a distinção entre resposta solicitada e comentário espontâneo. Testar separadamente foco, reunião, vídeo e Slime escondido. |

Outras divergências identificadas por leitura do código:

- Uma tentativa de fala pode marcar o intervalo de cópia, fome ou contexto antes da exibição. Separar o horário da tentativa do horário da última entrega.
- A fila do cérebro considera uma intenção entregue se o texto do balão começa com a frase esperada. Um balão anterior idêntico pode produzir uma confirmação incorreta. Usar o identificador da entrega.
- O diagnóstico inicial identificou um evento de aprendizado a cada 14 quadros de carinho. A tarefa 2.1 separou o registro do gesto da animação dos corações.
- Um comando ou uma fruta dentro da janela de reação pode ser atribuído à fala anterior. Separar resposta explícita, interação relacionada e coincidência. Ausência de resposta deve ficar como resultado desconhecido.
- O comando `por que` pode priorizar uma reflexão anterior do cérebro por até dez minutos. Vincular a explicação à decisão mais recente e distinguir ação, fala e silêncio.
- A identidade do Claude descreve o Slime como usuário de um modelo da Anthropic. O modo local usa Qwen. A resposta sobre sua identidade deve identificar o recurso realmente ativo.

[Balão e prioridades](../slime.ps1#L282) · [Entrega de intenções](../slime-brain.ps1#L198) · [Explicação](../slime-mind.ps1#L263) · [Identidade](../cerebro/identidade.md)

## 4. Regras para a nova presença

**Ação antes da frase.** Um estado pode produzir um gesto, uma expressão, uma fala curta ou silêncio. O Slime deve conseguir demonstrar fome, medo, sono e curiosidade pelo corpo. A frase precisa trazer algo que a animação sozinha não comunica.

**Humor com contexto.** Manter o humor seco, os sustos, o sofrimento cômico nas brincadeiras e a personalidade escolhida. Evitar culpa, cobrança e afirmações sobre o usuário sem evidência. Durante as brincadeiras, a reação pode ser exagerada. Fora delas, o Slime respeita o ritmo de trabalho.

**Exemplos de realinhamento.** São propostas de redação, ainda fora do aplicativo.

| Antes | Depois |
|---|---|
| “Ninguém repara em mim há um tempo.” | “Vou me encolher um pouco.” O corpo se acomoda. |
| “Ah, você existe.” | Aceno silencioso ao cursor. Após ausência real, “Voltei a me mexer.” |
| “Estou esperando comida. Sem pressão.” | Olhar para a fruta. Se houver espaço para falar, “Uma pera cairia bem.” |
| “Terminou de digitar. Eu esperei.” | Retomar o gesto que foi interrompido. |
| “Estava ouvindo tudo.” | “De volta à tela.” |
| “O carregador existe por um motivo.” | “Bateria em 18%. Vou poupar energia.” Apenas se a redução de consumo estiver ativa. |
| “Péssima ideia.” no liquidificador | Manter a frase e o grito no impacto. Variar a recuperação após a soltura. |

**Registro mínimo.** Cada fala recebe um identificador, origem, categoria, motivo, prioridade, validade e resultado. Registrar apenas identificadores de frases prontas e indicadores de entrega. Não guardar texto de conversas, títulos de janelas, nomes de arquivos ou conteúdo da área de transferência para medir comportamento.

**Aprendizado verificável.** A mente pode propor uma fala antes de ela ser exibida. O resultado final deve ser um de quatro estados: exibida, adiada, bloqueada ou vencida. Só a primeira abre a janela de reação. O gêmeo e o corpo principal compartilham a disponibilidade do balão e mantêm memórias individuais.

## 5. Implementação das doze propostas

A primeira entrega é a autossuficiência. A revisão de fala entra como trabalho transversal antes de ampliar a personalidade e o aprendizado. A numeração acompanha o levantamento original.

| ID | Implementação e arquivos | Teste de aceite |
|---|---|---|
| 1.1 | **Supervisor já ativo.** Consolidar a recuperação em `monitor-slime.ps1` e `slime-health.ps1`. Registrar causa observável, preservar as amostras e distinguir suspensão de travamento. | Janela descartável bloqueada, encerramento normal, reinício, pausa do sistema e limite de tentativas. Uma única instância. |
| 1.2 | **Conversas lentas. Implementada na cópia isolada.** A agenda local responde durante a inferência. O Slime acompanha os pedidos por identificador e descarta respostas obsoletas. Consulte a seção 9.2. | Bloquear a inferência, consultar a agenda, usar `dorme` e liberar o modelo. A agenda responde antes e a resposta antiga é descartada. |
| 1.3 | **Retomada de planos. Implementada na cópia isolada.** O Slime registra os passos e pede nova aprovação para retomar. Consulte a seção 9.2. | Interromper antes e depois da gravação. Nenhum lembrete duplicado. Alterações externas do caderno são preservadas. |
| 2.1 | **Carinho. Implementada na cópia isolada.** A pele cede sob o cursor, uma onda se propaga pelo corpo e a forma se recupera. Consulte a seção 9.3. | Quatro escalas, área clicável correta, retorno à forma original e uma experiência de aprendizado por gesto. |
| 2.2 | **Antecipação do impacto. Implementada na cópia isolada.** O Slime prevê a primeira superfície de contato, olha para ela e prepara o corpo. Consulte a seção 9.4. | Chão, teto, laterais e plataforma removida. Sem oscilação do alvo nem perda da expressão de impacto. |
| 2.3 | **Fim do pensamento. Implementada na cópia isolada.** O núcleo desacelera quando termina o último pedido ativo. A expressão acompanha a entrega da resposta. Consulte a seção 9.5. | Duas perguntas, resultado fora de ordem, falha e cancelamento. Nenhuma animação obsoleta. Respeitar movimento reduzido. |
| 3.1 | **Efeito real das ações. Implementado na cópia isolada.** O Slime mede as sete necessidades antes e depois da ação e aprende por contexto. Consulte a seção 9.7. | Em 12 pares de 30 dias, o tempo com alguma necessidade acima de 0,8 caiu 11,90%. As interrupções caíram 1,35% no conjunto. |
| 3.2 | **Imaginar sequências. Implementada na cópia isolada.** O Slime compara pares de ações na atualização da mente, executa a primeira e reavalia. Consulte a seção 7.12. | Melhorar quatro de cinco rotinas sem piorar a quinta. Parar a previsão se a discordância passar de 0,10. |
| 3.3 | **Tradições familiares.** Implementadas para o sono em `slime-refuge.cs`, `slime-mind.ps1`, `slime-twin.ps1` e `cerebro/linhagem.py`. O Refúgio guarda as evidências junto das experiências que as produziram. A linhagem neural continua cuidando da comparação das redes. | Simular 20 gerações. Persistir tradição útil e retirar a desfavorável em até cinco oportunidades. Respeitar aprovações, foco e silêncio. |
| 4.1 | **Próximo passo.** Em `slime-tasks.ps1`, oferecer anotação opcional ao pausar ou trocar de tarefa e mostrar o texto ao retomar. | Reabrir a tarefa após reinício, trocar de tarefa sem misturar notas e carregar registros antigos. |
| 4.2 | **Estrelas nas janelas.** Usar as bordas alcançáveis de `slime-habitat.cs` em `slime-world.ps1`. Reposicionar alvos quando uma janela se mover. | Cobertura parcial, janela removida, ausência de plataforma e mudança de escala. Nenhuma perda de pontos por alteração externa. |
| 4.3 | **Jardim semanal.** Em `slime-world.ps1`, manter sete dias de foco e mostrar a duração ao selecionar cada broto. Migrar o contador diário existente. | Meia-noite, dia sem sessão, reinício e histórico antigo. Distinguir dia sem foco de dia sem dados. |

### Ordem de trabalho e critérios de liberação

1. **Continuidade.** Validar 1.1 em isolamento, depois implementar 1.2 e 1.3. Confirmar que a agenda continua disponível e que um plano interrompido pode ser recuperado.
2. **Falas.** Corrigir o repertório de humor baixo, o momento de registrar a entrega, as prioridades e a atribuição da reação. Criar testes de regressão para os quatro ensaios desta revisão.
3. **Corpo.** Implementar 2.1, 2.2 e 2.3. Comparar cenas nas escalas de 1,5×, 2×, 2,5× e 3×, com movimento reduzido e nos modos de intensidade dos brinquedos.
4. **Aprendizado.** Implementar 3.1, 3.2 e 3.3 com simulações reproduzíveis. Manter separadas as previsões, escolhas e consequências observadas.
5. **Rotina e Refúgio.** Implementar 4.1, 4.2 e 4.3. Testar a persistência, os arquivos antigos e as mudanças de monitor.
6. **Integração.** Rodar a suíte completa e os testes Python. Comparar três amostras de 60 segundos com a janela visível. Manter o limite de 14,7% de um núcleo na referência atual e registrar memória, erros e latência.

## 6. Proteção das medições em curso

A primeira coleta começou às 14h00m50s UTC de 26/12/2026 e terminou com 150 amostras às 02h27m13s UTC de 27/12. O Windows registrou o encerramento da sessão às 02h30 e a entrada em uma nova sessão às 14h29. O supervisor retomou a coleta às 14h41m02s UTC de 27/12, com a versão que inclui a tradição alimentar. A nova janela pode completar 48 horas a partir de 29/12 às 14h41 UTC. O placar do Instinto cobre 25/12/2026 a 14/01/2027, inclusive.

**Retomada após sair do Windows.** O Slime e o monitor precisam de uma sessão interativa. O atalho temporário de inicialização do usuário chama `monitor-slime.ps1 -Resume` ao entrar. A trava impede que uma segunda chamada duplique o supervisor. O monitor salva os arquivos anteriores antes de relançar o aplicativo e espera a primeira amostra nova para publicar o relatório. A data do início do Instinto vem do placar original. O CSV mede o tempo contínuo da sessão atual.

O atalho é removido ao terminar a coleta ou quando a versão atualizada encontra `cerebro/dados/monitor.parar`. Para cancelar só a retomada automática, execute `powershell.exe -NoProfile -File .\monitor-slime.ps1 -RemoveResume`. O comando `-InstallResume` volta a habilitá-la. O supervisor que já estava na memória continua executando a versão anterior até sua próxima inicialização.

O desenvolvimento deve usar cópias isoladas, dados sintéticos e a mesma versão de referência. O Slime em execução lê scripts e módulos durante o uso, por isso a nova versão deve ser preparada em uma pasta de trabalho separada. Evitar substituir arquivos em uso, migrar a memória real ou reiniciar para testar alterações enquanto a coleta estiver aberta.

A liberação deve preservar o histórico original, registrar a versão de cada medição e separar os resultados de versões diferentes. As mudanças em recompensa, percepção e escolha de atos entram depois do fechamento do placar. Uma correção urgente durante a coleta deve deixar registrada a interrupção e sua causa.

[Supervisor](../monitor-slime.ps1) · [Relatório atual](../cerebro/dados/monitor.json) · [Histórico das medições](medidas.md) · [Planejamento 8.0](../PLANO_IMPLEMENTACAO_8.0.md)

## 7. Segunda revisão · Autonomia e pensamento próprio

Três agentes examinaram decisões, aprendizado e execução em 26/12/2026. Esta revisão acrescenta nove propostas ao plano. Elas estão em análise. O objetivo é que o Slime consiga escolher uma pergunta, buscar evidência, rever a própria expectativa e decidir quando encerrar a investigação.

### 7.1 Decisões e iniciativa

**A1. Projetos nascidos da experiência local.** O caminho atual de criação de projetos recebe perguntas da consolidação noturna do Claude. O avanço local também depende de uma medida de energia calculada a partir do orçamento da API. Separar o orçamento de serviços externos da capacidade de observar a própria rotina. Com projetos habilitados, divergências recorrentes podem abrir uma investigação local com prazo e critério de conclusão.

**Teste.** Com Claude e internet desligados, três ocorrências independentes de uma mesma divergência geram uma hipótese. Uma ocorrência isolada não gera projeto. O veto continua valendo após reiniciar. [Consolidação](../cerebro/noite.py) · [Projetos](../cerebro/projetos.py) · [Energia](../cerebro/energia.py)

**A2. Curiosidade com alvo identificável. Implementada na cópia isolada.** O Slime compara a previsão de cada situação com o resultado seguinte, prioriza perguntas que podem reduzir o erro e encerra investigações sem evidência. A seção 7.5 descreve os critérios e os controles.

**Teste.** Duas situações com a mesma discordância, como a volta de uma pausa e o efeito de um salto, devem originar perguntas diferentes. Um evento aleatório repetido não pode monopolizar a atenção. [Momentos](../slime-mind.ps1#L214) · [Pesquisa](../cerebro/pesquisa.py#L125)

**A3. Intenções que podem esperar. Implementada na cópia isolada.** O Slime pode guardar uma sugestão de tarefa enquanto avisa sobre um compromisso. Ele reavalia a sugestão na próxima pausa e registra a entrega pelo identificador da fala. Consulte a seção 7.6.

**Teste.** Um compromisso próximo vence a disputa. Depois, uma tarefa ainda útil pode reaparecer. Uma tarefa concluída, um aviso vencido ou uma ação revogada desaparecem. Repetir com foco, silêncio e reinício. [Ciclo](../cerebro/nucleo.py#L33) · [Pausa](../slime-brain.ps1#L289)

### 7.2 Aprendizado, sonhos e família

**B1. Conservar os modelos dos sonhos. Implementada na cópia isolada.** O Slime grava os cinco modelos aprovados no treino e os recupera ao iniciar com a mesma rede, versão dos dados e movimentos. Consulte a seção 7.9.

**Teste.** A mesma situação deve produzir as mesmas previsões após reiniciar. Um arquivo truncado ou associado a um movimento substituído deve ser descartado com segurança. [Treino](../proxima-versao/pausa-local/slime-night.cs) · [Modelos](../proxima-versao/pausa-local/slime-dream.cs) · [Inicialização](../proxima-versao/pausa-local/slime-instinct.ps1) · [Teste noturno](../proxima-versao/pausa-local/tests/Test-Night.ps1)

**B2. Comparar as redes atuais ao juntar. Implementada na cópia isolada.** A linhagem mantém o histórico da família e um placar separado para as redes vigentes. A fusão usa apenas as previsões comparáveis da dupla atual. Consulte a seção 7.10.

**Teste.** Inverter o desempenho depois de um novo treino. As perdas antigas devem permanecer consultáveis e deixar de influenciar a escolha atual. Preservar o pai se faltar evidência comparável. [Linhagem](../proxima-versao/pausa-local/slime-lineage.cs) · [Teste de fusão](../proxima-versao/pausa-local/tests/Test-Lineage.ps1)

**B3. Lembranças compartilhadas por significado. Implementada na cópia isolada.** A pessoa pode marcar lembranças locais por tema. A herança prioriza as marcações, a afinidade com os temas e a diversidade. Consulte a seção 7.11.

**Teste.** Inverter a ordem de inserção, corrigir uma lembrança e revogar outra. A seleção deve permanecer coerente e respeitar os temas permitidos. [Memória local](../cerebro/local.py) · [Herança](../proxima-versao/pausa-local/cerebro/linhagem.py) · [Testes](../proxima-versao/pausa-local/tests/cerebro/test_linhagem.py)

### 7.3 Autonomia prática

**C1. Acompanhar um pedido até o resultado. Implementada na cópia isolada.** O Slime liga o pedido à proposta e ao identificador do lembrete gravado. Ele pede esclarecimentos quando faltam informações e confirma o sucesso uma vez após reler o registro. Consulte a seção 7.7.

**Teste.** Uma pergunta sobre horário não cria um lembrete. Uma falha de gravação não produz confirmação. Dois pedidos simultâneos recebem resultados separados. [Conversa](../proxima-versao/pausa-local/cerebro/conversa.py) · [Gravação](../proxima-versao/pausa-local/slime-brain.ps1)

**C2. Rotinas autorizadas para tarefas repetitivas. Implementada na cópia isolada.** Cada rotina exige aprovação própria e uma prévia por lote. O Slime confere a pasta, o tipo de arquivo, o limite diário e a validade antes de mover. Consulte a seção 7.13.

**Teste.** Revogar após a prévia, ocupar o destino, trocar a extensão e apresentar uma origem externa. Cada mudança invalida a autorização aplicável. [Permissões](../proxima-versao/pausa-local/cerebro/portao.py) · [Ações](../proxima-versao/pausa-local/cerebro/acoes.py) · [Testes](../proxima-versao/pausa-local/tests/cerebro/test_acoes.py)

**C3. Avisos que sobrevivem a uma interrupção. Implementada na cópia isolada.** O vigia grava a assinatura da página e o aviso pendente juntos. O Slime confirma a entrega pelo identificador e agrupa as mudanças ainda válidas. Consulte a seção 7.8.

**Teste.** Encerrar entre a detecção e a exibição. Recuperar a mudança uma vez, sem duplicação. Remover o vigia deve cancelar o aviso pendente. [Vigias](../proxima-versao/pausa-local/cerebro/vigias.py) · [Testes](../proxima-versao/pausa-local/tests/cerebro/test_vigias.py)

### 7.4 Primeira experiência local · pausa após reunião

**Pergunta do Slime.** “Depois de uma reunião, quanto tempo costuma durar a pausa?”

1. Observar apenas a transição local entre a categoria reunião e a próxima atividade. Distinguir a saída da janela do fim confirmado de um compromisso.
2. Após três diferenças independentes entre previsão e resultado, abrir um projeto local se a pessoa tiver habilitado projetos. Registrar a pergunta, a previsão inicial, a medida e o prazo.
3. Comparar as próximas ocorrências com a previsão anterior. Usar dados agregados e manter uma amostra separada para verificar se a nova expectativa funciona.
4. Se a previsão melhorar, testar em simulação uma espera mais adequada antes de sugerir algo. Se não houver evidência suficiente, encerrar como inconclusivo.
5. Mostrar a conclusão em `projetos` e a decisão em `por que`. Registrar o que mudou, por que mudou e como desfazer a preferência. Nenhuma consulta externa é necessária.

**Versão em teste isolado.** A seção 6 reserva a instalação para depois das medições. Os arquivos de [pausa local](../proxima-versao/pausa-local/) seguem os mesmos caminhos relativos do aplicativo. A versão usa o cérebro local com Claude e internet desligados. A observação começa desligada a cada sessão. Ela exige `projetos on` e as permissões de observação de janela e de atividade de digitação.

**Como medir.** Após pelo menos um minuto na categoria reunião, saia da janela e digite `fim da reunião` para confirmar. O Slime considera a primeira atividade de dez segundos com uso recente do computador em documento, planilha ou código. Ele aguarda pelo menos 30 segundos após a saída para descartar uma troca breve. Voltar à reunião cancela a saída. Uma interrupção de mais de dez segundos no relógio, um período de foco ou silêncio, a suspensão da observação ou uma espera maior que 30 minutos descarta a medida. As saídas sem confirmação entram só em um contador separado durante o projeto. A medição usa a duração arredondada em segundos e a confirmação. O banco guarda contagens, somas, erros agregados e o prazo do projeto.

**Hipótese e avaliação.** A previsão de referência é de 120 segundos. Três pausas confirmadas consecutivas com erro absoluto de pelo menos 60 segundos podem abrir uma investigação de 14 dias, respeitando o limite de três projetos ativos. O Slime calcula a média das três próximas pausas confirmadas e fixa essa previsão antes de observar mais três. Para sugerir outra espera na simulação, a previsão precisa reduzir o erro médio em pelo menos 30 segundos sem aumentar o número de sugestões prematuras. O estudo altera apenas a simulação. O prazo sem medidas suficientes encerra a investigação como inconclusiva.

**Consulta e controle.** `projetos` mostra o número, o progresso e os resultados. Em seguida, `por que` recupera a explicação por cinco minutos. Também é possível usar `por que a pausa?`. Use `projetos vetar N` com o número do projeto para vetá-lo, `projetos off` para suspender e `projetos esquecer pausa` para apagar os agregados e o projeto. O veto sobrevive à reabertura. O estudo fica fora da fila de pesquisas externas e da procura de respostas em fatos pessoais.

### 7.5 Como o Slime escolhe o que investigar

Quando os cinco modelos discordam, o Slime verifica qual medida gerou a dúvida. Um salto pode gerar a pergunta “Depois de pular, quanto cansaço vou sentir no próximo momento?”. A volta de uma pausa pode gerar “Na volta de uma pausa, haverá digitação no próximo momento?”. Esta segunda pergunta depende da permissão de observar a atividade de digitação. O sinal usado é apenas se houve digitação recente.

**Como consultar.** A [versão preparada](../proxima-versao/pausa-local/) reúne as seções 7.4 e 7.5. Ela requer o cérebro local, um modelo de mundo treinado e `projetos on` na sessão. Digite `curiosidade` ou `por que a curiosidade?` para ler as perguntas, a previsão, o resultado, o ajuste em teste e o prazo. Em `projetos`, use o número da pergunta com `projetos vetar N` para encerrá-la. O veto persiste. `projetos off` suspende a coleta e descarta a previsão pendente.

**Observação.** A cada momento válido, o Slime usa a média e a dispersão das previsões dos cinco modelos para uma medida específica. A previsão do salto usa o cansaço. A previsão de retorno usa o sinal de digitação na amostra seguinte à volta de pelo menos cinco minutos de ausência. O Slime espera outra amostra por até 60 segundos. Suspensão, foco, silêncio, troca de modelo e revogação da permissão relevante invalidam a comparação. Os saltos contam no máximo uma vez por minuto.

**Escolha.** Três observações em até sete dias com desvio entre modelos de pelo menos cinco pontos tornam a pergunta candidata. Na revisão dos projetos, o Slime prioriza discordâncias altas e erros que apontam na mesma direção. Um exemplo é prever 20% de cansaço e medir 70% repetidamente. Um erro que oscila entre excesso e falta tem prioridade menor. O Slime respeita o limite de três projetos próprios ativos. Mantém uma pergunta local por vez em prioridade normal.

**Validação.** O ajuste é a média das diferenças entre o observado e o previsto nas três experiências iniciais. A hipótese fica fixa. Nas seis experiências seguintes, o Slime compara os erros com e sem o ajuste, inclusive quando os modelos já concordam. Se o erro médio não cair ou houver menos de duas melhoras nas primeiras três verificações, outra pergunta pode ocupar a prioridade. Para concluir a simulação com êxito, cada uma das seis previsões novas precisa melhorar em pelo menos dois pontos percentuais. Nos demais casos, ou após o prazo de 14 dias sem evidência suficiente, o resultado é inconclusivo. O ensaio preserva os pesos do Instinto e do modelo de mundo.

**Dados locais.** O canal envia a categoria, a previsão, o resultado e a discordância. O cérebro guarda agregados e a situação do projeto. O sinal de digitação dispensa o conteúdo das teclas. As perguntas locais ficam fora da fila de pesquisa externa e da busca de respostas em fatos pessoais.

**Verificação em cópia isolada.** A mesma discordância gerou perguntas distintas para salto e retorno. Na primeira simulação, quatro acertos em seis aceitaram 6 de 100 séries aleatórias. Com a exigência de seis melhoras consecutivas, as mesmas 100 séries aleatórias terminaram inconclusivas e as 100 séries estáveis confirmaram a correção. São resultados de um ensaio sintético com semente fixa. Uma janela descartável com o modelo treinado abriu a pergunta, exibiu seis verificações e explicou o resultado pelo canal local. [Implementação](../proxima-versao/pausa-local/cerebro/curiosidade.py) · [Teste de seleção](../proxima-versao/pausa-local/tests/cerebro/test_curiosidade.py) · [Teste de previsão](../proxima-versao/pausa-local/tests/Test-Dream.ps1)

**Entrega e repetição do teste.** A suíte completa passou em 243 segundos. Em uma segunda cópia, a aplicação dos 13 arquivos das duas experiências reproduziu o código testado. Nela passaram 157 testes Python, as nove verificações de coleta e os testes do modelo treinado. No ensaio de 200 séries, o gerador de Python usou a semente 8302. A previsão inicial era 0,5 e os três primeiros resultados eram 0,9. Na verificação, as séries estáveis variaram uniformemente de 0,88 a 0,92 e as aleatórias de 0 a 1, em séries alternadas começando pela estável.

### 7.6 Intenções que podem esperar

**Escolha.** Entre 30 e 90 segundos de inatividade, o cérebro pode enviar duas intenções com motivos próprios. O corpo dá prioridade à resposta pedida pelo usuário, depois ao compromisso próximo e aos avisos. A tarefa curta pode esperar uma nova pausa. O Slime inicia no máximo uma dupla por dia após a primeira entrega. A fila aceita até oito entradas antes de recusar novos comentários. As respostas diretas passam à frente.

**Validade.** O aviso de compromisso expira em dois minutos ou na hora marcada, o que vier primeiro. A tarefa fica disponível por 30 minutos. Antes de falar, o Slime confere se o compromisso ainda está agendado para o mesmo horário e se a tarefa segue aberta, disponível, com prioridade alta e previsão de até 20 minutos. Foco, silêncio, digitação e balão ocupado adiam a sugestão. Uma entrega espontânea encerra a oportunidade daquela pausa.

**Entrega e retomada.** Cada tentativa de falar recebe um identificador. O balão registra esse identificador quando exibe a fala. Uma frase idêntica de outra tentativa não confirma a entrega. O estado local guarda o horário da última entrega e as referências pendentes de agenda e tarefas em `world.pauseIntentions`. Ao reabrir, o Slime reconstrói as sugestões a partir dos dados atuais e descarta referências vencidas. Pedidos diretos e ações ficam na sessão. Os vigias seguem a seção 7.8. A confirmação de uma ação continua sujeita às permissões vigentes.

**Verificação.** A suíte completa passou em 246 segundos. Em duas janelas descartáveis, a primeira avisou sobre o compromisso. A segunda retomou a tarefa “Revisar desenho” na pausa seguinte. Os testes cobriram a prioridade de pedidos diretos, um balão antigo idêntico, a reabertura na mesma pausa, o foco, o silêncio, o adiamento, a conclusão, a troca de horário, a expiração e a revogação. [Fila](../proxima-versao/pausa-local/slime-intentions.ps1) · [Testes](../proxima-versao/pausa-local/tests/Test-Intentions.ps1)

### 7.7 Confirmação de lembretes

**Pedido e proposta.** Na conversa, o Slime exige um pedido explícito, uma descrição e um único horário compatível com o dia informado. A proposta recebe um identificador próprio. A conversa termina ao encaminhá-la e o aplicativo assume a confirmação. O cérebro mantém até 128 propostas pendentes em memória, inclusive quando a conversa muda. O aplicativo guarda os identificadores de até 128 propostas processadas e reinicia essa lista ao atingir o limite.

**Resultado.** O aplicativo relê o arquivo e confere o identificador, o texto, o horário e o estado agendado. A resposta mostra a tarefa e o horário. O histórico associa o pedido e a proposta ao identificador gravado. Os comandos diretos também conferem a gravação. Quando a verificação falha, o Slime informa que não conseguiu confirmar.

**Verificação.** A suíte completa passou em 246 segundos. Na janela descartável, com respostas simuladas do modelo, uma pergunta sobre horário gerou um esclarecimento. Dois pedidos para as 9h produziram duas confirmações e dois registros distintos. Os testes cobriram a repetição da proposta, a chegada dos resultados fora de ordem, a troca de conversa, o disco cheio e a ausência do registro após a gravação. [Testes da conversa](../proxima-versao/pausa-local/tests/cerebro/test_conversa.py) · [Testes de gravação](../proxima-versao/pausa-local/tests/Test-Undo.ps1)

### 7.8 Retomada dos avisos dos vigias

**Gravação.** Cada vigia mantém no mesmo registro SQLite a assinatura e o aviso pendente com identificador, tipo e hora de expiração. O prazo de uma hora começa na detecção. Na primeira verificação com internet autorizada e o Slime acordado, o cérebro recupera os avisos válidos antes de verificar se já pode consultar outra página. A remoção do vigia apaga o registro inteiro.

**Entrega.** O balão reúne as mudanças válidas que cabem em 220 caracteres e confirma cada identificador. Os avisos de pausa após três falhas são independentes. O silêncio e o foco adiam a exibição. A fila cheia permite nova tentativa. Com o Slime escondido, a confirmação corresponde ao envio ao Windows. O aplicativo reconhece os identificadores já exibidos durante a sessão. Se o aplicativo inteiro fechar após a exibição e antes da gravação da confirmação, o aviso ainda poderá reaparecer dentro do prazo.

**Verificação.** A suíte completa passou em 244 segundos. Em três sessões descartáveis com página simulada, a primeira fechou em silêncio com um aviso pendente. A segunda exibiu a mudança uma vez e confirmou o identificador. A terceira abriu sem repetir o aviso. Os testes cobriram expiração, revogação, bloqueio da fala, agrupamento e confirmação por página. [Vigias](../proxima-versao/pausa-local/tests/cerebro/test_vigias.py) · [Fila](../proxima-versao/pausa-local/tests/Test-Intentions.ps1)

### 7.9 Modelos dos sonhos após reiniciar

**Gravação.** Depois da aprovação da rede, o treino escreve os cinco modelos e as contagens de transições reais e imaginadas em `cerebro/dados/redes/mundo.bin`. O arquivo ocupa 343.660 bytes. A gravação usa um arquivo temporário e substituição atômica. A identidade combina a rede salva com o conteúdo, a duração e a data de instalação de cada movimento. Os dois arquivos são publicados em sequência. Se houver uma interrupção entre as gravações, a próxima abertura confere a identidade antes de usar os modelos.

**Recuperação.** A inicialização verifica tamanho, integridade, versão dos momentos, dimensões, contagens e pesos finitos. Um conjunto incompatível é descartado e a rede válida continua disponível. A troca de movimento, a substituição da rede pela do filho, a reversão e o esquecimento invalidam o conjunto. Se a gravação falhar por falta de acesso, os modelos treinados ficam disponíveis na sessão atual.

**Verificação.** A suíte completa passou em 243 segundos. A primeira janela treinou com 12 dias sintéticos. A segunda recuperou as 49 saídas idênticas byte por byte. O teste noturno comparou também a média, a dispersão e a discordância e rejeitou arquivos truncados, pesos inválidos, outra versão dos dados e movimentos substituídos. A linhagem completou 20 ciclos, com até cinco redes anteriores, a atual e um arquivo de modelos do mundo. [Treino](../proxima-versao/pausa-local/tests/Test-Night.ps1) · [Linhagem](../proxima-versao/pausa-local/tests/Test-Lineage.ps1)

### 7.10 Escolha da rede na fusão

**Comparação.** Pai e filho fazem previsões independentes e recebem o mesmo resultado. Cada comparação válida soma as perdas ao histórico e à dupla atual. A troca dos pesos de qualquer rede ou de um movimento reinicia a pontuação da dupla e descarta as previsões pendentes. Quando os pesos continuam iguais, a evidência acumulada permanece válida.

**Decisão.** O filho vence se a família tiver pelo menos 72 horas, a dupla atual tiver comparações em três datas distintas e a perda do filho for menor. Empate, ausência de rede válida ou evidência insuficiente preservam o pai. A árvore do Refúgio mostra as perdas médias, os dias e o número de comparações de cada placar. Depois da fusão, o ramo conserva o resumo da decisão.

**Persistência.** A versão 2 de `filho.bin` guarda os dois placares, a identidade dos pesos do pai, a rede do filho e a verificação de integridade. Ao abrir uma versão antiga, o Slime conserva os resultados como histórico e começa a comparação atual do zero. Se a rede do pai mudar entre sessões, o histórico permanece e a dupla precisa de novas comparações.

**Verificação.** A suíte completa passou em 246 segundos. A inversão dos pesos fez o pai vencer nas três novas comparações apesar da vantagem histórica do filho. O treino noturno real com dados sintéticos reiniciou a pontuação da dupla. Duas janelas descartáveis confirmaram a escolha do pai quando faltavam comparações e a permanência do histórico na árvore. A exportação e a importação conservaram o placar. [Fusão](../proxima-versao/pausa-local/tests/Test-Lineage.ps1) · [Exportação](../proxima-versao/pausa-local/tests/Test-Soul.ps1)

### 7.11 Lembranças compartilhadas por significado

**Comandos.** Digite `lembranças da família` para consultar os números e temas permitidos. Use `compartilhar lembrança 7 música` com o número da lembrança escolhida. A marca vale para o filho atual e para as próximas divisões. `lembranças do filho` mostra as fontes disponíveis. `revogar lembrança 7` retira o acesso e mantém a lembrança original.

**Seleção local.** A herança reserva até seis lembranças. Prioriza as marcações explícitas e alterna temas. Um vocabulário local relaciona palavras como piano e violão a música. Entre alternativas semelhantes, a seleção favorece palavras ainda pouco representadas e usa o texto normalizado para desempatar. A mesma lógica organiza as opiniões elegíveis. O comando `lembre que` mantém o assunto original `voce`. A marca registra o tema da família separadamente. As restrições de origem, assunto, segredos e conteúdo sensível continuam valendo.

**Referências.** A linhagem guarda identificadores e marcações. Uma correção válida transfere a referência ao novo fato na mesma transação. A revogação e o esquecimento retiram o acesso, inclusive quando o banco reutiliza o número. A fusão encerra a lista do filho. Uma lembrança marcada pode entrar no diálogo diário quando não houver tradição de sono ou mudança de opinião para comentar.

**Verificação.** A suíte completa passou em 248 segundos. A seleção permaneceu coerente com a ordem de inserção invertida. Em duas janelas descartáveis, o filho recebeu “gosto de violão”, recuperou a correção “prefiro piano” e perdeu o acesso após a revogação. O pai conservou a fonte. [Testes locais](../proxima-versao/pausa-local/tests/cerebro/test_linhagem.py) · [Comandos](../proxima-versao/pausa-local/tests/Test-Brain.ps1)

### 7.12 Comparação de sequências imaginadas

**Escolha.** Na atualização da mente, perto do fim de uma pausa, o Slime usa os cinco modelos treinados quando o Instinto está autorizado a escolher ações. Ele compara até seis pares de ações distintas entre as três opções habituais mais bem avaliadas. A previsão do primeiro passo fornece o estado do segundo. A nota soma a recompensa esperada do primeiro passo a 60% da recompensa esperada do segundo. Para mudar a primeira ação, a vantagem precisa superar 0,05.

**Limites.** A comparação termina se a discordância passar de 0,10 em qualquer passo. O Slime mantém os intervalos de descanso, a exploração periódica e as regras de contexto. A escolha expira em dois segundos ou quando muda a ordem das alternativas. Só a primeira ação é executada. A próxima decisão usa o estado observado. A simulação preserva a previsão usada para medir surpresa e não gera experiências de treino.

**Verificação.** A suíte completa passou em 254 segundos. Em cinco cenários sintéticos com duas ações e recompensas definidas pelo teste, a comparação melhorou quatro resultados e manteve o quinto. Em uma janela descartável com o Instinto habilitado e duas alternativas, o Slime olhou em volta uma vez e não executou o salto previsto. O teste também conferiu foco, expiração, incerteza e a pausa antes da próxima escolha. [Comparação](../proxima-versao/pausa-local/slime-dream.cs) · [Decisão](../proxima-versao/pausa-local/slime-mind.cs) · [Testes](../proxima-versao/pausa-local/tests/Test-Dream.ps1)

### 7.13 Rotinas autorizadas de arquivos

**Criação.** Use uma pasta local já autorizada e uma subpasta direta existente. Por exemplo, `rotina criar C:\Entrada | PDFs | .pdf | 2 | 7` permite mover até dois PDFs por dia UTC durante sete dias. O Slime mostra a regra e pede aprovação específica. Os limites aceitos são de um a dez arquivos por dia e de um a trinta dias de validade. As extensões aceitas são `.pdf`, `.txt`, `.csv`, `.md`, `.png`, `.jpg` e `.jpeg`.

**Uso.** Digite `rotinas` para ver as regras. Substitua `ID` pelo código exibido. `rotina prever ID` lista o lote sem movê-lo. `rotina executar ID` usa a prévia uma vez, em até dez minutos. A autorização persiste após reabrir. Cada prévia vale só na sessão atual. O Slime confere as pastas, a extensão, o saldo e a assinatura dos arquivos. Uma alteração no lote após a prévia invalida a regra. Pedidos externos são recusados. Movimentações manuais continuam exigindo confirmação.

**Reversão.** `rotina revogar ID` cancela a regra e a prévia. `rotina desfazer ID` restaura o último lote disponível, inclusive após revogar. A reversão suspende as autorizações de movimentação naquela pasta. O Slime recusa sobrescrever um arquivo e registra a operação antes de mover. Na retomada, confere as assinaturas e reverte a parte concluída de uma operação interrompida.

**Verificação.** A suíte completa passou em 249 segundos. O teste interrompeu um lote de dez PDFs após cinco movimentos. A retomada restaurou os dez arquivos e suspendeu a regra. Em duas janelas descartáveis, a autorização persistiu, a revogação bloqueou o segundo lote e a reversão restaurou o primeiro. Os testes também cobriram a troca de extensão, a ocupação do destino, a origem externa e o limite diário. [Testes de ações](../proxima-versao/pausa-local/tests/cerebro/test_acoes.py) · [Botões de autorização](../proxima-versao/pausa-local/tests/Test-Brain.ps1)

**Ordem recomendada.** A1, A2, A3, B1, B2, B3, C1, C2, C3 e a comparação de sequências estão preparados para a próxima versão. A seção 9 registra a revisão integrada e os pontos restantes. O primeiro indicador de autonomia será a proporção de projetos locais que chegam a uma conclusão verificável ou são encerrados por falta de evidência.

## 8. Um mundo próprio · Refúgio persistente

O primeiro experimento no Refúgio é descobrir onde dormir melhor. A investigação da pausa após reuniões, descrita na seção 7.4, continua proposta para a rotina de trabalho. No Refúgio, o Slime pode testar escolhas locais mesmo quando o usuário não está interagindo com ele.

### 8.1 Cinco frentes

| Frente | Implementação | Critério de aceite |
|---|---|---|
| Ambiente persistente | **Primeira versão implementada.** A aba Abrigo tem três cantos, uma almofada móvel, luzes, água e um broto. A água evapora e o broto cresce enquanto há água. O relógio do ambiente avança também entre sessões. | Reabrir o aplicativo e encontrar os objetos no mesmo lugar, com a água e o crescimento atualizados pelo tempo transcorrido. Preservar jardim de foco, álbum e linhagem. |
| Necessidades com consequências | **Implementadas para sono, exploração, esforço e alimentação.** O corpo registra deslocamentos e refeições concluídas. As escolhas usam os resultados recentes e o estado da mente. Consulte a seção 8.6. | Medir a curiosidade, o cansaço e a fome na mente. Confirmar que a escolha muda quando a experiência ou a necessidade muda. |
| Objetivos nascidos da experiência | **Implementados no Refúgio.** O Slime formula perguntas sobre sono, curiosidade, esforço, fome e cansaço. Ele testa alternativas nas próximas oportunidades naturais. Consulte as seções 8.7 e 8.10. | Uma sequência de perdas, uma piora progressiva ou a lembrança de uma refeição melhor pode abrir uma investigação. Duas medições confirmam a alternativa. |
| Memória autobiográfica | **Implementada para sono, exploração, alimentação e investigação.** A linha do tempo guarda até 24 episódios de cada tipo. As seções 8.4, 8.8 e 8.9 descrevem o histórico e seu uso nas decisões. | Reabrir, consultar os resultados originais e distinguir escolhas, testes, confirmações e mudanças de preferência. |
| Cultura entre gerações | **Implementada para sono e alimentação.** O gêmeo testa o canto herdado e compara frutas em refeições compartilhadas. Consulte as seções 8.5 e 8.11. | A geração seguinte pode contrariar uma preferência da família com base nas medições. Mostrar a autoria, conservar o resultado e respeitar os controles. |

### 8.2 Experimento de sono

O Abrigo oferece **Alcova**, **Jardim** e **Janela**. Cada canto ocupa uma posição estável relativa à largura disponível do monitor. O Slime experimenta os três, depois escolhe o que apresentou melhor recuperação. Volta a testar um canto que ficou doze descansos sem visitas. A almofada e a luz podem ser alteradas no painel. A exposição é um parâmetro do ambiente virtual.

O ambiente modifica a velocidade de redução da pressão de sono. O aprendizado usa a pressão medida antes e depois do descanso, normalizada pelo tempo decorrido. O valor ×1 representa a recuperação padrão. Uma nova observação recebe peso de 55% na estimativa daquele canto para permitir adaptação. O Slime registra o resultado quando sai do sono. Descansos menores que 30 segundos e lacunas superiores a 120 segundos não contam como experiências.

A aba Abrigo mostra condições, visitas, recuperação estimada e o motivo da escolha. O comando `por que` consulta o motivo durante a entrada no ninho, o sono e o despertar. Posição fixa e movimento reduzido preservam a posição. O tempo com o aplicativo fechado atualiza o ambiente sem gerar descansos fictícios.

O estado do Refúgio é gravado no campo `world.refuge` de `estado.txt`. O formato tem versão própria. O aprendizado de sono permanece separado das redes do Instinto. O teste de migração preserva os dados antigos de foco, estrelas e formas. Uma entrada inválida do Abrigo reinicia somente esse estado.

### 8.3 Resultado e ativação

Em 24 descansos simulados de dez minutos, o Slime visitou os três locais. Escolheu a Alcova em dez dos primeiros doze. Depois que a luz da Alcova foi acesa, o primeiro descanso ali reduziu sua estimativa de recuperação. O Slime escolheu o Jardim no descanso seguinte e em dez dos doze descansos dessa segunda etapa. A preferência sobreviveu à recarga.

O ensaio verifica a adaptação em condições simuladas. Em uma cópia descartável, o aplicativo percorreu ninho, sono e despertar e salvou um descanso. Ao reabrir, recuperou a almofada na Janela e escolheu o Jardim, ainda inexplorado. Os cliques de luz, almofada e rega passaram na janela WPF isolada. A suíte completa passou em 237 segundos, incluindo `Test-Refuge.ps1` e a trava de instância única.

Os arquivos verificados foram integrados ao projeto em 26/12/2026. A instância que mede as 48 horas e os 21 dias continua com a versão de referência carregada. A nova aba ficará disponível na próxima inicialização. Se ocorrer um reinício de recuperação durante a coleta, registrar a mudança de versão e separar os períodos na comparação, conforme a seção 6.

[Ambiente e aprendizagem](../slime-refuge.cs) · [Sono](../slime-mind.cs#L226) · [Integração do ninho](../slime-play.ps1#L606) · [Painel](../slime-world.ps1) · [Experimento reproduzível](../tests/Test-Refuge.ps1)

### 8.4 Memória autobiográfica do sono

Ao deitar, o Slime registra o canto, a data, a hora, a luz, a temperatura, a posição da almofada, a pressão de sono e a estimativa disponível naquele momento. A decisão distingue primeira visita, reavaliação periódica e escolha pela melhor previsão. Ao acordar, ele acrescenta a duração e a recuperação medida. Quando a luz ou a almofada muda durante o descanso, a lembrança inclui essa informação.

Somente o ciclo de sono concluído no Abrigo fornece episódios. O carregamento do ambiente, o treino noturno e as previsões não criam lembranças. Um descanso inválido ou interrompido antes do mínimo fica fora da memória. O Slime monta os relatos com os dados do Refúgio, sem precisar de um modelo de linguagem ou de internet.

**Como conferir.** A aba **Abrigo → Minhas lembranças** e o comando `lembranças do refúgio` exibem o histórico. A pergunta `por que dormiu no Jardim?` recupera o motivo da última visita ao Jardim. A pergunta `por que mudou de canto?` procura dois descansos consecutivos escolhidos pela melhor estimativa. A resposta cita o resultado do anterior e as estimativas disponíveis na decisão seguinte. Uma coincidência entre luz e recuperação não prova causalidade. Se faltar evidência, o Slime diz que não consegue demonstrar a troca.

**Experimento com dados sintéticos.** No descanso 13, a luz estava acesa na Alcova. O Slime previa recuperação de ×1,39 e mediu ×0,73. Depois de atualizar a estimativa da Alcova para ×1,03, escolheu o Jardim para o descanso 14, com previsão de ×1,19. A consulta depois de recarregar os 24 episódios recuperou essa mudança, mesmo após outra visita exploratória. Em uma segunda simulação de 55 descansos, ficaram disponíveis os episódios 32 a 55. Os contadores e as estimativas continuam usando o aprendizado acumulado.

**Verificação em ambiente isolado.** A suíte geral passou em 233 segundos. Depois do ajuste para registros ilegíveis, os testes do Abrigo confirmaram que salvar e reabrir preserva os episódios dos dois lados de uma lacuna. Se o último descanso estiver ilegível, a resposta indica a falta de detalhes. Duas execuções da janela de teste confirmaram a gravação e a recuperação da lembrança no painel.

**Persistência.** A versão 2 de `world.refuge` em `estado.txt` lê o formato anterior, preserva as estimativas antigas e começa sem relatos fictícios. Um episódio ilegível é descartado individualmente. O comando `esquecer sono sim` limpa episódios e preferências do sono, preservando o ambiente. As operações gerais de esquecimento também limpam esse aprendizado. Uma Alma exportada anteriormente é uma cópia independente.
### 8.5 Tradições familiares no Refúgio

**Como nasce o costume.** Depois de conhecer os três cantos, o Slime compara os três últimos descansos válidos no canto recém-visitado. Os três precisam ter luz apagada, condições estáveis e recuperação individual de pelo menos ×1,10. A média deve superar a estimativa de cada alternativa por pelo menos 0,05. A tradição registra o canto, a geração de origem, o intervalo de episódios e a média. As lembranças pessoais continuam limitadas a 24.

**O que o filho faz.** Ao dividir, o gêmeo recebe o costume. Enquanto o pai dorme, o filho caminha até o canto herdado. A simulação calcula a taxa média de recuperação do gêmeo a partir da luz, temperatura, exposição e almofada desse canto durante o cochilo. O registro exige um descanso válido do pai e ao menos 30 segundos de sono do filho no destino. Caminhada, suspensão e interrupção do cochilo ficam fora da contagem.

**Quando a prática muda.** O gêmeo interrompe a transmissão ao observar recuperação abaixo de ×1,00 ou ao acumular cinco resultados abaixo de ×1,10. Um descanso do pai no mesmo canto abaixo de ×1,05 também encerra o costume. O gêmeo pode testar o melhor outro canto conhecido e apagado. Na fusão, três cochilos de pelo menos ×1,10, cada um superando o resultado descartado em 0,05 ou mais, atualizam a estimativa da família. A árvore registra a geração que descobriu a alternativa e a origem do costume substituído. As visitas periódicas para comparar cantos continuam.

**Onde consultar.** A aba Linhagem, o botão Tradições no Abrigo e o comando `tradições` mostram o progresso. A tradição fica junto do ambiente em `world.refuge`. O diálogo local recebe apenas o índice do canto confirmado e respeita o limite diário de conversa da família. A rotina respeita silêncio, foco, posição fixa e movimento reduzido. O comando `esquecer sono sim` apaga também o aprendizado compartilhado e os testes em andamento.

**Verificação.** Em 20 gerações simuladas, a família conservou a Alcova nas divisões, fusões e recargas. Na geração 21, acender a luz na Alcova levou o filho a rejeitá-la no primeiro cochilo. Ele testou o Jardim três vezes e, após a fusão, a geração 22 herdou o Jardim. Uma fusão antecipada descartou a variação incompleta. Outro ensaio alternou luz acesa e apagada em cada cochilo. A tradição durou quatro tentativas de baixo rendimento e foi abandonada na quinta.

Em uma cópia descartável do aplicativo, o gêmeo caminhou até a Alcova e mediu ×0,73 com a luz acesa. Enquanto o pai continuava dormindo ali, o filho foi ao Jardim nos três cochilos seguintes. A escolha sobreviveu à fusão e à reabertura. O teste da janela também cobriu foco, silêncio, posição fixa, movimento reduzido, botão Tradições, linhagem e esquecimento. [Simulação do Abrigo](../tests/Test-Refuge.ps1) · [Diálogo da linhagem](../tests/cerebro/test_linhagem.py)
**Regressão.** A suíte completa passou em 233 segundos na cópia isolada, incluindo 142 testes do cérebro. A verificação de queda também passou separadamente nos quadros 1110 e 1260. Os ensaios acelerados usam armazenamento descartável. As medições das 48 horas e dos 21 dias do Instinto continuam na instância que já estava aberta.

### 8.6 Exploração, esforço e alimentação

**Decisão e chegada.** Quando a mente escolhe pular, o corpo planeja um destino entre Alcova, Jardim e Janela. O mesmo mapa do ninho orienta a viagem. A cada pouso o Slime registra sua posição real, gasta energia e sente um pouco mais de fome. Distância, altura do pulo, temperatura e exposição definem o esforço simulado. A curiosidade e o tédio diminuem na chegada. A luz facilita a descoberta, a almofada torna a Alcova mais interessante e a água e o crescimento do broto dão motivos para revisitar o Jardim.

**Escolha com base no resultado.** Cada canto guarda a proporção da curiosidade aliviada e o custo de atravessar uma largura da área útil. O primeiro resultado inicia a estimativa. Cada observação seguinte tem peso de 45%. O Slime desconta distância, esforço e familiaridade e leva em conta sua curiosidade. Com reserva suficiente, compara locais novos e retesta os cantos que passaram nove visitas sem avaliação. A reserva é o menor valor entre a disposição e a fração de fome já satisfeita. Abaixo de 35%, o trajeto fica limitado a dois saltos menores. Abaixo de 16%, o Slime adia a saída. Foco, silêncio, posição fixa e movimento reduzido bloqueiam novos trajetos.

**Alimentação.** A última mordida atualiza a fome e o cansaço. O simulador atribui a cada fruta diferentes efeitos de saciedade e recuperação. O efeito sobre o cansaço também depende da fome inicial. Com menos de 10% de fome ou uma porção dividida, a refeição altera o corpo e fica fora da comparação de porções inteiras. O Slime compara as quatro frutas duas vezes e depois combina o alívio observado da fome com o alívio do cansaço ponderado pelo cansaço atual. Reavalia a fruta mais antiga quando passam oito refeições válidas desde a última prova. A pessoa continua decidindo se vai alimentar o Slime.

**Persistência.** O campo local `world.routine` contém os contadores, as médias recentes, a ordem dos resultados e a fome adicional do esforço. O campo `world.refuge` conserva o ambiente, o sono e a tradição. Um arquivo anterior começa sem medições de rotina. As contagens antigas de frutas continuam visíveis no álbum. Reabrir preserva a fome residual. A limpeza geral apaga o aprendizado e preserva as necessidades do corpo.

**Verificação isolada.** Um alerta interrompeu a caminhada depois de um salto. O ensaio seguinte percorreu a tela da posição 960 até 297,6, com a curiosidade caindo 53,1 pontos e o cansaço subindo 5,3 pontos. A maçã levou a fome de 55,2% a 3,3%. Em outra janela, com a mesma fome e oito refeições válidas, o Slime escolheu maçã com cansaço de 5% e uva com 80%. A preferência persistiu ao reabrir. [Simulação do Refúgio](../tests/Test-Refuge.ps1) · [Escolha e medição](../slime-routine.cs)

### 8.7 Objetivos nascidos da experiência

O Slime acompanha cinco necessidades do próprio corpo. Uma decisão de dormir, pular ou oferecer uma fruta pode servir para uma investigação. O relógio só verifica prazos. O Slime espera o próximo descanso, passeio ou refeição para medir o resultado. A pessoa continua decidindo se oferece a fruta e onde ficam a almofada e as luzes.

| Objetivo | O que o Slime compara | Referência mínima da simulação |
|---|---|---|
| R1 · Sono | Recuperação por tempo de sono no mesmo canto | ×1,00 |
| R2 · Curiosidade | Fração da curiosidade aliviada ao chegar | 55% |
| R3 · Esforço | Cansaço por largura útil de tela percorrida | Até 16 pontos |
| R4 · Fome | Fração da fome aliviada com cansaço abaixo de 25% | 89% |
| R5 · Cansaço | Alívio da fadiga ajustado pela fome inicial, com cansaço de pelo menos 25% | 30% |

**Abertura.** A referência inicial é a previsão disponível ou o mínimo da simulação, prevalecendo a meta mais exigente. A partir do primeiro resultado ruim, o Slime conserva essa referência por sete dias. Três resultados do mesmo canto ou fruta, cada um pior que a referência por mais de 0,04, abrem a investigação. No esforço, a diferença corresponde a quatro pontos por tela. Um resultado satisfatório da mesma opção interrompe a sequência. A noite interrompida, a mudança de luz ou almofada durante o sono, o passeio incompleto e a porção compartilhada ficam fora das comparações.

**Teste.** O Slime escolhe uma alternativa e testa duas vezes. Cada medida precisa melhorar a média inicial em pelo menos 0,04 e chegar à referência com tolerância de 0,04. Se a segunda medida falhar, ele tenta outra opção. A curiosidade tem prioridade quando duas perguntas disputam o mesmo passeio. O Slime pode esperar por energia suficiente, um deslocamento viável ou a próxima refeição. Foco, silêncio e reuniões suspendem as investigações. Alterações de autorização durante uma tentativa invalidam a medição.

**Encerramento.** O Slime adota a escolha confirmada, usa a nova preferência e retoma as revisitas periódicas. Se ela voltar a falhar duas vezes, ele a retira. O prazo de sete dias a partir da abertura ou o esgotamento das alternativas encerra a investigação como inconclusiva. Após um resultado inconclusivo, o Slime espera seis oportunidades válidas antes de voltar a observar a necessidade.

**Controle.** O painel Objetivos mostra a pergunta, a referência, a média inicial, cada teste, a confirmação e o prazo. A preferência local começa ativa a pedido do usuário e fica em `world.investigate`. Os resultados, prazos e vetos ficam em `world.goals`. A preferência é independente das permissões de serviços externos. `objetivos off` suspende a rotina e `objetivos on` retoma. `objetivos vetar R1` impede novas investigações sobre o sono. `objetivos desfazer R1` desativa uma preferência confirmada, preservando as medições comuns do Refúgio. `objetivos liberar R1` permite nova investigação a partir de três experiências novas. O veto persiste inclusive após esquecer as experiências. Os códigos R1 a R5 também aparecem em `projetos`.

**Validação.** Em 1.500 ciclos sintéticos, com 136 recargas do estado, as cinco necessidades geraram investigações. O Slime preservou o histórico de sono, exploração, refeições e objetivos em todas as recargas. No teste de fadiga, a maçã aliviou 18% do cansaço após ajuste pela fome, abaixo da referência de 30%. A uva atingiu 55% em dois testes. O Slime adotou a uva e manteve a decisão após recarregar. [Implementação](../slime-goals.cs) · [Testes do Refúgio](../tests/Test-Refuge.ps1)

**Teste no aplicativo.** Em duas sessões isoladas, três descansos de ×0,60 na Alcova levaram o Slime a experimentar o Jardim. O primeiro teste e a confirmação após reabrir deram ×1,16. A reversão retirou a preferência e preservou os sete descansos. Outro ensaio confirmou o aprendizado com uva, o veto e o desligamento persistente. A suíte completa do Windows passou em 231 segundos, incluindo 123 verificações do Refúgio e os 142 testes do cérebro.

### 8.8 Memória autobiográfica do Refúgio

**Linha do tempo.** O botão Minhas lembranças reúne os episódios em ordem decrescente. O descanso usa a hora em que o Slime se deitou. A viagem, a refeição e a investigação usam a hora do resultado ou da decisão. Cada tipo conserva os 24 registros mais recentes. A hora é gravada em UTC e exibida no horário local.

**Exploração.** A lembrança inclui o motivo da saída, o destino alcançado, os saltos, a distância em fração da largura útil, a curiosidade aliviada, o cansaço e as condições do Abrigo na chegada. Uma interrupção pode deixar cansaço e fome sem registrar uma chegada.

**Refeição.** A última mordida registra a fruta, o motivo da escolha quando conhecido e as mudanças de fome e cansaço. A fruta compartilhada e a refeição com pouca fome também entram na memória. O Slime explica por que as deixou fora da comparação de porções inteiras.

**Investigação.** O histórico acompanha a abertura da pergunta, os testes, as confirmações, a troca de alternativa e o encerramento. O Slime registra a referência, a média que motivou a pergunta, os resultados disponíveis e o motivo da decisão. Um veto ou uma reversão conserva a história da descoberta. Consultar o painel ou planejar um teste não cria lembranças.

**Persistência.** O campo `world.stories` acompanha os dados do Abrigo em `estado.txt`. Os relatos preservam os valores da época. Uma versão anterior conserva os descansos e as médias existentes e começa a registrar as novas experiências a partir da abertura. Um episódio ilegível é descartado individualmente. `esquecer sono sim` remove os descansos e os relatos de R1. A limpeza geral apaga as lembranças, mantendo os vetos.

**Verificação.** Na primeira sessão de teste, uma exploração, quatro refeições e dois passos de investigação produziram sete lembranças. Na segunda sessão, a confirmação da uva, a refeição e o veto elevaram o total para dez. O painel recuperou a escolha original e o teste de esquecimento preservou o veto. [Histórico](../slime-stories.cs) · [Testes](../tests/Test-Refuge.ps1)

Em 1.500 ciclos simulados, o histórico permaneceu idêntico em 136 recargas. Ao final, havia 96 episódios, com 24 de cada tipo. A suíte completa passou em 231 segundos, incluindo 138 verificações do Refúgio e 142 testes do cérebro.

### 8.9 Decisões com base nas lembranças

Para cada alternativa, o Slime procura a experiência comparável mais recente. Quando encontra uma, a avaliação combina 60% da estimativa acumulada com 40% do resultado daquele episódio. Se faltarem medidas comparáveis, ele usa a estimativa acumulada. As primeiras visitas, as revisitas periódicas e os testes de investigação conservam suas prioridades.

**Sono.** A lembrança precisa corresponder ao canto, à iluminação e à presença da almofada. O Slime exclui descansos forçados e aqueles em que o ambiente mudou durante o sono. Quando a lembrança altera a escolha, a explicação cita o número do descanso e a recuperação medida.

**Exploração.** O Slime compara a curiosidade aliviada e o cansaço por largura de tela percorrida. A distância atual e a energia disponível continuam pesando na decisão. A lembrança precisa corresponder à luz e à almofada no destino. Só uma chegada com medidas válidas entra nessa comparação.

**Alimentação.** O Slime distingue refeições com cansaço abaixo de 25% das demais. A lembrança combina o alívio da fome e do cansaço. Uma refeição compartilhada, com fome abaixo de 10% ou sem cansaço mensurável fica no histórico como relato. Somente uma refeição concluída pode registrar uma troca de fruta.

**Explicações.** `Por que mudou de ideia?` consulta a última mudança registrada entre os quatro tipos. A confirmação de uma investigação inclui a alternativa anterior, a média inicial e o resultado da confirmação. Uma reversão preserva o relato histórico. Consultar uma lembrança não reativa a preferência. As perguntas sobre canto, fruta e rota permitem recuperar mudanças específicas.

**Compatibilidade.** As novas viagens e refeições guardam medidas junto com o relato em `world.stories`. Os relatos antigos continuam disponíveis para leitura. As escolhas usam apenas medidas estruturadas. Os descansos já tinham dados suficientes para a comparação.

**Verificação.** Com as mesmas médias de alimentação, o Slime escolheu maçã sem o histórico de refeições e uva ao recuperar a experiência de cansaço. Ao apagar a luz da Alcova, ele voltou ao canto com base no primeiro descanso. Em duas sessões isoladas, o balão explicou a escolha após a confirmação da investigação. Em 1.500 ciclos simulados, a última explicação e o histórico permaneceram idênticos em 136 recargas. [Decisões](../slime-routine.cs) · [Lembranças](../slime-stories.cs) · [Testes](../tests/Test-Refuge.ps1)

### 8.10 Objetivos criados a partir de lembranças

O Slime pode investigar algo que ainda funciona. Ao terminar um descanso, uma exploração ou uma refeição, consulta até sete dias de experiências do Refúgio. Cada pergunta ocupa o espaço da necessidade correspondente em R1 a R5. A rotina que detecta três resultados abaixo da previsão continua disponível.

**Sono, curiosidade e esforço.** Três resultados consecutivos no mesmo lugar podem abrir uma investigação quando o desempenho cai pelo menos 0,04 a cada passo e o último resultado ainda alcança o mínimo. O Slime compara a luz e a posição da almofada. Para o sono, descarta descansos interrompidos por mudanças no ambiente e procura outro canto com boa recuperação nas condições atuais. Para as visitas, avalia separadamente a curiosidade aliviada e o custo por tela percorrida.

**Fome e cansaço.** Depois de comer a mesma fruta três vezes seguidas, o Slime procura outra que tenha aliviado pelo menos quatro pontos percentuais a mais em situação semelhante. Ele separa as refeições pelo cansaço inicial. As medidas de fadiga anteriores refletem o alívio efetivo na refeição. A comparação com o resultado atual ajustado pela fome é conservadora. As porções compartilhadas ficam fora da pesquisa.

**Explicação e controle.** O comando `por que investigou?` mostra a origem da pergunta e os resultados. O painel `objetivos` indica o próximo teste e o prazo. A história da pergunta fica em `lembranças de investigações`. Ela atravessa recargas mesmo quando os episódios de origem saem da janela de 24 registros. A pausa interrompe a sequência usada para levantar uma hipótese. Os vetos, o esquecimento e a exigência de duas confirmações continuam valendo. Os estados antigos começam com a janela de observação vazia.

**Teste em duas sessões isoladas.** O Slime repetiu a laranja três vezes e lembrou que a uva aliviara 49,5% do cansaço. O painel mostrou a comparação com a laranja e o primeiro teste de uva. Depois de reabrir, o Slime explicou a pergunta, confirmou o resultado com uma segunda refeição e aceitou o veto. Nos testes de sono, as recuperações de ×1,65, ×1,50 e ×1,40 motivaram uma investigação acima do mínimo de ×1,00. [Objetivos](../slime-goals.cs) · [Histórico](../slime-stories.cs) · [Testes](../tests/Test-Refuge.ps1)

### 8.11 Tradições alimentares entre gerações

**Origem.** Depois de provar as quatro frutas pelo menos duas vezes sozinho, o Slime pode ensinar ao gêmeo a preferência que usaria naquele momento. Se a família já comparou frutas para a mesma necessidade, o gêmeo parte do resultado anterior. Ele escolhe como alternativa a outra fruta com a melhor média pessoal para aquela necessidade.

**Comparação.** A primeira oferta define se a família vai comparar a fome ou o cansaço. A partir de 25% de cansaço, acompanha o cansaço. Abaixo disso, acompanha a fome. A família alterna a fruta herdada e a alternativa em quatro refeições compartilhadas. Só conta quando o Slime termina a metade oferecida, com fome inicial de pelo menos 10% e ainda na mesma faixa de cansaço. A medida é a fração da necessidade do Slime aliviada pela meia porção. As médias individuais usam frutas inteiras.

**Fusão e aprendizagem.** A menor das duas medidas da alternativa precisa superar a maior das duas medidas da fruta herdada em pelo menos quatro pontos percentuais. Na fusão, o Slime guarda a geração, as frutas e as quatro medidas. Se a alternativa venceu, ele a testa uma vez sozinho na próxima oportunidade compatível. As investigações de R4 e R5 e a revisão periódica das frutas têm prioridade. Uma fusão antecipada descarta a comparação incompleta e preserva a última conclusão familiar.

**Consulta e persistência.** O comando `tradições`, o botão Tradições do Abrigo e a Linhagem mostram os resultados. O campo `world.routine` guarda a última conclusão e o teste do gêmeo atual. Um teste parcial só continua com a mesma geração. A limpeza geral apaga os dois registros. Os controles de pausa, desligamento e veto também valem para a experiência familiar.

**Verificação.** Em duas sessões de teste do aplicativo, o gêmeo retomou a comparação após duas refeições. As metades de maçã aliviaram em média 8,1% do cansaço e as de uva, 24,8%. Após a fusão, o painel explicou a sugestão de provar a uva. Os testes do Refúgio também verificaram uma geração seguinte, uma fusão antecipada, o veto e o esquecimento. [Rotina](../slime-routine.cs) · [Linhagem](../slime-world.ps1) · [Testes](../tests/Test-Refuge.ps1)

### 8.12 Horta e laboratório

**Atividades autônomas.** No Refúgio, as abas `horta` e `laboratório` mostram o que o Slime está fazendo. Ele alterna entre três plantações e a bancada. Cada etapa leva 12 segundos de atividade disponível. O Slime planta, rega, acompanha o crescimento e colhe maçãs, laranjas e uvas. Cada fruta tem estoque de até seis unidades. Escolher uma fruta da colheita a coloca na tela para a alimentação habitual.

**Laboratório imaginário.** As poções de bolhas podem dar certo ou estourar. A chance de acidente começa em 35% e cai cinco pontos a cada sucesso até chegar a 10%. O estouro gera fumaça na bancada, partículas e uma pequena sacudida no Slime. Com movimento reduzido, a bancada registra o acidente sem a sacudida ou as partículas. As colheitas e os acidentes entram no diário.

**Controle.** As atividades começam habilitadas. Use `oficina off` para pausar as duas e `oficina on` para retomar. O tempo avança quando o Slime está ocioso, visível e acordado, sem silêncio, foco ou digitação. A oficina conserva a etapa, o estoque e o resultado das experiências em `world.workshop`. O tempo fora do aplicativo não produz colheitas nem acidentes. [Atividades](../proxima-versao/pausa-local/slime-workshop.cs) · [Interface](../proxima-versao/pausa-local/slime-workshop.ps1) · [Testes](../proxima-versao/pausa-local/tests/Test-Workshop.ps1)

## 9. Revisão integrada da próxima versão

**Pacote.** A [versão preparada](../proxima-versao/pausa-local/) reúne 45 arquivos para aplicar sobre a versão atual. A suíte completa passou em 250 segundos antes da oficina e em 245 segundos com a horta e o laboratório. O ensaio em duas sessões usou banco e arquivos descartáveis, observações sintéticas e uma página simulada. Os testes de rede e as medições pessoais seguem separados.

**Primeira sessão.** O treino noturno recebeu 12 dias sintéticos. O Slime iniciou projetos de pausa e curiosidade, mostrou o prazo e adiou a tarefa curta. A janela confirmou o lembrete, criou uma rotina de PDFs, compartilhou uma lembrança com o filho e fechou em silêncio com um aviso de página pendente.

**Segunda sessão.** As 49 previsões foram idênticas. A janela recuperou o filho, a lembrança, a tarefa, o aviso e a produção da horta e do laboratório. A fusão preservou o pai sem evidência suficiente para a troca. A rotina revogada bloqueou o lote seguinte e a reversão devolveu o PDF original. A comparação de sequências e a inversão do desempenho das redes também passaram nos testes específicos.

**Desempenho.** Três intervalos com a janela visível mediram 11,32%, 4,87% e 7,66% de um núcleo no corpo, média de 7,95% ante o limite de 14,7%. O corpo atingiu 224,14 MiB e o cérebro 28,75 MiB. O maior intervalo entre quadros registrado foi de 70 ms. A janela ficou entre 33,5 e 34,2 quadros por segundo. O ensaio usou configuração local e não mediu a latência de serviços externos.

### 9.1 Pendências para concluir o plano

- **Continuidade.** Completar as 48 horas e os 21 dias do Instinto antes de instalar o pacote. O registro real ainda precisa de dias com rede e da primeira noite de treino pessoal. A referência de estabilidade é a sessão iniciada em 27/12 às 14h41 UTC. O período do Instinto vai até 14/01/2027 inclusive.
- **Corpo e fala.** A atribuição das reações e os bloqueios foram verificados na cópia isolada. A seção 9.6 descreve os casos testados. A janela isolada passou pelos testes de entrega nas quatro escalas.
- **Aprendizado.** A seção 9.7 registra a comparação de 30 dias do item 3.1. A comparação de sequências passou em cinco cenários sintéticos. A prova de 20 gerações da linhagem neural passou, enquanto as tradições do Refúgio ainda precisam do ensaio de 20 gerações e da retirada de hábitos desfavoráveis em até cinco oportunidades.
- **Rotina pessoal.** Faltam a nota do próximo passo por tarefa, as estrelas em bordas de janelas e o histórico de sete dias do jardim de foco. A horta tem um ciclo próprio.
- **Validações externas.** A conexão real do Google Agenda depende do consentimento. A prova de voz com 20 frases, o modelo de busca por significado e a avaliação das respostas externas dependem de dados e permissões próprios. O Claude Code continua adiado. [Plano 8.0](../PLANO_IMPLEMENTACAO_8.0.md) · [Medições](medidas.md)

### 9.2 Agenda durante a conversa e retomada de planos

**Agenda local.** O canal responde às consultas de hoje e amanhã usando os lembretes enviados pelo aplicativo. A consulta tem contexto próprio para perguntas como “E amanhã de manhã?”. O identificador de cada pedido mantém o indicador de pensamento enquanto outra resposta está em andamento. O sono, a mudança de privacidade, a troca de provedor e a mudança de visibilidade invalidam as respostas antigas. A consulta rápida usa a agenda local. [Canal](../proxima-versao/pausa-local/cerebro/nucleo.py) · [Teste](../proxima-versao/pausa-local/tests/cerebro/test_ciclo.py)

**Retomada.** Depois da aprovação, o Slime grava em `cerebro/dados/desfazer/plano-pendente.json` a intenção, os identificadores, o estado esperado antes e depois de cada passo e o resultado. O arquivo acompanha um plano por vez. Ao reabrir, `plano pendente` mostra o que foi confirmado. `plano retomar` pede nova aprovação e executa somente os passos pendentes. `plano descartar` encerra a retomada preservando os dados já gravados. Mudanças externas ou um horário vencido impedem a continuação. [Planos](../proxima-versao/pausa-local/slime-plan.ps1) · [Testes](../proxima-versao/pausa-local/tests/Test-Undo.ps1)

**Verificação.** A suíte completa passou em 248 segundos. Em duas janelas descartáveis, a consulta respondeu antes de liberar a conversa simulada. A resposta antiga foi descartada após `dorme` e `acorda`. A primeira recusa de retomada manteve o rascunho pendente. A aprovação seguinte concluiu o plano. Em dois processos de teste interrompidos antes e depois da gravação do lembrete, a retomada deixou um lembrete e um rascunho em cada caso. O teste de alteração externa preservou o caderno.

### 9.3 Carinho e aprendizado por gesto

O Slime converte o cursor para as coordenadas da imagem usando a escala e a transformação da janela. Em repouso, os pixels visíveis delimitam o contato. O corpo afunda junto ao toque e uma onda de brilho se espalha. A pressão diminui gradualmente na saída. Com movimento reduzido, o gesto continua válido e a deformação fica desligada.

O carinho começa após 12 quadros de contato e cinco pixels de deslocamento no desenho. Uma passagem rápida ou o cursor parado não inicia o gesto. Uma aceleração breve durante o carinho preserva o registro. Seis quadros fora do corpo ou 25 sem movimento encerram o gesto. A recompensa, o humor e o som são acionados uma vez. Os corações continuam ao longo do contato.

**Verificação.** A janela isolada recebeu movimentos simulados em 1,5×, 2×, 2,5× e 3×. Cada gesto de 100 quadros gerou seis corações e uma experiência. O teste de renderização verificou o contorno, a recuperação pixel por pixel e dois gestos próximos, incluindo movimento reduzido. A suíte completa passou. [Corpo](../proxima-versao/pausa-local/slime-core.cs) · [Teste](../proxima-versao/pausa-local/tests/Test-Pet.ps1)

### 9.4 Antecipação dos impactos

Na queda, a previsão acompanha até seis quadros de movimento, com gravidade e desaceleração horizontal. A primeira superfície atingida orienta o olhar e define o ponto de contato. Em caso de empate com uma parede, a superfície horizontal tem prioridade. A largura usada para calcular o contato fica fixa durante a aproximação. Uma mudança de trajetória, de limites ou de suporte invalida a previsão.

Antes da batida, o Slime olha para o alvo, levanta as sobrancelhas, abre a boca e contrai o corpo. Com movimento reduzido, conserva a expressão e dispensa a contração adicional. No contato, a reação da gelatina assume a expressão. Nos saltos, a previsão acompanha o pouso no suporte atual.

**Verificação.** A janela isolada simulou o chão, o teto, as duas paredes e a remoção de uma plataforma em 1,5×, 2×, 2,5× e 3×. A remoção cancelou a previsão no quadro seguinte e a queda continuou. Os testes também cobriram mudanças de direção, empates, variação da largura, pouso e movimento reduzido. A suíte completa passou. [Previsão](../proxima-versao/pausa-local/slime-habitat.cs) · [Expressão](../proxima-versao/pausa-local/slime-life.cs) · [Testes](../proxima-versao/pausa-local/tests/Test-Impact.ps1)

### 9.5 Fim do pensamento e entrega da resposta

Cada pergunta fica ativa até chegar sua resposta ou o aviso de término com o mesmo identificador. Enquanto houver uma consulta pendente, o núcleo continua girando. Ao terminar a última, o raio e a velocidade diminuem por cerca de 200 ms. O cancelamento encerra o efeito imediatamente e invalida as mensagens antigas.

O brilho e a expressão de resposta aparecem por cerca de 250 ms após a entrega confirmada no balão. Uma fala retida aguarda a exibição. Se outro pedido começar antes disso, a entrega antiga perde a reação visual. Com movimento reduzido, o Slime acompanha os pedidos sem a órbita e a expressão animada.

**Verificação.** A janela isolada recebeu duas respostas em ordem inversa, uma falha e um cancelamento nas escalas de 1,5×, 2×, 2,5× e 3×. Os testes verificaram o retorno do núcleo ao movimento normal, a entrega adiada e o descarte de mensagens antigas. A suíte completa passou. [Canal](../proxima-versao/pausa-local/slime-brain.ps1) · [Expressão](../proxima-versao/pausa-local/slime-life.cs) · [Testes](../proxima-versao/pausa-local/tests/Test-Brain.ps1)

### 9.6 Atribuição das reações às falas entregues

O registro da fala acontece depois que o texto entra no balão. A prioridade, o silêncio e a visibilidade são verificados antes de consumir a oportunidade. O identificador distingue duas entregas com texto idêntico. Uma tentativa bloqueada preserva a lista de frases recentes, o intervalo de reação ao toque e a oportunidade de falar.

Uma fala espontânea entregue abre uma janela de até 60 segundos. O primeiro contato elegível encerra a janela. Dispensar o balão é uma resposta explícita. Carinho, toque, transporte gentil e arremesso são sinais de interação. Comandos, refeições e sustos seguem como eventos próprios. Sem reação, a disposição de falar permanece igual. Um aviso ou uma resposta solicitada encerra a janela anterior.

A mesma entrega identifica a piada e a amostra do experimento de duração. O histórico do Instinto marca a mudança de fala no campo de eventos existente. O treinamento e o placar interrompem a busca pela reação anterior quando outra fala é entregue.

**Verificação.** A janela isolada em 1,5×, 2×, 2,5× e 3× e os testes da mente cobriram balão ocupado, entrega, texto idêntico, ocultação, coincidências, dispensa repetida e carinho. A simulação de dois dias preservou a disposição inicial de 0,5 na ausência de reação. O teste da plataforma falhou durante um alerta e passou na repetição isolada. A suíte completa passou em 264 segundos na segunda execução. [Mente](../proxima-versao/pausa-local/slime-mind.cs) · [Testes de fala](../proxima-versao/pausa-local/tests/Test-Mind.ps1) · [Treinamento](../proxima-versao/pausa-local/tests/SlimeTrainChecks.cs)

### 9.7 Efeito observado nas necessidades

O Slime registra fome, cansaço, sono, tédio, curiosidade, contato e receio antes de iniciar cada ato. Ao terminar, compara os valores com o estado do corpo naquele momento. A aterrissagem fornece o custo e a descoberta dos saltos físicos. Ações interrompidas contam para o risco de interrupção e ficam fora da média de alívio. Suspensão e sono descartam uma observação incompleta.

A mente guarda o último par de medições, o contexto inicial e o resultado. Para cada ação, distingue presença livre, trabalho ou concentração e ausência. O arquivo local de vida conserva contagens de conclusões e interrupções, duração média e variação média das sete necessidades. Registros anteriores começam sem observações. Trocar um movimento aprovado limpa a experiência daquele espaço. Esquecer o aprendizado limpa essas estatísticas.

Após quatro observações, a mente começa a ajustar a escolha. O peso do alívio medido cresce gradualmente até 80%. Em caso de urgência, conta também quanto tempo levou para obter esse alívio. Ações frequentemente interrompidas perdem prioridade. O Slime reserva mais descanso quando há interrupções e pode antecipar a próxima escolha quando já conhece uma ação útil. A fome e o sono continuam dependendo das rotinas próprias. Os ajustes influenciam a escolha e as pausas, sem reaplicar o alívio ao corpo.

**Simulação pareada.** Cada semente passou por 30 dias com oito horas de interação e 16 horas de sono simulado por dia. A agenda externa, independente das escolhas, aplicou digitação, carinho e refeições nos mesmos instantes. O ensaio usou o corpo com rotas e aterrissagem, sem rede treinada. A cada segundo ativo, o teste contou uma vez se alguma das sete necessidades ultrapassou 0,8, mesmo quando várias estavam altas. Uma interrupção corresponde ao início de digitação durante um ato. A comparação usa a mente anterior à tarefa, com o mesmo simulador dos dois lados.

| Semente | Segundos antes | Segundos depois | Interrupções antes | Interrupções depois |
|---|---:|---:|---:|---:|
| 1 | 406.717 | 388.324 | 610 | 663 |
| 2 | 545.787 | 399.746 | 641 | 763 |
| 3 | 330.146 | 258.582 | 632 | 668 |
| 4 | 348.783 | 351.393 | 639 | 482 |
| 5 | 218.381 | 217.964 | 638 | 606 |
| 6 | 203.137 | 207.528 | 651 | 494 |
| 7 | 242.118 | 248.739 | 606 | 577 |
| 8 | 372.570 | 285.777 | 603 | 713 |
| 9 | 416.121 | 419.414 | 665 | 637 |
| 10 | 431.908 | 294.271 | 638 | 693 |
| 11 | 329.341 | 285.651 | 629 | 621 |
| 12 | 272.475 | 269.957 | 657 | 589 |
| **Total** | **4.117.484** | **3.627.346** | **7.609** | **7.506** |

**Resultado.** O tempo crítico agregado caiu 11,90% e as interrupções caíram 1,35%. Nas sementes 1 a 6, as reduções foram 11,17% e 3,54%. Nas sementes 7 a 12, o tempo caiu 12,63% e as interrupções aumentaram 0,84%. O tempo crítico aumentou em quatro sementes e as interrupções aumentaram em cinco.

O tédio acima do limiar caiu de 1.478.259 para 721.873 segundos. A fome alta subiu de 68.646 para 117.719 segundos, cerca de 2min16s adicionais por dia ativo em média. O tempo com sono alto ficou em 3.046.793 segundos nos dois grupos. Essas contagens por necessidade podem se sobrepor. A agenda de refeições foi fixa e a versão nova executou mais atos. O ensaio mede o resultado conjunto da escolha e das pausas.

**Reprodução.** Execute `tests/Test-Effects.ps1 -Days 30 -FirstSeed 1` e repita com `-FirstSeed 7`. Para o controle, execute cada comando em um processo PowerShell separado com `-Baseline` apontando para a cópia anterior de `slime-mind.cs` (SHA-256 `FEADC2A99F6C615ECF8111258F7225CF182E02309E8552A7DFF5B906C5CA037E`). A janela isolada registrou conclusão, interrupção por digitação e pausa em 1,5×, 2×, 2,5× e 3×. A suíte completa passou em 261 segundos.

[Mente](../proxima-versao/pausa-local/slime-mind.cs) · [Integração](../proxima-versao/pausa-local/slime-mind.ps1) · [Validação](../proxima-versao/pausa-local/tests/Test-Effects.ps1) · [Simulador](../proxima-versao/pausa-local/tests/SlimeEffects.cs)
