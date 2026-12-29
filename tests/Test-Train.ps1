# Testes locais do treino. Os dias são sintéticos, em UTC.
param([switch]$Phase0=$true)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-instinct.cs'))) { $root=$PSScriptRoot }
$files=@('slime-mind.cs','slime-senses.cs','slime-instinct.cs','slime-trainer.cs') | ForEach-Object { Join-Path $root $_ }
Add-Type -Path ($files + (Join-Path $PSScriptRoot 'SlimeTrainChecks.cs'))
[SlimeTrainChecks]::Run()
if ($Phase0) {
    . "$root/slime-mind.ps1"
    function Get-SlimeContext { [SlimeContext]::new() }
    function Log-Err($where,$err) { throw $err }
    function Save-SlimeInstinct {}
    function Sample-Reaction([string]$reaction) {
        $previousSample=$null
        $mind=[SlimeMind]::new(12)
        $senses=[SlimeSenses]::new()
        $momentFolder=Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString())
        $review=[pscustomobject]@{ Stalled=$false }
        $review | Add-Member ScriptMethod Observe {}
        try {
            $mind.Step(1,10,$false,$false,0)
            Write-SlimeMoment $false
            $mind.Step(.1,10,$false,$false,0)
            [void]$mind.Decide()
            $mind.Event($reaction,8)
            Write-SlimeMoment $false
            $file=Get-ChildItem -LiteralPath $momentFolder -Filter '*.bin' | Select-Object -First 1
            $rows=[SlimeMoments]::Read($file.FullName)
            $bytes=[IO.File]::ReadAllBytes($file.FullName)
            $inputs[$reaction]=[Convert]::ToBase64String($bytes,16,48)
            $repeat=[SlimeMoments]::Read($file.FullName)
            if ($repeat[0].Decisions.Count -ne 1 -or $repeat[0].Decisions[0].Id -ne $rows[0].Decisions[0].Id) {
                throw 'Reabrir mudou o crédito.'
            }
            if ($rows.Count -ne 2 -or $rows[0].Decisions.Count -ne 1) { throw 'Sem vínculo com a entrada inicial.' }
            $d=$rows[0].Decisions[0]
            if ($d.Id -ne 1 -or $d.InputIndex -ne 0 -or $d.Result -ne $mind.LastReward -or
                -not [double]::IsNaN($rows[1].Reward)) { throw 'Resultado deslocado.' }
            $rows[0]
        } finally {
            foreach ($ext in '*.bin','*.dec') {
                if (Test-Path -LiteralPath $momentFolder) {
                    Get-ChildItem -LiteralPath $momentFolder -Filter $ext -File | Remove-Item
                }
            }
            if (Test-Path -LiteralPath $momentFolder) { [IO.Directory]::Delete($momentFolder) }
            $script:previousSample=$null
            $script:samplesInWindow=0
        }
    }
    $inputs=@{}
    [SlimeTrainChecks]::CheckDecisionInputs((Sample-Reaction pet),(Sample-Reaction throw))
    if ($inputs.pet -cne $inputs.throw) { throw 'A reação alterou os bytes da entrada anterior.' }
    '  ok   48 bytes de entrada idênticos para retornos opostos'
}
'Trabalho de treino: tudo certo.'
