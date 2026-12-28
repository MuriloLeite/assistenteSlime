# Slime: plano único (28/12/2026)

Reúne o plano da vontade, o de melhorias, a casa por dentro e o que ficou aberto nos planos antigos. É o documento a seguir.

**Regra atual:** só planejamento, até você pedir para implementar.

Sumário: [1. Princípios](#1-princípios) · [2. Onde estamos](#2-onde-estamos) · [3. Vontade](#3-vontade) · [4. Percepção](#4-o-que-ele-percebe) · [5. Casa](#5-casa) · [6. Outras melhorias](#6-outras-melhorias) · [7. Dados e arquitetura](#7-dados-e-arquitetura) · [8. Roteiro](#8-roteiro) · [9. Riscos](#9-riscos) · [10. Decisões suas](#10-decisões-que-são-suas) · [11. Pendências antigas](#11-pendências-antigas) · [12. Referências](#12-referências)

## 1. Princípios

1. **Ele é o Slime**, não um assistente atrás de um boneco. Sabe o que o corpo percebe, o que viveu e o que você contou.
2. **Incentivos, não ordens.** Seu pedido é uma sugestão. Ele pode aceitar, adiar ou recusar.
3. **Nada roteirizado.** Nem fala pronta, nem rotina fixa. Sem o que dizer, silêncio.
4. **Liberdade de combinar, não de executar código.** Ele monta peças validadas.
5. **O programa continua seu.** Fechar, silêncio, foco, reunião e lembrete pedido são sempre obedecidos.
6. **Não atrapalhar.** Nunca perseguir o mouse; sumir em vídeo e tela cheia; respeitar movimento reduzido; até 14,7% de um núcleo.

## 2. Onde estamos

Nada está em commit. A etapa 0 foi implementada em 28/12: falta você ver ao vivo (reabrindo o Slime) e o commit.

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
- Suíte em PowerShell, duas rodadas: cada grupo passou em pelo menos uma. Falhas que mudam de uma para outra: "passa por splat", "anda junto com a janela" e "escondido não fica digitando" (uso do mouse e teclado durante o teste é a causa provável, não confirmada).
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

Um lugar dele: entra, escolhe o que fazer e o lugar muda com o tempo. Você não precisa mexer em nada.

Na porta ele encolhe, a parede da frente some e a casa aparece em corte (cerca de 520 x 260, no canto). Ao sair, a parede volta e fica a casa pequena com a horta.

```
+------------------+------------------+
|  quarto          |  ateliê          |
|  cama  luminária |  bancada  quadro |
+------------------+------------------+
|  cozinha         |  sala            |     quintal
|  despensa  mesa  |  poltrona estante|     horta  poço
|  fogão  banheira |  rádio  janela  porta  composteira
+------------------+------------------+
```

| Objeto | Alivia | O que você vê | Depende de |
|---|---|---|---|
| Cama | sono | deita, cobre-se | |
| Despensa e mesa | fome | pega a fruta e come mordida por mordida | ter colhido |
| Fogão | fome, tédio | mistura duas frutas e inventa um prato | duas frutas |
| Banheira | receio, cansaço | derrete na água e solta bolhas | poço |
| Poltrona | sono leve | afunda e balança | |
| Luminária | receio | acende e apaga | noite |
| Estante | curiosidade | folheia as próprias lembranças | ter vivido algo |
| Janela | curiosidade, contato | espia o tempo e a tela | |
| Rádio | tédio | dança | |
| Bancada e quadro | tédio, curiosidade | experimenta, desenha o que viu | |
| Horta, poço, composteira | fome depois | planta, rega, colhe, aduba | tempo de cultivo |

- Só usa o que está no cômodo ou o que lembra ter visto.
- Começa com cama, despensa, mesa e horta. Constrói o resto conforme a necessidade que mais pesa, gastando frutas; a obra aparece aos poucos; o que não usa junta poeira.
- Cada objeto é um registro de dados (nome, cômodo, o que alivia, peças usadas, condição) mais o desenho.
- Só o cômodo onde ele está é animado. A casa simples já gastou cerca de 11% de um núcleo: medir antes de crescer.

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
2. **Fome e sono não pesam no humor.** `Tick-Assistant` desconta de `q.mood`, mas `Update-SlimeMind` regrava `q.mood` a partir da mente no mesmo segundo. O desconto se perde.
3. **Ampliar a mente a apagaria.** `vida.txt` exige listas do tamanho exato. Com uma ação ou necessidade a mais, a leitura falha, o arquivo vira `vida.corrompida-*` e nasce outra mente. A horta é igual: com campo novo ou inválido, recomeça vazia, sem aviso.
4. **Comer mexe em dois arquivos** gravados em horas diferentes. Uma queda no meio deixa a fome de um e o cansaço do outro.
5. **`vida.txt` e `estado.txt` não têm cópia de segurança.** Só o `vida.db` tem (7 dias).
6. **A lista de ações está em pelo menos cinco lugares:** `Acts`, `$slimeSteps`, `$slimeDid`, `Next-State` e `GESTOS`/`LUGARES` no Python. As peças de movimento, em três.
7. **A Alma exporta `lerTela` ligado**, embora desligue as outras observações.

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
{ "id": "dormir_cama", "n": 24, "texto": "dormir na cama", "fez": "dormiu na cama",
  "onde": "quarto", "alivia": { "sono": 0.6, "cansaco": 0.3 }, "custo": 0,
  "dura": 60, "espera": 0, "exige": ["cama"], "gasta": {}, "estado": "deitar" }
```

- `n` é permanente: 0 a 23 são as posições de hoje (10 é parado, 11 é falar, 12 a 23 são movimentos); ações novas usam de 24 a 254 e nunca são renumeradas.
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

**Só na RAM, nunca em arquivo, log, banco ou Alma:** o texto da tela, o pedido enviado ao modelo e a frase nascida dessa leitura. Fica gravado apenas que ele opinou e como você reagiu. Reflexões não recebem texto da tela nem frases derivadas dele.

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

Uma etapa por vez; cada uma só fecha com a suíte verde e uma conferência sua na tela.

| Etapa | Entrega | Como saber que funcionou |
|---|---|---|
| **0. Firmar** (feito, falta ver ao vivo e commit) | teste corrigido; cópia diária de `vida.txt` e `estado.txt`; momentos até 1 ano e monólogo até 90 dias; `lerTela` desligado na Alma | você viu e aprovou; arquivo estragado volta da cópia |
| **1. Um decisor** | catálogo, migração para `dados=2` (7.4, 7.5) e tudo vira ação ou proposta na mente | toda ação passa por `Decide`; mente e horta iguais antes e depois de migrar |
| **2. Consequências** | um só sono, fome e humor (7.3); alívio, reflexo mínimo | dormir em casa baixa o sono da mente; em dias simulados, vai mais aonde rende e não passa fome |
| **3. Sugestões** | pedidos viram bônus, com recusa legível | cansado recusa mais que descansado |
| **4. Casa C1** | entrar, corte, andar entre cômodos | chega antes de agir; CPU dentro do limite |
| **5. Casa C2** | cama, despensa, mesa, poltrona, com estado salvo por objeto | necessidade só baixa usando o objeto |
| **6. Percepção** | sinal de leitura, lista de bloqueio, opinião melhor | programa bloqueado não é lido; 20 opiniões avaliadas por você |
| **7. Criação** | peças, gestos próprios salvos por nome, fala aprendida | sementes diferentes, repertórios diferentes; reação ruim faz falar menos |
| **8. Casa C3** | demais objetos, construção, desgaste | casas diferentes; horta preservada |
| **9. Reflexão** | tabela `reflexoes`; o modelo propõe gesto e objetivo | proposta inválida é descartada; sem modelo, tudo segue |

## 9. Riscos

| Risco | O que fazer |
|---|---|
| os primeiros dias parecem aleatórios | gostos iniciais de nascença |
| vício num hábito só | o repetido perde graça (tédio); comando para esquecer hábitos |
| recusa irrita | mostrar o motivo; o essencial é sempre obedecido |
| autonomia demais torna você dispensável | carinho, fruta e atenção continuam valendo mais que o que ele faz sozinho |
| interrupção em má hora | aprender a calar; nada em reunião e foco |
| leitura expõe conteúdo sensível | só local, sem gravar, lista de bloqueio |
| CPU e modelo lento | animar um cômodo; modelo raro |
| comportamento difícil de testar | simulações com semente fixa |

## 10. Decisões que são suas

| Pergunta | Minha sugestão |
|---|---|
| `esconder` é ordem ou sugestão? | ordem: é o jeito de tirar da frente |
| Ele dorme das 23h às 7h mesmo com você no computador? | dormir quando tiver sono, não pelo relógio |
| Desligar as ferramentas do Claude que um slime não teria (pesquisa, arquivos, e-mail, agenda, delegação)? | desligar, menos o lembrete |
| Ler a tela ligado por padrão? | ligado, com sinal visível e lista de bloqueio |

## 11. Pendências antigas

Do `PLANO_IMPLEMENTACAO_8.0.md`:

- Verificações de fechamento das fases e resistência de 2 h; 48 h ligado com memória estável.
- Instinto: 3 semanas reais (período até 14/01/2027), tempo de uma noite de treino.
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
