# Horários e durações em linguagem natural: "reunião às 15h", "daqui a 2 horas", "amanhã 9h", "sexta 14h30", "foco 1h30".
# Carregado por slime.ps1 (dot-source). Só interpreta texto; quem agenda é Add-Rem.

$whenNums = @{ um=1; uma=1; dois=2; duas=2; tres=3; quatro=4; cinco=5; seis=6; sete=7; oito=8; nove=9; dez=10; quinze=15; vinte=20; trinta=30; quarenta=40; meia=0.5; meio=0.5 }
$whenDays = @{ domingo=0; segunda=1; terca=2; quarta=3; quinta=4; sexta=5; sabado=6 }
$durCore = '(?:(?<h>\d+)\s*h(?:oras?)?\s*(?:e\s*)?(?<m>\d{1,2})\s*(?:min\w*)?|(?<n>\d+(?:[.,]\d+)?|uma?|duas?|dois|tres|quatro|cinco|seis|sete|oito|nove|dez|quinze|vinte|trinta|quarenta|meia|meio)\s*(?<u>horas?|h|minutos?|min|m)\b(?:\s+e\s+(?:(?<half>meia)|(?<x>\d+)\s*min\w*))?)'
$clockRx = '(?:\b(?<day>hoje|amanha|depois de amanha|domingo|segunda|terca|quarta|quinta|sexta|sabado)(?:-feira)?\s+)?(?:(?<sp>meio[- ]dia|meia[- ]noite)|(?:\bas\s+)?(?<hh>\d{1,2})(?:\s*h\s*(?<mm>\d{2})?|:(?<mm2>\d{2}))|\bas\s+(?<hha>\d{1,2})\b(?!\s*(?:h|:|min)))(?:\s*(?:da|de)\s+(?<per>manha|tarde|noite|madrugada))?'

# minúsculas e sem acento, mantendo o tamanho do texto (os índices valem para o original)
function Fold-Text([string]$s) {
    $sb = [Text.StringBuilder]::new($s.Length)
    foreach ($ch in $s.ToLowerInvariant().ToCharArray()) { [void]$sb.Append(([string]$ch).Normalize([Text.NormalizationForm]::FormD)[0]) }
    $sb.ToString()
}

function Num-Value([string]$w) {
    if ($w -match '^\d+(?:[.,]\d+)?$') { return [double]::Parse($w.Replace(',','.'),[Globalization.CultureInfo]::InvariantCulture) }
    if ($whenNums.ContainsKey($w)) { return [double]$whenNums[$w] }
    $null
}

function Dur-FromMatch($m) {
    if ($m.Groups['h'].Success) { return [double]$m.Groups['h'].Value*60 + [double]$m.Groups['m'].Value }
    $n = Num-Value $m.Groups['n'].Value; if ($null -eq $n) { return $null }
    $min = if ($m.Groups['u'].Value -like 'h*') { $n*60 } else { $n }
    if ($m.Groups['half'].Success) { $min += 30 } elseif ($m.Groups['x'].Success) { $min += [double]$m.Groups['x'].Value }
    $min
}

# Duração solta em minutos: "45", "45 min", "1h", "1h30", "uma hora e meia", "meia hora". $null se não entender.
function Parse-Minutes([string]$s) {
    $f = ((Fold-Text $s).Trim()) -replace '^(?:por|a cada|cada|de)\s+',''
    if ($f -in 'off','desligar','nunca') { return 0.0 }
    if ($f -match '^\d+$') { return [double]$f }
    $m = [regex]::Match($f, '^' + $durCore + '$')
    if ($m.Success) { return Dur-FromMatch $m }
    $null
}

# Procura um horário no texto. Devolve @{due; start; length} (índices no texto original), @{past=$true} ou $null.
function Find-When([string]$s, [DateTime]$now = [DateTime]::Now) {
    $f = Fold-Text $s
    $m = [regex]::Match($f, '\b(?:daqui\s+(?:a\s+)?|em\s+)' + $durCore)
    if ($m.Success) {
        $min = Dur-FromMatch $m
        if ($null -ne $min -and $min -ge 1 -and $min -le 525600) { return @{ due = $now.AddMinutes($min); start = $m.Index; length = $m.Length } }
    }
    foreach ($cm in [regex]::Matches($f, $clockRx)) {
        $day = $cm.Groups['day'].Value; $per = $cm.Groups['per'].Value
        if ($cm.Groups['sp'].Success) { $hh = if ($cm.Groups['sp'].Value -like 'meio*') { 12 } else { 0 }; $mm = 0 }
        else {
            $hh = if ($cm.Groups['hh'].Success) { [int]$cm.Groups['hh'].Value } elseif ($cm.Groups['hha'].Success) { [int]$cm.Groups['hha'].Value } else { continue }
            $mm = if ($cm.Groups['mm'].Success) { [int]$cm.Groups['mm'].Value } elseif ($cm.Groups['mm2'].Success) { [int]$cm.Groups['mm2'].Value } else { 0 }
        }
        if ($per -in 'tarde','noite' -and $hh -lt 12) { $hh += 12 }
        if ($hh -gt 23 -or $mm -gt 59) { continue }
        $base = $now.Date
        if ($day -eq 'amanha') { $base = $base.AddDays(1) }
        elseif ($day -eq 'depois de amanha') { $base = $base.AddDays(2) }
        elseif ($whenDays.ContainsKey($day)) { $base = $base.AddDays((($whenDays[$day] - [int]$now.DayOfWeek) + 7) % 7) }
        $due = $base.AddHours($hh).AddMinutes($mm)
        if ($due -le $now) {
            if ($day -eq 'hoje') { return @{ past = $true } }
            elseif ($whenDays.ContainsKey($day)) { $due = $due.AddDays(7) }
            elseif ($day -eq '') {
                # sem dia e sem período: "às 3" já passou de manhã vira tarde; senão, amanhã
                if ($per -eq '' -and $hh -ge 1 -and $hh -le 7 -and $due.AddHours(12) -gt $now) { $due = $due.AddHours(12) } else { $due = $due.AddDays(1) }
            }
        }
        return @{ due = $due; start = $cm.Index; length = $cm.Length }
    }
    $null
}

# Texto do dialog da agenda: data exata (dd/MM/yyyy HH:mm) ou só um horário natural. $null se inválido ou já passou.
function Resolve-DueText([string]$s) {
    $s = $s.Trim(); $d = [DateTime]::MinValue
    if ([DateTime]::TryParseExact($s,'dd/MM/yyyy HH:mm',[Globalization.CultureInfo]::InvariantCulture,[Globalization.DateTimeStyles]::None,[ref]$d)) { return $d }
    $w = Find-When $s
    if ($w -and -not $w.past -and $w.start -eq 0 -and $w.length -eq $s.Length) { return $w.due }
    $null
}

# Comando de chat sem formato fixo: "reunião às 15h com a Ana", "daqui a 2 horas ligar", "sexta 14h dentista".
function Add-ChatReminder([datetime]$due, [string]$text) {
    try {
        if (Add-Rem $due $text -Verify) { return $true }
    } catch {}
    Say 'Não consegui confirmar o lembrete.' 240
    return $false
}

function Add-NaturalRem([string]$t) {
    $w = Find-When $t
    if (-not $w) {
        if ($t -notmatch '^(?:me lembra(?:r)?|crie um lembrete|lembrete)\b') { return $false }
        Say 'O que devo lembrar e em qual dia e horário?' 260
        return $true
    }
    if ($w.past) { Say 'Esse horário já passou. Diga o dia, por exemplo amanhã às 9h.' 200; return $true }
    $text = $t.Remove($w.start, $w.length)
    if (Find-When $text) { Say 'Qual dos horários devo usar?' 240; return $true }
    $text = ($text -replace '\s{2,}',' ').Trim()
    $text = $text -replace '^(?:me\s+lembra(?:r)?(?:\s+de)?|lembrar(?:\s+de)?|lembrete|agendar|marcar)\s+',''
    $text = $text -replace '^[\s,:;\-]+','' -replace '[\s,:;\-]+$','' -replace '\s+(?:de|do|da|para|pra|as|às|em|a|daqui)$',''
    if (-not $text -or $text -match '^(?:me lembra(?:r)?|lembrete|lembrar|agendar|marcar|de)$') {
        Say 'O que devo lembrar?' 240
        return $true
    }
    $text = $text.Substring(0,1).ToUpper() + $text.Substring(1)
    $due = $w.due; $now = [DateTime]::Now
    if (-not (Add-ChatReminder $due $text)) { return $true }
    $mins = [int][math]::Round(($due - $now).TotalMinutes)
    $rel = if ($mins -ge 1440) { '{0} d {1} h' -f [math]::Floor($mins/1440), [math]::Floor(($mins % 1440)/60) } elseif ($mins -ge 60) { '{0} h {1:00} min' -f [math]::Floor($mins/60), ($mins % 60) } else { "$mins min" }
    $label = if ($due.Date -eq $now.Date) { 'hoje' } elseif ($due.Date -eq $now.Date.AddDays(1)) { 'amanhã' } else { $due.ToString('dddd dd/MM',[Globalization.CultureInfo]::GetCultureInfo('pt-BR')) }
    Say ("Anotado: $text, $label às $($due.ToString('HH:mm')), daqui a $rel.") 320 1
    $true
}
