$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-soul.cs'))) { $root=$PSScriptRoot }
$files=@('slime-mind.cs','slime-senses.cs','slime-instinct.cs','slime-gate.cs','slime-trainer.cs','slime-night.cs','slime-lineage.cs','slime-review.cs','slime-dream.cs','slime-soul.cs') | ForEach-Object { Join-Path $root $_ }
Add-Type -Path $files
function Check($name,$ok) { if (-not $ok) { throw $name }; "  ok   $name" }
function Password([string]$text='Teste de arquivo') { ConvertTo-SecureString $text -AsPlainText -Force }
$work=[IO.Directory]::CreateDirectory((Join-Path $env:TEMP ('slime-soul-'+[guid]::NewGuid().ToString('N')))).FullName
$archive=Join-Path $work 'teste.alma'
$python=(Get-Command python.exe -ErrorAction Stop).Source
$folder=Join-Path $work 'cerebro\dados'
[void][IO.Directory]::CreateDirectory($folder)
Copy-Item "$root\cerebro\alma.py","$root\cerebro\banco.py" "$work\cerebro"
try {
    [IO.File]::WriteAllLines("$work\estado.txt",@('version=1','claude=1','internet=1','privacidade=aberto','observeWindow=1','lerTela=1'))
    [IO.File]::WriteAllText("$work\vida.txt",([SlimeMind]::new(11)).Save())
    [IO.File]::WriteAllText("$work\notas.txt",'Texto de teste')
    [IO.File]::WriteAllText("$work\lembretes.txt",'[]')
    [IO.File]::WriteAllText("$folder\config.json",'Configuração local')
    $m=[SlimeMoment]::new(); $m.Time=[datetime]::UtcNow; $m.Act=2
    [SlimeMoments]::Append("$folder\momentos",$m)
    $m.Time=$m.Time.AddDays(-200)
    [SlimeMoments]::Append("$folder\momentos",$m)
    [SlimeMoments]::Thin("$folder\momentos",[datetime]::UtcNow)
    [void][IO.Directory]::CreateDirectory("$folder\redes")
    [IO.File]::WriteAllBytes("$folder\redes\atual.bin",([SlimeNet]::new(4)).Save())
    $night=[SlimeNight]::new("$folder\momentos","$folder\redes",4)
    $night.BeginFamily(1,[datetime]::UtcNow,[SlimeNet]::new(4))
    $dbTest=Join-Path $work 'cerebro\fixture.py'
    [IO.File]::WriteAllText($dbTest,@'
import sys
from banco import Banco
b=Banco(sys.argv[1])
b.executar("insert into fatos(texto) values('Fato local')")
b.executar("insert into concessoes(acao,alvo) values('mover','Pasta')")
b.executar("insert into estado values('pasta:privada','caminho')")
b.executar("insert into envios(corpo) values('Mensagem')")
b.fechar()
'@)
    & $python -B $dbTest $folder
    if ($LASTEXITCODE) { throw 'Banco de teste' }
    $task=[SlimeSoul]::Begin($work,$archive,$python,(Password),$false)
    [void]$task.GetAwaiter().GetResult()
    $data=[IO.File]::ReadAllBytes($archive)
    Check 'exportação cifrada' (-not [Text.Encoding]::UTF8.GetString($data).Contains('Texto de teste'))
    function Reject($name,$bytes,$pass) {
        $bad=Join-Path $work 'invalido.alma'
        [IO.File]::WriteAllBytes($bad,$bytes)
        $failed=$false
        try { $path=[SlimeSoul]::Prepare($work,$bad,$python,$pass) } catch { $failed=$true }
        Check $name ($failed -and [IO.File]::ReadAllText("$work\notas.txt") -eq 'Texto de teste')
    }
    Reject 'senha errada' $data (Password 'Outra senha')
    $altered=$data.Clone(); $altered[90]=$altered[90] -bxor 1
    Reject 'arquivo alterado' $altered (Password)
    Reject 'arquivo cortado' $data[0..80] (Password)
    $future=$data.Clone(); $future[9]=50
    Reject 'versão futura' $future (Password)
    $stage=[SlimeSoul]::Prepare($work,$archive,$python,(Password))
    $source=(Get-ChildItem "$stage\cerebro\dados\momentos" -Filter '*.sum').FullName
    $source=[IO.Path]::ChangeExtension($source,'.bin')
    Check 'resumo acompanha as fontes' ([SlimeMoments]::CheckedSummary($source,[SlimeMoments]::Read($source)).Length -gt 0)
    Check 'exportação preserva o placar da linhagem' ((Get-FileHash "$stage\cerebro\dados\redes\filho.bin").Hash -eq
        (Get-FileHash "$folder\redes\filho.bin").Hash)
    $settings=[IO.File]::ReadAllText("$stage\estado.txt")
    Check 'acessos excluídos' ($settings -match 'internet=0' -and $settings -match 'claude=0' -and
        $settings -match 'privacidade=fechado' -and $settings -match 'lerTela=0' -and -not (Test-Path "$stage\cerebro\dados\config.json"))
    & $python -B "$work\cerebro\alma.py" validar "$stage\cerebro\dados\vida.db"
    Check 'banco sem pastas nem concessões' ($LASTEXITCODE -eq 0)
    [IO.File]::WriteAllText("$work\notas.txt",'Estado anterior')
    $failed=$false
    try {
        [void][SlimeSoul]::Apply($work,$stage,[Action]{throw [IO.IOException]::new('Disco cheio')})
    } catch { $failed=$true }
    Check 'disco cheio restaura estado anterior' ($failed -and [IO.File]::ReadAllText("$work\notas.txt") -eq 'Estado anterior' -and
        (Test-Path "$folder\vida.db") -and -not (Test-Path "$work\.alma-troca"))
    $stage=[SlimeSoul]::Prepare($work,$archive,$python,(Password))
    $backup=[SlimeSoul]::Apply($work,$stage,$null)
    Check 'troca e cópia do estado anterior' ([IO.File]::ReadAllText("$work\notas.txt") -eq 'Texto de teste' -and
        [IO.File]::ReadAllText("$backup\notas.txt") -eq 'Estado anterior' -and
        [IO.File]::ReadAllText("$folder\config.json") -eq 'Configuração local' -and
        (Test-Path "$folder\redes\atual.bin") -and (Test-Path "$folder\momentos"))
} finally { [IO.Directory]::Delete($work,$true) }
