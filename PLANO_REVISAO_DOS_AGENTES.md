# Plano · Levantamento dos três agentes (visuais, interações e revisão)

Este documento reúne tudo o que os três agentes encontraram, fizeram e deixaram pendente. Cada item diz se já foi aplicado, se foi só relatado ou se ainda não foi testado em execução. Não há commit dessas mudanças ainda.

## 1. Visuais e efeitos

**Direção:** menos infantil, mais elegante, menos saturado. O Slime continua reconhecível.

| Item | Estado |
|---|---|
| Bochechas mais discretas: tons menos açucarados na paleta do `Blob` (índices 7 e 8) e opacidade do índice 8 de 190 para 150 | Aplicado |
| Corações menores (13 para 10) e cor mais suave (`#FF5C7A` para `#D9677F`) | Aplicado |
| Acabamento do pixel art (contorno, brilho, sombreamento) | Avaliado como já bom, sem mudança |

**Não tocado, a avaliar:**
- Partículas, respingos, rastros, anéis e sombras.
- Transições de dividir, juntar e fusão por impacto.
- Chapéus, fantasias e asas.
- Liquidificador e brinquedos.

**Ideias para a próxima rodada:**
- Reduzir também os corações do abraço dos gêmeos (ainda aparecem a cada 20 quadros) e o brilho das fantasias.
- Paleta geral um pouco mais dessaturada, com a cor do corpo ainda configurável.
- Revisar as transições de divisão e de fusão com mais camadas (goo ligando os dois antes de separar).
- Rever a escala visual do gêmeo: sombra e brilho próprios para o tamanho pequeno.

**Como testar:** `MASCOTE_PREVIEW=arquivo.png` gera a folha de sprites e dá para abrir o PNG para conferir.

## 2. Interações

**Direção:** tom seco, irônico e adulto; poucas exclamações; sem diminutivos.

### Aplicado
- **Falas reescritas** em `slime.ps1`, `slime-gel.ps1`, `slime-play.ps1` e `slime-twin.ps1`:
  - humor e personalidades;
  - arrastar, jogar, cutucar, carinho, espirro, bocejo, espatifar e remontar;
  - formas e poções, brinquedos e liquidificador, frutas;
  - lembretes, água, postura, almoço, saudação por hora, datas especiais, bateria, downloads, cópia, fome, nível e respostas dos comandos.
- **Contexto novo na janela ativa:** `chat` (Discord, Slack, Telegram, WhatsApp). Cada contexto tem duas falas sorteadas. Respeita modo silencioso e privacidade.
- **Cutucadas:** a 6ª seguida irrita (o humor cai e ele avisa), a 9ª ele desiste de reagir.
- **Madrugada:** um aviso por noite, entre 23h e 4h, com a animação `stretch`.
- **Gêmeos, modos novos:**
  - `chat`: um comenta e o principal responde.
  - `sulk`: o gêmeo se vira de costas, o principal pede desculpa e ele volta.
  - `taunt`: o gêmeo provoca quando o principal é cutucado.
- **Dividir e juntar:** comandos `dividir` e `juntar`, menu do botão direito e menu da bandeja.
- **Interações dos gêmeos já existentes:** abraço, toca aqui, trombada, cochilo juntos, reação ao espatifar, dança juntos, pulo por cima, torre na cabeça, espelho de poses e fusão por arremesso.

### Não exercitado em execução (risco)
Os modos `chat`, `sulk` e `taunt` e a escalada de cutucadas só entram por sorteio, quando os dois estão a menos de 130 px (na escala `S`) um do outro. Só `twinhug` foi forçado no teste. Se faltar um modo no `switch` do gêmeo, o erro aparece em `slime-err.log`.
**Ação:** adicionar tokens de teste (`twinchat`, `twinsulk`, `twintaunt`, `poke6`, `poke9`) ao `MASCOTE_FORCE` e incluí-los no `tests\Test-Slime.ps1`.

### Ideias de novas interações
- **Gêmeos:**
  - pega-pega (um foge, o outro persegue, sem seguir o mouse);
  - dividir a fruta: cada um come metade;
  - cabo de guerra de gelatina, com um fio esticando entre os dois antes de arrebentar;
  - apostar corrida até a parede;
  - jogar o gêmeo para cima, com o outro pegando.
- **Com o usuário:**
  - resumo curto do dia ao fechar (tempo de foco, lembretes feitos);
  - reação ao volume ou ao mudo (precisa da API de áudio do Windows; ficou de fora até agora);
  - mais comentários por contexto: planilha, vídeo, reunião, código.
- **Revisar o repertório:** conferir se alguma fala ficou seca demais ou repetitiva. O tom pode ter um nível configurável (`humor suave`, `normal`, `ácido`).

## 3. Revisão de código

### Corrigido (7 bugs)
| Severidade | Problema | Correção |
|---|---|---|
| Alta | `Save-State` gravava `$S`, que vale metade quando o Slime está dividido. O autosave de 1 min salvava o tamanho errado e, ao reabrir, ele voltava errado. A combo "Escala do Slime" em Preferências também lia `$S`. | Passou a usar `$q.preferredScale` nos dois lugares. |
| Média | O gêmeo nascia colado, com `cool=0`, e a colisão disparava "Ai. Cuidado." ou fusão no ato. | `cool=45` no `Split-Slime`. |
| Média | `Finish-Join` podia rodar com o Slime no liquidificador, brinquedo, parede, teto, portal ou morph, mudando a escala no meio da animação. | A fusão espera o Slime sair desses estados, e `q.x` só muda quando ele não está em wall, peel, ceil, toy ou blend. |
| Média | No modo `merge`, o gêmeo ficava flutuando se estava no ar ou na cabeça do outro. | Gravidade adicionada nesse modo. |
| Média | Trocar de monitor ou DPI não reposicionava o gêmeo e podia causar fusão falsa por salto. | O gêmeo é limitado à nova tela, a velocidade de referência da colisão é reiniciada e o arrasto é cancelado. Ocultar o Slime solta o gêmeo arrastado. |
| Baixa | O gêmeo e a sombra usavam `$spriteOpacity` do Slime grande e sumiam durante morph e portal. | Opacidade fixa em 1. |
| Baixa | O respingo do trampolim usava 58 e `move.Y` sem multiplicar por `$ou`. | Corrigido em `Update-GelSurface`. |

### Só relatado (a fazer)
1. **O gêmeo atravessa o liquidificador e os brinquedos e é desenhado na frente deles.** É estético. Resolver pede colisão ou uma regra nova: o gêmeo desvia, assiste de longe ou "participa" do brinquedo.
2. **O balão do gêmeo ignora o alto contraste e o tamanho de fonte** do Slime principal.
3. **Constantes do gêmeo absolutas em pixels** (`vh` de 6,5 a 11,5, limiar de fusão `rel` ≥ 11, gravidade 0,55). Funcionam nos tamanhos atuais, mas não escalam com `$S`.
4. **`catch {}` vazios** em `Check-Window`, `Check-Battery`, `Check-Downloads` e na leitura do nome do processo. Registrar o erro em `slime-err.log`, no máximo uma vez por minuto para não encher o log.
5. **Teste de arremesso instável:** `MASCOTE_SIM` só começa quando o Slime está parado (`idle`). Quando um alerta ou uma poção ocupa a vez, o caso falha ou é pulado. Fazer o gancho de teste forçar `idle` antes de arremessar.
6. **Teste automático não cobre** `chat`, `sulk`, `taunt`, a escalada de cutucadas nem o salvamento do tamanho com o Slime dividido.

## 4. Pendências já conhecidas de antes

- **Reação ao volume e ao mudo:** não implementada (exige a API de áudio do Windows).
- **Teste completo (`tests\Test-Slime.ps1`, ~6 min):** não terminou nenhuma vez nesta sessão. Só o `-Quick` passou. Rodar o completo uma vez.
- **Verificação visual:** o encaixe do liquidificador e dos brinquedos em tamanhos diferentes e o visual do gêmeo foram checados só por log, sem ver na tela.
- **Arquivos soltos:** `husky.ps1` e `mascote.ps1` ainda estão sem versionar.
- **Commit:** as mudanças desta sessão ainda não foram commitadas nem enviadas ao GitHub.

## 5. Implementado depois do levantamento

| Item | Resultado |
|---|---|
| Balão do gêmeo com alto contraste, tamanho de fonte e duração de fala do Slime | Feito |
| Limiares de fusão e esbarrão do gêmeo escalam com o tamanho (`$ou`) | Feito. Gravidade e alturas de pulo continuam fixas de propósito (física) |
| O gêmeo contorna o liquidificador e os brinquedos | Feito. Ele não passa mais por cima, mas ainda não participa deles |
| `catch {}` das funções de observação passaram a registrar em `slime-err.log` (no máximo 1 vez por minuto por origem) | Feito. O `catch` do nome do processo foi mantido, pois o processo pode sumir |
| Teste de arremesso: o gancho `MASCOTE_SIM` força `idle` antes de arremessar | Feito |
| Ganchos de teste `twinchat`, `twinsulk` e o estado `flinch` (taunt) no teste automático | Feito. A escalada de 6 e 9 cutucadas depende de cliques e continua sem teste |
| Pega-pega dos gêmeos (um persegue, depois foge) | Feito |
| O gêmeo rouba a fruta (o Slime principal reclama e perde humor) | Feito |
| Menos corações no abraço (um só, em vez de um a cada 20 quadros) | Feito |
| Reação ao volume e ao mudo (`slime-audio.ps1`, API de áudio do Windows) | Feito. Leitura do volume e do mudo validada; as falas só aparecem quando o estado muda |

| Cabo de guerra dos gêmeos (fio de gel que afina e arrebenta) | Feito |
| Corrida até a parede (os dois pulam, o mais perto da parede vence) | Feito |
| Fruta dividida: o gêmeo come metade (3 em 4 vezes) e deixa o resto; no resto das vezes rouba tudo | Feito |
| Gêmeo "participa" dos brinquedos e do liquidificador | Feito como plateia: pula, torce e comenta. Ele não usa o brinquedo |
| Goo ligando os dois ao dividir e ao juntar | Feito |
| Paleta dessaturada do verde padrão | Feito. As outras cores não mudaram |
| Tom configurável (`tom suave/normal/ácido`), salvo | Feito. Muda só um complemento ocasional nas falas, não reescreve as frases |
| `resumo` / `resumo hoje` (tempo ligado, xp, tarefas, foco, humor) | Feito. O resumo de fim de expediente que já existia continua em `resumo on/off` |

| Gêmeo usa a cama elástica (quica ao lado), a prensa (se deixa achatar) e o pinball (vai e volta) | Feito |
| Tom também altera as falas espontâneas | Feito |
| 11 achados da revisão independente | 10 corrigidos; o 11º (teste do `toy`) coberto com a checagem de eventos do gêmeo |
| Horário em linguagem natural (`slime-when.ps1`): `reunião às 15h`, `daqui a 2 horas`, `amanhã 9h`, `sexta 14h30`, `meio-dia`; também no dialog da agenda e em `foco`, `agua`, `postura`, `pausa` | Feito |

**Ainda não feito:** resumo ao fechar (o app fecha na hora de propósito), escalada de 6 e 9 cutucadas sem teste (depende de clique), conferência visual na tela e o teste completo.

## 6. Ordem sugerida

1. Rodar o teste rápido e o completo no código atual e conferir na tela: divisão, torre, pulo, fusão por arremesso, liquidificador e brinquedos em tamanho pequeno.
2. Cobrir com teste os modos `chat`, `sulk`, `taunt` e a escalada de cutucadas.
3. Resolver as pendências 1 a 3 da revisão: o gêmeo e os objetos, o balão e a escala das constantes.
4. Registrar erros nos `catch` vazios e estabilizar o teste de arremesso.
5. Segunda rodada visual: gêmeos (goo, sombras) e dessaturar a paleta.
6. Novas interações dos gêmeos (pega-pega, fruta dividida, cabo de guerra).
7. Reação ao volume.
8. Commit e push.
