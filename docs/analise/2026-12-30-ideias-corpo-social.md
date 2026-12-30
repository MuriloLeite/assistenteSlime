# Ideias: corpo, expressão, convivência e ritmo

Data: 2026-12-30. Pesquisa na web e leitura do código. Nada foi alterado, rodado ou testado. Aprendizado, memória e evolução ficaram com outra pesquisa.

**Marcações**

- **[P]** li a página ou o PDF, em parte por ferramenta que resume.
- **[R]** vi só o resumo da busca. Confira antes de depender do detalhe.
- **Inferência:** conclusão minha, não está na fonte.
- **Esforço:** P (um ou dois arquivos), M (vários arquivos), G (funcionalidade nova). É estimativa.
- As linhas valem para o commit `c1722a6`. O código estava sendo editado durante a pesquisa, então podem ter se deslocado.

## Resumo

| # | Ideia | O que muda para o dono | Valor | Esforço |
|---|---|---|---|---|
| 1 | Olhar com interesse próprio | ele escolhe para onde olhar e se cansa do mouse | alto | P |
| 2 | Expressão só pelo corpo | somem corações, "?", notas musicais e lágrimas | alto | P |
| 3 | Dois corpos que cedem ao se encostar | os dois se apoiam e se amassam, sem se repelir | alto | P/M |
| 4 | Andar escorrendo | ele se arrasta como gelatina, sem precisar pular | alto | M |
| 5 | A mão que chega | reage ao modo de aproximação, e a distância muda com a convivência | alto | M |
| 6 | Sinais que nascem e são medidos contra o acaso | padrões de luz próprios da dupla | alto | M |
| 7 | Respirações que se puxam | perto por um tempo, os dois entram no mesmo ritmo | médio | P |
| 8 | O som da máquina como vibração | o gel treme com a música | médio | P/M |
| 9 | O corpo guarda a última forma | acorda achatado e volta devagar | médio | P |
| 10 | Rastro que os dois sentem | marcas no chão que orientam os caminhos | médio | M |
| 11 | Relógio próprio | cada um tem o seu horário, puxado pela sua presença | médio | M |
| 12 | Voz que sai do corpo | sons que dependem de tamanho, tensão e ar | médio | M |
| 13 | Luz real do ambiente | sente quando o cômodo escurece | baixo | M |

**Por onde eu começaria:** 1 e 2 juntos, depois 3 e 7, que usam a mesma ligação entre os corpos.

---

## 1. O que outros fazem bem e mal

| Caso | O que funciona | O que falha, e a lição |
|---|---|---|
| **Rain World** [P] ([entrevista](https://gamedeveloper.com/design/crafting-the-complex-chaotic-ecosystem-of-i-rain-world-i-)) | as criaturas existem por si, caçam, voltam ao abrigo e continuam vivendo fora da tela; o corpo são pontos ligados, com a aparência presa por cima | sem nenhuma pista, os jogadores se perdiam. Autonomia precisa ser legível pelo corpo |
| **Olhar robótico da Disney** [P] ([IEEE Spectrum](https://spectrum.ieee.org/disney-research-robotic-gaze)) | camadas simples somadas: respirar, piscar, saltos do olhar; por cima, olhar de relance, prender a atenção e reconhecer | a "curiosidade" mede só movimento, e a personagem é roteirizada |
| **LOVOT** [R] ([Bloomberg](https://www.bloomberg.com/news/articles/2018-12-18/meet-the-new-japanese-robot-designed-to-hack-your-emotions), [fabricante](https://lovot.life/en/technology/)) | não tem função útil, de propósito; aposta em olhar e contato | os benefícios divulgados vêm do fabricante; não achei confirmação independente |
| **Robôs em casa por seis meses** [R] ([de Graaf e outros](https://research.utwente.nl/en/publications/why-do-they-refuse-to-use-my-robot-reasons-for-non-use-derived-fr/)) | agradar traz a pessoa no começo | a conclusão é que só a relevância mantém o uso. Não consegui abrir a lista de motivos de abandono |
| **Robô aposentado** [R] ([Frontiers, 2025](https://www.frontiersin.org/journals/robotics-and-ai/articles/10.3389/frobt.2025.1628089/epub)) | 18 de 19 famílias guardaram o robô anos depois, já sem a função original | vínculo e utilidade são coisas diferentes |
| **Neko e afins** [R] ([Neko](https://en.wikipedia.org/wiki/Neko_(software))) | regra mínima e legível: segue o ponteiro, dorme, acorda | inferência: perseguir sempre o ponteiro revela o mecanismo. O nosso olhar tem o mesmo problema (ideia 1) |
| **Tamagotchi** [R] ([efeito Tamagotchi](https://en.wikipedia.org/wiki/Tamagotchi_effect)) | cria responsabilidade | castigar a ausência gera obrigação. Não usar culpa |

**Movimento e trabalho.** Este é o achado mais útil para quem vive na tela de alguém:

- Movimento que **viaja** pela tela foi avaliado como bem mais distrativo que movimento no lugar. Os menos distrativos foram o piscar lento e a oscilação linear lenta [P] ([Bartram, Ware e Calvert, 2003](https://www.interruptions.net/literature/Bartram-IJHCS03.pdf)).
- Textos animados na periferia não atrapalharam uma tarefa de navegação [P] ([McCrickard, Catrambone e Stasko, 2001](https://faculty.cc.gatech.edu/~john.stasko/papers/interact01.pdf)).
- Já um agente com partes do corpo, na visão periférica, baixou o desempenho mesmo sem ser notado [R] ([IPSJ](https://ipsj.ixsq.nii.ac.jp/records/159050/export/bibtex)).

**Inferência:** com a pessoa concentrada, ele pode continuar vivo no lugar (respirar, brilhar, ceder) e evitar atravessar a tela.

---

## 2. As ideias, em ordem de valor sobre esforço

### 1. Olhar com interesse próprio

**Fonte.** Na Disney, a atenção vem de uma nota de curiosidade e se divide em relance, atenção e reconhecimento [P] ([IEEE Spectrum](https://spectrum.ieee.org/disney-research-robotic-gaze)). Dezenove de 25 pessoas preferiram o robô que costumava seguir o olhar delas [P] ([Willemse e Wykowska, 2019](https://pmc.ncbi.nlm.nih.gov/articles/PMC6452241/)). Amostra pequena, e o robô era humanoide.

**Hoje.** Com o ponteiro por perto, os olhos o seguem sempre (`slime.ps1`, bloco `$nearby`, depois do `switch` de estados). Longe dele, o olhar é sorteado (`slime-life.cs:104-113`).

**O que o dono veria.** Ele nota o mouse que chega, olha, perde o interesse e volta ao que fazia. Olha quando o outro cai. Às vezes olha o outro, depois você. Se você para muito tempo sobre um ponto, ele pode olhar para lá.

**No código.**
- Lista curta de candidatos: ponteiro, outro corpo, janela que apareceu ou se moveu, objeto na tela.
- Cada um tem interesse = mudança recente × (1 − costume). O costume sobe enquanto ele olha e cai com o tempo.
- O mais interessante define `AimX` e `AimY`; `Life` já faz o salto do olhar. Sem candidato forte, vale o sorteio atual.
- Publicar o alvo do olhar na memória dos corpos permite que um siga o olhar do outro.
- O costume pode ficar só na memória do programa. Nada novo precisa ser salvo.

**Teste.** Ponteiro parado: o tempo de olhar cai. Ponteiro que se move depois de uma pausa: o olhar volta em menos de 0,5 s. Dois candidatos iguais: sem oscilação.

**Risco: baixo.** Parecer distraído ou indiferente. Um clique ou toque deve sempre vencer.

### 2. Expressão só pelo corpo

**Fonte.** Inferência, apoiada na regra do projeto (nada pronto, nada infantil). Como apoio parcial, expandir e contrair o corpo aumentou a impressão de vida num robô sem rosto humano [P, só o resumo] ([MOFU, 2025](https://arxiv.org/abs/2509.09613)).

**Hoje.** Há símbolos prontos que dizem o que ele sente: corações a cada 14 quadros de carinho, "?" ao olhar, "!" no susto, notas musicais na dança, "♥" e "…" quando o humor cruza um limite, lágrimas e estrelas de tontura (`slime.ps1`: `Heart`, `Emo`, `Tear`, `$stars`). O estudo da dor já propôs tirar lágrimas e estrelas, mas só para a dor.

**O que o dono veria.** O carinho aparece como corpo que amolece, núcleo que se aproxima da mão e respiração mais lenta. O susto, como contração. O desânimo, como corpo mais baixo e luz fraca.

**No código.**
- Remover as chamadas de `Heart`, `Tear` e `Emo` ligadas a emoção. Manter `◉`, que avisa a leitura da tela e é um sinal de privacidade.
- Usar canais contínuos que já existem: `sy`, `lean`, `wob`, `coreX/Y`, `Glow`, `BreathHz`, `Openness`.
- Ligar os canais aos impulsos da mente, sem criar um estado por emoção.

**Teste.** `Test-Expression`: humor baixo e alto dão silhuetas diferentes sem nenhum símbolo na tela.

**Risco: médio.** Fica mais sutil, e em tamanho pequeno pode não dar para ler. É mudança de aparência: **decisão do dono**. Dá para começar só pelo carinho.

### 3. Dois corpos que cedem ao se encostar

**Fonte.** Técnicas de corpo mole em tempo real mantêm a forma geral e corrigem as posições no contato [R] ([levantamento de dinâmica baseada em posição](https://animation.rwth-aachen.de/media/papers/2014-CGF-Position_Based_Survey.pdf)). Aqui basta uma versão falsa e barata: uma simulação completa não se paga num sprite de 64 × 48.

**Hoje.** Os corpos são círculos rígidos. O encostão leve só empurra para longe e balança (`slime-pair.ps1:108`). Eles não conseguem ficar juntos.

**O que o dono veria.** Um para ao lado do outro, os dois se achatam no ponto de contato e ficam assim. Se um sai, o outro balança e recupera a forma. Podem dormir encostados, se acontecer.

**No código.**
- Em `Step-SlimeHit`, com força menor que 3 e nenhum na mão: tolerar até cerca de 20% de sobreposição antes de empurrar.
- Em `Blob.Body`, uma amassada lateral (`side`, `press`) no mesmo cálculo do afundamento do carinho (`slime-core.cs`, trecho `PetStrength`).
- O primeiro já calcula o contato para os dois; basta enviar a pressão no espaço 3.
- O contato parado pode reduzir a falta de contato. Isso já está na proposta de incentivos ("Conviver"); aqui entra só o corpo.

**Teste.** `Test-Pair`: aproximação lenta termina em contato estável por 10 s, sem tremer; batida forte continua jogando longe.

**Risco: baixo a médio.** Tremor entre os dois processos, porque cada um lê a posição do outro com atraso. Suavizar a pressão e usar limites diferentes para entrar e sair do contato.

### 4. Andar escorrendo

**Fonte.** Criaturas moles sem esqueleto andam, rastejam e rolam contraindo o corpo e controlando se cada contato com o chão prende ou desliza [P] ([Tan, Turk e Liu, 2012](https://faculty.cc.gatech.edu/~turk/paper_pages/2012_soft_body_locomotion/index.html)). No rastejo por ondas, partes do corpo se contraem e alongam em alternância [R] ([locomoção elástica, 2024](https://arxiv.org/pdf/2405.14595)). E deslocamento lento incomoda menos que movimento brusco (seção 1).

**Hoje.** Toda caminhada é uma série de pulos (`Start-SlimeWalk`, `slime-context.ps1:126-134`). Escorrer só existe na parede.

**O que o dono veria.** A frente do corpo avança, o resto é puxado, o núcleo chega depois. Rápido quando curioso, arrastado quando cansado.

**No código.**
- Novo estado `escorrer`: um ciclo alonga com a traseira presa e contrai com a frente presa. `$q.x` só avança na contração, então o corpo não patina.
- A largura já compensa a altura (`sxv = 1/√sy`), o que preserva o volume.
- `Start-SlimeWalk` passa a aceitar os dois modos. Pular cansa mais e chega antes; escorrer cansa menos. Qual usar, ele aprende pelo efeito medido.
- Com a pessoa concentrada (`mind.Concentrated`), o pulo fica mais caro.
- Não mexer nas viagens de `routine`, que contam pousos (`routine.Land`).

**Teste.** O ponto preso não se move durante a fase presa; chega ao destino; movimento reduzido usa deslocamento simples.

**Risco: médio.** Mais um estado para somar às listas `-in 'idle','hop',...`, que são muitas. Esquecer uma causa falha discreta.

### 5. A mão que chega

**Fonte.** Numa meta-análise com animais, velocidade, tamanho e direção da aproximação aumentaram o risco percebido. Uma trajetória que desviava do animal reduziu o risco percebido em 31%. Experiência com predadores também o aumentou [P] ([Stankowich e Blumstein, 2005](https://blumsteinlab.eeb.ucla.edu/wp-content/uploads/sites/104/2017/05/Stankowich_etal_2005.pdf)). A distância de fuga costuma cair com exposição inofensiva repetida [R] ([revisão](https://sites.lifesci.ucla.edu/eeb-blumstein/wp-content/uploads/sites/104/2017/05/Blumstein_etal_2015_Ch16.pdf)).

**Hoje.** O susto é tudo ou nada: ponteiro acima de 60 px por quadro, a menos de 150 px, no máximo uma vez a cada 600 quadros (`slime.ps1:1217-1218`). A direção não importa: passar ao lado assusta igual a ir direto nele.

**O que o dono veria.** Mão lenta: ele fica, talvez se incline para ela. Mão rápida e direta: encolhe antes do toque. Depois de semanas de bom trato, deixa chegar mais perto. Os dois Slimes diferem.

**No código.**
- Ameaça = velocidade **na direção dele** × quão direta é a trajetória ÷ distância. É só geometria do ponteiro, que já é lido.
- Ela controla uma contração contínua. Só o extremo vira pulo.
- Uma distância de conforto por indivíduo, com valor inicial do genoma, muda conforme o que veio depois: toque suave diminui, dor aumenta.
- Chave nova e opcional no arquivo da mente.

**Relação com a dor.** O estudo da dor já prevê expectativa `V` para a mão. Esta ideia deve **ler** esse valor e acrescentar a percepção da aproximação, sem criar uma segunda conta. Fazer depois da etapa 4 da dor.

**Teste.** Mesma velocidade, direta ou passando ao lado: a direta contrai mais. Vinte aproximações suaves reduzem a distância; uma ruim não a leva ao máximo.

**Risco: médio.** O mouse passa rápido por ele o dia todo por motivos alheios. Reagir só abaixo de uma distância, com costume, e nunca enquanto a pessoa digita.

### 6. Sinais que nascem e são medidos contra o acaso

**Fonte.**
- Pessoas sem língua comum criam sinais de dois modos: observam o que acompanha os atos do parceiro e testam o próprio sinal vendo a reação. A resposta do parceiro simplifica os sinais, e quem só assiste entende menos que quem participa. Sinais que somem depressa levaram a mais recombinação de partes [P] ([Galantucci e Garrod, 2011](https://pmc.ncbi.nlm.nih.gov/articles/PMC3043271)).
- Entre saguis, cerca de 90% das respostas vieram em até 6 s, e acima de 9 s o chamado raramente valeu como resposta [R] ([estudo](https://pmc.ncbi.nlm.nih.gov/articles/PMC3787898)).

**Hoje.** Há quatro sinais fixos. Qualquer sinal do outro em até 30 s conta como resposta (`slime-pair.ps1:176`). Assim, coincidência conta como conversa.

**O que o dono veria.** Padrões de luz que ninguém desenhou, alguns recorrentes entre os dois. Com o tempo, um "sotaque" da dupla.

**No código.**
1. **Primeiro a medida (P).** Janela de 8 s. Comparar a taxa de resposta depois do sinal com a taxa de sinais do outro em janelas iguais sem sinal. Sem essa linha de base, não dá para afirmar que há comunicação.
2. **Depois a forma (M).** Um sinal vira de 2 a 5 pulsos, cada um com duração e pausa. Um novo nasce variando ou juntando partes de outro. Os que recebem resposta acima do acaso ficam; os demais somem. Limite de 12 por indivíduo.
3. O outro recebe o **padrão**, não um nome, e o compara com os que conhece. Pode errar.

O modelo de linguagem vê apenas "meu sinal 3 (já fiz 5 vezes, respondido 3)". Nenhum significado é escrito por nós.

**Teste.** Dois agentes simulados que sinalizam ao acaso não podem parecer comunicar. Dois que respondem de fato precisam aparecer acima da linha de base.

**Risco: médio.** Poucos encontros por dia tornam a prova lenta. Pode nunca surgir significado; nesse caso a medida dirá isso, e não devemos anunciar "linguagem".

### 7. Respirações que se puxam

**Fonte.** Modelos de osciladores acoplados descrevem como duas pessoas sincronizam, com forças de acoplamento diferentes [R] ([Heggli e outros, 2019](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC6816575/)). Em casais, respiração e batimentos mostraram associação [R] ([estudo de 2012](https://pubmed.ncbi.nlm.nih.gov/21910541/)). **Contraponto:** mostrar dois robôs MOFU juntos não aumentou de forma significativa a impressão de vida [P, só o resumo] ([MOFU](https://arxiv.org/abs/2509.09613)).

**O que o dono veria.** Parados lado a lado por um ou dois minutos, os dois sobem e descem quase juntos. Afastados, cada um volta ao seu ritmo. É detalhe para quem repara.

**No código.**
- `Life` expõe a fase `pB` e aceita a fase do outro: `pB += h·(BreathHz + K·sen(2π·(outra − minha)))`.
- `K` começa pequeno e depende de distância e calma. Mais tarde pode depender da convivência.
- Publicar a fase no 11º valor do corpo. Hoje são usados 9 de 15, e o estudo da dor reservou o 10º. `Read-SlimeBody` precisa ler mais valores.

**Teste.** Dois `Life` acoplados: a diferença de fase cai em 2 min; sem acoplamento, não.

**Risco: baixo.** Sincronia perfeita parece cópia. Manter o sorteio de ritmo a cada ciclo, que já existe.

### 8. O som da máquina como vibração

**Fonte.** O Windows oferece um medidor de pico que devolve só um número de 0 a 1, sem entregar o áudio [P] ([Microsoft](https://learn.microsoft.com/en-us/windows/win32/api/endpointvolume/nn-endpointvolume-iaudiometerinformation)). O valor é medido antes do volume, então som mudo também vibra: multiplicar pelo volume lido.

**Hoje.** `slime-audio.ps1` já abre o dispositivo e lê volume e mudo. "Ouvir" é um gesto sem audição.

**O que o dono veria.** Com música, a superfície do gel treme de leve e o núcleo pulsa junto. Um estouro de som depois do silêncio o contrai. Com o tempo, um pode procurar momentos assim e o outro evitar.

**No código.** Acrescentar `IAudioMeterInformation` à classe `SlimeAudio`, ler umas 15 vezes por segundo e guardar só uma média rápida e uma lenta. A rápida vai para `wob`; a diferença entre as duas, para a agitação. A frase para o modelo seria física: "o chão está tremendo".

**Teste.** Alimentar com uma sequência falsa: silêncio não mexe; som constante cansa; salto contrai uma vez.

**Risco: médio.** Privacidade percebida: o README promete não ouvir. Explicar que lê só a intensidade, com chave própria e **desligado até o dono ligar**. Desativar em reunião, para não tremer com vozes.

### 9. O corpo guarda a última forma

**Fonte.** Inferência, a partir de computação morfológica (já levantada em 29/12): o corpo também é uma forma de memória. Não achei estudo que meça isso num mascote.

**Hoje.** O corpo volta à forma normal em segundos, tenha dormido uma noite ou um minuto.

**O que o dono veria.** Depois de dormir muito, acorda achatado e leva um minuto para se erguer. Depois de ficar no canto, sai um pouco torto. Dá para adivinhar o que ele andou fazendo.

**No código.** Duas médias lentas de `sy` e `lean` (constante de uns 90 s), somadas ao alvo da mola com peso de até 12%. Só na memória do programa.

**Teste.** Uma hora achatado deixa mais resíduo que cinco segundos; some em cerca de 3 min; nunca impede um pulo.

**Risco: baixo.** Pode ser lido como tristeza ou dor. Manter discreto e separado da "dorzinha", que também baixa o corpo.

### 10. Rastro que os dois sentem

**Já existe em parte.** `docs/ideias-vida-artificial.md` propõe um "rastro de muco" que engrossa nos caminhos úteis. O que a pesquisa muda:

**Fonte.** O *Physarum* usa o rastro como memória externa e **evita** onde já passou. Com um obstáculo em U, 96% chegaram ao alimento em 120 h; com a pista mascarada, 33% [P] ([The Conversation](https://theconversation.com/the-brainless-slime-mould-that-remembers-where-its-been-10015), sobre [Reid e outros, 2012](https://pmc.ncbi.nlm.nih.gov/articles/PMC3491460)).

**O que o dono veria.** Uma película quase transparente onde ele esteve, que seca em minutos. Entediado, ele tende ao trecho limpo. Um percebe que o outro passou por ali.

**No código.** Uma grade de umas 40 faixas por tela, com intensidade e autor, que decai com constante de 20 min. Um só desenho (`StreamGeometry`) em vez de vários elementos. Ela entra na escolha do destino como **sensação** ("este chão já tem gel", "este chão tem gel que não é meu"). Procurar ou evitar é aprendido.

**Teste.** Com o rastro, visita mais trechos distintos por hora que sem ele, na mesma semente.

**Risco: médio.** Parecer tela suja. Opacidade muito baixa, sumir em tela cheia e vídeo, e respeitar movimento reduzido.

### 11. Relógio próprio

**Fonte.** No modelo de dois processos, o sono vem da pressão acumulada e de um relógio de cerca de 24 h [R] ([reavaliação, 2016](https://pubmed.ncbi.nlm.nih.gov/26762182/)).

**Hoje.** Os dois processos já existem (`slime-mind.cs`, `Circ(hour)`). Mas o relógio é igual para todos, e entrar em casa entre 23h e 7h fixa a saída às 7h (`Enter-SlimeHome`).

**O que o dono veria.** Um acorda antes do outro. Quem trabalha à noite passa a ter um Slime mais noturno. Nas férias, o horário escorrega aos poucos.

**No código.** Uma fase por indivíduo, de −4 h a +4 h, somada à hora em `Circ`. Valor inicial do genoma. A cada dia, anda até 20 min na direção das horas em que houve presença (`Here[]` já guarda isso). Trocar as 7h fixas pelo fim do sono.

**Teste.** Trinta dias simulados com presença noturna deslocam a fase; sem presença, ela fica perto da inicial.

**Risco: médio.** Dormir quando a pessoa está. Conferir também o custo de deixá-lo acordado de madrugada, que chama o modelo.

### 12. Voz que sai do corpo

**Fonte.** Em sons sem palavras gerados por computador, as pessoas concordaram razoavelmente entre si, mas a previsão de agradável ou desagradável foi fraca (correlação 0,22). O teste teve 14 avaliadores [P] ([MDPI, 2024](https://mdpi.com/2076-3417/14/11/4572)). **Lição:** não prometer que o som diz o que ele sente.

**Hoje.** Notas fixas por evento: 740 no carinho, 660 no pulo (`Play-SlimeSound`). As batidas já têm um sintetizador melhor (`BlenderAudio.Reaction`).

**O que o dono veria.** Sons baixos e úmidos, diferentes entre os dois: grave quando achatado, agudo e curto quando tenso, um sopro ao esvaziar.

**No código.** Reaproveitar `Reaction`, com a altura vinda do tamanho e da tensão (`sy`, `sv`), a duração vinda do ar da respiração e um timbre por genoma. Tocar só quando o corpo de fato muda depressa.

**Teste.** Mesmo evento com o corpo cheio e achatado gera sons diferentes; no máximo um som a cada 400 ms; zero em silêncio.

**Risco: médio.** Som repetido irrita mais que imagem. Volume baixo e costume: quanto mais repete, mais fraco.

### 13. Luz real do ambiente

**Fonte.** `LightSensor.GetDefault()` devolve a luz em lux, ou nulo quando não há sensor embutido [P] ([Microsoft](https://learn.microsoft.com/en-us/uwp/api/windows.devices.sensors.lightsensor.getdefault)).

**O que o dono veria.** Apagou a luz do cômodo, o núcleo dele aparece mais e ele se aquieta.

**No código.** Alimentar `Life.Night` quando houver sensor; sem ele, continua a hora.

**Risco.** Computadores de mesa em geral não têm esse sensor, e chamar essa API a partir do PowerShell 5.1 pede uma ponte extra. **Só vale a pena se a máquina do dono tiver o sensor.**

---

## 3. O que eu não faria

| Ideia | Por quê |
|---|---|
| Deduzir seu estresse pelo mouse | o maior estudo encontrado, com 994 pessoas, não achou relação clara e sistemática [R] ([2021](https://link.springer.com/article/10.3758/s13428-021-01568-8)); outros acham efeito em laboratório. Ele erraria e seria invasivo |
| Imitar seu ritmo para criar vínculo | resultado dividido: em vídeo, o robô que acompanhava a atenção agradou mais (119 respostas) [P] ([Lehmann e outros, 2015](https://pmc.ncbi.nlm.nih.gov/articles/PMC4441426/)); em outro estudo, mover-se em sincronia não aumentou a simpatia [R] ([Interaction Studies](https://www.jbe-platform.com/content/journals/10.1075/is.19004.hen)) |
| Prometer que a respiração dele acalma você | num estudo com 28 pessoas houve algum alívio, mas ninguém passou a respirar no ritmo do robô [R] ([2022](https://portal.findresearcher.sdu.dk/da/publications/7d7637db-78bf-492a-81fa-3aa20623029f)) |
| Ciúme, saudade ou culpa programados | é emoção escrita por nós, e cria obrigação |
| Câmera para seguir seus olhos | quebra a promessa de não usar câmera; o ponteiro basta |
| Física completa de corpo mole | muito custo para um corpo de 64 × 48 pontos |

## 4. Encaixe com o que está em andamento

- **Dor, etapas 3 e 4:** definem corpo baixo e expectativa da mão. As ideias 5 e 9 devem vir depois e reutilizar esses valores.
- **Dor, etapa 7:** usa o 10º valor do corpo. As ideias 1 e 7 usam do 11º em diante, com limite de 15.
- **Ideia 2** cobre também a retirada de lágrimas e estrelas prevista para a dor. Fazer uma vez só.

## 5. Decisões do dono

1. Tirar corações, símbolos e lágrimas (ideia 2)? Recomendo que sim, começando pelo carinho.
2. Permitir a leitura da intensidade do som, sem o áudio (ideia 8)? Recomendo uma chave desligada de início.
3. Aceitar uma película discreta na tela (ideia 10)?

## 6. Limites desta pesquisa

- Várias fontes foram vistas só em resumo. Não abri o estudo de abandono de robôs nem o dos saguis.
- Quase tudo foi medido em robôs, vídeos ou animais, não em mascotes de tela.
- Não achei medição séria de por que as pessoas desinstalam mascotes, nem de consumo de máquina deles.
- Os números das propostas (janelas, pesos, constantes) são pontos de partida meus, para calibrar.
