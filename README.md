# Assistente Slime

Um slime fofo que vive na sua tela do Windows: pula, se espatifa, vira mago, fada, dragão ou unicórnio — e ainda funciona como um assistente do dia a dia.

## Como rodar

```powershell
powershell -STA -NoProfile -ExecutionPolicy Bypass -File slime.ps1
```

Requer Windows com PowerShell 5.1. **Esc** fecha o slime.

## O que ele faz

- **Interação:** arraste, jogue contra as bordas (ele escorre pela parede), faça carinho passando o mouse, clique para ele pular.
- **Fantasia:** formas de mago, fada, dragãozinho e unicórnio, poção que muda a cor, portal e bola de chiclete. Clique direito nele para uma surpresa mágica.
- **Assistente:** lembretes, notas, pomodoro, aviso de água e postura, reação à janela ativa, bateria, downloads e ao copiar.
- **Vínculo:** fome (arraste a frutinha até ele), amizade com níveis que liberam formas, estações do ano e datas especiais.

## Caixinha de comandos

Botão do meio sobre o slime, ou **Ctrl+Alt+L**:

| Comando | Efeito |
|---|---|
| `15 reunião` / `1 h almoço` | lembrete daqui a N minutos |
| `14:30 ligar` | lembrete em um horário |
| `anota comprar pão` / `notas` | guarda e lista notas |
| `lembretes` | lista os lembretes |
| `pomodoro` / `foco 30` / `parar` | ciclo de foco e pausa |
| `agua 30` / `postura 60` | intervalo dos avisos (0 desliga) |
| `nivel` | nível, humor e fome |
| `aniversario 15/03` | data do seu aniversário |
| `clima off` | desliga neve, folhas e pétalas |
| `xp 250` | pula de nível |

## Privacidade

Tudo roda localmente, sem internet. Ele lê apenas o título e o programa da janela ativa, os nomes de arquivos novos na pasta Downloads (para avisar que terminou) e se algo foi copiado — nunca o conteúdo copiado. Nada é gravado ou enviado.

Os dados ficam em `estado.txt`, `notas.txt` e `lembretes.txt`, ao lado do script.

## Teste

Variáveis de ambiente de depuração: `MASCOTE_PREVIEW=arquivo.png` gera uma folha de sprites e sai; `MASCOTE_FORCE` e `MASCOTE_SIM` forçam estados e um mouse simulado.
