# Assistente Slime

Um slime fofo que vive na sua tela do Windows: pula, se espatifa, escorre pelas paredes, vira mago, fada, dragão ou unicórnio — e ainda funciona como assistente do dia a dia.

## Como rodar

```powershell
powershell -STA -NoProfile -ExecutionPolicy Bypass -File slime.ps1
```

Requer Windows com PowerShell 5.1. Mantenha os arquivos `slime*.ps1` juntos na mesma pasta: o `slime.ps1` carrega os outros. Só uma cópia roda por vez; abrir de novo apenas ativa a que já está aberta.

**Para sair:** menu da bandeja do Windows (ícone do Slime) → **Sair**. Pelo mesmo menu você abre Meu Slime, Agenda, Tarefas, Caderno, Cantinho mágico, brinquedos, ativa o modo silencioso e oculta o Slime por 30 min.

## Arquivos

| Arquivo | O que tem |
|---|---|
| `slime.ps1` | programa principal: desenho do Slime (C# embutido), estados, comandos e bandeja |
| `slime-gel.ps1` | física gelatinosa, manchas, gotas e brinquedos (prensa, pinball, cama elástica) |
| `slime-play.ps1` | pousos, brincadeiras, sons e liquidificador |
| `slime-world.ps1` | Cantinho mágico, guarda-roupa e preferências |
| `slime-data.ps1` | leitura e gravação segura do estado |
| `tests/Test-Slime.ps1` | testes automáticos (veja abaixo) |
| `PLANO_*.md` | planos de melhorias e da física gelatinosa |

`husky.ps1` e `mascote.ps1` são mascotes antigos, independentes do Slime.

## O que ele faz

- **Interação:** arraste, jogue contra as bordas (ele se espatifa, escorre e se solta), passe o mouse para carinho, clique para ele pular. Ao se espatifar, chapéus, asas e acessórios somem até o corpo se recompor.
- **Botão direito:** alimentar, trocar skin, liquidificador, surpresa mágica, cantinho mágico, colher estrelas, prensa de gelatina, pinball e cama elástica.
- **Fantasia:** formas de mago, fada, dragãozinho e unicórnio, chapéus por estação, poção que muda a cor, portal e bola de chiclete.
- **Assistente:** lembretes, agenda, tarefas, notas, pomodoro, avisos de água e postura, reação à janela ativa, bateria, downloads e ao copiar.
- **Vínculo:** fome (arraste a frutinha até ele), níveis que liberam formas, estações do ano e datas especiais.

## Caixinha de comandos

Botão do meio sobre o Slime, ou **Ctrl+Alt+L**:

| Comando | Efeito |
|---|---|
| `15 reunião` / `1 h almoço` / `14:30 ligar` | lembrete em N minutos ou em um horário |
| `amanhã às 19h estudar` | lembrete para amanhã |
| `anota comprar pão` / `notas` | guarda e abre as notas |
| `lembretes` / `tarefas` | abre a agenda ou as tarefas |
| `pomodoro` / `foco 30` / `pausar` / `retomar` / `parar` / `tempo` | ciclo de foco e pausa |
| `pausa 10` / `ciclos 4` | duração da pausa e número de ciclos |
| `agua 30` / `postura 60` | intervalo dos avisos (0 desliga) |
| `expediente 18` | hora do aviso de fim de expediente |
| `comida` | joga uma fruta |
| `liquidificador on/off` | liga ou guarda o liquidificador |
| `prensa` / `pinball` / `cama elástica` / `guardar brinquedo` | brinquedos de gelatina |
| `intensidade suave/padrão/caótico` | força dos efeitos de impacto |
| `casa` / `estrelas` | Cantinho mágico e jogo das estrelas |
| `cor verde/azul/roxo/rosa/amarelo` | cor do Slime |
| `chapeu natal` / `acessorio coroa` | chapéu e acessório |
| `nome Gelinho` / `personalidade carinhoso/curioso/sonolento` | personalização |
| `tamanho pequeno/normal/grande/gigante` / `texto 12/16/20` / `contraste on` / `movimento reduzido` | acessibilidade |
| `som 0-100` / `silencio on` / `balao 1-3` | som, modo silencioso e tempo do balão |
| `fixar on/off` / `monitor 2` | posição e monitor |
| `aniversario 15/03` | data do seu aniversário |
| `clima off` | desliga neve, folhas e pétalas |
| `nivel` / `memorias` / `memorias limpar` | progresso e memórias |
| `privacidade janela\|digitacao\|copia\|downloads on/off` | liga ou desliga cada observação |

## Privacidade

Tudo roda localmente, sem internet. Ele lê apenas o título e o programa da janela ativa, os nomes de arquivos novos na pasta Downloads (para avisar que terminou), se algo foi copiado (nunca o conteúdo) e se há tecla pressionada (para reagir a você digitando; nada é gravado). Cada observação pode ser desligada com `privacidade`.

Os dados ficam em `estado.txt`, `notas.txt` e `lembretes.txt`, ao lado do script (já ignorados pelo git).

## Testes

```powershell
powershell -STA -NoProfile -ExecutionPolicy Bypass -File tests\Test-Slime.ps1          # completo (~6 min)
powershell -STA -NoProfile -ExecutionPolicy Bypass -File tests\Test-Slime.ps1 -Quick   # rápido
```

O teste trabalha numa cópia temporária, então não mexe no seu estado nem no Slime aberto. Ele confere a sintaxe dos scripts, gera a folha de sprites, força estados (queda, espatifar, formas, alertas, comandos) e confere que o `slime-err.log` fica vazio, simula arremessos nas paredes e no teto e verifica a instância única.

Variáveis de depuração: `MASCOTE_PREVIEW=arquivo.png` gera a folha de sprites e sai; `MASCOTE_FORCE=estado1,estado2,...` força um estado a cada 150 quadros; `MASCOTE_SIM=throwleft|throwright|up` simula um arremesso.
