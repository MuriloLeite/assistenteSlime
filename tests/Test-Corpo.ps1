# Corpo e casa: funções tiradas do próprio Slime e executadas sem abrir janela, com o resto simulado.
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path "$root/slime.ps1")) { $root=$PSScriptRoot }
$fail=@()
function Check($name,$ok,$detail='') { if ($ok) { "  ok   $name" } else { "  FALHA $name $detail"; $script:fail+=$name } }
$tokens=$null; $broken=$null
$ast=[Management.Automation.Language.Parser]::ParseFile("$root/slime.ps1",[ref]$tokens,[ref]$broken)
$bodyAst=[Management.Automation.Language.Parser]::ParseFile("$root/slime-body.ps1",[ref]$tokens,[ref]$broken)
function Get-Code($tree,[string]$name) {
    $found=$tree.Find({ param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq $name }.GetNewClosure(),$true)
    if ($found) { $found.Extent.Text } else { "function $name { throw 'não existe: $name' }" }
}
$files='slime-quarto.cs','slime-goals.cs','slime-routine.cs','slime-refuge.cs','slime-stories.cs','slime-mind.cs','slime-core.cs' | ForEach-Object { Join-Path $root $_ }
Add-Type -Path $files -ReferencedAssemblies PresentationFramework,PresentationCore,WindowsBase,System.Xaml
foreach ($name in 'data','world','quarto','home','context','pair') { . "$root/slime-$name.ps1" }
foreach ($name in 'Update-Silence','Reset-SlimeObservation','Queue-Alert','Check-Battery','Show-Slime','Run-Cmd') { . ([scriptblock]::Create((Get-Code $ast $name))) }
foreach ($name in 'Set-FloorSupport','Exit-SlimePerch','Test-PerchBlocked','Update-Perch') { . ([scriptblock]::Create((Get-Code $bodyAst $name))) }

# o que não interessa aqui
function Set-State($new) { $q.st=$new; $q.t=0; $script:stateX=$q.x }
function Stop-SlimeSpeechReaction {}; function Stop-BlenderAudio {}; function Stop-DownloadWatcher {}
function Log-Err($where,$err) { throw $err }
$bubble=[Windows.Controls.Border]::new(); $menuHide=@{Text=''}; $timer=@{Interval=$null}
$mind=@{Focus=$false;Concentrated=$false}
function New-Body { @{ st='idle'; t=0; x=100.0; h=0.0; vh=0.0; vx=0.0; quiet=$false; manualQuiet=$false; contextQuiet=$false; hiddenUntil=[datetime]::MinValue
    fixed=$false; blenderOpen=$false; toy=$null; alerts=[Collections.ArrayList]::new(); sayUntil=-1; soundPlayer=$null; reducedMotion=$false; ctx=''; fr=0
    batAt=$batStart; wasOff=$false; hunger=0; sleepy=0 } }
$batStart=[datetime]::MinValue

# --- 1. em casa os estudos continuam; silêncio de verdade pausa
$pause=[scriptblock]::Create($ast.Find({ param($n) $n -is [Management.Automation.Language.AssignmentStatementAst] -and $n.Left.Extent.Text -eq '$q.refuge.Goals.Paused' },$true).Extent.Text)
$time=[datetime]::new(2026,1,5,12,0,0,[DateTimeKind]::Utc)
$q=New-Body; $q.world=Restore-SlimeWorld ''; $q.refuge=[SlimeRefuge]::new($time); $q.refuge.Goals.Enabled=$true
$room=Get-SlimeQuarto
$q.hiddenUntil=[datetime]::MaxValue; Update-Silence; . $pause
Check 'escondido conta como silêncio' $q.quiet
foreach ($try in @(3,1),@(0,1),@(3,1),@(8,3),@(8,3),@(8,3)) { [void]$room.Do($try[0],$try[1]) }
Check 'em casa, o contraste vira pergunta' ($room.CurrentStudy -and $room.StudyChoice -eq 13) $room.StudyChoice
$before=$room.Tries; $view=@{playMs=0;studyId=0}
foreach ($i in 1..100) { Step-SlimeQuarto $view; if ($view.studyId) { break }; $view.playMs=0 }
$chosen=$view.studyId; $view.playMs=3000; Step-SlimeQuarto $view
Check 'em casa, o experimento do estudo acontece' ($chosen -and $view.playMs -ge 3100 -and $room.Tries -eq $before+1)
foreach ($kind in 'manualQuiet','contextQuiet') {
    $q[$kind]=$true; Update-Silence; . $pause
    $view=@{playMs=3000;toy=3;verb=1;studyId=99}; $before=$room.Tries; Step-SlimeQuarto $view
    Check "$kind pausa o estudo também em casa" ($q.refuge.Goals.Paused -and $room.Tries -eq $before -and $view.playMs -eq 0)
    $q[$kind]=$false
}

# --- 2. silêncio em cima da janela
$own=$bodyAst.Find({ param($n) $n -is [Management.Automation.Language.AssignmentStatementAst] -and $n.Left.Extent.Text -eq '$slimeOwnHeight' },$true)
if ($own) { . ([scriptblock]::Create($own.Extent.Text)) }
$impactForecast=[Collections.ArrayList]::new()
foreach ($state in 'idle','espiar','farejar','sacudir','derreter','sol','tremer','pensar','ver','tocar','ouvir','provar','cochilar','respirar','movement') {
    $q=New-Body; $q.st=$state; $q.quiet=$true; $perch=@{On=$true}; $habitatOn=$true
    $floorY=900.0; $gy0=300.0; $floorMinX=0; $floorMaxX=1000; $minX=0; $maxX=1000
    Update-Perch
    Check "silêncio na janela: $state cai" ($q.st -eq 'fall' -and $q.h -eq 600 -and -not $perch.On) "$($q.st) h=$($q.h)"
}
foreach ($state in 'drag','wall','peel','ceil','toy','blend','flee','float','flutter','inflate') {
    $q=New-Body; $q.st=$state; $q.quiet=$true; $perch=@{On=$true}; $gy0=300.0; Update-Perch
    Check "$state cuida da própria altura" ($q.st -eq $state -and -not $perch.On)
}

# --- 3. sair com ele em casa
$exit=$ast.FindAll({ param($n) $n -is [Management.Automation.Language.TryStatementAst] -and $n.Finally -and $n.Body.Extent.Text -match 'ShowDialog' -and $n.Finally.Extent.Text -match 'Stop-SlimeBrain' },$true) | Select-Object -Last 1
$calls=@($exit.Finally.FindAll({ param($n) $n -is [Management.Automation.Language.CommandAst] },$true) | ForEach-Object { $_.GetCommandName() })
Check 'ao sair, a visita termina antes de salvar e com o cérebro ligado' ($calls -contains 'Close-SlimeHome' -and
    [array]::IndexOf($calls,'Close-SlimeHome') -lt [array]::IndexOf($calls,'Save-State') -and [array]::IndexOf($calls,'Close-SlimeHome') -lt [array]::IndexOf($calls,'Stop-SlimeBrain'))
$gifts=0; function Send-SlimeGift { $script:gifts++ }; function Sync-SlimeHomePanel {}
$brain=@{channel=$null}
$clock=[pscustomobject]@{}; $clock | Add-Member ScriptMethod Stop {}
foreach ($restored in $false,$true) {
    $q=New-Body; $q.mood=50; $q.world=Restore-SlimeWorld ''; $q.soulRestored=$restored; $gifts=0
    $homeView=@{timer=$clock; studyId=0; visit=@{name='dar';ticks=40;hunger=0;sleepy=0;mood=50}}
    Close-SlimeHome
    Check "visita ao fechar, alma restaurada=$restored" ($gifts -eq [int](-not $restored))
}

# --- 4 e 12. volta de casa
$q=New-Body; $q.h=240.0; $q.vh=3.0; $q.vx=5.0; $cv=@{Visibility='Collapsed'}; $homeView=$null
Show-Slime
Check 'volta de casa no chão' ($q.st -eq 'sair' -and $q.h -eq 0 -and $q.vh -eq 0 -and $q.vx -eq 0) "h=$($q.h)"
function Request-SlimeTidy {}; function Step-SlimePlan($now) {}; function Receive-SlimeGift {}; function Watch-SlimeOther($now) {}
function Update-SlimeGround($now) { throw 'basta' }
$q=New-Body; $cv.Visibility='Collapsed'; $maxX=1000; $context.going=$null; $context.selfHome=[datetime]::Now.AddMinutes(-1)
try { Update-SlimeContext } catch { if ("$_" -ne 'basta') { throw } }
Check 'a porta aparece onde ele sai' ($q.st -eq 'sair' -and $stateX -eq 980) $stateX

# --- 5. bateria
$power=[pscustomobject]@{BatteryChargeStatus=0;BatteryLifePercent=.2;PowerLineStatus='Offline'}
. ([scriptblock]::Create((Get-Code $ast 'Check-Battery').Replace('[Windows.Forms.SystemInformation]::PowerStatus','$power')))
$q=New-Body; $q.quiet=$true; Check-Battery; $q.quiet=$false; Check-Battery
Check 'bateria fraca avisa quando o silêncio acaba' ($q.alerts.Count -eq 1)
Check-Battery
Check 'sem repetir em seguida' ($q.alerts.Count -eq 1)
$q.manualQuiet=$true; Update-Silence; $q.manualQuiet=$false; Update-Silence; Check-Battery
Check 'aviso apagado da fila pelo silêncio volta depois' ($q.alerts.Count -eq 1)

# --- 6. comando comida
foreach ($name in 'Invoke-SlimeMindCommand','Invoke-SlimeMovementCommand','Invoke-SlimeBrainCommand') { Set-Item "function:$name" { $false } }
$ran=[Collections.ArrayList]::new()
function Spawn-Fruit { [void]$ran.Add('fruta') }; function Say($text) { [void]$ran.Add('fala') }; function Send-SlimeTalk($text) { [void]$ran.Add('conversa') }
$q=New-Body; Run-Cmd 'comida'
Check 'comida só solta a fruta' (($ran -join ',') -eq 'fruta') ($ran -join ',')

# --- 7. o segundo segue o ajuste inteiro
$win=@{}; function Test-SlimeParentAlive($id) { $true }; function Sync-SlimeCommands {}
function Get-SlimeSharedSettings($file) { @{ observeWindow=$false; observeDownloads=$false } }
$seen=New-Object 'System.Collections.Generic.HashSet[string]'; [void]$seen.Add('velho')
$q=New-Body; $q.observeWindow=$true; $q.observeDownloads=$true; $q.seededDl=$true; $q.ctx='video'; $q.contextQuiet=$true; $q.quiet=$true; $q.glasses=1; $q.snack=1
Sync-SlimeCompanion
Check 'parar de observar a janela devolve a voz ao segundo' (-not $q.quiet -and -not $q.contextQuiet -and $q.ctx -eq '' -and $q.glasses -eq 0 -and $q.snack -eq 0)
Check 'e esquece os downloads vistos' ($seen.Count -eq 0 -and -not $q.seededDl)

# --- 8. estado estragado volta da cópia
$dir=Join-Path ([IO.Path]::GetTempPath()) ('slime-corpo-'+[guid]::NewGuid().ToString('N')); $copies="$dir\copias"; $file="$dir\estado.txt"
$null=New-Item -ItemType Directory $copies
try {
    if (-not (Get-Command Read-SlimeState -ErrorAction SilentlyContinue)) { function Read-SlimeState($path,$folder) { Read-SlimeData $path ${function:ConvertFrom-SlimeState} } }
    Check 'sem arquivo, começa do zero' (-not (Read-SlimeState $file $copies))
    $good="version=1`r`nxp=123.5`r`nfed=638000000000000000`r`nmood=60`r`nworld={`"city`":`"Natal`"}"
    [IO.File]::WriteAllText("$copies\estado-2026-12-28.txt",$good); [IO.File]::WriteAllText("$copies\estado-2026-12-29.txt",'world={')
    foreach ($bad in '',"version=1`r`nxp=abc","version=1`r`nfed=x","version=1`r`nxp=9`r`nworld={`"city`":") {
        [IO.File]::WriteAllText($file,$bad); $state=Read-SlimeState $file $copies
        Check "volta da cópia: '$($bad -replace '\s+',' ')'" ($state.xp -eq '123.5' -and [IO.File]::ReadAllText($file) -eq $good)
    }
    Check 'o arquivo estragado fica guardado' (@(Get-ChildItem $copies -Filter 'estado.corrompida-*.txt').Count -ge 1)
    [IO.File]::WriteAllText($file,"version=1`r`nxp=7"); Check 'estado bom não é trocado' ((Read-SlimeState $file $copies).xp -eq '7')
    Remove-Item "$copies\*"; [IO.File]::WriteAllText($file,'lixo')
    Check 'sem cópia boa, abre como novo' (-not (Read-SlimeState $file $copies).xp -and @(Get-ChildItem $copies).Count -eq 1)
} finally { Remove-Item -LiteralPath $dir -Recurse -Force }

# --- 9. aviso cortado
$q=New-Body; $q.st='alert'; $q.h=11.0; $q.manualQuiet=$true; Update-Silence
Check 'aviso cortado pelo silêncio volta ao chão' ($q.st -eq 'idle' -and $q.h -eq 0)

# --- 10. digitar não corta a porta
$typing=$ast.FindAll({ param($n) $n -is [Management.Automation.Language.BinaryExpressionAst] -and $n.Operator -eq 'And' -and $n.Left.Extent.Text -eq '$typing' -and $n.Right.Extent.Text -like '$st0 -notin*' },$true) | Select-Object -First 1
foreach ($st0 in 'entrar','passar','sair','idle') {
    $cut=& ([scriptblock]::Create($typing.Right.Extent.Text))
    Check "digitar durante $st0" ($cut -eq ($st0 -eq 'idle'))
}
if ($fail.Count) { "$($fail.Count) falha(s): $($fail -join ', ')"; exit 1 } else { 'Corpo certo.'; exit 0 }
