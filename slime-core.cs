// Parte do Slime que precisa ser rápida: janelas do Windows, som, partículas e o desenho do corpo.
// Compilado por slime.ps1 (Add-Type) junto com os outros slime-*.cs.
using System; using System.Collections.Generic; using System.Runtime.InteropServices;
using System.Windows; using System.Windows.Controls; using System.Windows.Media; using System.Windows.Media.Imaging;

public class W {
 [StructLayout(LayoutKind.Sequential)] public struct PT { public int X, Y; }
 [StructLayout(LayoutKind.Sequential)] public struct Rect { public int Left, Top, Right, Bottom; }
 [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h,int i);
 [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h,int i,int v);
 [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h,IntPtr after,int x,int y,int w,int hgt,uint flags);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out Rect rect);
 [DllImport("user32.dll")] public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);
 [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int k);
 [DllImport("user32.dll")] public static extern bool GetCursorPos(out PT p);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("dwmapi.dll")] public static extern int DwmSetWindowAttribute(IntPtr h,int attribute,ref int value,int size);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, System.Text.StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, System.Text.StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 [DllImport("user32.dll")] public static extern uint GetClipboardSequenceNumber();
 public static bool AnyKeyDown(int[] keys) {
  foreach (int key in keys) if (GetAsyncKeyState(key) < 0) return true;
  return false;
 }
}

// Usados a cada quadro. Chamar uma função do PowerShell custa ~60 µs; um método daqui, menos de 1 µs.
public static class FX {
 public static double Clamp(double v, double a, double b) { return Math.Max(a, Math.Min(b, v)); }
 public static void Vis(UIElement e, bool on) {
  var v = on ? Visibility.Visible : Visibility.Collapsed;
  if (e.Visibility != v) e.Visibility = v;
 }
}

// Partículas (brilhos, corações, neve). Cada uma é um DrawingVisual, sem layout: andar, encolher e sumir não passa pelo PowerShell.
public class Motes : FrameworkElement {
 class Mote { public DrawingVisual v; public ScaleTransform k; public double x, y, vx, vy, g, size; public int life, max, kind; }
 readonly List<Mote> all = new List<Mote>();
 readonly VisualCollection visuals;
 static readonly Dictionary<string, Brush> brushes = new Dictionary<string, Brush>();
 static readonly Geometry spark = Shape("M 0,-1 Q .16,-.16 1,0 Q .16,.16 0,1 Q -.16,.16 -1,0 Q -.16,-.16 0,-1 Z");
 static readonly Geometry heart = Shape("M 0,.9 C -1.5,-.1 -.75,-1.05 0,-.38 C .75,-1.05 1.5,-.1 0,.9 Z");
 public bool Off;                       // movimento reduzido ou foco: nada nasce
 public int Count { get { return all.Count; } }
 public bool Lively { get { foreach (var m in all) if (m.vx*m.vx + m.vy*m.vy > 2.6) return true; return false; } }
 public Motes() { visuals = new VisualCollection(this); IsHitTestVisible = false; }
 protected override int VisualChildrenCount { get { return visuals.Count; } }
 protected override Visual GetVisualChild(int i) { return visuals[i]; }
 static Geometry Shape(string path) { var g = Geometry.Parse(path); g.Freeze(); return g; }
 static Brush Ink(string color) {
  Brush b;
  if (!brushes.TryGetValue(color, out b)) { b = (Brush)new BrushConverter().ConvertFromString(color); b.Freeze(); brushes[color] = b; }
  return b;
 }
 void Born(int kind, double x, double y, double vx, double vy, int life, double size, string color, double g) {
  if (Off || all.Count > 170 || life < 1) return;
  var m = new Mote { v = new DrawingVisual(), k = new ScaleTransform(size, size), x = x, y = y, vx = vx, vy = vy, g = g, size = size, life = life, max = life, kind = kind };
  using (var dc = m.v.RenderOpen()) {
   if (kind == 0) dc.DrawEllipse(Ink(color), null, new Point(0, 0), .5, .5);
   else dc.DrawGeometry(Ink(color), null, kind == 1 ? spark : heart);
  }
  m.v.Transform = m.k; Place(m); visuals.Add(m.v); all.Add(m);
 }
 public void Add(double x, double y, double vx, double vy, int life, double size, string color, double g, bool star) { Born(star ? 1 : 0, x, y, vx, vy, life, size, color, g); }
 public void Heart(double x, double y, double vx) { Born(2, x + 4, y + 6, vx, -.8, 55, 5, "#D9677F", 0); }
 void Place(Mote m) {
  double u = (double)m.life / m.max;
  m.v.Offset = new Vector(m.x, m.y);
  m.v.Opacity = m.kind == 2 ? .85*u : Math.Min(1, u*1.6);
  if (m.kind == 0) { double s = m.size*(.35 + .65*u); m.k.ScaleX = s; m.k.ScaleY = s; }
 }
 public void Tick(int frames) {
  for (int i = all.Count - 1; i >= 0; i--) {
   var m = all[i]; m.life -= frames;
   if (m.life <= 0) { visuals.Remove(m.v); all.RemoveAt(i); continue; }
   for (int f = 0; f < frames; f++) { m.x += m.vx; m.y += m.vy; m.vy += m.g; }
   Place(m);
  }
 }
 public void Clear() { visuals.Clear(); all.Clear(); }
}

// Balão de fala: corpo e rabicho num traço só. O rabicho fica fora da área do texto, então o tamanho e o clique não mudam.
public class SpeechBubble : Border {
 public const double Tail = 8, Gap = 4;
 public bool Drops;                       // três gotas pulsando no lugar do texto
 public int Side { get; private set; }    // lado do rabicho: 1 embaixo, 2 em cima, 3 esquerda, 4 direita
 public double Tip { get; private set; }  // ponta do rabicho ao longo desse lado
 public bool Moving { get { return Visibility == Visibility.Visible && (level < 1 || leaving || Drops); } }
 static readonly Geometry drop = Shape();
 readonly ScaleTransform pop = new ScaleTransform(1, 1);
 Pen edge = Line(0x444444);
 int edgeColor = 0x444444, beat;
 double level, clock, headSeen;
 bool leaving, still;
 public SpeechBubble() { RenderTransform = pop; }
 static Geometry Shape() { var g = Geometry.Parse("M 0,-1.45 C .35,-.75 1,-.35 1,.2 A 1,1 0 1 1 -1,.2 C -1,-.35 -.35,-.75 0,-1.45 Z"); g.Freeze(); return g; }
 static Pen Line(int c) {
  var b = new SolidColorBrush(Color.FromRgb((byte)(c>>16), (byte)(c>>8), (byte)c)); b.Freeze();
  var p = new Pen(b, 1.5) { LineJoin = PenLineJoin.Round }; p.Freeze(); return p;
 }
 public void Tone(int color) { if (color == edgeColor) return; edgeColor = color; edge = Line(color); InvalidateVisual(); }
 protected override void OnPropertyChanged(DependencyPropertyChangedEventArgs e) {
  base.OnPropertyChanged(e);
  if (e.Property == VisibilityProperty) { level = 0; clock = 0; leaving = false; Opacity = 0; }
 }
 void Fit() { if (!IsMeasureValid || !IsArrangeValid || ActualWidth <= 0) UpdateLayout(); }
 void Point(int side, double at) {
  double length = side < 3 ? ActualWidth : ActualHeight;
  at = Math.Round(FX.Clamp(at, 3, Math.Max(3, length - 3)) * 2) / 2;
  if (side != Side || at != Tip) { Side = side; Tip = at; InvalidateVisual(); }
  if (side < 3) { pop.CenterX = at; pop.CenterY = side == 1 ? ActualHeight + Tail : -Tail; }
  else { pop.CenterY = at; pop.CenterX = side == 3 ? -Tail : ActualWidth + Tail; }
 }
 // Quem posicionou foi outro (liquidificador): só o rabicho.
 public void PointDown(double x) { Fit(); Point(1, x - Canvas.GetLeft(this)); }
 // x e pés dele, altura da cabeça e meia largura. Sem espaço em cima, o balão vai para o lado.
 public void Place(double x, double foot, double head, double half, double screen) {
  Fit();
  headSeen = level <= 0 ? head : headSeen + (head - headSeen) * .25;
  double top = foot - headSeen - Tail - 2 - ActualHeight;
  if (top < Gap) { Beside(x, half, foot - headSeen / 2, screen); return; }
  double left = FX.Clamp(x - ActualWidth / 2, Gap, Math.Max(Gap, screen - Gap - ActualWidth));
  Canvas.SetLeft(this, left); Canvas.SetTop(this, top); Point(1, x - left);
 }
 public void Under(double x, double head, double screen) {
  Fit();
  double left = FX.Clamp(x - ActualWidth / 2, Gap, Math.Max(Gap, screen - Gap - ActualWidth));
  Canvas.SetLeft(this, left); Canvas.SetTop(this, head + Tail + 2); Point(2, x - left);
 }
 public void Beside(double x, double half, double middle, double screen) {
  Fit();
  double left = x + half + Tail + 2; int side = 3;
  if (left + ActualWidth > screen - Gap) { left = Math.Max(Gap, x - half - Tail - 2 - ActualWidth); side = 4; }
  double top = Math.Max(Gap, middle - ActualHeight / 2);
  Canvas.SetLeft(this, left); Canvas.SetTop(this, top); Point(side, middle - top);
 }
 // Entra em 9 quadros, passando um pouco do tamanho; sai em 10, só desbotando.
 public void Tick(bool on, double frames, bool reduced) {
  if (Visibility != Visibility.Visible) return;
  still = reduced; leaving = !on;
  level = on ? Math.Min(1, level + frames / 9) : Math.Max(0, level - frames / 10);
  if (!on && level <= 0) { Visibility = Visibility.Collapsed; return; }
  Opacity = on ? Math.Min(1, level * 2) : Math.Min(Opacity, level);
  double u = level - 1, s = on && !reduced && level < 1 ? 1 + .81 * u * u * u + .51 * u * u : 1;
  if (pop.ScaleX != s) { pop.ScaleX = s; pop.ScaleY = s; }
  if (Drops && !reduced) { clock += frames; int now = (int)(clock / 3); if (now != beat) { beat = now; InvalidateVisual(); } }
 }
 protected override void OnRender(DrawingContext dc) {
  const double i = .75, r = 7;
  double w = ActualWidth - i, h = ActualHeight - i;
  if (w < 2 * r || h < 2 * r) return;
  double length = Side < 3 ? ActualWidth : ActualHeight, b = Math.Min(5, length / 2 - r);
  double at = FX.Clamp(Tip, i + r + b, Math.Max(i + r + b, length - i - r - b));
  var corner = new Size(r, r);
  var g = new StreamGeometry();
  using (var c = g.Open()) {
   c.BeginFigure(new Point(i + r, i), true, true);
   if (Side == 2) { c.LineTo(new Point(at - b, i), true, true); c.LineTo(new Point(Tip, -Tail), true, true); c.LineTo(new Point(at + b, i), true, true); }
   c.LineTo(new Point(w - r, i), true, true); c.ArcTo(new Point(w, i + r), corner, 0, false, SweepDirection.Clockwise, true, true);
   if (Side == 4) { c.LineTo(new Point(w, at - b), true, true); c.LineTo(new Point(w + Tail, Tip), true, true); c.LineTo(new Point(w, at + b), true, true); }
   c.LineTo(new Point(w, h - r), true, true); c.ArcTo(new Point(w - r, h), corner, 0, false, SweepDirection.Clockwise, true, true);
   if (Side == 1) { c.LineTo(new Point(at + b, h), true, true); c.LineTo(new Point(Tip, h + Tail), true, true); c.LineTo(new Point(at - b, h), true, true); }
   c.LineTo(new Point(i + r, h), true, true); c.ArcTo(new Point(i, h - r), corner, 0, false, SweepDirection.Clockwise, true, true);
   if (Side == 3) { c.LineTo(new Point(i, at + b), true, true); c.LineTo(new Point(-Tail, Tip), true, true); c.LineTo(new Point(i, at - b), true, true); }
   c.LineTo(new Point(i, i + r), true, true); c.ArcTo(new Point(i + r, i), corner, 0, false, SweepDirection.Clockwise, true, true);
  }
  g.Freeze();
  dc.DrawGeometry(Background, edge, g);
  if (!Drops) return;
  for (int k = 0; k < 3; k++) {
   double wave = still ? .5 : .5 + .5 * Math.Sin(beat * .33 - k * 1.1), size = 2.1 + 1.1 * wave;
   dc.PushTransform(new MatrixTransform(size, 0, 0, size, ActualWidth / 2 + (k - 1) * 10, ActualHeight / 2 + .8));
   dc.PushOpacity(.45 + .55 * wave); dc.DrawGeometry(edge.Brush, null, drop); dc.Pop(); dc.Pop();
  }
 }
}

public static class BlenderAudio {
 public static byte[] Reaction(int pitch, double seconds, int volume, bool shout, bool impact) {
  const int rate=22050;
  int count=(int)(rate*seconds);
  var stream=new System.IO.MemoryStream(44+count*2);
  using(var writer=new System.IO.BinaryWriter(stream)) {
   writer.Write(System.Text.Encoding.ASCII.GetBytes("RIFF")); writer.Write(36+count*2);
   writer.Write(System.Text.Encoding.ASCII.GetBytes("WAVEfmt ")); writer.Write(16);
   writer.Write((short)1); writer.Write((short)1); writer.Write(rate); writer.Write(rate*2);
   writer.Write((short)2); writer.Write((short)16);
   writer.Write(System.Text.Encoding.ASCII.GetBytes("data")); writer.Write(count*2);
   double phase=0;
   for(int i=0;i<count;i++) {
    double u=(double)i/count;
    phase+=2*Math.PI*pitch*(1+.22*Math.Sin(u*Math.PI)-.26*u+.045*Math.Sin(u*31))/rate;
    double gain=Math.Min(1,u*18)*Math.Pow(1-u,.86);
    double wave=.66*Math.Sin(phase)+(shout ? .21 : .09)*Math.Sin(2*phase)+.12*Math.Sin(3*phase);
    double thud=impact ? .68*Math.Sin(2*Math.PI*(112-44*u)*i/rate)*Math.Exp(-u*22) : 0;
    double cry=shout ? .82+.18*Math.Sin(u*39) : 1;
    writer.Write((short)Math.Max(-32767,Math.Min(32767,(gain*wave*cry+thud)*180*volume)));
   }
  }
  return stream.ToArray();
 }

 public static System.Threading.Tasks.Task<byte[]> Prepare(double[] beats, double[] lengths, double end, int master, int voice, int effects, int seed, bool release, int intensity) {
  return System.Threading.Tasks.Task.Run(() => Render(beats,lengths,end,0,master,voice,effects,seed,release,intensity));
 }

 public static byte[] FromTime(byte[] audio, double seconds) {
  const int rate = 22050, header = 44;
  if (seconds < .023) return audio;
  int offset = Math.Min(audio.Length - header, (int)(seconds * rate) * 2);
  int length = audio.Length - header - offset;
  if (length < 2) return null;
  var clip = new byte[header + length];
  Array.Copy(audio,clip,header);
  Array.Copy(BitConverter.GetBytes(length+36),0,clip,4,4);
  Array.Copy(BitConverter.GetBytes(length),0,clip,40,4);
  Buffer.BlockCopy(audio,header+offset,clip,header,length);
  int fadeSamples = Math.Min(rate/125,length/2);
  for (int i=0; i<fadeSamples; i++) {
   int start=header+i*2;
   short value=(short)(BitConverter.ToInt16(clip,start)*i/fadeSamples);
   clip[start]=(byte)(value & 255);
   clip[start+1]=(byte)((value >> 8) & 255);
  }
  return clip;
 }

 public static byte[] Render(double[] beats, double[] lengths, double end, double offset, int master, int voice, int effects, int seed, bool release, int intensity) {
  const int rate = 22050;
  const double Tau = 2 * Math.PI;
  int count = Math.Max(0, (int)((end - offset) * rate));
  var stream = new System.IO.MemoryStream(44 + count * 2);
  var random = new Random(seed);
  var pitches = new double[beats.Length];
  for (int i = 0; i < pitches.Length; i++) pitches[i] = 365 + (i % 4) * 81 + random.Next(-48, 49) + (!release ? 6*i : 0);
  using (var writer = new System.IO.BinaryWriter(stream)) {
   writer.Write(System.Text.Encoding.ASCII.GetBytes("RIFF"));
   writer.Write(36 + count * 2);
   writer.Write(System.Text.Encoding.ASCII.GetBytes("WAVEfmt "));
   writer.Write(16); writer.Write((short)1); writer.Write((short)1);
   writer.Write(rate); writer.Write(rate * 2); writer.Write((short)2); writer.Write((short)16);
   writer.Write(System.Text.Encoding.ASCII.GetBytes("data")); writer.Write(count * 2);
   double motorPhase = 0, vocalPhase = 0;
   int beat = -1;
   for (int i = 0; i < count; i++) {
    double t = offset + (double)i / rate;
    while (beat + 1 < beats.Length && t >= beats[beat + 1]) { beat++; vocalPhase = 0; }
    double since = beat < 0 ? 1 : t - beats[beat];
    double u = beat < 0 ? 1 : since / lengths[beat];
    double envelope = u < 1 ? Math.Min(1, u * 23) * Math.Pow(1 - u, .43) : 0;
    double motor = 0, thump = 0, cry = 0;
    double noise = random.NextDouble() * 2 - 1;
    double rev = release ? Math.Max(0, 1 - t / .53) : Math.Max(0, Math.Min(1, (t - .28) / .88));
    motorPhase += Tau * ((release ? 64 : 48) + rev * 84 + 6 * Math.Sin(t * 34)) / rate;
    motor = rev * (.21 * Math.Sin(motorPhase) + .12 * Math.Sin(motorPhase * 2) + .06 * noise) * (1 - .81 * envelope * voice / 100.0);
    if (since < .17) thump = Math.Exp(-since * 29) * (.51 * Math.Sin(Tau * (105 * since - 105 * since * since)) + .19 * noise + .17*Math.Sin(Tau*710*since)*Math.Exp(-since*43));
    if (envelope > 0) {
     double pitch = pitches[beat] * (1 + .46 * Math.Sin(Math.PI * u) - .40 * u + .072 * Math.Sin(t * 135));
     vocalPhase += Tau * pitch / rate;
     double tremble=.82+.18*Math.Sin(since*(57+intensity*11));
     double stress=release ? .70 : .94+.22*intensity;
     cry = stress * tremble * envelope * (.57 * Math.Sin(vocalPhase) + .23 * Math.Sin(vocalPhase * 2) + .18 * Math.Sin(vocalPhase * 3) + .09 * Math.Sin(vocalPhase * 5) + .09 * noise);
    }
    double fade = Math.Min(1, Math.Min(i / (.008 * rate), (count - i) / (.025 * rate)));
    double value = fade * master / 100.0 * ((motor + thump) * effects / 100.0 + cry * voice / 100.0);
    writer.Write((short)(Math.Tanh(value*1.18) * 30000));
   }
  }
  return stream.ToArray();
 }
}

public class Blob {
  // O gesto usa o deslocamento real do mouse. A pressão usa a posição no sprite.
  public double PetStrength { get; private set; }
  public bool PetActive { get; private set; }
  double petX, petY, petWave, petTravel, previousX, previousY;
  int petFrames, petOutside, petStill;
  bool petTracking;

  public bool Hit(double x, double y, double scale, Matrix transform) {
    if(!painted || !transform.HasInverse) return false;
    transform.Invert();
    Point p=transform.Transform(new Point(x,y));
    int col=(int)Math.Floor(p.X/scale), row=(int)Math.Floor(p.Y/scale);
    return col>=0 && col<W && row>=0 && row<H && shown[(row*W+col)*4+3]!=0;
  }

  public bool Touch(double x, double y, double left, double top, double scale,
                    Matrix transform, bool inside, bool eligible, bool reduced) {
    double dx=(x-previousX)/scale, dy=(y-previousY)/scale;
    double speed=petTracking ? Math.Sqrt(dx*dx+dy*dy) : 0;
    previousX=x; previousY=y;
    petTracking=eligible && transform.HasInverse;
    petOutside=inside ? 0 : petOutside+1;
    petStill=speed<.08 ? petStill+1 : 0;
    // Uma pequena falha de contato pode ser a própria borda cedendo ao toque.
    if(!petTracking || petOutside>=6 || petStill>=25 || (!PetActive && speed>2.5)) {
      PetActive=false; petFrames=0; petTravel=0;
    } else if(inside && !PetActive) {
      petFrames++;
      petTravel+=speed;
    }
    bool start=!PetActive && petFrames>=12 && petTravel>=5;
    if(start) PetActive=true;
    if(reduced) PetStrength=0;
    else if(PetActive && inside && petStill<12) {
      transform.Invert();
      Point p=transform.Transform(new Point(x-left,y-top));
      double u=p.X/scale, v=p.Y/scale;
      if(start || PetStrength==0) { petX=u; petY=v; petWave=0; }
      petX+=(u-petX)*.38; petY+=(v-petY)*.38;
      PetStrength+=(1-PetStrength)*.24;
    } else {
      PetStrength*=.82;
      if(PetStrength<.01) PetStrength=0;
    }
    if(PetStrength>0) petWave=(petWave+.55)%12;
    return start;
  }

  public double PetLean { get { return (petX-cx)/W0*PetStrength*.26; } }
  public const int W = 64, H = 48; public const double BY = 44.0, W0 = 24, H0 = 19;
  public double cx = 32, sx = 1, sy = 1, tip, lean, wob, wobPh, edge, t, bub, armR, armRA, armL, armLA, hb, eyeDx, eyeDy, ball, wf, fxX, fxY, hX, hY, mX, mY;
  public int eye, mouth, typing, blush, wink, form, hue, bottle, cap, glasses, snack, accessory, lid, brow;
  public bool impactBare;
  public double faceLagX, faceLagY, highlightLag, eyeSpread, fluid, fluidFlow, fluidVolume;
  int[] b = new int[W*H];
  public int stage, orbit; public int[] skin;                                  // pele herdada: base, luz, sombra, contorno (0xRRGGBB)
  public double breath, beat, coreX, coreY, coreR, night, dusk, heat, think, pulse, wave;    // camadas de vida (slime-life.cs)
  public int hatX, hatY;                              // folga do chapéu: ele chega depois do corpo
  public int Top { get; private set; }                // primeira linha pintada acima do centro (cabeça ou chapéu)
  public int Outline { get { return pl[4]; } }
  public int Pale { get { return pl[1]; } }
  public int LightColor { get { return Lerp(pl[2], pulse>0 ? 0xFFE9A0 : 0x9FF4FF, .45); } }
  public double dreamStretch, dreamGlow;
  public int dreamTint;
  public bool Expression;
  public double Open, Curve, Glow, Hesitation;
  const int CoreMid=55, Halo=56;                      // 56-58: brilho sobre os três tons do corpo
  const int Ink=25, Violet=26, Lilac=27, Bronze=28, Gold=29, Shine=30, Berry=31, Rose=32, Pearl=33,
    Ember=34, Flame=35, Peach=36, WoolShadow=37, Wool=38, Ivory=39, Ocean=40, Mint=41, Ice=42,
    Navy=43, Sky=44, Frost=45, LeafDark=46, Leaf=47, Wood=48, Tan=49, Straw=50, Linen=51, Wine=52, Ruby=53, Coral=54;
  static readonly int[] pal = { 0, 0x93E0B2, 0x5DBB8B, 0x3D9873, 0x255E4E, 0xF2FFF7, 0x16302B, 0xE8808F, 0xE8A0AE, 0xC3CAD3, 0x2A3038, 0xA8E2FF, 0x5F6368, 0xDDF6FF, 0xFFFFFF, 0xFFC9DA, 0xFF8FB3, 0xE0608F, 0xFFE066, 0x5B3FA0, 0x7B5CC9, 0xC9A8F5, 0xFFEFFB, 0xFF8A3D, 0xE04B3A,
    0x302451,0x7251B5,0xAB8DED,0x93602E,0xF0BF50,0xFFF0A3,0x9C426D,0xDB6F9B,0xF8C5DA,
    0x923B37,0xE66A45,0xFFC48B,0xB7ADC6,0xE2DCE8,0xFFF9F0,0x365E76,0x64BDAA,0xC6F6EB,
    0x354C83,0x76A9E5,0xCEE3FF,0x42644A,0x80B96D,0x725044,0xBD8A57,0xE8B96D,0xFCE2A9,0x742E45,0xCD4860,0xF4867D, 0,0,0,0 };
  static readonly int[][] hues = { new int[]{0x93E0B2,0x5DBB8B,0x3D9873,0x255E4E}, new int[]{0xB5E4FF,0x5BA8F0,0x3578C0,0x1F4F8F}, new int[]{0xD8C0FF,0x9B6FE0,0x6A45B0,0x3F2A80}, new int[]{0xFFC4DA,0xFF8FB3,0xE0608F,0x8F2F5F}, new int[]{0xFFF0A0,0xFFD84A,0xE0A820,0x8F6010}, new int[]{0xFFD0A0,0xFF9F43,0xE07818,0x8A4510}, new int[]{0xB8F4EE,0x4FD8CC,0x1FA398,0x105F5A}, new int[]{0xFFB0A8,0xF25C54,0xC0322C,0x701A18}, new int[]{0xA6ACBC,0x646B7E,0x444A5A,0x22252F}, new int[]{0xFFFFFF,0xE4EFF8,0xB7C9DC,0x6C8098} };
  int[] pl = new int[pal.Length];
  static readonly int[] alpha = { 0, 228, 228, 228, 255, 240, 255, 255, 150, 255, 255, 255, 255, 110, 220, 235, 235, 235, 255, 255, 255, 255, 175, 255, 255 };
  double Ws, Hs;

  int At(int x,int y){ return x>=0&&x<W&&y>=0&&y<H ? b[y*W+x] : 0; }
  void Px(int x,int y,int c){ if(x>=0&&x<W&&y>=0&&y<H) b[y*W+x]=c; }
  void Rect(int x,int y,int w,int h,int c){ for(int j=0;j<h;j++) for(int i=0;i<w;i++) Px(x+i,y+j,c); }
  void Disc(double cx0,double cy0,double r,int c){
    for(int y=(int)Math.Floor(cy0-r);y<=(int)Math.Ceiling(cy0+r);y++) for(int x=(int)Math.Floor(cx0-r);x<=(int)Math.Ceiling(cx0+r);x++){
      double dx=x+0.5-cx0,dy=y+0.5-cy0; if(dx*dx+dy*dy<=r*r) Px(x,y,c); } }
  void Cap(double ax,double ay,double bx,double by,double ra,double rb,int c){
    double m=Math.Max(ra,rb), vx=bx-ax, vy=by-ay, l2=vx*vx+vy*vy;
    for(int y=(int)Math.Floor(Math.Min(ay,by)-m);y<=(int)Math.Ceiling(Math.Max(ay,by)+m);y++)
    for(int x=(int)Math.Floor(Math.Min(ax,bx)-m);x<=(int)Math.Ceiling(Math.Max(ax,bx)+m);x++){
      double px=x+0.5,py=y+0.5, t0=l2<1e-9?0:((px-ax)*vx+(py-ay)*vy)/l2; t0=t0<0?0:(t0>1?1:t0);
      double qx=ax+vx*t0-px, qy=ay+vy*t0-py, r=ra+(rb-ra)*t0; if(qx*qx+qy*qy<=r*r) Px(x,y,c); } }

  double Prof(double v){ double d=Math.Sqrt(Math.Max(0,1-Math.Pow(v,2.3))); return d*(1-tip*0.7*Math.Pow(v,1.15)); }
  double Hw(double v){ return (Ws/2)*Prof(v); }
  double Cl(double v){ return cx+lean*Ws*0.45*v*v; }

  void Body(){
    double reach=Ws*(.5+Math.Abs(lean)*.45)+(PetStrength>0 ? 2 : 0);
    int firstX=Math.Max(0,(int)Math.Floor(cx-reach)), lastX=Math.Min(W-1,(int)Math.Ceiling(cx+reach));
    double wobble=wob*0.07*Math.Min(1.0,sy), b1=.2+.04*breath, b2=.55+.05*breath;
    for(int x=firstX;x<=lastX;x++){
      double px=x+0.5, xr=(px-cx)/(Ws/2);
      double wave=Math.Sin(xr*5.5-wobPh*.53);
      double lip=Math.Sin(xr*9.2+wobPh*.31);
      double m=1+edge*0.28*Math.Sin(xr*6.5+wobPh*0.7)+wobble*Math.Sin(xr*3.2-wobPh);
      m+=fluid*(.13*wave+.045*lip+.13*fluidFlow*xr);
      if(fluidVolume>.01) m+=fluidVolume*(.14*Math.Sin(xr*7+.6)-.06);
      m=Math.Max(.28,m);
      int firstY=Math.Max(0,(int)Math.Floor(BY-Hs*m)-(PetStrength>0 ? 2 : 0));
      for(int y=firstY;y<(int)BY;y++){
      double py=y+0.5;
      double v=(BY-py)/(Hs*m), push=0, ring=0;
      if(PetStrength>0){
        double dx=px-petX, dy=py-petY, distance=Math.Sqrt(dx*dx+dy*dy);
        double front=distance-petWave;
        ring=PetStrength*Math.Exp(-front*front/3)*(1-petWave/12);
        push=.23*PetStrength*Math.Exp(-distance*distance/28)-.12*ring;
        v+=push*(BY-petY)/Hs;
      }
      if(v<0||v>1) continue;
      double rowB=BY-py, hw=(Ws/2)*Prof(v)*(0.86+0.14*Math.Min(1.0,rowB/2.0));
      double dxp=px-Cl(v)+push*(petX-cx); if(Math.Abs(dxp)>hw) continue;
      double e=1-Math.Abs(dxp)/hw; int c = v<b1?3 : v<b2?2 : 1;
      if(e<0.16){ if(dxp>0) c=3; else if(v>0.3) c=1; }
      if(fluid>.22 && v>.65 && v<.82 && e>.12 && e<.48 && wave>.48) c=5;
      if(((x+y)&1)==0){ if(v>=b1&&v<b1+.07) c=3; else if(v>=b2&&v<b2+.07) c=2; }
      if(ring>.5 && e>.12) c=5;
      b[y*W+x]=c; } }
    if(Hs>9){                                   // brilho e bolhas internas
      double hx=Cl(0.72)-Ws*0.27+highlightLag, hy=BY-Hs*0.72, rx=Math.Max(1.3,Ws*0.07), ry=Math.Max(1.3,Hs*0.1);
      for(int y=(int)(hy-ry-1);y<=(int)(hy+ry+1);y++) for(int x=(int)(hx-rx-1);x<=(int)(hx+rx+1);x++){
        double dx=(x+0.5-hx)/rx, dy=(y+0.5-hy)/ry; if(dx*dx+dy*dy<=1 && At(x,y)!=0) Px(x,y,5); }
      int px2=(int)(hx+rx*2.3), py2=(int)(hy+ry*1.9); if(At(px2,py2)!=0) Px(px2,py2,5);
      double bx=Cl(0.34)+Ws*0.2, by=BY-Hs*(0.34+0.03*Math.Sin(t*0.05)); if(At((int)bx,(int)by)!=0) Disc(bx,by,1.5,1);
      bx=Cl(0.24)-Ws*0.06; by=BY-Hs*(0.24+0.02*Math.Cos(t*0.07)); if(Hs>12&&At((int)bx,(int)by)!=0) Disc(bx,by,1.0,1); } }

  // Luz dentro do gel, atrás do rosto: só tinge o que já é corpo.
  void Core(){
    if(coreR<=.05||Hs<8) return;
    double kx=Cl(.45)+coreX, ky=BY-Hs*.42+coreY, r=coreR*(1+.18*beat)*(1+.08*stage)*(1+.45*think), far=r*(2.3+.7*think), fl=Math.Min(1,Hs/16);
    for(int y=(int)(ky-far*fl-1);y<=(int)(ky+far*fl+1);y++) for(int x=(int)(kx-far*1.12-1);x<=(int)(kx+far*1.12+1);x++){
      int c=At(x,y); if(c<1||c>3) continue; double dx=(x+.5-kx)/1.12, dy=(y+.5-ky)/fl;
      if(dreamStretch>0) { dx /= 1+dreamStretch; dy *= 1+dreamStretch; }
      double d=Math.Sqrt(dx*dx+dy*dy);
      if(d<r) Px(x,y,CoreMid); else if(d<r*1.5) Px(x,y,((x+y)&1)==0?CoreMid:Halo+c-1); else if(d<r*1.9) Px(x,y,Halo+c-1); else if(d<far&&((x+y)&1)==0) Px(x,y,Halo+c-1); }
    for(int i=0;i<orbit;i++){ double a=(t/4)*.14+i*2*Math.PI/orbit; int ox=(int)(kx+Math.Cos(a)*r*2.7), oy=(int)(ky+Math.Sin(a)*r*1.7*fl);
      int c=At(ox,oy); if(c>=1&&c<=3) Px(ox,oy,CoreMid); }
    if(think>0||pulse>0) Spread(kx,ky); }
  // Pensando, a luz toma o gel; ao responder, um anel sai do núcleo. O pontilhado é fixo no corpo: a borda anda sem chuviscar.
  static readonly int[] bayer={0,8,2,10,12,4,14,6,3,11,1,9,15,7,13,5};
  void Spread(double kx,double ky){
    double reach=4+12*think, front=2+15*wave;
    for(int y=0;y<(int)BY;y++) for(int x=0;x<W;x++){
      int c=b[y*W+x]; if(c<1||c>3) continue;
      double dx=x+.5-kx, dy=y+.5-ky, d=Math.Sqrt(dx*dx+dy*dy);
      double lit=Math.Max(1.25*think*(1-d/reach), pulse*(1-Math.Abs(d-front)/6));
      if(lit>(bayer[(y&3)*4+(x&3)]+.5)/16) b[y*W+x]=Halo+c-1; } }
  static int Lerp(int a,int b,double k){
    int r=(int)(((a>>16)&255)*(1-k)+((b>>16)&255)*k), g=(int)(((a>>8)&255)*(1-k)+((b>>8)&255)*k), bl=(int)((a&255)*(1-k)+(b&255)*k);
    return (r<<16)|(g<<8)|bl; }

  void ArmTo(double sv,double tx,double ty){
    double sxp=Cl(sv)+Hw(sv)-1, syp=BY-Hs*sv; Cap(sxp,syp,tx,ty,2.3,1.8,2); Disc(tx,ty,2.4,2); Px((int)tx-1,(int)ty-1,1); }
  void ArmAng(int side,double ext,double ang){
    double squeeze=impactBare ? Math.Max(.22,Math.Min(1,Math.Min(sx,sy))) : 1;
    double v=0.38, sxp=Cl(v)+side*(Hw(v)-1), syp=BY-Hs*v, len=9*ext*squeeze, hx=sxp+side*Math.Cos(ang)*len, hy=syp-Math.Sin(ang)*len;
    Cap(sxp,syp,hx,hy,2.4*squeeze,1.9*squeeze,2); Disc(hx,hy,2.5*squeeze,2); Px((int)hx-1,(int)hy-1,1); hX=hx; hY=hy;
    if(form==1&&side==1){ double dxw=Math.Cos(ang), dyw=-Math.Sin(ang); fxX=hx+dxw*9; fxY=hy+dyw*9; Cap(hx,hy,fxX,fxY,0.8,0.8,12); Disc(fxX,fxY,1.3,18); } }

  void Eye(int type,int x,int y,int eh){
    switch(type){
      case 0:
        if(lid==2) { Rect(x,y+eh/2,3,1,6); break; }
        int top=lid==1 ? 1 : 0;
        Rect(x,y+top,3,eh-top,6);
        Px(x+(eyeDx>0.45?1:0),y+top+(eyeDy>0.55?1:0),5); break;
      case 1: Px(x+1,y,6); Px(x,y+1,6); Px(x+2,y+1,6); break;
      case 2: Rect(x,y+eh/2,3,1,6); break;
      case 3: Rect(x,y-1,3,eh+2,6); Px(x,y-1,5); Px(x+1,y,5); break;
      case 4: Px(x,y,6); Px(x+2,y,6); Px(x+1,y+1,6); Px(x,y+2,6); Px(x+2,y+2,6); break;
      case 5: Px(x,y,7); Px(x+2,y,7); Rect(x,y+1,3,1,7); Px(x+1,y+2,7); break;
      case 6: Px(x+1,y-1,18); Rect(x,y,3,1,18); Px(x+1,y+1,18); break;
      case 7: Rect(x,y+1,3,eh,6); Px(x+1,y+1,5); Px(x+1,y+eh+1,11); Px(x+1,y+eh+2,11); break;
      case 8: Px(x,y,6); Px(x+2,y,6); Px(x+1,y+1,6); Rect(x,y+2,3,1,6); break; } }
  void Mouth(int type,int x,int y){
    switch(type){
      case 0: Px(x-1,y,6); Px(x,y+1,6); Px(x+1,y,6); break;
      case 1: Rect(x-1,y,2,2,6); break;
      case 2: Rect(x-1,y,3,1,6); break;
      case 3: Rect(x-2,y,5,1,6); Rect(x-1,y+1,3,1,7); break;
      case 4: Px(x-2,y,6); Px(x-1,y+1,6); Px(x,y,6); Px(x+1,y+1,6); Px(x+2,y,6); break;
      case 5: Rect(x-2,y,5,3,6); Rect(x-1,y+2,3,1,7); break;
      case 6: Rect(x-2,y,5,1,6); Rect(x-1,y+1,3,2,7); break;
      case 7: Px(x-2,y+1,6); Rect(x-1,y,3,1,6); Px(x+2,y+1,6); break;
      case 8: Rect(x-3,y,7,1,6); Rect(x-2,y+1,5,2,6); Rect(x-1,y+2,3,1,7); break;
      case 9: Rect(x-2,y,5,2,6); Rect(x-1,y,3,1,5); break;
      case 10: Rect(x-1,y,3,3,6); Px(x,y+1,7); break;
      case 11: Rect(x-1,y-1,3,5,6); Rect(x-2,y,5,3,6); Rect(x-1,y+2,3,1,7); break; } }
  void Face(){
    int ey=(int)Math.Round(BY-Hs*0.56+eyeDy+faceLagY), exs=(int)Math.Max(3,Math.Min(14,Math.Round(Ws*0.2)+eyeSpread)), ecx=(int)Math.Round(Cl(0.5)+eyeDx+faceLagX);
    if(impactBare && Ws<14) {
      ecx=(int)Math.Round(Cl(.5)+Math.Max(-.5,Math.Min(.5,(eyeDx+faceLagX)*.3)));
      int spacing=Ws<10 ? 1 : 2;
      for(int side=-1;side<=1;side+=2) {
        int x=ecx+side*spacing;
        Rect(x,ey,1,3,6); Px(x,ey+1,5);
      }
      int myThin=(int)Math.Max(ey+5,BY-Hs*.3);
      Rect(ecx-1,myThin,3,3,6); Px(ecx,myThin+2,7);
      mX=ecx; mY=myThin;
      return;
    }
    if(Hs<8) {
      // In a thin puddle, keep the eyes and mouth inside the remaining gel.
      int row=(int)Math.Min(BY-2,Math.Max(BY-Hs*.56,BY-Hs+1));
      for(int side=-1;side<=1;side+=2) {
        int x=ecx+side*exs;
        if(eye==8||eye==2) { Rect(x-1,row,3,1,6); Px(x-side,row-1,6); }
        else { Rect(x-1,row,3,1,6); if(Hs>=4) Px(x,row+1,6); }
      }
      int mouthRow=(int)BY-2;
      if(mouth>=0) {
        if(mouth==11||mouth==10||mouth==9) { Rect(ecx-2,mouthRow,5,1,6); Px(ecx,mouthRow-1,7); }
        else Rect(ecx-1,mouthRow,3,1,6);
      }
      mX=ecx; mY=mouthRow;
      return;
    }
    int eh=(int)Math.Max(2,Math.Min(5,Math.Round(3.6*Math.Min(1.15,sy)))); if(Hs<8) eh=2;
    if(Expression && eye==0) eh=Math.Max(2,Math.Min(5,(int)Math.Round(2+3*Open)));
    int my=(int)Math.Max(ey+eh+1,Math.Round(BY-Hs*0.33));
    Eye(eye,ecx-exs-1,ey,eh); Eye(wink>0?1:eye,ecx+exs-1,ey,eh);
    if(Hs>=15 && brow!=0 && glasses==0) {
      int yb=ey-(eye==3?4:3), slope=brow<0 ? 1 : -1;
      Px(ecx-exs-1,yb,6); Px(ecx-exs,yb+slope,6);
      Px(ecx+exs+1,yb,6); Px(ecx+exs,yb+slope,6);
    }
    if(eye==7){ Px(ecx-exs-2,ey,6); Px(ecx-exs,ey-1,6); Px(ecx-exs+1,ey-2,6);
      Px(ecx+exs-1,ey-2,6); Px(ecx+exs,ey-1,6); Px(ecx+exs+2,ey,6); }
    mX=ecx; mY=my;
    if(Expression && Hesitation>.15) {
      int width=Hesitation>.65 ? 3 : 2;
      Rect(ecx-1,my,width,Hesitation>.45 ? 2 : 1,6);
      if(Hesitation>.8) Px(ecx,my+1,7);
    } else if(Expression && (mouth==0||mouth==2||mouth==7)) {
      for(int dx=-2;dx<=2;dx++) Px(ecx+dx,my+(int)Math.Round(Curve*(1-dx*dx*.25)),6);
      if(Math.Abs(Curve)>.7) Px(ecx,my+(Curve>0 ? 2 : -2),6);
    } else if(mouth>=0) Mouth(mouth,ecx,my);
    if(blush>0){ Rect(ecx-exs-3,my-1,3,2,8); Rect(ecx+exs+1,my-1,3,2,8); } }

  void Laptop(){
    Rect(35,(int)BY-3,22,1,9); Rect(35,(int)BY-2,22,2,10);
    Cap(55,BY-3,57.5,BY-25,1.0,1.0,9); Cap(53.8,BY-3.5,56.2,BY-23.5,0.7,0.7,11); }
  void Notebook(){
    Rect(34,(int)BY-7,23,7,Ink);
    Rect(35,(int)BY-8,10,5,Linen); Rect(46,(int)BY-8,10,5,Ivory);
    Rect(45,(int)BY-7,1,6,Tan);
    Rect(37,(int)BY-6,6,1,Tan); Rect(48,(int)BY-6,6,1,WoolShadow);
    if(hb>0) Cap(49,BY-6,54,BY-10,.65,.65,Bronze);
  }
  void Bubble(){
    double r=1+bub*6.5, bx=Cl(0.4)+Ws*0.3+r*0.5, by=BY-Hs*0.3-r*0.4;
    Disc(bx,by,r,2); Disc(bx,by,r-1,1); Px((int)(bx-r*0.4),(int)(by-r*0.4),5); }

  void Ball(){                                   // bola de chiclete: elipse que cresce a partir do corpo
    double rx=Ws/2+ball*(21-Ws/2), ry=Hs/2+ball*(21-Hs/2); Ws=rx*2; Hs=ry*2;
    double cy=BY-ry; int th=0;
    for(int y=0;y<H;y++) for(int x=0;x<W;x++){
      double px=x+0.5, py=y+0.5, v=(BY-py)/Hs; if(v<0||v>1) continue;
      double m=1+wob*0.05*Math.Sin(((px-cx)/rx)*3.0-wobPh);
      double nx=(px-Cl(v))/(rx*m), ny=(py-cy)/(ry*m); if(nx*nx+ny*ny>1) continue;
      double lt=nx*0.55+ny*0.83; int tone = lt<-0.4?0 : lt>0.5?2 : 1;
      b[y*W+x]=(((x*5+y*3)&7)<th?15:1)+tone; }
    double hx=cx-rx*0.42, hy=cy-ry*0.5, hrx=Math.Max(1.5,rx*0.17), hry=Math.Max(1.5,ry*0.11);
    for(int y=(int)(hy-hry-1);y<=(int)(hy+hry+1);y++) for(int x=(int)(hx-hrx-1);x<=(int)(hx+hrx+1);x++){
      double dx=(x+0.5-hx)/hrx, dy=(y+0.5-hy)/hry; if(dx*dx+dy*dy<=1 && x>=0&&x<W&&y>=0&&y<H && b[y*W+x]!=0) b[y*W+x]=5; }
    int gx=(int)(hx+hrx*2.2), gy=(int)(hy+hry*2.4); if(gx>=0&&gx<W&&gy>=0&&gy<H&&b[gy*W+gx]!=0) b[gy*W+gx]=5; }

  void Tri(double x0,double y0,double x1,double y1,double x2,double y2,int c){
    int mnx=(int)Math.Floor(Math.Min(x0,Math.Min(x1,x2))), mxx=(int)Math.Ceiling(Math.Max(x0,Math.Max(x1,x2)));
    int mny=(int)Math.Floor(Math.Min(y0,Math.Min(y1,y2))), mxy=(int)Math.Ceiling(Math.Max(y0,Math.Max(y1,y2)));
    double d=(y1-y2)*(x0-x2)+(x2-x1)*(y0-y2); if(Math.Abs(d)<1e-6) return;
    for(int y=mny;y<=mxy;y++) for(int x=mnx;x<=mxx;x++){
      double px=x+0.5, py=y+0.5, a=((y1-y2)*(px-x2)+(x2-x1)*(py-y2))/d, bb=((y2-y0)*(px-x2)+(x0-x2)*(py-y2))/d, g=1-a-bb;
      if(a>=0&&bb>=0&&g>=0) Px(x,y,c); } }
  void Blade(double ax,double ay,double tx,double ty,double r){
    double mx=(ax+tx)/2, my=(ay+ty)/2;
    Cap(ax,ay,mx,my,1.0,r+1,21); Cap(mx,my,tx,ty,r+1,1.0,21); Cap(ax,ay,mx,my,0.5,r,22); Cap(mx,my,tx,ty,r,0.5,22); }
  void Spark(double x,double y,int c){
    int ix=(int)Math.Round(x), iy=(int)Math.Round(y);
    Px(ix,iy-1,c); Rect(ix-1,iy,3,1,c); Px(ix,iy+1,c);
  }
  void CozyBand(double x,double y,double width){
    int left=(int)Math.Round(x-width), top=(int)Math.Round(y);
    Rect(left-1,top-1,(int)(width*2)+3,5,WoolShadow);
    Rect(left,top,(int)(width*2)+1,3,Wool);
    Rect(left,top,(int)(width*2)+1,1,Ivory);
    for(int i=left+1;i<x+width;i+=3) Px(i,top+2,WoolShadow);
  }
  void Gem(double x,double y,int dark,int bright,int glint){
    int ix=(int)Math.Round(x), iy=(int)Math.Round(y);
    Tri(ix-3,iy,ix,iy-4,ix+3,iy,dark); Tri(ix-3,iy,ix,iy+4,ix+3,iy,dark);
    Tri(ix-2,iy,ix,iy-3,ix+2,iy,bright); Tri(ix-2,iy,ix,iy+3,ix+2,iy,bright);
    Px(ix-1,iy-1,glint); Px(ix,iy-2,glint);
  }
  void Wings(int kind){
    double open=0.55+0.45*Math.Sin(wf);
    for(int s=-1;s<=1;s+=2){
      double ax=Cl(0.6)+s*(Hw(0.6)-3), ay=BY-Hs*0.6;
      if(kind==1){
        double a1=0.5+0.55*open, L1=12+2*open, a2=-0.1-0.25*open, L2=8;
        double t1x=ax+s*Math.Cos(a1)*L1, t1y=ay-Math.Sin(a1)*L1, t2x=ax+s*Math.Cos(a2)*L2, t2y=ay-Math.Sin(a2)*L2;
        Cap(ax,ay,t1x,t1y,2,5,Violet); Cap(ax,ay,t1x,t1y,1,4,Pearl);
        Cap(ax,ay+1,t2x,t2y,2,4,Violet); Cap(ax,ay+1,t2x,t2y,1,3,Ice);
        Cap(ax,ay,t1x,t1y,0.5,0.7,Lilac); Cap(ax,ay+1,t2x,t2y,0.5,0.6,Mint);
        Spark(t1x,t1y,Shine); Px((int)t2x,(int)t2y,Ivory);
        if(s==1){ fxX=t1x; fxY=t1y; } }
      else {
        double a=0.45+0.6*open, L=15, tx=ax+s*Math.Cos(a)*L, ty=ay-Math.Sin(a)*L, bx2=ax+s*L*0.65, by2=ay+5+2*open;
        double notchX=ax+s*L*.35, notchY=ay+2;
        Tri(ax,ay-1,tx,ty,bx2,by2,Flame); Tri(ax,ay,tx,ty,notchX,notchY,Peach);
        Cap(ax,ay,tx,ty,1,1,Ember); Cap(tx,ty,bx2,by2,1,1,Ember);
        Cap(ax,ay,notchX,notchY,.7,.7,Ember); Cap(notchX,notchY,bx2,by2,.7,.7,Ember);
        Px((int)tx,(int)ty,Shine); } } }
  void Hat(){
    double tx=Cl(0.95)+hatX, ty=BY-Hs*0.92+hatY, bw=Math.Max(7.0,Ws*0.34), peak=Math.Max(2,ty-15);
    Tri(tx-bw-1,ty+2,tx+bw+1,ty+2,tx+4,peak,Ink);
    Tri(tx-bw+1,ty,tx+bw-1,ty,tx+4,peak+2,Violet);
    Tri(tx+1,ty,tx+bw-1,ty,tx+4,peak+3,Ink);
    Cap(tx-bw+3,ty-4,tx+3,peak+4,.7,.6,Lilac);
    Cap(tx-bw-3,ty+1,tx+bw+3,ty+2,2,2,Ink);
    Cap(tx-bw-2,ty,tx+bw+2,ty+1,1,1,Lilac);
    Rect((int)(tx-bw*.7),(int)ty-3,(int)(bw*1.4),2,Gold);
    Gem(tx+1,ty-2,Bronze,Gold,Shine);
    Spark(tx+1,Math.Max(5,ty-10),Shine); Px((int)tx-3,(int)ty-6,Ivory);
    }
  void Dragon(){
    double tx=Cl(0.95), ty=BY-Hs*0.95, ho=Math.Min(4.0,Ws*0.16);
    for(int side=-1;side<=1;side+=2) {
      double hx=tx+side*ho;
      Tri(hx-3,ty+3,hx+3,ty+3,hx+side*4,ty-7,Ember);
      Tri(hx-2,ty+2,hx+2,ty+2,hx+side*3,ty-5,Shine);
      Px((int)hx,(int)ty,Gold);
    }
    for(int i=0;i<3;i++){ double v=0.72-i*0.22, sx0=Cl(v)-Hw(v)+1, sy0=BY-Hs*v;
      Tri(sx0,sy0-3,sx0,sy0+3,sx0-5,sy0-1,Ember); Tri(sx0,sy0-2,sx0,sy0+2,sx0-3,sy0-1,Flame); }
    double bx0=Cl(0.12)-Hw(0.12)+1;
    Cap(bx0,BY-3,bx0-8,BY-6,2.6,1.7,Ember); Cap(bx0,BY-3,bx0-8,BY-6,1.8,.9,Flame);
    Tri(bx0-6,BY-10,bx0-6,BY-3,bx0-13,BY-7,Ember); Tri(bx0-7,BY-9,bx0-7,BY-5,bx0-11,BY-7,Peach);
    }
  void Horn(){
    double tx=Cl(0.95)+1, ty=BY-Hs*0.95;
    Tri(tx-4,ty+3,tx+4,ty+3,tx+1,ty-12,Bronze);
    Tri(tx-3,ty+2,tx+3,ty+2,tx+1,ty-10,Gold);
    for(int j=0;j<10;j++){ double w=2.2*(1-j/10.0)+0.4; int y=(int)(ty+1-j); for(int x=(int)Math.Floor(tx-w);x<=(int)Math.Ceiling(tx+w);x++) Px(x,y,(j%3==1)?Shine:Gold); }
    Spark(tx+1,ty-11,Ivory);
    fxX=tx; fxY=ty-10; }
  void Mane(){
    double hx=Cl(0.8)-Hw(0.8)*0.75, hy=BY-Hs*0.8; int[] mc={Rose,Sky,Gold,Lilac,Mint};
    for(int i=0;i<5;i++){ double x=hx-i*.8+(i%2)*.6,y=hy+i*3.2;
      Disc(x,y,3.2-i*.2,Violet); Disc(x-.3,y-.4,2.5-i*.2,mc[i]); Px((int)x-1,(int)y-1,Ivory); }
    }
  void Cap(){
    double tx=Cl(0.95)+hatX, ty=BY-Hs*0.92+hatY, bw=Math.Max(6.0,Ws*0.3);
    switch(cap){
      case 1:
      case 2: {
        int dark=cap==1?Navy:Wine, mid=cap==1?Sky:Ruby, light=cap==1?Frost:Coral;
        Tri(tx-bw-1,ty+2,tx+bw+1,ty+2,tx+8,ty-11,dark);
        Tri(tx-bw+1,ty,tx+bw-1,ty,tx+8,ty-9,mid);
        Tri(tx+2,ty,tx+bw-1,ty,tx+8,ty-9,dark);
        Cap(tx-bw+3,ty-3,tx+6,ty-8,.7,.8,light);
        CozyBand(tx,ty,bw+1);
        Disc(tx+9,ty-10,3.3,WoolShadow); Disc(tx+8.5,ty-10.5,2.7,Ivory);
        if(cap==1){ Spark(tx+1,ty-5,Shine); Px((int)tx-2,(int)ty-3,Shine); }
        break;
      }
      case 3:
        Disc(tx-3,ty-4,5,Ember); Disc(tx+3,ty-4,5,Ember); Disc(tx,ty-5,5.8,Ember);
        Disc(tx-3,ty-4,4,Flame); Disc(tx+3,ty-4,4,Flame); Disc(tx,ty-5,4.7,Peach);
        Cap(tx,ty-10,tx+2,ty-13,1.2,1,LeafDark); Tri(tx+1,ty-11,tx+6,ty-12,tx+4,ty-8,Leaf);
        Tri(tx-5,ty-5,tx-2,ty-5,tx-3.5,ty-8,Wood); Tri(tx+2,ty-5,tx+5,ty-5,tx+3.5,ty-8,Wood);
        Rect((int)tx-3,(int)ty-2,6,2,Wood); Px((int)tx,(int)ty-2,Shine); break;
      case 4:
        Tri(tx-bw-1,ty+2,tx+bw+1,ty+2,tx,ty-15,Ink);
        for(int j=0;j<14;j++){ double w=bw*.85*(1-j/14.0); int y=(int)(ty+1-j);
          for(int x=(int)Math.Ceiling(tx-w);x<=(int)Math.Floor(tx+w);x++) Px(x,y,(j/4)%2==0?Rose:Lilac); }
        Cap(tx-bw+1,ty,tx+bw-1,ty,1,1,Gold); Spark(tx-1,ty-4,Shine); Spark(tx+1,ty-9,Ivory);
        Disc(tx,ty-14,2.8,Bronze); Disc(tx,ty-14,2,Gold); break;
      case 5:
        Cap(tx-bw-5,ty+1,tx+bw+5,ty+1,2,2,Wood); Cap(tx-bw-4,ty,tx+bw+4,ty,1.3,1.3,Straw);
        Rect((int)(tx-bw*.7)-1,(int)ty-7,(int)(bw*1.4)+3,8,Wood);
        Rect((int)(tx-bw*.7),(int)ty-6,(int)(bw*1.4)+1,7,Straw);
        Rect((int)(tx-bw*.7),(int)ty-6,(int)(bw*1.4)+1,1,Linen);
        Rect((int)(tx-bw*.7),(int)ty-2,(int)(bw*1.4)+1,2,Ocean);
        for(int x=(int)(tx-bw+1);x<tx+bw;x+=3) Px(x,(int)ty,Tan);
        Disc(tx+bw-1,ty-1,2,Gold); Px((int)(tx+bw-1),(int)ty-1,Ivory); break;
      case 6:
        Disc(tx,ty-3,bw+1,Navy); Disc(tx,ty-3,bw,Frost);
        Tri(tx,ty-bw-2,tx+bw-1,ty+2,tx,ty+2,Sky);
        CozyBand(tx,ty,bw);
        Disc(tx,ty-bw-4,3,WoolShadow); Disc(tx-.5,ty-bw-4.5,2.4,Ivory);
        for(int i=-2;i<=2;i++) Px((int)tx+i*2,(int)ty-4+(i%2),Ivory);
        break;
      case 7:
        for(int i=-2;i<=2;i++) {
          double x=tx+i*3.6,y=ty-Math.Abs(i)*-.8;
          Tri(x-3,y+1,x+1,y+1,x-2,y-4,LeafDark); Tri(x-2,y,x+1,y,x-1,y-3,Leaf);
        }
        for(int i=-2;i<=2;i++){
          double x=tx+i*3.8,y=ty-2+Math.Abs(i)*.6; int flower=i%2==0?Rose:Lilac;
          Disc(x,y,3.1,Berry); Disc(x-1,y,1.8,flower); Disc(x+1,y,1.8,flower); Disc(x,y-1.5,1.7,Pearl);
          Disc(x,y,.9,Gold);
        }
        break;
      case 8:
        Cap(tx-6,ty+1,tx+6,ty-4,1.2,1.2,Wood);
        Tri(tx-5,ty-1,tx+7,ty-5,tx-4,ty-11,Ember);
        Tri(tx-4,ty-2,tx+5,ty-5,tx-3,ty-9,Flame);
        Tri(tx-4,ty-2,tx+1,ty-7,tx+5,ty-5,Peach);
        Cap(tx-4,ty-2,tx-3,ty-10,.7,.7,Gold); break;
    } }
  void Mushroom(){
    double x=Cl(1), y=BY-Hs+1, w=Math.Max(10,Ws*.47);
    Cap(x-w,y,x+w,y,2,2,Ember);
    for(int j=0;j<=11;j++){
      double width=w*Math.Sqrt(Math.Max(0,1-j*j/144.0));
      int row=(int)Math.Round(y-j);
      for(int px=(int)Math.Ceiling(x-width);px<=(int)Math.Floor(x+width);px++){
        double rx=(px-x)/Math.Max(1,width);
        Px(px,row,Math.Abs(rx)>.9||j==11?Ember:rx>.34?Ruby:j>6?Coral:Flame);
      }
    }
    Cap(x-w+1,y+1,x+w-1,y+1,1,1,Wood);
    Cap(x-w+2,y,x+w-2,y,1,1,Linen);
    Disc(x-5,y-5,2.6,Ivory); Disc(x+3,y-8,2.1,Ivory); Disc(x+7,y-3,1.5,Wool);
    Px((int)x-5,(int)y-5,Pearl); Px((int)x+3,(int)y-8,Pearl);
  }
  void Accessory(){
    if(accessory==1){
      double x=Cl(.65)-Ws*.35,y=BY-Hs*.68;
      Tri(x,y,x-7,y-4,x-7,y+4,Berry); Tri(x,y,x+6,y-4,x+6,y+4,Berry);
      Tri(x,y,x-6,y-3,x-6,y+3,Rose); Tri(x,y,x+5,y-3,x+5,y+3,Pearl);
      Tri(x-1,y+1,x-4,y+7,x-1,y+5,Berry); Tri(x+1,y+1,x+4,y+7,x+1,y+5,Rose);
      Disc(x,y,2.1,Bronze); Disc(x,y,1.4,Gold); Px((int)x-1,(int)y-1,Shine);
    } else if(accessory==2){
      double x=Cl(1)+hatX,y=BY-Hs-2+Math.Max(-1,hatY);   // a coroa só encosta: mais que isso ela se solta
      if(form==1||form==6||cap>0){ y=Math.Max(8,y-8); }
      Rect((int)x-8,(int)y-4,17,6,Bronze); Rect((int)x-7,(int)y-3,15,4,Gold);
      for(int i=-1;i<=1;i++){
        double px=x+i*6, tip=y-(i==0?10:8);
        Tri(px-3,y-3,px+3,y-3,px,tip,Bronze);
        Tri(px-2,y-3,px+2,y-3,px,tip+2,Gold); Disc(px,tip,1.4,Shine);
      }
      Rect((int)x-6,(int)y,13,1,Shine); Gem(x,y-3,Berry,Rose,Ivory);
    }
  }
  void Glasses(){
    int ey=(int)Math.Round(BY-Hs*0.56), exs=(int)Math.Max(3,Math.Min(9,Math.Round(Ws*0.2))), ecx=(int)Math.Round(Cl(0.5)+eyeDx);
    for(int s=-1;s<=1;s+=2){ int x=ecx+s*exs-1; Rect(x-2,ey-2,7,1,12); Rect(x-2,ey+4,7,1,12); Rect(x-2,ey-1,1,5,12); Rect(x+4,ey-1,1,5,12); }
    Rect(ecx-exs+4,ey+1,Math.Max(1,2*exs-7),1,12); }
  void Snack(){
    int bx=(int)(cx+Ws/2)+1, by=(int)BY;
    for(int j=0;j<9;j++){ int w=6+j/4, x0=bx+(8-w)/2; for(int i=0;i<w;i++) Px(x0+i,by-9+j,((i/2)%2==0)?24:14); }
    Disc(bx+2,by-10,2.2,14); Disc(bx+5,by-11,2.2,18); Disc(bx+4,by-12,1.8,14); Disc(bx+6,by-9.5,1.6,5); }
  void Bottle(){ int bx=(int)hX, by=(int)hY; Rect(bx-1,by-6,4,6,13); Rect(bx-1,by-4,4,4,bottle); Rect(bx,by-8,2,2,18); Px(bx-1,by-6,5); }

  void EyeBig(int type,int x,int y){
    switch(type){
      case 0: Rect(x,y,4,6,6); Rect(x,y,2,2,5); break;
      case 1: Px(x,y+3,6); Px(x+1,y+2,6); Px(x+2,y+1,6); Px(x+3,y+2,6); Px(x+4,y+3,6); Px(x+2,y+2,6); break;
      case 2: Rect(x,y+3,5,1,6); Px(x,y+2,6); Px(x+4,y+2,6); break;
      case 3: Rect(x,y-1,4,8,6); Rect(x,y-1,2,2,5); break;
      case 4: Px(x,y,6); Px(x+4,y,6); Px(x+1,y+1,6); Px(x+3,y+1,6); Px(x+2,y+2,6); Px(x+1,y+3,6); Px(x+3,y+3,6); Px(x,y+4,6); Px(x+4,y+4,6); break;
      default: Eye(type,x+1,y+2,3); break; } }
  void MouthBig(int type,int x,int y){
    switch(type){
      case 0: Px(x-4,y,6); Px(x+4,y,6); Px(x-3,y+1,6); Px(x+3,y+1,6); Rect(x-2,y+2,5,1,6); break;
      case 1: Rect(x-1,y,3,3,6); Px(x,y+1,7); break;
      case 3: case 8: Rect(x-4,y,9,1,6); Rect(x-3,y+1,7,2,6); Rect(x-2,y+3,5,1,6); Rect(x-1,y+2,3,1,7); break;
      case 10: Rect(x-2,y,5,5,6); Rect(x-1,y+3,3,1,7); break;
      default: Mouth(type,x,y); break; } }
  void FaceBig(){
    double cy=BY-Hs/2; int ecx=(int)Math.Round(Cl(0.5)+eyeDx), ex=(int)Math.Round(Ws*0.2), ey=(int)Math.Round(cy-Hs*0.1), my=(int)Math.Round(cy+Hs*0.16);
    EyeBig(eye,ecx-ex-2,ey); EyeBig(wink>0?1:eye,ecx+ex-2,ey);
    mX=ecx; mY=my; if(mouth>=0) MouthBig(mouth,ecx,my);
    if(blush>0){ Rect(ecx-ex-6,my-2,4,3,8); Rect(ecx+ex+3,my-2,4,3,8); } }

  // Cor do visual em uso (chapéu, fantasia ou acessório): o rastro mistura o corpo com ela.
  int Accent(){
    if(cap>0&&form!=5){ int[] c={0,Sky,Ruby,Flame,Rose,Straw,Sky,Rose,Flame}; return cap<c.Length?c[cap]:0; }
    switch(form){ case 1: return Violet; case 2: return Lilac; case 3: return Flame; case 4: return Rose; case 6: return Ruby; }
    if(accessory==1) return Berry; if(accessory==2) return Gold; return 0; }
  int Mix(int body,double k){ int a=Accent(); if(a==0) return body; int v=pl[a];
    int r=(int)(((body>>16)&255)*(1-k)+((v>>16)&255)*k), g=(int)(((body>>8)&255)*(1-k)+((v>>8)&255)*k), bl=(int)((body&255)*(1-k)+(v&255)*k);
    return (r<<16)|(g<<8)|bl; }
  public int SplashColor { get { return Mix(pl[2],.5); } }
  public int SplashHighlight { get { return Mix(pl[1],.4); } }
  public int SplashShadow { get { return Mix(pl[3],.5); } }
  public int SplashOutline { get { return Mix(pl[4],.4); } }

  static bool OutlineSource(int n) {
    return (n>=1&&n<=3)||(n>=9&&n<=12)||(n>=15&&n<=17)||(n>=19&&n<=24&&n!=22)||n==7||n==18||(n>=55&&n<=58);
  }

  public byte[] Render(){
    var pixels = new byte[W*H*4];
    RenderInto(pixels);
    return pixels;
  }

  // Redesenha só quando algum pixel mudou: respirando parado, a maioria dos quadros sai idêntica e a tela nem precisa ser atualizada.
  readonly byte[] fresh = new byte[W*H*4], shown = new byte[W*H*4]; bool painted;
  int splash1, splash2, splash3, splash4;
  public bool Paint(WriteableBitmap target){
    RenderInto(fresh);
    bool same=painted;
    for(int i=0; same && i<fresh.Length; i++) same=fresh[i]==shown[i];
    if(same) return false;
    Buffer.BlockCopy(fresh,0,shown,0,fresh.Length); painted=true;
    target.WritePixels(new Int32Rect(0,0,W,H),fresh,W*4,0);
    return true;
  }
  public bool SplashChanged(){
    int a=SplashColor, h=SplashHighlight, s=SplashShadow, o=SplashOutline;
    if(a==splash1&&h==splash2&&s==splash3&&o==splash4) return false;
    splash1=a; splash2=h; splash3=s; splash4=o; return true;
  }

  public void RenderInto(byte[] o){
    Array.Copy(pal,pl,pal.Length); int[] hh=hues[hue]; pl[1]=hh[0]; pl[2]=hh[1]; pl[3]=hh[2]; pl[4]=hh[3];
    if(hue==0){
      if(form==1){ pl[1]=0xC6B6FA; pl[2]=0x9880D8; pl[3]=0x7355B4; pl[4]=0x503781; }
      else if(form==2){ pl[1]=0xC7F4E1; pl[2]=0x8BD6C5; pl[3]=0x56AFAC; pl[4]=0x377E83; }
      else if(form==3){ pl[1]=0xFFC18E; pl[2]=0xE98A5B; pl[3]=0xC85D49; pl[4]=0x8A423A; }
      else if(form==4){ pl[1]=0xF6D9F3; pl[2]=0xD8ABE7; pl[3]=0xB382C8; pl[4]=0x77558F; }
      else if(form==6){ pl[1]=0xFFEDD3; pl[2]=0xDFC0A0; pl[3]=0xBD916C; pl[4]=0x806049; }
    }
    if(form==5){ pl[1]=0xF0FBFF; pl[2]=0xC5DEFA; pl[3]=0x93B0DB; pl[4]=0x6983B5; }
    // cor escolhida, poção e formas valem mais que a pele herdada
    if(skin!=null&&skin.Length==4&&hue==0&&form==0) for(int i=0;i<4;i++) pl[1+i]=skin[i];
    if(heat>0){ pl[1]=Lerp(pl[1],0xFFE2C4,.22*heat); pl[2]=Lerp(pl[2],0xE7A07A,.14*heat); }
    if(dusk>0){ pl[1]=Lerp(pl[1],0xFFC795,.24*dusk); pl[2]=Lerp(pl[2],0xE88F62,.17*dusk); pl[3]=Lerp(pl[3],0x9A4F6B,.18*dusk); pl[4]=Lerp(pl[4],0x4A2750,.22*dusk); }
    if(night>0) for(int i=1;i<=4;i++) pl[i]=Lerp(pl[i],0x0E1733,.26*night);     // madrugada: o corpo escurece e o núcleo aparece
    if(coreR>0){ double glow=.34+.22*beat+.22*night+(Expression ? .14*Glow : 0); int light=Lerp(0xFFF2B8,0xFFFFFF,.25*beat);
      if(think>0){ light=Lerp(light,0x9FF4FF,think); glow=Math.Min(1,glow+.55*think); }
      if(pulse>0) glow=Math.Min(1,glow+.5*pulse);
      if(dreamTint!=0){ light=Lerp(dreamTint,0xFFFFFF,dreamGlow); glow=Math.Min(1,glow+dreamGlow*.4); }
      pl[CoreMid]=Lerp(pl[1],light,Math.Min(1,glow+.2)); for(int i=0;i<3;i++) pl[Halo+i]=Lerp(pl[1+i],light,Math.Min(.8,glow*.55)); }
    Array.Clear(b,0,b.Length); Ws=W0*sx; Hs=H0*sy; Ws=Math.Min(Ws,56);
    if(form==2) Wings(1); else if(form==3) Wings(2);
    if(ball>0.001) Ball(); else {
      Body();
      if(form==5 && Hs>10){
        for(int i=-1;i<=1;i++){ double x=Cl(.12)+i*Ws*.25; double wave=Math.Sin(t*.08+i*1.8);
          Disc(x,BY-1.9+wave*.6,Math.Max(2,Ws*.10),2); }
      }
    }
    if(ball<0.001) Core();
    if(typing==2){ Notebook(); ArmTo(0.4,38,BY-5); ArmTo(0.3,51,BY-5-hb*2); }
    else if(typing==1){ Laptop(); ArmTo(0.45,37,BY-5.5-hb*2.5); ArmTo(0.25,42,BY-5.5-(1-hb)*2.5); }
    else { if(armR>0.03) ArmAng(1,armR,armRA); else if(form==1) ArmAng(1,0.55,0.2); if(armL>0.03) ArmAng(-1,armL,armLA); }
    if(ball>0.25) FaceBig(); else Face(); if(bub>0.05) Bubble();
    if(ball<0.001){
      if(form==1) Hat(); else if(form==3) Dragon(); else if(form==4){ Horn(); Mane(); }
      else if(form==6) Mushroom();
      else if(cap>0 && form!=5) Cap();
      if(form==2){ Gem(Cl(.97),BY-Hs+1,Violet,Lilac,Ivory); Spark(Cl(.97)+4,BY-Hs-2,Shine); }
      if(form==5){ Spark(Cl(.72)+Ws*.27,BY-Hs*.82,Ivory); Px((int)(Cl(.7)-Ws*.24),(int)(BY-Hs*.64),Frost); }
      Accessory();
      if(glasses>0) Glasses(); if(snack>0) Snack(); if(bottle>0) Bottle();
    }
    Array.Clear(o,0,o.Length); Top=(int)BY;
    for(int y=0;y<H;y++) for(int x=0;x<W;x++){
      int c=b[y*W+x];
      if(c==0 && (OutlineSource(At(x-1,y)) || OutlineSource(At(x+1,y)) || OutlineSource(At(x,y-1)) || OutlineSource(At(x,y+1)))) c=4;
      if(c==0) continue; if(y<Top&&Math.Abs(x-cx)<=10) Top=y;
      int v=pl[c], i=(y*W+x)*4; int a0=c<alpha.Length?alpha[c]:255; int opacity=form==5 ? a0*72/100 : a0; o[i]=(byte)(v&255); o[i+1]=(byte)((v>>8)&255); o[i+2]=(byte)((v>>16)&255); o[i+3]=(byte)opacity;
      // pre-multiplica o alfa (Pbgra32)
      int a=opacity; o[i]=(byte)(o[i]*a/255); o[i+1]=(byte)(o[i+1]*a/255); o[i+2]=(byte)(o[i+2]*a/255); }
  }
}
