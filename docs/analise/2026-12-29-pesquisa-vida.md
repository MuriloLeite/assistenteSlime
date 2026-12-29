# Pesquisa: como aproximar um agente artificial de um ser vivo que aprende e evolui

Data: 2026-12-29. Pesquisa na web; o código do aplicativo **não** foi examinado, então parte do que está sugerido pode já existir.

## Como ler as marcações

- **[P]** li a página (por uma ferramenta que resume o texto para mim; não é leitura integral do artigo).
- **[R]** vi apenas trechos ou o resumo devolvido pela busca. Confira a fonte antes de depender do detalhe.
- **Inferência:** conclusão minha sobre como aplicar. Não está na fonte.

Não consegui abrir: o texto integral de Keramati & Gutkin (eLife e PMC), o resumo da revisão de replay no PubMed e o PDF técnico de Creatures (baixado pela ferramenta, mas sem leitor de PDF aqui).

---

## 1. Achados

### 1.1 Vida artificial

**Creatures (Grand, Cliff, Malhotra, 1997)**
- [R] Cada criatura tem uma rede neural para escolher comportamento e uma "bioquímica" artificial (metabolismo e sistema hormonal) que interage com a rede; as duas são codificadas num genoma de tamanho variável, o que permite evolução. [Relatório técnico de Sussex](https://www.sussex.ac.uk/informatics/cogslib/reports/csrp/csrp434.pdf)
- [P] A página enciclopédica confirma redes neurais que aprendem o que fazer, genomas distintos por ovo e que o jogador pode ensinar ou deixar aprender sozinho. Ela não explica por que os jogadores sentiam as criaturas como vivas. [Wikipedia](https://en.wikipedia.org/wiki/Creatures_(1996_video_game))
- **Inferência:** a lição útil é ter um estado interno difuso, que muda o *modo* de fazer tudo, e não só um número que dispara uma ação.

**Tierra (Ray)**
- [R] Programas que se replicam geraram parasitas, depois hospedeiros imunes, parasitas que contornavam a imunidade e hiperparasitas. [Ray, trabalho posterior sobre o sistema](https://faculty.cc.gatech.edu/~turk/bio_sim/articles/tierra_thomas_ray.pdf)

**Avida (Lenski et al., 2003)**
- [R] Funções complexas evoluíram apoiadas em funções mais simples que também eram recompensadas; nenhum intermediário específico era indispensável, e algumas mutações prejudiciais serviram de degrau. [Nature](https://www.nature.com/articles/nature01568)

**Lenia (Chan)**
- [R] Autômato celular contínuo (espaço, tempo e estados) no qual surgem centenas de "espécies" de padrões que se movem como organismos. [arXiv 1812.05433](https://arxiv.org/pdf/1812.05433)
- **Inferência:** Tierra, Avida e Lenia dependem de população grande e muitíssimas gerações. Com duas criaturas não dá para esperar o mesmo. De Lenia, o que se aproveita é estético: forma e movimento saídos de regras contínuas, sem animações trocadas por corte.

**Animats e cognição incorporada**
- [R] "Animats" são robôs ou criaturas simuladas usados para estudar comportamento adaptativo. Há a crítica de que simplificar demais o ciclo sensório-motor tira o essencial. [Sussex CSRP588](https://www.sussex.ac.uk/informatics/cogslib/reports/csrp/csrp588.pdf)
- [R] Computação morfológica: o próprio corpo resolve parte do problema (há robôs "sem cérebro" que andam só pelas propriedades físicas). [arXiv 1402.6663](https://web3.arxiv.org/pdf/1402.6663)
- [R] Na linha enativista (Di Paolo), o valor das coisas para o organismo vem de ajudarem ou ameaçarem a própria continuidade, numa condição precária. [Trabalho sobre IA enativa](https://eprints-gro.gold.ac.uk/21746/1/EmpowermentEnactiveAI_Submission2.pdf)
- **Inferência:** colisão, peso, deformação e cansaço físico são parte da cognição aqui. O que a criatura não consegue fazer com o corpo também ensina.

### 1.2 Homeostase e motivação

- [P] Aprendizado por reforço homeostático: o impulso é a distância entre o estado interno e o ponto de equilíbrio; a recompensa é a **redução** dessa distância. O agente do estudo só percebe os desvios e precisa aprender como o próprio corpo responde. Comer *antes* de faltar (antecipação) exige um modelo preditivo do ambiente. [Laurençon et al., 2021](https://ar5iv.labs.arxiv.org/html/2109.06580), sobre a teoria de [Keramati & Gutkin](https://elifesciences.org/articles/04811)
- [P] No mesmo estudo, o valor de um recurso depende da dose e do grau de privação, e a falta numa necessidade pode suprimir a resposta a outra. Comportamentos sociais ficam como trabalho futuro. [mesma fonte](https://ar5iv.labs.arxiv.org/html/2109.06580)
- [R] Revisão de 2025 do mesmo arcabouço, incluindo versões com aprendizado profundo e comportamento hierárquico. [Yoshida, Sprekeler, Gutkin](https://arxiv.org/pdf/2507.04998)

### 1.3 Curiosidade

- [R] Curiosidade por **progresso de aprendizado**: o robô prefere situações em que seu erro de previsão está caindo, nem previsíveis demais nem imprevisíveis demais. Surgiram etapas sem programação explícita: primeiro explorar objetos, depois interagir por voz. O progresso precisa ser comparado entre situações parecidas, senão alternar entre fácil e difícil parece progresso. [Oudeyer, Kaplan, Hafner, 2007](https://www.cs.swarthmore.edu/~meeden/DevelopmentalRobotics/oudeyer.pdf)
- [R] Premiar erro de previsão puro prende o agente em ruído que não se aprende (o problema da "TV com chuvisco"); premiar a queda do erro evita isso. [Hou et al.](https://arxiv.org/html/2509.25438v2)
- [P] A curiosidade ajuda a descobrir coisas quando a recompensa é rara ou enganosa e pode organizar uma sequência de desenvolvimento (hipótese do autor; li só o resumo). [Oudeyer, 2018](https://arxiv.org/abs/1802.10546)
- [R] Filtro de novidade por **habituação**: a resposta enfraquece com a repetição, volta quando o estímulo muda e se recupera com o esquecimento. [Marsland et al.](https://arxiv.org/pdf/cs/0006007)

### 1.4 Modelo de linguagem como tomador de decisão

- [P] Em tarefas simples de várias opções, GPT-3.5, GPT-4 e Llama 2 **não exploraram de forma confiável**: travavam numa opção ou escolhiam tudo por igual. Só uma configuração funcionou (GPT-4, com histórico resumido por opção calculado fora do modelo, entre outros ajustes). [Krishnamurthy et al., 2024](https://ar5iv.labs.arxiv.org/html/2403.15371)
- **Inferência:** com um modelo local pequeno o problema deve ser igual ou pior (não foi testado nesse estudo). Contar tentativas, médias de efeito e decidir quando explorar deve ficar no código.

### 1.5 Memória, consolidação e sonho

- [P] Agentes generativos: as memórias são recuperadas por recência + importância + relevância; quando a importância acumulada passa de um limiar, o agente gera reflexões que citam as memórias de origem. Observação, planejamento e reflexão contribuíram para a credibilidade. Falhas vistas: esquecer na recuperação, inventar detalhes e falar de modo formal e cooperativo demais. [Park et al., 2023](https://ar5iv.labs.arxiv.org/html/2304.03442)
- [P] Replay (reativar experiências) ajuda a consolidar, generalizar e evitar que o aprendizado novo apague o antigo; priorizar o que surpreendeu torna-o mais eficiente. No cérebro há replay de trajetos nunca percorridos. [Roscow et al., 2021](https://ar5iv.labs.arxiv.org/html/2109.10034)
- [R] Há trabalhos recentes de consolidação "durante o sono" para agentes de linguagem; vi só os títulos. [Auto-Dreamer](https://arxiv.org/pdf/2605.20616)

### 1.6 Desenvolvimento (ontogenia)

- [R] Restrições de maturação (liberar graus de liberdade aos poucos) combinadas com motivação intrínseca simplificam o problema de aprender. Não encontrei medida de que acelerem o aprendizado. [Baranes & Oudeyer](https://www.pyoudeyer.com/BaranesOudeyerEpirob09.pdf)

### 1.7 Evolução e herança

- [R] Efeito Baldwin: aprender durante a vida pode guiar a evolução mesmo sem herdar o que foi aprendido. [Hinton & Nowlan, 1987](https://www.cs.toronto.edu/~hinton/absps/evolution.htm)
- [R] O efeito depende de o aprendizado ter custo e da relação entre genótipo e fenótipo; o desenvolvimento pode enfraquecê-lo. [Downing](https://folk.idi.ntnu.no/keithd/publications/downloads/baldwin2004.pdf)
- **Inferência:** se houver descendentes, herdar temperamento (ritmo dos impulsos, velocidade de aprender, sensibilidades) e nunca conhecimento. Isso mantém a regra de que só se evolui pelo que se vive.

### 1.8 Interação social e linguagem emergente

- [R] Jogos de nomeação: agentes inventam palavras para objetos do contexto compartilhado e, após muitas partidas com retorno de sucesso ou falha, convergem para um vocabulário comum. [Steels, Talking Heads](https://langsci-press.org/catalog/view/49/56/263-2)
- [R] Bebês que receberam resposta **contingente** ao balbucio (no momento certo) reorganizaram a vocalização; os que receberam a mesma quantidade fora de hora, não. [Goldstein & Schwade, 2008](https://babylab.cornell.edu/files/2022/01/2008-Goldstein-Schwade-Psych_Sci.pdf)
- [R] *Realce de estímulo* (prestar atenção no objeto em que o outro mexe) é um mecanismo social simples que superou explorar sozinho num robô, sobretudo quando o alvo era raro. [Cakmak et al., 2009](https://homes.cs.washington.edu/~mcakmak/pdfs/2009/cakmak2009roman.pdf)
- [R] Em simulação, mecanismos sociais simples podem superar a imitação, e a melhor estratégia depende do ambiente. [Noble & Franks](https://eprints.soton.ac.uk/263483/)

### 1.9 O que dá impressão de vida

- [R] Movimento autopropelido, com mudanças de velocidade e direção e corpo alinhado ao movimento, aumenta a percepção de animacidade. Movimento que parece ter objetivo leva a atribuir estados mentais. [Revisão na Frontiers, 2023](https://www.frontiersin.org/journals/psychology/articles/10.3389/fpsyg.2023.1167809/full)
- [R] Expansão e contração do corpo (parecida com respiração) aumentou a animacidade percebida num robô. [Estudo com o robô MOFU](https://arxiv.org/pdf/2509.09613v1)
- [R] Movimentos ociosos parecem mais humanos e amigáveis que ficar parado, mas intensos demais atrapalham. [Página de padrões do Fraunhofer](https://pattern-wiki.iao.fraunhofer.de/pattern-infos/lively/)
- **Inferência:** reagir a tempo e ao que acabou de acontecer deve pesar mais que variedade aleatória. Não encontrei estudo que compare as duas coisas diretamente.

---

## 2. Dez mecanismos, em ordem de prioridade

A ordem e os esforços são julgamento meu (**inferência**). Pequeno: cerca de dias; médio: uma a duas semanas; grande: várias semanas.

| # | Mecanismo | Esforço | Como medir se funcionou |
|---|---|---|---|
| 1 | **Recompensa = queda do desconforto.** Cada impulso tem um ponto de equilíbrio; o efeito sentido é a distância antes menos a distância depois, somando todos os impulsos (inclui o que a ação piorou). O mesmo alimento vale mais quanto maior a fome. | Pequeno | Proporção de ações que aliviam o impulso dominante, comparada com escolha ao acaso, ao longo dos dias. Tempo fora da faixa confortável deve cair. |
| 2 | **Contas fora do modelo.** O código guarda, por ação+objeto+situação, número de tentativas, efeito médio e incerteza; decide quando explorar e entrega ao modelo um resumo curto em vez do histórico bruto. Sem tabela inicial: tudo começa vazio. | Médio | Sequência mais longa da mesma ação, entropia das escolhas e taxa de escolha da melhor opção conhecida, com e sem o resumo, na mesma semente. |
| 3 | **Reações imediatas e corpo sempre vivo.** Respiração, piscar, olhar para o que se mexe, hesitar antes do que já machucou, aproximar-se antes de tocar. Nada disso passa pelo modelo nem espera por ele. | Pequeno | Tempo entre evento e primeira reação (meta abaixo de 0,5 s, número escolhido por mim). Observadores comparam gravações com e sem, sem saber qual é qual, e dizem qual parece mais viva. |
| 4 | **Habituação com recuperação.** A resposta a um estímulo repetido enfraquece, volta quando ele muda e se recupera após um intervalo. | Pequeno | Curva de resposta a um estímulo repetido: deve cair, saltar com uma variante e voltar após a pausa. |
| 5 | **Curiosidade por progresso de aprendizado.** O atrativo de um objeto ou ação é o quanto a previsão do efeito melhorou nas últimas tentativas, comparando situações parecidas. | Médio | Num teste com três objetos (previsível, aprendível, aleatório), a atenção deve se concentrar no aprendível e sair dele depois de aprendido. |
| 6 | **Antecipação.** Antes de agir, a criatura prevê o efeito; depois compara. A surpresa aparece no rosto e no corpo, e sinais que precedem um evento passam a valer. | Médio | Erro de previsão caindo com a experiência; fração de vezes em que come ou descansa antes de chegar ao nível crítico. |
| 7 | **Memória recuperável por recência, importância e relevância.** A importância vem do tamanho da mudança sentida, não de uma nota pedida ao modelo. O que é pouco usado enfraquece. | Médio | Cenários plantados ("isto doeu há três dias"): frequência com que o comportamento reflete a lembrança. |
| 8 | **Sono que consolida.** Dormindo, reativa os episódios mais surpreendentes, atualiza as expectativas, gera poucas conclusões que apontam para episódios reais e descarta o resto. Conclusão sem evidência não entra. Sonho visível como efeito do processo, sem falas prontas. | Médio | Mesmo conjunto de situações antes e depois de dormir: erro de previsão menor que no grupo que só esperou o tempo passar. Conclusões sem episódio de apoio: zero. |
| 9 | **Aprender com o outro e sinais próprios.** Ver o outro agir num objeto aumenta o interesse por ele (não copia o resultado). Sinais sem significado inicial ganham sentido pela resposta contingente do outro e da pessoa. | Médio a grande | Tempo até experimentar um objeto, com e sem ver o outro. Para sinais: concordância entre os dois sobre qual sinal acompanha qual coisa, acima do acaso. |
| 10 | **Crescimento e, depois, herança.** No começo, percepção e movimento limitados que se abrem com a experiência, e aprendizado mais plástico que depois se estabiliza. Só mais tarde: descendentes que herdam temperamento com pequenas variações, nunca memórias. | Médio (crescimento), grande (herança) | Duas criaturas iniciadas iguais e criadas em ambientes diferentes devem divergir nas escolhas e manter preferências estáveis por dias. |

### Como medir de forma justa

**Inferência:** criar um modo de simulação sem tela, com semente fixa e relógio acelerado, que rode dias de vida em minutos e registre ação, estado antes, estado depois e previsão. Cada mecanismo deve ser ligável e desligável. Sem comparação com o mecanismo desligado, "parece mais vivo" não distingue aprendizado de sorte.

## 3. Riscos

- **Ilusão de aprendizado:** o modelo de linguagem já sabe que comida mata a fome e pode agir como quem aprendeu. **Inferência:** dar ao modelo rótulos sem significado para objetos e efeitos e testar trocando os efeitos; se o comportamento não se reajustar, não houve aprendizado.
- **Invenção de memórias** e tom formal e cooperativo (observados [P] nos [agentes generativos](https://ar5iv.labs.arxiv.org/html/2304.03442)): não gravar texto do modelo como fato vivido.
- **Evolução com duas criaturas:** quase não há seleção; não prometer evolução no sentido de Avida ou Tierra.
- **Lacunas desta pesquisa:** não achei fonte direta sobre formação de hábitos nem sobre contingência versus aleatoriedade na percepção de vida.
