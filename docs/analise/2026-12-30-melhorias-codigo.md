# Melhorias a partir do que já existe no código

Data: 30/12/2026. Ramo `segundo-slime`, commit `c1722a6` mais as alterações locais da dor, que estavam em andamento durante a leitura. **As linhas podem mudar.**

Marcas: **[L]** só lido no código; **[M]** medido nesta máquina. Esforço: P (até meio dia), M (um a dois dias), G (mais). Nada foi alterado. O Slime e a suíte não foram executados, então nenhum ganho de comportamento foi testado.

O que os outros documentos desta pasta já levantaram não se repete aqui; quando um item encosta neles, isso está dito.

## Resumo

| # | Melhoria | Valor | Esforço |
|---|---|---|---|
| 1 | O modelo passa a receber todas as necessidades, não só fome e sono | alto | P |
| 2 | O que acontece com os objetos do quarto toca o corpo e vira lembrança | alto | P |
| 3 | O que ele descobre no computador vira lembrança | alto | P |
| 4 | Dois testes contra ligações quebradas: nomes de ação e código engolido por comentário | alto | P |
| 5 | Os movimentos inventados evoluem | alto | M |
| 6 | O lugar ensina: a sensação do chão chega à memória de lugares | alto | M |
| 7 | Uma necessidade forte faz pensar | alto | M |
| 8 | A conversa sabe por que ele fez o que fez | médio | P |
| 9 | Pesquisar o que o intriga, não a última colheita | médio | P |
| 10 | Apagar `proxima-versao/` | médio | P |
| 11 | Guardar o C# já compilado | médio | P |
| 12 | `cozinhar` nunca é oferecido ao modelo | baixo | P |
| 13 | Trocar escolhas fixas por escolhas da mente | médio | M |
| 14 | Gostos de nascença variam por vida | médio | M |
| 15 | Uma lista só de ações | médio | M |
| 16 | Leitura da tela e arquivos da casa mais leves | baixo | P/M |
| 17 | Limpar código sem uso e decidir sobre a linhagem | médio | P a G |

## Os itens

### 1. O modelo recebe todas as necessidades
- **Hoje [L]:** a mente tem sete impulsos. `Get-SlimeSelf` (`slime-context.ps1:592-606`) só conta fome, sono e, agora, dor. Cansaço, tédio, curiosidade, contato e receio só chegam ao Python como diferença depois de cada ação (`slime-home.ps1:52`). Ele aprende "fiquei menos entediado", mas ao decidir não sabe que está entediado.
- **Fazer:** em `Get-SlimeSelf`, acrescentar uma frase curta para cada impulso acima de um limite, descrevendo a sensação e nunca o que fazer. A casa (`slime-home.ps1:726`) e a conversa (`slime-brain.ps1:505`) usam a mesma função e ganham junto.
- **Ganho:** a lembrança do efeito passa a servir para escolher.
- **Risco:** frases demais num modelo pequeno. Limitar às duas necessidades mais fortes.

### 2. O quarto toca o corpo e vira lembrança
- **Hoje [L]:** em `slime-quarto.ps1:74-84`, "queima", "é gostoso" ou "é ruim" atualiza o conhecimento do objeto, dá XP e entra no relatório da casa. Não muda humor, impulso nem dor, e não cria episódio. Queimar-se não custa nada.
- **Fazer:** depois de `$room.Do`, aplicar um efeito pequeno por resultado e chamar `Add-SlimeEpisode` nas descobertas e nas surpresas. "Queima" pode usar a dor que está sendo ligada agora.
- **Ganho:** o gosto por brincar passa a depender do que ele encontrou, porque a régua da casa já mede humor e impulsos (`slime-home.ps1:56-58`).
- **Risco:** uma vida com objetos ruins pode largar o quarto. Manter o efeito pequeno. **Combinar com quem está mexendo na dor**, que hoje só aceita origens de batida.

### 3. A descoberta vira lembrança
- **Hoje [L]:** `Receive-SlimeFinding` (`slime-home.ps1:90-95`) mostra o texto no painel e guarda só o assunto para o relatório. O resumo fica no banco como `saiu:` (`cerebro/assuntos.py:224`) e só serve para listagem. Ele pesquisa e esquece.
- **Fazer:** um `Add-SlimeEpisode` com o assunto e um trecho curto.
- **Ganho:** ele pode comentar depois algo que leu. É conhecimento vivido, coerente com o princípio.
- **Risco:** o texto vem de fora. Limitar o tamanho e entregá-lo marcado como informação, como já se faz com a tela (`cerebro/espontaneo.py:96`), para nunca ser lido como ordem.

### 4. Dois testes contra ligações quebradas
- **Hoje [L]:** `tests/cerebro/test_ligacao.py` confere os tipos de mensagem, mas não os nomes das ações. Um nome errado entre Python e PowerShell some sem erro: `slime-context.ps1:659` descarta o que não conhece.
- **Código engolido por comentário, duas vezes no mesmo arquivo:**
  - `slime-mind.cs:611`: durante esta leitura, um comentário no meio da linha engolia os efeitos do carinho sobre contato, receio e lugar. Já foi corrigido nas alterações locais.
  - `slime-mind.cs:1658`: `now` e `actnow` continuam sem ser gravados. Já anotado como D11, de efeito pequeno.
- **Fazer:** (a) conferir que cada chave de `GESTOS`, `LUGARES`, `CASA` e `APARENCIA` existe no PowerShell; (b) falhar quando houver `;` seguido de código depois de `//` na mesma linha.
- **Ganho:** pega na hora uma falha silenciosa que já ocorreu duas vezes.
- **Risco:** falso alarme em comentário com trecho de código. Uma lista curta de exceções resolve.

### 5. Movimentos inventados que evoluem
- **Hoje [L]:**
  - `inventar` sorteia 3 de 6 gestos, sem olhar o que já deu certo (`cerebro/movimentos.py:49-55`).
  - Com os 12 espaços cheios, ele nunca mais inventa (`slime-acts.ps1:300`), embora `MovementSlot()` já saiba apontar o pior (`slime-mind.cs:371-378`).
  - O modelo não pode escolhê-los (`cerebro/espontaneo.py:54-71`), e eles não geram `efeito` para a memória (`slime-mind.ps1:288-295`).
- **Fazer:** mandar ao Python os dois movimentos mais bem avaliados e variar um deles na maioria das vezes, mantendo parte de sorteio puro. Com tudo cheio, trocar o pior. Depois, oferecê-los ao modelo com uma descrição neutra dos passos.
- **Ganho:** variação e seleção de verdade, com peças que já existem. Cada vida acaba com gestos próprios.
- **Risco:** o código evita de propósito substituir um movimento aprovado. Guardar a origem e reciclar **só os inventados por ele**, com um mínimo de tentativas antes.

### 6. O lugar ensina
- **Hoje [L]:** o chão age uma vez por minuto (`slime-context.ps1:618-626`), mas o efeito de andar é medido poucos segundos depois (`:523`). A sensação quase nunca é ligada ao lugar. A memória de lugares `L` só muda com carinho, toque e arremesso (`slime-mind.cs:611-619`), e é ela que decide para onde ele vai (`:809-816`).
- **Fazer:** quando o chão agir, chamar um método público que use `Mark` com valor pequeno, positivo ou negativo conforme o alívio sentido.
- **Ganho:** ele passa a preferir o canto que lhe faz bem, sem regra escrita. Combina com a dor por região.
- **Risco:** ficar preso num canto. `PickPlace` já tem curiosidade e penalidade por ficar; conferir numa simulação longa.

### 7. Uma necessidade forte faz pensar
- **Hoje [L]:** ele só consulta o modelo com um comentário pronto ou texto novo na tela (`slime-context.ps1:554-558`), e nunca com a pessoa parada há 5 minutos (`:536`). A falta de iniciativa por tédio já foi apontada; o que se propõe aqui é o gatilho.
- **Fazer:** quando um impulso cruzar um nível alto, contar como motivo, no máximo uma vez a cada 20 ou 30 minutos por impulso. Com a pessoa ausente, permitir ação sem fala.
- **Ganho:** a vontade nasce de dentro.
- **Risco:** mais uso do modelo, dividido entre os dois Slimes. Depende do item 1.

### 8. A conversa sabe o motivo
- **Hoje [L]:** a mente guarda o motivo da última escolha (`Why`, `slime-mind.cs:356`), mas `Send-SlimeTalk` (`slime-brain.ps1:491-514`) não o envia. A `vontade` do modelo vai só para o registro (`slime-context.ps1:653`).
- **Fazer:** incluir o motivo no contexto local e guardar a `vontade` junto da lembrança da ação.
- **Ganho:** "por que você fez isso?" recebe a causa real, não uma inventada.
- **Risco:** a `vontade` é uma explicação do modelo. Guardar como "eu quis", não como fato.

### 9. Pesquisar o que o intriga
- **Hoje [L]:** o tema enviado é sempre a última colheita (`slime-home.ps1:86`).
- **Fazer:** escolher entre o objeto que mais o surpreendeu, a comida recente e a colheita, com peso pela surpresa.
- **Risco:** privacidade. Usar **só nomes da própria casa**, nunca lembranças da pessoa ou da tela, e manter o filtro do Python.

### 10. Apagar `proxima-versao/`
- **Hoje [L]:** 64 arquivos versionados, cerca de 967 KB. Não achei referência em código, só em documentos. Onze são idênticos aos atuais e os demais parecem versões anteriores. O excesso já foi apontado; a comparação é nova.
- **Ganho:** buscas e revisões deixam de achar tudo em dobro.
- **Risco:** baixo, porque o histórico do git preserva. A decisão é do dono.

### 11. Guardar o C# compilado
- **Medido [M]:** compilar os 22 arquivos levou cerca de **400 ms** em três rodadas. Carregar a DLL pronta levou **32 e 34 ms**, e 235 ms na primeira vez.
- **Hoje:** `slime.ps1:4` compila a cada abertura, nos dois processos.
- **Fazer:** DLL com o hash das fontes no nome. Se não existir, compilar.
- **Ganho:** cerca de 0,35 s por processo na abertura. Não melhora o uso contínuo.
- **Risco:** os dois processos compilarem juntos. Gravar com nome temporário e renomear.

### 12. `cozinhar` nunca é oferecido
- **Hoje [L]:** `Update-SlimeHomeThought` chama `Get-SlimeHomeWeights` só com o estoque (`slime-home.ps1:724`). Sem os outros dados, o peso de cozinhar é zero e a atividade sai da lista.
- **Fazer:** passar os mesmos fatos usados pela escolha local.
- **Risco:** baixo. Cobrir com um teste em `Test-Context`.

### 13. Escolhas fixas que contrariam o princípio
Todas [L]:

| Onde | O que é fixo | Alternativa |
|---|---|---|
| `slime-workshop.cs:65` | o que plantar é um sorteio pesado só pelo que falta | pesar também pelo gosto aprendido |
| `slime-home.ps1:171-177` | come primeiro o prato ou o maior estoque | usar o gosto de comida da rotina |
| `slime-body.ps1:141-145` | sobe em janelas por sorteio de 4 a 12 minutos | virar uma ação da mente, com efeito medido |
| `slime-home.ps1:409-439` | sorri na janela e na planta, mesmo de mau humor | expressão pelo humor do momento |

- **Ganho:** menos encenação. A expressão é a mais barata; a escalada é a de maior valor.
- **Risco:** mais escolhas para aprender, com poucos exemplos por dia. Fazer uma de cada vez.

### 14. Gostos de nascença por vida
- **Hoje [L]:** comida, chão e objetos variam por vida. Já o alívio de cada ação (`G`) e a relação com o humor (`M`, em `slime-mind.cs:849` e `:948`) são iguais para todos.
- **Fazer:** multiplicar os valores iniciais por um fator pequeno tirado da semente, por exemplo de 0,7 a 1,3.
- **Ganho:** os dois Slimes divergem desde cedo.
- **Risco:** mexe no equilíbrio já calibrado. Aplicar só a vidas novas e passar pelas simulações de `Test-Lives`.

### 15. Uma lista só de ações
- **Hoje [L]:** os nomes se repetem em `$slimeSteps` e `$slimeDid` (`slime-context.ps1:106-109`), `$slimeGestureStates` e `$slimeGestureSeen` (`slime-pair.ps1:152-153`), nas listas do Python (`cerebro/espontaneo.py:10-27`) e na mente em C#.
- **Fazer:** um JSON único lido pelo PowerShell e pelo Python. O C# fica como está.
- **Risco:** em `slime-pair.ps1` a **ordem** é o que os dois processos trocam; não pode mudar entre versões abertas. O item 4 já cobre a maior parte do perigo; fazer este só se a lista continuar crescendo.

### 16. Desempenho: ganhos pequenos
- **Leitura da tela:** `slime-context.ps1:388` cria um ambiente novo a cada leitura. Num teste isolado, ambiente novo com as bibliotecas custou **32 ms** de CPU e reaproveitado, **5,5 ms** [M]. Com uma leitura a cada 4 ou 5 s, isso é menos de 1% de um núcleo. Cuidado: uma leitura presa bloquearia o ambiente compartilhado; nesse caso, descartar e criar outro.
- **Arquivos da casa:** `Publish-SlimeHomeGuest` (`slime-home.ps1:349-357`) grava a cada passo, de 4 a 10 vezes por segundo por processo [L]. Cada gravação custou **0,6 ms** [M]. O ganho é desgaste de disco, não velocidade. Gravar quando mudar e ao menos uma vez por segundo, pois o leitor aceita até 3 s; a posição do visitante continuaria mudando enquanto ele anda.
- **Humor por quadro:** `slime.ps1:1180` ajusta `$q.mood`, que a mente sobrescreve a cada segundo (`slime-mind.ps1:362`). Com a mente ligada, não tem efeito duradouro.

### 17. Código sem uso
- **Remoção simples [L]:** ramos vazios em `slime.ps1:1030` e `:1153`; `$cries` (`:1511`), sem leitura encontrada. `Reset-SlimeBrain` (`slime-brain.ps1:52`) só é usado em `Test-Brain`.
- **Marcas gravadas e nunca lidas:** `$view.found`, `$view.surprised`, `visit.tried` e `visit.discovered` em `slime-home.ps1:65-68`. Melhor **usar** `surprised` e `discovered` no item 2 do que apagar.
- **Apontar para a janela:** `Start-SlimePoint` só roda se houve fala entre `slime.ps1:968` e `:970`, e essa fala não existe mais. Ligar a um interesse real ou remover.
- **Linhagem:** não achei quem ainda inicie uma divisão; restam caminhos para arquivos antigos. Envolve `slime-lineage.cs`, `cerebro/linhagem.py`, os métodos `Twin*` do refúgio e da rotina, e testes. Opções: remover mantendo a migração, ou reaproveitar a mistura de genes para um futuro filhote dos dois.
- **Risco:** a busca foi por nome, então chamadas montadas em texto podem escapar. A linhagem toca arquivos salvos: exige decisão do dono e teste com um arquivo antigo.

## Testes que faltam

1. Nomes de ação e comentário que engole código (item 4).
2. Carinho reduz contato e receio. Um teste direto teria pego a falha de `slime-mind.cs:611`, já corrigida.
3. Ida e volta real: PowerShell pede, Python responde com modelo falso, PowerShell executa e devolve `efeito`.
4. Cada resultado do quarto muda o corpo e cria lembrança (item 2).
5. Descoberta vira lembrança e texto com cara de ordem continua só informação (item 3).
6. Todas as atividades possíveis em casa são oferecidas ao modelo (item 12).

## Ordem sugerida

1. Criar os testes do item 4 e corrigir `slime-mind.cs:1658`.
2. Itens 1, 2, 3 e 12: pequenos, e completam o ciclo sentir, agir e lembrar.
3. Itens 6 e 5, com simulação longa.
4. Item 7, depois de ver o efeito do item 1.
5. Limpeza (10 e 17) num commit separado.

## Limites

- As medições do item 11 e do item 16 são isoladas, fora do Slime em uso.
- Valor e esforço são estimativas de leitura.
- Dados da vida dos Slimes não foram abertos, então não sei com que frequência cada situação ocorre.
