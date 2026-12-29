# Casa em pixel art (opção B)

## Intenção
A casa de hoje é simples demais. Queremos um lugar bem mais bonito e um Slime que mexe nas coisas dele. A casa continua sendo só dele: você apenas olha.

## Abordagens
| | Ideia | Troca | |
|---|---|---|---|
| A | dois andares, traço liso | mais cômodos; precisa de escada e desenho novo | |
| B | pixel art, sala larga | reaproveita o desenho em blocos; menos lugares | **escolhida** |
| C | toca na árvore | mais bonita no tema fantasia; mais trabalho | |

Referência visual: quadro `Pixel` em https://claude.ai/artifact/EK2gwoYgu5XdzhPMuVfNN6

## Cena
- O dobro do tamanho de hoje: 792×260 na tela (396×130 desenhados, ampliados 2x), com mais detalhe e sombra em cada objeto. A janela do Refúgio cresce para caber.
- Da esquerda para a direita: cama, janela, tapete com planta, mesa do computador, geladeira, bancada com fogão, porta e horta (3 canteiros) no quintal. Os canteiros não estão no quadro do Claude Design; entram porque ele planta.

## Interação
Mantém: dormir, comer, computador, plantar/regar/colher, cozinhar, bancada, quarto de experiências.

Novo, escolhido por ele e aprendido pelo gosto como as demais atividades:
- **janela:** olha o céu; a janela mostra hora, chuva e neve
- **tapete:** senta, se espalha e cochila de leve
- **planta:** rega e ela cresce um pouco
- **abajur:** acende quando escurece e apaga antes de dormir

Objetos que reagem: a geladeira abre e mostra o que há quando ele pega ou guarda comida; a tela do computador acende; a cama afunda quando ele deita.

## Fora de escopo
Segundo andar, móveis escolhidos por você, clique nos objetos, som.

## Cuidados
- Sem piorar o desempenho: o cenário parado é redesenhado só quando muda, como hoje.
- `movimento reduzido` continua valendo.
- Nada muda nos dados salvos além dos gostos das três atividades novas.

## Pronto quando
`tests\Test-Home.ps1` cobre as atividades novas e a geladeira aberta, a suíte passa e você aprova vendo ao vivo.
