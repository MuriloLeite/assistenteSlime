# Quarto que surpreende — plano de implementação

> **Para quem executa:** skill `executing-plans` ou `subagent-driven-development`, tarefa por tarefa, teste antes do código.

**Objetivo:** em casa, o Slime experimenta dez objetos cujo efeito ele não conhece, diz o que acha que vai acontecer, vê o que acontece, aprende e passa a escolher o que ainda tem a ensinar.

**Arquitetura:** a lógica (previsão, curiosidade, química) é uma classe C# pura, `slime-quarto.cs`, sem tela. Os objetos são dados em `slime-quarto.json`. A casa ganha a atividade `brincar`: sentado à mesa, um objeto por vez, com balão do palpite e da reação. Não há cômodo novo.

**Tecnologia:** PowerShell 5.1 `-STA`, WPF, C# 5 via `Add-Type`. Nenhuma dependência, nenhum modelo de linguagem, nenhum dado seu.

**Origem:** [ideias-vida-artificial.md](ideias-vida-artificial.md), fase A.

## Abordagens consideradas

| Abordagem | Troca | |
|---|---|---|
| Objeto à mesa, um por vez | não mexe no desenho apertado da casa; o mundo é pequeno à vista | **escolhida** |
| Cômodo novo com os dez objetos | mais bonito; pede redesenhar a casa e mover horta e bancada | depois |
| Objetos soltos na área de trabalho | mais vivo; atrapalha o trabalho e mexe na física | depois |

## Regras gerais

- Só roda em casa. Nada sai da máquina.
- `.ps1` e `.cs` em UTF-8 com BOM e CRLF; `.json` e `.md` em UTF-8 sem BOM.
- Variáveis do PowerShell não distinguem maiúsculas: não criar pares como `$q`/`$Q`.
- `movimento_reduzido` continua valendo: sem pulos, só o balão.
- Sem `slime-quarto.json`, ou com ele quebrado, a casa funciona como hoje, só sem `brincar`.
- Commit **só quando pedido**.

## Riscos a cobrir (cada um com teste)

1. Estado salvo corrompido ou enorme → começa do zero, sem erro (tarefa 1).
2. Objeto removido ou renomeado no `.json` depois de salvo → o que sobrou continua aprendido (tarefa 1).
3. `.json` com efeito desconhecido ou verbo faltando → aquele objeto é ignorado (tarefa 3).
4. Ele passar a só repetir o que é gostoso, ou o que é puro acaso (tarefa 2).
5. O estado crescer sem limite em `estado.txt` (tarefa 1: menor que 8 000 caracteres depois de 5 000 experimentos).

## Vocabulário

- **Verbos** (índice 0–3): `cheirar`, `lamber`, `empurrar`, `apertar`.
- **Efeitos** (0–7): `nada`, `gostoso`, `ruim`, `queimou`, `gelou`, `molhou`, `grudou`, `brilhou`. Bons: `gostoso`, `brilhou`. Ruins: `ruim`, `queimou`.
- **Corpo:** `seco`, `quente`, `frio`, `molhado`, `grudento`. `queimou`→quente, `gelou`→frio, `molhou`→molhado, `grudou`→grudento; dura 3 experimentos.
- **Reações** (mudam o efeito do objeto conforme o corpo): molhado + `queimou` → `nada` (chia); quente + `gelou` → `molhou`; grudento + verbo `empurrar` → `grudou`.

### Objetos

Colunas: aparência (o que ele vê) e efeito para cheirar / lamber / empurrar / apertar.

| nome | aparência | cheirar | lamber | empurrar | apertar |
|---|---|---|---|---|---|
| brasa | vermelho, brilha, áspero | nada | queimou | queimou | queimou |
| pimenta | vermelho, brilha, liso | ruim | queimou | nada | ruim |
| cereja | vermelho, liso, doce | gostoso | gostoso | nada | molhou |
| pedra de gelo | azul, brilha, liso | nada | gelou | gelou | gelou |
| poça | azul, liso, mole | nada | molhou | molhou | molhou |
| mel | amarelo, mole, doce | gostoso | gostoso | grudou | grudou |
| cola | branco, mole, azedo | ruim | ruim | grudou | grudou |
| vaga-lume | amarelo, brilha, mole | nada | ruim | brilhou | brilhou |
| meia velha | cinza, áspero, azedo | ruim | ruim | nada | nada |
| caixa surpresa | cinza, áspero, liso | *sorteado a cada vez* | idem | idem | idem |

A caixa surpresa é o controle: ruído puro, que a curiosidade tem de largar.

---

### Tarefa 1: aprender e prever (`slime-quarto.cs`)

**Arquivos:** criar `slime-quarto.cs` e `tests/Test-Quarto.ps1`.

**Produz:**

```csharp
public sealed class SlimeQuarto {
    public SlimeQuarto(int seed);
    public bool Add(string name, string[] looks, string[] effects); // false se inválido; "?" = sorteado
    public int Count { get; }                 // objetos aceitos
    public string Name(int obj);
    public int Body { get; }                  // 0 seco .. 4 grudento
    public int Predict(int obj, int verb);    // efeito 0..7, sem mudar nada
    public int Do(int obj, int verb);         // prevê, aplica reações, aprende, devolve o efeito real
    public int LastGuess { get; }
    public bool LastHit { get; }
    public int Tries { get; }
    public double HitRate(int lastN);         // 0..1, sobre os últimos lastN (até 200)
    public string Save();
    public void Load(string saved);           // texto ruim não muda nada
}
```

Previsão: contagens por chave `característica|verbo` (aparências e `corpo:<estado>`) e por `objeto|verbo|corpo`. Para cada efeito `e`: `soma( ln((n[chave,e]+0,5)/(total[chave]+4)) )`, com a chave do objeto contando três vezes. Vence o maior; sem dado nenhum, `nada`.

- [ ] **Passo 1:** escrever `tests/Test-Quarto.ps1` no formato de `tests/Test-Home.ps1` (função `Check`, `Add-Type` de `$root/slime-quarto.cs`), com os objetos da tabela acrescentados por `Add`:
  - `'sem experiência, palpita nada'`: `Predict(0,1) -eq 0`.
  - `'aprende o que viu'`: depois de `Do(0,1)` três vezes em corpos secos, `Predict(0,1) -eq 3`.
  - `'generaliza pela aparência'`: ensinar brasa e pimenta a lamber; um objeto novo `vermelho, brilha` nunca experimentado prevê `queimou` ao lamber.
  - `'molhado não queima'`: depois de molhou na poça, `Do(brasa,1)` devolve `0`.
  - `'melhora com a experiência'`: 500 experimentos sorteados sem a caixa; acerto dos últimos 100 maior que o dos primeiros 100 em pelo menos 0,2 e maior que 0,75.
  - `'salva e volta'`: `Load(Save())` numa instância nova prevê igual em todos os pares.
  - `'texto ruim não quebra'`: `Load('lixo|;;')` e `Load('x'*100000)` mantêm `Tries -eq 0`.
  - `'objeto retirado'`: carregar numa instância sem a brasa mantém o que sabe sobre a cereja.
  - `'não cresce sem limite'`: depois de 5 000 experimentos, `Save().Length -lt 8000`.
- [ ] **Passo 2:** rodar; esperado: falha porque `slime-quarto.cs` não existe.

```powershell
powershell -STA -NoProfile -ExecutionPolicy Bypass -File tests\Test-Quarto.ps1
```

- [ ] **Passo 3:** implementar. Contagens saturam em 50 (ao passar, todas as da chave caem pela metade), o que também permite desaprender.
- [ ] **Passo 4:** rodar de novo; esperado: todos `ok`.

### Tarefa 2: curiosidade (`slime-quarto.cs`)

**Produz:** `public int Choose();` devolve `obj*4+verbo`.

Para cada par, guardar os últimos 12 acertos e erros. `progresso = |erro da metade antiga − erro da metade recente|`. Par nunca tentado vale `0,6`. Peso: `exp(3*progresso + 0,8*valor)`, onde `valor` é +1 se o último efeito foi bom, −1 se ruim, 0 nos outros. Nunca repetir o par anterior. Em 10% das vezes, sorteio uniforme.

- [ ] **Passo 1:** acrescentar ao teste:
  - `'experimenta de tudo'`: em 400 escolhas seguidas de `Do`, os 40 pares aparecem.
  - `'larga o ruído'`: depois de 1 500 experimentos, nos últimos 500 a caixa surpresa leva menos de 15% das escolhas.
  - `'não vive só do gostoso'`: nos mesmos 500, nenhum par passa de 20%.
  - `'evita o que queima'`: `queimou` é menos de 10% desses 500.
- [ ] **Passo 2:** rodar; esperado: falha em `Choose` inexistente.
- [ ] **Passo 3:** implementar. A janela entra no `Save`/`Load`.
- [ ] **Passo 4:** rodar; esperado: todos `ok`. Se `'larga o ruído'` falhar, ajustar o cálculo de progresso, não o limite do teste.

### Tarefa 3: objetos como dados e brincar em casa

**Arquivos:** criar `slime-quarto.json` e `slime-quarto.ps1`; modificar `slime-home.ps1` (`$slimeHomeActs`, `Get-SlimeHomeRelief`, `Get-SlimeHomePlan`, `Update-SlimeHome`, `Draw-SlimeHomeAction`), `slime-world.ps1` (chave `quarto=''` em `Restore-SlimeWorld`), `slime.ps1` (carregar `slime-quarto.ps1` antes de `slime-home.ps1`), `tests/Test-Slime.ps1` (`New-SlimeCopy` copia também `slime*.json`), `tests/Test-Home.ps1` (carregar o `.cs` e o `.ps1` novos), `tests/Test-Quarto.ps1`.

**Consome:** tarefas 1 e 2.

**Produz:**
- `New-SlimeQuarto([string]$json)` → `[SlimeQuarto]` com os objetos válidos, ou `$null`.
- `Get-SlimeQuarto` → o `[SlimeQuarto]` em `$q.quarto`, criado na primeira vez a partir do `.json` ao lado do script e de `Load($q.world.quarto)`.
- `Step-SlimeQuarto($view)` → um quadro da brincadeira: 0 escolhe, 1–30 mostra o objeto e o palpite, 31 chama `Do`, 32–60 mostra a reação, 61 recomeça. Depois de `Do`, grava `$q.world.quarto`.
- `$slimeHomeActs` ganha `'brincar'`; `Get-SlimeHomePlan` devolve `@{what='brincar';spot='mesa'}`; chuva não impede.
- Alívio de `brincar`: `1` se houve surpresa (`-not LastHit`) na vez, senão `0,2`.

- [ ] **Passo 1:** testes:
  - `'json ruim não derruba a casa'`: `New-SlimeQuarto '{'` é `$null`; um objeto com efeito `voou` é ignorado e os outros entram.
  - `'fome e sono vencem a brincadeira'` (em `Test-Home.ps1`).
  - `'brinca à mesa e aprende'`: com `$homeView.free='brincar'` e `Step` 200 vezes, `Tries -ge 2` e `$q.world.quarto` não vazio.
  - `'movimento reduzido também brinca'`: o mesmo com `$q.reducedMotion=$true`.
- [ ] **Passo 2:** rodar `Test-Quarto.ps1` e `Test-Home.ps1`; esperado: falhas nos nomes novos.
- [ ] **Passo 3:** implementar. O desenho: o objeto como blocos na cor da aparência sobre a mesa; balão `gostoso?` antes e `queimou!` depois, com `New-SlimeLabel`; corpo não seco ganha uma gota, chama, floco ou fio ao lado.
- [ ] **Passo 4:** rodar os dois; esperado: todos `ok`.

### Tarefa 4: caderno e prova visível

**Arquivos:** modificar `slime-quarto.cs`, `slime-quarto.ps1`, `slime-home.ps1` (`Get-SlimeFridgeText`, `Get-SlimeHomeReport`), `slime-brain.ps1` (comando `caderno`), `README.md`, `tests/Test-Quarto.ps1`.

**Produz:**
- `public string[] Notes(int max);` — as últimas anotações, até 30 guardadas: `"objeto,verbo,palpite,efeito"`.
- `Format-SlimeNotebook($quarto)` → linhas como `Achei que lamber a brasa ia ser gostoso. Queimou.`, precedidas de `Acertei 7 dos últimos 10 (240 experimentos).`
- Comando `caderno` abre o texto com `Open-SlimeText`; `caderno limpar` zera o aprendido do quarto. Funciona sem o cérebro local.
- A aba Casa mostra a última linha do caderno; o relato da volta para a rua inclui `descobri: ...` na primeira vez que um par é acertado depois de um erro.

- [ ] **Passo 1:** testes: `'o caderno conta acerto e erro'` (frases exatas para um erro e um acerto), `'caderno limpar zera'`, `'o relato tem a descoberta'`.
- [ ] **Passo 2:** rodar; esperado: falha nos três.
- [ ] **Passo 3:** implementar. No README, três frases: o que é, `caderno`, `caderno limpar`.
- [ ] **Passo 4:** rodar a suíte inteira; esperado: `Tudo certo`.

```powershell
powershell -STA -NoProfile -ExecutionPolicy Bypass -File tests\Test-Slime.ps1
```

## Como saber se deu certo (ao vivo, com você)

Um dia de uso com a casa: o `caderno` mostra o acerto subindo, aparecem palpites errados no começo, e a caixa surpresa vai rareando. Se o balão passar despercebido ou cansar, ajustar o ritmo antes de seguir para o corpo químico (fase B).

## Fora deste plano

Cômodo próprio, objetos novos inventados, material reagindo com material, brincar fora de casa, fala do modelo sobre as descobertas além do relato.
