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

public sealed class SlimeChild {
  public SlimeGenome G;
  public double[] L, Q, Wt;
  public double Mood;
  public string Phrase = "";
  public int PhraseScore;
}

public sealed class SlimeBranch {
  public int Generation, Days;
  public string Winner, Phrase;
  public string Comparison;
  public SlimeGenome Genome;
  public string Traits {
    get {
      string[] names = { "abertura", "constância", "extroversão", "afabilidade", "inquietação" };
      int best = 0, next = 1;
      if (Genome.B[4] > Genome.B[3]) { best=1; next=0; }
      for (int i=2; i<names.Length; i++) {
        if (Genome.B[i+3] > Genome.B[best+3]) { next=best; best=i; }
        else if (Genome.B[i+3] > Genome.B[next+3]) next=i;
      }
      return names[best] + " · " + names[next];
    }
  }
}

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
  // gestos do dia a dia: ficam depois dos 24 lugares antigos e são salvos pelo nome, não pela posição
  public static readonly SlimeAct[] Gestures = {
    Gesture("pensar",   "ficar pensando",     V(0,0,0,.045,.112,0,0),   .05, 5),
    Gesture("ver",      "ficar olhando",      V(0,0,0,.022,.165,0,0),   .05, 5),
    Gesture("tocar",    "cutucar a tela",     V(0,0,0,.075,.135,0,0),   .15, 4),
    Gesture("ouvir",    "ficar escutando",    V(0,0,0,.022,.15,0,.038), .05, 5),
    Gesture("provar",   "provar o chão",      V(0,0,0,.075,.112,0,0),   .1,  4),
    Gesture("cochilar", "cochilar",           V(0,.15,0,0,0,0,0),     .0,  8),
    Gesture("respirar", "respirar fundo",     V(0,.038,0,0,0,0,.188),   .0,  5),
    Gesture("espiar",   "espiar",             V(0,0,0,.038,.188,0,0),   .1,  4),
    Gesture("farejar",  "farejar o chão",     V(0,0,0,.053,.165,0,0),   .1,  4),
    Gesture("sacudir",  "se sacudir",         V(0,0,0,.09,0,0,.038),   .3,  3),
    Gesture("derreter", "derreter de tédio",  V(0,.075,0,.15,0,0,0),   .0,  6),
    Gesture("sol",      "ficar tomando sol",  V(0,.075,0,0,0,0,.09),   .0,  7),
    // sair do lugar também é escolha; o corpo não baixa fome nem sono por decidir ir
    new SlimeAct("casa",     "ir para casa",    V(.20,.10,.20,0,0,0,0),  .1, D(0,0,0), 900, 5, false, 600),
    new SlimeAct("explorar", "explorar a tela", V(0,0,0,.07,.15,0,0),      .2, D(0,0,0), 600, 5, false, 240) };
  static SlimeAct Gesture(string name, string text, double[] g, double cost, double dur) {
    return new SlimeAct(name, text, g, cost, D(0,0,0), 300, dur, false, 45); }
  static double[] V(double a, double b, double c, double d, double e, double f, double g) { return new double[] { a, b, c, d, e, f, g }; }
  static double[] D(double p, double a, double d) { return new double[] { p, a, d }; }

  public SlimeGenome Genome; public byte[] FounderLook = new byte[SlimeGenome.VIS]; public SlimeChild Child;
  public readonly List<SlimeBranch> Branches = new List<SlimeBranch>();
  public double T, Mood, Resp = 1, S = 0.25, RestLeft, ActSum, PauseSum;
  public double[] X = new double[7], L = new double[16], F = new double[16];
  public const int FirstMovement = 12, ActionSlots = 24, Places = 38;
  readonly List<string> unknownActs = new List<string>();
  public readonly SlimeAct[] Choices = new SlimeAct[Places];
  public readonly string[] MovementData = new string[ActionSlots];
  public readonly long[] MovementSince = new long[ActionSlots];
  public double[] Q = new double[Places], Last = new double[Places], Count = new double[Places];
  public int Pos = 8, Target = 8, Seed, Gen, SceneLeft, Pets, Throws, LastAct = -1;
  public bool Sleeping, LastWasAct;
  public double LastActT = -1e9, LastSneeze = 0, LastPet = -1e9;
  public double LastReward, LastRewardAt = -1e9;
  public int LastRewardAct = -1;
  public Func<int, double> Hint;
  internal Action<int, double> OnAct = null;
  internal Action<double> OnReward = null, OnSpeech = null;
  public int PredictedSituation = -1;
  public int Explored, Guided;
  public int Hesitations;
  public readonly double[] Character = {50,50,50,50};
  private readonly double[] monthStart = {50,50,50,50};
  private readonly double[] jokes = new double[4];
  private int characterMonth;
  public int LastJoke = -1;
  private double jokeTime;
  private readonly double[] emotionUntil = new double[4], emotionNext = new double[4];
  private static readonly double[] Duration = {20,12,25,15}, Cooldown = {120,120,300,600};
  public int Emotion {
    get { for (int i=0;i<4;i++) if (emotionUntil[i]>T) return i+1; return 0; }
  }
  public void Feel(int kind) {
    int i=kind-1;
    if (i<0 || i>=4 || T<emotionNext[i]) return;
    emotionUntil[i]=T+Duration[i];
    emotionNext[i]=T+Cooldown[i];
  }
  public void CharacterDay(DateTime date) {
    int month=date.Year*12+date.Month;
    if (month<=characterMonth) return;
    characterMonth=month;
    Array.Copy(Character,monthStart,4);
  }
  private void DriftTrait(int index,double amount) {
    if (characterMonth==0) return;
    Character[index]=Clamp(Character[index]+amount,Math.Max(0,monthStart[index]-5),Math.Min(100,monthStart[index]+5));
  }
  public bool CanJoke(int id) { return id>=0 && id<jokes.Length && jokes[id]<2; }
  public void TellJoke(int id) {
    LastJoke=CanJoke(id) ? id : -1;
    jokeTime=T;
  }
  public void ReactJoke(bool failed) {
    if (LastJoke<0) return;
    if (T-jokeTime<=60) {
      if (failed) jokes[LastJoke]++;
      DriftTrait(3,failed ? -.5 : .15);
    }
    LastJoke=-1;
  }
  public double HesitatedAt = -1e9;
  private double lastRisk = double.NaN;
  double Prediction(int index) {
    if (Hint == null) return double.NaN;
    double value = Hint(index);
    return double.IsInfinity(value) ? double.NaN : value;
  }
  public string Day = "", Why = "", Personality = "curioso";
  Random rg;

  public SlimeMind(int seed) {
    Array.Copy(Acts, Choices, Acts.Length);
    Array.Copy(Gestures, 0, Choices, ActionSlots, Gestures.Length);
    Seed = seed; rg = new Random(seed); Genome = SlimeGenome.Founder(rg);
    Array.Copy(Genome.B, FounderLook, SlimeGenome.VIS);
    for (int i = 0; i < Last.Length; i++) Last[i] = -1e9;
    Mood = Temperament;
  }

  public int MovementSlot() {
    int worst = FirstMovement;
    for (int i = FirstMovement; i < ActionSlots; i++) {
      if (Choices[i] == null) return i;
      if (Q[i] < Q[worst]) worst = i;
    }
    return worst;
  }

  public void SetMovement(int slot, string encoded, double duration, long since) {
    if (slot < FirstMovement || slot >= ActionSlots || String.IsNullOrEmpty(encoded) || encoded.Length > 4096 ||
        !(duration >= .2 && duration <= 15) || since <= 0) throw new ArgumentException("Movimento inválido.");
    ResetMovement(slot);
    MovementData[slot] = encoded;
    MovementSince[slot] = since;
    Choices[slot] = new SlimeAct("movement", "fazer o movimento " + slot, V(0,0,0,.16,.25,0,0),
        .35, D(.2,.25,0), 180, duration, false, 60);
  }

  public void ResetMovement(int slot) {
    if (slot < FirstMovement || slot >= ActionSlots) throw new ArgumentOutOfRangeException("slot");
    if (observing==slot) CancelEffect();
    if (LastEffectAct==slot) ClearLastEffect();
    for (int context=0;context<EffectContexts;context++) effects[slot,context]=null;
    Choices[slot] = null;
    MovementData[slot] = null;
    MovementSince[slot] = 0;
    Q[slot] = Count[slot] = 0;
    Last[slot] = -1e9;
    Array.Clear(Wt,slot*K,K);
    if (Child != null) { Child.Q[slot] = 0; Array.Clear(Child.Wt,slot*K,K); }
    if (LastAct == slot) LastAct = -1;
    if (LastRewardAct == slot) { LastRewardAct = -1; LastRewardAt = -1e9; }
  }

  public bool PlayMovement(int slot) {
    if (slot < FirstMovement || slot >= ActionSlots || Choices[slot] == null || Focus || Sleeping || Concentrated) return false;
    Why = "você pediu";
    Begin(slot);
    return true;
  }

  static double Two(double u) { return Math.Pow(2, 2 * u - 1); }
  static double Clamp(double v, double a, double b) { return v < a ? a : (v > b ? b : v); }
  static double Fade(double dt, double tau) { return 1 - Math.Exp(-dt / tau); }
  public double Temperament { get { return BaseTemper + Drift; } }
  double BaseTemper { get { return 0.10 + 0.25 * (2 * Genome.U(5) - 1) + 0.20 * (2 * Genome.U(6) - 1) - 0.15 * (2 * Genome.U(7) - 1); } }
  double Circ(double hour) { return Math.Cos(2 * Math.PI * (hour - 15 - 2 * (2 * Genome.U(11) - 1)) / 24.0); }

  // dt em segundos; suporta qualquer tamanho (suspensao do computador).
  public void Step(double dt, double hour, bool away, bool asleep, double hunger) {
    Step(dt, hour, away, asleep, hunger, 1.0);
  }
  public void Step(double dt, double hour, bool away, bool asleep, double hunger, double sleepRate) {
    if (dt <= 0) return;
    if (dt>120 || asleep) CancelEffect();
    T += dt;
    X[HUN] = Clamp(hunger, 0, 1);
    X[FAT] *= Math.Exp(-dt / (90 / Two(Genome.U(15))));
    X[FEA] *= Math.Exp(-dt / 90);
    double up = 12600 / Math.Pow(2, 0.6 * (2 * Genome.U(10) - 1));
    if (asleep) { S *= Math.Exp(-dt * Clamp(sleepRate,.4,1.6) / 1500); X[BOR] *= Math.Exp(-dt / 600); }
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
    LastReward = r; LastRewardAt = T; LastRewardAct = LastAct;
    if (OnReward != null) OnReward(r);
  }
  public void Event(string kind, int cell) {
    if (kind=="interrupt" || kind=="throw" || kind=="flinch" || kind=="startle" || kind=="fruit")
      FinishEffect(true);
    if (kind=="pet" || kind=="fruit") { DriftTrait(0,.12); DriftTrait(1,.1); }
    if (kind=="throw" || kind=="dismiss") { DriftTrait(1,-.25); }
    if (kind=="throw" || kind=="flinch") { DriftTrait(0,-.2); DriftTrait(2,.1); }
    if (kind=="gentle") DriftTrait(2,-.1);
    cell = cell < 0 ? 0 : (cell > 15 ? 15 : cell);
    if (kind == "pet") {
      LastPet = T; Pets++; Reward(1); Resp += 0.5 * (1 - Resp); X[AFF] = Math.Max(0, X[AFF] - 0.2); X[FEA] *= 0.6; Mark(cell, 0.15);
      Outcome(OPET);
    } else if (kind == "gentle") { Reward(0.6); Mark(cell, 0.1); }
    else if (kind == "fruit") { Reward(0.8); Outcome(OFRUIT); }
    else if (kind == "throw") {
      Throws++; Reward(-1); Mark(cell, -0.3);
      // maus-tratos seguidos pesam mais
      Scare(0.35 * (1 + 0.5 * Math.Min(3, Rough))); Rough += 1;
      Outcome(OTHROW); Antecedent(ATHROW);
    }
    else if (kind == "flinch") { Reward(-0.5); Scare(0.10 * (1 + 0.5 * Math.Min(3, Rough))); Rough += 0.5; }
    else if (kind == "startle") { Scare(0.30 / (1 + 0.08 * Hab)); Hab += 1; }   // o quinquagésimo pesa menos
    else if (kind == "interrupt") { Reward(-0.4); }
    else if (kind == "poke") { Scare(0.08); }
    else if (kind == "split") Split();
    else if (kind == "join") Join();
  }
  public void Split() {
    if (Child != null) return;
    Child = new SlimeChild { G=Genome.Mutate(rg), L=(double[])L.Clone(), Q=(double[])Q.Clone(),
                            Wt=(double[])Wt.Clone(), Mood=Mood };
  }
  public void RecordPhrase(string text, int score) {
    if (Child == null || String.IsNullOrWhiteSpace(text) || text.Length > 150 || score <= Child.PhraseScore) return;
    Child.Phrase = text;
    Child.PhraseScore = score;
  }
  public void Join() { Join(false,0); }
  public void Join(bool childWon, int days) {
    Join(childWon,days,null);
  }
  public void Join(bool childWon, int days, string comparison) {
    if (Child == null) return;
    Genome = SlimeGenome.Cross(Genome, Child.G, 0.75, rg); Gen++;
    if (childWon) {
      L = Child.L; Q = Child.Q; Wt = Child.Wt; Mood = Child.Mood;
    }
    Branches.Add(new SlimeBranch {Generation=Gen, Days=days, Winner=childWon ? "Filho" : "Pai",
                                  Genome=Child.G, Phrase=Child.Phrase, Comparison=comparison});
    if (Branches.Count > 32) Branches.RemoveAt(0);
    Child = null;
  }
  // null = visual atual (fundador). Senao { base, luz, sombra, contorno } em 0xRRGGBB.
  public int[] Skin(bool child) {
    SlimeGenome g = child ? (Child == null ? null : Child.G) : Genome;
    if (g == null) return null;
    bool same = true; for (int i = 0; i < SlimeGenome.VIS; i++) if (g.B[i] != FounderLook[i]) same = false;
    if (same) return null;
    return Palette(g);
  }
  public static int[] Palette(SlimeGenome g) {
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

  private double uneasyUntil;
  public void UneasyMorning() { uneasyUntil = T + 300; }
  public bool Uneasy { get { return T < uneasyUntil; } }
  public double Arousal { get { return Clamp(0.3 + 0.35 * X[BOR] + 0.4 * X[FEA] - 0.3 * X[FAT] - (Sleeping ? 0.3 : 0) + (Uneasy ? .15 : 0), 0, 1); } }
  public double Energy { get { return Clamp(1 - Math.Max(X[FAT], 0.7 * S), 0, 1); } }
  public void NoticeNovelty(double uncertainty) {
    if (double.IsNaN(uncertainty) || Focus || Ctx == "meet" || !Present || Sleeping) return;
    X[CUR] = Clamp(X[CUR] + Clamp(uncertainty,0,0.1)*0.05,0,1);
  }

  // Médias locais por ato e situação. O resultado observado não modifica o corpo de novo.
  const int EffectContexts=3;
  public sealed class Effect {
    public int Completed, Interrupted;
    public double Seconds;
    public readonly double[] Relief=new double[7];
  }
  readonly Effect[,] effects=new Effect[Places,EffectContexts];
  int observing=-1, observedContext;
  readonly double[] initialNeeds=new double[7];
  public int LastEffectAct=-1, LastEffectContext;
  public bool LastEffectInterrupted;
  public readonly double[] BeforeEffect=new double[7], AfterEffect=new double[7];
  public bool ObservingEffect { get { return observing>=0; } }
  public int EffectContext {
    get { return !Present ? 2 : (Typing || Focus || Concentrated || Now[5]>0 || Now[6]>0 || Now[8]>0 ? 1 : 0); }
  }
  public Effect Observed(int slot,int context) { return effects[slot,context]; }
  void ClearLastEffect() {
    LastEffectAct=-1; LastEffectContext=0; LastEffectInterrupted=false;
    Array.Clear(BeforeEffect,0,7); Array.Clear(AfterEffect,0,7);
  }
  public void CancelEffect() { observing=-1; }
  public void FinishEffect(bool interrupted) {
    if (observing<0) return;
    int slot=observing, context=observedContext;
    CancelEffect();
    double elapsed=T-LastActT;
    if (elapsed<0 || elapsed>60) return;
    LastEffectAct=slot; LastEffectContext=context; LastEffectInterrupted=interrupted;
    Array.Copy(initialNeeds,BeforeEffect,7);
    Array.Copy(X,AfterEffect,7);
    Effect e=effects[slot,context];
    if (e==null) effects[slot,context]=e=new Effect();
    if (interrupted) { e.Interrupted++; return; }
    e.Completed++;
    double rate=1.0/Math.Min(12,e.Completed);
    e.Seconds+=(Math.Max(.2,elapsed)-e.Seconds)*rate;
    for(int k=0;k<7;k++) {
      double relief=Clamp(BeforeEffect[k]-AfterEffect[k],-1,1);
      e.Relief[k]+=(relief-e.Relief[k])*rate;
    }
  }

  // As três primeiras observações servem de referência. Só depois o corpo
  // ganha peso frente à estimativa inata, limitado a 80% mesmo com muita prática.
  public double EffectAdjustment(int slot) {
    Effect e=effects[slot,EffectContext];
    if (e==null || e.Completed+e.Interrupted<4) return 0;
    double penalty=.45*e.Interrupted/(e.Completed+e.Interrupted+4.0);
    if (e.Completed<4) return -penalty;
    double confidence=Math.Min(.8,(e.Completed-3.0)/(e.Completed+5.0));
    double gain=0;
    SlimeAct a=Choices[slot];
    for (int k=0;k<7;k++) {
      // A alimentação e o sono têm decisões próprias. Um lanche durante
      // uma dança não transforma a dança numa maneira de matar a fome.
      if (k==SLP || k==HUN) continue;
      double x=X[k], relief=Clamp(e.Relief[k],-.35,x);
      double remaining=Clamp(x-relief,0,1);
      double measured=W[k]*(x*x-remaining*remaining);
      double urgency=Clamp((x-.50)/.30,0,1);
      gain+=measured-Drive(a,k)+urgency*measured*8/Math.Max(1,e.Seconds);
    }
    return Clamp(confidence*gain,-.85,.85)-penalty;
  }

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
  private int[] Rank(bool guided, out double[] v, out double mean) {
    int n = Choices.Length, available = 0; v = new double[n]; mean = 0;
    double total = 0;
    for (int i = 0; i < n; i++) if (Choices[i] != null) available++;
    double[] values = new double[n];
    for (int i = 0; i < n; i++) {
      if (Choices[i] == null) continue;
      double forecast = guided && i < ActionSlots ? Prediction(i) : double.NaN;   // a rede só conhece os 24
      values[i] = double.IsNaN(forecast) ? Value(i) : Clamp(forecast, -1, 1);
      mean += values[i] / available;
      total += Count[i];
    }
    for (int i = 0; i < n; i++) {
      SlimeAct a = Choices[i];
      if (a == null || (i >= FirstMovement && i < ActionSlots && (Focus || Concentrated || !Present || Ctx == "meet" || Ctx == "video"))) {
        v[i] = -99;
        continue;
      }
      double u = Liking(a.Name);
      for (int k = 0; k < 7; k++) u += Drive(a, k);
      u+=EffectAdjustment(i);
      u += 0.60 * (values[i] - mean) * (0.5 + 0.5 * X[AFF]);
      u += 0.50 * Mood * (a.M[0] * MoodAxis[0] + a.M[1] * MoodAxis[1] + a.M[2] * MoodAxis[2]);
      u -= (0.30 * X[FAT] + 0.25 * X[HUN] + 0.40 * X[FEA] + (Uneasy ? .16 : 0)) * a.Cost;
      u -= (0.22-.002*(Character[2]-50)) * Math.Exp(-(T - Last[i]) / a.Tau);
      if (a.Name=="hop" || a.Name=="dance") u+=.002*(Character[0]-50);
      if (a.Name == "hop") u += 0.10 * L[Target];
      if (T - Last[i] < a.Min) u = -99;
      if (total > 6 && Count[i] / total > 0.26) u = -99;   // nenhum ato domina
      v[i] = u;
    }
    int[] ix = new int[n]; for (int i = 0; i < n; i++) ix[i] = i;
    double[] scores=v;
    Array.Sort(ix, delegate(int p, int q) { int r = scores[q].CompareTo(scores[p]); return r != 0 ? r : p.CompareTo(q); });
    return ix;
  }

  private int[] alternatives;
  private int planned=-1;
  private double plannedAt;
  public void ClearSequence() { alternatives=null; planned=-1; }

  private bool CanImagine() {
    return Present && !Sleeping && !Typing && !Concentrated && !Focus && Now[8]==0 &&
           Ctx!="meet" && Ctx!="video" && Pending<0 && !double.IsNaN(Prediction(0));
  }

  internal void PrepareSequence(Func<int[],int> compare) {
    ClearSequence();
    if (!CanImagine() || RestLeft>0.5 || LastWasAct || (SceneLeft<=0 && ActSum>0)) return;
    double[] scores;
    double mean;
    int[] order=Rank(true,out scores,out mean);
    int count=0;
    while (count<3 && order[count]<FirstMovement && scores[order[count]]>-50) count++;
    if (count<2) return;
    alternatives=new int[count];
    Array.Copy(order,alternatives,count);
    planned=compare(alternatives);
    plannedAt=T;
  }

  string Choose() {
    bool guided = !double.IsNaN(Prediction(0));
    Target=PickPlace();
    double[] v;
    double mean;
    int[] ix=Rank(guided,out v,out mean);
    if (guided) {
      Guided++;
      int choice = ix[0];
      if (Guided % 20 == 0 && v[ix[1]] > -50) {
        choice = ix[1];
        Explored++;
      } else if (planned>=0 && CanImagine() && T>=plannedAt && T-plannedAt<=2) {
        bool valid=true;
        for (int i=0; i<alternatives.Length; i++)
          if (ix[i]!=alternatives[i] || v[ix[i]]<=-50) valid=false;
        if (valid) {
          Why="comparei duas ações em sequência e estimei o melhor resultado";
          return Begin(planned);
        }
      }
      Why = choice == ix[0] ? "o instinto estimou o que costuma dar certo" : "experimentei outra opção permitida";
      return Begin(choice);
    }
    double temp = 0.08 * Two(Genome.U(14)), z = 0; double[] pr = new double[3];
    for (int k = 0; k < 3; k++) { pr[k] = v[ix[k]] < -50 ? 0 : Math.Exp((v[ix[k]] - v[ix[0]]) / temp); z += pr[k]; }
    double roll = rg.NextDouble() * z; int chosen = ix[0];
    for (int k = 0; k < 3; k++) { roll -= pr[k]; if (roll <= 0 && pr[k] > 0) { chosen = ix[k]; break; } }
    Explain(chosen, ix[0], mean);
    return Begin(chosen);
  }
  void Explain(int c, int best, double mean) {
    SlimeAct a = Choices[c]; double top = 0; string why = "variar um pouco";
    for (int k = 0; k < 7; k++) { double g = Drive(a, k); if (g > top) { top = g; why = Drives[k]; } }
    double ql = 0.60 * (Value(c) - mean) * (0.5 + 0.5 * X[AFF]);
    double md = 0.50 * Mood * (a.M[0] * MoodAxis[0] + a.M[1] * MoodAxis[1] + a.M[2] * MoodAxis[2]);
    if (ql > top) { top = ql; why = Value(c) - Q[c] > Math.Abs(Q[c]) ? "nesta situação costuma dar certo" : "das últimas vezes deu certo"; }
    if (md > top) { top = md; why = "o humor puxou para isso"; }
    if (a.Name == "hop" && 0.10 * L[Target] > top) why = "gosto daquele canto";
    if (EffectAdjustment(c)>top) why="nessa situação já senti alívio com isso";
    if (c != best) why += " (não era a primeira opção; teve acaso)";
    Why = why;
  }
  // No aplicativo o custo e a posição vêm da aterrissagem. Simulações sem corpo usam a estimativa.
  public bool PhysicalHops;
  string Begin(int c) {
    SlimeAct a = Choices[c];
    observing=c; observedContext=EffectContext;
    Array.Copy(X,initialNeeds,7);
    if (OnAct != null) OnAct(c, Value(c));
    Array.Copy(Now, ActNow, K);
    LastAct = c; LastActT = T; Last[c] = T; Count[c] += 1;
    if (!PhysicalHops || a.Name!="hop") {
      for (int k = 0; k < 7; k++) if (!(a.Bid && k == AFF) && k != SLP && k != HUN) X[k] = Math.Max(0, X[k] - a.G[k]);
      if (a.Bid) Resp = Math.Max(0.15, Resp * 0.75);
      X[FAT] = Math.Min(1, X[FAT] + (0.007 + 0.012 * a.Cost) * a.Dur);
      if (a.Name == "hop") Pos = Target;
    }
    ActSum += a.Dur;
    return a.Name;
  }

  double RestFraction(double usual) {
    double pressure=0, failures=0, attempts=0;
    for (int i=0;i<Places;i++) {
      Effect e=effects[i,EffectContext];
      if (e==null) continue;
      attempts+=e.Completed+e.Interrupted;
      failures+=e.Interrupted;
      if (e.Completed<4 || e.Interrupted>e.Completed/4) continue;
      for(int k=0;k<7;k++) {
        if (k==HUN || k==SLP || e.Relief[k]<=.04) continue;
        double urgency=Clamp((X[k]-.45)/.25,0,1);
        pressure=Math.Max(pressure,urgency*Math.Min(1,e.Relief[k]/.12));
      }
    }
    if (attempts<4 || Focus || Concentrated || Typing || Now[5]>0 || Now[8]>0) return usual;
    // Reserva mais tempo de pausa se os atos costumam ser interrompidos.
    double caution=Math.Min(.10,failures/(attempts+20)*6);
    return Clamp(usual+caution*(1-pressure)-.20*pressure,.60,.80);
  }

  // Devolve o nome do proximo ato ou "rest" (RestSeconds diz por quanto tempo).
  public double RestSeconds;
  public string Decide() {
    CancelEffect();
    try { return DecideOnce(); }
    finally { ClearSequence(); }
  }
  private string DecideOnce() {
    RestSeconds = 0;
    if (!double.IsNaN(Prediction(0)) && (Focus || Ctx == "meet" || Ctx == "video" || Now[8] > 0)) {
      RestSeconds = 6;
      return "rest";
    }
    if (Pending >= 0) {
      int c = Pending; Pending = -1;
      if (T - PendingAt < 120) { RestLeft = 0; Why = PendingWhy; LastWasAct = true; return Begin(c); }
    }
    if (RestLeft > 0.5) return Rest();
    if (SceneLeft <= 0 && ActSum > 0) {
      double r = 0.66 + 0.10 * rg.NextDouble() + (Personality == "sonolento" ? 0.03 : 0);
      if (Concentrated) r = Math.Min(0.86, r + 0.10);
      if (!double.IsNaN(Prediction(0))) r = Math.Min(0.80, r);
      r=RestFraction(r);
      RestLeft = Math.Max(4, ActSum * r / (1 - r) - PauseSum); ActSum = 0; PauseSum = 0; LastWasAct = false;
      return Rest();
    }
    if (SceneLeft <= 0) SceneLeft = 1 + rg.Next(2) + (X[BOR] > 0.6 ? 1 : 0);
    if (LastWasAct) { LastWasAct = false; RestSeconds = 1 + 2 * rg.NextDouble(); PauseSum += RestSeconds; return "rest"; }
    SceneLeft--; LastWasAct = true;
    if (T - LastSneeze > 1800 && rg.NextDouble() < 0.02) { LastSneeze = T; ActSum += 1.6; LastAct = -1; Why = "poeira"; return "sneeze"; }
    return Choose();
  }
  // Os gestos são o que ele faz numa pausa: disputam só entre si, pelo que sente e aprendeu.
  const int PauseGestures = 12;
  string PauseGesture() {
    if (Focus || Concentrated || Typing || Ctx == "meet" || Ctx == "video" || Now[8] > 0) return null;
    double[] w = new double[PauseGestures]; double total = 0;
    for (int j = 0; j < PauseGestures; j++) {
      int i = ActionSlots + j; SlimeAct a = Choices[i];
      if (a == null || T - Last[i] < a.Min) continue;
      double u = Liking(a.Name) + 0.6 * Value(i) - 0.22 * Math.Exp(-(T - Last[i]) / a.Tau);
      for (int k = 0; k < 7; k++) u += Drive(a, k);
      w[j] = Math.Exp(u / 0.15); total += w[j];
    }
    if (total <= 0) return null;
    double at = rg.NextDouble() * total; int pick = 0;
    while (pick < PauseGestures - 1 && (at -= w[pick]) >= 0) pick++;
    while (w[pick] == 0) pick--;
    double acted = ActSum;
    string name = Begin(ActionSlots + pick);
    double dur = Choices[ActionSlots + pick].Dur;
    ActSum = acted; PauseSum += dur; RestLeft = Math.Max(0, RestLeft - dur);   // conta como pausa
    return name;
  }
  string Rest() {
    if (RestLeft > 6 && rg.NextDouble() < 0.2) { string gesture = PauseGesture(); if (gesture != null) return gesture; }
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
    Put(sb, "x", Join(X)); Put(sb, "q", Join(Head(Q,1))); Put(sb, "last", Join(Head(Last,1))); Put(sb, "count", Join(Head(Count,1)));
    Put(sb, "l", Join(L)); Put(sb, "f", Join(F)); Put(sb, "pos", Pos.ToString(CultureInfo.InvariantCulture));
    Put(sb, "pets", Pets.ToString(CultureInfo.InvariantCulture)); Put(sb, "throws", Throws.ToString(CultureInfo.InvariantCulture));
    Put(sb, "day", Day);
    if (Child != null) {
      Put(sb,"child",Hex(Child.G.B));
      Put(sb,"childq",Join(Head(Child.Q,1))); Put(sb,"childw",Join(Head(Child.Wt,K))); Put(sb,"childl",Join(Child.L));
      Put(sb,"childmood",N(Child.Mood));
      Put(sb,"childphrase",Convert.ToBase64String(Encoding.UTF8.GetBytes(Child.Phrase)));
      Put(sb,"childscore",Child.PhraseScore.ToString(CultureInfo.InvariantCulture));
    }
    for (int i=0; i<Branches.Count; i++) {
      var branch = Branches[i];
      Put(sb,"branch"+i,branch.Generation+","+branch.Days+","+branch.Winner+","+Hex(branch.Genome.B)+","+
          Convert.ToBase64String(Encoding.UTF8.GetBytes(branch.Phrase))+","+
          Convert.ToBase64String(Encoding.UTF8.GetBytes(branch.Comparison ?? "")));
    }
    for (int i = FirstMovement; i < ActionSlots; i++) if (MovementData[i] != null)
      Put(sb, "movement"+i, MovementSince[i].ToString(CultureInfo.InvariantCulture)+","+N(Choices[i].Dur)+","+MovementData[i]);
    SaveLearned(sb);
    for (int i=ActionSlots;i<ActionSlots+Gestures.Length;i++) {
      var v=new List<double> { Q[i], Last[i], Count[i] };
      for (int k=0;k<K;k++) v.Add(Wt[i*K+k]);
      if (Child!=null) { v.Add(Child.Q[i]); for (int k=0;k<K;k++) v.Add(Child.Wt[i*K+k]); }
      Put(sb,"act."+Choices[i].Name,Join(v.ToArray()));
      for (int j=0;j<EffectContexts;j++) {
        Effect e=effects[i,j];
        if (e!=null) Put(sb,"act-effect."+Choices[i].Name+"."+j,e.Completed+","+e.Interrupted+","+N(e.Seconds)+","+Join(e.Relief));
      }
    }
    foreach (string line in unknownActs) sb.Append(line).Append("\r\n");
    if (LastEffectAct>=0 && LastEffectAct<ActionSlots)
      Put(sb,"lastEffect",LastEffectAct+","+LastEffectContext+","+(LastEffectInterrupted ? "1" : "0")+","+Join(BeforeEffect)+","+Join(AfterEffect));
    for (int i=0;i<ActionSlots;i++) for (int j=0;j<EffectContexts;j++) {
      Effect e=effects[i,j];
      if (e!=null) Put(sb,"effect"+i+"."+j,e.Completed+","+e.Interrupted+","+N(e.Seconds)+","+Join(e.Relief));
    }
    return sb.ToString();
  }
  static double[] Head(double[] all, int per) { var head=new double[ActionSlots*per]; Array.Copy(all,head,head.Length); return head; }
  static void Put(StringBuilder sb, string k, string v) { sb.Append(k).Append('=').Append(v).Append("\r\n"); }
  static double Num(string s) {
    double v = double.Parse(s, NumberStyles.Float, CultureInfo.InvariantCulture);
    if (double.IsNaN(v) || double.IsInfinity(v)) throw new FormatException();
    return v;
  }
  static void Fill(string s, double[] into) {
    string[] p = s.Split(',');
    if (p.Length != into.Length && !(into.Length == Places*K && p.Length == 360) && !(into.Length == Places && (p.Length == Acts.Length || p.Length == ActionSlots)) &&
        !(into.Length == Places*K && (p.Length == Acts.Length*K || p.Length == ActionSlots*K))) throw new FormatException();
    for (int i = 0; i < p.Length; i++) into[i] = Num(p[i]);
  }
  static void Unhex(string s, byte[] into) {
    if (s.Length != 2 * into.Length) throw new FormatException();
    for (int i = 0; i < into.Length; i++) into[i] = Convert.ToByte(s.Substring(2 * i, 2), 16);
  }
  void LoadGesture(string key, string value) {
    string[] part=key.Split('.');
    int i=Array.FindIndex(Choices,ActionSlots,a => a!=null && a.Name==part[1]);
    if (i<0) { unknownActs.Add(key+"="+value); return; }
    var v=Array.ConvertAll(value.Split(','),Num);
    if (part[0]=="act-effect") {
      int j=part.Length==3 ? int.Parse(part[2],CultureInfo.InvariantCulture) : -1;
      if (j<0 || j>=EffectContexts || v.Length!=10) return;
      var e=new Effect { Completed=(int)Clamp(v[0],0,100000000), Interrupted=(int)Clamp(v[1],0,100000000), Seconds=Clamp(v[2],0,60) };
      for (int k=0;k<7;k++) e.Relief[k]=Clamp(v[k+3],-1,1);
      effects[i,j]=e; return;
    }
    if (v.Length!=3+K && v.Length!=4+2*K) throw new FormatException();
    Q[i]=v[0]; Last[i]=v[1]; Count[i]=v[2];
    Array.Copy(v,3,Wt,i*K,K);
    if (Child!=null && v.Length==4+2*K) { Child.Q[i]=v[3+K]; Array.Copy(v,4+K,Child.Wt,i*K,K); }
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
      for (int i = FirstMovement; i < ActionSlots; i++) {
        string entry;
        if (!d.TryGetValue("movement"+i,out entry)) continue;
        string[] p = entry.Split(',');
        if (p.Length != 3) continue;
        try { m.SetMovement(i,p[2],Num(p[1]),long.Parse(p[0],CultureInfo.InvariantCulture)); }
        catch (ArgumentException) { continue; }
        catch (FormatException) { continue; }
        catch (OverflowException) { continue; }
      }
      Fill(d["x"], m.X); Fill(d["q"], m.Q); Fill(d["last"], m.Last); Fill(d["count"], m.Count); Fill(d["l"], m.L); Fill(d["f"], m.F);
      m.Pos = Math.Max(0, Math.Min(15, int.Parse(d["pos"], CultureInfo.InvariantCulture)));
      m.Pets = int.Parse(d["pets"], CultureInfo.InvariantCulture); m.Throws = int.Parse(d["throws"], CultureInfo.InvariantCulture);
      m.Day = d["day"]; m.LastSneeze = m.T; m.LastPet = -1e9;
      m.LoadLearned(d);
      if (d.ContainsKey("lastEffect")) {
        double[] record=new double[17];
        Fill(d["lastEffect"],record);
        int slot=(int)record[0], context=(int)record[1];
        if (slot>=0 && slot<ActionSlots && m.Choices[slot]!=null && context>=0 && context<EffectContexts) {
          m.LastEffectAct=slot; m.LastEffectContext=context; m.LastEffectInterrupted=record[2]==1;
          for (int k=0;k<7;k++) {
            m.BeforeEffect[k]=Clamp(record[3+k],0,1);
            m.AfterEffect[k]=Clamp(record[10+k],0,1);
          }
        }
      }
      for (int i=0;i<ActionSlots;i++) for (int j=0;j<EffectContexts;j++) {
        string entry;
        if (m.Choices[i]==null || !d.TryGetValue("effect"+i+"."+j,out entry)) continue;
        double[] data=new double[10];
        Fill(entry,data);
        Effect e=new Effect();
        e.Completed=(int)Clamp(data[0],0,100000000);
        e.Interrupted=(int)Clamp(data[1],0,100000000);
        e.Seconds=Clamp(data[2],0,60);
        for (int k=0;k<7;k++) e.Relief[k]=Clamp(data[k+3],-1,1);
        m.effects[i,j]=e;
      }
      if (d.ContainsKey("child")) {
        m.Split();
        Unhex(d["child"],m.Child.G.B);
        Fill(d["childq"],m.Child.Q); Fill(d["childw"],m.Child.Wt); Fill(d["childl"],m.Child.L);
        m.Child.Mood=Num(d["childmood"]);
        m.Child.Phrase=Encoding.UTF8.GetString(Convert.FromBase64String(d["childphrase"]));
        m.Child.PhraseScore=int.Parse(d["childscore"],CultureInfo.InvariantCulture);
      }
      // depois do filho: a linha do gesto também guarda o que o filho aprendeu
      foreach (var pair in d) if (pair.Key.StartsWith("act.",StringComparison.Ordinal) || pair.Key.StartsWith("act-effect.",StringComparison.Ordinal)) m.LoadGesture(pair.Key,pair.Value);
      for (int i=0; i<32 && d.ContainsKey("branch"+i); i++) {
        string[] p=d["branch"+i].Split(',');
        if ((p.Length!=5 && p.Length!=6) || (p[2]!="Pai" && p[2]!="Filho")) throw new FormatException();
        var branch = new SlimeBranch { Generation=int.Parse(p[0]),Days=int.Parse(p[1]),Winner=p[2],Genome=new SlimeGenome(),
                                       Phrase=Encoding.UTF8.GetString(Convert.FromBase64String(p[4])) };
        Unhex(p[3],branch.Genome.B);
        if (p.Length==6) branch.Comparison=Encoding.UTF8.GetString(Convert.FromBase64String(p[5]));
        m.Branches.Add(branch);
      }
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

  public double[] Wt = new double[Places * K];                 // um peso por ato e característica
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
    if (Waiting >= 0 && (T - Waiting > 60 || asleep)) EndSpeech();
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
      for (int i = 0; i < Choices.Length; i++) {
        if (Choices[i] == null) continue;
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
    if (present && !Present) { Antecedent(2); Feel(3); }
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
    PredictedSituation = -1;
    double best = -1;
    for (int i = 0; Hint != null && i < 12; i++) {
      double p = Prediction(25+i);
      if (p > best) { best = p; PredictedSituation = i; }
    }
    double change = Prediction(away ? 38 : 37);
    if (!double.IsNaN(change)) expecting = away ? change >= 0.5 : change < 0.5;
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
    gap *= 1-(Character[1]-50)*.005;
    if (Concentrated || Tokens < 1 || T - SpokeAt < gap) return false;
    double risk = Prediction(24);
    if (!double.IsNaN(risk) && risk > .5 && lastRisk <= .5 && Hesitations < 3 &&
        !Focus && Ctx != "meet" && Ctx != "video" && Now[8] == 0) {
      HesitatedAt = T;
      Hesitations++;
    }
    lastRisk = risk;
    if (!double.IsNaN(risk) && (Focus || Ctx == "meet" || Ctx == "video" || Now[8] > 0 || risk > 0.5)) return false;
    if (PredictedSituation == 2 || PredictedSituation == 3) return false;
    return true;
  }

  public string SpeechId { get; private set; }
  public void EndSpeech() {
    SpeechId=null; Waiting=-1; LastJoke=-1;
  }
  public void DeliveredSpeech(string id, bool spontaneous, int joke) {
    EndSpeech();
    if (!spontaneous || String.IsNullOrEmpty(id)) return;
    if (OnSpeech != null) OnSpeech(1-Talk);
    Tokens=Math.Max(0,Tokens-1); SpokeAt=T; Waiting=T; SpeechId=id;
    TellJoke(joke);
  }
  public bool ReactToSpeech(string id, string kind) {
    if (Waiting<0 || T-Waiting>60 || String.IsNullOrEmpty(id) || SpeechId!=id) return false;
    bool negative=kind=="dismiss" || kind=="throw";
    if (!negative && kind!="pet" && kind!="gentle" && kind!="poke") return false;
    double rate=kind=="poke" ? .1 : .3;
    Talk+=rate*((negative ? 0 : 1)-Talk);
    ReactJoke(negative);
    EndSpeech();
    return true;
  }

  public void Unlearn() {
    CancelEffect(); ClearLastEffect();
    Array.Clear(effects,0,effects.Length);
    Array.Clear(Q, 0, Q.Length); Array.Clear(Wt, 0, Wt.Length); Array.Clear(L, 0, L.Length);
    if (Child != null) {
      Array.Clear(Child.Q,0,Child.Q.Length);
      Array.Clear(Child.Wt,0,Child.Wt.Length);
      Array.Clear(Child.L,0,Child.L.Length);
    }
    Array.Clear(Here, 0, SLOTS); Array.Clear(Busy, 0, SLOTS); Array.Clear(Seen, 0, SLOTS);
    Array.Clear(Assoc, 0, Assoc.Length); Array.Clear(AssocN, 0, NA);
    for (int a = 0; a < NA; a++) { Open[a] = -1; Hits[a] = 0; }
    EndSpeech();
    Talk = 0.5; Hab = 0; Rough = 0; Pending = -1; SlotTime = SlotHere = SlotBusy = 0; Concentrated = Expecting = false;
  }

  void SaveLearned(StringBuilder sb) {
    Put(sb, "w", Join(Head(Wt,K)));   // os gestos vão nas linhas act. Put(sb, "now", Join(Now)); Put(sb, "actnow", Join(ActNow));
    Put(sb, "here", Join(Here)); Put(sb, "busy", Join(Busy)); Put(sb, "seen", Join(Seen));
    Put(sb, "slot", Join(new double[] { Slot, SlotTime, SlotHere, SlotBusy }));
    Put(sb, "assoc", Join(Assoc)); Put(sb, "assocn", Join(AssocN));
    Put(sb, "talk", Join(new double[] { Talk, Tokens, TokensAt, SpokeAt }));
    Put(sb, "grow", Join(new double[] { Hab, Rough, Drift, Lived, Stage }));
    Put(sb, "hesitations", Hesitations.ToString(CultureInfo.InvariantCulture));
    Put(sb,"character",Join(Character)); Put(sb,"monthstart",Join(monthStart));
    Put(sb,"month",characterMonth.ToString(CultureInfo.InvariantCulture));
    Put(sb,"jokes",Join(jokes));
  }
  static void Maybe(Dictionary<string, string> d, string key, double[] into) { if (d.ContainsKey(key)) Fill(d[key], into); }
  // Chaves ausentes (vida.txt antigo) ficam no valor inicial.
  void LoadLearned(Dictionary<string, string> d) {
    if (d.ContainsKey("hesitations")) Hesitations = (int)Clamp(Num(d["hesitations"]),0,3);
    Maybe(d,"character",Character); Maybe(d,"monthstart",monthStart); Maybe(d,"jokes",jokes);
    if (d.ContainsKey("month")) characterMonth=int.Parse(d["month"],CultureInfo.InvariantCulture);
    for (int i=0;i<4;i++) {
      monthStart[i]=Clamp(monthStart[i],0,100);
      Character[i]=Clamp(Character[i],Math.Max(0,monthStart[i]-5),Math.Min(100,monthStart[i]+5));
      jokes[i]=Clamp(jokes[i],0,2);
    }
    Maybe(d, "w", Wt); Maybe(d, "now", Now); Maybe(d, "actnow", ActNow);
    Maybe(d, "here", Here); Maybe(d, "busy", Busy); Maybe(d, "seen", Seen);
    Maybe(d, "assoc", Assoc); Maybe(d, "assocn", AssocN);
    double[] s = { Slot, SlotTime, SlotHere, SlotBusy }; Maybe(d, "slot", s);
    Slot = (int)Clamp(s[0], -1, SLOTS - 1); SlotTime = s[1]; SlotHere = s[2]; SlotBusy = s[3];
    double[] t = { Talk, Tokens, TokensAt, SpokeAt }; Maybe(d, "talk", t); Talk = t[0]; Tokens = t[1]; TokensAt = t[2]; SpokeAt = t[3];
    double[] g = { Hab, Rough, Drift, Lived, Stage }; Maybe(d, "grow", g); Hab = g[0]; Rough = g[1]; Drift = g[2]; Lived = g[3]; Stage = (int)Clamp(g[4], 0, 3);
  }
}
