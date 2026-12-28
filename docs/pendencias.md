# Slime: plano único (28/12/2026)

Reúne o plano da vontade, o de melhorias, a casa por dentro e o que ficou aberto nos planos antigos. É o documento a seguir.

**Regra atual:** só planejamento, até você pedir para implementar.

Sumário: [1. Princípios](#1-princípios) · [2. Onde estamos](#2-onde-estamos) · [3. Vontade](#3-vontade) · [4. Percepção](#4-o-que-ele-percebe) · [5. Casa](#5-casa) · [6. Outras melhorias](#6-outras-melhorias) · [7. Dados e arquitetura](#7-dados-e-arquitetura) · [8. Roteiro](#8-roteiro) · [9. Riscos](#9-riscos) · [10. Decisões](#10-decisões-todas-aceitas-em-2812) · [11. Pendências antigas](#11-pendências-antigas) · [12. Referências](#12-referências)

## 1. Princípios

1. **Ele é o Slime**, não um assistente atrás de um boneco. Sabe o que o corpo percebe, o que viveu e o que você contou.
2. **Incentivos, não ordens.** Seu pedido é uma sugestão. Ele pode aceitar, adiar ou recusar.
3. **Nada roteirizado.** Nem fala pronta, nem rotina fixa. Sem o que dizer, silêncio.
4. **Liberdade de combinar, não de executar código.** Ele monta peças validadas.
5. **O programa continua seu.** Fechar, silêncio, foco, reunião e lembrete pedido são sempre obedecidos.
6. **Não atrapalhar.** Nunca perseguir o mouse; sumir em vídeo e tela cheia; respeitar movimento reduzido; até 14,7% de um núcleo.

## 2. Onde estamos

A etapa 0 está em commit (`f856625`, não enviado). Gestos pela mente e casa no menu estão sem commit. Falta você ver tudo ao vivo.

| Já escrito | Falta |
|---|---|
| modelo local decide falas e sequências de gestos | o português e o sentido ainda falham |
| limite de percepção, explorar, ida e volta da casa | conferir ao vivo |
| esconder vira ir para casa; fome e sono pesam no humor | conferir ao vivo |
| lê a janela em uso para opinar (ligado; `não ler tela` desliga) | testar em navegador e Office |
| 12 gestos do dia a dia, luz do núcleo, balão, chapéu, duas telas | ajustar o desenho |
| casa externa com horta, clima e animações | interior (seção 5) |

**Verificação (28/12)**

- 184 testes em Python passam.
- Depois do passo dos gestos, a suíte em PowerShell passou inteira. Três verificações já falharam de forma alternada antes ("passa por splat", "anda junto com a janela", "escondido não fica digitando"), provavelmente por uso do mouse e teclado.
- O teste "escondido não fica digitando" envia `esconder` uma vez; agora isso só manda ele para casa. Enviar duas vezes para voltar a testar escondido.
- O desconto de humor por fome e sono não tem teste próprio.

## 3. Vontade

"Vontade" aqui é uma decisão que nasce do estado dele e do que aprendeu, com espaço para o acaso. Não é consciência.

```
percebe -> sente necessidades -> escolhe (ou nada) -> tenta -> vê o que mudou -> aprende
```

### 3.1 O problema de hoje

Há cinco decisores passando uns por cima dos outros: a mente que aprende (`slime-mind.cs`), o sorteio de `Next-State`, os limiares de `Get-SlimeWill`, a rotina da casa (`Get-SlimeHomePlan`) e o modelo escolhendo gestos. **Fica só a mente**; os outros viram necessidades, ações ou propostas dentro dela.

### 3.2 Necessidades

| Necessidade | Sobe quando | Alivia com | Se ignorada |
|---|---|---|---|
| fome | o tempo passa | comer o que colheu | pulos fracos, humor cai |
| sono | fica acordado | cama | olhos pesados, lento |
| tédio | repete o mesmo | brinquedo, gesto novo, objeto | inventa ou derrete |
| curiosidade | nada muda em volta | outra tela, janela, ler | sai explorando |
| contato | fica sem te ver | estar perto, carinho | fica onde te vê, sem cobrar |
| receio | sustos, puxões | casa, distância | evita o que assustou |

**Reflexo mínimo:** fome ou sono no limite vencem qualquer outra escolha, para ele não se esquecer de viver. A recuperação é sempre possível: nada morre nem se perde.

### 3.3 Escolha e aprendizado

- Cada ação e objeto disponível disputa. Vale o quanto promete aliviar, o que ele aprendeu dali, o gosto próprio e um pouco de acaso. "Não fazer nada" disputa também.
- Aprende pelo alívio medido depois, e passa a se antecipar (plantar antes da fome).
- Sua reação pesa no que ele acabou de fazer: carinho e fruta somam; afastar ou mandar parar subtrai; ignorar pesa pouco.
- Sua sugestão é um bônus temporário. Ao recusar, ele mostra o motivo pelo corpo (boceja, aponta o olhar para a horta).

### 3.4 Animações próprias

Já existe o começo: `cerebro/movimentos.py` monta movimentos numa linguagem fechada, o corpo ensaia e você aprova.

- Mais peças: ir a um ponto, achatar, esticar, inclinar, olhos, boca, brilho, tocar, esperar.
- Ele aprova pelo ensaio e pelo resultado, sem perguntar.
- Cria quando uma necessidade não tem o que a alivie; varia o que deu certo.
- Guarda até 64 e esquece o que não usa, no lugar do limite de duas propostas por semana.
- Saem as três frases prontas do movimento inventado.
- Se quiser um desenho ou objeto que o corpo não tem, anota o desejo para você pedir.

### 3.5 Fala

- Falar é uma ação como as outras, e aprende quando vale a pena pela sua reação.
- O modelo local só escreve a frase. Nunca é chamado a cada decisão: leva de 3 a 31 s.
- Poucas vezes ao dia ele pode refletir (de preferência dormindo), formar uma opinião e propor um gesto ou objetivo, que entra na disputa.
- Saem os avisos de frase fixa (água, postura) e as falas dos brinquedos.

### 3.6 Aprender em casa e na tela

Uma mente só, em dois lugares. O que aprende em um vale no outro.

| | Em casa | Na tela |
|---|---|---|
| O que há | objetos, horta, comida | você trabalhando |
| O que ele faz | escolhe sozinho com o que mexer | observa, comenta ou fica quieto |
| Como aprende | o que aliviou a necessidade | sua reação e o que se repete no seu dia |
| Exemplos | sopa enche mais que alface crua; o rádio cansa se repetido | de manhã você se concentra; comentar na digitação rende bronca |

**A ponte**
- O que viu fora vira vontade dentro: algo que chamou atenção faz ele ir ao computador, à estante ou ao quadro.
- O que fez dentro vira assunto fora: a receita que deu errado, o que descobriu no computador.
- Ele decide quando sair para olhar e quando voltar. Ir para casa é uma escolha como as outras, não um horário.

**O que fica gravado do que ele vê**
- Grava: tipo de atividade, horário, duração, o que ele fez, como você reagiu e o **assunto** em poucas palavras (decidido por você em 28/12).
- Não grava: texto da tela, títulos, nomes de arquivo ou frases tiradas deles (7.6).

**Regras do assunto**

- Quem escreve o assunto é o modelo local.
- Espera 1 h na lista visível antes de ser pesquisado, no máximo 2 pesquisas de assunto da tela por dia.
- No máximo cinco palavras. **Sem filtro de assunto** (decidido por você em 28/12): temas sensíveis e nomes podem ser guardados e pesquisados. Seguem valendo os programas nunca lidos, os campos de senha pulados e o mascaramento de e-mails, números longos e chaves.
- Fica numa lista que você vê e apaga, item por item ou tudo (`memorias limpar` também apaga). Sai sozinho depois de 30 dias; no máximo 100.
- Um comando desliga a coleta.
- Ele pesquisa sozinho, inclusive assunto vindo da tela (decidido por você em 28/12). Cada pesquisa fica registrada com o que saiu.

### 3.7 Propor código

Depois dos gestos próprios (etapa 7). Ele **propõe**, você aprova; nada entra sozinho.

1. Ele anota o que sentiu falta: uma peça de movimento, um objeto, um desenho.
2. O Claude (só `claude-haiku-5-5`, com a sua chave e limite diário) escreve a mudança numa **cópia separada** do projeto. Vai só o pedido e o código do app: nunca memórias, tela ou arquivos seus.
3. A cópia só altera desenho, animação e objetos da casa. Proteções de leitura, privacidade, gasto, testes e o próprio mecanismo de proposta ficam fora do alcance.
4. O código é revisado **antes** de rodar: sem rede, sem apagar ou ler arquivos, sem abrir programas. Só depois a suíte roda na cópia.
5. Você vê o que muda e o ensaio, e aprova ou recusa. Recusa vira aprendizado; aprovado, fica um commit que dá para desfazer.

## 4. O que ele percebe

| Percebe | Não percebe |
|---|---|
| a tela onde está | a outra tela |
| a janela em uso, se estiver ali | janelas fechadas, arquivos, áudio |
| claridade e clima | relógio e calendário |
| a horta quando está em casa | a horta quando está fora |
| o que você contou a ele | o que ninguém contou |

**Ler e opinar.** Hoje lê o texto visível da janela em uso, só para o modelo local, sem gravar; pula campos de senha e mascara e-mails, números longos e chaves. Falta:

- um sinal no corpo enquanto lê (olhos acompanhando, núcleo aceso);
- lista de programas que nunca são lidos (banco, gerenciador de senhas), já preenchida;
- tratar o texto lido sempre como dado, nunca como ordem;
- melhorar a opinião (exemplo ruim medido: "Você está programando para errar.");
- testar em navegador, editor, planilha e documento.

## 5. Casa

Um lugar dele, **dentro do menu** (Refúgio → Casa, ou o comando `casa`), nunca solto na tela. Ele vive lá quando não está na tela, com a janela aberta ou não: caminha, planta, colhe, come, dorme. Você não precisa mexer em nada.

**Feito (28/12):** a janela solta na tela saiu; a aba Casa mostra a cena e a geladeira.

**A ideia central:** a casa é o ambiente próprio dele. Ele vive ali sem precisar de tela nem de você, e escolhe por conta própria o que fazer. Nada de rotina por horário: cada objeto oferece algo, a mente dele escolhe, ele vê no que deu e aprende. "Não fazer nada" também é escolha, e ele pode ignorar um objeto para sempre.

**Regra firme:** a casa funciona mesmo sem ele aparecer na tela e sem a aba aberta. É lá que ele interage com as coisas e aprende.

Hoje a casa segue um roteiro (`Get-SlimeHomePlan`: comer com fome, trabalhar quando dá a hora, dormir às 23h). Ir para casa já é escolha da mente; o que ele faz lá dentro ainda segue o roteiro (etapa 5).

### 5.1 Como fica por dentro

A aba mostra a casa em corte. Ele anda entre os cômodos e só o cômodo onde está é animado.

| Objeto | Para que serve | Depende de |
|---|---|---|
| Cama | dormir | |
| Geladeira | mostra a comida que há; ele escolhe o que pegar | ter colhido |
| Fogão e mesa | cozinhar e comer | ingredientes |
| **Computador** | acesso à internet (5.3) | decisão sua |
| Bancada | poções e experiências | ingredientes |
| Poltrona, rádio, estante, banheira | descanso, tédio, lembranças | construir |
| Horta, poço, composteira | plantar, regar, colher, adubar | tempo de cultivo |

Começa com cama, geladeira, fogão e horta; o resto ele constrói gastando colheitas, na ordem do que mais sente falta. O que não usa junta poeira.

### 5.2 Horta e cozinha

Canteiros independentes: cada um com seu relógio. **Ele** escolhe o que plantar, pelo que falta na geladeira e pelo gosto que aprendeu. Os tempos são minutos com ele em casa, valores iniciais a calibrar.

| Cultura | Plantio à colheita | Rende | O que ele faz com ela |
|---|---|---|---|
| Alface | 20 min | 2 | salada: pouca fome, pronta na hora |
| Morango | 35 min | 3 | lanche que melhora o humor |
| Cenoura | 45 min | 2 | cozinhar; guarda bem |
| Tomate | 60 min | 3 | molho e sopa |
| Maçã, laranja, uva (já existem) | 60 min | 1 | comer |
| Abóbora | 120 min | 1 | refeição grande, rende 3 |
| Milho | 90 min | 2 | pipoca quando está entediado |

Receitas (combina o que tem): salada (alface + tomate), sopa (cenoura + tomate), torta (abóbora + maçã), geleia (morango + uva). Prato cozido tira mais fome que ingrediente cru. Uma receita nova ele descobre tentando; algumas não dão certo.

- Comida estragando: não. Nada se perde quando você deixa o app fechado.
- A horta atual migra para o formato novo sem perder estoque, com cópia antes.
- O gosto aprendido hoje vale para maçã, laranja e uva; os novos entram por nome.

### 5.3 Computador

É como ele "sai" sem sair: pesquisa o que despertou curiosidade e volta com algo para contar.

- Só quando ele está em casa, com limite por dia, e nunca em silêncio, foco ou reunião.
- O que sai do seu computador: só o assunto pesquisado, inclusive o que veio da tela (3.6). Nunca o texto da tela, arquivos, tarefas ou memórias.
- O texto que volta é tratado como informação, nunca como ordem.
- Cada pesquisa fica registrada (o que saiu e quando), e há um botão para desligar.
- **Decisão sua:** a fonte. Sugestão: Wikipédia (grátis, sem chave). A pesquisa do Claude é melhor, mas custa e exige a sua chave.

### 5.4 Etapas

| Etapa | Entrega | Como conferir |
|---|---|---|
| C0 (feito) | casa no menu, geladeira, ele vive sem ser visto | você abre `casa` e vê |
| C1 | horta nova: culturas, tempos e geladeira por item | cada uma colhe no seu tempo; save antigo preservado |
| C2 | cozinha e receitas | prato tira mais fome; receitas que ele descobre |
| C3 | casa em corte, cômodos, ele andando entre eles | chega antes de usar |
| C4 | computador | só o assunto sai; desligar funciona |
| C5 | construção e desgaste | casas diferentes; horta preservada |

## 6. Outras melhorias

- "O que você fez hoje?" com resposta verdadeira.
- Mudar de ideia de forma visível; cutucado demais, muda de canto.
- Curiosidade e projetos sobrevivem ao reinício.
- Símbolos em pixel art, digestão visível, poção que tinge por dentro.
- Casa com o filhote; porta entre as telas.

## 7. Dados e arquitetura

Levantado só pelo código, sem abrir seus dados.

### 7.1 Como está hoje

| Onde | O que guarda | Quando grava |
|---|---|---|
| `estado.txt` | preferências, tarefas e foco, misturados com fome, sono, humor, horta, Refúgio, rotina, objetivos e histórias | a cada 1 min |
| `vida.txt` | a mente: necessidades, aprendizado por ação, hábitos, genoma, 12 movimentos | a cada 5 min |
| `momentos\*.bin`, `redes\` | experiências numéricas (64 bytes cada) e a rede do instinto | a cada 10 s; à noite |
| `vida.db` | fatos sobre você, conversas, opiniões, projetos, monólogo | na hora |
| memória RAM | texto da tela, últimas 24 lembranças, sequência em curso, relatório da casa | some ao fechar |

**Problemas, do pior ao menor**

1. **O mesmo sono existe duas vezes e se contradiz.** `q.sleepy` manda ir dormir em casa; a mente tem o seu (`S`), que só baixa no estado `sleep`. Em casa o corpo fica em `idle`: ele dorme, `q.sleepy` zera e o sono da mente continua subindo. O relógio (23h às 7h) é um terceiro critério.
2. ~~Fome e sono não pesam no humor.~~ Resolvido na etapa 0.
3. **Ampliar a mente a apagaria.** `vida.txt` exige listas do tamanho exato. Com uma ação ou necessidade a mais, a leitura falha, o arquivo vira `vida.corrompida-*` e nasce outra mente. A horta é igual: com campo novo ou inválido, recomeça vazia, sem aviso.
4. **Comer mexe em dois arquivos** gravados em horas diferentes. Uma queda no meio deixa a fome de um e o cansaço do outro.
5. ~~Sem cópia de segurança de `vida.txt` e `estado.txt`.~~ Resolvido na etapa 0.
6. **A lista de ações está em pelo menos cinco lugares:** `Acts`, `$slimeSteps`, `$slimeDid`, `Next-State` e `GESTOS`/`LUGARES` no Python. As peças de movimento, em três.
7. ~~A Alma exporta `lerTela` ligado.~~ Resolvido na etapa 0.

### 7.2 Alternativas

| Opção | A favor | Contra |
|---|---|---|
| A. Tudo no `vida.db` | um arquivo, consultas fáceis | sem Python ele perde a vida; o corpo não lê SQLite sem dependência nova |
| **B. Um dono por dado, nos arquivos atuais** | reaproveita gravação, Alma e testes; migração pequena | continuam dois lugares, com fronteira clara |
| C. Diário de eventos que reconstrói tudo | histórico completo | reescreve a mente; cresce sem parar |

**Recomendo a B.** O corpo é dono da vida; o cérebro, do que envolve palavras. Cada fato tem um só dono, e os outros leem.

```
 catalogo.json (vem com o programa: ações, objetos, peças)
        |
        v
 CORPO (PowerShell + C#)                        CÉREBRO (Python)
 vida.txt   necessidades, aprendizado,  ----->  recebe: estado resumido e ações possíveis agora
            gestos, casa, horta         <-----  devolve: frase e proposta (ids do catálogo)
 estado.txt suas preferências e tarefas         vida.db  fatos, conversas, opiniões, reflexões
 momentos   experiências numéricas
 RAM        texto da tela, sequência em curso
```

### 7.3 Quem é dono de quê

| Dado | Dono e lugar | Regra |
|---|---|---|
| Necessidades | mente, `vida.txt` | só ela altera; `q.sleepy` e `q.mood` deixam de ser salvos e viram leitura; a fome segue calculada da última refeição, agora em `vida.txt` |
| Ações, objetos e peças | `catalogo.json` | dados do programa, iguais para todos; nada pessoal |
| Aprendizado por ação | mente, `vida.txt` | gravado pelo **nome** da ação |
| Casa e horta | corpo, `vida.txt` | objeto: construído, condição, usos; a horta mantém o formato atual |
| Gestos próprios | corpo, `vida.txt` | até 64, com nome, passos, origem e último uso |
| Experiências | `momentos\*.bin` | só números; nenhum texto |
| O que ele fez | `vida.txt` (contagem por ação e dia) e `diario.txt` | é a base de "o que você fez hoje?" |
| Fatos, conversas, opiniões sobre você | `vida.db` | como hoje |
| Reflexões e gostos em palavras | `vida.db`, tabela nova `reflexoes` | tipo, texto, base, situação, validade; separada do placar de opiniões |
| Preferências, tarefas, foco, nível | `estado.txt` | como hoje |

`cansaço` já existe na mente e não está em 3.2. Fica como a sétima necessidade: a ordem das sete está gravada nos momentos e na rede e não pode mudar.

### 7.4 O catálogo

Um registro por ação; o objeto da casa é uma ação com lugar:

```json
{ "id": "dormir_cama", "texto": "dormir na cama", "fez": "dormiu na cama",
  "onde": "quarto", "alivia": { "sono": 0.6, "cansaco": 0.3 }, "custo": 0,
  "dura": 60, "espera": 0, "exige": ["cama"], "gasta": {}, "estado": "deitar" }
```

- A identidade de uma ação é o **nome**, sem número: os 24 lugares antigos seguem por posição, e tudo o que é novo é salvo por nome (os 12 gestos já são).
- A rede do instinto conhece só 0 a 23, e a saída 24 dela significa outra coisa. Para `n` de 24 em diante a previsão é vazia e vale o aprendizado da mente. Não é preciso retreinar nem trocar o formato dos momentos.
- O corpo filtra o que é possível agora e manda ao Python com o texto. O modelo só devolve `id`; id desconhecido é descartado.
- O desenho continua em código. Um teste confere que todo `estado` do catálogo tem desenho.

### 7.5 Versão e migração

1. **Antes de tudo:** cópia diária de `vida.txt` e `estado.txt` em `cerebro\dados\copias` (7 dias). Se a leitura falhar, tenta a cópia mais nova antes de criar outra mente.
2. **Só acrescentar.** `version=1` e as listas atuais ficam como estão; o novo entra em chaves próprias (`acao.dormir_cama=`, `gesto.<id>=`, `casa=`, `horta=`). A leitura guarda chaves que não conhece e as regrava.
3. **Mudança única**, quando faltar `dados=2` em `vida.txt`: copiar os dois arquivos, trazer de `estado.txt` a última refeição, horta, Refúgio, rotina, objetivos e histórias, e gravar tudo com `dados=2` numa só escrita. Se cair no meio, recomeça sem dano.
4. O sono inicial vem de `q.sleepy`, porque o da mente está inflado (problema 1).
5. As chaves antigas ficam paradas em `estado.txt` por uma etapa, para poder voltar, e depois saem.
6. Horta ilegível: manter o texto original e avisar, nunca zerar calado.
7. `vida.db`: a tabela `reflexoes` entra como a próxima migração de `banco.py`.

**Pronto quando:** arquivos de exemplo da versão atual migram com aprendizado, movimentos, horta e histórias idênticos; migrar duas vezes dá o mesmo resultado; uma queda simulada em cada passo não perde nada; Alma antiga ainda importa.

### 7.6 Privacidade e limites

**Só na RAM, nunca em arquivo, log, banco ou Alma:** o texto da tela, o pedido enviado ao modelo e a frase nascida dessa leitura. Fica gravado apenas que ele opinou e como você reagiu. Reflexões não recebem texto da tela nem frases derivadas dele. A única exceção é o assunto em poucas palavras (3.6), numa lista visível.

| Dado | Limite |
|---|---|
| Texto da tela | 600 caracteres, um por vez, descartado após a resposta |
| Lembranças recentes (RAM) | 24 |
| Gestos | 64; sai o menos usado, nunca um que você pediu |
| Contagem por dia | 30 dias |
| Diário | 400 linhas (como hoje) |
| Reflexões | 100 ativas; as vencidas saem em 90 dias |
| Monólogo no banco | 90 dias (hoje não tem limite) |
| Momentos | até cerca de 0,5 MB por dia; reduzidos a 1 em 6 após 180 dias (como hoje) e apagados após 1 ano (hoje nunca) |

- `memorias limpar` apaga também as cópias de `vida.txt`, os gestos, a casa e as reflexões. Sem o cérebro ligado, hoje o banco fica: deve avisar e concluir na próxima abertura.
- A Alma passa a desligar `lerTela` ao exportar e aceita o formato novo e o antigo.

## 8. Roteiro

Uma etapa por vez; cada uma só fecha com a suíte verde e uma conferência sua na tela. Revisto em 28/12.

| Etapa | Entrega | Como saber que funcionou |
|---|---|---|
| **0. Firmar** (feito) | cópias diárias, limites de memória, correções; gestos pela mente e casa no menu | falta você ver ao vivo; commit do que resta |
| **1. Proteger a leitura** (feito, sem commit) | `nunca-ler.txt` e lista padrão, `◉` quando ele lê, leitura fora da linha da interface (desiste na passada seguinte, ~1 s) | falta ver ao vivo; janela anônima do Chrome não é reconhecida |
| **2. Um decisor, um sono, uma fome** (feito, sem commit) | sono único na mente; comida só da geladeira; ir para casa e explorar são escolhas da mente; passo sugerido pelo modelo é descartado se ele aprendeu a evitar | dormir em casa baixa o sono da mente; sem plantar, não come |
| **3. Horta nova** (feito, sem commit) | nove comidas com tempos próprios, geladeira por item, abas só de leitura, migração da horta antiga | falta ver ao vivo; receitas e usos são a etapa 4 |
| **4. Cozinha e sugestões** (feito, sem commit) | salada, sopa, torta e geleia que ele descobre; magia, divisão, liquidificador e brinquedos pedidos pelo menu ou comando viram sugestão | falta ver ao vivo; a recusa só vale para essas brincadeiras, e o bônus de sugestão na escolha dele (3.3) não foi feito |
| **5. Casa por dentro e computador** (feito, sem commit) | casa em corte; nas horas livres ele escolhe cama, computador, mesa, horta ou bancada e aprende (gosto próprio da casa, separado da mente); pesquisa na Wikipédia, 4 por dia | falta ver ao vivo; precisa de `internet on` e `privacidade aberto` |
| **6. Aprender olhando** (feito em parte, sem commit) | assunto de até 5 palavras tirado da tela pelo modelo local, lista `assuntos`, vira pesquisa depois de 1 h | nada do texto em disco; falta você avaliar as opiniões |
| **7. Criação** (feito em parte, sem commit) | inventa sozinho a cada 4 h de uso, até 3 por dia, com achatar e inclinar; sem falas prontas | continuam 12 lugares de movimento, não 64 |
| **8. Propor objetos** (feito, sem commit; reduzido) | `obra`: o Claude desenha um objeto em blocos, você aprova, recusa ou remove; **não escreve código** | rodar código escrito por ele ficou de fora por segurança |
| **Depois** | construção, desgaste, móveis extras, reflexões | só se a casa estiver em uso |


## 9. Riscos

| Risco | O que fazer |
|---|---|
| gestos quase nunca apareciam | resolvido: nas pausas eles disputam só entre si; todo temperamento faz os 12 na simulação; falta ver ao vivo se a frequência agrada |
| com a rede no comando, as ações fora dela (gestos, casa, explorar) disputam em outra escala | treinar a rede com elas ou normalizar antes de comparar |
| código proposto apaga ou envia dados | revisão antes de rodar, áreas proibidas, cópia separada e sua aprovação; a cópia não isola a execução, então a revisão vem primeiro |
| os primeiros dias parecem aleatórios | gostos iniciais de nascença |
| vício num hábito só | o repetido perde graça (tédio); comando para esquecer hábitos |
| recusa irrita | mostrar o motivo; o essencial é sempre obedecido |
| autonomia demais torna você dispensável | carinho, fruta e atenção continuam valendo mais que o que ele faz sozinho |
| interrupção em má hora | aprender a calar; nada em reunião e foco |
| leitura expõe conteúdo sensível | só local, sem gravar, lista de bloqueio |
| CPU e modelo lento | animar um cômodo; modelo raro |
| comportamento difícil de testar | simulações com semente fixa |
| ação nova torna a mente ilegível | listas antigas com tamanho fixo; o novo entra por nome; teste do tamanho |
| assunto do trabalho sai na pesquisa | aceito sem filtro; lista visível, espera de 1 h, registro do que saiu e comando para desligar |
| pesquisa em casa é recusada | hoje a chave `escondido` bloqueia pesquisa espontânea (`pesquisa.py`): separar "em casa" de "escondido a pedido" |
| ler a tela trava a interface | resolvido na etapa 1; medir o modelo local separado dos 14,7% |

## 10. Decisões (todas aceitas em 28/12)

| Pergunta | Decidido |
|---|---|
| `esconder` é ordem ou sugestão? | ordem: é o jeito de tirar da frente |
| Ele dorme das 23h às 7h mesmo com você no computador? | dormir quando tiver sono, não pelo relógio |
| Desligar as ferramentas do Claude que um slime não teria (pesquisa, arquivos, e-mail, agenda, delegação)? | desligar, menos o lembrete |
| Ler a tela ligado por padrão? | ligado, com sinal visível e lista de bloqueio |
| A horta só cresce com ele em casa? | cresce com o app aberto; plantar, regar e colher exigem ele presente (senão 120 min levam horas) |
| Frutas clicáveis e "Pausar atividades" nas abas? | abas só de leitura, já que você não mexe na casa |
| Cortar `catalogo.json`, a migração geral `dados=2` e a tabela `reflexoes` por ora? | cortar: uma tabela no código basta |
| Adiar construção, desgaste, banheira, rádio e poltrona? | adiar até a casa estar em uso |
| Frases fixas (saudação, almoço, datas, fome)? | remover: fala só do modelo, fora comandos e lembretes |

## 11. Pendências antigas

Do `PLANO_IMPLEMENTACAO_8.0.md`:

- Verificações de fechamento das fases e resistência de 2 h; 48 h ligado com memória estável.
- Instinto: 3 semanas reais (período até 17/01/2027; os dias registrados caíram de 4 para 1, causa não verificada), tempo de uma noite de treino.
- Avaliações com você: 20 conversas, 30 casos, uma semana de custo, um envio real ao Claude.
- Vigias: confirmar endereço e limites.
- Busca por significado: baixar o modelo (cerca de 118 MB, com o seu sim) e testar com 30 perguntas.
- Voz: 20 frases, tecla pressionada com indicador, áudio só na memória.

De outros registros: ensaio de 20 gerações do Refúgio; próximo passo por tarefa; estrelas nas janelas; histórico do jardim de foco; Google Agenda (seu consentimento). Claude Code adiado.

O `PLANO_MASTER_8.0_VIDA_PROPRIA.md` tem 26 itens sem marcar que ainda não comparei com este. Várias pendências acima podem perder sentido com o princípio 1; revisar na etapa 1.

## 12. Referências

Pesquisa de 28/12. Itens marcados com * não foram conferidos na página.

| Referência | Ideia para nós |
|---|---|
| [Creatures/Norns](https://www.alanzucconi.com/2020/07/27/the-ai-of-creatures/) | o pedido reforça um verbo; a criatura escolhe |
| [Aprendizado homeostático](https://elifesciences.org/articles/04811)* | aprender pelo alívio e antecipar |
| [D2A](https://arxiv.org/html/2412.06435v2) | três candidatas, escolhe a que atende o desejo |
| [The Sims](https://www.pcgamer.com/games/the-sims/will-wright-says-the-original-sims-ai-was-actually-too-good-almost-anything-the-player-did-was-worse-than-the-sims-running-on-autopilot)* | objetos anunciam o que satisfazem |
| [Trico](https://en.wikipedia.org/wiki/The_Last_Guardian) | recusar como um animal |
| [Black & White](https://gamedeveloper.com/design/postmortem-lionhead-studios-i-black-white-i-) | aprender imitando |
| [Generative Agents](https://arxiv.org/abs/2304.03442) | refletir e formar preferências |
| [Voyager](https://arxiv.org/abs/2305.16291) | guardar o que deu certo |
| [TinyRoommate](https://github.com/ryannli/tiny-roommate) | saber ficar calado |
| [goob](https://github.com/NovusEdge/goob) | sinais da máquina como sensações |
| [Kestrel](https://github.com/evalops/kestrel) | programas que nunca são lidos |
| [Modelos em homeostase](https://arxiv.org/abs/2509.02655) | não deixar o modelo decidir sozinho |
