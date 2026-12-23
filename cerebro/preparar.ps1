# Cria o ambiente do cérebro e instala os dois pacotes (baixa do PyPI). Rodar de novo não estraga nada.
$ErrorActionPreference = 'Stop'
$venv = Join-Path $PSScriptRoot '.venv'
$py = Join-Path $venv 'Scripts\python.exe'
if (-not (Test-Path $py)) { python -m venv $venv; if ($LASTEXITCODE) { 'Não consegui criar o ambiente. Precisa de Python 3.11 ou mais novo.'; exit 1 } }
& $py -m pip install --disable-pip-version-check -r (Join-Path $PSScriptRoot 'requisitos.txt')
if ($LASTEXITCODE) { 'A instalação falhou. Sem internet? Rode de novo quando houver rede.'; exit 1 }
& $py -c "import anthropic, keyring; print('Pronto: anthropic', anthropic.__version__)"
exit $LASTEXITCODE
