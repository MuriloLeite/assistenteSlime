# Plano de melhorias do Slime (28/12/2026)

Saiu de três planejamentos por leitura de código (visual, vida, ambiente). Nada foi medido nem testado ainda. Esforço: P pequeno, M médio, G grande.

## Fase 0: espontaneidade de verdade (pedido de 28/12, vem antes de tudo)

Nada de falas já escritas nem ações roteirizadas. Um modelo de linguagem recebe o estado dele (humor, energia, memória, o que acabou de fazer, o que percebeu) e decide **se** age, **o que** faz e **o que** diz.

- Fala: texto gerado na hora. Sem modelo disponível, ele fica calado, sem frase reserva.
- Ação: o modelo monta a sequência a partir de movimentos básicos (andar, pular, olhar, pegar, plantar) e escolhe o alvo. Base: `slime-acts.ps1`, que já ensaia movimentos propostos.
- Os desenhos e os movimentos básicos continuam programados; a combinação e o motivo, não.
- Os exemplos de frase nas fases abaixo são só ilustração; viram fatos entregues ao modelo.
- Falta escolher o modelo: local (`qwen3.5:4b` via Ollama, já previsto em `cerebro/local.py`) ou Claude Haiku 5.5.

## Regras para todas

- Não perseguir o mouse. Nada de fala sorteada: só falar quando há um dado.
- Falas espontâneas novas dividem uma cota de duas por dia, gravada (só chave e data).
- Objetos na tela não atrapalham o trabalho: somem em reunião, vídeo e tela cheia.
- Todo efeito respeita movimento reduzido. Orçamento de CPU: 14,7% de um núcleo.
- Decisões em funções puras, com teste.

## Fase 1: o que mais muda a sensação

| # | Melhoria | O que você vê | Onde | Esf. |
|---|---|---|---|---|
| 1 | Slime de verdade na casa | mesma cor e chapéu, pisca, respira, anda sem travar | `slime-home.ps1`, `slime-twin.ps1`, `Blob.Paint` | M |
| 2 | Casa que trabalha | anda até o canteiro, age, e só então a planta muda | `slime-home.ps1`, `slime-workshop.cs` | P |
| 3 | Gestos com objetos | regador, cesta, frasco borbulhando, fumaça | `slime-home.ps1` | M |
| 4 | Relato ao voltar | "Colhi duas uvas. A poção estourou uma vez." | `Show-Slime` | P |
| 5 | Fim das frases prontas | gesto no lugar de balão; corrigir o aviso duplicado após 23h | `slime.ps1`, `slime-context.ps1` | P |

## Fase 2: brilho, fala e interação

| # | Melhoria | O que você vê | Onde | Esf. |
|---|---|---|---|---|
| 6 | Núcleo que ilumina | luz pelo gel e halo no chão, pulso ao responder | `slime-core.cs`, `slime.ps1` | M |
| 7 | Balão com acabamento | rabicho, contorno na cor dele, entrada e saída suaves | `slime.ps1` | P/M |
| 8 | Casa clicável | priorizar canteiro, pedir experiência, arrastar a casa | `slime-home.ps1` | M |
| 9 | Conversar sabendo o que viveu | "o que você fez hoje?" com resposta verdadeira | `slime-brain.ps1`, `cerebro/` | M |
| 10 | Mudar de ideia em voz alta | "Troquei a maçã pela uva. Dura mais." | `slime-stories.cs`, `slime-context.ps1` | M |
| 11 | Cumprir a ameaça | cutucado demais, muda de canto | `slime.ps1`, `slime-mind.cs` | P/M |

## Fase 3: mundo e memória

12. Hora e clima na casa e luz do dia gradual (P).
13. Despensa: ele come do que colheu (P).
14. Curiosidade e projetos sobrevivem ao reinício, após novo `projetos on` (P).
15. Anunciar um hábito descoberto, uma vez (P/M).
16. Símbolos em pixel art e chapéu com peso (P/M).
17. Digestão visível e poção que tinge por dentro (M).

## Depois, se a casa estiver em uso

Cenário da casa mais rico, entrar e sair escorrendo, brinquedos por iniciativa própria, casa com o filhote, Refúgio como interior, uma pergunta própria por semana, página semanal, porta entre monitores.

## Cuidados técnicos

- `SlimeWorkshop.Load` exige versão 1 com 16 campos: mudar o formato sem migração apaga a horta.
- A casa não acompanha troca de monitor ou resolução.
- Na casa, os pés ficam 2 px acima da grama e o sprite não centra na porta (conferir na fase 1).
- Fora do plano: moedas e loja, plantas que morrem por ausência, móveis fixos na área de trabalho.
