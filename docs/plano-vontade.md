# Plano: a vontade do Slime

Objetivo: nenhuma ação nem fala decidida por nós. Ele sente, quer, tenta, percebe no que deu, aprende, e faz se quiser.

"Vontade" aqui é uma decisão que nasce do estado dele e do que ele aprendeu, com espaço para o acaso. Não é consciência.

## Onde estamos

A base existe: `slime-mind.cs` já tem sete impulsos (fome, cansaço, sono, tédio, curiosidade, contato, receio), valores aprendidos por ação (`Q`, `Wt`) e escolha com descanso (`Decide`).

O problema é que há vários decisores passando por cima uns dos outros:

| Decisor | Onde | Destino |
|---|---|---|
| Mente que aprende | `slime-mind.cs` | fica, e vira o único |
| Sorteio de estados | `Next-State` em `slime.ps1` | sai |
| Regras de casa e explorar | `Get-SlimeWill` | vira efeito dos impulsos |
| Rotina dentro de casa | `Get-SlimeHomePlan` | vira escolha da mente |
| Modelo local escolhendo gestos | `espontaneo.py` | passa a propor, não a mandar |
| Frases prontas | brinquedos, avisos, comandos | saem, menos aviso pedido pela pessoa |

## Como fica

```
corpo e tela  ->  o que ele percebe  ->  impulsos  ->  quer (ou nada)
                                                         |
                  aprende  <-  o que mudou  <-  corpo tenta
```

1. **Corpo em peças, não em animações.** Poucas primitivas contínuas: ir até um ponto, achatar/esticar, inclinar, olhar para um ponto, abrir a boca, fechar os olhos, esperar, tocar uma borda ou objeto. Um gesto é uma sequência delas. "Pensar", "ver", "tocar" viram sementes iniciais, que ele pode alterar, combinar ou abandonar.
2. **Gestos próprios.** De vez em quando ele muta ou junta dois gestos. O que reduz um impulso ou rende reação boa é guardado; o que nunca serve é esquecido. Limite de 64 gestos.
3. **Coisas com consequência.** Cada lugar e objeto mexe nos impulsos: horta (fome depois), cama (sono), brinquedo (tédio), outra tela (curiosidade), pessoa por perto (contato). Ele não sabe disso de início; descobre tentando.
4. **Querer ou não.** A cada momento "não fazer nada" concorre com o resto. Sem impulso forte, fica parado.
5. **Pedidos são pedidos.** "Pula", "vem cá", "come isso": ele pesa impulso, cansaço e o histórico com você, e pode recusar virando o rosto.
6. **Fala como mais uma ação.** Falar concorre com os outros gestos e é aprendido pela reação. O modelo local só escreve a frase, a partir do que ele percebe e lembra. Sem modelo, ou sem nada a dizer, silêncio.
7. **O modelo como imaginação.** Poucas vezes ao dia ele resume o que aprendeu e propõe um gesto novo ou algo a tentar. A proposta entra na disputa como qualquer outra. Ele nunca é chamado a cada decisão (13 a 31 s por resposta).

## O que não vira vontade

- Fechar, esconder, silêncio, foco e reunião são obedecidos sempre.
- Lembrete que você pediu é entregue sempre.
- Nunca persegue o mouse.
- Ele só percebe a tela em que está; nada de ler conteúdo, título ou arquivo para aprender.
- Fome e sono nunca o quebram nem cobram nada de você.

## Fases

| Fase | Entrega | Como saber que funcionou |
|---|---|---|
| 1. Um decisor só | gestos, casa e explorar entram em `Acts`; saem o sorteio e os limiares | teste: toda ação da tela passa por `Decide` |
| 2. Consequências | lugares mexem nos impulsos; aprende pelo que mudou | simulação de dias: com a horta rendendo, ele passa a ir mais |
| 3. Recusa | comandos viram pedidos | teste: cansado recusa mais que descansado |
| 4. Gestos próprios | primitivas, mutação, esquecimento | simulação: repertórios diferentes para sementes diferentes |
| 5. Fala aprendida | falar entra na disputa; frases prontas saem | reação ruim repetida faz ele falar menos |
| 6. Imaginação | modelo propõe gesto e objetivo | proposta inválida é descartada; sem modelo, tudo segue |

As fases 1 a 3 já mudam o que você vê. O save atual da mente precisa ser migrado, não zerado.

## Riscos

- Aprender de verdade é lento: os primeiros dias parecem aleatórios.
- Ele pode aprender um hábito sem graça (dormir o tempo todo). Os impulsos precisam subir quando ignorados, e um botão de "esquecer hábitos" deve existir.
- Comportamento emergente é mais difícil de testar: as simulações por semente são a rede de segurança.
- CPU: a decisão é barata; o limite do app continua 14,7% de um núcleo.
