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
    double seconds=Sample();
    return double.IsNaN(seconds) ? 0 : seconds;
  }
  public static double Sample() {
    LII i = new LII(); i.cb = 8;
    if (!GetLastInputInfo(ref i)) return double.NaN;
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
  public double Hunger, Fatigue;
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
  // até três palavras sobre o jeito dele: os dois extremos do temperamento e, se houver, o que a vida puxou
  public string[] Traits() {
    string[,] words = { {"curioso","cauteloso"}, {"constante","imprevisível"}, {"expansivo","reservado"}, {"afetuoso","ranzinza"}, {"inquieto","sossegado"} };
    int a = 0, b = -1;
    for (int i = 1; i < 5; i++) {
      double d = Math.Abs(Genome.U(i+3) - 0.5);
      if (d > Math.Abs(Genome.U(a+3) - 0.5)) { b = a; a = i; }
      else if (b < 0 || d > Math.Abs(Genome.U(b+3) - 0.5)) b = i;
    }
    var list = new List<string> { words[a, Genome.U(a+3) >= 0.5 ? 0 : 1], words[b, Genome.U(b+3) >= 0.5 ? 0 : 1] };
    int c = Math.Abs(Character[0] - 50) >= Math.Abs(Character[1] - 50) ? 0 : 1;
    if (Math.Abs(Character[c] - 50) >= 2) list.Add(c == 0 ? (Character[c] > 50 ? "brincalhão" : "sério") : (Character[c] > 50 ? "falante" : "calado"));
    return list.ToArray();
  }
  // O que um gesto escolhido por ele fora da mente faz com o corpo; ele só percebe o resultado.
  public void Practice(string name) {
    foreach (SlimeAct[] set in new[] { Acts, Gestures }) foreach (SlimeAct a in set) {
      if (a.Name != name) continue;
      for (int k = 0; k < 7; k++) if (k != SLP && k != HUN) X[k] = Math.Max(0, X[k] - a.G[k]);
      X[FAT] = Math.Min(1, X[FAT] + (0.007 + 0.012 * a.Cost) * a.Dur);
      break;
    }
    // vira a decisão da vez: o que vier depois é sobre isto, não sobre o ato anterior
    for (int c = 0; c < Choices.Length; c++) {
      if (Choices[c] == null || Choices[c].Name != name) continue;
      CancelEffect();
      SelectDecision(c);
      if (CurrentDecision.Status=="selected") DispatchDecision(CurrentDecision.Id,true);
      Array.Copy(Now, ActNow, K);
      LastAct = c; LastActT = T;
      return;
    }
  }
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

  // A entrada pertence à observação que gerou a previsão, anterior a Begin.
  public sealed class Decision {
    public long Id, Revision;
    public int Act, InputIndex = -1;
    public DateTime InputUtc, SelectedUtc;
    public double At, Forecast = double.NaN, Baseline;
    public double[] Input;
    public Guid Session;
    internal Decision Copy() { return (Decision)MemberwiseClone(); }
    internal Action<Decision> LinkToInput = null;
    public bool Started, Credited;
    public string Status = "selected";
    public double Result = double.NaN, Seconds;
    public DateTime EndUtc;
    public bool Eligible { get { return Started && (Status=="running" || Status=="completed" || Status=="interrupted"); } }
  }
  public Decision CurrentDecision { get; private set; }
  private long sequence;
  readonly Guid session=Guid.NewGuid();
  private readonly Queue<Decision> events = new Queue<Decision>();
  public bool TrackDecisions;
  public bool RequireDispatch;
  public Decision[] DrainDecisions() {
    var result=events.ToArray();
    events.Clear();
    return result;
  }
  private void RecordDecision(Decision d) {
    if (!TrackDecisions) return;
    if (events.Count==128) events.Dequeue();
    var copy=d.Copy();
    copy.LinkToInput=null;
    copy.Input=null;
    events.Enqueue(copy);
    if (d.LinkToInput!=null) d.LinkToInput(copy);
  }
  public bool DispatchDecision(long id,bool started) {
    var d=CurrentDecision;
    if (d==null || id!=d.Id || d.Status!="selected") return false;
    if (!started) observing=-1;
    d.Started=started;
    d.Status=started ? "running" : "blocked";
    if (!started) d.EndUtc=DateTime.UtcNow;
    RecordDecision(d);
    return true;
  }

  private void CloseDecision(string status) {
    var d=CurrentDecision;
    if (d==null || (d.Status!="running" && d.Status!="selected")) return;
    if (d.Status=="selected") status="blocked";
    d.Status=status;
    d.EndUtc=DateTime.UtcNow;
    d.Seconds=Math.Max(0,T-d.At);
    RecordDecision(d);
  }

  public void CutExperience() {
    CancelEffect();
    CurrentDecision=null;
    ForgetInput();
  }
  internal void ForgetInput() {
    sample=null;
    LabelInput=null;
    sampleIndex=-1;
  }
  private DateTime sampleUtc;
  private int sampleIndex = -1;
  private double[] sample;
  internal Action<Decision> LabelInput = null;
  public void RememberInput(DateTime utc, int index, double[] state) {
    sampleUtc = utc;
    sampleIndex = index;
    sample = (double[])state.Clone();
    LabelInput=null;
  }

  private void SelectDecision(int slot) {
    CloseDecision("unknown");
    var d = new Decision { Session=session, Id=++sequence, Act=slot, At=T, SelectedUtc=DateTime.UtcNow,
      Revision=slot<ActionSlots ? MovementSince[slot] : 0, Baseline=Value(slot) };
    if (sample!=null && sampleIndex>=0 && sampleUtc.Date==d.SelectedUtc.Date &&
        d.SelectedUtc>=sampleUtc && (d.SelectedUtc-sampleUtc).TotalSeconds<=60) {
      d.InputIndex=sampleIndex;
      d.InputUtc=sampleUtc;
      d.Input=sample;
      d.LinkToInput=LabelInput;
    }
    CurrentDecision=d;
    if (OnAct!=null) OnAct(slot,d.Baseline);
    if (!RequireDispatch) DispatchDecision(d.Id,true);
  }
  internal Action<string,bool,bool> DecisionObserved = null;
  internal Action<int,int,double> EffectObserved=null;
  private bool evaluatedForecast, changedChoice, forcedPause;
  internal Action<double> OnReward = null, OnSpeech = null;
  public int PredictedSituation = -1;
  public int Explored, Guided;
  public int Hesitations;
  public readonly double[] Character = {50,50,50,50};
  private readonly double[] monthStart = {50,50,50,50};
  public bool UseIdentity=true;
  public enum Domain { Motion, Social, Recovery, Exploration }
  readonly double[] trials=new double[4], successes=new double[4];
  bool requestedMovement;
  public double Confidence(Domain domain) {
    int i=(int)domain;
    return (successes[i]+2)/(trials[i]+4);
  }
  static Domain DomainOf(SlimeAct action) {
    if (action.Bid) return Domain.Social;
    if (action.Name=="casa" || action.G[FAT]>0) return Domain.Recovery;
    if (action.G[CUR]>0 || action.Name=="explorar") return Domain.Exploration;
    return Domain.Motion;
  }
  void ObserveAttempt(int slot,bool success) {
    if (requestedMovement || Choices[slot]==null) return;
    int i=(int)DomainOf(Choices[slot]);
    if (trials[i]>=32) { trials[i]*=.75; successes[i]*=.75; }
    trials[i]++;
    if (success) successes[i]++;
  }
  public double DomainAdjustment(int slot) {
    if (!UseIdentity || Choices[slot]==null) return 0;
    Domain domain=DomainOf(Choices[slot]);
    if (trials[(int)domain]<4) return 0;
    return .04*(Confidence(domain)-.5);
  }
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
    if (characterMonth>0) {
      double retained=Math.Pow(.8,month-characterMonth);
      for (int i=0;i<trials.Length;i++) { trials[i]*=retained; successes[i]*=retained; }
    }
    characterMonth=month;
    Array.Copy(Character,monthStart,4);
  }
  private void DriftTrait(int index,double amount) {
    if (characterMonth==0) return;
    if (UseIdentity && trials[index]>=4) amount*=.5+Confidence((Domain)index);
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

  public SlimeMind(int seed) : this(seed, null) {}

  internal SlimeMind(int seed, int? policySeed) {
    Array.Copy(Acts, Choices, Acts.Length);
    Array.Copy(Gestures, 0, Choices, ActionSlots, Gestures.Length);
    Seed = seed; rg = new Random(seed); Genome = SlimeGenome.Founder(rg);
    if (policySeed.HasValue) rg = new Random(policySeed.Value);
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
    habits.RemoveAll(h=>h.Uses(slot));
    if (prior==slot || earlier==slot) BreakHabit();
    if (CurrentDecision!=null && CurrentDecision.Act==slot) CutExperience();
    else if (observing==slot) CancelEffect();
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
    requestedMovement=true;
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
    if (dt>60 || asleep) CutExperience();
    T += dt;
    X[HUN] = Clamp(hunger, 0, 1);
    X[SLP]=S;
    if (asleep) {
      Recover(X,dt);
      S *= Math.Exp(-dt * Clamp(sleepRate,.4,1.6) / 1500);
      X[BOR] *= Math.Exp(-dt / 600);
      X[SLP]=S;
      CensorReturn();
    } else {
      AdvanceAwake(X,dt,away);
      S=X[SLP];
      AdvanceRest(dt,away);
    }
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

  void Recover(double[] state,double dt) {
    state[FAT]*=Math.Exp(-dt/(90/Two(Genome.U(15))));
    state[FEA]*=Math.Exp(-dt/90);
  }
  void AdvanceAwake(double[] state,double dt,bool away) {
    Recover(state,dt);
    double slow=away ? 2.5 : 1;
    double up=12600/Math.Pow(2,0.6*(2*Genome.U(10)-1));
    state[SLP]+=(1-state[SLP])*Fade(dt,up);
    state[BOR]+=(1-state[BOR])*Fade(dt,slow*50/Two(Genome.U(8)));
    state[CUR]+=(1-state[CUR])*Fade(dt,slow*200/Two(Genome.U(9)));
    state[AFF]+=(1-state[AFF])*Fade(dt,10800);
  }

  public void MoodDelta(double d) { Mood = Clamp(Mood + d / 50.0, -1, 1); }

  void Mark(int c, double d) {
    for (int k = c - 1; k <= c + 1; k++) if (k >= 0 && k < 16) L[k] = Clamp(L[k] + (k == c ? d : 0.4 * d) * (1 - Math.Abs(L[k])), -1, 1);
  }
  public sealed class Return {
    public long DecisionId;
    public double Seconds, Expected, Observed, Relief, Effort, Information;
    public double Social=double.NaN, Sustained=double.NaN;
    public bool Censored;
    public double Net { get { return Expected-Observed; } }
  }
  public Return LastReturn { get; private set; }
  public Return LastMeal { get; private set; }
  public Return LastTrip { get; private set; }
  public bool UseConsequences=true;
  // A dor vem de fora (slime-pain): quanto sente agora e quais atos já o machucaram.
  public double Pain, PainSharp, PainDull, PainTau=90;
  public Dictionary<string,double> Aversion;
  public int Overcome;
  public void Hurt(double p) { X[FEA]=Math.Min(1,X[FEA]+.4*p); MoodDelta(-6*p); Pain=Math.Max(Pain,p); PainSharp=Math.Max(PainSharp,p); PainDull=Math.Max(PainDull,.35*p); }
  public void Echo(double fear) { X[FEA]=Math.Min(1,X[FEA]+Math.Max(0,fear)); }
  public void Company() { X[AFF]=Math.Max(0,X[AFF]-.05); }
  double painStart, sharpStart, dullStart;
  // Entender também é bom: rende enquanto o erro ao prever um ato está caindo.
  readonly Dictionary<int,double[]> grasp=new Dictionary<int,double[]>();
  public void Understand(int slot,int context,double error) {
    double[] g;
    if (!grasp.TryGetValue(slot*16+context,out g)) grasp[slot*16+context]=g=new double[] { error, error };
    g[0]+=.4*(error-g[0]); g[1]+=.1*(error-g[1]);
  }
  public double Progress(int slot,int context) {
    double[] g;
    return grasp.TryGetValue(slot*16+context,out g) ? Math.Max(0,Math.Min(.3,g[1]-g[0])) : 0;
  }
  private double[] resting;
  private Return pendingReturn;
  private double returnStart;
  private bool mealReturn;

  void CensorReturn() {
    if (pendingReturn!=null) pendingReturn.Censored=true;
    pendingReturn=null;
    resting=null;
  }
  void StartReturn(bool meal) {
    CensorReturn();
    resting=(double[])X.Clone();
    painStart=Pain; sharpStart=PainSharp; dullStart=PainDull;
    mealReturn=meal;
    returnStart=T;
  }
  void AdvanceRest(double dt,bool away) {
    if (resting==null) return;
    if (T-returnStart>60) { CensorReturn(); return; }
    resting[HUN]=mealReturn ? Math.Min(1,resting[HUN]+dt/18000) : X[HUN];
    AdvanceAwake(resting,dt,away);
    if (pendingReturn!=null && T-returnStart>=60) {
      pendingReturn.Sustained=Difference(resting,X);
      pendingReturn=null;
      resting=null;
    }
  }
  static double Difference(double[] expected,double[] actual) {
    double value=0;
    for (int k=0;k<7;k++) value+=W[k]*(expected[k]*expected[k]-actual[k]*actual[k]);
    return value;
  }
  Return MeasureReturn() {
    if (resting==null) return null;
    var result=new Return { Seconds=T-returnStart,
      DecisionId=mealReturn || CurrentDecision==null ? 0 : CurrentDecision.Id };
    for (int k=0;k<7;k++) {
      double expected=W[k]*resting[k]*resting[k], actual=W[k]*X[k]*X[k];
      result.Expected+=expected;
      result.Observed+=actual;
      result.Relief+=Math.Max(0,expected-actual);
      result.Effort+=Math.Max(0,actual-expected);
    }
    // A dor entra na conta. Aliviar rende no máximo metade do que doía: machucar-se nunca compensa.
    double s=Math.Max(0,result.Seconds-1), natural=Math.Max(sharpStart*Math.Exp(-s/8),dullStart*Math.Exp(-s/PainTau)), felt=Math.Max(Pain,natural-.5*painStart);
    double wanted=1.3*natural*natural, got=1.3*felt*felt;
    result.Expected+=wanted; result.Observed+=got;
    result.Relief+=Math.Max(0,wanted-got); result.Effort+=Math.Max(0,got-wanted);
    pendingReturn=result;
    return result;
  }
  public void BeginMeal(double hunger) {
    if (observing>=0) FinishEffect(true);
    StartReturn(true);
    resting[HUN]=hunger;
  }
  public void EndMeal() { LastMeal=MeasureReturn(); }
  public void Arrived(double information) {
    if (observing!=0 || resting==null) return;
    LastTrip=MeasureReturn();
    LastTrip.Information=information;
  }

  // Credita o ato identificado, com peso menor quanto mais antigo.
  public void Reward(double r) {
    if (CurrentDecision!=null) RewardFor(CurrentDecision.Id,r);
  }

  public bool RewardFor(long id,double r) {
    var d=CurrentDecision;
    // um carinho ainda desfaz um castigo; fora isso, vale o primeiro sinal
    bool consolo = d!=null && d.Credited && d.Result<0 && r>0;
    if (d==null || d.Id!=id || d.Act!=LastAct || !d.Eligible || (d.Credited && !consolo) ||
        double.IsNaN(r) || double.IsInfinity(r)) return false;
    double age=T-d.At;
    if (age<0 || age>60 || (LastAct<ActionSlots && d.Revision!=MovementSince[LastAct])) return false;
    if (TrackDecisions && DateTime.UtcNow.Date!=d.SelectedUtc.Date) return false;
    if (consolo) { d.Result=r; Teach(LastAct, r, Math.Exp(-age / 30)); return true; }
    d.Seconds=age;
    d.Result=r;
    d.Credited=true;
    if (LastReturn!=null && LastReturn.DecisionId==id && d.Status=="completed") LastReturn.Social=r;
    RecordDecision(d);
    Teach(LastAct, r, Math.Exp(-age / 30));
    LastReward = r; LastRewardAt = T; LastRewardAct = LastAct;
    if (OnReward != null) OnReward(r);
    return true;
  }
  public void Event(string kind, int cell) {
    EventFor(CurrentDecision==null ? -1 : CurrentDecision.Id,kind,cell);
  }
  public void EventFor(long id,string kind, int cell) {
    if (kind=="pet" || kind=="gentle" || kind=="throw" || kind=="fruit" ||
        kind=="flinch" || kind=="startle" || kind=="poke" || kind=="interrupt") CensorReturn();
    if (kind=="interrupt" || kind=="throw" || kind=="flinch" || kind=="startle" || kind=="fruit")
      FinishEffectFor(id,true);
    if (kind=="pet" || kind=="fruit") { DriftTrait(0,.12); DriftTrait(1,.1); }
    if (kind=="throw" || kind=="dismiss") { DriftTrait(1,-.25); }
    if (kind=="throw" || kind=="flinch") { DriftTrait(0,-.2); DriftTrait(2,.1); }
    if (kind=="gentle") DriftTrait(2,-.1);
    cell = cell < 0 ? 0 : (cell > 15 ? 15 : cell);
    if (kind == "pet") {
      LastPet = T; Pets++; RewardFor(id,.25+.75*X[AFF]); Resp += 0.5 * (1 - Resp); X[AFF] = Math.Max(0, X[AFF] - 0.2); X[FEA] *= 0.6; Mark(cell, 0.15);   // o carinho vale mais quando faz falta
      Outcome(OPET);
    } else if (kind == "gentle") { RewardFor(id,0.6); Mark(cell, 0.1); }
    else if (kind == "fruit") {
      if (!UseConsequences) RewardFor(id,0.8);
      Outcome(OFRUIT);
    }
    else if (kind == "throw") {
      Throws++; RewardFor(id,-0.15); Mark(cell, -0.3);   // a culpa é pouca do ato: foi a mão
      // maus-tratos seguidos pesam mais
      Scare(0.15 * (1 + 0.5 * Math.Min(3, Rough))); Rough += 1;   // a batida, se houver, assusta à parte
      Outcome(OTHROW); Antecedent(ATHROW);
    }
    else if (kind == "flinch") { RewardFor(id,-0.075); Scare(0.10 * (1 + 0.5 * Math.Min(3, Rough))); Rough += 0.5; }
    else if (kind == "startle") { Scare(0.30 / (1 + 0.08 * Hab)); Hab += 1; }   // o quinquagésimo pesa menos
    else if (kind == "interrupt" && !UseConsequences) { RewardFor(id,-0.4); }
    else if (kind == "poke") { Scare(0.08); }
    else if (kind == "split") Split();
    else if (kind == "join") Join();
  }
  // O segundo Slime parte de outros traços: a mesma origem, seis mutações adiante.
  public void Diverge() { for (int i=0;i<6;i++) Genome = Genome.Mutate(rg); }
  public void Split() {
    if (Child != null) return;
    Child = new SlimeChild { G=Genome.Mutate(rg), L=(double[])L.Clone(), Q=(double[])Q.Clone(),
                            Wt=(double[])Wt.Clone(), Mood=Mood, Hunger=X[HUN], Fatigue=X[FAT] };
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
    public int Completed, Interrupted, Failed;
    public double Completion { get { return (Completed+1.0)/(Completed+Interrupted+Failed+2.0); } }
    public int Measured;
    public double Net;
    public int Changes;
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
  public void CancelEffect() {
    if (observing>=0) { CensorReturn(); BreakHabit(); }
    observing=-1;
    CloseDecision("unknown");
  }
  public void FinishEffectFor(long id,bool interrupted) {
    if (CurrentDecision!=null && id==CurrentDecision.Id) FinishEffect(interrupted);
  }
  public void FailEffect() { FinishEffect(true,true); }
  public void FinishEffect(bool interrupted) { FinishEffect(interrupted,false); }
  void FinishEffect(bool interrupted,bool failed) {
    if (observing<0) return;
    if (CurrentDecision!=null && !CurrentDecision.Started) { CancelEffect(); return; }
    int slot=observing, context=observedContext;
    observing=-1;
    CloseDecision(interrupted ? "interrupted" : "completed");
    double elapsed=T-LastActT;
    if (elapsed<0 || elapsed>60) return;
    LastEffectAct=slot; LastEffectContext=context; LastEffectInterrupted=interrupted;
    Array.Copy(initialNeeds,BeforeEffect,7);
    Array.Copy(X,AfterEffect,7);
    Effect e=effects[slot,context];
    if (e==null) effects[slot,context]=e=new Effect();
    if (interrupted) {
      if (failed) UpdateHabit(slot,context,0);
      BreakHabit();
      if (failed) { e.Failed++; ObserveAttempt(slot,false); }
      else e.Interrupted++;
      CensorReturn();
      return;
    }
    LastReturn=slot==0 && pendingReturn!=null && pendingReturn==LastTrip ? LastTrip : MeasureReturn();
    if (LastReturn!=null && CurrentDecision!=null && CurrentDecision.Credited)
      LastReturn.Social=CurrentDecision.Result;
    double rate=1.0/Math.Min(12,e.Completed+1);
    if (LastReturn!=null) {
      if (EffectObserved!=null && !requestedMovement) EffectObserved(slot,context,LastReturn.Net);
      ObserveAttempt(slot,LastReturn.Net>0);
      UpdateHabit(slot,context,LastReturn.Net);
      // Movimentos personalizados podem mudar de efeito. Exigir duas
      // medições divergentes antes de encurtar a janela da média.
      if (slot>=FirstMovement && slot<ActionSlots && e.Measured>=4) {
        double error=LastReturn.Net-e.Net;
        int sign=Math.Abs(error)>.08 ? Math.Sign(error) : 0;
        e.Changes=sign==0 ? 0 : Math.Sign(e.Changes)==sign ? 2*sign : sign;
        if (UseChange && Math.Abs(e.Changes)>=2) rate=.35;
      }
      if (e.Measured>=4) {
        Understand(slot,context,Math.Abs(LastReturn.Net-e.Net));
        X[CUR]=Math.Max(0,X[CUR]-.5*Progress(slot,context));
      }
      e.Measured++;
      e.Net+=(LastReturn.Net-e.Net)*Math.Max(rate,1.0/Math.Min(12,e.Measured));
    }
    e.Completed++;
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
    if (e==null || e.Completed+e.Interrupted+e.Failed<4) return 0;
    double penalty=UseConsequences ? .45*e.Failed/(e.Completed+e.Failed+4.0)
                                 : .45*e.Interrupted/(e.Completed+e.Interrupted+4.0);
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
      gain+=measured+urgency*measured*8/Math.Max(1,e.Seconds);
    }
    if (UseConsequences && e.Measured>=4)
      gain+=.12*Clamp(e.Net,-.5,.5);
    return Clamp(confidence*gain,-.85,.85)-penalty;
  }

  double Drive(SlimeAct a, int k) {
    if (a.G[k] <= 0) return 0;
    double x = X[k], y = Math.Max(0, x - a.G[k]);
    return W[k] * (x * x - y * y) * (k == AFF ? (a.Bid ? Resp : 1) * Two(Genome.U(12)) : 1);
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
  public double RoomOpportunity;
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
      bool busy = Focus || Concentrated || Ctx == "meet" || Ctx == "video";
      if (a == null || (i >= FirstMovement && i < ActionSlots && (busy || !Present)) || (i >= ActionSlots && i < ActionSlots + PauseGestures && busy)) {
        v[i] = -99;
        continue;
      }
      // Para que serve cada ação ele não sabe: só pesa o que sentiu. Ir para casa é o reflexo que resta.
      double u = 0;
      if (a.Name=="casa" && (X[SLP]>.8 || X[HUN]>.8 || X[FAT]>.8)) for (int k = 0; k < 7; k++) u += Drive(a, k);
      u+=EffectAdjustment(i);
      u+=DomainAdjustment(i);
      u+=HabitAdjustment(i);
      Effect history=effects[i,EffectContext];
      if (UseConsequences && history!=null && history.Interrupted>0 && EffectContext==1)
        u-=.45*history.Interrupted/(history.Completed+history.Interrupted+4.0);
      u += 0.60 * (values[i] - mean) * (0.5 + 0.5 * X[AFF]);
      u += 0.50 * Mood * (a.M[0] * MoodAxis[0] + a.M[1] * MoodAxis[1] + a.M[2] * MoodAxis[2]);
      u -= (0.30 * X[FAT] + 0.25 * X[HUN] + 0.40 * X[FEA] + 0.50 * Pain + (Uneasy ? .16 : 0)) * a.Cost;
      double averse;
      if (Aversion!=null && Aversion.TryGetValue(a.Name,out averse)) u-=Math.Min(.35,.6*averse);
      u+=Math.Min(.12,Progress(i,EffectContext));
      u -= (0.22-.002*(Character[2]-50)) * Math.Exp(-(T - Last[i]) / a.Tau);
      if (a.Name=="hop" || a.Name=="dance") u+=.002*(Character[0]-50);
      if (a.Name == "hop") u += 0.10 * L[Target];
      if (a.Name=="casa" && Present && !Sleeping && !Typing && !Focus && !Concentrated &&
          Ctx!="meet" && Ctx!="video" && X[HUN]<.5 && S<.6)
        u+=.15*Clamp(RoomOpportunity,0,1);
      if (total > 6) u -= 1.5 * Count[i] / total;   // repetir cansa: pesa, sem proibir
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
      // Mantém alvo, restrições e turno de exploração. Só substitui as estimativas.
      if (DecisionObserved != null) {
        double[] local;
        double average;
        int[] order = Rank(false, out local, out average);
        int fallback = Guided % 20 == 0 && local[order[1]] > -50 ? order[1] : order[0];
        evaluatedForecast = true;
        changedChoice = fallback != (Guided % 20 == 0 && v[ix[1]] > -50 ? ix[1] : ix[0]);
      }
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
          // O plano tem outra origem. Uma troca aqui não é atribuível só à cabeça de atos.
          evaluatedForecast = changedChoice = false;
          return Begin(planned);
        }
      }
      Why = choice == ix[0] ? "o instinto estimou o que costuma dar certo" : "experimentei outra opção permitida";
      return Begin(choice);
    }
    // calmo e sem dor, de vez em quando experimenta justo o que mais evita: é como se desaprende
    if (Aversion!=null && Aversion.Count>0 && Pain<.05 && X[FEA]<.2 && rg.NextDouble()<.05) {
      int worst=-1; double most=.1, value;
      for (int i=0;i<Choices.Length;i++)
        if (Choices[i]!=null && v[i]>-50 && Aversion.TryGetValue(Choices[i].Name,out value) && value>most) { most=value; worst=i; }
      if (worst>=0) { Why="quis ver se aquilo ainda machuca"; return Begin(worst); }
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
    Effect felt = effects[c,EffectContext];
    for (int k = 0; felt != null && k < 7; k++) { double g = W[k] * X[k] * felt.Relief[k]; if (k != SLP && k != HUN && g > top) { top = g; why = Drives[k]; } }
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
    requestedMovement=false;
    if (observing>=0) CancelEffect();
    observing=c; observedContext=EffectContext;
    Array.Copy(X,initialNeeds,7);
    StartReturn(false);
    SelectDecision(c);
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

  // Sequências curtas observadas no mesmo contexto. Apenas o retorno medido
  // entra na comparação. Um gesto solicitado ou uma interrupção quebra a cadeia.
  sealed class Habit {
    public int Context, First, Second, Third, Days;
    public double Day, Gain;
    public bool Uses(int slot) { return First==slot || Second==slot || Third==slot; }
  }
  readonly List<Habit> habits=new List<Habit>();
  readonly double[] saturation=new double[4];
  int prior=-1, earlier=-1, priorContext;
  double priorAt, priorGain, earlierGain;
  public bool UseHabits=true;
  public int HabitCount { get { return habits.FindAll(h=>h.Days>=2 && h.Gain>0).Count; } }
  void BreakHabit() { prior=earlier=-1; }
  double Alternative(int slot,int context) {
    double best=0;
    for (int i=0;i<Places;i++) {
      Effect other=effects[i,context];
      if (i!=slot && other!=null && other.Measured>=4 && DomainOf(Choices[i])==DomainOf(Choices[slot]))
        best=Math.Max(best,other.Net);
    }
    return best;
  }
  void LearnHabit(int context,int first,int second,int third,double gain) {
    Habit h=habits.Find(x=>x.Context==context && x.First==first && x.Second==second && x.Third==third);
    if (gain<=0) {
      if (h!=null) habits.Remove(h);
      return;
    }
    double day=Math.Floor(T/86400);
    if (h==null) {
      if (habits.Count==64) habits.RemoveAt(0);
      habits.Add(new Habit { Context=context, First=first, Second=second, Third=third, Day=day, Days=1, Gain=gain });
    } else if (day>h.Day) {
      h.Day=day;
      h.Days=Math.Min(32,h.Days+1);
      h.Gain+=.35*(gain-h.Gain);
      habits.Remove(h);
      habits.Add(h);
    }
  }
  void UpdateHabit(int slot,int context,double net) {
    if (requestedMovement || Choices[slot]==null) { BreakHabit(); return; }
    double gain=net-Alternative(slot,context);
    if (priorContext!=context || T-priorAt>60) BreakHabit();
    if (prior>=0) {
      LearnHabit(context,prior,slot,-1,Math.Min(gain,priorGain));
      if (earlier>=0) LearnHabit(context,earlier,prior,slot,Math.Min(gain,Math.Min(earlierGain,priorGain)));
    }
    if (gain<=0) { BreakHabit(); return; }
    int domain=(int)DomainOf(Choices[slot]);
    saturation[domain]=Math.Min(1,saturation[domain]+.25);
    earlier=prior;
    earlierGain=priorGain;
    prior=slot;
    priorGain=gain;
    priorContext=context;
    priorAt=T;
  }
  public double HabitAdjustment(int slot) {
    if (!UseHabits || prior<0 || T-priorAt>60 || EffectContext!=priorContext || Choices[slot]==null) return 0;
    double best=0;
    foreach (Habit h in habits) {
      if (h.Days<2 || h.Context!=priorContext) continue;
      bool next=h.Third<0 ? h.First==prior && h.Second==slot :
        h.First==earlier && h.Second==prior && h.Third==slot;
      if (next) best=Math.Max(best,Math.Min(.035,h.Gain*.12));
    }
    return best*(1-saturation[(int)DomainOf(Choices[slot])]);
  }
  void SaveHabits(StringBuilder sb) {
    for (int i=0;i<habits.Count;i++) {
      Habit h=habits[i];
      Put(sb,"habit."+i,Join(new double[]{h.Context,h.First,h.Second,h.Third,h.Days,h.Day,h.Gain}));
    }
  }
  void LoadHabits(Dictionary<string,string> data) {
    for (int i=0;i<64;i++) {
      string value;
      if (!data.TryGetValue("habit."+i,out value)) continue;
      double[] f=new double[7];
      Fill(value,f);
      if (f[0]<0 || f[0]>=EffectContexts || f[1]<0 || f[1]>=Places || f[2]<0 || f[2]>=Places ||
          f[3]<-1 || f[3]>=Places || f[4]<1 || f[4]>32 || f[5]<0 || f[5]>T/86400 || f[6]<=0 || f[6]>7) continue;
      int a=(int)f[1], b=(int)f[2], c=(int)f[3];
      if (Choices[a]==null || Choices[b]==null || (c>=0 && Choices[c]==null)) continue;
      habits.Add(new Habit { Context=(int)f[0], First=a, Second=b, Third=c, Days=(int)f[4], Day=f[5], Gain=f[6] });
    }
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
    if (UseHabits && prior>=0 && priorContext==EffectContext && T-priorAt<=60) {
      double fatigue=saturation[(int)DomainOf(Choices[prior])];
      if (habits.Exists(h=>h.Days>=2 && h.Context==priorContext && h.Uses(prior)))
        caution+=.025*fatigue;
    }
    return Clamp(usual+caution*(1-pressure)-.20*pressure,.60,.80);
  }

  // Devolve o nome do proximo ato ou "rest" (RestSeconds diz por quanto tempo).
  public double RestSeconds;
  public string Decide() {
    // No simulador a próxima escolha marca o fim da cena anterior.
    if (!RequireDispatch) CloseDecision("completed");
    CancelEffect();
    evaluatedForecast = changedChoice = forcedPause = false;
    try {
      string result = DecideOnce();
      if (DecisionObserved != null) DecisionObserved(forcedPause ? "blocked" : result, evaluatedForecast, changedChoice);
      return result;
    }
    finally { ClearSequence(); }
  }
  private string DecideOnce() {
    RestSeconds = 0;
    if (!double.IsNaN(Prediction(0)) && (Focus || Ctx == "meet" || Ctx == "video" || Now[8] > 0)) {
      forcedPause = true;
      RestSeconds = 6;
      return "rest";
    }
    if (Pending >= 0) {
      int c = Pending; Pending = -1;
      if (T - PendingAt < 120) { RestLeft = 0; Why = PendingWhy; LastWasAct = true; return Begin(c); }
    }
    if (RestLeft > 0.5) return Rest();
    if (SceneLeft <= 0 && ActSum > 0) {
      double r = 0.68 + 0.10 * rg.NextDouble() + (Personality == "sonolento" ? 0.03 : 0);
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
      if (a == null) continue;
      double u = 0.6 * Value(i) + EffectAdjustment(i) - 0.22 * Math.Exp(-(T - Last[i]) / a.Tau);
      Effect evidence=effects[i,EffectContext];
      // A chance de terminar o gesto depende do contexto, sem alterar a preferência.
      if (UseConsequences && evidence!=null)
        u-=.15*evidence.Interrupted/(evidence.Completed+evidence.Interrupted+4.0);
      if (UseConsequences && X[BOR]>.55 && evidence!=null && evidence.Measured>=4)
        u+=.35*Clamp((X[BOR]-.55)/.25,0,1)*Clamp(evidence.Relief[BOR]/.12,0,1);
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
    // Antecipar o tédio no fim do próximo intervalo de pausa.
    double risk=X[BOR]+(1-X[BOR])*Fade(8,50/Two(Genome.U(8)));
    double chance=.2;
    if (UseConsequences && Present && risk>.68) {
      for (int i=ActionSlots;i<ActionSlots+PauseGestures;i++) {
        Effect evidence=effects[i,EffectContext];
        if (evidence==null || evidence.Measured<4 || evidence.Relief[BOR]<=.04 || evidence.Net<=0) continue;
        chance=.2+.12*Clamp((risk-.68)/.12,0,1);
        break;
      }
    }
    if (RestLeft > 6 && rg.NextDouble() < chance) {
      string gesture = PauseGesture();
      if (gesture != null) return gesture;
    }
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
      Put(sb,"childNeeds",Join(new[]{Child.Hunger,Child.Fatigue}));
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
    for (int i=0;i<Places;i++) for (int j=0;j<EffectContexts;j++) {
      Effect e=effects[i,j];
      if (e!=null && (e.Measured>0 || e.Failed>0))
        Put(sb,"return."+EffectKey(i)+"."+j,e.Measured+","+N(e.Net)+","+e.Failed);
      if (e!=null && e.Changes!=0) Put(sb,"change."+EffectKey(i)+"."+j,e.Changes.ToString(CultureInfo.InvariantCulture));
    }
    return sb.ToString();
  }
  string EffectKey(int slot) {
    return slot<ActionSlots ? slot.ToString(CultureInfo.InvariantCulture) : Choices[slot].Name;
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
        double[] needs={m.Child.Hunger,m.Child.Fatigue};
        Maybe(d,"childNeeds",needs);
        m.Child.Hunger=Clamp(needs[0],0,1);
        m.Child.Fatigue=Clamp(needs[1],0,1);
        Unhex(d["child"],m.Child.G.B);
        Fill(d["childq"],m.Child.Q); Fill(d["childw"],m.Child.Wt); Fill(d["childl"],m.Child.L);
        m.Child.Mood=Num(d["childmood"]);
        m.Child.Phrase=Encoding.UTF8.GetString(Convert.FromBase64String(d["childphrase"]));
        m.Child.PhraseScore=int.Parse(d["childscore"],CultureInfo.InvariantCulture);
      }
      // depois do filho: a linha do gesto também guarda o que o filho aprendeu
      foreach (var pair in d) if (pair.Key.StartsWith("act.",StringComparison.Ordinal) || pair.Key.StartsWith("act-effect.",StringComparison.Ordinal)) m.LoadGesture(pair.Key,pair.Value);
      for (int i=0;i<Places;i++) for (int j=0;j<EffectContexts;j++) {
        Effect e=m.effects[i,j];
        string data;
        if (e==null || !d.TryGetValue("return."+m.EffectKey(i)+"."+j,out data)) continue;
        double[] fields=new double[3];
        Fill(data,fields);
        e.Measured=(int)Clamp(fields[0],0,e.Completed);
        e.Net=Clamp(fields[1],-7,7);
        e.Failed=(int)Clamp(fields[2],0,100000000);
        if (d.TryGetValue("change."+m.EffectKey(i)+"."+j,out data)) e.Changes=(int)Clamp(Num(data),-2,2);
      }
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
  public bool UseChange=true;
  readonly double[] fastError=new double[SLOTS], slowError=new double[SLOTS], shifts=new double[SLOTS];
  readonly double[] busyFast=new double[SLOTS], busySlow=new double[SLOTS], busyShifts=new double[SLOTS], busySeen=new double[SLOTS];
  double busyTime;
  bool presenceKnown=true, typingKnown=true;
  public bool ChangedSlot(int key) { return Math.Abs(shifts[key])>=2; }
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
    if (Child!=null) {
      Child.Hunger=Clamp(Child.Hunger+dt/18000,0,1);
      Child.Fatigue*=Math.Exp(-dt/(90/Two(Child.G.U(15))));
    }
    double recovery=Math.Exp(-dt/90);
    for (int i=0;i<saturation.Length;i++) saturation[i]*=recovery;
    if (asleep || T-priorAt>60) BreakHabit();
    if (dt>=120) for (int i=0;i<trials.Length;i++) { trials[i]*=forget; successes[i]*=forget; }
    for (int i = 0; i < Wt.Length; i++) Wt[i] *= forget;
    if (Pending >= 0 && T - PendingAt >= 120) Pending = -1;   // a hora de agir passou
    Hab *= Math.Exp(-dt / 259200); Rough *= Math.Exp(-dt / 600);
    if (dt <= 120) Lived += dt;                            // tempo fechado ou suspenso não conta
    Drift += (Clamp(0.6 * (Mood - BaseTemper), -0.25, 0.25) - Drift) * Fade(dt, 1209600);
    for (int a = 0; a < NA; a++) if (Open[a] >= 0 && T - Open[a] >= 600) Close(a, T - Open[a] < 1200);
    if (Waiting>=0 && (T-Waiting>60 || asleep)) {
      if (!asleep && dt<=60) RecordContact(Response.NoResponse);
      EndSpeech();
    }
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
        bool firm = Q[i] > 0.2;   // só o que deu certo faz crescer
        for (int k = 0; k < K && !firm; k++) if (Wt[i * K + k] > 0.2) firm = true;
        if (firm) n++;
      }
      for (int a = 0; a < NA; a++) for (int y = 0; y < NY; y++) if (y != OTHROW && Firm(a, y)) n++;   // aprender que vem arremesso não faz crescer
      n += Overcome;
      int slots = 0; for (int s = 0; s < SLOTS; s++) if (Seen[s] >= 3 && Here[s] >= 0.6) slots++;
      if (slots >= 4) n++;
      if (Math.Abs(Talk - 0.5) > 0.25) n++;
      return Math.Min(6, n);
    }
  }

  // ---- contexto e rotina: só categoria, presença e horas
  public void Sense(double dt, double hour, bool weekend, bool typing, bool idle, bool away, string ctx, bool quiet, bool focus) {
    Sense(dt,hour,weekend,typing,idle,away,ctx,quiet,focus,true,true);
  }
  public void Sense(double dt, double hour, bool weekend, bool typing, bool idle, bool away, string ctx, bool quiet, bool focus,
                    bool hasPresence,bool hasTyping) {
    if (ctx == null) ctx = "";
    bool present = hasPresence ? !away : Present;
    if (!hasTyping) typing=false;
    bool wasMeet = Ctx == "meet" || Ctx == "video", meet = ctx == "meet" || ctx == "video";
    if (wasMeet && !meet) Antecedent(0);
    if (hasPresence && presenceKnown && present && !Present) { Antecedent(2); Feel(3); }
    if (hasPresence && presenceKnown && !present && Present) Outcome(OAWAY);
    if (hasTyping && typingKnown && typing && !Typing) Outcome(OTYPING);
    presenceKnown=hasPresence;
    typingKnown=hasTyping;
    if (Focus && !focus) Antecedent(3);
    Present = present; Typing = typing; Focus = focus; Ctx = ctx;

    double a = 2 * Math.PI * hour / 24;
    Now[0] = Math.Sin(a); Now[1] = -Math.Cos(a); Now[2] = typing ? 1 : 0; Now[3] = hasPresence && idle && !away ? 1 : 0; Now[4] = hasPresence && away ? 1 : 0;
    Now[5] = meet ? 1 : 0; Now[6] = ctx == "code" || ctx == "doc" || ctx == "sheet" ? 1 : 0; Now[7] = ctx == "chat" ? 1 : 0;
    Now[8] = quiet || focus ? 1 : 0; Now[9] = Mood;

    int half = (int)(hour * 2) % 48, key = half + (weekend ? 48 : 0);
    if (key != Slot) { CloseSlot(); Slot = key; }
    if (dt > 0 && dt <= 120) {
      if (hasPresence) { SlotTime += dt; if (present) SlotHere += dt; }
      if (hasTyping) { busyTime+=dt; if (typing) SlotBusy+=dt; }
    }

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
    Concentrated = hasTyping && busySeen[key] >= 3 && Busy[key] >= 0.4;
    if (!hasPresence) expecting=false;
    // acorda antes de você chegar
    if (expecting && away && Sleeping) { Sleeping = false; Waking = true; }
    Expecting = expecting;
  }
  public bool Usual(int slot) { return Seen[slot] >= 3 && Here[slot] >= 0.6; }
  void UpdateSlot(double sample,double[] values,double[] counts,double[] fast,double[] slow,double[] changes) {
    double error=sample-values[Slot];
    double pace=Math.Max(.2,1/(counts[Slot]+1));
    if (counts[Slot]>=3) {
      fast[Slot]+=.55*(error-fast[Slot]);
      slow[Slot]+=.08*(error-slow[Slot]);
      double sign=Math.Abs(error)>.35 ? Math.Sign(error) : 0;
      changes[Slot]=sign==0 ? 0 : sign==Math.Sign(changes[Slot]) ? changes[Slot]+sign : sign;
      if (UseChange && Math.Abs(changes[Slot])>=2 && Math.Abs(fast[Slot]-slow[Slot])>.2) pace=.7;
    }
    values[Slot]+=pace*error;
    counts[Slot]++;
  }
  void CloseSlot() {
    if (Slot>=0 && SlotTime>=300) UpdateSlot(SlotHere/SlotTime,Here,Seen,fastError,slowError,shifts);
    if (Slot>=0 && busyTime>=300) UpdateSlot(SlotBusy/busyTime,Busy,busySeen,busyFast,busySlow,busyShifts);
    SlotTime = SlotHere = SlotBusy = busyTime = 0;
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
    if (!SpeechEligible()) return false;
    double risk = Prediction(24);
    if (!double.IsNaN(risk) && risk > .5 && lastRisk <= .5 && Hesitations < 3 &&
        !Focus && Ctx != "meet" && Ctx != "video" && Now[8] == 0) {
      HesitatedAt = T;
      Hesitations++;
    }
    lastRisk = risk;
    if (!double.IsNaN(risk) && (Focus || Ctx == "meet" || Ctx == "video" || Now[8] > 0 || risk > 0.5)) return false;
    return PredictedSituation!=2 && PredictedSituation!=3;
  }
  internal bool SpeechEligible() {
    double gap=360*Math.Max(1,.5/Math.Max(.05,Talk))*(1-(Character[1]-50)*.005);
    return Tokens>=1 && T-SpokeAt>=gap && ContactAllowed(Contact.Speech);
  }

  public enum Contact { Speech, Gesture, Invitation }
  public enum Response { Delivered, Accepted, Refused, NoResponse }
  readonly double[] contactHistory=new double[12];
  readonly Queue<string> deliveredIds=new Queue<string>();
  public bool UseSocial=true;
  public string ContactId { get; private set; }
  public Contact LastContact { get; private set; }
  public string SpeechId { get { return LastContact==Contact.Speech ? ContactId : null; } }
  public int ContactCount(Contact mode,Response result) {
    return (int)contactHistory[4*(int)mode+(int)result];
  }
  void RecordContact(Response result) {
    int index=(int)LastContact*4+(int)result;
    contactHistory[index]=Math.Min(1000000,contactHistory[index]+1);
  }
  public bool CanContact(Contact mode) {
    if (!ContactAllowed(mode)) return false;
    double risk=Prediction(24);
    return (double.IsNaN(risk) || risk<=.5) && PredictedSituation!=2 && PredictedSituation!=3;
  }
  internal bool ContactAllowed(Contact mode) {
    if (!Present || Sleeping || Focus || Concentrated || Typing || Now[8]>0 || Ctx=="meet" || Ctx=="video") return false;
    if (Waiting>=0 || T<refusedUntil) return false;
    if (mode!=Contact.Gesture && Talk<=0) return false;
    return true;
  }
  double refusedUntil;
  public void EndSpeech() {
    ContactId=null; Waiting=-1; LastJoke=-1;
  }
  public bool DeliverContact(string id,Contact mode) {
    if (String.IsNullOrWhiteSpace(id) || deliveredIds.Contains(id)) return false;
    EndSpeech();
    if (deliveredIds.Count==32) deliveredIds.Dequeue();
    deliveredIds.Enqueue(id);
    LastContact=mode;
    ContactId=id;
    Waiting=T;
    RecordContact(Response.Delivered);
    return true;
  }
  public void DeliveredSpeech(string id, bool spontaneous, int joke) {
    if (!spontaneous) { EndSpeech(); return; }
    if (!DeliverContact(id,Contact.Speech)) return;
    if (OnSpeech != null) OnSpeech(1-Talk);
    Tokens=Math.Max(0,Tokens-1); SpokeAt=T;
    TellJoke(joke);
  }
  public bool ReactToContact(string id,Contact mode,string kind) {
    if (Waiting<0 || T-Waiting>60 || String.IsNullOrEmpty(id) || ContactId!=id || LastContact!=mode) return false;
    bool negative=kind=="dismiss" || kind=="throw" || kind=="refuse";
    if (!negative && kind!="pet" && kind!="gentle" && kind!="poke" && kind!="accept") return false;
    RecordContact(negative ? Response.Refused : Response.Accepted);
    if (negative) refusedUntil=T+60;
    if (mode==Contact.Speech && UseSocial) {
      double rate=kind=="poke" ? .1 : .3;
      Talk+=rate*((negative ? 0 : 1)-Talk);
      ReactJoke(negative);
    }
    EndSpeech();
    return true;
  }
  public bool ReactToSpeech(string id,string kind) {
    return ReactToContact(id,Contact.Speech,kind);
  }

  public void Unlearn() {
    CancelEffect(); ClearLastEffect();
    CensorReturn();
    LastMeal=LastTrip=LastReturn=null;
    Array.Clear(effects,0,effects.Length);
    Array.Clear(trials,0,trials.Length); Array.Clear(successes,0,successes.Length);
    habits.Clear(); BreakHabit(); Array.Clear(saturation,0,saturation.Length);
    Array.Clear(Q, 0, Q.Length); Array.Clear(Wt, 0, Wt.Length); Array.Clear(L, 0, L.Length);
    if (Child != null) {
      Array.Clear(Child.Q,0,Child.Q.Length);
      Array.Clear(Child.Wt,0,Child.Wt.Length);
      Array.Clear(Child.L,0,Child.L.Length);
    }
    Array.Clear(Here, 0, SLOTS); Array.Clear(Busy, 0, SLOTS); Array.Clear(Seen, 0, SLOTS);
    foreach (double[] history in new[]{fastError,slowError,shifts,busyFast,busySlow,busyShifts,busySeen})
      Array.Clear(history,0,SLOTS);
    busyTime=0;
    Array.Clear(Assoc, 0, Assoc.Length); Array.Clear(AssocN, 0, NA);
    for (int a = 0; a < NA; a++) { Open[a] = -1; Hits[a] = 0; }
    grasp.Clear();
    EndSpeech();
    Array.Clear(contactHistory,0,contactHistory.Length);
    deliveredIds.Clear();
    refusedUntil=0;
    Talk = 0.5; Hab = 0; Rough = 0; Pending = -1; SlotTime = SlotHere = SlotBusy = 0; Concentrated = Expecting = false;
  }

  void SaveLearned(StringBuilder sb) {
    Put(sb, "w", Join(Head(Wt,K)));   // os gestos vão nas linhas act
    Put(sb, "now", Join(Now)); Put(sb, "actnow", Join(ActNow));
    Put(sb, "here", Join(Here)); Put(sb, "busy", Join(Busy)); Put(sb, "seen", Join(Seen));
    Put(sb,"fastError",Join(fastError)); Put(sb,"slowError",Join(slowError)); Put(sb,"shifts",Join(shifts));
    Put(sb,"busyFast",Join(busyFast)); Put(sb,"busySlow",Join(busySlow)); Put(sb,"busyShifts",Join(busyShifts));
    Put(sb,"busySeen",Join(busySeen)); Put(sb,"busyTime",N(busyTime));
    Put(sb, "slot", Join(new double[] { Slot, SlotTime, SlotHere, SlotBusy }));
    Put(sb, "assoc", Join(Assoc)); Put(sb, "assocn", Join(AssocN));
    Put(sb, "talk", Join(new double[] { Talk, Tokens, TokensAt, SpokeAt }));
    Put(sb,"contacts",Join(contactHistory));
    Put(sb,"refusedUntil",N(refusedUntil));
    Put(sb, "grow", Join(new double[] { Hab, Rough, Drift, Lived, Stage }));
    Put(sb, "hesitations", Hesitations.ToString(CultureInfo.InvariantCulture));
    Put(sb,"character",Join(Character)); Put(sb,"monthstart",Join(monthStart));
    Put(sb,"domainTrials",Join(trials)); Put(sb,"domainSuccess",Join(successes));
    SaveHabits(sb);
    Put(sb,"month",characterMonth.ToString(CultureInfo.InvariantCulture));
    Put(sb,"jokes",Join(jokes));
  }
  static void Maybe(Dictionary<string, string> d, string key, double[] into) { if (d.ContainsKey(key)) Fill(d[key], into); }
  // Chaves ausentes (vida.txt antigo) ficam no valor inicial.
  void LoadLearned(Dictionary<string, string> d) {
    if (d.ContainsKey("hesitations")) Hesitations = (int)Clamp(Num(d["hesitations"]),0,3);
    Maybe(d,"character",Character); Maybe(d,"monthstart",monthStart); Maybe(d,"jokes",jokes);
    Maybe(d,"domainTrials",trials); Maybe(d,"domainSuccess",successes);
    LoadHabits(d);
    for (int i=0;i<trials.Length;i++) {
      trials[i]=Clamp(trials[i],0,32);
      successes[i]=Clamp(successes[i],0,trials[i]);
    }
    if (d.ContainsKey("month")) characterMonth=int.Parse(d["month"],CultureInfo.InvariantCulture);
    for (int i=0;i<4;i++) {
      monthStart[i]=Clamp(monthStart[i],0,100);
      Character[i]=Clamp(Character[i],Math.Max(0,monthStart[i]-5),Math.Min(100,monthStart[i]+5));
      jokes[i]=Clamp(jokes[i],0,2);
    }
    Maybe(d, "w", Wt); Maybe(d, "now", Now); Maybe(d, "actnow", ActNow);
    Maybe(d, "here", Here); Maybe(d, "busy", Busy); Maybe(d, "seen", Seen);
    Maybe(d,"fastError",fastError); Maybe(d,"slowError",slowError); Maybe(d,"shifts",shifts);
    Maybe(d,"busyFast",busyFast); Maybe(d,"busySlow",busySlow); Maybe(d,"busyShifts",busyShifts);
    if (d.ContainsKey("busySeen")) Maybe(d,"busySeen",busySeen);
    else Array.Copy(Seen,busySeen,SLOTS);
    Maybe(d, "assoc", Assoc); Maybe(d, "assocn", AssocN);
    double[] s = { Slot, SlotTime, SlotHere, SlotBusy }; Maybe(d, "slot", s);
    Slot = (int)Clamp(s[0], -1, SLOTS - 1); SlotTime = s[1]; SlotHere = s[2]; SlotBusy = s[3];
    busyTime=d.ContainsKey("busyTime") ? Num(d["busyTime"]) : SlotTime;
    double[] t = { Talk, Tokens, TokensAt, SpokeAt }; Maybe(d, "talk", t); Talk = t[0]; Tokens = t[1]; TokensAt = t[2]; SpokeAt = t[3];
    Maybe(d,"contacts",contactHistory);
    for (int i=0;i<contactHistory.Length;i++) contactHistory[i]=Clamp(contactHistory[i],0,1000000);
    if (d.ContainsKey("refusedUntil")) refusedUntil=Clamp(Num(d["refusedUntil"]),0,T+60);
    double[] g = { Hab, Rough, Drift, Lived, Stage }; Maybe(d, "grow", g); Hab = g[0]; Rough = g[1]; Drift = g[2]; Lived = g[3]; Stage = (int)Clamp(g[4], 0, 3);
  }
}
