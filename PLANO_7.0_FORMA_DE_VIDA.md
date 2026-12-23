# Slime 7.0 — Forma de vida

Ele deixa de sortear o que faz e passa a ter motivos. A luz dentro do gel é ele; a gelatina é o corpo. A tela é o habitat, a máquina é o clima, e a divisão cria uma linhagem.

## Regras que não mudam
- Nunca persegue o mouse (olhar pode). Tom adulto, seco, sem diminutivo, quase sem exclamação.
- Fechar fecha na hora. Visuais permanecem ao espatifar; rastro segue a cor do visual.
- Nada sai do computador; nunca gravar título de janela, nome de arquivo ou texto de lembrete.
- Usa menos processador que a 6.0. Reflexos (arrasto, parede, aviso, brinquedo, liquidificador) vencem a vontade.
- Sem morte, doença, culpa ou barras na tela. A mente não mexe em cor escolhida, chapéu, tamanho, silêncio, modo fixo nem pomodoro.

## Mente (slime-mind.cs + slime-mind.ps1)
- Impulsos: fome, fadiga, sono, tédio, curiosidade, afeto, medo; escolha por utilidade em "cenas" (60 a 80% do tempo em repouso).
- Humor lento guarda o tratamento ($q.mood = 50 + 50·prazer); treino leve pelo carinho e pelo arremesso.
- Sono de dois processos; 16 lugares da tela com gosto e medo.
- Genoma, mitose, fusão e herança do vivido: o filho recebe parte dos lugares, truques e humor do pai.
- Comando `por que`; janela `mente`; `diario` com fatos reais; porteiro de falas (menos balões, sem cobrança).
- Dados em `vida.txt` e `diario.txt`, separados de `estado.txt`; `memorias limpar` apaga os dois.

## Corpo e habitat (slime-core.cs, slime-life.cs, slime-habitat.cs, slime-body.ps1)
- Respiração, olhar em saltos, piscadas irregulares, núcleo luminoso que pulsa com a ativação.
- Janelas como terreno (só retângulos e classe, nunca títulos): sobe, anda junto, cai se a janela sumir.
- Clima: carga do processador é calor, bateria é energia, madrugada escurece o corpo e acende o núcleo.

## Contratos (slime-mind.ps1)
`Initialize-SlimeMind`, `Send-SlimeState old new`, `Send-SlimeMood delta`, `Send-SlimeEvent pet|gentle|throw|poke|split|join`, `Test-SlimeSpeech text priority -> bool`, `Invoke-SlimeWill -> bool`, `Update-SlimeMind` (1 Hz), `Invoke-SlimeMindCommand text -> bool`, `Save-SlimeMind`, `Get-SlimeSkin 0|1 -> $null|int[4]`, `Get-SlimeVitals -> @{arousal;valence;energy}`.

## Ficou para depois
Rosto contínuo, prateleira de gel em tela maximizada, atos durante a ausência, digestão visível.

## Fase 2 — aprender e evoluir
- **Aprende o que funciona em cada situação:** o valor de cada ato depende do contexto (hora, digitando/parado/fora, categoria de janela, humor), com regra delta; carinho e fruta premiam, arremesso e interrupção punem.
- **Aprende a sua rotina:** presença por faixa de meia hora (dia útil e fim de semana). Acorda antes de você chegar, fica quieto nas suas horas concentradas. Só contagens e horas.
- **Antecipa:** associa "depois de X costuma vir Y" (ex.: fim de reunião, arremesso) e age antes; desaprende se parar de acontecer.
- **Aprende quando falar:** fala bem recebida aumenta a chance, fala seguida de silêncio ou arremesso diminui.
- **Habitua e sensibiliza:** o quinquagésimo susto pesa menos que o primeiro; maus-tratos seguidos pesam mais.
- **Evolui:** estágios (broto, jovem, adulto, veterano) por tempo vivido e coisas aprendidas, sem regredir nem morrer; o temperamento deriva devagar com o que viveu; o núcleo ganha um ponto em órbita a cada hábito aprendido.
- **Transparência:** `por que`, `o que aprendeu` e `esquecer`.
- **Prova:** simulação de semanas em que cada item acima muda o comportamento na direção certa.
