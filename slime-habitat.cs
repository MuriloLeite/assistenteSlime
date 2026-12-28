// Habitat: janelas como terreno (só retângulos e classe, nunca títulos) e o clima da máquina.
using System; using System.Collections.Generic; using System.Runtime.InteropServices;

public static class Terrain {
 [StructLayout(LayoutKind.Sequential)] public struct RC { public int L, T, R, B; }
 public class Win { public IntPtr H; public RC R; public bool Solid; }       // Solid = serve de chão; as outras só cobrem
 public class Ledge { public IntPtr H; public int X0, X1, Y; }

 delegate bool EnumProc(IntPtr h, IntPtr p);
 [DllImport("user32.dll")] static extern bool EnumWindows(EnumProc f, IntPtr p);
 [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
 [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr h, int i);
 [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out RC r);
 [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr h, System.Text.StringBuilder s, int n);
 [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h, int a, out RC r, int cb);
 [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h, int a, out int v, int cb);

 static readonly uint self = (uint)System.Diagnostics.Process.GetCurrentProcess().Id;
 public static List<Win> Fake;          // testes (MASCOTE_LEDGES): janelas inventadas, já em DIP, no lugar da varredura
 static List<Win> found;
 static readonly EnumProc callback = new EnumProc(Add);

 static bool Cloaked(IntPtr h) { int c; return DwmGetWindowAttribute(h, 14, out c, 4) == 0 && c != 0; }
 static bool Bounds(IntPtr h, out RC r) { return DwmGetWindowAttribute(h, 9, out r, 16) == 0 || GetWindowRect(h, out r); }

 static bool Add(IntPtr h, IntPtr p) {
  if (!IsWindowVisible(h) || IsIconic(h)) return true;
  uint pid; GetWindowThreadProcessId(h, out pid); if (pid == self) return true;
  int ex = GetWindowLong(h, -20);
  if ((ex & 0x20) != 0 || Cloaked(h)) return true;
  RC r; if (!Bounds(h, out r) || r.R - r.L < 60 || r.B - r.T < 40) return true;
  var name = new System.Text.StringBuilder(64); GetClassName(h, name, 64);
  string cls = name.ToString();
  if (cls == "Progman" || cls == "WorkerW") return true;
  bool bar = cls == "Shell_TrayWnd" || cls == "Shell_SecondaryTrayWnd";       // a barra de tarefas cobre, mas não é chão
  found.Add(new Win { H = h, R = r, Solid = !bar && (ex & 0x08000080) == 0 });
  return true;
 }

 // Posição atual de uma janela em pixel físico (ou DIP nas inventadas). Falso se sumiu.
 public static bool Frame(IntPtr h, out RC r) {
  r = new RC();
  if (Fake != null) { foreach (var w in Fake) if (w.H == h) { r = w.R; return true; } return false; }
  return IsWindowVisible(h) && !IsIconic(h) && !Cloaked(h) && Bounds(h, out r);
 }

 public sealed class Point {
  private IntPtr target;
  private RC origin;
  private double elapsed, lastCheck;
  public double X, Y, Strength;
  public bool Active { get { return target != IntPtr.Zero; } }

  public bool Start(IntPtr window) {
   Stop();
   if (window==IntPtr.Zero || !Frame(window,out origin)) return false;
   target=window;
   elapsed=lastCheck=0;
   return true;
  }
  public void Stop() { target=IntPtr.Zero; }

  public void Tick(double dt, double ox, double oy, double scale, double x, double y, double size,
                   double mouseX, double mouseY, bool blocked) {
   elapsed+=dt;
   if (blocked || elapsed>=2.6 || scale<=0) Stop();
   if (Active && elapsed-lastCheck>=.08) {
    lastCheck=elapsed;
    RC current;
    if (!Frame(target,out current) || current.L!=origin.L || current.R!=origin.R ||
        current.T!=origin.T || current.B!=origin.B) Stop();
   }
   if (Active) {
    double left=ox+origin.L*scale, right=ox+origin.R*scale;
    double top=oy+origin.T*scale, bottom=oy+origin.B*scale;
    double dx=Math.Max(left,Math.Min(right,x))-x, dy=Math.Max(top,Math.Min(bottom,y))-y;
    double length=Math.Sqrt(dx*dx+dy*dy);
    if (length<24*size || (Math.Abs(mouseX-x)<48*size && Math.Abs(mouseY-y)<40*size)) Stop();
    else { X=dx/length; Y=dy/length; }
   }
   Strength=Math.Max(0,Math.Min(1,Strength+dt*(Active ? 5 : -6)));
   if (blocked) Strength=0;
  }
 }

 // Bordas em DIP do canvas: dip = origem + físico * k. Janelas em ordem de cima para baixo.
 public static List<Ledge> Scan(double ox, double oy, double k, double width, double floor, double minW, double headroom) {
  List<Win> list;
  if (Fake != null) list = Fake;
  else {
   found = new List<Win>(32); EnumWindows(callback, IntPtr.Zero); list = found;
   foreach (var w in list) {
    var r = w.R;
    w.R = new RC { L = (int)Math.Round(ox + r.L * k), R = (int)Math.Round(ox + r.R * k), T = (int)Math.Round(oy + r.T * k), B = (int)Math.Round(oy + r.B * k) };
   }
  }
  return Ledges(list, (int)minW, (int)headroom, 0, 0, (int)width, (int)floor);
 }

 // Topo de cada janela menos o que as janelas de cima cobrem.
 public static List<Ledge> Ledges(List<Win> w, int minW, int headroom, int left, int top, int right, int floor) {
  var o = new List<Ledge>();
  for (int i = 0; i < w.Count; i++) {
   if (!w[i].Solid) continue;
   var r = w[i].R; int y = r.T;
   if (y - top < headroom || y > floor - 24 || r.R - r.L < minW) continue;
   var seg = new List<int[]>();
   seg.Add(new[] { Math.Max(left, r.L + 8), Math.Min(right, r.R - 8) });      // 8 px: canto arredondado do Windows 11
   for (int j = 0; j < i; j++) {
    var q = w[j].R; if (q.T > y + 3 || q.B < y - 1) continue;
    var n = new List<int[]>();
    foreach (var s in seg) {
     if (q.R <= s[0] || q.L >= s[1]) { n.Add(s); continue; }
     if (q.L > s[0]) n.Add(new[] { s[0], q.L });
     if (q.R < s[1]) n.Add(new[] { q.R, s[1] });
    }
    seg = n;
   }
   foreach (var s in seg) if (s[1] - s[0] >= minW) o.Add(new Ledge { H = w[i].H, X0 = s[0], X1 = s[1], Y = y });
  }
  return o;
 }

 // Plataforma de mão única: a borda mais alta que ainda está abaixo dos pés; null = chão da tela.
 public static Ledge Pick(List<Ledge> ledges, double x, double feet) {
  Ledge best = null;
  if (ledges != null) foreach (var a in ledges) if (x >= a.X0 && x <= a.X1 && a.Y >= feet - 1 && (best == null || a.Y < best.Y)) best = a;
  return best;
 }

 // A mesma previsão guia o olhar e resolve o contato. A largura do corpo
 // fica fixa durante a aproximação para a própria animação não trocar o alvo.
 public sealed class Flight {
  public string Target { get; private set; }
  public int Frames { get; private set; }
  public double Fraction { get; private set; }
  public double WallX { get; private set; }
  double nextX, nextH, nextVx, nextVh, lastWidth, lastCeiling;
  public void Clear() { Frames=0; Target=null; }

  public void Predict(double x, double h, double vx, double vh, double width, double half, double ceiling) {
   double expectedX=x+vx, expectedH=h+vh-.6, expectedVx=vx*.99, expectedVh=vh-.6;
   if(Frames>1 && width==lastWidth && ceiling==lastCeiling &&
      Math.Abs(x-nextX)<.01 && Math.Abs(h-nextH)<.01 &&
      Math.Abs(vx-nextVx)<.01 && Math.Abs(vh-nextVh)<.01) {
    Frames--;
   } else {
    Clear();
    lastWidth=width; lastCeiling=ceiling;
    for(int step=1; step<=6; step++) {
     double dx=vx, dy=vh-.6;
     double endX=x+dx, endH=h+dy;
     double vertical=2, horizontal=2;
     if(dy<0 && endH<=0) vertical=Math.Max(0,-h/dy);
     else if(dy>0 && endH>=ceiling) vertical=Math.Max(0,(ceiling-h)/dy);
     if((dx<-.5 && endX<=half) || (dx>.5 && endX>=width-half)) {
      WallX=dx<0 ? half : width-half;
      horizontal=Math.Max(0,(WallX-x)/dx);
     }
     if(Math.Min(vertical,horizontal)<=1) {
      Frames=step;
      Fraction=Math.Min(vertical,horizontal);
      Target=horizontal<vertical ? (dx<0 ? "left" : "right") : (dy>0 ? "ceil" : "floor");
      break;
     }
     x=endX; h=endH; vx*=.99; vh=dy;
    }
   }
   // A previsão do quadro seguinte parte do estado antes da integração.
   nextX=expectedX; nextH=expectedH; nextVx=expectedVx; nextVh=expectedVh;
  }
 }

 // Salto que desce exatamente em (dx, dy acima): mesma integração do estado fall (vh -= .6; h += vh; x += vx; vx *= .99).
 // Devolve { vh inicial, vx inicial, quadros }.
 public static double[] Plan(double dx, double dy, double S) {
  double v = Math.Sqrt(1.2 * (Math.Max(dy, 0) + 12 * S)), h = 0, s = v; int t = 0;
  while (t < 400) { t++; double p = h; h += s; s -= .6; if (p >= dy - .5 && h <= dy && s < 0) break; }
  return new[] { v + .6, .01 * dx / (1 - Math.Pow(.99, t)), t };
 }
}

// A borda em que o Slime está. Posições em DIP.
public class Perch {
 public bool On;
 public double Y, X0, X1, DX, DY;
 IntPtr h; Terrain.RC last, anchor; int anchorAt, stillSince; bool armed, hovering;

 public bool Attach(Terrain.Ledge l, int now) {
  if (!Terrain.Frame(l.H, out last)) return false;
  h = l.H; Y = l.Y; X0 = l.X0; X1 = l.X1; anchor = last; anchorAt = now; On = true; armed = false; hovering = false;
  return true;
 }

 // 0 = perdeu (sumiu ou mexeu mais de 60 px em 250 ms), 1 = parada, 2 = andou (DX, DY já somados).
 public int Follow(double k, int now) {
  Terrain.RC r;
  if (!Terrain.Frame(h, out r)) return 0;
  if (Math.Abs(r.L - anchor.L) * k > 60 && Math.Abs(r.R - anchor.R) * k > 60 || Math.Abs(r.T - anchor.T) * k > 60) return 0;
  if (now - anchorAt > 250) { anchor = r; anchorAt = now; }
  int dl = r.L - last.L, dr = r.R - last.R, dt = r.T - last.T;
  if (dl == 0 && dr == 0 && dt == 0) return 1;
  last = r;
  DX = (dl == dr ? dl : 0) * k; DY = dt * k;
  X0 += dl * k; X1 += dr * k; Y += DY;
  return 2;
 }

 // Nova varredura: a borda ainda existe embaixo dele (não foi coberta)?
 public bool Refresh(List<Terrain.Ledge> ledges, double x) {
  foreach (var a in ledges)
   if (a.H == h && Math.Abs(a.Y - Y) < 4 && x >= a.X0 - 14 && x <= a.X1 + 14) { X0 = a.X0; X1 = a.X1; Y = a.Y; return true; }
  return false;
 }

 // No meio da tela só captura o mouse depois de 250 ms parado em cima dele.
 public bool Arm(bool hover, double moved, int now) {
  if (!hover) { armed = false; hovering = false; return false; }
  if (!hovering || (!armed && moved > 2)) { hovering = true; stillSince = now; }
  if (now - stillSince >= 250) armed = true;
  return armed;
 }
}

// Carga do processador é calor; bateria é energia.
public class Climate {
 [DllImport("kernel32.dll")] static extern bool GetSystemTimes(out long idle, out long kernel, out long user);
 [StructLayout(LayoutKind.Sequential)] public struct Power { public byte Line, Flag, Percent, Reserved; public int Life, Full; }
 [DllImport("kernel32.dll")] static extern bool GetSystemPowerStatus(out Power p);
 public double Heat, Load, Battery = 1;
 long idle0, total0;

 public void Sample() {
  long idle, kernel, user;
  if (GetSystemTimes(out idle, out kernel, out user)) {
   long total = kernel + user;
   if (total0 != 0 && total > total0) {
    Load = Math.Max(0, Math.Min(1, 1.0 - (double)(idle - idle0) / (total - total0)));
    Heat += (Math.Max(0, Math.Min(1, (Load - .5) / .4)) - Heat) * .08;     // esquenta e esfria devagar
   }
   idle0 = idle; total0 = total;
  }
  Power p;
  if (GetSystemPowerStatus(out p))
   Battery = p.Line == 1 || (p.Flag & 128) != 0 || p.Percent > 100 ? 1 : .25 + .75 * p.Percent / 100.0;
 }
}
