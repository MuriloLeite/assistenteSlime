# Plano de melhorias do Slime

A próxima versão começa pelo menu do botão direito e pela física gelatinosa nas laterais. O liquidificador recebe uma cena própria. A revisão também inclui as animações do mascote, as fantasias, as janelas e a convivência com outros aplicativos.

## 1. Menu do botão direito

O temporizador interrompia a atualização enquanto o menu estava aberto. A correção no projeto mantém a física, as poses e os efeitos ativos e impede que o clique no menu acione gestos do mascote.

**Verificação:** abrir o menu durante pulo, escorrimento e liquidificador. Esperar alguns segundos com o menu aberto. Escolher **Alimentar**, **Trocar skin** e **Surpresa mágica**, sair com Escape e clicar fora. A animação deve continuar e o mascote deve voltar a responder imediatamente quando o menu fechar.

## 2. Gelatina nas laterais

O código já tem contato, respingos, manchas, escorrimento e descolamento. A proposta conecta esses efeitos e usa a intensidade do arremesso para variar o resultado.

| Etapa | Exemplo a prototipar |
|---|---|
| Aproximação | Nos últimos quadros de um arremesso forte, o corpo se estica na direção da velocidade e o rosto fica um pouco para trás. |
| Contato | A parede vira a âncora. O corpo achata na horizontal e se espalha para cima e para baixo, conservando aproximadamente sua área. A borda livre ondula e as gotas saem para o interior da tela. |
| Adesão | O centro começa a ceder enquanto as extremidades ainda estão presas. A mancha tem núcleo translúcido, contorno irregular e um brilho úmido. |
| Escorrimento | A massa desce em arrancadas curtas. O rastro afina aos poucos, algumas gotas acumulam volume antes de cair e o rosto acompanha a massa principal. |
| Descolamento | A massa sai da parede enquanto um filamento ainda a liga à mancha. O fio afina e rompe. Se o jogador puxar o Slime, o fio acompanha a direção do puxão. No chão, forma-se uma poça que se recompõe em dois repiques. |

| Força | Resposta proposta |
|---|---|
| Leve | Compressão curta, um repique e rastro discreto. |
| Média | Uma onda atravessa o corpo, o rastro fica visível e duas ou três gotas se soltam. |
| Forte | Achatamento maior, duas oscilações, gotas em arco e um filamento visível no fim. Som grave no contato e um «ploc» no descolamento. |

Começar com três poses-chave, contato, estiramento e quebra do fio. Experimentar 2–3 quadros de compressão para a encostada e 5–8 para a batida forte. Ajustar a partir da leitura no tamanho normal do mascote. O movimento reduzido mantém as poses e um rastro curto, com menos gotas e sem tremor. [Princípios de animação com exemplos, Animation Mentor](https://www.animationmentor.com/blog/tutorial-12-principles-of-animation/) · [Demonstração de resposta visual, Jan Willem Nijman](https://www.youtube.com/watch?v=AJdEqssNZ-U)

**Verificação:** jogar com a mesma força à esquerda e à direita, inclusive na diagonal e perto do chão. Testar retirada manual, colisões seguidas, quatro escalas e monitores com DPI diferente. O corpo e as gotas devem ficar do lado visível da borda. O rastro acompanha a cor da forma e some gradualmente.

## 3. Liquidificador mais intenso

**Direção visual.** Base retrô ameixa-escura, aro metálico, vidro azulado, alça grossa, medidor gravado e botão **Soltar** contrastante. Camadas de trás para frente: vidro traseiro, redemoinho, Slime, líquido e espuma delimitados pelo copo, reflexos frontais e controles. A espuma pode esconder parte do rosto enquanto os olhos continuam visíveis. [Fotos do Oster Classic Series Heritage](https://www.oster.com/blenders/kitchen-blenders/oster-classic-series-heritage-blender-with-6-cup-glass-jar-stainless-steel/SAP_2107238.html)

| Tempo proposto | Imagem | Som original |
|---|---|---|
| 0–0,5 s | Agarra a borda, escorrega e achata no fundo com um respingo. | «Opa… AÍ!» e uma batida úmida. |
| 0,5–1,4 s | A base dá dois trancos, os olhos arregalam e o corpo estica contra o vidro. | Clique, motor subindo de rotação e dois gritos curtos em alturas diferentes. |
| 1,4–3,8 s | O redemoinho puxa o Slime para baixo e o arremessa para lados alternados. Gotas escorrem no vidro. | Motor contínuo, vocalizações nas batidas e um breve intervalo de tensão. |
| 3,8–5,0 s | A espuma sobe, o corpo vira espiral e o rosto reaparece pressionado contra o copo. | Grito longo e cartunesco. O motor baixa de volume durante a voz. |
| Até 7,5 s | Última arrancada curta, seguida de liberação automática. | Um protesto curto escolhido entre variações. |
| Saída, até 0,9 s | Motor desacelera. O Slime sai em forma de poça, se recompõe e se afasta olhando para o aparelho. | Desaceleração, «plop» e suspiro. |

Gravar três variações para cada grito curto e duas para o longo. Sortear sem repetir a última da categoria. Separar voz, motor e batidas para o usuário poder baixar os gritos e conservar os efeitos. Usar áudio original para a voz e conferir a licença de cada textura sonora externa antes de incluir. [Variação de efeitos, Audiokinetic](https://www.audiokinetic.com/download/documents/WwiseProjectAdventure_en.pdf#page=18) · [Exemplo de controles separados, Diablo III](https://gameaccessibilityguidelines.com/diablo-3-audio-options/) · [Licenças e créditos, Freesound](https://freesound.org/help/faq/)

**Verificação:** **Soltar** funciona em qualquer fase, inclusive com mudo e movimento reduzido. Ocultar o Slime ou trocar de monitor encerra a brincadeira e o som. Depois de três rodadas seguidas, as partículas antigas já desapareceram e o motor está silencioso. Os trancos ficam localizados no aparelho, e o modo reduzido usa poses e espuma para comunicar cada etapa. [Movimento acionado por interação, W3C](https://www.w3.org/WAI/WCAG22/Understanding/animation-from-interactions)

## 4. Outras melhorias de animação, visuais e uso diário

| Área | Melhoria e exemplo |
|---|---|
| Pulo, queda e teto | Encolher antes de pular, esticar na subida e relaxar no ápice. Aplicar os três níveis de pancada no chão e no teto. No teto, usar um último ponto de contato que afunila antes de romper. |
| Rosto e gelatina | Separar o movimento de olhos, boca e brilho. Ao ver uma fruta, os olhos chegam primeiro, o corpo gira depois e o brilho desliza. Variar os tons entre pixels vizinhos para sugerir respiração e volume. [Exemplos de animação subpixel, Kiwi](https://2dwillneverdie.com/tutorial/give-your-sprites-depth-with-sub-pixel-animation/) |
| Frutas e carinho | Dar mordidas diferentes para maçã, uva, pera e laranja. No carinho, fazer o corpo se inclinar na direção do cursor e retornar devagar quando ele sai. |
| Sono e foco | O Slime se acomoda no canto, ajeita a touca e desacelera a respiração. No Pomodoro, reduz atividade e efeitos. Na pausa, alonga e volta a brincar. [Exemplo de companheiro discreto e modo de foco, Rusty’s Retirement](https://store.steampowered.com/app/2666510/Rustys_Retirement/) |
| Fantasias | Cada forma ganha uma entrada e uma pose marcante. Mago gira a varinha, Fada bate as asas para amortecer o pouso, Dragãozinho infla as bochechas, Unicórnio muda a cadência do galope, Fantasma deixa um rastro translúcido e Cogumelo abre o chapéu antes de soltar esporos. |
| Paleta e sombra | A sombra encolhe no ar e se alarga no impacto. A cor da forma percorre gotas, manchas e poças. Testar a silhueta por cima de fundos claros e escuros. |
| Guarda-roupa | Exibir miniaturas, animação de prévia e o XP que falta para cada forma bloqueada. Comparar cor, chapéu e acessório antes de aplicar. |
| Cantinho Mágico | Mostrar o jardim em estágios após sessões de foco. Exibir frutas como pequenas coleções e registrar formas vistas, estrelas e descobertas no álbum. |
| Colher estrelas | Dar resposta visual imediata ao clique e apresentar uma nova estrela sem espera. Acrescentar treino sem cronômetro, modo de alvos maiores e recordes por modo. |
| Agenda e preferências | Harmonizar tipografia, contraste e espaçamento. Manter busca e ações principais visíveis. Usar texto junto da cor para os estados de lembretes e revisar acesso pelo teclado. [Game Accessibility Guidelines](https://gameaccessibilityguidelines.com/basic/) |

Usar a grade de 64 × 48 do sprite para rascunhar as poses iniciais. No editor, comparar quadros vizinhos para verificar se rosto, brilho e contorno se movem como partes da mesma massa. No código, transformar essas poses em alvos de deformação e aproveitar as molas existentes. [Animação no Aseprite](https://aseprite.org/docs/animation/) · [Onion skinning no Aseprite](https://aseprite.org/docs/onion-skinning/)

## 5. Ordem de execução

| Entrega | Implementação | Critério de conclusão |
|---|---|---|
| 1. Menu | Verificar a correção no script principal e revisar entrada, foco e passagem de cliques. | Todo o menu funciona com animação ativa e sem cliques vazando para o mascote. |
| 2. Gelatina | Refinar a colisão lateral, o rastro e o descolamento no script principal. Reaproveitar poses no piso e teto. | É possível distinguir os três impactos sem som. Os dois lados se comportam de forma simétrica. |
| 3. Liquidificador | Refazer a arte e a sequência no módulo de brincadeiras e integrar áudio ao temporizador. | Cada fase é reconhecível e **Soltar** responde em qualquer momento. |
| 4. Animações e visuais | Atualizar gestos, formas, guarda-roupa, jardim e minijogo. | Os movimentos são reconhecíveis na escala menor. Prévia e jogos mostram respostas claras às ações. |
| 5. Uso contínuo | Testar DPI, segundo monitor, mudo, foco, movimento reduzido e preferências salvas. Medir fluidez em repouso e ação. | A aplicação continua responsiva durante o uso de outros programas e não acumula objetos visuais entre brincadeiras. |

Manter o motor PowerShell, WPF e C# na primeira rodada. Pré-carregar as mídias curtas, reutilizar gotas e partículas quando fizer diferença nas medições e manter operações de disco fora do temporizador de animação. Usar escala pelo vizinho mais próximo para preservar os pixels do sprite. [Escala de bitmap no WPF, Microsoft Learn](https://learn.microsoft.com/en-us/dotnet/api/system.windows.media.bitmapscalingmode)
