# Slime · Autossuficiência e vida artificial

Revisão de quatro agentes em 26/12/2026. As propostas abaixo partem do código atual. O supervisor de estabilidade já está em execução. As outras ideias aguardam implementação.

## Onde começar

O Slime já tem necessidades, memória, previsão e um corpo que reage. O próximo avanço é permitir que ele aprenda com os efeitos de suas próprias escolhas. Por exemplo, se explorar a tela costuma aliviar o tédio, mas acaba cansando o Slime durante a tarde, ele pode experimentar um descanso curto antes de explorar e comparar os resultados.

A ordem proposta é proteger a continuidade, tornar as decisões observáveis e só então ensinar comportamentos que possam ser transmitidos aos filhos. Assim, os testes conseguem distinguir um hábito útil de uma reação ocasional.

## 1. Autossuficiência e continuidade

### 1.1 Recuperação independente da janela

O registro interno de saúde para junto com o aplicativo se a janela travar. O supervisor externo verifica o processo, a atividade do placar e o registro de saúde. Se a janela ficar sem resposta, tenta o fechamento normal e só encerra à força após confirmar o travamento. A trava de instância impede duplicações.

**Implementado nesta revisão.** O monitor verifica a instância a cada 30 segundos. A confirmação de travamento exige atraso superior a seis minutos no registro de saúde, mais de 150 segundos sem momentos e três sondagens consecutivas sem resposta. Pausas do sistema reiniciam a contagem. Ao atingir três reinícios em 30 minutos, o supervisor registra o incidente e interrompe as tentativas.

**Teste.** Verificar o encerramento e o reinício em cópia descartável, a resposta da janela real, a ausência de duplicação e a detecção de lacunas. Um fechamento voluntário deve ser precedido pelo encerramento do monitor. Para isso, crie o arquivo vazio `cerebro/dados/monitor.parar` e aguarde até 30 segundos.

[Supervisor](../monitor-slime.ps1) · [Registro de saúde](../slime-health.ps1) · [Janela e trava](../slime.ps1)

### 1.2 Disponibilidade durante uma conversa lenta

O cérebro tem um trabalhador que processa os pedidos em sequência. Uma inferência lenta pode atrasar até uma consulta simples à agenda. Separar o trabalho do modelo da fila de decisões e acompanhar a idade do pedido mais antigo. Consultas locais simples devem continuar disponíveis enquanto o modelo pensa.

**Risco e teste.** Uma resposta tardia pode chegar depois do comando `dorme` ou de uma mudança de permissão. Bloquear a inferência em teste, pedir a agenda e depois suspender o cérebro. A agenda deve responder antes da liberação do modelo. Descartar a resposta obsoleta.

[Fila de trabalho](../cerebro/nucleo.py) · [Canal do corpo](../slime-brain.ps1) · [Conversa local](../cerebro/local.py)

### 1.3 Retomar um plano interrompido

Associar cada etapa ao identificador do plano e registrar a intenção antes da gravação. Depois de verificar o resultado em disco, marcar a etapa como confirmada. Na reabertura, mostrar o que foi concluído, o que ficou incerto e o que falta. Pedir nova aprovação para continuar.

**Risco e teste.** Uma interrupção entre salvar e confirmar pode duplicar um lembrete. Simular uma queda nesse intervalo e conferir o identificador do lembrete antes de retomar. Alterar o caderno por fora e verificar se a recuperação respeita a edição. Preservar a reversão individual.

[Planejamento](../slime-plan.ps1) · [Histórico](../slime-undo.ps1) · [Testes](../tests/Test-Undo.ps1)

## 2. Presença e comunicação pelo corpo

### 2.1 Carinho que acompanha o cursor

Ao acariciar, fazer a superfície ceder sob o cursor, formar uma onda atrás dele e recuperar a forma ao soltar. Uma passada rápida deixa uma ondulação. Um gesto lento faz o Slime fechar os olhos e se aninhar. Usar coordenadas locais normalizadas para a deformação.

**Risco e teste.** Distinguir passagem do cursor de carinho intencional. Registrar uma reação por gesto. Repetir nas quatro escalas, conferir a área clicável e verificar a recuperação após soltar.

[Gestos](../slime.ps1) · [Contorno](../slime-core.cs)

### 2.2 Olhar que antecipa o impacto

Durante um salto ou arremesso, prever o ponto de contato pelo movimento e pelo suporte atual. O Slime olha primeiro para aquele ponto, recolhe os braços perto do impacto e acompanha a própria recuperação. Manter o alvo enquanto a trajetória continuar válida.

**Risco e teste.** Evitar oscilação do olhar e dar prioridade à expressão de impacto. Reproduzir colisões com chão, paredes e teto, além de uma plataforma que desaparece durante a queda.

[Olhar](../slime-life.cs) · [Suporte](../slime-body.ps1) · [Habitat](../slime-habitat.cs) · [Testes](../tests/Test-Habitat.ps1)

### 2.3 Reação ao terminar de pensar

Associar a animação ao identificador do pedido ativo. Quando a resposta chega, o núcleo desacelera, o olhar volta à pessoa e o Slime abre a boca junto com o balão. Se a consulta falhar, ele solta o ar e o núcleo se acomoda.

**Risco e teste.** Uma resposta antiga pode interromper a animação de uma pergunta nova. Simular duas perguntas consecutivas, chegada fora de ordem e cancelamento. Respeitar movimento reduzido.

[Canal](../slime-brain.ps1) · [Núcleo](../slime-life.cs) · [Testes de expressão](../tests/Test-Expression.ps1)

## 3. Aprendizado e vida artificial

### 3.1 Aprender o efeito das próprias ações

A escolha de atos usa expectativas de alívio para necessidades como tédio, cansaço e medo. Medir a mudança real depois de cada ação e ajustar a expectativa por contexto. Descartar episódios interrompidos por intervenção externa. Exigir repetição antes de alterar uma preferência.

**Experimento.** Comparar 30 dias simulados com sementes iguais. Buscar pelo menos 10% menos tempo com necessidades acima de 0,8, sem aumento de interrupções. O risco principal é atribuir ao ato uma melhora causada por outro evento.

[Mente](../slime-mind.cs) · [Simulação](../tests/Test-Lives.ps1)

### 3.2 Imaginar alternativas antes de agir

Comparar sequências curtas, como explorar e descansar ou alongar e explorar. Estimar a recuperação de energia e a redução de tédio. Executar a primeira ação e reavaliar com o resultado observado. Fazer o cálculo fora do desenho.

**Experimento.** Comparar com a escolha atual em cinco rotinas simuladas. Aprovar se quatro melhorarem e a quinta não piorar. Interromper a previsão quando a discordância entre modelos superar 0,10.

[Sonho e imaginação](../slime-dream.cs) · [Escolha de atos](../slime-mind.cs) · [Testes](../tests/Test-Dream.ps1)

### 3.3 Tradições familiares

Na divisão, transmitir uma sequência que o pai costuma repetir após uma situação, como acenar e se alongar no fim de uma reunião. O filho pode experimentar, adaptar ou abandonar a sequência. Na fusão, conservar a história da tradição junto com o resultado da escolha da rede.

**Experimento.** Simular 20 gerações com mudanças de rotina. A tradição útil deve sobreviver ao reinício. Uma tradição desfavorável deve desaparecer em até cinco oportunidades. Respeitar foco, silêncio e aprovação de movimentos.

[Linhagem](../slime-lineage.cs) · [História familiar](../cerebro/linhagem.py) · [Testes](../tests/Test-Lineage.ps1)

## 4. Ideias independentes

### 4.1 Retomar de onde parei

Ao pausar ou trocar de tarefa, oferecer uma anotação opcional para o próximo passo. Na volta, exibi-la junto ao botão Focar. Integrar ao vínculo entre tarefa e sessão de foco.

**Teste.** Verificar persistência após reiniciar, isolamento entre tarefas e abertura de registros antigos. Evitar interromper quem só quer pausar rapidamente.

[Tarefas](../slime-tasks.ps1) · [Testes](../tests/Test-Tasks.ps1)

### 4.2 Trilha de estrelas pelas janelas

Posicionar a próxima estrela em uma borda visível e alcançável. Se a janela mudar ou fechar, deslocar o alvo sem penalizar o jogador. Recorrer ao posicionamento atual quando nenhuma plataforma estiver disponível.

**Teste.** Simular bordas encobertas, janelas removidas e trajetórias impossíveis. Conferir que o alvo continua acessível, inclusive com escalas diferentes.

[Minijogo](../slime-world.ps1) · [Bordas e trajetórias](../slime-habitat.cs) · [Testes](../tests/Test-Habitat.ps1)

### 4.3 Jardim da semana

Mostrar sete brotos no Refúgio, um por dia. A altura representa o tempo de foco. Selecionar um broto revela o total daquele dia. O jardim pode mostrar dias sem sessões com uma semente ainda fechada.

**Teste.** Conferir a meia-noite, a semana sem sessões, o reinício e a migração do contador diário. Evitar inventar tempos para dias anteriores ao primeiro registro.

[Refúgio](../slime-world.ps1) · [Suíte](../tests/Test-Slime.ps1)

## Sequência proposta de implementação

| Etapa | Entregas | Critério para avançar |
|---|---|---|
| 1 | Continuidade de conversa e retomada de planos | Uma consulta local continua responsiva e nenhum lembrete é duplicado após falha. |
| 2 | Reação ao pensamento, carinho e olhar antecipado | O corpo reage ao pedido ativo e a área clicável permanece correta. |
| 3 | Aprendizado dos efeitos e imaginação de alternativas | Melhora mensurável em simulação com as mesmas sementes. |
| 4 | Tradições familiares | A linhagem conserva hábitos úteis e abandona os prejudiciais. |
| 5 | Próximo passo, jardim e trilha de estrelas | Persistência do histórico e interação correta com janelas móveis. |

## Acompanhamento em andamento

A coleta contínua começou em 26/12/2026 às 14h00m50s UTC. O primeiro resultado de 48 horas só será possível a partir de 28/12, se não houver suspensão longa ou reinício. O período do Instinto vai de 25/12/2026 a 14/01/2027, inclusive. O encerramento será avaliado em 15/01 UTC. Dias ausentes ficam registrados como lacunas.

O supervisor local fica ativo durante a sessão do Windows. Salva uma cópia do CSV e do resumo ao atingir 48 horas, e uma cópia do placar ao fim do período. O cruzamento dos dois resultados deve considerar erros, reinícios, variação de memória, dias com rede, dias com comparação e resultados sob comando do Instinto.

[Estado do monitor](../cerebro/dados/monitor.json) · [Histórico do supervisor](../cerebro/dados/monitor.log) · [Amostras](../cerebro/dados/estabilidade.csv) · [Placar do Instinto](medidas.md)
