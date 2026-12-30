# Bugs do corpo, da tela e da casa — 30/12/2026

Leitura dos `.ps1` do corpo e da casa e dos `.cs` do quarto, dos objetivos, da oficina e do terreno. O Slime e a suíte de testes não foram executados.

As linhas foram reconferidas na árvore de trabalho de 30/12, já com a implementação da dor pronta (ainda sem commit). O nome da função está sempre junto, caso elas mudem.

Como cada achado foi verificado:

- **Confirmado em teste:** funções reais extraídas do projeto e executadas fora do Slime, com o resto simulado.
- **Confirmado na leitura:** o caminho completo foi seguido no código, sem executar.
- **Suspeita:** depende de uma condição que não foi verificada.

| # | Gravidade | Achado | Verificação |
|---|---|---|---|
| 1 | Alta | Os estudos do quarto nunca acontecem em casa | Teste |
| 2 | Alta | Fica parado no ar quando o silêncio começa em cima de uma janela | Teste + leitura |
| 3 | Média | Sair com ele em casa pode duplicar comida e perder o que aprendeu | Leitura |
| 4 | Média | Volta de casa flutuando | Leitura |
| 5 | Média | Avisos de bateria e download somem em casa ou em silêncio | Teste (parcial) + leitura |
| 6 | Média | `comida` solta a fruta e também responde "Não entendi" | Teste |
| 7 | Média | O segundo Slime pode ficar mudo depois de um vídeo ou reunião | Leitura |
| 8 | Média | `estado.txt` tem cópia diária, mas ninguém a restaura | Leitura / suspeita |
| 9 | Baixa | Aviso cortado pelo silêncio deixa o corpo até 12 px no ar | Teste + leitura |
| 10 | Baixa | Digitar corta a entrada em casa | Leitura |
| 11 | Baixa | Comer e trabalhar não viram gosto da casa | Leitura; pode ser intencional |
| 12 | Baixa | Detalhes menores | Leitura / suspeita |

## 1. Os estudos do quarto nunca acontecem em casa

**Onde:** `slime.ps1:409` (`Update-Silence`), `slime.ps1:1009` (`Tick-Assistant`), `slime-quarto.ps1:68` (`Step-SlimeQuarto`), `slime-quarto.cs:292-304`.

**O que acontece:** estar em casa é estar escondido, e escondido conta como silêncio (`$q.quiet` inclui `hiddenUntil`). O silêncio pausa os objetivos (`Goals.Paused`), e a pausa desliga os estudos do quarto. Mas os experimentos só são feitos em casa (`slime-home.ps1:791` é a única chamada). Resultado:

- nenhum contraste observado vira pergunta (`ObserveStudy` sai logo no começo);
- `StudyChoice` fica em -1 e `Opportunity()` em 0, então a curiosidade não pesa na escolha de brincar;
- um estudo salvo de antes não avança. Mesmo que fosse escolhido, a linha 68 o suspenderia pelo mesmo motivo.

Os experimentos comuns, sem estudo, continuam funcionando. A mesma pausa desliga em casa os trechos de sono e refeição que consultam `Goals.Paused` (`slime-refuge.cs:77,351,358`, `slime-routine.cs:288,309,422`).

**Como reproduzir:** com a mesma sequência de experimentos, `Paused=false` criou 1 estudo com escolha 13; `Paused=true` criou 0, com escolha -1. Com um estudo já escolhido, `Step-SlimeQuarto` fez o experimento em 27 de 27 vezes sem silêncio e em 0 de 26 com silêncio. No uso normal: deixe-o em casa e veja que não surgem estudos novos.

**Correção sugerida:** separar "em casa" de "em silêncio". Nas duas linhas (`slime.ps1:1009` e `slime-quarto.ps1:68`), usar `$q.manualQuiet -or $q.contextQuiet`, como `Test-SlimeHomeWorking` já faz. Vale um teste que passe por `Update-Silence` com ele escondido: `Test-Continuidade.ps1` liga e desliga a pausa à mão e por isso não pega o caso.

## 2. Fica parado no ar quando o silêncio começa em cima de uma janela

**Onde:** `slime-body.ps1:86-91` (`Update-Perch`), `slime.ps1:1060` (`Next-State`), `slime.ps1:1234` (lista de estados com gravidade).

**O que acontece:** em silêncio, modo fixo, liquidificador ou brinquedo, ele deve descer da janela. Só os estados de uma lista chamam `Exit-SlimePerch`, que faz cair. Os outros passam por `Set-FloorSupport`, que troca o chão e deixa a altura como estava. Os gestos `espiar`, `farejar`, `sacudir`, `derreter`, `sol`, `tremer`, `pensar`, `ver`, `tocar`, `ouvir`, `provar`, `cochilar` e `respirar` não estão na lista nem têm gravidade. Quando o gesto acaba, o silêncio leva a `idle`, que também não tem gravidade. Ele fica suspenso até o silêncio acabar, por exemplo a reunião inteira. Os movimentos inventados (`movement`) caem no mesmo caminho.

**Como reproduzir:** deixe-o subir numa janela, espere um desses gestos e ligue o modo silencioso. No teste, com a janela 600 px acima do chão: `idle` e `hop` viraram `fall`; `espiar`, `pensar`, `ver` e `movement` continuaram no mesmo estado com `h=600` e sem apoio.

**Correção sugerida:** inverter a lista: chamar `Exit-SlimePerch` sempre, menos em `drag`, `wall`, `peel`, `ceil`, `toy`, `blend`, `flee`, `float`, `flutter` e `inflate`. Assim um gesto novo já nasce certo.

## 3. Sair com ele em casa pode duplicar comida e perder o que aprendeu

**Onde:** bloco `finally` de `slime.ps1`: `Save-State` (2003), `Stop-SlimeBrain` (2006), `Close-SlimeHome` (2009). Efeito em `slime-home.ps1:44-62` e `328-333`.

**O que acontece:** fechar a casa conclui a visita em andamento, mas o estado já foi salvo.

- Se a visita era "dar" e durou pelo menos 10 passos, `Send-SlimeGift` grava a fruta em `presente.txt` e a tira da despensa só na memória. Na próxima abertura a fruta está nos dois lugares.
- O gosto aprendido na última visita se perde, e o efeito não chega ao cérebro, já encerrado.

**Como reproduzir:** com fruta na despensa, espere a atividade "dar" em casa e escolha Sair na bandeja durante a visita. Compare a despensa antes e depois de reabrir.

**Correção sugerida:** chamar `Close-SlimeHome` antes de `Save-State`. A segunda chamada pode ficar, porque a função não faz nada com a casa já fechada. Depois de restaurar uma Alma (`soulRestored`), a visita não deve ser concluída: ela pertence à vida anterior.

## 4. Volta de casa flutuando

**Onde:** `slime.ps1:1929` (`Hide-Slime`), `slime.ps1:1916` (`Show-Slime`), `slime-context.ps1:282-286` (`Request-SlimeHide`).

**O que acontece:** `Hide-Slime` não zera `h`, `vh` nem `vx`; só o caso de estar sendo arrastado vira `fall`. O laço de quadros para enquanto ele está escondido. `Show-Slime` então põe `sair` e depois `idle`, os dois sem gravidade, com a altura antiga. Ele aparece no ar e fica ali até o próximo estado com gravidade. A exceção é estar apoiado numa janela: aí `Update-Perch` cuida da queda.

**Como reproduzir:** peça "esconder" duas vezes seguidas durante um salto ou enquanto ele flutua (o segundo pedido esconde na hora) e chame de volta. Também acontece se os 15 s de caminhada vencerem no meio de um salto. Com movimento reduzido, `sair` não é usado e o estado anterior apenas continua.

**Correção sugerida:** em `Show-Slime`, se ele não está numa janela, zerar `h`, `vh` e `vx` antes de `Set-State 'sair'`.

## 5. Avisos de bateria e download somem em casa ou em silêncio

**Onde:** `slime.ps1:594` (`Queue-Alert`), `slime.ps1:977` (`Check-Battery`), `slime.ps1:980-994` (`Check-Downloads`).

**O que acontece:**

- `Queue-Alert` descarta o aviso em silêncio, e estar em casa conta como silêncio.
- `Check-Battery` marca `batAt` antes de enfileirar. O aviso perdido conta como dado, e o próximo só sai depois de 36.000 quadros. Os quadros param enquanto ele está escondido, então são uns 10 minutos **visível**. Com a bateria em 20%, o aviso pode nunca chegar.
- `Check-Downloads` atualiza a lista de arquivos vistos antes de avisar: o download terminado nesse período nunca é anunciado.
- Entrar em silêncio também limpa os avisos que já estavam na fila (`slime.ps1:412`).

**Como reproduzir:** esconda o Slime com a bateria em 20% ou menos, fora da tomada, espere 10 s e chame de volta. No teste, `Queue-Alert` em silêncio deixou a fila vazia, e `Update-Silence` com ele escondido deixou `quiet=True`.

**Correção sugerida:** marcar `batAt` só quando o aviso entrou na fila e usar relógio em vez de quadros. Decidir se o aviso em casa deve esperar a volta ou usar o balão da bandeja, como já é feito com os avisos do Claude Code (`slime.ps1:1024`).

## 6. `comida` solta a fruta e também responde "Não entendi"

**Onde:** `slime.ps1:864` (`Run-Cmd`).

**O que acontece:** o ramo `comida` termina a primeira cadeia de `if`, sem `return`. A execução segue para a segunda cadeia, onde nada casa com `comida`, e chega ao final: manda "comida" como conversa ao cérebro ou diz "Não entendi". Os comandos da mente não tratam `comida` antes disso.

**Como reproduzir:** digite `comida`. No teste: com conversa ligada, `Spawn-Fruit` e `Send-SlimeTalk comida`; desligada, `Spawn-Fruit` e `Say Não entendi...`.

**Correção sugerida:** `{ Spawn-Fruit; return }`.

## 7. O segundo Slime pode ficar mudo depois de um vídeo ou reunião

**Onde:** `slime-pair.ps1:223-234` (`Sync-SlimeCompanion`). Comparar com `slime.ps1:760` e `slime.ps1:893`.

**O que acontece:** ao desligar "observar janela", o primeiro limpa `contextQuiet`, `ctx`, óculos e pipoca. O segundo copia só o ajuste. Como `Check-Window` deixa de rodar, `contextQuiet` fica preso em verdadeiro e ele permanece calado até o ajuste voltar ou o programa reabrir.

**Como reproduzir:** com os dois abertos e um vídeo na frente, desligue a observação de janela no primeiro.

**Correção sugerida:** fazer a mesma limpeza em `Sync-SlimeCompanion`, de preferência numa função única usada nos três lugares.

## 8. `estado.txt` tem cópia diária, mas ninguém a restaura

**Onde:** `slime.ps1:187-194` e `311`; `slime-data.ps1:22` e `88`; `slime-world.ps1:29`.

**O que acontece:** `Restore-SlimeCopy` é usada para a mente, não para o estado.

- Arquivo ausente ou vazio: ele abre como novo e grava por cima no próximo salvamento. Perde XP, mochila, horta, caderno e gosto da casa. A cópia continua na pasta, mas é preciso recuperá-la à mão.
- Valor inválido em `xp`, `fed` ou `world`: a conversão falha na abertura. **Suspeita:** pela leitura o Slime não abre; não foi executado.

**Como reproduzir:** numa cópia do projeto, nunca na original, esvazie `estado.txt` ou corte o JSON de `world`.

**Correção sugerida:** validar `version` e `world` na leitura e usar `Restore-SlimeCopy` quando falhar, como em `slime-mind.ps1`.

## 9. Aviso cortado pelo silêncio deixa o corpo até 12 px no ar

**Onde:** `slime.ps1:415` (`Update-Silence`) e `slime.ps1:1329` (estado `alert`).

**O que acontece:** nos avisos com pulinho, `h` varia de 0 a 12. Se o silêncio começa no meio, o estado vira `idle` sem zerar `h`, e ele fica alguns pixels acima do chão durante todo o silêncio. No teste, `h=11` continuou 11 em `idle`.

**Correção sugerida:** `$q.h = 0` junto da troca de estado.

## 10. Digitar corta a entrada em casa

**Onde:** `slime.ps1:1214` (troca para `type`) e `slime.ps1:1388` (`entrar`).

**O que acontece:** `entrar`, `passar` e `sair` não estão na lista de estados que a digitação respeita. Se a pessoa digita durante a animação da porta (cerca de meio segundo), ela é trocada por `type`, e `Enter-SlimeHome` só é chamado no fim de `entrar`. Indo por conta própria, ele não entra. Quando a pessoa pediu, o limite de 15 s ainda o esconde.

**Correção sugerida:** incluir os três estados na lista.

## 11. Comer e trabalhar não viram gosto da casa

**Onde:** `slime-home.ps1:149-155` (`Get-SlimeHomePlan`) e `44-62`.

**O que acontece:** os planos `comer` e `trabalhar` não têm `leisure`, então não abrem uma visita e `Step-SlimeHomeTaste` nunca é chamado. O gosto por `comer` e `cozinhar` nunca muda com a experiência; `horta` e `bancada` só aprendem quando ele vai lá sem ter o que fazer. Isso enfraquece a regra de que ele evolui pelo que vive.

Pode ser intencional: nenhum teste nem comentário encontrado diz. Se não for, abrir a visita também nesses planos.

## 12. Detalhes menores

- **Porta desenhada no lugar errado** (`slime-context.ps1:497`, leitura): `Show-Slime` desenha a porta na posição antiga e só depois `x` vai para o canto. Mudar `x` antes.
- **Prateleira mostra fruta a mais** (`slime-home.ps1:834`, leitura): desconta só 1 fruta carregada, mas a colheita pode render 2 ou 3. O estoque real está certo; só o desenho adianta.
- **`nome` captura frases** (`slime.ps1:899`, leitura): "nome da minha mãe é Ana" troca o nome dele. Aceitar só uma ou duas palavras, ou pedir confirmação.

## O que não foi verificado

- `slime-core.cs` e `slime-life.cs` não foram lidos por inteiro. `slime-refuge.cs` e `slime-routine.cs` foram vistos em parte.
- Nada foi observado na tela. Os efeitos visuais dos itens 2, 4, 9, 10 e 12 vêm do código.
