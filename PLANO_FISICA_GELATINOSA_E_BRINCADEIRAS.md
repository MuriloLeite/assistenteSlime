# Slime · Física gelatinosa e brincadeiras antisstress

As brincadeiras antisstress devem **fazer o Slime sofrer de forma visível e cartunesca**. Quando é apertado, sacudido ou arremessado, ele percebe o que vai acontecer, reage à pancada e se recompõe ainda abalado, tonto ou ofendido. O jogador deve conseguir distinguir uma encostada, uma pancada em diagonal e uma queda forte pela silhueta e pelo rosto, mesmo com o som desligado.

Este plano dá continuidade ao [plano geral de melhorias](PLANO_DE_MELHORIAS_SLIME.md). Parte do que o mascote já tem hoje, incluindo molas de deformação, três intensidades de impacto, rastro nas laterais, filamento de descolamento e liquidificador com gritos sincronizados.

## 1. Direção visual da gelatina

Manter o pixel art com contorno escuro, brilho úmido e três tons do corpo. O núcleo usa a cor mais densa, a borda fina fica mais translúcida e a superfície recebe um reflexo curto. Esses três tons devem aparecer também na poça, nas gotas e no rastro. Magias, chapéus e laço continuam legíveis nas poses em que o corpo ainda tem volume.

O brilho se desloca com um pequeno atraso quando o corpo muda de direção. Durante uma pancada, ele vira uma faixa curta na área comprimida. Quando o Slime escorre, o brilho se parte em trechos finos. Em escala pequena, priorizar a silhueta, os olhos e a boca. Detalhes como bolhas internas entram quando há espaço para lê-los.

## 2. Moldagem do corpo conforme o gesto

Separar o movimento do centro, do contorno e do rosto. O ponto agarrado segue o cursor. O restante do corpo tem atraso de mola, e o rosto acompanha a parte mais espessa da gelatina. A forma se alonga na direção da velocidade do arremesso e se comprime no eixo perpendicular. A largura compensa parte do alongamento para dar a sensação de que a mesma quantidade de gelatina mudou de lugar.

| Gesto | Exemplo de resposta |
|---|---|
| Arrastar devagar para a direita | O lado agarrado sai primeiro. O lado esquerdo fica para trás e se arredonda quando alcança o cursor. Os olhos chegam antes da boca. |
| Arremessar na diagonal para cima | A silhueta se alonga na diagonal, com uma ponta mais fina atrás. No ápice, o corpo volta a ficar mais arredondado. Na descida, se alonga de novo, dessa vez em direção à queda. |
| Sacudir para os lados | A borda mais distante do ponto agarrado troca de lado com atraso. Nas inversões rápidas, uma onda atravessa o corpo. Quando o gesto para, a massa ainda oscila duas vezes com amplitudes menores. |
| Sacudir para cima e para baixo | A gelatina comprime e estica na vertical. Os olhos sobem antes de a boca voltar ao lugar, e o corpo termina com um quique curto. |
| Puxar o Slime de uma parede | O ponto que ainda toca a parede fica preso enquanto a massa segue o cursor. O fio cresce na direção real do puxão e afina até romper. |

Usar a velocidade e a mudança de direção do gesto para escolher a amplitude. Filtrar movimentos de um ou dois pixels para o corpo ficar estável quando o cursor para. Quando a velocidade for muito baixa, deixar as molas relaxarem gradualmente, sem trocar de eixo de forma abrupta.

**Critério de aceite.** Arremessos para a esquerda e para a direita se espelham. Os arremessos horizontal, vertical e diagonal produzem silhuetas diferentes antes do impacto. Ao parar de sacudir, a animação termina sem reverberar indefinidamente.

## 3. Espatifamento no chão, na parede e no teto

O impacto deve considerar duas coisas. A velocidade perpendicular à superfície define o quanto o corpo achata. A velocidade paralela define para onde a poça, as gotas e o rastro se espalham. Um choque em diagonal na parede produz uma mancha inclinada, enquanto uma batida reta abre de forma mais simétrica em torno do contato.

| Intensidade | No contato | Na recuperação |
|---|---|---|
| **Leve** | Achatamento curto, um repique e uma marca pequena. O corpo mantém a forma geral. | Volta em uma oscilação, com o rosto acompanhando a volta do contorno. |
| **Média** | A massa se abre em dois ou três lobos. Algumas gotas seguem o sentido do impacto, e o rosto aparece comprimido por um instante. | Os lobos se recolhem em tempos diferentes. Uma gota atrasada volta à massa ou fica no rastro. |
| **Forte** | O corpo se espalha numa poça irregular. Uma borda grossa avança primeiro e pequenas gotas escapam para os lados. O rosto some brevemente e os olhos reaparecem separados. | Os olhos se aproximam, o volume volta em dois repiques e a última gota estica um fio antes de voltar. O Slime encara a superfície ou o cursor antes de seguir. |

### Exemplo de cena · Batida forte na lateral

1. **Antes do contato.** O corpo estica na diagonal e abre os olhos na direção da parede.
2. **Primeiro contato.** A borda encosta e fica ancorada. A massa se abre para cima e para baixo, com o rosto visivelmente prensado.
3. **Escorrimento.** O centro começa a descer antes das extremidades. Uma bochecha cede primeiro e os olhos acompanham uma gota que se desprende.
4. **Saída.** A massa se afasta, o fio afina e rompe, e o Slime cai de lado. A mancha conserva por um instante o contorno do primeiro impacto.

No teto, inverter a direção da adesão, deixando a gravidade puxar o centro para baixo. Perto do chão, encurtar a fase de descolamento de modo que o corpo não atravesse o piso. Experimentar uma pose de contato mais longa antes de aumentar a quantidade de partículas.

## 4. Rastros, gotas e poças

- **Rastro em voo.** Criar uma faixa curta apenas nos arremessos mais rápidos. A faixa segue os últimos pontos da trajetória, é mais larga perto do corpo e afina atrás. Uma curva nascida de uma mudança de direção deve continuar visível por alguns quadros.
- **Rastro na parede.** Registrar por onde a gelatina realmente passou. A primeira mancha é mais grossa perto do contato, e o rastro seguinte tem gargalos, trechos brilhantes e gotas pendentes. Se o Slime mudar de sentido ao ser puxado, a marca acompanha a curva em vez de virar uma faixa vertical única.
- **Poça no chão.** Usar um contorno de lobos achatados, uma borda úmida e gotas pequenas nos extremos. Durante a recomposição, a poça encolhe na direção do centro do corpo.
- **Gotas com peso aparente.** As maiores viajam mais devagar e esticam antes de se separar. As pequenas saem mais rápido, perdem protagonismo cedo e deixam marcas menores ao tocar uma superfície.
- **Secagem.** O brilho some primeiro, as bordas afinam e a marca inteira desaparece. A duração varia com a força do impacto. Rastros de batidas sucessivas devem coexistir por um período curto, até o limite de efeitos da cena.

**Critério de aceite.** Deve ser possível apontar para o rastro e dizer de onde o Slime veio. As gotas respeitam o contorno visível da tela, o piso e a máscara do copo do liquidificador.

## 5. Brincadeiras e reações cômicas

### Como o sofrimento aparece em cena

- **Antes da pancada**, os olhos seguem o perigo, as sobrancelhas levantam e o Slime pode tentar se agarrar à borda ou encolher as mãos. A antecipação deve durar o suficiente para ser percebida.
- **No contato**, a deformação e a reação acontecem juntas. O rosto se espreme na direção da pancada, os olhos apertam e a boca abre no instante do grito. Uma batida leve gera um resmungo curto. Uma batida forte provoca uma reação maior, seguida de um instante de susto.
- **Quando as pancadas se repetem**, a expressão muda de susto para pânico ou tontura. Alternar gritos, protestos e pequenas pausas. A intensidade acompanha a força do gesto e a proximidade da pancada anterior.
- **Na recuperação**, o corpo volta primeiro. O rosto demora um pouco para relaxar. Ele pode tremer, fazer bico, esfregar o lado prensado ou recuar ao ver o brinquedo. Essa reação final encerra a cena e dá espaço para a próxima brincadeira.

| Proposta | Interação | Como o Slime sofre e reage |
|---|---|---|
| **Prensa de gelatina** | Segurar uma alavanca para baixar uma placa transparente. Soltar a qualquer momento. | Ele tenta empurrar a placa com os braços. À medida que o corpo se espalha pelos lados, o rosto se comprime e um gemido curto vira protesto. Quando é solto, quica duas vezes e fica ofegante. |
| **Pinball de mesa** | Arremessar o Slime entre dois amortecedores. | Cada tranco achata o lado atingido e provoca uma careta e um grito curto. Numa sequência rápida, ele fica tonto e tenta se agarrar ao último amortecedor. |
| **Cama elástica** | Deixar o Slime quicar ou soltá-lo de alturas diferentes. | À medida que sobe, ele perde o equilíbrio e agita os braços. Numa queda de barriga, solta um «uff», achata no tecido e demora um instante para levantar o rosto. |
| **Cutucadas** | Clicar repetidamente com pausas curtas. | Ele fecha um olho, faz bico e começa a encolher antes do próximo toque. Uma pausa longa o deixa baixar a guarda, criando espaço para um novo susto. |
| **Liquidificador** | Aproveitar as batidas e os gritos já sincronizados. | Ele se agarra à borda, grita nas pancadas e olha para fora com o rosto prensado no vidro. No pico, os olhos aparecem na espuma. Na saída, ele se recompõe ofegante e recua ao olhar para o aparelho. |

As reações ganham variedade com duas ou três poses por intensidade. Um rosto ofendido funciona bem após um desastre forte, e uma reação curta basta depois de uma batida leve. As brincadeiras começam por ação do usuário e podem ser encerradas a qualquer momento.

**Critério de aceite.** Em cada brincadeira, o jogador percebe a diferença entre desconforto leve, susto forte e pancadas repetidas pela expressão e pela pose. Com som, cada grito acompanha a ação que o provoca. Com movimento reduzido, o rosto e as poses continuam contando a mesma cena.

## 6. Intensidade e movimento reduzido

- **Suave** — deformação menor, recuperação curta, poucas gotas e reações sonoras discretas.
- **Padrão** — três intensidades de pancada, atraso visível no rosto e rastros graduados pela força.
- **Caótico** — poses mais exageradas, recuperação em etapas e mais respingos dentro do limite de renderização.

Os modos alteram a apresentação visual e sonora da brincadeira. O volume geral, os controles de voz e efeitos e o modo silencioso continuam valendo. Com **movimento reduzido**, preservar a pose de contato, a pose de poça e a recuperação usando menos quadros intermediários, sem tremores rápidos. O modo foco mantém as brincadeiras disponíveis por ação explícita e reduz os efeitos espontâneos.

## 7. Implementação em etapas

| Ordem | Entrega | Verificação |
|---|---|---|
| **1** | Deformação direcional, atraso do rosto e recuperação ao parar de sacudir. | Comparar oito direções no ar, duas direções de sacudida e gesto lento com gesto rápido. Verificar as quatro escalas. |
| **2** | Espatifamento com lobos, poça, gotas e rastro persistente. | Comparar as três intensidades no chão, nas duas laterais e no teto. Testar choque diagonal, dois impactos seguidos e descolamento com o cursor. |
| **3** | Reações cômicas e poses do líquido no copo. | Conferir se a cena é legível sem som, se os gritos continuam acompanhando as batidas e se **Soltar** funciona em qualquer fase. |
| **4** | Prensa de gelatina como primeiro brinquedo novo. | A pressão deve responder tanto a um toque rápido quanto a uma pressão longa. Soltar sempre devolve o Slime à pose normal. |
| **5** | Pinball e cama elástica, seguidos de revisão de fluidez. | Verificar que abrir, fechar e alternar brinquedos repetidamente libera efeitos e áudio. Confirmar que menus e cliques continuam funcionando durante a animação. |

Começar no desenho procedural do Slime e nas molas que já existem. Usar um contorno deformável com pontos de contato e pequenos grupos de gotas visuais. Usar a mesma direção de impacto para o corpo, a poça e o rastro. Reutilizar partículas e limitar a quantidade de rastros simultâneos, começando com até três marcas visíveis e cerca de doze gotas por impacto forte. Ajustar esses limites depois de medir.

Validar em **1,5×, 2×, 2,5× e 3×**, alternando os monitores de **100% e 125%**. Repetir um ensaio prolongado na combinação mais pesada e comparar o percentil 95 do intervalo entre quadros, a memória após a limpeza e a quantidade de objetos em cena com a versão atual. O critério é manter cliques responsivos e memória sem crescimento persistente enquanto as reações continuam legíveis.
