# Vontade e fala próprias (parte 2)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** nenhuma fala nem ação de personagem decidida por nós: cada Slime escolhe o que fazer e o que dizer.

**Architecture:** o que já existe é reaproveitado. A fala passa só pelo modelo local (`cerebro/espontaneo.py`); o que o programa precisa dizer a você vira **aviso** do programa. Atos e atividades da casa viram **capacidades**: ficam disponíveis, e a escolha vem do gosto aprendido, com fome, sono e clima pesando.

**Tech Stack:** PowerShell 5.1 + WPF, C# 5, Python (cérebro).

**Spec:** `docs/superpowers/specs/2026-12-29-slimes-juntos-design.md`

## Global Constraints
- Os nomes internos dos atos e atividades não mudam: o aprendizado salvo depende deles.
- Lembretes, erros, respostas a comandos e perguntas de permissão continuam aparecendo, como aviso do programa, sem "eu".
- Privacidade, silêncio, foco e reunião continuam calando e segurando tudo, como hoje.
- A física do corpo (esmagar ao cair, escorrer na parede, reagir ao arrastar) continua: não é escolha.
- Sem modelo local, o Slime fica calado e continua agindo.
- `.ps1`/`.cs` em UTF-8 com BOM e CRLF; `.py`/`.md` sem BOM.

## Review Focus
- Um lembrete ou erro que sumiu por ter virado "fala" (Tarefa 1).
- Os dois nunca dormirem ou comerem e travarem sem saída (Tarefa 3).
- Aprendizado salvo perdido por troca de nome (Tarefa 3).
- Ação escolhida durante reunião, foco ou silêncio (Tarefa 2).
- Sem modelo local, nada quebra (Tarefa 4).

---

### Task 1: Separar aviso do programa e fala dele

**Files:** Modify `slime.ps1` (`Say`, `Test-SlimeSpeech`), `slime-mind.ps1` (`Test-SlimeSpeakable`), todos os `slime*.ps1` com `Say`; Delete `slime-twin.ps1`; Test `tests/Test-Voice.ps1` (novo).

**Produces:** `Notice([string]$text,[int]$frames=200)` para o programa; `Say` mostra só texto do modelo (`-generated`).

- [ ] Teste: `Say 'x' 100 2` não mostra nada; `Say 'x' 100 -generated` mostra; `Notice 'x'` mostra mesmo em silêncio manual quando for resposta a comando.
- [ ] Teste que varre `slime*.ps1`: nenhum `Say` com texto fixo.
- [ ] Ver falhar. Classificar cada chamada: informa você → `Notice` (texto neutro); é o personagem falando → apagar.
- [ ] Apagar `slime-twin.ps1`, suas chamadas e testes (`dividir`/`juntar` incluídos).
- [ ] Suíte completa verde. Commit `Só o modelo fala pelo Slime`.

### Task 2: Reações prontas viram percepções

**Files:** Modify `slime-context.ps1`, `slime-acts.ps1`, `slime.ps1`; Test `tests/Test-Context.ps1`.

**Produces:** `Add-SlimePercept([string]$fact)`: guarda o fato para o próximo pensamento (`estado.fato`), sem disparar ação.

- [ ] Primeiro passo: listar no plano cada reação automática (download, cópia, janela, hora, clima, fruta) com arquivo e linha.
- [ ] Teste: cada evento chama `Add-SlimePercept` e não muda `$q.st`.
- [ ] Ver falhar, implementar, ver passar. Commit `Os eventos viram o que o Slime percebe`.

### Task 3: Atos e casa sem regra obrigatória

**Files:** Modify `slime-mind.cs` (`Acts`, `Gestures`, escolha), `slime-home.ps1` (`Get-SlimeHomePlan`, `Select-SlimeHomeActivity`); Test `tests/Test-Home.ps1`, `tests/Test-Mind.ps1`.

**Produces:**
- `Get-SlimeHomeWeights($taste,$facts) -> [hashtable]`: peso por capacidade (`dormir`, `comer`, `horta`, `cozinhar`, `computador`, `bancada`, `brincar`, `janela`, `tapete`, `planta`, `descansar`). Fome multiplica `comer` e `horta`; sono multiplica `dormir`; noite e chuva pesam, sem obrigar.
- Saem `Min`, `Bid` e os limites fixos dos atos; o custo de energia fica.

- [ ] Teste: com fome 90 e comida, `comer` é o mais provável, mas outra capacidade ainda pode sair; às 23h nada obriga a dormir; sem comida, `comer` tem peso zero.
- [ ] Teste: um arquivo `vida.txt` de exemplo carrega com os mesmos gostos.
- [ ] Ver falhar, implementar, ver passar; reescrever os testes que exigiam as regras antigas.
- [ ] Suíte completa. Commit `O Slime escolhe sem horário nem limite fixo`.

### Task 4: Fala e personalidade de cada um

**Files:** Modify `cerebro/espontaneo.py`, `slime-context.ps1` (pedido), `slime-mind.cs`; Test `tests/cerebro/test_espontaneo.py`, `tests/Test-Mind.ps1`.

**Produces:** `SlimeMind.Traits() -> string[]`: até três traços em palavras, derivados do genoma e do vivido; `estado['personalidade']`.

- [ ] Teste: `DECIDIR` e `FALAR` não fixam temperamento; os traços de `estado` entram no pedido; duas mentes divergentes dão traços diferentes.
- [ ] Teste: modelo ausente devolve `('', [])`.
- [ ] Trocar "humor seco, irônico" pelos traços; os exemplos `TOM` saem, por serem falas de amostra.
- [ ] Ver passar `python -B -m unittest discover -s tests\cerebro`. Commit `Cada Slime pensa com a própria personalidade`.

### Task 5: Ver ao vivo

- [ ] Suíte completa; abrir os dois; medir 60 s de CPU e memória como na parte 1.
- [ ] Pedir ao usuário para observar e dizer o que ficou estranho antes da parte 3.
