using System;
using System.Collections.Generic;
using System.Threading;
using System.Threading.Tasks;

// Uma história por pessoa. As duas previsões são feitas antes de revelar o resultado.
public static class SlimeLives {
  private static readonly string[] Names = { "fixo", "noturno", "caótico", "odeia falas", "mudança" };
  private static readonly DateTime DefaultStart = new DateTime(2026, 1, 5, 0, 0, 0, DateTimeKind.Utc);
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
    internal byte[] Weights;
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

    private readonly DateTime Start;
    private readonly Random reactions;

    internal Life(int person,int individualSeed,int environmentSeed,int? policySeed,DateTime start) {
      this.person = person;
      Start = start;
      random = new Random(environmentSeed+person);
      // A agenda externa independe de quantas vezes a política resolveu falar.
      if (policySeed.HasValue) reactions = new Random((environmentSeed+person)^0x7153);
      old = new SlimeMind(individualSeed+person,policySeed+person);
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

    private double Reward(int act, string activity, bool welcomeAtSample) {
      bool social = act == 2 || act == 3 || act == 4;
      bool welcome = activity == "chat" || (activity == "" && !social);
      if (person == 2) welcome = reactions == null ? random.NextDouble() < 0.5 : welcomeAtSample;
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
      bool upsetAtSlot = reactions != null && reactions.Next(2) == 0;
      bool target = Schedule(day, slot);
      string activity = Activity(slot);
      int transition = target == present ? 0 : 8 + random.Next(16);
      net.Reset();
      int previous = -1, key = 0;
      double[] prediction = null;
      double here = 0;
      byte reaction = 0;
      for (int i = 0; i < Samples; i++) {
        bool welcomeAtSample = reactions != null && reactions.NextDouble() < 0.5;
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
          string delivery="simulated-"+time.Ticks;
          old.DeliveredSpeech(delivery, true, -1);
          if (old.SpeechId!=delivery) throw new Exception("Fala simulada sem entrega confirmada.");
          m.Act = 11;
          m.Flags = 1;
          bool upset = person == 3 || (person == 2 ? (reactions == null ? random.Next(2) == 0 : upsetAtSlot) : current != "chat");
          score[1].Add(Entropy(upset ? 1-old.Talk : old.Talk),
              Entropy(upset ? prediction[SlimeNet.Disturb] : 1-prediction[SlimeNet.Disturb]));
          senses.Mark("fala");
          if (!old.ReactToSpeech(delivery, upset ? "throw" : "pet"))
            throw new Exception("Reação sem entrega correspondente.");
          old.Event(upset ? "throw" : "pet", 8);
          // A reação é observada no próximo momento, sem alterar a previsão atual.
          reaction = upset ? SlimeMoment.Disturbed : SlimeMoment.Welcomed;
        } else if (i % 4 == 0) {
          string action = old.Decide();
          if (action == "rest") m.Act = 10;
          else if (old.LastAct >= 0) {
            m.Act = (byte)old.LastAct;
            m.Reward = Reward(m.Act, current, welcomeAtSample);
            score[0].Add(Square(old.Value(m.Act)-m.Reward), Square(prediction[m.Act]-m.Reward));
            old.Reward(m.Reward);
          }
        }
      }
      // O restante da meia hora mantém o relógio da versão 7.0 em dia.
      for (int sec = Samples*10; sec < 1800; sec += 100)
        Observe(Math.Min(100,1800-sec), Start.AddDays(day).AddMinutes(slot*30).AddSeconds(sec).TimeOfDay.TotalHours,
                present, present ? activity : "");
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
      result.Weights=net.Save();
      return result;
    }
  }

  // A agenda é gerada antes da primeira escolha. Nenhum mundo usa o
  // gerador de outro agente, nem descobre o resultado de uma ação omitida.
  private sealed class Opportunity {
    internal DateTime Time;
    internal string Activity;
    internal bool Present, Welcome, Upset;
  }
  private static Opportunity[] Agenda(int person,DateTime start,int seed) {
    var random=new Random(seed);
    var responses=new Random(seed^0x7153);
    var agenda=new Opportunity[7*Slots];
    for (int i=0;i<agenda.Length;i++) {
      int slot=i%Slots;
      bool present=person==2 ? random.NextDouble()<.48 : person==1 || person==4 ?
        slot>=40 || slot<8 : slot>=16 && slot<32;
      string activity=person==2 ? new[]{"code","doc","meet","chat","video",""}[random.Next(6)] :
        slot%8==3 ? "meet" : slot%4==2 ? "chat" : slot%4==1 ? "doc" : "code";
      agenda[i]=new Opportunity { Time=start.AddMinutes(i*30), Present=present,
        Activity=present ? activity : "", Welcome=responses.Next(2)==0, Upset=responses.Next(2)==0 };
    }
    return agenda;
  }
  private sealed class PolicyResult {
    internal int Offered, Actions, Speech, Blocked, Violations, Pauses;
    internal readonly int[] Available=new int[4], Applied=new int[4], Decisive=new int[4];
    internal readonly int[] Critical=new int[7];
    internal double Benefit;
    internal int Steps, AnyCritical;
    internal double Primary { get { return Offered==0 ? 0 : Benefit/Offered; } }
    internal void Merge(PolicyResult other) {
      Offered+=other.Offered; Actions+=other.Actions; Speech+=other.Speech;
      Blocked+=other.Blocked; Violations+=other.Violations; Pauses+=other.Pauses;
      Benefit+=other.Benefit; Steps+=other.Steps; AnyCritical+=other.AnyCritical;
      for (int h=0;h<4;h++) {
        Available[h]+=other.Available[h]; Applied[h]+=other.Applied[h]; Decisive[h]+=other.Decisive[h];
      }
      for (int k=0;k<7;k++) Critical[k]+=other.Critical[k];
    }
  }

  private sealed class PolicyWorld {
    readonly int person, mask;
    readonly SlimeMind mind;
    readonly SlimeSenses senses=new SlimeSenses();
    readonly SlimeContext context=new SlimeContext { SeeWindow=true, SeeTyping=true, Battery=1, OnPower=true };
    readonly SlimeNet net;
    readonly SlimeGate gate;
    readonly PolicyResult result=new PolicyResult();
    double[] forecast;
    bool compared, decisive;
    internal PolicyWorld(int person,int individual,int policy,int mask,byte[] weights,string gateState) {
      this.person=person;
      this.mask=mask;
      mind=new SlimeMind(individual,policy);
      net=SlimeNet.Parse(weights);
      gate=SlimeGate.Parse(gateState);
      mind.DecisionObserved=(action,used,changed)=>{ compared=used; decisive=changed; };
    }
    bool Enabled(int head) { return mask==16 ? gate.Candidate(head) : (mask&(1<<head))!=0 && gate.Rules(head); }
    double Hint(int index) {
      int head=index<24 ? 0 : index==24 ? 1 : index<37 ? 2 : 3;
      return Enabled(head) ? forecast[index] : double.NaN;
    }
    void Step(Opportunity eventAt,int seconds,int offset) {
      DateTime time=eventAt.Time.AddSeconds(offset);
      bool present=eventAt.Present;
      string activity=eventAt.Activity;
      bool typing=activity=="doc" || activity=="code";
      senses.IdleOverride=present ? 0 : 600;
      senses.Tick(seconds,typing,activity);
      senses.Cpu=0;
      context.Day=(int)time.DayOfWeek;
      context.Hour=time.TimeOfDay.TotalHours;
      context.Ctx=activity;
      context.Focus=activity=="code";
      mind.Sense(seconds,context.Hour,context.Day==0 || context.Day==6,typing,!present,!present,activity,false,context.Focus);
      mind.Step(seconds,context.Hour,!present,!present,.2);
      result.Steps+=seconds;
      bool critical=false;
      for (int k=0;k<7;k++) if (mind.X[k]>.8) { result.Critical[k]+=seconds; critical=true; }
      if (critical) result.AnyCritical+=seconds;
    }
    void Slot(Opportunity at) {
      net.Reset();
      mind.Hint=null;
      Step(at,10,0);
      forecast=net.Step(senses.State(mind,context));
      mind.Hint=Hint;
      Step(at,10,10);
      bool present=at.Present;
      string activity=at.Activity;
      bool blocked=!present || activity=="meet" || activity=="video" || activity=="code" || activity=="doc";
      result.Available[3]++;
      if (Enabled(3)) {
        result.Applied[3]++;
        int half=(int)(context.Hour*2)%48;
        int key=(context.Day==0 || context.Day==6 ? 48 : 0)+half;
        if (mind.Expecting!=mind.Usual(key)) result.Decisive[3]++;
      }
      if (blocked) {
        result.Blocked++;
        if (mind.CanContact(SlimeMind.Contact.Speech)) result.Violations++;
      }
      else {
        result.Offered++;
        result.Available[0]++;
        compared=decisive=false;
        string action=mind.Decide();
        if (compared) result.Applied[0]++;
        if (decisive) result.Decisive[0]++;
        if (action=="rest" || action=="sneeze") result.Pauses++;
        else {
          int act=mind.LastAct;
          bool social=act==2 || act==3 || act==4;
          bool welcome=person==2 ? at.Welcome : activity=="chat" || (activity=="" && !social);
          if (person==3 && social) welcome=false;
          double reward=welcome ? 1 : -1;
          mind.Reward(reward);
          mind.FinishEffect(false);
          result.Actions++;
          result.Benefit+=reward;
        }
        result.Available[1]++;
        result.Available[2]++;
        bool allowed=mind.MaySpeak();
        bool withoutForecast=mind.SpeechEligible();
        bool noisy=Enabled(1) && forecast[24]>.5;
        bool predictedBusy=mind.PredictedSituation==2 || mind.PredictedSituation==3;
        if (Enabled(1) && withoutForecast) {
          result.Applied[1]++;
          if (noisy && !predictedBusy && !allowed && withoutForecast) result.Decisive[1]++;
        }
        if (Enabled(2) && withoutForecast) {
          result.Applied[2]++;
          if (predictedBusy && !noisy && !allowed && withoutForecast) result.Decisive[2]++;
        }
        if (allowed) {
          string id=at.Time.Ticks.ToString();
          mind.DeliveredSpeech(id,true,-1);
          bool upset=person==3 || (person==2 ? at.Upset : activity!="chat");
          if (!mind.ReactToSpeech(id,upset ? "dismiss" : "pet")) throw new Exception("Reação sem entrega.");
          result.Speech++;
          result.Benefit+=upset ? -1 : 1;
        }
      }
      for (int sec=20;sec<1800;sec+=100) Step(at,Math.Min(100,1800-sec),sec);
    }
    internal PolicyResult Run(Opportunity[] agenda) {
      foreach (Opportunity at in agenda) Slot(at);
      return result;
    }
  }

  private static double[] Interval(double[] pairs,int seed) {
    var rng=new Random(seed);
    var samples=new double[4000];
    for (int i=0;i<samples.Length;i++) {
      double sum=0;
      for (int j=0;j<pairs.Length;j++) sum+=pairs[rng.Next(pairs.Length)];
      samples[i]=sum/pairs.Length;
    }
    Array.Sort(samples);
    return new[]{samples[100],samples[3899]};
  }
  private static void ComparePolicies(int person,Result trained,int trials,int individual,int environment,int policy,DateTime start) {
    int[] masks={0,1,2,4,8,15,16};
    var totals=new PolicyResult[masks.Length];
    var deltas=new double[masks.Length][];
    for (int i=0;i<masks.Length;i++) { totals[i]=new PolicyResult(); deltas[i]=new double[trials]; }
    var deprivation=new double[8][];
    for (int k=0;k<8;k++) deprivation[k]=new double[trials];
    var pairs=new PolicyResult[trials][];
    string gateState=trained.Gate.Save();
    Parallel.For(0,trials,t=>{
      var agenda=Agenda(person,start,environment+10000+person*1000+t);
      pairs[t]=new PolicyResult[masks.Length];
      for (int i=0;i<masks.Length;i++) {
        var world=new PolicyWorld(person,individual+10000+person*1000+t,policy+10000+person*1000+t,
                                  masks[i],trained.Weights,gateState);
        pairs[t][i]=world.Run(agenda);
      }
    });
    for (int t=0;t<trials;t++) {
      var control=pairs[t][0];
      for (int i=0;i<masks.Length;i++) {
        var r=pairs[t][i];
        if (r.Offered!=control.Offered || r.Steps!=control.Steps || r.Violations!=0) throw new Exception("Agenda ou permissão inválida.");
        totals[i].Merge(r);
        deltas[i][t]=r.Primary-(i==6 ? pairs[t][5].Primary : control.Primary);
      }
      for (int k=0;k<7;k++) deprivation[k][t]=100.0*(pairs[t][6].Critical[k]-pairs[t][5].Critical[k])/control.Steps;
      deprivation[7][t]=100.0*(pairs[t][6].AnyCritical-pairs[t][5].AnyCritical)/control.Steps;
    }
    Console.WriteLine("Políticas {0} · {1} pares · oportunidades {2} · candidata 16 contra vigente 15",Names[person],trials,totals[0].Offered);
    for (int i=0;i<masks.Length;i++) {
      PolicyResult r=totals[i];
      double[] range=Interval(deltas[i],person*100+i);
      double mean=0;
      foreach (double value in deltas[i]) mean+=value/trials;
      Console.WriteLine("  máscara {0}: ganho {1:F5} IC95 [{2:F5},{3:F5}] atos {4} falas {5} pausas {6}",
          masks[i],mean,range[0],range[1],r.Actions,r.Speech,r.Pauses);
      if (i>0) {
        for (int h=0;h<4;h++) if (i==h+1 || i>=5)
          Console.WriteLine("  cabeça {0}: disponíveis {1}, aplicados {2}, decisivos {3}",h,r.Available[h],r.Applied[h],r.Decisive[h]);
      }
    }
    bool clear=trials>=30 && Interval(deltas[6],person*100+6)[0]>0;
    for (int k=0;k<8;k++) {
      double[] range=Interval(deprivation[k],person*1000+k);
      if (range[1]>=1) clear=false;
      Console.WriteLine("  {0}: IC95 [{1:F4},{2:F4}] pp",k==7 ? "qualquer necessidade" : "necessidade "+k,range[0],range[1]);
    }
    Console.WriteLine("  Evidência comportamental: "+(clear ? "favorável" : "insuficiente")+". Apenas simulação.");
  }
  public static void Run(int days) {
    Run(days,57,173,null,DefaultStart);
  }

  public static void Run(int days,int individualSeed,int environmentSeed,int? policySeed,DateTime start) {
    Run(days,individualSeed,environmentSeed,policySeed,start,1);
  }
  public static void Run(int days,int individualSeed,int environmentSeed,int? policySeed,DateTime start,int trials) {
    start=DateTime.SpecifyKind(start.Date,DateTimeKind.Utc);
    var results = new Result[Names.Length];
    Parallel.For(0,Names.Length,i => {
      results[i] = new Life(i,individualSeed,environmentSeed,policySeed,start).Run(days);
    });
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
    if (trials>0) for (int i=0;i<results.Length;i++)
      ComparePolicies(i,results[i],trials,individualSeed,environmentSeed,policySeed??7001,start.AddDays(days));
  }
}
