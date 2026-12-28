param([string]$Preview='')
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot -Parent
if (-not (Test-Path (Join-Path $root 'slime-core.cs'))) { $root=$PSScriptRoot }
Add-Type -AssemblyName PresentationFramework,PresentationCore,WindowsBase,System.Xaml
$files=@('slime-core.cs','slime-life.cs','slime-mind.cs','slime-voice.cs') | ForEach-Object { Join-Path $root $_ }
Add-Type -Path $files -ReferencedAssemblies PresentationFramework,PresentationCore,WindowsBase,System.Xaml
$life=[Life]::new(2)
foreach ($mode in 'limite','erros','tempo') {
    $score=[SlimeVoiceScore]::new()
    foreach ($i in 1..20) {
        $recognized=if ($i -le 4 -or ($mode -eq 'erros' -and $i -eq 5)) { 'Olá' } else { 'Olá, Slime!' }
        $seconds=if ($mode -eq 'tempo' -and $i -eq 20) { 3.01 } else { 3 }
        $score.Record('olá slime',$recognized,$seconds)
        if ($score.Approved -ne ($i -eq 20 -and $mode -eq 'limite')) { throw "Prova de voz $mode" }
    }
}
$blob=[Blob]::new()
$life.Hesitating=$true
$life.HesitationPhase=.5
$life.Run($blob,'idle',0,0,0,0,0,$false)
if ($blob.Hesitation -lt .99) { throw 'Hesitação não abriu a boca' }
$life.HesitationPhase=1
$life.Run($blob,'idle',0,0,0,0,0,$false)
if ($blob.Hesitation -gt .01) { throw 'Hesitação não terminou' }
$life.Hesitating=$false
$character=[SlimeMind]::new(3)
$character.CharacterDay([datetime]::new(2026,1,1))
foreach ($i in 1..80) {
    $character.Event('throw',0)
    $character.TellJoke(0)
    $character.ReactJoke($true)
}
if ($character.CanJoke(0) -or $character.Character[0] -ne 45 -or $character.Character[2] -ne 55) { throw 'Deriva ou piada' }
$character=[SlimeMind]::Parse($character.Save())
if ($character.CanJoke(0)) { throw 'Piada aposentada voltou' }
$character.CharacterDay([datetime]::new(2026,2,1))
$character.Event('throw',0)
if ($character.Character[0] -ge 45) { throw 'Novo mês' }
foreach ($i in 1..4) {
    $character.Feel($i)
    if ($character.Emotion -ne $i) { throw 'Emoção' }
    $character.T+=30
    $character.Feel($i)
    if ($character.Emotion) { throw 'Limite de emoção' }
}
$life.V=-1
foreach ($i in 1..4) { $life.Advance(0.1) }
if ($life.Curve -ge 0 -or $life.Curve -le -1) { throw 'Transição' }
$life.Run($blob,'idle',0,0,0,0,0,$true)
if ($blob.Expression) { throw 'Movimento reduzido' }
$life.Dream=[double[]]@(1,0,0.5,1)
$life.Run($blob,'sleep',0,0,0,0,0,$false)
if ($blob.dreamStretch -le 0 -or $blob.dreamTint -eq 0 -or $blob.dreamGlow -le 0) { throw 'Sonho visível' }
$life.Run($blob,'sleep',0,0,0,0,0,$true)
if ($blob.dreamStretch -or $blob.dreamTint -or $blob.dreamGlow) { throw 'Sonho com movimento reduzido' }
$life.Run($blob,'wake',0,0,0,0,0,$false)
if ($blob.dreamTint) { throw 'Sonho após despertar' }
$life.Thinking=$true
$life.Advance(.25)
$life.Show($blob)
if ($life.Orbit -ne 1 -or ($blob.coreX -eq 0 -and $blob.coreY -eq 0)) { throw 'Órbita ativa' }
$life.Thinking=$false
$life.Advance(.0625)
if ($life.Orbit -le 0 -or $life.Orbit -ge 1) { throw 'Desaceleração' }
$life.Delivered()
$life.Advance(.0625)
$life.Run($blob,'idle',0,0,0,0,0,$false)
if ($life.Reply -le 0 -or $blob.Glow -le $life.Glow) { throw 'Reação à entrega' }
$life.Advance(.25); $life.Advance(.25)
$life.Show($blob)
if ($life.Orbit -or $life.Reply -or $blob.coreX -ne [math]::Round($life.CoreX) -or $blob.coreY -ne [math]::Round($life.CoreY)) {
    throw 'Pensamento residual'
}
$life.Thinking=$true
$life.Advance(.25)
$life.CancelThinking()
if ($life.Orbit -or $life.Reply -or $life.Thinking) { throw 'Cancelamento' }
$life.Thinking=$true
$life.Run($blob,'idle',0,0,0,0,0,$true)
$life.Advance(.25)
$life.Show($blob)
if ($life.Orbit -or $blob.Expression -or $blob.coreX -or $blob.coreY) { throw 'Pensamento com movimento reduzido' }
$morning=[SlimeMind]::new(2)
$before=$morning.Save()
$morning.UneasyMorning()
if (-not $morning.Uneasy -or $before -ne $morning.Save()) { throw 'Manhã arisca altera aprendizado' }
$morning.T+=300
if ($morning.Uneasy) { throw 'Manhã arisca ultrapassou cinco minutos' }
$mind=[SlimeMind]::new(2)
$mind.Hint=[Func[int,double]]{param($i) if ($i -eq 24) { $script:risk } else { [double]::NaN }}
foreach ($i in 1..5) {
    $mind.T+=1000
    $script:risk=0.1
    [void]$mind.MaySpeak()
    $mind.T+=1000
    $script:risk=0.9
    if ($mind.MaySpeak()) { throw 'Risco alto' }
}
if ($mind.Hesitations -ne 3 -or [SlimeMind]::Parse($mind.Save()).Hesitations -ne 3) { throw 'Limite de hesitações' }
if ($Preview) {
    $visual=[Windows.Media.DrawingVisual]::new()
    [Windows.Media.RenderOptions]::SetBitmapScalingMode($visual,'NearestNeighbor')
    $dc=$visual.RenderOpen()
    $dc.DrawRectangle([Windows.Media.Brushes]::SlateGray,$null,[Windows.Rect]::new(0,0,960,480))
    foreach ($i in 0..2) {
        $life=[Life]::new(1)
        $life.V=($i-1)*0.8; $life.Confidence=0.2+0.3*$i; $life.A=0.2+0.3*$i
        foreach ($t in 1..12) { $life.Advance(0.1) }
        foreach ($row in 0..1) {
            $b=[Blob]::new()
            $b.mouth=@(7,2,0)[$i]
            if ($row) { $life.Run($b,'idle',0,0,0,0,0,$false) }
            else { $life.Show($b) }
            $bitmap=[Windows.Media.Imaging.BitmapSource]::Create(64,48,96,96,[Windows.Media.PixelFormats]::Pbgra32,$null,$b.Render(),256)
            $dc.DrawImage($bitmap,[Windows.Rect]::new($i*320,$row*240,320,240))
        }
    }
    $dc.Close()
    $target=[Windows.Media.Imaging.RenderTargetBitmap]::new(960,480,96,96,[Windows.Media.PixelFormats]::Pbgra32)
    $target.Render($visual)
    $encoder=[Windows.Media.Imaging.PngBitmapEncoder]::new()
    $encoder.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($target))
    $stream=[IO.File]::Create($Preview)
    try { $encoder.Save($stream) } finally { $stream.Dispose() }
}
'Expressão: tudo certo.'
