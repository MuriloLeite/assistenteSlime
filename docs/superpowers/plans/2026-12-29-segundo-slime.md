# Segundo Slime (parte 1) e histórico do computador

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** um segundo Slime com cérebro próprio vivendo junto do primeiro, e um histórico do computador visível.

**Architecture:** o segundo é o mesmo programa rodando a partir de uma cópia do código em `perfis\2\`, onde ficam os dados dele (é o que os testes já fazem). Assim ele ganha mente, rede, memória e aprendizado próprios sem mexer no código que presume um Slime só.

**Tech Stack:** PowerShell 5.1 + WPF, C# 5, Python (cérebro).

**Spec:** `docs/superpowers/specs/2026-12-29-slimes-juntos-design.md`

## Global Constraints
- `.ps1`/`.cs` em UTF-8 com BOM e CRLF; `.py`/`.md` sem BOM.
- Os arquivos do primeiro Slime não mudam de lugar e o segundo nunca escreve neles.
- `perfis/` fica fora do git.
- Com `MASCOTE_TEST` definido, o segundo não é aberto.
- Nesta parte cada um tem a sua casa; dividir casa, horta e despensa vai para a parte 2.

## Review Focus
- Privacidade, internet ou silêncio desligados no primeiro precisam valer no segundo (Tarefa 3).
- Fechar o primeiro, ou ele cair, encerra o segundo (Tarefa 3).
- Atualizar o código do perfil não pode apagar os dados dele (Tarefa 2).
- Backup da alma e commit não podem levar `perfis/` sem querer (Tarefa 2).
- Segundo falhando ao abrir não derruba o primeiro (Tarefa 3).

---

### Task 1: Histórico do computador

**Files:** Modify `cerebro/assuntos.py`, `slime-home.ps1` (`New-SlimeHomePanel`), `slime-brain.ps1` (título da janela); Test `tests/cerebro/test_assuntos.py`, `tests/Test-Home.ps1`.

**Produces:** valor `saiu:<quando>` = `{"tema": str, "resumo": str}` (valores antigos em texto continuam valendo); `saber_lista.texto` mostra `AAAA-MM-DD HH:MM · tema` e, na linha seguinte, o resumo; `$ui.history` (Button).

- [ ] Teste: após `pesquisar` com `buscar` falso que devolve "Fruto.", `receber({'acao':'listar'})` envia texto com o tema e "Fruto."; um registro antigo em texto ainda aparece.
- [ ] Rodar `python -B -m unittest tests.cerebro.test_assuntos` e ver falhar.
- [ ] Implementar em `pesquisar`/`registro`/`receber`; ver passar.
- [ ] Teste em `Test-Home.ps1`: clicar `$q.worldUI.history` chama `Send-Brain` com `tipo='saber'`, `acao='listar'`. Ver falhar.
- [ ] Criar o botão "Histórico do computador" abaixo da geladeira; título da janela "Histórico do computador". Ver passar.
- [ ] Commit `Mostra o histórico do computador do Slime`.

### Task 2: Perfil do segundo

**Files:** Create `slime-pair.ps1`, `tests/Test-Pair.ps1`; Modify `.gitignore`, `slime.ps1` (dot-source), `slime-mind.cs`.

**Produces:**
- `Update-SlimeProfile([string]$root,[string]$dir)`: copia `slime*.ps1`, `slime*.cs`, `slime*.json`, `nunca-ler.txt` (se houver) e `cerebro\*.py|*.md|*.json`; nunca toca em `estado.txt`, `vida.txt`, `diario.txt`, `cerebro\dados`.
- `SlimeMind.Diverge()`: aplica `Genome.Mutate` 6 vezes.

- [ ] Teste: pasta com `vida.txt` = "x" e `cerebro\dados\vida.db`; depois de `Update-SlimeProfile` os dois seguem iguais e o código chegou.
- [ ] Teste: duas mentes com a mesma semente, uma com `Diverge()`, têm `Genome.B` diferente.
- [ ] Ver falhar, implementar, ver passar.
- [ ] Acrescentar `perfis/` ao `.gitignore`; conferir que `slime-soul.ps1`/`cerebro/alma.py` empacotam só os caminhos próprios.
- [ ] Commit `Prepara o perfil do segundo Slime`.

### Task 3: Abrir e viver junto

**Files:** Modify `slime-pair.ps1`, `slime.ps1`, `slime-brain.ps1`, `slime-context.ps1`; Test `tests/Test-Pair.ps1`.

**Produces:**
- `Start-SlimeCompanion`: atualiza `perfis\2` e abre `slime.ps1` de lá com `MASCOTE_PERFIL=2`, `MASCOTE_PAI=$PID`, `MASCOTE_VENV=<python do .venv principal>`. Erros vão para `Log-Err`.
- `Test-SlimeParentAlive([int]$id)` → bool; o segundo fecha quando der `$false` (conferido a cada 2 s).
- `Get-SlimeSharedSettings([string]$estado)`: lê privacidade, internet e silêncio do estado do primeiro; o segundo aplica a cada 2 s. Sem conseguir ler, fica com tudo fechado.

- [ ] Testes: `Test-SlimeParentAlive $PID` é verdadeiro e de um processo já encerrado é falso; `Get-SlimeSharedSettings` devolve os valores de um `estado.txt` de exemplo e, com arquivo ausente, privacidade fechada e internet desligada.
- [ ] Ver falhar, implementar, ver passar.
- [ ] `slime-brain.ps1`: usar `MASCOTE_VENV` quando não houver `.venv` local.
- [ ] No primeiro início do segundo (sem `vida.txt`): `$mind.Diverge()` e outra cor base. Ícone da bandeja "Slime 2".
- [ ] Remover `Request-SlimeSplit` e sua chamada (`slime-context.ps1:388`, `:456`), e o `Split-Slime -Resume` do início (`slime.ps1:1079`). O resto do gêmeo sai na parte 2.
- [ ] Suíte completa: `powershell -STA -NoProfile -ExecutionPolicy Bypass -File tests\Test-Slime.ps1` → "Tudo certo".
- [ ] Commit `Abre um segundo Slime com cérebro próprio`.

### Task 4: Ver ao vivo e medir

- [ ] Copiar `estado.txt`, `vida.txt`, `diario.txt` para `vida.antes-do-segundo\` antes da primeira execução.
- [ ] Abrir o Slime; conferir dois processos, aparências diferentes, `perfis\2\vida.txt` criado e o segundo fechando junto.
- [ ] Medir 60 s de CPU e memória com um e com dois; registrar em `docs/plano-implementacao-cognitiva.md`.
- [ ] Parar e avisar o usuário com os números antes da parte 2.
