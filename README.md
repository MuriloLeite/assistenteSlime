# Assistente Slime

Um slime fofo que vive na sua tela do Windows: pula, se espatifa, escorre pelas paredes, vira mago, fada, dragão ou unicórnio — e ainda funciona como assistente do dia a dia.

## Como rodar

```powershell
powershell -STA -NoProfile -ExecutionPolicy Bypass -File slime.ps1
```

Requer Windows com PowerShell 5.1. Mantenha os arquivos `slime*.ps1` e `slime*.cs` juntos na mesma pasta: o `slime.ps1` carrega os outros. Só uma cópia roda por vez; abrir de novo apenas ativa a que já está aberta.

**Para sair:** menu da bandeja do Windows (ícone do Slime) → **Sair**. Pelo mesmo menu você abre Meu Slime, Agenda, Tarefas, Caderno, Refúgio, brinquedos, ativa o modo silencioso e oculta o Slime por 30 min.

## Arquivos

| Arquivo | O que tem |
|---|---|
| `slime.ps1` | programa principal: estados, comandos e bandeja |
| `slime-gel.ps1` | física gelatinosa, manchas, gotas e brinquedos (prensa, pinball, cama elástica) |
| `slime-twin.ps1` | segundo Slime (divisão em dois) e a interação entre eles |
| `slime-when.ps1` | horários e durações em linguagem natural (lembretes, agenda, foco, água, postura) |
| `slime-audio.ps1` | reação ao volume e ao mudo do Windows (só lê o volume mestre; não ouve nem grava áudio) |
| `slime-play.ps1` | pousos, brincadeiras, sons e liquidificador |
| `slime-world.ps1` | Refúgio, guarda-roupa e preferências |
| `slime-data.ps1` | leitura e gravação segura do estado |
| `slime-core.cs` | desenho do Slime, partículas e Windows (C#) |
| `slime-mind.ps1` / `.cs` | impulsos, escolha, aprendizado, genoma |
| `slime-diary.ps1` | diário |
| `slime-body.ps1`, `slime-life.cs`, `slime-habitat.cs` | respiração e olhar, janelas como terreno, clima |
| `slime-test.ps1` | comandos de depuração (só carrega em teste) |
| `tests/Test-Slime.ps1` | testes automáticos (veja abaixo) |
| `PLANO_*.md` | planos de melhorias e da física gelatinosa |

`husky.ps1` e `mascote.ps1` são mascotes antigos, independentes do Slime.

## Forma de vida (7.0)

- **Vontade própria:** não sorteia mais o que faz. Fome, sono, tédio, curiosidade, afeto e medo decidem; `por que` explica a última escolha.
- **Aprende:** o que vale a pena em cada situação, a sua rotina, o que costuma vir depois de quê e quando falar. `aprendeu` mostra, `esquecer` apaga o aprendido.
- **Evolui:** quatro estágios, temperamento que muda com o tratamento, e a luz do corpo cresce e ganha pontos em órbita. Ao dividir, o filho herda parte do que o pai viveu.
- **Corpo:** respira, pisca, olha em volta e tem uma luz que pulsa dentro do gel.
- **Habitat:** sobe no topo das janelas; processador ocupado é calor, bateria é energia, madrugada escurece.
- **Diário:** `diario` conta o que aconteceu; `mente` mostra o que se passa nele.

## O que ele faz

- **Interação:** arraste, jogue contra as bordas (ele se espatifa, escorre e se solta), passe o mouse para carinho, clique para ele pular (cutucar demais o irrita). O tom das falas é seco e irônico, e ele comenta o que você faz (planilha, código, reunião, conversa, erros, madrugada). Os gêmeos também conversam entre si, se emburram e provocam um ao outro. Ao se espatifar, chapéus, asas e acessórios somem até o corpo se recompor.
- **Tamanho:** liquidificador e brinquedos acompanham o tamanho do Slime (`tamanho pequeno`, `grande`, etc.).
- **Gêmeos:** além de abraço, toca aqui, trombada, pulo e torre, eles jogam pega-pega, fazem cabo de guerra com um fio de gel que arrebenta, apostam corrida até a parede, conversam, ficam emburrados e o gêmeo come metade da fruta (às vezes rouba tudo). Assistem o Slime nos brinquedos e no liquidificador, e um fio de gel liga os dois ao dividir e ao juntar. Contornam o liquidificador e os brinquedos. Arremessar um contra o outro funde os dois.
- **Volume:** ele comenta quando você muda o som para mudo, volta o som ou deixa muito alto (respeita o modo silencioso).
- **Dividir:** `dividir` (ou menu do botão direito) cria um segundo Slime de metade do tamanho. Arraste o pequeno para cima do outro, ou use `juntar`, para voltar a um só.
- **Botão direito:** alimentar, trocar skin, liquidificador, surpresa mágica, refúgio, colher estrelas, prensa de gelatina, pinball, cama elástica e esconder.
- **Esconder:** ele some da tela, mas segue ativo; lembretes chegam pela notificação do Windows. Volta com Ctrl+Alt+H, pela bandeja (duplo clique) ou abrindo o Slime de novo.
- **Fantasia:** formas de mago, fada, dragão e unicórnio, chapéus por estação, poção que muda a cor, portal e bola de chiclete.
- **Assistente:** lembretes, agenda, tarefas, notas, pomodoro, avisos de água e postura, reação à janela ativa, bateria, downloads e ao copiar.
- **Vínculo:** fome (arraste a frutinha até ele), níveis que liberam formas, estações do ano e datas especiais.

## Caixinha de comandos

Botão do meio sobre o Slime, ou **Ctrl+Alt+L**:

| Comando | Efeito |
|---|---|
| `15 reunião` / `1 h almoço` / `14:30 ligar` | lembrete em N minutos ou em um horário |
| `reunião às 15h` / `reunião com a Ana às 15h30` | horário do dia; se já passou, vira amanhã (ou à tarde, para 1h a 7h) |
| `daqui a 2 horas ligar` / `em 1h30 almoço` / `daqui a meia hora café` | tempo relativo, sem contar minutos |
| `amanhã às 9h dentista` / `sexta 14h reunião` / `meio-dia almoço` | dia e horário (dia da semana, hoje, amanhã, depois de amanhã) |
| `15h reunião` | de 7h a 23h é horário do dia; abaixo disso (`2h x`) continua sendo daqui a 2 horas |
| `anota comprar pão` / `notas` | guarda e abre as notas |
| `lembretes` / `tarefas` | abre a agenda ou as tarefas |
| `pomodoro` / `foco 30` / `foco 1h30` / `foco meia hora` / `pausar` / `retomar` / `parar` / `tempo` | ciclo de foco e pausa |
| `pausa 10` / `ciclos 4` | duração da pausa e número de ciclos |
| `agua 30` / `agua 1h` / `postura 60` | intervalo dos avisos (0 ou `off` desliga) |
| `expediente 18` | hora do aviso de fim de expediente |
| `comida` | joga uma fruta |
| `liquidificador on/off` | liga ou guarda o liquidificador |
| `dividir` / `juntar` | o Slime se divide em dois, cada um com metade do tamanho, e eles interagem (abraço, toca aqui, trombada, cochilo juntos) |
| `prensa` / `pinball` / `cama elástica` / `guardar brinquedo` | brinquedos de gelatina |
| `intensidade suave/padrão/caótico` | força dos efeitos de impacto |
| `tom suave/normal/ácido` | muda o tom das falas (um complemento ocasional); fica salvo |
| `resumo` ou `resumo hoje` | tempo ligado, xp ganho, nível, tarefas, foco e humor do dia |
| `casa` / `estrelas` | Refúgio e jogo das estrelas |
| `por que` / `mente` / `diario` | a última escolha, o estado da mente e o diário |
| `aprendeu` / `esquecer` | o que ele aprendeu; apaga o aprendizado |
| `cor verde/azul/roxo/rosa/amarelo` | cor do Slime |
| `chapeu natal` / `acessorio coroa` | chapéu e acessório |
| `nome Gelinho` / `personalidade carinhoso/curioso/sonolento` | personalização |
| `tamanho pequeno/normal/grande/gigante` / `texto 12/16/20` / `contraste on` / `movimento reduzido` | acessibilidade |
| `som 0-100` / `silencio on` / `balao 1-3` | som, modo silencioso e tempo do balão |
| `fixar on/off` / `monitor 2` | posição e monitor |
| `aniversario 15/03` | data do seu aniversário |
| `esconder` / `aparecer` | some da tela e continua ativo; **Ctrl+Alt+H** alterna |
| `clima off` | desliga neve, folhas e pétalas |
| `nivel` / `memorias` / `memorias limpar` | progresso e memórias |
| `privacidade janela\|digitacao\|copia\|downloads on/off` | liga ou desliga cada observação |

## Cérebro (8.0, fase 0)

Um processo em Python (3.11 ou mais novo), separado do desenho, ligado por um canal local só do seu usuário. Sem Python ou sem a pasta `cerebro\`, o Slime funciona como antes. Ainda não usa internet, não chama nenhuma API e não custa nada.

| Arquivo | O que faz |
| --- | --- |
| `slime-brain.ps1` / `slime-channel.cs` | inicia, reinicia e encerra o cérebro; troca mensagens |
| `slime-senses.cs` | sentidos com relógio próprio e o registro de momentos |
| `cerebro\` | canal, banco (`vida.db`), portão de permissões e ciclo de pensamento |

- `dorme` desliga o cérebro para tudo que não seja pensar; `acorda` desfaz. A escolha sobrevive ao reinício.
- Os dados ficam em `cerebro\dados\` (fora do git): banco, 7 cópias diárias e momentos (48 números a cada 10 s, sem texto nem título de janela). `memorias limpar` apaga os momentos.

## Conversa (8.0, fase 2)

Usa só o Claude Haiku 5.5, pago à parte na sua conta do Claude Console. Teto padrão: US$ 5 por mês (`cerebro\dados\config.json`: `{"teto_usd": 5}`).

Para ligar, uma vez:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File cerebro\preparar.ps1
```
```powershell
cerebro\.venv\Scripts\python.exe -m keyring set slime-8 anthropic
```

Depois reabra o Slime e digite `claude on`.

| Comando | O que faz |
| --- | --- |
| `? texto`, ou frase terminada em `?` | conversa |
| `conta mais` | o resto da resposta |
| `claude on/off`, `privacidade fechado/resumo/aberto` | as chaves |
| `o que você sabe de mim`, `isso está errado`, `esquece isso`, `não guarda isso` | sua memória |
| `o que saiu`, `quanto gastei` | conferência |
| `memorias limpar sim` | apaga o que ele aprendeu, inclusive cópias |

### Avisos do Claude Code

`slime-avisa.ps1`, ligado aos ganchos do Claude Code, faz o Slime avisar quando uma tarefa longa termina, falha ou espera você. Só guarda evento, sessão, hora e nome da pasta.

## Privacidade

De fábrica, nada sai do computador. `claude on` é a única porta para fora e só você a abre.

| Nível | O que vai para a Anthropic quando o Claude está ligado |
| --- | --- |
| `privacidade fechado` (padrão) | o que você digitar para ele, a data e a hora, e fatos que você mesmo disse |
| `privacidade resumo` | também fatos deduzidos e a contagem de conversas do dia |
| `privacidade aberto` | também lembretes e tarefas, quando ele pedir para ver |

- `o que saiu` mostra o texto exato de cada envio. Senhas e chaves são barradas antes.
- Sem captura de tela, câmera ou microfone. Título de janela nunca é gravado nem enviado.
- Os dados enviados seguem a política de retenção da Anthropic.

Os dados ficam em `estado.txt`, `notas.txt`, `lembretes.txt`, `vida.txt` e `diario.txt`, ao lado do script (já ignorados pelo git).

## Testes

```powershell
powershell -STA -NoProfile -ExecutionPolicy Bypass -File tests\Test-Slime.ps1          # completo (~2 min)
powershell -STA -NoProfile -ExecutionPolicy Bypass -File tests\Test-Slime.ps1 -Quick   # rápido
python -m unittest discover -s tests\cerebro                               # só o cérebro
```

O teste trabalha numa cópia temporária, então não mexe no seu estado nem no Slime aberto. Ele confere a sintaxe dos scripts, gera a folha de sprites, força estados (queda, espatifar, formas, alertas, comandos) e confere que o `slime-err.log` fica vazio, simula arremessos nas paredes e no teto e verifica a instância única.

Variáveis de depuração: `MASCOTE_PREVIEW=arquivo.png` gera a folha de sprites e sai; `MASCOTE_FORCE=estado1,estado2,...` força um estado a cada 150 quadros; `MASCOTE_SIM=throwleft|throwright|up` simula um arremesso.
