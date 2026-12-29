# Slimes que vivem e aprendem juntos

## Intenção
Em vez de um Slime que se divide e volta, dois slimes permanentes que aprendem juntos, interagem quando querem e podem, se ambos quiserem, gerar um terceiro. Nada disso é pré-determinado.

## Abordagens
| | Ideia | Troca | |
|---|---|---|---|
| A | cada slime com mente própria | mais trabalho, memória e processador | **escolhida** |
| B | uma mente, dois corpos | barato, mas são cópias sem escolha real | |

## Os slimes
- Cada um tem um cérebro próprio: personalidade, preferências, humor, fome, sono, memória, rede e o que aprendeu. As personalidades nascem diferentes e mudam com o que cada um vive.
- O modelo de linguagem local é o mesmo arquivo para todos, para não multiplicar a memória do computador. O que ele recebe (personalidade e lembranças) é de cada um.
- O original mantém o que já aprendeu. O segundo começa do zero, com aparência diferente.
- O segundo existe desde que o app abre. Não some.

## Nada pré-determinado
Saem as falas prontas e as ações roteirizadas, inclusive as regras fixas da casa (dormir às 23h, comer quando a fome passa de um número). Fome, sono e clima passam a ser sensações que pesam na escolha; não mandam.

O que existe são **capacidades**, disponíveis em cada situação: andar, olhar, pegar, soltar, usar um objeto, falar, chamar, dar, construir, pesquisar.

- **Criar ações:** um slime junta capacidades numa sequência, dá a ela um nome e guarda. Se funcionar, repete; se não, abandona. O outro pode aprender vendo.
- **Falar:** ele decide se fala e o que diz; o modelo local escreve a partir do que ele está vivendo. Sem modelo disponível, fica calado. Ele não aprende português do zero.
- **Pedir uma capacidade:** quando sentirem falta de uma (nadar, por exemplo), anotam o pedido; você vê a lista e decide se ela é programada.
- **Começo:** nos primeiros dias eles vão errar muito, ficar parados e passar fome. Isso é esperado.

## Computador e internet
- Cada um pesquisa o que quiser no computador da casa e guarda o que leu.
- O que pesquisam sai do seu computador para a internet, incluindo assuntos vindos da tela, como você já aceitou.
- Texto lido na internet é informação, nunca ordem.
- Você vê o histórico: o que cada um pesquisou, quando e o que leu.

## A casa é deles
- Podem pôr, tirar, mover, pintar e inventar móveis e cômodos, conforme a necessidade. A casa em pixel art é o ponto de partida.
- Comida, horta e despensa são de todos; quem pega primeiro leva, a não ser que resolva dividir.
- Uma cópia da casa é guardada antes de cada mudança, para você poder voltar.

## Interações
Chamar, dar, mostrar, imitar, ajudar, ignorar e afastar-se são as mesmas capacidades usadas com o outro. Quem recebe decide se aceita.

## Limite de segurança
Eles criam ações e desenhos, **não código**: nada que escrevem é executado como programa, e não mexem em arquivos ou programas do seu computador.

## Nova geração
- Um propõe, o outro decide. Sem prazo, condição de humor nem sorteio que obrigue.
- Com os dois de acordo, nasce um terceiro: traços misturados dos dois, memória vazia.
- Os pais continuam. Limite de três slimes nesta versão.

## O que sai
Além das falas e ações prontas: a divisão e a junção de hoje (`slime-twin.ps1`) e a sucessão pai/filho. O registro de linhagem antigo continua legível.

## Como (decisão minha)
Cada slime é o mesmo programa rodando com a sua própria pasta de dados (`perfis\2\` para o segundo). Trocar o estado dentro de um só programa seria frágil, porque o código presume um único slime em muitos lugares. O custo é memória e processador em dobro. Para dividir casa e comida (parte 2), os dois trocam esses dados por arquivo.

## Entrega em partes
1. Segundo slime com cérebro, personalidade e preferências próprios.
2. Capacidades no lugar de ações e falas prontas, com escolha e fala próprias.
3. Computador com internet para os dois.
4. Criar ações novas e ensinar um ao outro.
5. Mudar a casa.
6. Terceiro slime por vontade dos dois.

## Cuidados
- O processador já passa do limite (16% contra 14,7%). Meço depois da parte 1 e aviso antes de seguir se piorar muito.
- Os arquivos do original não mudam de lugar; faço cópia antes da primeira execução.

## Fora de escopo
Mais de três slimes, morte, você mandando neles interagir, eles escreverem código.

## Pronto quando
Testes mostram que as mentes são independentes, que um convite pode ser recusado e que não nasce ninguém sem os dois quererem; a suíte passa; você aprova vendo ao vivo.
