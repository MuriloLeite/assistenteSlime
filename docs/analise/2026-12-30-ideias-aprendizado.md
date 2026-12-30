# Ideias: aprendizado, motivação, memória, sono e desenvolvimento

Data: 2026-12-30. Pesquisa na web mais leitura do código (commit `c1722a6` e as mudanças da dor ainda sem commit). Não rodei o Slime, não alterei código e não abri dados de uso. Corpo, expressão e vida social estão em `2026-12-30-ideias-corpo-social.md`.

**Marcas**

- **[P]** li a página ou o resumo oficial do artigo, por uma ferramenta que resume. Não é leitura integral.
- **[B]** vi só o que a busca devolveu.
- **[L]** li no código. As linhas podem mudar, porque a dor está sendo implementada agora.
- **[C]** simulei ou calculei com números meus, fora do Slime.
- Sem marca: conclusão ou proposta minha. Números de proposta são ponto de partida para calibrar.

**Esforço:** P (poucas linhas), M (vários arquivos), G (funcionalidade nova).

## Resumo

| # | Ideia | O que o dono veria | Valor | Esforço |
|---|---|---|---|---|
| 1 | Humor que vem da surpresa | dias bons e ruins com motivo real | alto | P |
| 2 | Cada corpo sente os gestos do seu jeito | dois indivíduos que divergem de verdade | alto | P |
| 3 | Aprender a usar o próprio corpo | erra o pulo no começo e fica preciso | alto | P/M |
| 4 | Sono que reativa o dia no corpo | espasmos e brilhos ligados ao que viveu | alto | M |
| 5 | Virar alguém pela repetição | manias próprias que ficam | médio | P |
| 6 | Esfriar com a experiência | novo experimenta muito; velho tem jeito firme | médio | P |
| 7 | Hesitar quando está dividido | para e olha antes de escolher | médio | P |
| 8 | Lembrança que se firma ou desbota | lembra do que volta à cabeça, esquece o resto | médio | P/M |
| 9 | Tédio que nasce do previsível | não se entedia pelo relógio | médio | M |
| 10 | Querer conseguir | insiste num pulo difícil até acertar | alto | M |
| 11 | "Fui eu ou foi o mundo?" | descobre em que coisas tem efeito | médio | M |
| 12 | Só fala com palavras que viveu | vocabulário próprio, que cresce | alto | M/G |
| 13 | O medo superado que pode voltar | receio diferente em casa e na tela | baixo | M |

**Por onde eu começaria:** 1 e 2, que são pequenas; depois 3 e 4, que se reforçam. A 10 depende da 3.

---

## 1. O que já existe ou já foi levantado

Não repito aqui: recompensa por alívio, curiosidade por progresso, habituação, antecipação, modelo de mundo, treino noturno da rede, genoma, dor e aversão, contagem de tentativas, junção de lembranças iguais no sono, metas inventadas pelo modelo e brotamento.

Quatro fatos do código explicam a ordem das ideias:

1. **O humor não sente os próprios atos.** `MoodDelta` só recebe a dor e os ajustes de `Mood` do corpo (carinho, risada, chão). Um ato que alivia mais que o esperado não muda o humor [L] (`slime-mind.cs:473`, `726-775`).
2. **O efeito dos gestos é igual para os dois.** `Begin` e `Practice` descontam a mesma tabela `G` das necessidades (`slime-mind.cs:141`, `969`). O quarto, o chão e a comida já variam por vida; os gestos, não [L].
3. **O pulo é perfeito desde o nascimento.** A velocidade é calculada pela distância exata (`slime.ps1:1660`, `slime-context.ps1:126-134`) [L].
4. **O sonho visível quase nunca aparece.** Só existe durante o treino da rede, que pede dez minutos de ausência, tomada e sete dias de registro (`slime-body.ps1:137`, `slime-night.cs:174`, `349`). No sono comum não há nada [L].

---

## 2. As ideias, em ordem de valor sobre esforço

### 1. Humor que vem da surpresa

**Fonte.** Humor como tendência recente dos resultados em relação ao esperado, e não dos resultados em si [P] ([Eldar e outros, 2016](https://pmc.ncbi.nlm.nih.gov/articles/PMC4703769)). Há um modelo posterior na mesma linha [B] ([Bennett, Davidson e Niv](https://pmc.ncbi.nlm.nih.gov/articles/PMC8917968)).

**O que o dono veria.** Ele fica animado quando as coisas saem melhor do que esperava e murcho numa sequência de frustrações. Quando a vida se torna previsível, o humor volta ao temperamento. Descobrir algo bom anima mais do que repetir o que já conhece.

**No código.** Em `FinishEffect`, antes de atualizar `e.Net`: `erro = LastReturn.Net − e.Net`; depois, `Mood += 0,05 × limitar(erro; −0,5; 0,5)`, só com `e.Measured ≥ 3`. Não precisa de campo novo no arquivo.

Numa simulação separada [C], 40 atos cujo efeito passou a ser 0,3 melhor que o habitual levaram o humor a +0,17 (cerca de 9 pontos na escala de 0 a 100). Com efeito estável, ele ficou perto de zero.

**Risco: baixo.** O artigo também propõe que o humor distorce o aprendizado. **Eu não faria essa parte:** ela realimenta o humor e pode prendê-lo num extremo. Conferir também que a dor não conte duas vezes, já que `Hurt` mexe no humor.

**Teste.** Efeito que melhora sobe o humor; efeito constante não; sequência ruim baixa e volta sozinha.

### 2. Cada corpo sente os gestos do seu jeito

**Fonte.** Quarenta camundongos geneticamente idênticos, no mesmo ambiente, ficaram cada vez mais diferentes com o tempo [P] ([Freund e outros, 2013](https://pubmed.ncbi.nlm.nih.gov/23661762/)). O estudo mostra que a experiência separa indivíduos; variar o efeito por corpo é proposta minha. É uma versão pequena do "gosto que evolui" já anotado em `docs/ideias-vida-artificial.md`.

**O que o dono veria.** Para um, dançar espanta o tédio; para o outro, quase nada, e ele descobre que prefere farejar. Hoje os dois tendem a aprender as mesmas lições.

**No código.** Um fator por ato e necessidade, de 0,3 a 1,7, sorteado da semente da vida, multiplicando `a.G[k]` nas linhas 141 e 969. O quarto já faz isso em `Reshuffle`. O fator nunca é informado ao Slime nem ao modelo.

**Risco: médio.** A vida atual teria de reaprender parte do que sabe. Aplicar só a vidas novas e ao segundo, ou aproximar o fator aos poucos em duas semanas. Limitar a soma por necessidade, para não nascer um corpo sem nada que alivie o tédio.

**Teste.** Em `tests/SlimeLives.cs`: duas sementes no mesmo ambiente devem ter preferências menos parecidas que hoje, sem aumento do desconforto médio.

### 3. Aprender a usar o próprio corpo

**Fonte.** Bebês de 12 a 19 meses deram em média 2.368 passos e caíram 17 vezes por hora de brincadeira, e a prática é variada e em surtos curtos [P] ([Adolph e outros, 2012](https://pmc.ncbi.nlm.nih.gov/articles/PMC3591461)). Em robôs, aprender tentando alcançar alvos funciona melhor que mexer ao acaso [B] ([Rolf e outros, 2010](https://www.ece.uvic.ca/~bctill/papers/ememcog/Rolf_etal_2010.pdf)).

**O que o dono veria.** Recém-nascido, ele passa do ponto ou cai curto e corrige com outro pulinho. Depois de dezenas de pulos, chega certo. É o aprendizado mais fácil de enxergar de toda a lista, sem texto nem número.

**No código.**
- O corpo tem um ganho real por vida, por exemplo 0,75 ou 1,25, que ele não conhece. Cansaço o altera um pouco.
- Ele guarda uma estimativa, que começa em 1 e é usada para calcular `hopVx`.
- Ao pousar, compara a distância obtida com a pretendida: `estimativa += 0,03 × (obtido − estimativa)`.
- Pontos de entrada: `slime.ps1:1660`, `Start-SlimeWalk` e o pouso (`slime.ps1:1680`). Uma chave nova e opcional em `vida.txt`.

Com ruído de 5%, o erro médio foi de 25% no primeiro pulo, 6,5% após 50 e 4% após 100 [C].

**Risco: médio.**
- `Land` limita o número de pulos por viagem (`slime-routine.cs:126`). Pulos imprecisos podem falhar e ensinar que explorar é ruim. Dar folga de dois ou três pulos enquanto aprende.
- Errar perto da borda de uma janela pode virar queda e dor. Isso é coerente, mas começar só no chão.
- Um Slime já vivido não pode ficar desajeitado de repente: começa com a estimativa certa. A infância só apareceria em vida nova.

**Teste.** Erro médio dos pulos 1 a 20 maior que o dos pulos 81 a 100; mudar o ganho no meio faz o erro subir e cair de novo.

### 4. Sono que reativa o dia no corpo

**Fontes.**
- Espasmos do sono ativo podem ajudar a organizar os circuitos do movimento; imitá-los em modelos de robô levou os circuitos básicos a se organizarem [P] ([Blumberg e outros, 2013](https://pmc.ncbi.nlm.nih.gov/articles/PMC3709969)). É hipótese apoiada, não fato fechado.
- Reativar em ordem de utilidade: o que mais mudaria escolhas futuras [P] ([Mattar e Daw, 2018](https://pmc.ncbi.nlm.nih.gov/articles/PMC6203620)).
- Em humanos, em **repouso acordado**, a reativação favoreceu o que estava mal aprendido [B] ([Schapiro e outros, 2018](https://pmc.ncbi.nlm.nih.gov/articles/PMC6156217)). No sono, favoreceu o que foi recompensado [B] ([estudo de 2021](https://pubmed.ncbi.nlm.nih.gov/34230462/)).

**O que o dono veria.** Dormindo, um lado do corpo treme, o núcleo acende e ele se estica de leve, em pedaços do que fez naquele dia. Um dia de muitos tombos dá um sono agitado; um dia calmo, um sono quieto. Nada é explicado.

**No código.**
- Guardar em memória até 64 episódios do dia: ato, contexto, efeito, erro da previsão e pulo pretendido e obtido.
- Prioridade: `|erro| / (tentativas + 1)`, com algum acaso.
- Em qualquer sono de verdade, reativar um episódio a cada 20 a 60 s. O corpo mostra um fragmento pelo canal `life.Dream`, que já existe (`slime-life.cs:220`).
- O que a reativação pode mudar: a estimativa do pulo (ideia 3), usando só amostras reais, e a firmeza da lembrança (ideia 8).
- **Não** somar o episódio de novo às médias de `effects`: isso contaria a mesma experiência duas vezes.

**Risco: médio.** Visual exagerado cansa; respeitar movimento reduzido. Na casa, a cena tem outro desenho e precisa do próprio fragmento. O treino da rede continua separado.

**Teste.** Com e sem reativação, na mesma semente: erro do pulo menor na manhã seguinte. Todo fragmento aponta para um episódio que existiu.

**Extensão, só depois:** sonhos levemente deformados, inspirados na ideia de que sonhar evita decorar demais o dia. É uma proposta teórica [P] ([Hoel](https://arxiv.org/abs/2007.09560v2)). Aqui, servir apenas à imagem, sem ensinar.

### 5. Virar alguém pela repetição

**Fontes.**
- Um modelo em que o hábito cresce pela frequência com que se faz algo, sem olhar o ganho [P] ([Miller, Shenhav e Ludvig](https://www.biorxiv.org/content/10.1101/067603v4.full)).
- Bebês passaram a preferir o que haviam escolhido, mesmo entre opções equivalentes [P] ([Silver e outros, 2020](https://www.psychologicalscience.org/journals/psychological-science/0956797620954491/)). O efeito sumiu quando outra pessoa escolheu por eles [B].

**O que o dono veria.** Manias: um canto preferido, um gesto antes de dormir, sem motivo útil. São dele, e diferentes nos dois.

**No código.** Hoje repetir só pesa contra (`Count`, linha 860) e o hábito exige ganho (`LearnHabit`). Acrescentar uma força lenta por ato: `H += 0,02 × (escolhido − H)`, somando no máximo 0,05 em `Rank`. Conta só a escolha própria. O que o dono pediu ou o modelo sugeriu não conta.

**Risco: médio.** Pode virar vício num gesto só. O teto baixo e o cansaço de repetir seguram; ato com aversão não ganha força.

**Teste.** Duas vidas com a mesma semente do corpo e acaso diferente devem ter favoritos diferentes e estáveis por uma semana. Nenhum ato passa de uma fração definida das escolhas.

### 6. Esfriar com a experiência

**Fontes.** O desenvolvimento humano se parece com uma busca que começa ampla e esfria, mas não só no acaso: mudam também a generalização e a exploração do incerto [P] ([Giron e outros, 2023](https://pmc.ncbi.nlm.nih.gov/articles/PMC10663152)). Em modelos, a plasticidade costuma durar enquanto dura a incerteza sobre o ambiente [B] ([revisão de Frankenhuis e Walasek](https://pmc.ncbi.nlm.nih.gov/articles/PMC6994616)).

**O que o dono veria.** No começo ele experimenta de tudo e muda fácil de opinião; com semanas, tem um jeito firme. Se a rotina da casa muda muito, volta a experimentar.

**No código.** A temperatura da escolha é fixa por genoma (`slime-mind.cs:936`), e a velocidade de aprender também (`Teach`) [L]. Multiplicar a temperatura por `1 + 1,5 × incerteza`, em que a incerteza vem do número de medições e do erro recente, e não da idade. Assim ela reabre quando o mundo muda.

**Risco: baixo a médio.** Mais acaso no começo pode parecer aleatório. Quando a rede guia a escolha, essa temperatura não é usada, então o efeito some nesse modo.

**Teste.** Variedade das escolhas cai ao longo dos dias; trocar os efeitos no meio a faz subir.

### 7. Hesitar quando está dividido

**Fontes.** Ratos param e olham para um lado e outro num ponto de escolha; nesse momento o hipocampo representa os caminhos possíveis, um por vez [P] ([Redish, 2016](https://pmc.ncbi.nlm.nih.gov/articles/PMC5029271)). Isso diminui com escolhas repetidas e volta, em parte da tarefa, depois de algo inesperado [P] ([Hasz e Redish, 2018](https://www.frontiersin.org/articles/10.3389/fnint.2018.00030/full)).

**O que o dono veria.** Antes de alguns atos, ele olha para um lado, para o outro, e só então vai. Diante do conhecido, vai direto.

**No código.** Em `Choose`, medir a distância entre as duas melhores opções. Se for menor que a temperatura e uma delas tiver poucas medições, expor `Torn = true`. O corpo já tem o gesto de hesitar (`$q.hesitateUntil`, `slime-mind.ps1:139`), usado hoje só para fala. Olhar para o lugar de cada opção, quando houver lugar.

**Risco: baixo.** Se acontecer sempre, vira tique: no máximo uma a cada poucos minutos. Precisa corresponder a uma dúvida real, nunca a um sorteio.

**Teste.** Frequência maior com opções empatadas e menor depois de 20 repetições.

### 8. Lembrança que se firma ou desbota

**Fontes.** Esquecimento por `e^(−t/S)`: cada vez que a lembrança é usada, `S` sobe 1 e o tempo zera. Os autores chamam o modelo de exploratório e muito simplificado [P] ([MemoryBank](https://ar5iv.labs.arxiv.org/html/2305.10250)). Num trabalho de 2026 com agentes, a consolidação que melhor funcionou foi a simples junção de repetidos [P] ([arXiv 2605.08538](https://arxiv.org/abs/2605.08538)), o que o Slime já faz.

**O que o dono veria.** Ele volta a assuntos que foram retomados e deixa de citar o que nunca mais apareceu. Um fato forte e antigo continua lá.

**No código.** Hoje `vivido` ordena por palavras em comum e força, e o corte acontece só ao passar de 400 (`cerebro/assuntos.py:136-148`). Acrescentar "último uso" e "firmeza" ao registro e ordenar por força × retenção. A leitura atual espera exatamente três valores por lembrança; precisa aceitar três ou cinco.

**Risco: baixo a médio.** Quem é lembrado fica mais lembrado, e as mesmas três voltam sempre. Reforçar no máximo uma vez por dia, com teto. Desbotar muda a ordem; não apaga antes do limite de 400.

**Teste.** Lembrança usada em três dias supera uma igual nunca usada; a forte e antiga sobrevive.

### 9. Tédio que nasce do previsível

**Fonte.** Num modelo que junta tédio e curiosidade, os agentes capazes de se entediar construíram modelos melhores do mundo do que outros agentes curiosos [B] ([Yu, Chang e Kanai, 2019](https://pmc.ncbi.nlm.nih.gov/articles/PMC6349823)).

**O que o dono veria.** Ele fica bastante tempo num objeto que ainda o surpreende e larga logo o que já entendeu. Uma tarde igual às outras o deixa inquieto; uma tarde nova, não.

**No código.** Hoje o tédio sobe pelo relógio, com constante de uns 50 s (`slime-mind.cs:468`). Sem atos que o aliviem, passa de 97% em três minutos [C]. Trocar a constante por uma que dependa da surpresa recente: 50 s com tudo previsível, até 300 s com surpresa. A surpresa é o mesmo erro da ideia 1.

**Risco: alto para o equilíbrio.** O tédio entra em pausas, cansaço, falas e na rede treinada. Fazer atrás de uma chave, como `UseHabits`, e comparar em `SlimeLives` antes de ligar. O ruído puro não pode contar como interessante: usar a queda do erro, não o erro.

**Teste.** Ambiente previsível, aprendível e aleatório: o tédio deve ser menor só no aprendível.

### 10. Querer conseguir

**Fonte.** Agentes que inventam e perseguem os próprios objetivos, escolhendo aqueles em que estão melhorando. A própria revisão avisa: o acaso pode fazer um objetivo impossível parecer "quase lá" [P] ([Colas e outros, 2022](https://ar5iv.labs.arxiv.org/html/2012.09830)).

**O que o dono veria.** Ele cisma com um pulo, por exemplo alcançar a borda de uma janela. Erra, volta, tenta de novo e, quando domina, perde o interesse e procura outro.

**No código.** Depois da ideia 3. O objetivo é do corpo, não um texto do modelo: "pousar em X a partir de Y", com sucesso medido pela aterrissagem. Guardar 12 objetivos com acertos recentes e antigos; atração = `(1 − taxa de acerto) × melhora`. Sem melhora em 15 tentativas, larga por uma semana. O quarto já usa um cálculo parecido para objetos (`slime-quarto.cs`).

**Risco: médio.** Insistência perto do cursor ou de janela em uso atrapalha: só com o dono parado e no máximo alguns minutos. Quedas podem doer, e a aversão deve poder vencer a vontade.

**Teste.** Entre um alvo fácil, um difícil possível e um impossível, a maior parte das tentativas vai para o segundo.

### 11. "Fui eu ou foi o mundo?"

**Fonte.** Um bebê simulado só separou o próprio efeito de um empurrão externo quando comparou o que acontece **com** e **sem** a sua ação. Medir só o movimento falhou com ruído. É simulação, sem teste estatístico formal [P] ([arXiv 2507.15106](https://arxiv.org/html/2507.15106v1)).

**O que o dono veria.** Ele repete o que faz o outro responder ou a pessoa se aproximar, e para quando percebe que aquilo aconteceria de qualquer jeito.

**No código.** Para poucos acontecimentos já percebidos (o outro sinalizou, a pessoa tocou, o outro chegou perto), contar duas frequências: em até 30 s depois de cada ato e em janelas de 30 s sem ato. A diferença, com um mínimo de tentativas, é a influência que ele sente ter. Complementa o campo `respostas` de `assuntos.py`, que hoje conta sem comparar com o acaso.

Isso é a mesma conta da ideia 6 do documento de corpo e convivência (sinais medidos contra o acaso). **Fazer uma vez só**, num lugar comum.

**Risco: médio.** Pode aprender a chamar a atenção sem parar. Os limites atuais de fala e gesto continuam valendo.

**Teste.** Resposta sorteada dá influência perto de zero; resposta ligada ao ato, clara em 20 tentativas.

### 12. Só fala com palavras que viveu

**Fonte.** No registro denso de uma única criança, as palavras usadas em lugares, horas e contextos bem marcados foram aprendidas mais cedo; isso previu melhor que a frequência [P] ([Roy e outros, 2015](https://pmc.ncbi.nlm.nih.gov/articles/PMC4611597)). É uma criança só.

**O que o dono veria.** Um Slime que fala pouco e simples e começa a usar palavras da casa, inclusive as suas. Os dois falam diferente porque ouviram coisas diferentes. Ataca o maior furo da regra "sem conhecimento prévio": o modelo já nasce sabendo tudo.

**No código.** Uma lista de palavras com lugar e hora em que foram ouvidas, alimentada em `Assuntos.viver`. Depois de gerar a frase, conferir as palavras; se houver muitas desconhecidas, pedir outra uma vez e, se falhar, calar. Isso não depende de recurso especial do Ollama. Não confirmei se ele aceita restringir o vocabulário durante a geração.

**Risco: alto.** O modelo de 4B já erra português, e a restrição pode calá-lo ou piorar a frase. Precisa de uma lista inicial mínima de palavras de ligação, o que é uma concessão. As palavras aprendidas são dado pessoal: só locais, apagadas por `memorias limpar`. Começar só pelas falas espontâneas, medindo sem bloquear.

**Teste.** Por uma semana, registrar apenas a **proporção** de palavras não vividas, sem texto. Decidir depois.

### 13. O medo superado que pode voltar

**Fonte.** Extinguir um medo parece criar uma lembrança segura ao lado da antiga, e não apagá-la; por isso ele pode voltar. Reduzir aos poucos favorece mudar a lembrança original. O modelo tem várias suposições ajustadas à mão e variou muito entre indivíduos [P] ([estudo sobre extinção](https://ar5iv.labs.arxiv.org/html/2205.04670)).

**O que o dono veria.** Perdeu o receio de um lugar na tela, mas não em casa; ou, após um susto grande, um receio antigo reaparece mais fraco.

**No código.** `SlimePain` guarda uma aversão por ato. Guardar duas: em casa e na tela. A segurança aprendida reduz só a do lugar, e uma dor forte devolve parte da antiga.

**Risco: médio.** Pode contrariar a promessa de que tudo pode ser desaprendido. **Esperar a dor estar em uso** e só fazer se ele parecer esquecer rápido demais.

---

## 3. Ordem sugerida

| Passo | Conteúdo | Depende de |
|---|---|---|
| 1 | Humor pela surpresa (1) | dor assentada, para não contar em dobro |
| 2 | Corpo próprio (2) | decisão do dono sobre a vida atual |
| 3 | Pulo aprendido (3) | – |
| 4 | Sono no corpo (4) e lembrança que se firma (8) | 3 para o efeito medido |
| 5 | Hesitar (7), manias (5), esfriar (6), um de cada vez | 1 |
| 6 | Querer conseguir (10) | 3 |
| 7 | Tédio pelo previsível (9), só depois de simular | 1 |

Não ligar duas ideias na mesma semana. Todas mexem na escolha dos atos, e juntas não dá para saber qual mudou o quê.

## 4. O que eu não faria

- **Tocar som enquanto ele dorme para reforçar lembranças.** O efeito em humanos é de pequeno a moderado [B] ([Hu e outros, 2020](https://pmc.ncbi.nlm.nih.gov/articles/PMC7144680)), e vira ferramenta para o dono, não vida dele.
- **Treinar o modelo de linguagem à noite.** Há propostas em 2026 [B] ([Language Models Need Sleep](https://arxiv.org/abs/2606.03979)), mas pede máquina que não está garantida e pode estragar o que ele já faz.
- **Pedir ao modelo que escreva conclusões durante o sono.** Ele inventaria lembranças.
- **Relógio do corpo puxado pela rotina.** Boa ideia, já está no documento de corpo e convivência (item 11).
- **Forçar o gosto por trabalhar pela comida.** Muitos animais fazem isso, mas a fome reduz o efeito e gatos preferiram a comida fácil [B] ([revisão](https://pubmed.ncbi.nlm.nih.gov/9236014), [gatos](https://link.springer.com/article/10.1007%2Fs10071-021-01530-3)). Melhor observar se surge sozinho na horta.

## 5. Decisões do dono

1. **Ideia 2:** a vida atual muda aos poucos ou só vidas novas? Recomendo só vidas novas, para não estragar o que ela aprendeu.
2. **Ideia 3:** aceita um Slime desajeitado no começo de uma vida nova? Recomendo que sim.
3. **Ideia 12:** aceita que ele fale menos para falar do que viveu? Recomendo medir antes de decidir.

## 6. Limites desta pesquisa

- Vários artigos completos não abriram (PMC, Nature, Springer e eLife bloquearam a leitura automática). Para eles usei o resumo oficial ou o trecho da busca, como marcado.
- Freund, Silver, Adolph e Roy tratam de animais e bebês. Levar isso a uma criatura simulada é analogia.
- As simulações [C] são curtas, com números meus, e não usam o código do Slime.
- Consumo de processador e memória não foi medido. As ideias 1 a 3 e 5 a 7 são poucas contas por ato; a 12 pode exigir uma segunda geração do modelo por fala.
