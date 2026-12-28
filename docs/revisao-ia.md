# Slime como assistente pessoal com IA

O objetivo é que o Slime entenda um pedido em português, use o que sabe sobre você, escolha uma ação adequada, confira o resultado e aprenda com a sua resposta. O comportamento deve continuar útil com a internet desligada.

## Primeira implementação

O Slime agora usa o Qwen 3.5 4B pelo Ollama local. As perguntas sobre tarefas e lembretes consultam os registros do aplicativo. A conversa livre mantém contexto em memória. Para recuperar um fato, o modelo escolhe um identificador entre os fatos declarados pelo usuário e o Slime apresenta o texto original. A pesquisa por palavras continua disponível quando o modelo falha. Em coleções grandes, ela também seleciona os candidatos antes da consulta.

Na avaliação com 30 fatos sintéticos, a busca por palavras acertou 4 e o Qwen acertou 29. O modelo identificou três perguntas sem resposta. A pergunta sobre o escritório em casa levou à escolha do escritório no centro. A verificação usou grupos de seis perguntas, com os mesmos 30 fatos em cada grupo. O resultado mede a seleção de memórias nessa amostra.

O seletor de prioridades agora recebe compromissos próximos e tarefas curtas de prioridade alta. O corpo confirma se a gravação do lembrete funcionou. O planejamento de várias etapas usa uma prévia aprovada pelo usuário e confere cada alteração em disco. O teste de falha parcial preservou o rascunho confirmado e interrompeu a sequência antes da ordenação. A avaliação do Instinto com o histórico pessoal continua em andamento.

## O que a revisão encontrou antes da implementação

| Capacidade | Estado no código | Oportunidade |
|---|---|---|
| Percepção | O corpo observa atividade, contexto e presença. O cérebro recebe eventos e uma lista de lembretes e tarefas. | Compartilhar o contexto mínimo necessário para responder a uma pergunta, como horário, duração e prioridade de uma tarefa. |
| Aprendizado | A mente ajusta hábitos e respostas. A rede do Instinto prevê ações e situações, mas ainda aguarda histórico suficiente para entrar em uso. | Separar no painel o que a rede previu, o que a mente decidiu e o que aconteceu. |
| Linguagem | O assistente reconhece comandos locais. A conversa livre depende do Claude. | Permitir perguntas naturais sobre os dados locais e manter o contexto entre mensagens. |
| Memória | A conversa recupera fatos por palavras. O comparador por significado existe, mas a conversa não o utiliza. | Buscar por significado após avaliação e identificar a origem de cada lembrança. |
| Iniciativa | A agenda, os projetos e a pesquisa têm rotinas próprias. O seletor geral de prioridades recebe candidatos nos testes, mas a inicialização do cérebro não os registra. | Fazer as rotinas disputarem a mesma oportunidade de falar, com prioridade para o pedido do usuário. |
| Execução | O portão de permissões, os pedidos de confirmação e o histórico de ações já existem. | Conferir o resultado antes de anunciar sucesso. O fluxo de lembrete por conversa hoje devolve “criado” ao modelo logo após enviar a intenção. |

## Ordem proposta

### 1. Conversa local com contexto

Começar pelas perguntas que o Slime já tem dados para responder. O usuário pode perguntar “O que tenho hoje?”, “Qual dessas tarefas cabe em meia hora?” e “E depois do almoço?”. Manter referências à conversa atual e pedir esclarecimento se houver duas interpretações plausíveis.

Usar os comandos existentes para operações explícitas. Para perguntas abertas, avaliar um modelo de linguagem local em processo separado, com carregamento sob demanda e limite de memória. Medir o equipamento antes de escolher um modelo. O uso de um serviço externo continua condicionado à autorização existente.

**Teste de aceitação.** Preparar 50 pedidos em português, incluindo paráfrases, perguntas encadeadas, informações ausentes e pedidos ambíguos. Exigir pelo menos 45 respostas ou encaminhamentos corretos. Repetir com a internet desligada. Medir latência, memória e impacto na animação.

### 2. Memória que aceita correções

Associar cada fato a origem, data e validade. Uma correção explícita substitui a informação anterior nas respostas futuras. Uma dedução fica identificada como hipótese. Ao perguntar “Como você sabe?”, o usuário recebe a fonte.

Avaliar a busca por significado com as 30 perguntas previstas no plano 8.0. Exigir pelo menos 24 acertos entre os três primeiros resultados e ganho de dez pontos percentuais sobre a busca por palavras. Aplicar o mesmo filtro de privacidade à recuperação e à lista de fatos usados na resposta.

### 3. Planejar, confirmar e verificar

Para “Organize minha tarde”, consultar compromissos e estimativas, identificar conflitos e apresentar uma proposta. Só executar as mudanças autorizadas. Cada etapa deve ter um resultado verificável, como o identificador do lembrete salvo. Se uma etapa falhar, informar o que ficou pendente e oferecer a reversão disponível.

**Teste de aceitação.** Simular duplicação, perda do canal, autorização revogada e falha de gravação. Exigir zero ações sem permissão e zero confirmações de sucesso sem resultado comprovado.

### 4. Iniciativa com critério

Registrar candidatos reais no seletor do cérebro. Priorizar uma solicitação direta, depois um prazo próximo, uma sugestão de rotina e uma descoberta. Aguardar uma pausa para sugestões espontâneas. Respeitar foco, silêncio, sono e preferências de observação.

**Teste de aceitação.** Colocar um prazo, uma sugestão e um pedido direto na mesma situação. Conferir a ordem, o descarte de propostas vencidas e a ausência de repetições. Registrar o motivo da escolha para o comando `por que`.

### 5. Aprender com resultados reais

Retomar o registro de 21 dias do Instinto e a medição contínua de 48 horas. Comparar previsões com a versão 7.0 e manter os critérios de aprovação e reversão. Medir separadamente a utilidade das sugestões, o número de interrupções rejeitadas e o tempo poupado em tarefas.

O painel `cérebro` deve mostrar o estado do treino, a última decisão, a fonte utilizada e o resultado. O núcleo visual pode acompanhar a consulta, a espera por confirmação e a conclusão de uma ação.

## Limites de operação

- A linguagem produz propostas estruturadas. O portão de permissões decide se a ação pode seguir.
- Texto de sites, arquivos e eventos é tratado como dado externo. Uma instrução encontrada nesses textos não autoriza ações.
- A conversa local permanece disponível sem acesso à internet. Downloads e serviços pagos exigem autorização própria.
- A meta de desempenho do corpo continua em 14,7% de um núcleo. Medir separadamente o consumo do modelo durante a conversa e após o descarregamento.

## Código revisado

- [Comandos e corpo](../slime.ps1) · [Comunicação com o cérebro](../slime-brain.ps1) · [Mente](../slime-mind.cs)
- [Inicialização](../cerebro/__main__.py) · [Ciclo de prioridades](../cerebro/nucleo.py) · [Teste do ciclo](../tests/cerebro/test_ciclo.py)
- [Conversa](../cerebro/conversa.py) · [Memória](../cerebro/fatos.py) · [Busca por significado](../cerebro/significado.py) · [Permissões](../cerebro/portao.py)
- [Planejamento 8.0](../PLANO_IMPLEMENTACAO_8.0.md) · [Medições](medidas.md)
