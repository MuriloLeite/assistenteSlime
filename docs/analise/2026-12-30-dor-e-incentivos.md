# Dor e incentivos dos Slimes

Data: 2026-12-30. Commit analisado: `68bbb5b`, ramo `segundo-slime`. Só li código; nada foi alterado.

**Como ler as marcações**

- **[L]** li no código, na linha citada.
- **[M]** medi: compilei as classes da mente em memória, com sementes de teste, sem abrir o Slime e sem dados reais.
- **[C]** calculei com as fórmulas do código ou da proposta.
- **[B]** vi só o resumo devolvido pela busca na web. Não consegui abrir os artigos completos.
- **Proposta** é escolha minha. Os números são pontos de partida para calibrar, não valores tirados da ciência.

## Resumo

1. Hoje não existe dor. Existem um susto que some em poucos minutos, uma queda de humor e um prêmio ou castigo dado à última decisão da mente.
2. O castigo atual é forte demais e cai no lugar errado. Um arremesso durante uma dança ensina "dançar é ruim" e bloqueia as sugestões de dança por 7 a 30 dias [M]. A parede, que foi o que bateu, não ensina nada.
3. As coisas mais violentas, liquidificador, prensa, sacudida e teto, não chegam à mente. São só animação e som.
4. A proposta é uma dor que nasce da força física, passa em segundos ou minutos, ensina o ato que a causou e sempre pode ser desaprendida. O alívio, o contato e aprender algo novo são os bons incentivos.
5. A primeira etapa é corrigir o crédito errado, antes de criar qualquer dor.

---

## 1. Estado atual

### 1.1 Sinais ruins

| Sinal | Por onde entra | O que faz de fato | O que se perde |
|---|---|---|---|
| Arremesso (soltar com velocidade > 14) | `slime.ps1:1456` → `slime-mind.cs:580-585` | castigo −1 na última decisão, lugar −0,3, receio +0,35 (mais se repetido), traço de caráter | quem causou, com que força, onde bateu |
| Cutucões seguidos (a partir do 3º) | `slime.ps1:1449`, `slime-mind.ps1:140` → `slime-mind.cs:586` | castigo −0,5, receio +0,10 | idem |
| Cutucão isolado | `slime.ps1:1448` → `slime-mind.cs:589` | receio +0,08, nenhum aprendizado | e o corpo entra em `boing`, que **soma** humor (`slime.ps1:458`, `1452`) |
| Susto com o mouse | `slime.ps1:1215-1216` → `slime-mind.cs:587` | receio até +0,30, com costume | não ensina ato nem lugar |
| Batida na parede | `slime.ps1:537-538` | humor −3 ou −6, rosto e som | nada chega à mente além do humor |
| Queda forte no chão | `slime-play.ps1:688`, `695` | humor −6, rosto e som | idem |
| Batida no teto | `slime.ps1:505-514` | só rosto e som | tudo, inclusive o humor |
| Sacudida | `slime.ps1:1431-1436` | só rosto, som e tontura | tudo |
| Prensa | `slime-gel.ps1:472-478` | só rosto e som | tudo |
| Liquidificador | `slime.ps1:1472-1517`, `slime-play.ps1:507-512` | liga `blenderFear`, uma marca de programa | tudo: a mente não fica sabendo |
| Batida entre os dois | `slime-pair.ps1:97-104`, `119`, `133` | corpo voa e cada um ganha um episódio | força, dor, quem causou |
| Fome e sono altos | `slime.ps1:1040`, `1042` | humor cai aos poucos | sem defeito encontrado |
| Fechar um balão, recusar | `slime.ps1:1192` → `slime-mind.cs:568`, `1560-1572` | fala menos, caráter muda | fora do tema da dor |
| Ato interrompido | `slime-mind.ps1:139` → `slime-mind.cs:565-566`, `588` | conta como interrupção; não há castigo com `UseConsequences` ligado, que é o padrão | correto |

O receio cai pela metade em cerca de 62 s (`slime-mind.cs:451`). Quatro arremessos seguidos levam o receio a 1,00; três minutos depois resta 0,14 [M].

### 1.2 Sinais bons

| Sinal | Por onde entra | O que faz de fato |
|---|---|---|
| Carinho | `slime.ps1:1424` → `slime-mind.cs:572-574` | prêmio +1, contato e receio melhoram, lugar +0,15 |
| Soltar com cuidado (devagar e abaixo de 60 px) | `slime.ps1:1457` → `slime-mind.cs:575` | prêmio +0,6, lugar +0,1 |
| Fruta | `slime-mind.ps1:137` → `slime-mind.cs:576-579` | não premia ato no modo padrão; a refeição é medida à parte |
| Alívio medido após um ato | `slime-mind.cs:511-524`, `709-733`, `738-760` | o melhor mecanismo existente: compara o corpo com o que teria acontecido parado |
| Hábito | `slime-mind.cs:967-995` | sequência que rendeu em mais de um dia ganha um peso pequeno |
| Novidade | `slime-mind.cs:647-650` | aumenta a curiosidade de forma mínima; não premia ter aprendido |
| Efeito sentido, para o modelo de linguagem | `slime-context.ps1:137-147`, `slime-home.ps1:49-54` → `cerebro/assuntos.py:155-174` | média do que mudou no corpo por ação, em palavras |
| Gosto por cada coisa da casa | `slime-home.ps1:55-61` | mesma ideia, com régua única |
| Humor pronto por gesto | `slime.ps1:458`, `484`, `1269`, `1372` | pulo alto, risada, transformação e beijo já nascem dando humor: é gosto escrito por nós |

### 1.3 Defeitos encontrados

**D1. O castigo cai no ato errado, pesa demais e dura semanas.** `RewardFor` ensina a última decisão se ela tiver até 60 s (`slime-mind.cs:542-557`), sem perguntar se o ato causou o que houve. Medi um arremesso 5 s depois da escolha, em cinco sementes [M]:

| Ato em curso | Valor antes | Valor depois | Dias até sair do bloqueio |
|---|---|---|---|
| dançar (3 sementes) | 0,00 | −0,58 a −0,66 | 26 a 30 |
| mandar beijo | 0,00 | −0,45 | 18 |
| derreter | 0,00 | −0,31 | 7 |

O bloqueio está em `slime-context.ps1:634`: abaixo de −0,25, a sugestão do modelo é descartada sempre. Se ele nunca repete, nunca descobre que era seguro. As escolhas próprias da mente continuam possíveis, com peso menor.

**D2. Só o primeiro sinal conta.** Depois de um prêmio ou castigo, `Credited` recusa os seguintes (`slime-mind.cs:544`, `551`). Carinho logo após o arremesso mudou o valor em 0,00 [M]. Consolar não ensina nada sobre aquele ato.

**D3. Ações sugeridas pelo modelo não recebem o crédito.** `Invoke-SlimeStep` muda o corpo e chama `Practice` (`slime-context.ps1:154-157`), mas não cria uma decisão. Um carinho durante "tomar sol" pode premiar a dança de 40 s antes.

**D4. A medida para o modelo mistura o que ele fez com o que fizeram com ele.** Pegar o Slime cancela o plano, não a medida em curso (`slime-mind.ps1:141`, `slime-context.ps1:117-123`). Se ele dançava e foi arremessado, pode guardar "dancei e me senti pior". A mente em C# descarta esse caso (`slime-mind.cs:563-566`); o caminho do Python não.

**D5. Na batida, o primeiro sempre é o culpado.** `slime-pair.ps1:119` e `133` gravam "o outro bateu em mim" no segundo e "bati no outro" no primeiro, sem olhar quem se movia. O segundo pode correr até o primeiro e lembrar que foi vítima. O registro também acontece quando o corpo ignorou o empurrão (`slime-pair.ps1:98`).

> Correção ao levantamento inicial: a colisão gera memória nos dois, não só no segundo.

**D6. Batidas e acidentes são as primeiras lembranças esquecidas.** `episodio` aceita uma força, mas a ligação não a repassa (`cerebro/__main__.py:210`). Tudo que vem do corpo como episódio entra com força zero (só os efeitos medidos têm força), e o corte de 400 lembranças remove primeiro as fracas (`cerebro/assuntos.py:136-141`).

**D7. Arremesso com bom humor é bom e ruim ao mesmo tempo.** Com humor ≥ 60 ele ganha humor (`slime.ps1:1456`), enquanto a mente recebe −1 e receio.

**D8. Ser maltratado ajuda a "crescer".** `Learned` conta valores firmes pelo tamanho, sem olhar o sinal (`slime-mind.cs:1387`), e o estágio depende dele (`slime-mind.cs:1373-1378`). Um único arremesso levou `Learned` de 0 a 1 em quatro das cinco sementes [M]. O primeiro estágio exige só 1, além das 6 horas vividas.

**D9. O medo do liquidificador é uma ação pronta.** `Test-BlenderFear` e `Start-BlenderEscape` (`slime-play.ps1:527-537`) mandam fugir por regra. Isso contraria "sem ações predeterminadas" e "descobrem pelo que sentem".

**D10. Ser carregado devagar melhora o humor só na tela.** `slime.ps1:1429` muda `$q.mood`, mas a mente regrava esse número a cada segundo (`slime-mind.ps1:306`).

**D11. Menor.** Em `slime-mind.cs:1605`, um comentário no meio da linha engoliu a gravação de `now` e `actnow`; as chaves não saem no arquivo [M]. O efeito prático parece pequeno, porque a decisão em curso também não sobrevive ao reinício.

### 1.4 Uma restrição importante para o desenho

A dor **não deve virar a oitava necessidade** do vetor `X`. O tamanho 7 está fixo no arquivo salvo, nos efeitos e na entrada da rede (`slime-mind.cs:206`, `1258`, `slime-senses.cs:79`). Mudar isso invalidaria vidas e redes existentes. Ela deve ser um estado separado, com chaves novas e opcionais no arquivo.

---

## 2. O que a pesquisa muda no desenho

| Achado | O que muda aqui |
|---|---|
| Nocicepção e dor são coisas diferentes; a dor não se deduz só dos sensores [B] ([definição da IASP, 2020](https://pmc.ncbi.nlm.nih.gov/articles/PMC7680716)) | separar a **força da batida** do **quanto dói**, que depende do estado do corpo |
| A dor pode ser entendida como sinal de aprendizado e controle, para reduzir dano agora e depois [B] ([Seymour, 2019](https://pubmed.ncbi.nlm.nih.gov/30897355/)) | a dor precisa ensinar algo específico; humor baixo genérico não basta |
| Prêmio é a aproximação do equilíbrio do corpo; buscar prêmio e manter o corpo estável viram o mesmo problema [B] ([Keramati e Gutkin, 2014](https://elifesciences.org/articles/04811)) | estender o retorno medido que já existe, em vez de criar uma tabela de prêmios |
| Prêmio extra na forma de diferença de potencial não cria ciclos lucrativos [B] ([Ng e outros, 1999](https://www.cs.utexas.edu/~shivaram/readings/b2hd-NgHR1999.html)) | o alívio nunca pode valer mais que a dor; senão ele aprende a se machucar |
| Em moscas, o cheiro que vem **antes** do choque é evitado; o que vem **depois**, procurado [B] ([Tanimoto e outros, 2004](https://www.nature.com/articles/430983a); [revisão com ratos e humanos](https://pubmed.ncbi.nlm.nih.gov/24643725/)) | a ordem importa: o que antecede leva a culpa, o que acompanha a melhora leva o alívio |
| Estímulo fraco repetido habitua; estímulo nocivo sensibiliza. Um choque marca por minutos, choques espaçados por dias ou semanas [B] ([Aplysia](https://pmc.ncbi.nlm.nih.gov/articles/PMC4448621)) | costume só para dor leve, e memória longa só com repetição em dias diferentes |
| Caranguejos toleram mais choque para manter uma concha boa, e saem menos se há cheiro de predador [B] ([Elwood e Appel](https://pmc.ncbi.nlm.nih.gov/articles/PMC4958278)) | a dor entra na balança com as outras necessidades; não comanda uma fuga |
| Passividade diante de dor sem saída parece ser a resposta padrão; ter controle protege [B] ([Maier e Seligman, 2016](https://pmc.ncbi.nlm.nih.gov/articles/PMC4920136)) | algo que ele faça precisa sempre poder melhorar a dor |
| Camundongos reagem mais à dor de companheiros que à de estranhos [B] ([Langford, 2006](https://vivo.weill.cornell.edu/display/pubid16809545)). Em roedores, contágio de dor tende a aproximar, e contágio de medo a afastar [B] ([meta-análise, 2024](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC11555602/)) | a reação ao outro cresce com a convivência e deve ser fraca, sem obrigar a consolar |
| Toque suave aumenta a tolerância à dor em roedores [B] ([revisão](https://pubmed.ncbi.nlm.nih.gov/28965836/)). A fome reduz a dor inflamatória, não a aguda [B] ([Alhadeff e outros, 2018](https://pmc.ncbi.nlm.nih.gov/articles/PMC5877408)) | contato acelera a melhora. O efeito da fome fica de fora, pelo pouco ganho |
| Curiosidade por progresso evita o previsível e o caótico, comparando situações parecidas [B] ([Oudeyer e outros](https://www.cs.swarthmore.edu/~meeden/DevelopmentalRobotics/oudeyer.pdf)) | premiar "estou entendendo melhor", não "é novo" |
| Em Creatures, necessidade que sobe pune e que desce premia; dor é uma delas [B]. O excesso desses sinais em Creatures 2 fazia as criaturas agirem sem sentido [B] ([série](https://en.wikipedia.org/wiki/Creatures_(video_game_series)), [análise da IA](https://www.alanzucconi.com/2020/07/27/the-ai-of-creatures/)) | poucos sinais, com limite, e observação antes de deixar ensinar |

---

## 3. Desenho proposto

### 3.1 Visão geral

```
força física → quanto dói (depende do corpo) → dor aguda e dorzinha
                                                 ├─ corpo: encolhe, move-se menos
                                                 ├─ aprende: o ato, o lugar ou o objeto
                                                 ├─ lembra: só se foi forte
                                                 └─ o outro vê o corpo reagir
                      descanso ou contato → melhora mais rápida → alívio
```

O Slime não recebe a informação "evite isso" ou "deitar cura". Recebe apenas o que sentiu.

### 3.2 Da força à dor

Para cada batida: `e = limitar((v − v0) / (v1 − v0), 0, 1) ^ 1,5`, com `v` em pixels por quadro.

| Origem | v0 | v1 | Observação |
|---|---|---|---|
| Chão | 18 | 40 | pulos normais caem com 9 a 13: não doem |
| Parede e teto | 12 | 30 | |
| O outro corpo | 10 | 30 | usa a força que já é calculada |
| Sacudida | – | – | `e = 0,35` por sacudida reconhecida |
| Cutucões | – | – | `e = min(0,30; 0,08 × (n − 2))` a partir do 3º |
| Prensa e liquidificador | – | – | depende da pergunta 1 ao dono |

Referência para quedas soltas, sem impulso [C]:

| Altura | Velocidade na chegada | `e` |
|---|---|---|
| 100 px | 10,8 | 0 |
| 250 px | 17,4 | 0 |
| 400 px | 22,2 | 0,08 |
| 600 px | 27,0 | 0,26 |
| 800 px | 31,2 | 0,47 |

Quanto dói:

`p = min(1; e × preparo × (1 + 0,5·S) × (1 − 0,6·H) × (1 − 0,3·T))`

- **preparo:** 0,4 se o movimento foi dele, porque o corpo já esperava a chegada; 0,5, com teto de 0,30, se ainda está na mão; 1 nos demais casos.
- **S, sensibilização:** sobe com dor de `e ≥ 0,25`: `S += 0,25·e·(1 − S)`; cai com constante de 30 min. Substitui `Rough`.
- **H, costume:** sobe só com dor de `e < 0,25`: `H += 0,15·(1 − H)`; cai com constante de 1 h. Guardado por origem.
- **T, toque recente:** 1 no carinho ou encostão suave; cai com constante de 20 s.

Com uma batida a cada 30 s, 12 vezes [C]: uma leve vai de 0,10 a 0,05; uma forte vai de 0,60 a 0,83 e não passa de 1,5 vez a original.

### 3.3 Duração

- **Aguda:** soma `p·(1 − aguda)`, constante de 8 s.
- **Dorzinha:** soma `0,35·p·(1 − dorzinha)`, constante de 90 s.
- **Dor sentida:** `P = max(aguda, dorzinha)`.

A dorzinha passa conforme o corpo está: 60 s parado ou deitado, 90 s normal, 150 s pulando; com toque recente, × 0,7. A regra é física e vale para qualquer gesto parado, sem lista de "gestos que curam".

Dor de 0,5 [C]: 0,27 após 5 s, 0,14 após 20 s, 0,09 após 1 min e 0,02 após 3 min.

### 3.4 O que muda no corpo

- Agitação: `+0,25·P`.
- Custo de atos agitados: `− 0,5·P·custo`, ao lado do cansaço e do receio (`slime-mind.cs:808`).
- Humor: `−6·p`, no lugar dos descontos fixos de parede e chão. Vale também para teto e colisão.
- Receio: `+0,4·p`. Ser arremessado, sem batida, assusta 0,15 no lugar de 0,35.
- Aparência: na dor aguda, a contração que já existe. Na dorzinha, corpo um pouco mais baixo, núcleo mais fraco e respiração curta. Sem lágrimas, estrelas ou frases prontas.

Encolher e tremer são reflexos do corpo. O que fazer depois continua sendo escolha dele.

### 3.5 O que ele aprende com a dor

**Quem causou.** O corpo sabe se o movimento era dele, da mão ou do outro. Isso é sensação de movimento, não conhecimento sobre o mundo.

**Aversão por ato**, separada do valor `Q`:

`A += 0,25 · w · (p − A)`, só quando `p > A`

- `w = exp(−idade/12 s)` para os últimos quatro atos dele, terminados ou não;
- `w = 0,15` quando a mão ou o outro causou.

O prazo após o término é necessário. Inflar termina quando ele começa a cair (`slime-mind.ps1:130-134`), antes de bater no chão. Sem o prazo, ele não ligaria uma coisa à outra.

| Dor de 0,6, seis vezes [C] | 1ª | 2ª | 3ª | 6ª |
|---|---|---|---|---|
| Causada pelo próprio ato | 0,13 | 0,23 | 0,31 | 0,46 |
| Causada pela mão | 0,02 | 0,04 | 0,07 | 0,12 |

**Peso na escolha:** `− min(0,35; 0,6·A)`. No modelo de linguagem, o corte fixo vira chance: aceita a sugestão com probabilidade `max(0,1; 1 − A)`.

**Esquecimento:** constante de 2 dias. Se doeu em dias diferentes, sobe até 14 dias.

**Desaprender:** cada vez que ele conclui o ato sem dor nos 12 s seguintes, `A × 0,7`. De 0,37, cai a 0,13 em três tentativas boas [C].

**Lugares e objetos:** a expectativa `V` guarda dor por região da tela, objeto, mão e outro corpo. Com dor, `V += 0,3·(p − V)`. Perto por 10 s sem dor, `V × 0,85`. Ao se aproximar, o receio sobe `0,3·V`, no máximo uma vez por minuto. Isso substitui a fuga pronta do liquidificador.

### 3.6 Bons incentivos

| Incentivo | Regra inicial | Por que não vira vício |
|---|---|---|
| **Necessidade aliviada** | já existe; incluir a dor na conta, com peso 1,3, igual ao do receio | compara com o que aconteceria parado |
| **Alívio da dor** | só a melhora **além** da natural, até 50% da dor daquele episódio | machucar-se e melhorar sempre dá saldo negativo |
| **Contato** | carinho vale `0,25 + 0,75 × falta de contato`, no lugar de +1 fixo | carinho repetido vale menos; a falta cresce em horas |
| **Entender algo** | se o erro ao prever o efeito de um ato cai, soma até 0,12 na escolha daquele ato e mata curiosidade | o que já é previsível para de render; o acaso puro quase não rende |
| **Conviver** | encostão suave de 2 s com o outro reduz um pouco a falta de contato | mesmo limite do carinho |

"Entender algo" usa o retorno previsto e o medido, que já existem (`slime-mind.cs:714-726`). Bastam duas médias do erro, uma rápida (0,4) e uma lenta (0,1), depois de quatro medições no mesmo contexto: `progresso = limitar(lenta − rápida; 0; 0,3)`.

**Evoluir.** O crescimento deve vir do que ele aprendeu a fazer bem: atos com retorno positivo firme, previsões que melhoraram e aversões superadas. Dor sofrida nunca soma. Isso corrige o D8.

### 3.7 Memória

- Só vira lembrança com `p ≥ 0,30`, com força `100·p`. Exemplos: "bati na parede e doeu", "o outro bateu em mim e doeu".
- `efeito` ganha o campo `dor`, com o **pico** durante o ato e nos 12 s seguintes. O modelo passa a ler "3 vezes: doeu".
- Se a mão ou o outro interferiu, a medida do ato é descartada.
- `como estou` ganha "meu corpo dói" com `P > 0,15`. Sem conselho e sem número.
- No sono, repetições já se juntam com contagem (`cerebro/assuntos.py:125-134`).

### 3.8 Como um percebe a dor do outro

1. Cada corpo publica quanto está **encolhido**, no décimo valor do seu espaço. Cabem 15 e são usados 9 (`slime-pair.ps1:59-77`).
2. O outro só percebe até 600 px, na mesma tela e acordado, regra que já existe (`slime-pair.ps1:144-148`).
3. O que ele guarda é o que viu: "vi o outro se encolher". Não recebe "o outro sente dor".
4. O eco é fraco: receio `+0,10 × convivência × encolhimento`, no máximo uma vez por minuto. Nunca vira dor própria. A convivência cresce com as horas juntos.
5. Encostar de leve faz a dor do outro passar mais rápido e reduz a falta de contato dos dois. Se um dia ficarem juntos depois de um tombo, terá sido descoberta deles.
6. Na batida, a culpa segue quem se movia: acima de 60% da velocidade de aproximação, "bati no outro"; no meio, "batemos um no outro".

Hoje não existe uma ação "ir até o outro". Sem ela, consolar só acontece por acaso. Ela entra na etapa 7.

### 3.9 Riscos e proteções

| Risco | Proteção |
|---|---|
| Ficar medroso ou parado | dor máxima cai a cerca de 0,18 em 1 min; aversão pesa no máximo 0,35; sem dor nem receio, 1 em 20 escolhas experimenta o ato mais evitado |
| Arrasto normal doer | limiares de velocidade; metade da dor enquanto na mão; quedas de até 250 px não doem |
| Descer de uma janela doer sem escolha dele | subir e descer é sorteio (`slime-body.ps1:141-145`), e a queda pode passar de 800 px. Aplicar o preparo de 0,4 e, depois, tornar isso uma escolha da mente |
| Janela fechar sob ele | conta como queda comum, com teto de 0,30, e ensina só o lugar |
| Buscar dor para ter alívio | alívio limitado a metade da dor e só além da melhora natural |
| Uso cruel | dor não rende ponto, fala, som novo nem crescimento. Após soma de 2,0 causada pela mão em 10 min, o corpo fica dormente: deixa de reagir e de aprender até descansar |
| Aprender em momento injusto | reunião, silêncio, escondido e suspensão não ensinam dor |
| Números ruins | a etapa 2 só registra, sem afetar nada |
| Vidas atuais | chaves novas opcionais. Os valores negativos antigos não devem ser apagados sem decisão do dono |

---

## 4. Etapas

Cada etapa funciona sozinha e pode ser entregue separada.

### Etapa 1. Dar o crédito certo ao que já existe

Corrige D1 a D6 e D8, sem criar dor.

- **Arquivos:** `slime-mind.cs`, `slime-context.ps1`, `slime-pair.ps1`, `cerebro/__main__.py`.
- **Mudanças:**
  - arremesso e cutucões ensinam o lugar e o receio; no ato, só 15% do castigo atual;
  - carinho depois de um castigo também conta;
  - ação sugerida pelo modelo recebe o próprio crédito;
  - pegar o Slime descarta a medida em curso;
  - o corte fixo de −0,25 vira chance;
  - culpa da batida por velocidade;
  - força do episódio repassada;
  - `Learned` conta só valores positivos.
- **Testes:**
  - `Test-Mind`: após um arremesso, o valor do ato cai no máximo 0,10; carinho em seguida o aumenta; dez arremessos não mudam `Learned`; a checagem "bem tratado dança ao menos 2x mais" continua passando.
  - `Test-Context`: arremesso no meio da dança não envia `efeito`.
  - `Test-Pair`: com o segundo em movimento e o primeiro parado, a culpa é do segundo.
  - `test_ligacao.py`: episódio com força 60 sobrevive ao corte; um sem força, não.

### Etapa 2. Sentir sem consequência

Calcula `e`, `p` e `P` e registra só números e origem, por alguns dias de uso.

- **Arquivos:** novo `slime-pain.cs` e carga em `slime-mind.ps1`; pontos de entrada em `slime.ps1` (parede, teto, sacudida, cutucão), `slime-play.ps1` (chão) e `slime-pair.ps1`.
- **Testes:** novo `Test-Pain`: pulo e queda de 250 px dão 0; queda de 800 px dá entre 0,4 e 0,55; 12 leves diminuem; 12 fortes não passam de 1,5 vez; os tempos de 3.3 batem.
- **Critério para seguir:** em uso comum, quase nenhum arrasto normal passa de 0,10.

### Etapa 3. A dor aparece no corpo e na memória

- **Arquivos:** `slime-mind.cs`, `slime.ps1`, `slime-play.ps1`, `slime-life.cs`, `slime-context.ps1`, `cerebro/assuntos.py`.
- **Testes:** `Test-Mind`: com dor, atos agitados são menos escolhidos, e a diferença some em 5 min. `Test-Expression`: o corpo baixa e volta. `test_assuntos.py`: `dor` vira "doeu"; abaixo de 0,30 não vira lembrança.

### Etapa 4. A dor ensina e pode ser desaprendida

Aversão por ato, expectativa por lugar e objeto, e fim da fuga pronta do liquidificador.

- **Arquivos:** `slime-pain.cs`, `slime-mind.cs`, `slime-context.ps1`, `slime-play.ps1`, `slime-body.ps1`.
- **Testes:** um ato que sempre machuca cai em relação ao controle, mas ainda aparece; depois que para de machucar, volta a pelo menos 80% do controle; dor causada pela mão quase não muda o ato; salvar e abrir preserva tudo; arquivo antigo abre normalmente. Simulação de 8 h com maus-tratos: ele continua agindo e a pausa não passa de 85% do tempo.

### Etapa 5. Alívio e contato como bons incentivos

- **Arquivos:** `slime-mind.cs`, `slime-pain.cs`, `slime.ps1`.
- **Testes:** um agente que pode se machucar e se aliviar não aprende a se machucar; carinho com falta de contato vale mais que o décimo seguido; ficar parado com dor rende mais que pular.

### Etapa 6. Entender algo como incentivo, e evolução por competência

- **Arquivos:** `slime-mind.cs`.
- **Testes:** ato de efeito fixo rende e depois para de render; ato sorteado rende menos que um que se aprende; estágio não avança por dor.

### Etapa 7. Perceber o outro

- **Arquivos:** `slime-pair.ps1`, `slime-context.ps1`, `slime-pain.cs`, `cerebro/espontaneo.py` (ação "ir até o outro corpo").
- **Testes:** `Test-Pair`: encolhimento visível a 500 px e não a 700; o eco nunca cria dor; encostar de leve acelera a melhora; os dois arquivos de vida continuam separados.

### O que eu deixaria de fora

- Ferimento permanente, doença ou morte por dor.
- Dor como entrada da rede neural: muda o formato e exige novo treino. Rever depois da etapa 6.
- Efeito da fome sobre a dor.
- Dor por palavras no chat: exigiria o modelo julgar a intenção da pessoa, com muito erro.
- Barra ou número de dor na tela: transformaria a dor em jogo.
- Usar o Claude para isso. Tudo é local e sem custo por chamada.

---

## 5. Perguntas ao dono

1. **Liquidificador e prensa ficam?** Com dor real, viram instrumentos de machucar, e já destoam de "nada de jogos para o usuário". Recomendo retirar os dois.
2. **Eles podem passar a ter receio da sua mão?** Recomendo que sim, sempre reversível com contato bom.
3. **O que "evoluir" deve mudar de forma visível?** Recomendo começar por movimentos melhores e escolhas mais certeiras, sem mudar a aparência.
4. **O que fazer com os valores negativos já aprendidos de forma injusta?** Recomendo reduzi-los à metade uma única vez, com cópia de segurança. A alternativa é deixar o tempo apagar.
