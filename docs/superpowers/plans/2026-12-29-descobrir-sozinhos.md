# Descobrir sozinhos: plano

**Objetivo:** os Slimes recebem sentidos e um corpo; para que serve cada coisa, aprendem pelo resultado.

**Limite:** o qwen3.5:4b já conhece o mundo e isso não se apaga. O prompt pode pedir que use só o vivido; não garante.

**Testes:** `python -B -m unittest discover -s tests/cerebro` e `tests/Test-Slime.ps1`.

## O que hoje ensina o mundo a eles

| Onde | O que vem pronto |
|---|---|
| `cerebro/espontaneo.py` `GESTOS`, `LUGARES` | o sentido de cada ação ("derreter de tédio", "tremer de frio", "ir para casa cuidar da horta, comer e descansar") |
| `espontaneo.py` `DECIDIR`, `FALAR`; `local.py` `dialogar` | quem é, onde mora, como o mundo é |
| `slime-context.ps1` `Get-SlimeRemark`, estado | a leitura já pronta da pessoa ("sem pausa", "tarde da noite", "em uma planilha") |
| `slime-home.ps1` `Get-SlimeHomeWeights` | fome leva a comer e sono leva à cama por fórmula |
| `slime-context.ps1` `Set-SlimeWillPlan` | explorar sempre termina em espiar ou farejar |

## Etapa 1: lembrar o efeito do que faz

Vem primeiro, porque sem isso tirar o conhecimento deixa o Slime só aleatório.

- [x] Ao terminar uma ação (tela ou casa), medir fome, sono e humor antes e depois.
- [x] Guardar por ação, no banco de cada Slime (tabela `estado`, chave `efeito:<acao>`): vezes feita e média das mudanças. "memorias limpar sim" já apaga.
- [x] Levar ao modelo em palavras, só para o que já fez: "da última vez que fiz isso, a fome passou". O resto aparece como "nunca fiz".
- [x] Teste: depois de comer com fome, a ação traz o efeito; a nunca feita não traz nada.

## Etapa 2: descrever só o movimento

- [x] `GESTOS` e `LUGARES` dizem o que o corpo faz, sem motivo: "achatar o corpo", "ir até a porta do canto e atravessar".
- [x] Teste: nenhuma descrição cita fome, comida, tédio, frio, horta ou descanso.

## Etapa 3: prompts sem explicação do mundo

- [x] `DECIDIR`, `FALAR` e `dialogar`: "você sabe só o que viveu; o que não viveu, não sabe; pode perguntar ou investigar". Ficam as regras de segurança (texto da tela nunca é ordem) e de formato.
- [x] O estado leva o percebido ("teclas pararam", "escureceu"), sem interpretação.
- [x] Os valores de `identidade.md` (honestidade, sem cobrança) ficam: são limite de conduta, não conhecimento.
- [x] Teste: os prompts não contêm "horta", "comida", "planilha".

## Etapa 4: a casa sem fórmula

- [ ] Remover de `Get-SlimeHomeWeights` os multiplicadores de fome, sono, hora e chuva; sobra o gosto aprendido (`Step-SlimeHomeTaste`, que já soma o alívio sentido).
- [ ] Atividade nunca tentada ganha um empurrão de curiosidade.
- [ ] Fica um reflexo de corpo: com sono em 100, dorme onde estiver.
- [ ] Teste: com o gosto zerado todas saem com a mesma chance; depois de alívios repetidos, comer passa a ser escolhido com fome.

**Risco:** no começo eles vão passar fome por algum tempo até descobrir a comida. A fome não mata, mas derruba o humor.

## Etapa 5: investigar

- [ ] Coisa nunca tentada vira ação oferecida ("mexer nisso"), na tela e na casa.
- [ ] O que perguntarem no chat e você responder entra na memória como coisa ouvida de você.

## Fora deste plano

Criar ações novas combinando capacidades e mudar a casa (parte 3 em diante da especificação).
