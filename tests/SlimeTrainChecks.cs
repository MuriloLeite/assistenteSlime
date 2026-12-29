using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Threading;

public sealed partial class SlimeNet {
  // Diferença central em direções independentes por porta e cabeça.
  internal static void CheckGradient(SlimeTrainer.Window window) {
    var net = new SlimeNet(5);
    var batch = new Batch(net);
    batch.Accumulate(window);
    double[] analytic = (double[])batch.Gradient.Clone();
    double[] original = (double[])net.weights.Clone();
    var random = new Random(12);
    double worst = 0.0;
    for (int group = 0; group < 3+Outputs; group++) {
      int start = group < 3 ? group*Gate : 3*Gate+(group-3)*Head;
      int width = group < 3 ? Gate : Head;
      for (int trial = 0; trial < 3; trial++) {
        double[] direction = new double[width];
        double exact = 0.0;
        for (int i = 0; i < width; i++) {
          direction[i] = (random.NextDouble()*2.0-1.0)/Math.Sqrt(width);
          exact += analytic[start+i]*direction[i];
        }
        const double h = 1e-5;
        for (int i = 0; i < width; i++) net.weights[start+i] = original[start+i]+h*direction[i];
        double plus = batch.Accumulate(window);
        for (int i = 0; i < width; i++) net.weights[start+i] = original[start+i]-h*direction[i];
        double minus = batch.Accumulate(window);
        Array.Copy(original, start, net.weights, start, width);
        double numeric = (plus-minus)/(2*h);
        double relative = Math.Abs(numeric-exact)/Math.Max(1e-8, Math.Abs(numeric)+Math.Abs(exact));
        worst = Math.Max(worst, relative);
      }
    }
    SlimeTrainChecks.Check("gradiente por porta e cabeça: " + worst, worst < 1e-4);
  }
}

public static class SlimeTrainChecks {
  private static readonly DateTime Today = new DateTime(2026, 12, 24, 0, 0, 0, DateTimeKind.Utc);
  internal static void Check(string title, bool ok) {
    if (!ok) throw new Exception("FALHA: " + title);
    Console.WriteLine("  ok   " + title);
  }

  private static SlimeMoment[] Day(int age, int count) {
    var day = new SlimeMoment[count];
    for (int i = 0; i < count; i++) {
      var m = new SlimeMoment { Time = Today.AddDays(-age).AddSeconds(i*10), Act = (byte)(i%24),
          Reward = i%2 == 0 ? 0.8 : -0.3, Situation = (byte)(i%12) };
      m.State[0] = Math.Sin(i*0.4);
      m.State[1] = Math.Cos(i*0.4);
      m.State[28] = m.Situation == 0 ? 1.0 : 0.0;
      m.Flags = (byte)(i%2 == 0 ? 1 : i%4 == 1 ? SlimeMoment.Disturbed : SlimeMoment.Welcomed);
      day[i] = m;
    }
    return day;
  }

  private static string Snapshot(SlimeNet net) { return Convert.ToBase64String(net.Save()); }

  private static void Boundaries() {
    var day = Day(8, 70);
    day[33].Flags |= 2;
    for (int i = 40; i < day.Length; i++) day[i].Time = day[i].Time.AddSeconds(51);
    var recent = new List<SlimeTrainer.Window>();
    var old = new List<SlimeTrainer.Window>();
    SlimeTrainer.Split(new[] { day, Day(7,32), Day(1,32), Day(0,32), Day(31,32) }, Today, recent, old);
    Check("32 momentos, corte por suspensão e intervalo de 61 s",
        recent.Count == 4 && recent[0].Count == 32 && recent[1].Count == 1 &&
        recent[2].Count == 7 && recent[3].Count == 30 && old.Count == 1);
    Check("sem alvo atravessando a suspensão", SlimeTrainer.Reaction(recent[1],32) == -1);
    var trial = Day(9, 8);
    var window = new SlimeTrainer.Window {Day=trial, Count=8, End=8};
    for (int i = 1; i < trial.Length; i++) trial[i].Flags = 0;
    trial[6].Flags = SlimeMoment.Welcomed;
    Check("resposta em 60 s", SlimeTrainer.Reaction(window,0) == 0);
    trial[6].Flags = 0;
    trial[7].Flags = SlimeMoment.Disturbed;
    Check("70 s sem alvo", SlimeTrainer.Reaction(window,0) == -1);
    trial[5].Flags = SlimeMoment.Disturbed;
    Check("arremesso ou susto", SlimeTrainer.Reaction(window,0) == 1);
    trial[3].Flags = SlimeMoment.SpeechBoundary;
    Check("comando substitui fala anterior", SlimeTrainer.Reaction(window,0) == -1);
    trial[3].Flags = 1;
    Check("só a fala mais recente recebe a reação", SlimeTrainer.Reaction(window,0) == -1 &&
        SlimeTrainer.Reaction(window,3) == 1);
    var net = new SlimeNet(8);
    var before = Snapshot(net);
    var options = new TrainOptions { TodayUtc = Today };
    var report = SlimeTrainer.Run(net, new[] {Day(7,32), Day(1,32)}, options, CancellationToken.None);
    Check("sete dias protegidos", report.Batches == 0 && Snapshot(net) == before);
    report = SlimeTrainer.Run(net, new[] {Day(8,256), Day(31,256)}, options, CancellationToken.None);
    Check("lote de 16 com 8 antigos", report.Batches == 1 && report.OldSequences == 8 && report.Sequences == 16);
    report = SlimeTrainer.Run(net, new[] {Day(8,512), Day(31,32)}, options, CancellationToken.None);
    Check("metade antiga nos dois lotes", report.Batches == 2 && report.OldSequences == 16 && report.Sequences == 32);
  }

  private static void Learn() {
    var day = Day(9, 512);
    foreach (var m in day) {
      m.Act = 2;
      m.Reward = m.State[0];
      m.Flags = 0;
    }
    var a = new SlimeNet(7);
    var b = new SlimeNet(7);
    var options = new TrainOptions { TodayUtc = Today, Passes = 24 };
    var window = new SlimeTrainer.Window {Day=day, Count=32, End=day.Length};
    double initial = new SlimeNet.Batch(a).Accumulate(window);
    var report = SlimeTrainer.Run(a, new[] {day}, options, CancellationToken.None);
    SlimeTrainer.Run(b, new[] {day}, options, CancellationToken.None);
    Check("treino determinístico", report.Batches == 24 && Snapshot(a) == Snapshot(b));
    double final = new SlimeNet.Batch(a).Accumulate(window);
    Check("perda " + initial + " -> " + final, final < initial*0.8);
    a.Reset();
    var before = Snapshot(a);
    using (var cancel = new CancellationTokenSource()) {
      options.Passes = 10000;
      cancel.CancelAfter(80);
      report = SlimeTrainer.Run(a, new[] {day}, options, cancel.Token);
      Check("interrupção sem publicar pesos", report.Cancelled && report.Batches > 0 &&
          report.Elapsed.TotalSeconds < 1 && Snapshot(a) == before);
    }
    options.TimeLimit = TimeSpan.FromMilliseconds(50);
    report = SlimeTrainer.Run(a, new[] {day}, options, CancellationToken.None);
    Check("limite de tempo sem trocar a rede", report.TimedOut && Snapshot(a) == before);
  }

  public static void CheckDecisionInputs(SlimeMoment first, SlimeMoment second) {
    var a=first.Decisions[0];
    var b=second.Decisions[0];
    if (a.Act >= 24 || a.Act != b.Act || !(a.Result > 0 && b.Result < 0))
      throw new Exception("Esperava o mesmo ato com dois retornos opostos.");
    if (first.State[41] != second.State[41])
      throw new Exception("Recompensa futura na entrada 41: " + first.State[41] + " / " + second.State[41]);
    for (int i=0; i<SlimeSenses.SIZE; i++)
      if (first.State[i] != second.State[i])
        throw new Exception("Entrada " + i + " mudou com o futuro: " + first.State[i] + " / " + second.State[i]);
  }

  public static void DecisionLinks() {
    var m=new SlimeMind(12);
    m.TrackDecisions=true;
    m.Step(1,10,false,false,0);
    var utc=DateTime.UtcNow;
    m.RememberInput(utc,2,new double[48]);
    m.Decide();
    var first=m.CurrentDecision;
    m.FinishEffectFor(first.Id,false);
    m.Step(1,10,false,false,0);
    Check("reação tardia com ID e uma única vez",m.RewardFor(first.Id,.6) && !m.RewardFor(first.Id,1));
    m.SetMovement(12,"teste",2,10);
    m.PlayMovement(12);
    var second=m.CurrentDecision;
    m.FinishEffectFor(first.Id,true);
    Check("dois atos entre amostras",second.InputIndex==first.InputIndex && second.Id!=first.Id &&
        !m.RewardFor(first.Id,-1) && m.ObservingEffect && m.RewardFor(second.Id,1));
    m.SetMovement(12,"outro",2,11);
    Check("substituição invalida movimento",m.CurrentDecision==null && !m.RewardFor(second.Id,1));
    m.PlayMovement(12);
    var suspended=m.CurrentDecision;
    m.Step(61,10,false,false,0);
    Check("suspensão fecha crédito",!m.RewardFor(suspended.Id,1) && suspended.Status=="unknown");
    m.RememberInput(utc.Date.AddTicks(-1),1,new double[48]);
    m.RequireDispatch=true;
    m.PlayMovement(12);
    var blocked=m.CurrentDecision;
    Check("virada do dia sem entrada",blocked.InputIndex==-1 && double.IsNaN(blocked.Forecast));
    m.DispatchDecision(blocked.Id,false);
    Check("ato bloqueado não recebe crédito",!m.RewardFor(blocked.Id,1));
  }

  public static void Run() {
    DecisionLinks();
    var records=Day(10,3);
    var window=new SlimeTrainer.Window {Day=records,Start=0,Count=3,End=3};
    var predicted=new double[SlimeNet.Outputs];
    var gradient=new double[SlimeNet.Outputs];
    records[0].FromFile=true;
    SlimeNet.Batch.Loss(window,0,predicted,gradient);
    Check("legado conserva contexto sem ensinar retorno",gradient[records[0].Act]==0 && gradient[SlimeNet.Next+records[1].Situation]!=0);
    records[0].Index=0;
    records[0].Flags=SlimeMoment.Linked;
    var d=new SlimeMind.Decision {InputUtc=records[0].Time, InputIndex=0, SelectedUtc=records[0].Time.AddSeconds(1),
       EndUtc=records[0].Time.AddSeconds(2), Started=true, Status="completed", Id=1, Act=2, Result=.5, Credited=true};
    records[0].Link(d);
    records[0].Link(d);
    records[1].State[41]=1;
    SlimeNet.Batch.Loss(window,0,predicted,gradient);
    SlimeMoment source;
    Check("um crédito na entrada inicial",gradient[2]==-1 && SlimeMoment.Transition(records[0],records[1],out source) &&
          source.State[41]==records[0].State[41] && source.Act==2 && source.Reward==.5);
    records[1].Flags|=2;
    Check("modelo recusa intervalo suspenso",!SlimeMoment.Transition(records[0],records[1],out source));
    records[1].Flags=0;
    d=d.Copy(); d.Id=2; d.Act=3; d.Result=-1;
    records[0].Link(d);
    SlimeNet.Batch.Loss(window,0,predicted,gradient);
    Check("dois créditos sem inventar uma transição",gradient[2]==-1 && gradient[3]==2 &&
          !SlimeMoment.Transition(records[0],records[1],out source));
    Boundaries();
    SlimeNet.CheckGradient(new SlimeTrainer.Window {Day=Day(9,33), Count=32, End=33});
    Learn();
    var report = SlimeTrainer.Run(new SlimeNet(9), new[] { Day(8,8640) },
        new TrainOptions { TodayUtc=Today }, CancellationToken.None);
    Check("24 h a cada 10 s: " + report.Elapsed.TotalSeconds + " s", report.Sequences == 270 && !report.TimedOut);
  }
}
