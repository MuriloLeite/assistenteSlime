using System;
using System.Globalization;
using System.Text;

// As entradas são perdas do mesmo exemplo. Menor é melhor. Dias sem exemplos são neutros.
public sealed class SlimeGate {
  public const int Acts = 0, Speech = 1, Situation = 2, Presence = 3, Heads = 4;
  private sealed class Head {
    internal bool Active;
    internal int Streak, Examples, Pending;
    internal long Total;
    internal double Gain, Today;
    internal bool Shadow;
    internal int ShadowStreak, ShadowExamples;

    // A regra candidata exige margem por exemplo e recua mais cedo.
    // A regra vigente continua sendo a única fonte de autorização.
    void CloseShadow() {
      bool success=Shadow ? Today<0 : Today/Pending>.01;
      if (!success) { ShadowStreak=ShadowExamples=0; return; }
      ShadowStreak++;
      ShadowExamples+=Pending;
      if (Shadow ? ShadowStreak>=2 : ShadowStreak>=7 && ShadowExamples>=30) {
        Shadow=!Shadow;
        ShadowStreak=ShadowExamples=0;
      }
    }

    internal void Close() {
      if (Pending == 0) return;
      CloseShadow();
      if (Active ? Today < 0 : Today > 0) {
        Streak++;
        Examples += Pending;
        if (Active ? Streak >= 3 : Streak >= 7 && Examples >= 30) {
          Active = !Active;
          Streak = Examples = 0;
        }
      } else Streak = Examples = 0;
      Gain += Today;
      Total += Pending;
      Today = 0;
      Pending = 0;
    }
  }

  private readonly Head[] heads = { new Head(), new Head(), new Head(), new Head() };
  private readonly int[,] frequency = new int[96,12];
  private readonly int[] seen = new int[96];
  internal double Habit(int slot, int situation) {
    double estimate = (frequency[slot,situation]+1.0)/(seen[slot]+12.0);
    frequency[slot,situation]++;
    seen[slot]++;
    return estimate;
  }
  public DateTime Day { get; private set; }
  internal Action<DateTime,int,bool,double> Scored = null;
  public bool Rules(int head) { return heads[head].Active; }
  public bool Candidate(int head) { return heads[head].Shadow; }
  public bool AnyActive {
    get {
      foreach (Head h in heads) if (h.Active) return true;
      return false;
    }
  }
  public int Streak(int head) { return heads[head].Streak; }
  public int Examples(int head) { return heads[head].Examples; }
  public int Pending(int head) { return heads[head].Pending; }
  public long Total(int head) { return heads[head].Total; }
  public double Gain(int head) { return heads[head].Total == 0 ? 0 : heads[head].Gain / heads[head].Total; }

  public void Score(int head, double net, double old) {
    if (net < 0 || old < 0 || double.IsNaN(net + old) || double.IsInfinity(net + old))
      throw new ArgumentOutOfRangeException("loss");
    heads[head].Today += old - net;
    heads[head].Pending++;
    if (Scored != null) Scored(Day, head, heads[head].Active, old-net);
  }

  public bool Advance(DateTime utc) {
    if (utc.Date <= Day) return false;
    foreach (Head h in heads) h.Close();
    Day = utc.Date;
    return true;
  }

  private static readonly CultureInfo Invariant = CultureInfo.InvariantCulture;
  public string Save() {
    var text = new StringBuilder("1|").Append(Day.Ticks);
    foreach (Head h in heads) {
      text.AppendFormat(Invariant, "\n{0}|{1}|{2}|{3}|{4}|{5:R}|{6:R}|{7}|{8}|{9}",
          h.Active ? 1 : 0, h.Streak, h.Examples, h.Pending, h.Total, h.Gain, h.Today,
          h.Shadow ? 1 : 0,h.ShadowStreak,h.ShadowExamples);
    }
    for (int i = 0; i < seen.Length; i++) {
      if (seen[i] == 0) continue;
      text.Append('\n').Append(i);
      for (int j = 0; j < 12; j++) text.Append('|').Append(frequency[i,j]);
    }
    return text.ToString();
  }

  public static SlimeGate Parse(string text) {
    if (string.IsNullOrEmpty(text)) return null;
    string[] lines = text.Split('\n');
    if (lines.Length < Heads+1 || lines.Length > Heads+97 || !lines[0].StartsWith("1|", StringComparison.Ordinal)) return null;
    try {
      var gate = new SlimeGate();
      gate.Day = new DateTime(long.Parse(lines[0].Substring(2), Invariant), DateTimeKind.Utc);
      if (gate.Day != gate.Day.Date) return null;
      for (int i = 0; i < Heads; i++) {
        string[] p = lines[i+1].Split('|');
        if ((p.Length!=7 && p.Length!=10) || (p[0] != "0" && p[0] != "1")) return null;
        Head h = gate.heads[i];
        h.Active = p[0] == "1";
        h.Streak = int.Parse(p[1], Invariant);
        h.Examples = int.Parse(p[2], Invariant);
        h.Pending = int.Parse(p[3], Invariant);
        h.Total = long.Parse(p[4], Invariant);
        h.Gain = double.Parse(p[5], Invariant);
        h.Today = double.Parse(p[6], Invariant);
        if (p.Length==10) {
          if (p[7]!="0" && p[7]!="1") return null;
          h.Shadow=p[7]=="1";
          h.ShadowStreak=int.Parse(p[8],Invariant);
          h.ShadowExamples=int.Parse(p[9],Invariant);
          if (h.ShadowStreak<0 || h.ShadowExamples<h.ShadowStreak || h.ShadowExamples>h.Total ||
              (h.Shadow && h.ShadowStreak>=2) || (!h.Shadow && h.ShadowStreak>=7 && h.ShadowExamples>=30))
            return null;
        }
        if (h.Streak < 0 || h.Examples < h.Streak || h.Pending < 0 || h.Total < h.Examples ||
            (h.Active && h.Streak >= 3) || (!h.Active && h.Streak >= 7 && h.Examples >= 30) ||
            (h.Pending == 0 && h.Today != 0) || double.IsNaN(h.Gain+h.Today) || double.IsInfinity(h.Gain+h.Today))
          return null;
      }
      for (int i = Heads+1; i < lines.Length; i++) {
        string[] row = lines[i].Split('|');
        if (row.Length != 13) return null;
        int slot = int.Parse(row[0], Invariant);
        if (slot < 0 || slot >= gate.seen.Length || gate.seen[slot] != 0) return null;
        for (int j = 0; j < 12; j++) {
          int count = int.Parse(row[j+1], Invariant);
          if (count < 0 || count > int.MaxValue-gate.seen[slot]) return null;
          gate.frequency[slot,j] = count;
          gate.seen[slot] += count;
        }
      }
      return gate;
    } catch (FormatException) { return null; }
      catch (OverflowException) { return null; }
      catch (ArgumentOutOfRangeException) { return null; }
  }
}

// Uma previsão só é avaliada quando chega o resultado correspondente.
public sealed class SlimeInstinct {
  public readonly SlimeGate Gate;
  internal readonly SlimeNet net;
  private readonly SlimeMind mind;
  private double[] output;
  private DateTime prior, speech;
  private int situation, slot;
  private double here, oldRisk, risk, oldValue, value;
  private bool hasAct;
  private long capturedId;
  public bool Ready { get { return output != null; } }
  readonly long[] available=new long[SlimeGate.Heads], applied=new long[SlimeGate.Heads];
  int usedHeads;
  public long Available(int head) { return available[head]; }
  public long Applied(int head) { return applied[head]; }
  public bool HasModel { get { return net != null; } }
  public SlimeNet CopyModel() { return net == null ? null : SlimeNet.Parse(net.Save()); }
  public void ClearMovement(int slot) {
    if (net == null) return;
    net.ClearMovement(slot);
    if (output != null) output[slot] = 0;
    hasAct = false;
  }

  public SlimeInstinct(SlimeMind mind, SlimeNet net, SlimeGate gate) {
    this.mind = mind;
    mind.ForgetInput();
    this.net = net;
    Gate = gate;
    if (net == null) {
      mind.Hint = null;
      mind.OnAct = null;
      mind.OnReward = mind.OnSpeech = null;
      return;
    }
    net.Reset();
    mind.Hint = null;
    mind.OnAct = CaptureAct;
    mind.OnReward = Reward;
    mind.OnSpeech = CaptureSpeech;
  }

  private double Hint(int index) {
    int head = index < SlimeNet.Disturb ? SlimeGate.Acts : index == SlimeNet.Disturb ? SlimeGate.Speech :
        index < SlimeNet.Leave ? SlimeGate.Situation : SlimeGate.Presence;
    if (!Ready || !Gate.Rules(head)) return double.NaN;
    int bit=1<<head;
    if ((usedHeads&bit)==0) {
      usedHeads|=bit;
      applied[head]++;
    }
    return output[index];
  }

  private void CaptureAct(int act, double old) {
    hasAct = Ready && act < SlimeMind.ActionSlots;   // a rede não conhece os gestos
    if (!hasAct) return;
    capturedId = mind.CurrentDecision.Id;
    oldValue = old;
    value = output[act];
    var decision = mind.CurrentDecision;
    if (decision.InputIndex >= 0 && decision.InputUtc == prior) decision.Forecast = value;
    else if (mind.TrackDecisions) hasAct=false;
  }

  private void Reward(double actual) {
    if (!hasAct || mind.CurrentDecision==null || mind.CurrentDecision.Id!=capturedId) return;
    double delta = value - actual, baseline = oldValue - actual;
    Gate.Score(SlimeGate.Acts, delta*delta, baseline*baseline);
    hasAct = false;
  }

  private void CaptureSpeech(double old) {
    if (!Ready) return;
    speech = prior;
    oldRisk = old;
    risk = output[SlimeNet.Disturb];
  }

  private static double Loss(double probability) {
    return -Math.Log(Math.Max(1e-6, Math.Min(1, probability)));
  }

  private void Transition(int actual) {
    double habitual = Gate.Habit(slot,actual);
    Gate.Score(SlimeGate.Situation, Loss(output[SlimeNet.Next+actual]), Loss(habitual));
    bool away = situation == 0, nowAway = actual == 0;
    double chance = output[away ? SlimeNet.Return : SlimeNet.Leave];
    Gate.Score(SlimeGate.Presence, Loss(away != nowAway ? chance : 1-chance), Loss(nowAway ? 1-here : here));
  }

  public void Observe(SlimeMoment moment) {
    if (net == null || moment.Time.Date < Gate.Day || moment.Situation >= 12) return;
    if ((moment.Flags & SlimeMoment.SpeechBoundary) != 0) speech = DateTime.MinValue;
    Gate.Advance(moment.Time);
    if (!Ready || (moment.Flags & 2) != 0 || moment.Time.Date!=prior.Date || moment.Time < prior || (moment.Time-prior).TotalSeconds > 60) {
      net.Reset();
      speech = DateTime.MinValue;
      hasAct = false;
    } else {
      Transition(moment.Situation);
      if (speech != DateTime.MinValue && (moment.Time-speech).TotalSeconds <= 60 &&
          (moment.Flags & (SlimeMoment.Disturbed | SlimeMoment.Welcomed)) != 0) {
        bool upset = (moment.Flags & SlimeMoment.Disturbed) != 0;
        Gate.Score(SlimeGate.Speech, Loss(upset ? risk : 1-risk), Loss(upset ? oldRisk : 1-oldRisk));
        speech = DateTime.MinValue;
      }
    }
    prior = moment.Time;
    situation = moment.Situation;
    slot = Math.Max(0, mind.Slot);
    here = mind.Seen[slot] == 0 ? 0.5 : mind.Here[slot];
    moment.Bind(mind);
    output = net.Step(moment.State);
    usedHeads=0;
    for (int h=0;h<SlimeGate.Heads;h++) available[h]++;
    mind.Hint = Gate.AnyActive ? (Func<int,double>)Hint : null;
  }
}
