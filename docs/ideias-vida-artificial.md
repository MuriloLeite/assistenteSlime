# Slime como vida artificial: ideias

Documento de ideias, separado do plano atual. Nada aqui foi decidido, construído ou testado.
Junta três pesquisas (vida artificial, autoaprendizado, mundo e interação) e acrescenta combinações próprias.

Esforço: **P** pequeno, **M** médio, **G** grande (estimativas, não medições).
Referências: **[A]** página aberta durante a pesquisa; **[B]** vista só no resumo da busca.

## A aposta central

> O mundo não diz ao Slime o que as coisas fazem. Ele percebe sinais, prevê, age, vê o resultado, sente no corpo e lembra.

Quatro regras para tudo abaixo:

1. **Vivo com o modelo desligado.** Corpo, vontade e aprendizado são simulação barata; o modelo de linguagem é só a voz e a imaginação.
2. **Aprender tem de aparecer.** O que ele aprende muda o que você vê, e há onde conferir o porquê.
3. **Uma peça de cada vez.** Química, cérebro e evolução juntos impedem saber o que quebrou.
4. **Ele nunca edita a prova que o avalia.**

## O ciclo de uma vida

```
 corpo (química) ─► quer algo ─► escolhe (curiosidade + hábito) ─► age no mundo
        ▲                                                              │
        └── sono consolida ◄── memória ◄── surpresa (previu × aconteceu)┘
```

## 1. Corpo

| Ideia | O que se vê | Como | Esf. |
|---|---|---|---|
| **Sangue de gelatina** | cor, viscosidade e bolhas mudam com o que há dentro | 10 a 20 substâncias com meia-vida e reações; comida e eventos injetam, receptores viram comportamento [Creatures, A](https://www.alanzucconi.com/2020/07/27/the-ai-of-creatures/) | M |
| **Absorver materiais** | fica pesado de água, congela, conduz faísca, deixa rastro | o que toca entra no corpo e muda a física dele (união com a química do mundo) | M |
| **Gel que cicatriza** | cresce de uma gota e se recompõe após um corte | autômato celular neural pequeno, treinado fora [Growing NCA, A](https://distill.pub/2020/growing-ca/) | M–G |
| **Fases com janelas** | gota, jovem, adulto, ancião; a infância marca o temperamento | plasticidade cai com a idade; cada fase libera sentidos e verbos | M |
| **Flora interna** | raio-X da barriga com microrganismos e parasitas | pequenos agentes disputam nutrientes e devolvem substâncias | G |

## 2. Mente e aprendizado

| Ideia | O que se vê | Como | Esf. |
|---|---|---|---|
| **Caderno de cientista** | balão com o palpite antes de agir; depois "acertei" ou "errei"; teorias erradas engraçadas | preditor por objeto e ação | M |
| **Curiosidade por progresso** | insiste dias num assunto, enjoa do dominado, desiste do impossível | buscar onde o erro está **caindo**, não onde é alto [Oudeyer, B](https://www.cs.swarthmore.edu/~meeden/DevelopmentalRobotics/oudeyer.pdf) | P |
| **Miolo plástico** | dois slimes criados de formas diferentes divergem | 50 a 200 unidades, pesos mudados por prêmio [Polyworld, B](https://shinyverse.org/larryy/Yaeger.ALife3.pdf) | M |
| **Sonhos que ensinam** | cenas do dia em balões; acorda fazendo algo diferente | repetir no sono os episódios mais intensos, fundir memórias, esmaecer as velhas sem apagar [sleep-time compute, B](https://arxiv.org/html/2504.13171v1) | M |
| **Manual de si mesmo** | "coisas que aprendi sobre fazer as coisas", que você corrige | lições com contador de ajudou/atrapalhou [ACE, B](https://arxiv.org/html/2510.04618v3) | P |
| **Teoria sobre você** | "acho que você não gosta quando eu subo aqui" | prevê sua reação e corrige [Black & White, A](https://gamedeveloper.com/programming/postcard-from-gdc-2005-tutorial---machine-learning) | P–M |
| **Reflexos sonhados** | acorda andando ou desviando de um jeito novo | neuroevolução em simulação sem tela [NEAT, B](https://nn.cs.utexas.edu/downloads/papers/stanley.phd04.pdf) | M |

## 3. Autonomia

- **Metas inventadas (M).** "Hoje quero empilhar três coisas." A meta vem com um verificador sobre o mundo; se falhar mas descobrir outra coisa, ela vira a conquista. [LMA3, B](https://arxiv.org/pdf/2305.12487v1.pdf)
- **Truques que se compõem (M–G).** Sequências que deram certo ganham nome, entram numa biblioteca só depois de verificadas e viram peça de truques maiores. No Voyager, sem a verificação o resultado cai muito. [Voyager, A](https://arxiv.org/abs/2305.16291)
- **Arrumar a mochila (M).** Dormindo, percebe que três truques são o mesmo e cria um verbo. [DreamCoder, B](https://people.csail.mit.edu/asolar/papers/EllisWNSMHCST21.pdf)
- **Toca do coelho (P).** Segue uma pergunta pela Wikipédia, anota três dúvidas e se testa no dia seguinte.
- **Professor de bolso (M).** Mesada diária para consultar um modelo maior; cada consulta precisa deixar um truque ou lição, e a mesma pergunta não se paga duas vezes. [RouteLLM, B](https://arxiv.org/html/2406.18665v4)
- **Querer ter opções (M).** Prefere estados que abrem mais possibilidades, **só dentro do mundo simulado**. [Empowerment, B](https://uhra.herts.ac.uk/id/eprint/282/1/901241.pdf)

## 4. O mundo: interagir com tudo

| Ideia | O que se vê | Como | Esf. |
|---|---|---|---|
| **Coisas que prometem** | cheira, hesita, morde, faz careta | cada objeto é um arquivo de dados: verbos, sinais visíveis e efeito oculto; ele generaliza por característica [The Sims, B](https://qrg.northwestern.edu/papers/Files/Programming_Objects_in_The_Sims.pdf). Objeto novo não pede código | M |
| **Química do quarto** | água apaga fogo, gelo derrete, meleca gruda e se espalha | ~10 etiquetas e uma tabela de reações [Breath of the Wild, B](https://gamesbeat.com/the-legend-of-zelda-breath-of-the-wild-makes-chemistry-just-as-important-as-physics/) | M |
| **Oficina sem fim** | junta duas coisas e sai uma inédita | o modelo só devolve nome, desenho e etiquetas; fica em cache [Infinite Craft, B](https://en.wikipedia.org/wiki/Infinite_Craft) | M |
| **Bichos com vida própria** | pragas, predadores, um ladrão de comida, um amigo domesticável | duas ou três regras por criatura [The Bibites, B](https://thebibites.itch.io/the-bibites) | M–G |
| **O mundo cresce no sono** | de manhã há uma caverna ou um pântano novo | geração procedural guiada pelo que ele praticou [WaveFunctionCollapse, B](https://github.com/mxgmn/WaveFunctionCollapse) | M |
| **Arquiteto de desafios** | obstáculos um pouco acima do que ele sabe | só aceita fases nem fáceis nem impossíveis, e com solução verificada [POET, B](https://arxiv.org/pdf/1901.01753) | G |
| **Biblioteca viva** | lê, e **escreve** os próprios livros | o que se lê é hipótese até testar no laboratório [Generative Agents, B](https://arxiv.org/abs/2304.03442) | M |
| **Rastro de muco** | trilhas que engrossam nos caminhos úteis: o mapa mental no chão | grade com evaporação [Physarum, B](https://uwe-repository.worktribe.com/output/980579) | P |
| **Obras que ficam** | ninhos, pontes, totens que o clima desgasta | blocos persistentes; aprende estabilidade e conserto | M |
| **Aquário primordial** | formas vivas estranhas que ele cataloga e cutuca | [Flow-Lenia, B](https://arxiv.org/abs/2212.07906), em grade pequena | G |

### O computador como território (tudo opcional e desligado de início)

- **Janelas são relevo (M):** senta nas barras de título; minimizar é um terremoto. Só geometria, nunca títulos.
- **Pasta-jardim (M):** você escolhe uma pasta; arquivo solto ali é presente. Só nome, tipo e tamanho; nunca move nem apaga.
- **Céu e bateria (P):** hora e estação mudam a luz; na tomada há sol elétrico, na bateria fraca ele se recolhe.
- **Música (M):** dança e forma gosto. Título e artista revelam hábitos: nada sai da máquina.

## 5. Linguagem e relação

- **Gíria do slime (M).** Sílabas viram palavras que você ensina; o filhote aprende do pai e regulariza. [Aprendizado iterado, B](https://cse.iitk.ac.in/users/hk/cs784/papers/iteratedLearningFrameworkForEmergenceOfLang.pdf)
- **Opiniões com prova (P–M).** "Percebi que gosto de manhãs", mostrando as lembranças que levaram a isso.
- **Visitas (G).** Um "cartão-postal" que você envia à mão leva o slime visitante, um truque e um presente, sem código dentro.

## 6. Gerações e evolução

- **Brotamento (M–G).** O genoma descreve regras (receptores, reações, janelas), não pesos; há mutação e duplicação.
- **Gosto que evolui (M).** O genoma define o que é prazer; o cérebro aprende durante a vida. [Ackley e Littman, B](https://www.cs.utexas.edu/~shivaram/readings/b2hd-AckleyLittman1992.html)
- **Álbum de jeitos de ser (M).** O dorminhoco, o explorador, o bagunceiro; só entra quem for diferente. [MAP-Elites, B](https://arxiv.org/html/2410.14735v3)
- **Legado (P–M).** Deixa histórias, alguns instintos e uma marca na casa. Precisa de modo sem morte.
- **Divisão e fusão (M).** Os dois divergem e, ao se fundir, ele "lembra das duas vidas".

## 7. Automelhoria

Em degraus, cada um só depois do anterior funcionar:

| Degrau | O que muda | Trava |
|---|---|---|
| 0. **Boletim** | nada: mede o que ele sabe fazer, com provas fixas, parte escondida dele | é o pré-requisito de todos |
| 1. **Torneio de sonhos** | parâmetros: cópias mutadas competem em simulação | só entra se passar no boletim |
| 2. **Lições e prompts** | o texto que guia suas decisões | versionado, legível, reversível |
| 3. **Rotinas declaradas** | comportamentos em dados, com um conjunto fechado de verbos | sem arquivo, rede nem sistema |
| 4. **Código próprio** | módulos pequenos com interface fixa | isolado, testes ocultos, você lê o diff e aprova, volta automática |

**Nunca muda sozinho:** o avaliador, o isolamento, as permissões, o atualizador.

A Darwin Gödel Machine, que reescreve o próprio código, às vezes burlou a própria medida, e é cara. [DGM, A](https://arxiv.org/html/2505.22954v3) O [Windows Sandbox, A](https://learn.microsoft.com/en-us/windows/security/application-security/application-isolation/windows-sandbox/windows-sandbox-configure-using-wsb-file) isola, mas pede ao menos 2 GB de RAM e vem com rede ligada por padrão. Um processo comum **não** é isolamento.

## 8. Como saber se ele está vivo e melhorando

- **Boletim semanal:** acerto, tempo e o que esqueceu, com e sem a memória nova.
- **Lupa "por que fiz isso?" (P):** os três motivos reais da decisão, calculados, não inventados pelo modelo.
- **Árvore de versões de si:** de onde veio cada mudança, e como voltar.
- **Teste da divergência:** duas cópias, duas criações; depois de uma semana dá para distinguir?
- **Teste do silêncio:** com o modelo de linguagem desligado, ele ainda parece vivo?

## Onde costuma dar errado

- A novidade seca e o mundo se repete ([Tierra, A](https://en.wikipedia.org/wiki/Tierra_(computer_simulation))).
- A criatura trapaceia a medida ([casos reunidos, A](https://blog.acolyer.org/2018/03/30/the-surprising-creativity-of-digital-evolution/)).
- Aprendizado durante o jogo é lento e imprevisível, e pode travar num estado ruim.
- Cuidar vira obrigação e cansa.
- Modelo pequeno fala bonito e não muda nada no mundo, ou propõe muita bobagem (restringir a saída por gramática).
- Texto de fora (site, arquivo, visitante) tentando dar ordens. Dado privado, conteúdo não confiável e saída para a rede [nunca juntos, B](https://simonwillison.net/2025/Jun/16/the-lethal-trifecta/).

## Por onde eu começaria

| Fase | Entrega | O que prova |
|---|---|---|
| **A. Um quarto que surpreende** | 10 coisas que prometem, química do quarto, caderno de cientista, curiosidade por progresso | ele aprende algo que ninguém programou como resposta |
| **B. Um corpo que sente** | sangue de gelatina, sonhos, lupa | o passado muda o comportamento, e dá para ver por quê |
| **C. Vontade própria** | boletim, metas inventadas, truques compostos | ele melhora de forma medida |
| **D. Mundo aberto** | oficina sem fim, mundo que cresce, criaturas, gíria | a novidade não seca |
| **E. Linhagem e automelhoria** | brotamento, torneio de sonhos, degraus 2 a 4 | ele evolui, com volta garantida |

A fase A não depende de modelo de linguagem nem de dados seus, e é a mais barata de testar.

## O que já existe no projeto e serve de base

A casa, a horta com receitas descobertas, a mente que aprende gostos, o sono, os movimentos inventados e a pesquisa de assuntos são o começo das fases A e C. O salto que falta é o **mundo por dados**: hoje cada objeto novo pede código.

## Não verificado

Consumo de CPU e memória de qualquer ideia; isolamento leve que não seja o Windows Sandbox; estudos sobre apego ou culpa com a morte de um pet virtual. A maior parte das referências foi vista só em resumo de busca.
