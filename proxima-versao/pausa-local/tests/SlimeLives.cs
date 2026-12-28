using System;
using System.Collections.Generic;
using System.Threading;
using System.Threading.Tasks;

// Uma história por pessoa. As duas previsões são feitas antes de revelar o resultado.
public static class SlimeLives {
  private static readonly string[] Names = { "fixo", "noturno", "caótico", "odeia falas", "mudança" };
  private static readonly DateTime Start = new DateTime(2026, 1, 5, 0, 0, 0, DateTimeKind.Utc);
  private const int Slots = 48, Samples = 32, Change = 30, Reserved = 7;

  private sealed class Score {
    internal double Old, Net;
    internal int Count;
    internal void Add(double old, double net) {
      Old += old;
      Net += net;
      Count++;
    }
    internal double Difference { get { return Count == 0 ? 0.0 : (Old-Net)/Count; } }
    internal void Merge(Score day) {
      Old += day.Old;
      Net += day.Net;
      Count += day.Count;
    }
  }

  private sealed class Result {
    internal int Imagined, Real, Examples;
    internal double PlainError, DreamError;
    internal readonly Score[] Scores = NewScores();
    internal readonly Score[] Protected = NewScores();
    internal readonly SlimeGate Gate = new SlimeGate();
    internal int Recovered, Batches, Days;
    internal double BeforeChange;
    internal double Mean {
      get {
        double sum = 0;
        foreach (var score in Scores) sum += score.Difference;
        return sum/4.0;
      }
    }
    internal double Guarded {
      get {
        double total = 0;
        for (int i = 0; i < Scores.Length; i++)
          if (Scores[i].Count > 0) total += (Protected[i].Old-Protected[i].Net)/Scores[i].Count;
        return total/4.0;
      }
    }
  }

  private static Score[] NewScores() {
    return new[] { new Score(), new Score(), new Score(), new Score() };
  }

  private static double Entropy(double probability) {
    return -Math.Log(Math.Max(1e-6, Math.Min(1.0, probability)));
  }

  private static double Square(double delta) { return delta*delta; }

  private sealed class Life {
    private readonly int person;
    private readonly Random random;
    private readonly SlimeMind old;
    private readonly SlimeNet net;
    private readonly SlimeSenses senses = new SlimeSenses();
    private readonly SlimeContext context = new SlimeContext { SeeWindow=true, SeeTyping=true, Battery=1, OnPower=true };
    private readonly int[,] frequency = new int[96,12];
    private readonly int[] seen = new int[96];
    private readonly List<SlimeMoment[]> history = new List<SlimeMoment[]>();
    private readonly Result result = new Result();
    private bool present;
    private int wins;

    internal Life(int person) {
      this.person = person;
      random = new Random(173+person);
      old = new SlimeMind(57+person);
      net = new SlimeNet(91+person);
    }

    private bool Schedule(int day, int slot) {
      if (person == 2) return random.NextDouble() < 0.48;
      if (person == 1 || (person == 4 && day >= Change)) return slot >= 40 || slot < 8;
      return slot >= 16 && slot < 32;
    }

    private string Activity(int slot) {
      if (person == 2) return new[] {"code","doc","meet","chat","video",""}[random.Next(6)];
      if (slot % 8 == 3) return "meet";
      if (slot % 4 == 2) return "chat";
      return slot % 4 == 1 ? "doc" : "code";
    }

    private double Reward(int act, string activity) {
      bool social = act == 2 || act == 3 || act == 4;
      bool welcome = activity == "chat" || (activity == "" && !social);
      if (person == 2) welcome = random.NextDouble() < 0.5;
      if (person == 3 && social) welcome = false;
      return welcome ? 1.0 : -1.0;
    }

    private void Observe(double seconds, double hour, bool here, string activity) {
      bool typing = activity == "doc" || activity == "code";
      senses.IdleOverride = here ? 0 : 600;
      senses.Tick(seconds, typing, activity);
      senses.Cpu = 0; // a carga da máquina de teste não faz parte da pessoa simulada
      context.Hour = hour;
      context.Ctx = activity;
      context.Focus = activity == "code";
      old.Sense(seconds, hour, context.Day == 0 || context.Day == 6, typing, !here, !here,
          activity, false, context.Focus);
      old.Step(seconds, hour, !here, !here, 0.2);
    }

    private void ScoreTransition(Score[] score, int slot, int previous, int current, double[] prediction, double here) {
      double habitual = (frequency[slot,current]+1.0)/(seen[slot]+12.0);
      score[2].Add(Entropy(habitual), Entropy(prediction[SlimeNet.Next+current]));
      bool wasAway = previous == 0, away = current == 0;
      double chance = prediction[wasAway ? SlimeNet.Return : SlimeNet.Leave];
      score[3].Add(Entropy(away ? 1-here : here), Entropy(wasAway != away ? chance : 1-chance));
      frequency[slot,current]++;
      seen[slot]++;
    }

    private void Slot(int day, int slot, SlimeMoment[] moments, Score[] score) {
      bool target = Schedule(day, slot);
      string activity = Activity(slot);
      int transition = target == present ? 0 : 8 + random.Next(16);
      net.Reset();
      int previous = -1, key = 0;
      double[] prediction = null;
      double here = 0;
      byte reaction = 0;
      for (int i = 0; i < Samples; i++) {
        if (i == transition) present = target;
        string current = present ? activity : "";
        DateTime time = Start.AddDays(day).AddMinutes(slot*30).AddSeconds(i*10);
        Observe(10, time.TimeOfDay.TotalHours, present, current);
        var m = new SlimeMoment {Time=time, State=senses.State(old,context), Flags=reaction,
            Situation=(byte)senses.Situation(context)};
        reaction = 0;
        for (int j = 0; j < m.State.Length; j++) m.State[j] = Math.Round(m.State[j]*127)/127.0;
        moments[slot*Samples+i] = m;
        if (previous >= 0) ScoreTransition(score,key,previous,m.Situation,prediction,here);
        prediction = net.Step(m.State);
        previous = m.Situation;
        key = old.Slot;
        here = old.Seen[key] == 0 ? 0.5 : old.Here[key];
        if (!present || current == "meet" || context.Focus) continue;
        if (i == 25 && old.MaySpeak()) {
          old.DeliveredSpeech("simulated", true, -1);
          m.Act = 11;
          m.Flags = 1;
          bool upset = person == 3 || (person == 2 ? random.Next(2) == 0 : current != "chat");
          score[1].Add(Entropy(upset ? 1-old.Talk : old.Talk),
              Entropy(upset ? prediction[SlimeNet.Disturb] : 1-prediction[SlimeNet.Disturb]));
          senses.Mark("fala");
          old.ReactToSpeech("simulated", upset ? "throw" : "pet");
          old.Event(upset ? "throw" : "pet", 8);
          // A reação é observada no próximo momento, sem alterar a previsão atual.
          reaction = upset ? SlimeMoment.Disturbed : SlimeMoment.Welcomed;
        } else if (i % 4 == 0) {
          string action = old.Decide();
          if (action == "rest") m.Act = 10;
          else if (old.LastAct >= 0) {
            m.Act = (byte)old.LastAct;
            m.Reward = Reward(m.Act, current);
            score[0].Add(Square(old.Value(m.Act)-m.Reward), Square(prediction[m.Act]-m.Reward));
            old.Reward(m.Reward);
          }
        }
      }
      // O restante da meia hora mantém o relógio da versão 7.0 em dia.
      for (int sec = Samples*10; sec < 1800; sec += 100)
        Observe(Math.Min(100,1800-sec), slot/2.0+sec/3600.0, present, present ? activity : "");
    }

    private void Train(int day) {
      int eligible = day-Reserved;
      if (eligible < 0) return;
      var data = new List<SlimeMoment[]>();
      for (int i = Math.Max(0,eligible-3); i <= eligible; i++) data.Add(history[i]);
      for (int i = Math.Max(0,day-33); i <= day-30; i++) data.Add(history[i]);
      var options = new TrainOptions { TodayUtc=Start.AddDays(day+1), Seed=day+1 };
      var report = SlimeTrainer.Run(net,data.ToArray(),options,CancellationToken.None);
      if (report.Batches == 0 || report.TimedOut) throw new Exception("Treino noturno incompleto.");
      result.Batches += report.Batches;
    }

    private void CompareDreams() {
      int cutoff = history.Count-Reserved;
      var training = history.GetRange(Math.Max(0,cutoff-4),Math.Min(4,cutoff)).ToArray();
      var plain = new SlimeWorldModel(200+person);
      var dream = new SlimeWorldModel(200+person);
      plain.Train(training,4,CancellationToken.None);
      dream.Train(training,4,CancellationToken.None);
      result.Real = dream.RealTransitions;
      result.Imagined = dream.TrainImagined(plain,training,CancellationToken.None);
      if (result.Imagined*5 > result.Real) throw new Exception("Amostras imaginadas inválidas.");
      for (int day = cutoff; day < history.Count; day++) {
        var moments = history[day];
        for (int i = 1; i < moments.Length; i++) {
          var before = moments[i-1];
          var after = moments[i];
          if (before.Act >= 24 || (after.Time-before.Time).TotalSeconds > 60 || (after.Flags & 2) != 0) continue;
          plain.Predict(before.State,before.Act);
          dream.Predict(before.State,before.Act);
          result.PlainError += Square(plain.Surprise(after.State));
          result.DreamError += Square(dream.Surprise(after.State));
          result.Examples++;
        }
      }
      if (result.Examples == 0 || double.IsNaN(result.PlainError+result.DreamError)) throw new Exception("Validação inválida.");
    }

    internal Result Run(int days) {
      for (int day = 0; day < days; day++) {
        context.Day = (int)Start.AddDays(day).DayOfWeek;
        var score = NewScores();
        var moments = new SlimeMoment[Slots*Samples];
        for (int slot = 0; slot < Slots; slot++) Slot(day,slot,moments,score);
        history.Add(moments);
        if (day > Reserved) {
          if (day == Change) result.BeforeChange = result.Guarded;
          double gain = 0;
          for (int i = 0; i < 4; i++) {
            result.Scores[i].Merge(score[i]);
            if (result.Gate.Rules(i)) {
              result.Protected[i].Merge(score[i]);
              gain += score[i].Difference;
            }
            for (int j = 0; j < score[i].Count; j++)
              result.Gate.Score(i, score[i].Net/score[i].Count, score[i].Old/score[i].Count);
          }
          result.Gate.Advance(Start.AddDays(day+1));
          result.Days++;
          if (person == 4 && day >= Change) {
            wins = gain > 0 ? wins+1 : 0;
            if (wins == 3 && result.Recovered == 0) result.Recovered = day-Change+1;
          }
        }
        Train(day);
      }
      CompareDreams();
      return result;
    }
  }

  public static void Run(int days) {
    var results = new Result[Names.Length];
    Parallel.For(0,Names.Length,i => { results[i] = new Life(i).Run(days); });
    int wins = 0, rawWins = 0;
    for (int i = 0; i < results.Length; i++) {
      var r = results[i];
      Console.WriteLine("Imaginação {0}: {1} reais, {2} imaginados, {3} validações. Erro sem {4:F7}, com {5:F7}.",
          Names[i],r.Real,r.Imagined,r.Examples,Math.Sqrt(r.PlainError/r.Examples),Math.Sqrt(r.DreamError/r.Examples));
      if (r.Mean > 0) rawWins++;
      if (r.Guarded > 0) wins++;
      Console.Write("{0}: rede {1:F4}, com trava {2:F4}, {3} dias, {4} lotes",Names[i],r.Mean,r.Guarded,r.Days,r.Batches);
      foreach (var score in r.Scores) Console.Write(" | {0:F4} ({1})",score.Difference,score.Count);
      Console.Write(" | exemplos com rede");
      foreach (var score in r.Protected) Console.Write(" {0}",score.Count);
      Console.WriteLine();
      if (r.Guarded < 0) throw new Exception("A trava deixou a rotina pior: " + Names[i]);
      if (i == 3 && r.Protected[1].Count != 0) throw new Exception("A trava liberou falas sem evidência.");
    }
    Console.WriteLine("Vitórias: rede {0}/5, com trava {1}/5.",rawWins,wins);
    if (days == 60) Console.WriteLine("Mudança: antes {0:F4}, recuperação em {1} dias.",results[4].BeforeChange,results[4].Recovered);
    if (days == 60 && (wins < 4 || results[4].BeforeChange <= 0 || results[4].Recovered < 1 || results[4].Recovered > 14))
      throw new Exception("Critérios da vida simulada não atingidos.");
  }
}
