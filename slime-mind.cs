// Mente do Slime: impulsos, escolha em cenas, humor lento, lugares, genoma. Sem WPF, sem relogio proprio, sem mouse.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Runtime.InteropServices;
using System.Text;

public static class SlimeIdle {
  [StructLayout(LayoutKind.Sequential)] struct LII { public uint cb; public uint time; }
  [DllImport("user32.dll")] static extern bool GetLastInputInfo(ref LII info);
  // Segundos sem teclado nem mouse (so o tempo; nada do que foi digitado).
  public static double Seconds() {
    LII i = new LII(); i.cb = 8;
    if (!GetLastInputInfo(ref i)) return 0;
    return unchecked((uint)Environment.TickCount - i.time) / 1000.0;
  }
}

public sealed class SlimeAct {
  public string Name, Text; public double[] G; public double Cost, Tau, Dur, Min; public double[] M; public bool Bid;
  public SlimeAct(string name, string text, double[] g, double cost, double[] m, double tau, double dur, bool bid, double min) {
    Name = name; Text = text; G = g; Cost = cost; M = m; Tau = tau; Dur = dur; Bid = bid; Min = min; }
}

public sealed class SlimeGenome {
  public const int LEN = 16;   // 0-2 aparencia | 3-7 temperamento | 8-15 metabolismo e cognicao
  public const int VIS = 3;
  public static readonly string[] Names = { "matiz", "saturação", "luz", "abertura", "constância", "extroversão", "afabilidade", "inquietação",
    "ritmo do tédio", "ritmo da curiosidade", "ritmo do sono", "relógio", "peso do contato", "aprendizado", "acaso", "fôlego" };
  public byte[] B = new byte[LEN];
  public double U(int i) { return B[i] / 255.0; }
  static double Gauss(Random r) { return Math.Sqrt(-2 * Math.Log(1 - r.NextDouble())) * Math.Cos(2 * Math.PI * r.NextDouble()); }
  static byte Fit(double v) {
    while (v < 0 || v > 255) { if (v < 0) v = -v; if (v > 255) v = 510 - v; }
    return (byte)Math.Round(v);
  }
  public static SlimeGenome Founder(Random r) {
    SlimeGenome g = new SlimeGenome();
    for (int i = 0; i < LEN; i++) g.B[i] = (byte)(255 * (r.NextDouble() + r.NextDouble() + r.NextDouble()) / 3);
    return g;
  }
  static void Shift(SlimeGenome c, int i, Random r) { c.B[i] = Fit(c.B[i] + (r.Next(2) == 0 ? -1 : 1) * (0.10 + 0.15 * r.NextDouble()) * 255); }
  // O filho sempre difere na aparencia e no temperamento.
  public SlimeGenome Mutate(Random r) {
    SlimeGenome c = new SlimeGenome(); Array.Copy(B, c.B, LEN);
    for (int i = 0; i < LEN; i++) if (r.NextDouble() < 0.20) c.B[i] = Fit(c.B[i] + Gauss(r) * 0.10 * 255);
    Shift(c, r.Next(0, VIS), r); Shift(c, r.Next(3, 8), r);
    return c;
  }
  public static SlimeGenome Cross(SlimeGenome a, SlimeGenome b, double wa, Random r) {
    SlimeGenome c = new SlimeGenome(); int i = 0;
    while (i < LEN) { SlimeGenome src = r.NextDouble() < wa ? a : b; int n = 1 + r.Next(4); while (n-- > 0 && i < LEN) { c.B[i] = src.B[i]; i++; } }
    return c;
  }
}

public sealed class SlimeChild { public SlimeGenome G; public double[] L, Q, Wt; public double Mood; }

public sealed partial class SlimeMind {
  const int HUN = 0, FAT = 1, SLP = 2, BOR = 3, CUR = 4, AFF = 5, FEA = 6;
  public static readonly string[] Drives = { "fome", "cansaço", "sono", "tédio", "curiosidade", "contato", "receio" };
  static readonly double[] W = { 1.0, 0.8, 1.2, 0.9, 0.7, 0.8, 1.3 };
  public static readonly SlimeAct[] Acts = {
    new SlimeAct("hop",     "dar uns pulos",       V(0,0,0,.11,.25,0,0),     .5,  D(.1,.3,.1),      90,  6.3, false,   0),
    new SlimeAct("look",    "olhar em volta",      V(0,0,0,.07,.40,0,.20),   .1,  D(0,.1,0),       120,  4.7, false,   0),
    new SlimeAct("wave",    "acenar",              V(0,0,0,.07,0,.25,0),     .15, D(.3,.2,0),      600,  4.4, true,  420),
    new SlimeAct("kiss",    "mandar um beijo",     V(0,0,0,.05,0,.30,0),     .1,  D(.5,0,0),      1200,  3.1, true,  900),
    new SlimeAct("dance",   "dançar",              V(0,0,0,.22,0,0,0),       .6,  D(.7,.5,.2),     120,  8.1, false,  20),
    new SlimeAct("excited", "pular no lugar",      V(0,0,0,.18,0,0,0),       .6,  D(.5,.7,.3),     200,  5.6, false,  30),
    new SlimeAct("boing",   "um pulo alto",        V(0,0,0,.13,0,0,0),       .5,  D(.4,.5,.2),     240,  2.6, false,  30),
    new SlimeAct("stretch", "esticar",             V(0,.20,.05,.07,0,0,0),   .05, D(-.1,-.3,-.1),  480,  3.4, false,  30),
    new SlimeAct("inflate", "inflar e flutuar",    V(0,0,0,.25,0,0,0),       .5,  D(.2,.1,.3),     900, 19.0, false, 900),
    new SlimeAct("fantasy", "fazer um truque",     V(0,0,0,.25,.30,0,0),     .5,  D(.3,.4,.4),     720,  5.0, false, 480) };
  static double[] V(double a, double b, double c, double d, double e, double f, double g) { return new double[] { a, b, c, d, e, f, g }; }
  static double[] D(double p, double a, double d) { return new double[] { p, a, d }; }

  public SlimeGenome Genome; public byte[] FounderLook = new byte[SlimeGenome.VIS]; public SlimeChild Child;
  public double T, Mood, Resp = 1, S = 0.25, RestLeft, ActSum, PauseSum;
  public double[] X = new double[7], L = new double[16], F = new double[16];
  public double[] Q = new double[Acts.Length], Last = new double[Acts.Length], Count = new double[Acts.Length];
  public int Pos = 8, Target = 8, Seed, Gen, SceneLeft, Pets, Throws, LastAct = -1;
  public bool Sleeping, LastWasAct;
  public double LastActT = -1e9, LastSneeze = 0, LastPet = -1e9;
  public double LastReward, LastRewardAt = -1e9;
  public string Day = "", Why = "", Personality = "curioso";
  Random rg;

  public SlimeMind(int seed) {
    Seed = seed; rg = new Random(seed); Genome = SlimeGenome.Founder(rg);
    Array.Copy(Genome.B, FounderLook, SlimeGenome.VIS);
    for (int i = 0; i < Last.Length; i++) Last[i] = -1e9;
    Mood = Temperament;
  }

  static double Two(double u) { return Math.Pow(2, 2 * u - 1); }
  static double Clamp(double v, double a, double b) { return v < a ? a : (v > b ? b : v); }
  static double Fade(double dt, double tau) { return 1 - Math.Exp(-dt / tau); }
  public double Temperament { get { return BaseTemper + Drift; } }
  double BaseTemper { get { return 0.10 + 0.25 * (2 * Genome.U(5) - 1) + 0.20 * (2 * Genome.U(6) - 1) - 0.15 * (2 * Genome.U(7) - 1); } }
  double Circ(double hour) { return Math.Cos(2 * Math.PI * (hour - 15 - 2 * (2 * Genome.U(11) - 1)) / 24.0); }

  // dt em segundos; suporta qualquer tamanho (suspensao do computador).
  public void Step(double dt, double hour, bool away, bool asleep, double hunger) {
    if (dt <= 0) return;
    T += dt;
    X[HUN] = Clamp(hunger, 0, 1);
    X[FAT] *= Math.Exp(-dt / (90 / Two(Genome.U(15))));
    X[FEA] *= Math.Exp(-dt / 90);
    double up = 12600 / Math.Pow(2, 0.6 * (2 * Genome.U(10) - 1));
    if (asleep) { S *= Math.Exp(-dt / 1500); X[BOR] *= Math.Exp(-dt / 600); }
    else {
      double slow = away ? 2.5 : 1;
      S += (1 - S) * Fade(dt, up);
      X[BOR] += (1 - X[BOR]) * Fade(dt, slow * 50 / Two(Genome.U(8)));
      X[CUR] += (1 - X[CUR]) * Fade(dt, slow * 200 / Two(Genome.U(9)));
      X[AFF] += (1 - X[AFF]) * Fade(dt, 10800);
    }
    X[SLP] = S;
    // sono de dois processos: pressao (S) contra o relogio
    double bias = 0.25 * Circ(hour) - (away ? 0.25 : 0);
    if (!Sleeping && away && !Expecting && S > 0.67 + bias) Sleeping = true;
    else if (Sleeping && (!away || S < 0.20 + bias)) Sleeping = false;
    double target = Temperament - (X[HUN] > 0.8 ? 0.2 : 0);
    Mood += (target - Mood) * Fade(dt, 14400);
    double dq = Math.Exp(-dt / 2592000), dl = Math.Exp(-dt / 259200), df = Math.Exp(-dt / 86400), dc = Math.Exp(-dt / 3600);
    for (int i = 0; i < Q.Length; i++) { Q[i] *= dq; Count[i] *= dc; }
    for (int c = 0; c < 16; c++) { L[c] *= dl; F[c] *= df; }
    F[Pos] += (1 - F[Pos]) * Fade(dt, 1200);
    Resp += (1 - Resp) * Fade(dt, 21600);
    Grow(dt, asleep);
  }

  public void MoodDelta(double d) { Mood = Clamp(Mood + d / 50.0, -1, 1); }

  void Mark(int c, double d) {
    for (int k = c - 1; k <= c + 1; k++) if (k >= 0 && k < 16) L[k] = Clamp(L[k] + (k == c ? d : 0.4 * d) * (1 - Math.Abs(L[k])), -1, 1);
  }
  // Credita o ultimo ato escolhido, com peso menor quanto mais antigo.
  public void Reward(double r) {
    if (LastAct < 0) return;
    double age = T - LastActT;
    if (age > 60) return;
    Teach(LastAct, r, Math.Exp(-age / 30));
    LastReward = r; LastRewardAt = T;
  }
  public void Event(string kind, int cell) {
    cell = cell < 0 ? 0 : (cell > 15 ? 15 : cell);
    if (kind == "pet") {
      if (T - LastPet < 5) return;
      LastPet = T; Pets++; Reward(1); Resp += 0.5 * (1 - Resp); X[AFF] = Math.Max(0, X[AFF] - 0.2); X[FEA] *= 0.6; Mark(cell, 0.15);
      Outcome(OPET); Heard(1, 0.3);
    } else if (kind == "gentle") { Reward(0.6); Mark(cell, 0.1); Heard(1, 0.3); }
    else if (kind == "fruit") { Reward(0.8); Outcome(OFRUIT); Heard(1, 0.2); }
    else if (kind == "throw") {
      Throws++; Reward(-1); Mark(cell, -0.3); Heard(0, 0.3);
      // maus-tratos seguidos pesam mais
      Scare(0.35 * (1 + 0.5 * Math.Min(3, Rough))); Rough += 1;
      Outcome(OTHROW); Antecedent(ATHROW);
    }
    else if (kind == "flinch") { Reward(-0.5); Scare(0.10 * (1 + 0.5 * Math.Min(3, Rough))); Rough += 0.5; Heard(0, 0.15); }
    else if (kind == "startle") { Scare(0.30 / (1 + 0.08 * Hab)); Hab += 1; }   // o quinquagésimo pesa menos
    else if (kind == "interrupt") { Reward(-0.4); }
    else if (kind == "command") { Heard(1, 0.15); }
    else if (kind == "poke") { Scare(0.08); Heard(1, 0.1); }
    else if (kind == "split") Split();
    else if (kind == "join") Join();
  }
  public void Split() {
    if (Child != null) return;
    Child = new SlimeChild(); Child.G = Genome.Mutate(rg);
    Child.L = new double[16]; for (int c = 0; c < 16; c++) Child.L[c] = 0.5 * L[c];
    Child.Q = new double[Q.Length]; for (int i = 0; i < Q.Length; i++) Child.Q[i] = 0.5 * Q[i];
    Child.Wt = new double[Wt.Length]; for (int i = 0; i < Wt.Length; i++) Child.Wt[i] = 0.5 * Wt[i];
    Child.Mood = 0.5 * Mood;
  }
  public void Join() {
    if (Child == null) return;
    Genome = SlimeGenome.Cross(Genome, Child.G, 0.75, rg); Gen++;
    for (int c = 0; c < 16; c++) L[c] = 0.75 * L[c] + 0.25 * Child.L[c];
    for (int i = 0; i < Q.Length; i++) Q[i] = 0.75 * Q[i] + 0.25 * Child.Q[i];
    for (int i = 0; i < Wt.Length; i++) Wt[i] = 0.75 * Wt[i] + 0.25 * Child.Wt[i];
    Mood = 0.75 * Mood + 0.25 * Child.Mood;
    Child = null;
  }
  // null = visual atual (fundador). Senao { base, luz, sombra, contorno } em 0xRRGGBB.
  public int[] Skin(bool child) {
    SlimeGenome g = child ? (Child == null ? null : Child.G) : Genome;
    if (g == null) return null;
    bool same = true; for (int i = 0; i < SlimeGenome.VIS; i++) if (g.B[i] != FounderLook[i]) same = false;
    if (same) return null;
    double h = 360 * g.U(0), s = 0.45 + 0.35 * g.U(1), l = 0.48 + 0.16 * g.U(2);
    return new int[] { Hsl(h, s, l), Hsl(h, s, l + 0.20), Hsl(h, s, l - 0.14), Hsl(h, s, l - 0.32) };
  }
  static int Hsl(double h, double s, double l) {
    l = Clamp(l, 0, 1);
    double a = s * Math.Min(l, 1 - l);
    return (Chan(0, h, l, a) << 16) | (Chan(8, h, l, a) << 8) | Chan(4, h, l, a);
  }
  static int Chan(int n, double h, double l, double a) {
    double k = (n + h / 30.0) % 12;
    return (int)Math.Round(255 * (l - a * Math.Max(-1, Math.Min(Math.Min(k - 3, 9 - k), 1))));
  }

  public double Arousal { get { return Clamp(0.3 + 0.35 * X[BOR] + 0.4 * X[FEA] - 0.3 * X[FAT] - (Sleeping ? 0.3 : 0), 0, 1); } }
  public double Energy { get { return Clamp(1 - Math.Max(X[FAT], 0.7 * S), 0, 1); } }

  double Drive(SlimeAct a, int k) {
    if (a.G[k] <= 0) return 0;
    double x = X[k], y = Math.Max(0, x - a.G[k]);
    return W[k] * (x * x - y * y) * (k == AFF ? (a.Bid ? Resp : 1) * Two(Genome.U(12)) : 1);
  }
  double Liking(string name) {
    if (Personality == "carinhoso" && (name == "wave" || name == "kiss")) return 0.10;
    if (Personality == "curioso" && (name == "look" || name == "hop")) return 0.05;
    if (Personality == "sonolento" && name == "stretch") return 0.10;
    return 0;
  }
  int PickPlace() {
    double best = -9; int b = Pos;
    for (int c = 0; c < 16; c++) {
      double s = 0.35 * L[c] + 0.35 * (0.2 + X[CUR]) * (1 - F[c]) - 0.25 * Math.Abs(c - Pos) / 16.0 + 0.12 * rg.NextDouble() - (c == Pos ? 0.5 : 0);
      if (s > best) { best = s; b = c; }
    }
    return b;
  }

  static readonly double[] MoodAxis = { 1.0, 0.3, 0.2 };
  string Choose() {
    int n = Acts.Length; double[] v = new double[n]; double mean = 0, total = 0;
    for (int i = 0; i < n; i++) { mean += Value(i) / n; total += Count[i]; }
    Target = PickPlace();
    for (int i = 0; i < n; i++) {
      SlimeAct a = Acts[i]; double u = Liking(a.Name);
      for (int k = 0; k < 7; k++) u += Drive(a, k);
      u += 0.60 * (Value(i) - mean) * (0.5 + 0.5 * X[AFF]);
      u += 0.50 * Mood * (a.M[0] * MoodAxis[0] + a.M[1] * MoodAxis[1] + a.M[2] * MoodAxis[2]);
      u -= (0.30 * X[FAT] + 0.25 * X[HUN] + 0.40 * X[FEA]) * a.Cost;
      u -= 0.22 * Math.Exp(-(T - Last[i]) / a.Tau);
      if (a.Name == "hop") u += 0.10 * L[Target];
      if (T - Last[i] < a.Min) u = -99;
      if (total > 6 && Count[i] / total > 0.26) u = -99;   // nenhum ato domina
      v[i] = u;
    }
    int[] ix = new int[n]; for (int i = 0; i < n; i++) ix[i] = i;
    Array.Sort(ix, delegate(int p, int q) { int r = v[q].CompareTo(v[p]); return r != 0 ? r : p.CompareTo(q); });
    double temp = 0.08 * Two(Genome.U(14)), z = 0; double[] pr = new double[3];
    for (int k = 0; k < 3; k++) { pr[k] = v[ix[k]] < -50 ? 0 : Math.Exp((v[ix[k]] - v[ix[0]]) / temp); z += pr[k]; }
    double roll = rg.NextDouble() * z; int chosen = ix[0];
    for (int k = 0; k < 3; k++) { roll -= pr[k]; if (roll <= 0 && pr[k] > 0) { chosen = ix[k]; break; } }
    Explain(chosen, ix[0], mean);
    return Begin(chosen);
  }
  void Explain(int c, int best, double mean) {
    SlimeAct a = Acts[c]; double top = 0; string why = "variar um pouco";
    for (int k = 0; k < 7; k++) { double g = Drive(a, k); if (g > top) { top = g; why = Drives[k]; } }
    double ql = 0.60 * (Value(c) - mean) * (0.5 + 0.5 * X[AFF]);
    double md = 0.50 * Mood * (a.M[0] * MoodAxis[0] + a.M[1] * MoodAxis[1] + a.M[2] * MoodAxis[2]);
    if (ql > top) { top = ql; why = Value(c) - Q[c] > Math.Abs(Q[c]) ? "nesta situação costuma dar certo" : "das últimas vezes deu certo"; }
    if (md > top) { top = md; why = "o humor puxou para isso"; }
    if (a.Name == "hop" && 0.10 * L[Target] > top) why = "gosto daquele canto";
    if (c != best) why += " (não era a primeira opção; teve acaso)";
    Why = why;
  }
  string Begin(int c) {
    SlimeAct a = Acts[c];
    Array.Copy(Now, ActNow, K);
    LastAct = c; LastActT = T; Last[c] = T; Count[c] += 1;
    for (int k = 0; k < 7; k++) if (!(a.Bid && k == AFF) && k != SLP && k != HUN) X[k] = Math.Max(0, X[k] - a.G[k]);
    if (a.Bid) Resp = Math.Max(0.15, Resp * 0.75);
    X[FAT] = Math.Min(1, X[FAT] + (0.007 + 0.012 * a.Cost) * a.Dur);
    if (a.Name == "hop") Pos = Target;
    ActSum += a.Dur;
    return a.Name;
  }

  // Devolve o nome do proximo ato ou "rest" (RestSeconds diz por quanto tempo).
  public double RestSeconds;
  public string Decide() {
    RestSeconds = 0;
    if (Pending >= 0) {
      int c = Pending; Pending = -1;
      if (T - PendingAt < 120) { RestLeft = 0; Why = PendingWhy; LastWasAct = true; return Begin(c); }
    }
    if (RestLeft > 0.5) return Rest();
    if (SceneLeft <= 0 && ActSum > 0) {
      double r = 0.66 + 0.10 * rg.NextDouble() + (Personality == "sonolento" ? 0.03 : 0);
      if (Concentrated) r = Math.Min(0.86, r + 0.10);
      RestLeft = Math.Max(4, ActSum * r / (1 - r) - PauseSum); ActSum = 0; PauseSum = 0; LastWasAct = false;
      return Rest();
    }
    if (SceneLeft <= 0) SceneLeft = 1 + rg.Next(2) + (X[BOR] > 0.6 ? 1 : 0);
    if (LastWasAct) { LastWasAct = false; RestSeconds = 1 + 2 * rg.NextDouble(); PauseSum += RestSeconds; return "rest"; }
    SceneLeft--; LastWasAct = true;
    if (T - LastSneeze > 1800 && rg.NextDouble() < 0.02) { LastSneeze = T; ActSum += 1.6; LastAct = -1; Why = "poeira"; return "sneeze"; }
    return Choose();
  }
  string Rest() {
    RestSeconds = Math.Min(RestLeft, 6 + 4 * rg.NextDouble());
    RestLeft -= RestSeconds; return "rest";
  }

  // ---- persistencia: chave=valor, numeros em formato invariante
  static string N(double v) { return v.ToString("R", CultureInfo.InvariantCulture); }
  static string Join(double[] a) { string[] s = new string[a.Length]; for (int i = 0; i < a.Length; i++) s[i] = N(a[i]); return string.Join(",", s); }
  static string Hex(byte[] b) { return BitConverter.ToString(b).Replace("-", ""); }
  public string Save() {
    StringBuilder sb = new StringBuilder("version=1\r\n");
    Put(sb, "seed", Seed.ToString(CultureInfo.InvariantCulture));
    Put(sb, "genome", Hex(Genome.B)); Put(sb, "founder", Hex(FounderLook)); Put(sb, "gen", Gen.ToString(CultureInfo.InvariantCulture));
    Put(sb, "t", N(T)); Put(sb, "mood", N(Mood)); Put(sb, "resp", N(Resp)); Put(sb, "s", N(S));
    Put(sb, "x", Join(X)); Put(sb, "q", Join(Q)); Put(sb, "last", Join(Last)); Put(sb, "count", Join(Count));
    Put(sb, "l", Join(L)); Put(sb, "f", Join(F)); Put(sb, "pos", Pos.ToString(CultureInfo.InvariantCulture));
    Put(sb, "pets", Pets.ToString(CultureInfo.InvariantCulture)); Put(sb, "throws", Throws.ToString(CultureInfo.InvariantCulture));
    Put(sb, "day", Day);
    SaveLearned(sb);
    return sb.ToString();
  }
  static void Put(StringBuilder sb, string k, string v) { sb.Append(k).Append('=').Append(v).Append("\r\n"); }
  static double Num(string s) {
    double v = double.Parse(s, NumberStyles.Float, CultureInfo.InvariantCulture);
    if (double.IsNaN(v) || double.IsInfinity(v)) throw new FormatException();
    return v;
  }
  static void Fill(string s, double[] into) {
    string[] p = s.Split(','); if (p.Length != into.Length) throw new FormatException();
    for (int i = 0; i < p.Length; i++) into[i] = Num(p[i]);
  }
  static void Unhex(string s, byte[] into) {
    if (s.Length != 2 * into.Length) throw new FormatException();
    for (int i = 0; i < into.Length; i++) into[i] = Convert.ToByte(s.Substring(2 * i, 2), 16);
  }
  // null quando o texto esta corrompido.
  public static SlimeMind Parse(string text) {
    try {
      Dictionary<string, string> d = new Dictionary<string, string>();
      foreach (string line in text.Split('\n')) { int e = line.IndexOf('='); if (e > 0) d[line.Substring(0, e)] = line.Substring(e + 1).TrimEnd('\r'); }
      if (d["version"] != "1") return null;
      SlimeMind m = new SlimeMind(int.Parse(d["seed"], CultureInfo.InvariantCulture));
      Unhex(d["genome"], m.Genome.B); Unhex(d["founder"], m.FounderLook); m.Gen = int.Parse(d["gen"], CultureInfo.InvariantCulture);
      m.T = Num(d["t"]); m.Mood = Clamp(Num(d["mood"]), -1, 1); m.Resp = Num(d["resp"]); m.S = Clamp(Num(d["s"]), 0, 1);
      Fill(d["x"], m.X); Fill(d["q"], m.Q); Fill(d["last"], m.Last); Fill(d["count"], m.Count); Fill(d["l"], m.L); Fill(d["f"], m.F);
      m.Pos = Math.Max(0, Math.Min(15, int.Parse(d["pos"], CultureInfo.InvariantCulture)));
      m.Pets = int.Parse(d["pets"], CultureInfo.InvariantCulture); m.Throws = int.Parse(d["throws"], CultureInfo.InvariantCulture);
      m.Day = d["day"]; m.LastSneeze = m.T; m.LastPet = -1e9;
      m.LoadLearned(d);
      m.rg = new Random(unchecked(m.Seed + (int)(long)m.T));
      return m;
    }
    catch (FormatException) { return null; }
    catch (OverflowException) { return null; }
    catch (KeyNotFoundException) { return null; }
    catch (ArgumentException) { return null; }
  }
}

// ---- aprender e evoluir: valor por situação, rotina, antecipação, fala, hábito, estágios
public sealed partial class SlimeMind {
  public const int K = 10, SLOTS = 96, NA = 4, NY = 5;
  public const int ATHROW = 1, OPET = 0, OTHROW = 1, OFRUIT = 2, OAWAY = 3, OTYPING = 4;
  public static readonly string[] Situations = { "no começo do dia", "à tarde", "enquanto você digita", "com tudo parado", "sem ninguém por perto",
    "durante reunião ou vídeo", "em hora de trabalho", "durante conversa", "no silêncio ou foco", "com bom humor" };
  public static readonly string[] Antecedents = { "uma reunião", "um arremesso", "você voltar", "um foco" };
  public static readonly string[] Outcomes = { "carinho", "arremesso", "fruta", "você sair", "digitação" };
  public static readonly string[] Stages = { "broto", "jovem", "adulto", "veterano" };

  public double[] Wt = new double[10 * K];                 // um peso por ato e característica
  public double[] Now = new double[K], ActNow = new double[K];
  public double[] Here = new double[SLOTS], Busy = new double[SLOTS], Seen = new double[SLOTS];
  public double SlotTime, SlotHere, SlotBusy; public int Slot = -1;
  public double[] Assoc = new double[NA * NY], AssocN = new double[NA], Open = { -1, -1, -1, -1 };
  public int[] Hits = new int[NA];
  public double Talk = 0.5, Tokens = 1, TokensAt, SpokeAt = -1e9, Waiting = -1;
  public double Hab, Rough, Drift, Lived;
  public int Stage, Pending = -1;
  public double PendingAt; public string PendingWhy = "", Ctx = "";
  public bool Expecting, Concentrated, Waking, Present = true, Typing, Focus;

  public double Value(int i) {
    double v = Q[i];
    for (int k = 0; k < K; k++) v += Wt[i * K + k] * Now[k];
    return v;
  }
  void Teach(int act, double r, double recency) {
    double pred = Q[act], norm = 1;
    for (int k = 0; k < K; k++) { pred += Wt[act * K + k] * ActNow[k]; norm += ActNow[k] * ActNow[k]; }
    double step = 0.6 * Two(Genome.U(13)) * recency * (r - pred) / norm;
    Q[act] = Clamp(Q[act] + step, -1, 1);
    for (int k = 0; k < K; k++) Wt[act * K + k] = Clamp(Wt[act * K + k] + step * ActNow[k], -1, 1);
  }
  void Scare(double d) { X[FEA] = Math.Min(1, X[FEA] + d); }

  void Grow(double dt, bool asleep) {
    double forget = Math.Exp(-dt / 2592000);
    for (int i = 0; i < Wt.Length; i++) Wt[i] *= forget;
    if (Pending >= 0 && T - PendingAt >= 120) Pending = -1;   // a hora de agir passou
    Hab *= Math.Exp(-dt / 259200); Rough *= Math.Exp(-dt / 600);
    if (dt <= 120) Lived += dt;                            // tempo fechado ou suspenso não conta
    Drift += (Clamp(0.6 * (Mood - BaseTemper), -0.25, 0.25) - Drift) * Fade(dt, 1209600);
    for (int a = 0; a < NA; a++) if (Open[a] >= 0 && T - Open[a] >= 600) Close(a, T - Open[a] < 1200);
    if (Waiting >= 0 && T - Waiting > 60) { Waiting = -1; if (Present && !asleep) Talk += 0.05 * (0.1 - Talk); }
    int learned = Learned;
    int stage = 0;
    if (Lived >= 6 * 3600 && learned >= 1) stage = 1;
    if (Lived >= 40 * 3600 && learned >= 3) stage = 2;
    if (Lived >= 200 * 3600 && learned >= 5) stage = 3;
    if (stage > Stage) Stage = stage;                      // nunca regride
  }

  // Hábitos firmes (0-6): o corpo mostra um ponto em órbita para cada.
  public int Learned {
    get {
      int n = 0;
      for (int i = 0; i < Acts.Length; i++) {
        bool firm = Math.Abs(Q[i]) > 0.2;
        for (int k = 0; k < K && !firm; k++) if (Math.Abs(Wt[i * K + k]) > 0.2) firm = true;
        if (firm) n++;
      }
      for (int a = 0; a < NA; a++) for (int y = 0; y < NY; y++) if (Firm(a, y)) n++;
      int slots = 0; for (int s = 0; s < SLOTS; s++) if (Seen[s] >= 3 && Here[s] >= 0.6) slots++;
      if (slots >= 4) n++;
      if (Math.Abs(Talk - 0.5) > 0.25) n++;
      return Math.Min(6, n);
    }
  }

  // ---- contexto e rotina: só categoria, presença e horas
  public void Sense(double dt, double hour, bool weekend, bool typing, bool idle, bool away, string ctx, bool quiet, bool focus) {
    if (ctx == null) ctx = "";
    bool present = !away;
    bool wasMeet = Ctx == "meet" || Ctx == "video", meet = ctx == "meet" || ctx == "video";
    if (wasMeet && !meet) Antecedent(0);
    if (present && !Present) Antecedent(2);
    if (!present && Present) Outcome(OAWAY);
    if (typing && !Typing) Outcome(OTYPING);
    if (Focus && !focus) Antecedent(3);
    Present = present; Typing = typing; Focus = focus; Ctx = ctx;

    double a = 2 * Math.PI * hour / 24;
    Now[0] = Math.Sin(a); Now[1] = -Math.Cos(a); Now[2] = typing ? 1 : 0; Now[3] = idle && !away ? 1 : 0; Now[4] = away ? 1 : 0;
    Now[5] = meet ? 1 : 0; Now[6] = ctx == "code" || ctx == "doc" || ctx == "sheet" ? 1 : 0; Now[7] = ctx == "chat" ? 1 : 0;
    Now[8] = quiet || focus ? 1 : 0; Now[9] = Mood;

    int half = (int)(hour * 2) % 48, key = half + (weekend ? 48 : 0);
    if (key != Slot) { CloseSlot(); Slot = key; }
    if (dt > 0 && dt <= 120) { SlotTime += dt; if (present) SlotHere += dt; if (typing) SlotBusy += dt; }

    int next = (half + 1) % 48 + (weekend ? 48 : 0);
    double into = hour * 2 - Math.Floor(hour * 2);
    bool expecting = (into >= 0.5 && Usual(next)) || (into < 0.5 && Usual(key));
    Concentrated = Seen[key] >= 3 && Busy[key] >= 0.4;
    // acorda antes de você chegar
    if (expecting && away && Sleeping) { Sleeping = false; Waking = true; }
    Expecting = expecting;
  }
  public bool Usual(int slot) { return Seen[slot] >= 3 && Here[slot] >= 0.6; }
  void CloseSlot() {
    if (Slot >= 0 && SlotTime >= 300) {
      double a = Math.Max(0.2, 1 / (Seen[Slot] + 1));
      Here[Slot] += a * (SlotHere / SlotTime - Here[Slot]);
      Busy[Slot] += a * (SlotBusy / SlotTime - Busy[Slot]);
      Seen[Slot] += 1;
    }
    SlotTime = SlotHere = SlotBusy = 0;
  }

  // ---- antecipação: depois de X costuma vir Y
  public bool Firm(int a, int y) { return AssocN[a] >= 3 && Assoc[a * NY + y] >= 0.5; }
  void Outcome(int y) { for (int a = 0; a < NA; a++) if (Open[a] >= 0 && T - Open[a] < 600) Hits[a] |= 1 << y; }
  void Close(int a, bool learn) {
    if (learn) {
      for (int y = 0; y < NY; y++) Assoc[a * NY + y] += 0.25 * (((Hits[a] >> y) & 1) - Assoc[a * NY + y]);
      AssocN[a] += 1;
    }
    Open[a] = -1; Hits[a] = 0;
  }
  void Antecedent(int a) {
    if (Open[a] >= 0) { if (T - Open[a] < 60) return; Close(a, true); }
    Open[a] = T; Hits[a] = 0;
    int best = -1;
    for (int y = 0; y < NY; y++) if (Firm(a, y) && (best < 0 || Assoc[a * NY + y] > Assoc[a * NY + best])) best = y;
    if (best < 0) return;
    PendingWhy = "depois de " + Antecedents[a] + " costuma vir " + Outcomes[best];
    PendingAt = T;
    if (best == OPET) Pending = Index("wave");
    else if (best == OFRUIT) Pending = Index("excited");
    else if (best == OAWAY) Pending = Index("wave");
    else if (best == OTHROW) { Scare(0.4); Pending = Index("look"); }
    else { RestLeft = 120; SceneLeft = 0; ActSum = 0; }
  }
  static int Index(string name) { for (int i = 0; i < Acts.Length; i++) if (Acts[i].Name == name) return i; return 0; }

  // ---- quando falar: conversa espontânea (avisos e comandos não passam por aqui)
  public bool MaySpeak() {
    Tokens = Math.Min(2, Tokens + Math.Max(0, T - TokensAt) * Talk / 300); TokensAt = T;
    double gap = 360 * Math.Max(1, 0.5 / Math.Max(0.05, Talk));
    if (Concentrated || Tokens < 1 || T - SpokeAt < gap) return false;
    Tokens -= 1; SpokeAt = T; Waiting = T;
    return true;
  }
  void Heard(double outcome, double rate) {
    if (Waiting < 0 || T - Waiting > 60) return;
    Waiting = -1; Talk += rate * (outcome - Talk);
  }

  public void Unlearn() {
    Array.Clear(Q, 0, Q.Length); Array.Clear(Wt, 0, Wt.Length); Array.Clear(L, 0, L.Length);
    Array.Clear(Here, 0, SLOTS); Array.Clear(Busy, 0, SLOTS); Array.Clear(Seen, 0, SLOTS);
    Array.Clear(Assoc, 0, Assoc.Length); Array.Clear(AssocN, 0, NA);
    for (int a = 0; a < NA; a++) { Open[a] = -1; Hits[a] = 0; }
    Talk = 0.5; Hab = 0; Rough = 0; Pending = -1; SlotTime = SlotHere = SlotBusy = 0; Concentrated = Expecting = false;
  }

  void SaveLearned(StringBuilder sb) {
    Put(sb, "w", Join(Wt)); Put(sb, "now", Join(Now)); Put(sb, "actnow", Join(ActNow));
    Put(sb, "here", Join(Here)); Put(sb, "busy", Join(Busy)); Put(sb, "seen", Join(Seen));
    Put(sb, "slot", Join(new double[] { Slot, SlotTime, SlotHere, SlotBusy }));
    Put(sb, "assoc", Join(Assoc)); Put(sb, "assocn", Join(AssocN));
    Put(sb, "talk", Join(new double[] { Talk, Tokens, TokensAt, SpokeAt }));
    Put(sb, "grow", Join(new double[] { Hab, Rough, Drift, Lived, Stage }));
  }
  static void Maybe(Dictionary<string, string> d, string key, double[] into) { if (d.ContainsKey(key)) Fill(d[key], into); }
  // Chaves ausentes (vida.txt antigo) ficam no valor inicial.
  void LoadLearned(Dictionary<string, string> d) {
    Maybe(d, "w", Wt); Maybe(d, "now", Now); Maybe(d, "actnow", ActNow);
    Maybe(d, "here", Here); Maybe(d, "busy", Busy); Maybe(d, "seen", Seen);
    Maybe(d, "assoc", Assoc); Maybe(d, "assocn", AssocN);
    double[] s = { Slot, SlotTime, SlotHere, SlotBusy }; Maybe(d, "slot", s);
    Slot = (int)Clamp(s[0], -1, SLOTS - 1); SlotTime = s[1]; SlotHere = s[2]; SlotBusy = s[3];
    double[] t = { Talk, Tokens, TokensAt, SpokeAt }; Maybe(d, "talk", t); Talk = t[0]; Tokens = t[1]; TokensAt = t[2]; SpokeAt = t[3];
    double[] g = { Hab, Rough, Drift, Lived, Stage }; Maybe(d, "grow", g); Hab = g[0]; Rough = g[1]; Drift = g[2]; Lived = g[3]; Stage = (int)Clamp(g[4], 0, 3);
  }
}
