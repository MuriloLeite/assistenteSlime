# Comentário no meio da linha não pode engolir código: compila, não avisa e o efeito some. Sem janela.
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path "$root/slime-mind.cs")) { $root=$PSScriptRoot }
function Check($name,$ok,$detail='') { if (-not $ok) { throw "$name $detail" }; "  ok   $name" }

# Textos vêm antes para que "http://" e '#FFF' não pareçam comentário.
$csToken=[regex]'@"(?:[^"]|"")*"|"(?:\\.|[^"\\\r\n])*"|''(?:\\.|[^''\\\r\n])+''|/\*[\s\S]*?\*/|//[^\r\n]*'
function Get-CsComments([string]$text) {
    foreach ($m in $csToken.Matches($text)) {
        if ($m.Value.StartsWith('//')) { @{ line=$text.Substring(0,$m.Index).Split("`n").Count; text=$m.Value } }
    }
}
function Get-PsComments([string]$text) {
    $problems=$null
    foreach ($t in [Management.Automation.PSParser]::Tokenize($text,[ref]$problems)) {
        if ($t.Type -eq 'Comment' -and -not $t.Content.StartsWith('<#')) { @{ line=$t.StartLine; text=$t.Content } }
    }
}
# Prosa não termina em ";" nem fecha chamada com ");". Uma frase com ponto e vírgula no meio passa.
# Não pega tudo: um argumento ou um "if (x)" engolido, sem ";", continua invisível.
function Test-SwallowedCs([string]$comment) {
    if ($comment -match '\w\((?:[^()]|\([^()]*\))*\)\s*;') { return $true }
    [bool]@($comment -split '//' | Where-Object { $_ -match ';[\s}]*$' }).Count
}
function Test-SwallowedPs([string]$comment) {
    $comment -match '[;}]\s*$' -or $comment -match ';\s*\$(?!null\b)[\w.:]+\s*[-+*/]?=[^=]'
}
function Find-Swallowed([string]$name,[string]$text) {
    $cs=$name -like '*.cs'
    $comments=$(if ($cs) { Get-CsComments $text } else { Get-PsComments $text })
    foreach ($c in $comments) {
        if ($(if ($cs) { Test-SwallowedCs $c.text } else { Test-SwallowedPs $c.text })) { "${name}:$($c.line): $($c.text)" }
    }
}

# o próprio detector, com o caso que aconteceu em slime-mind.cs
$bad='Put(sb, "w", Join(Wt));   // os gestos vão nas linhas act. Put(sb, "now", Join(Now)); Put(sb, "actnow", Join(ActNow));'
Check 'acha a gravação engolida' (@(Find-Swallowed 'x.cs' "int a;`r`n$bad") -like 'x.cs:2:*').Count
Check 'acha a atribuição engolida' @(Find-Swallowed 'x.cs' 'a=1; // um aviso. b=2;').Count
Check 'acha com outro comentário depois' @(Find-Swallowed 'x.cs' 'a=1; // um aviso. b=2; // outro').Count
Check 'acha a atribuição engolida no PowerShell' @(Find-Swallowed 'x.ps1' '$a=1 # um aviso; $q.b=2').Count
Check 'acha o bloco engolido no PowerShell' @(Find-Swallowed 'x.ps1' '$a=1 # um aviso; if ($b) { Do-It }').Count
$good='var u="http://a.b/c;"; var v=@"c:\"; char c=''"''; /* f(x); */ // sai do lugar (x += vx; vx *= .99); fora isso, vale o primeiro'
Check 'texto e prosa não são código' (-not @(Find-Swallowed 'x.cs' $good).Count)
Check 'texto e prosa não são código no PowerShell' (-not @(Find-Swallowed 'x.ps1' '$a=''# b;'' # 0 principal; $null = visual atual').Count)

$files=@(Get-ChildItem $root -File | Where-Object { $_.Name -like 'slime*.cs' -or $_.Name -like 'slime*.ps1' })
if (Test-Path "$root/cerebro/voz.cs") { $files+=Get-Item "$root/cerebro/voz.cs" }
Check 'achou os arquivos' ($files.Count -gt 30) $files.Count
$found=@(foreach ($f in $files) { Find-Swallowed $f.Name ([IO.File]::ReadAllText($f.FullName)) })
Check 'nenhum comentário engole código' (-not $found.Count) ("`n"+($found -join "`n"))
