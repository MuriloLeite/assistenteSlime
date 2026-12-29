using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Security.Cryptography;
using System.Text;
using System.Threading;

// Somente a cópia do treino passa pela thread de baixa prioridade.
public sealed class SlimeNight {
  private readonly string moments, folder, modelPath, logPath;
  private readonly int seed;
  private readonly Queue<SlimeMoment> recent = new Queue<SlimeMoment>();
  private readonly Stopwatch sinceAdjustment = new Stopwatch();
  private volatile bool running;
  private Thread worker;
  private CancellationTokenSource source;
  private SlimeNet installed;
  private int losses;
  public bool Running { get { return running; } }
  public bool Cancelled { get; private set; }
  public bool RolledBack { get; private set; }
  public DateTime LastDay { get; private set; }
  public string Summary { get; private set; }
  public double AdjustmentMs { get; private set; }
  public SlimeReview Review { get; set; }
  private string question;
  public volatile SlimeWorldModel World;
  public volatile double[] Dream;
  public SlimeLineage Family { get; private set; }
  private string ChildPath { get { return Path.Combine(folder,"filho.bin"); } }
  private string WorldPath { get { return Path.Combine(folder,"mundo.bin"); } }

  public void BeginFamily(int generation, DateTime utc, SlimeNet model) {
    Stop();
    if (running) throw new InvalidOperationException("Aguarde o fim do treino.");
    Directory.CreateDirectory(folder);
    var parent = model ?? new SlimeNet(seed);
    if (File.Exists(ChildPath)) {
      try { Family=SlimeLineage.Load(ChildPath,generation,model); Family.Save(); return; }
      catch (InvalidDataException) { }
      catch (EndOfStreamException) { }
      catch (ArgumentException) { }
    }
    Family=new SlimeLineage(ChildPath,generation,utc,parent,seed,model!=null);
    Family.Save();
  }

  public bool EndFamily(DateTime utc) {
    Stop();
    if (running) throw new InvalidOperationException("Aguarde o fim do treino.");
    if (Family==null) return false;
    bool winner=Family.ChildWins(utc);
    if (winner) {
      Publish(Family.ChildCopy(),CancellationToken.None);
      RolledBack=true;  // a troca exige uma avaliação nova da trava
      recent.Clear();
    }
    File.Delete(ChildPath);
    Family=null;
    return winner;
  }

  public void SaveFamily() {
    if (Family!=null && !running) Family.Save();
  }

  public void ClearFamily() {
    Stop();
    if (running) return;
    Family=null;
    File.Delete(ChildPath);
  }
  private readonly long[] movementSince = new long[SlimeMind.ActionSlots];
  private readonly string[] movementData = new string[SlimeMind.ActionSlots];
  private readonly double[] movementDuration = new double[SlimeMind.ActionSlots];
  public void SetMovement(int slot, long since, string encoded=null, double duration=0) {
    if (running || slot < SlimeMind.FirstMovement || slot >= SlimeMind.ActionSlots)
      throw new InvalidOperationException("Treino em andamento ou posição inválida.");
    movementSince[slot] = since;
    movementData[slot] = encoded;
    movementDuration[slot] = duration;
    if (Family!=null) Family.ClearMovement(slot);
    if (World!=null) DiscardWorld();
    recent.Clear();
  }

  private byte[] WorldIdentity(SlimeNet net) {
    using (var buffer = new MemoryStream())
    using (var writer = new BinaryWriter(buffer))
    using (var hash = SHA256.Create()) {
      writer.Write(net.Save());
      for (int i=SlimeMind.FirstMovement; i<movementSince.Length; i++) {
        writer.Write(movementSince[i]);
        writer.Write(movementData[i] ?? "");
        writer.Write(movementDuration[i]);
      }
      return hash.ComputeHash(buffer.ToArray());
    }
  }

  private void DiscardWorld() {
    World=null;
    try { if (File.Exists(WorldPath)) File.Delete(WorldPath); }
    catch (IOException) { }
    catch (UnauthorizedAccessException) { }
  }

  // Só depois de registrar todos os movimentos e validar a rede atual.
  public void RestoreWorld(SlimeNet net) {
    if (running) throw new InvalidOperationException("Treino em andamento.");
    World=null;
    if (!File.Exists(WorldPath)) return;
    try {
      if (net==null || new FileInfo(WorldPath).Length!=SlimeWorldModel.FileSize) {
        DiscardWorld();
        return;
      }
      World=SlimeWorldModel.Parse(File.ReadAllBytes(WorldPath),WorldIdentity(net));
    } catch (InvalidDataException) { DiscardWorld(); }
      catch (IOException) { }
      catch (UnauthorizedAccessException) { }
  }

  private void PublishWorld(SlimeWorldModel world, SlimeNet net) {
    if (world.RealTransitions==0) return;
    World=world;
    try {
      WriteAtomic(WorldPath,world.Save(WorldIdentity(net)),null,CancellationToken.None);
    } catch (IOException) { Summary += " Modelos disponíveis apenas nesta sessão."; }
      catch (UnauthorizedAccessException) { Summary += " Modelos disponíveis apenas nesta sessão."; }
  }

  private void ResetOldMovements(SlimeNet net, long fileTime) {
    for (int i = SlimeMind.FirstMovement; i < movementSince.Length; i++)
      if (movementSince[i] > fileTime) net.ClearMovement(i);
  }
  private int uneasy;

  public bool TakeUneasy() {
    return Interlocked.Exchange(ref uneasy, 0) != 0;
  }

  public void Wake() {
    if (running) source.Cancel();
    Dream = null;
  }

  public SlimeNight(string moments, string folder, int seed) {
    this.moments = moments;
    this.folder = folder;
    this.seed = seed;
    modelPath = Path.Combine(folder, "atual.bin");
    logPath = Path.Combine(folder, "noite.txt");
    Summary = "Ainda não houve treino noturno.";
    if (File.Exists(logPath)) {
      try {
        string[] lines = File.ReadAllLines(logPath);
        DateTime date;
        int count;
        if (lines.Length == 3 && DateTime.TryParseExact(lines[0], "yyyy-MM-dd", CultureInfo.InvariantCulture,
            DateTimeStyles.AssumeUniversal | DateTimeStyles.AdjustToUniversal, out date) &&
            int.TryParse(lines[1], out count) && count >= 0 && count <= 2) {
          LastDay = date;
          losses = count;
          Summary = lines[2];
        }
      } catch (IOException) { Summary = "Não consegui ler o registro da última noite."; }
        catch (UnauthorizedAccessException) { Summary = "Sem acesso ao registro da última noite."; }
    }
  }

  public void Tick(DateTime utc, double idleSeconds, bool onPower) {
    if (!(idleSeconds >= 600) || !onPower) {
      Wake();
      return;
    }
    if (running || LastDay >= utc.Date || installed != null) return;
    if (source != null) source.Dispose();
    source = new CancellationTokenSource();
    Cancelled = false;
    RolledBack = false;
    question=Review==null ? "" : Review.ReviewIdle(utc);
    running = true;
    worker = new Thread(() => Work(utc.Date, source.Token));
    worker.IsBackground = true;
    worker.Priority = ThreadPriority.BelowNormal;
    worker.Start();
  }

  public void Stop() {
    if (running) {
      source.Cancel();
      worker.Join(1000);
    }
  }

  public SlimeNet TakeInstalled() {
    if (running) return null;
    SlimeNet result = installed;
    installed = null;
    return result;
  }

  internal static void WriteAtomic(string path, byte[] data, string backup, CancellationToken stop) {
    string temp = path + "." + Guid.NewGuid().ToString("N") + ".tmp";
    try {
      using (var file = new FileStream(temp, FileMode.CreateNew, FileAccess.Write, FileShare.None)) {
        file.Write(data, 0, data.Length);
        file.Flush(true);
      }
      stop.ThrowIfCancellationRequested();
      if (File.Exists(path)) File.Replace(temp, path, backup);
      else File.Move(temp, path);
    } finally {
      File.Delete(temp);
    }
  }

  private void Finish(DateTime date, string status) {
    if (!String.IsNullOrEmpty(question)) status+=" "+question;
    Directory.CreateDirectory(folder);
    string label = date.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture);
    string message = label + " · " + status;
    WriteAtomic(logPath, Encoding.UTF8.GetBytes(label + "\n" + losses + "\n" + message), null, CancellationToken.None);
    Summary = message;
    LastDay = date;
  }

  private string[] Archives() {
    string[] files = Directory.GetFiles(folder, "anterior-*.bin");
    Array.Sort(files, StringComparer.Ordinal);
    return files;
  }

  private void Publish(SlimeNet net, CancellationToken stop) {
    Directory.CreateDirectory(folder);
    string backup = Path.Combine(folder, "anterior-" + DateTime.UtcNow.Ticks.ToString("D19", CultureInfo.InvariantCulture) + ".bin");
    byte[] data = net.Save();
    stop.ThrowIfCancellationRequested();
    WriteAtomic(modelPath, data, backup, stop);
    DiscardWorld();
    installed = net;
    string[] files = Archives();
    for (int i = 0; i < files.Length-5; i++) File.Delete(files[i]);
  }

  private bool Restore(CancellationToken stop) {
    string[] files = Archives();
    for (int i = files.Length-1; i >= 0; i--) {
      byte[] data = File.ReadAllBytes(files[i]);
      SlimeNet previous;
      try { previous = SlimeNet.Parse(data); }
      catch (InvalidDataException) { continue; }
      ResetOldMovements(previous, File.GetLastWriteTimeUtc(files[i]).Ticks);
      data = previous.Save();
      stop.ThrowIfCancellationRequested();
      WriteAtomic(modelPath, data, null, stop);
      DiscardWorld();
      installed = previous;
      File.Delete(files[i]);
      return true;
    }
    return false;
  }

  // Sete dias fora do treino. As janelas do mesmo dia não são réplicas
  // independentes. Este teste compara erro, sem autorizar novas cabeças.
  public static bool ClearImprovement(double[] dailyGain) {
    if (dailyGain==null || dailyGain.Length!=7) return false;
    double sum=0;
    foreach (double value in dailyGain) {
      if (double.IsNaN(value) || double.IsInfinity(value)) return false;
      sum+=value;
    }
    double mean=sum/7, variation=0;
    foreach (double value in dailyGain) variation+=(value-mean)*(value-mean);
    return mean-2.447*Math.Sqrt(variation/42)>0;
  }
  internal void CheckCandidate(DateTime date, SlimeNet candidate, double baseline, double score,
                               CancellationToken stop, string detail) {
    stop.ThrowIfCancellationRequested();
    if (score == baseline) {
      losses=0;
      Finish(date,"Empate na validação. Mantive a rede atual. "+detail);
      return;
    }
    if (score < baseline) {
      Publish(candidate, stop);
      losses = 0;
      uneasy = 0;
      Finish(date, "Rede aprovada. " + detail);
      return;
    }
    uneasy = 1;
    if (losses >= 2) {
      bool restored = Restore(stop);
      RolledBack = restored;
      losses = 0;
      Finish(date, (restored ? "Três noites piores. Voltei à rede anterior. " :
          "Três noites piores. Mantive a rede atual, sem versão anterior disponível. ") + detail);
    } else {
      losses++;
      Finish(date, "Mantive a rede atual. Noites piores seguidas: " + losses + " de 3. " + detail);
    }
  }

  private void Work(DateTime date, CancellationToken stop) {
    var clock = Stopwatch.StartNew();
    try {
      var train = new List<SlimeMoment[]>();
      var validation = new List<SlimeMoment[]>();
      int consolidated=0;
      if (Directory.Exists(moments)) {
        string[] files = Directory.GetFiles(moments, "*.bin");
        Array.Sort(files, StringComparer.Ordinal);
        foreach (string file in files) {
          stop.ThrowIfCancellationRequested();
          DateTime day;
          if (!DateTime.TryParseExact(Path.GetFileNameWithoutExtension(file), "yyyy-MM-dd",
              CultureInfo.InvariantCulture, DateTimeStyles.None, out day) || day >= date) continue;
          SlimeMoment[] values = SlimeMoments.Read(file);
          if (values.Length>0 && (values[0].Flags&8)!=0) {
            if (SlimeMoments.CheckedSummary(file,values).Length>0) consolidated++;
            continue;
          }
          if (values.Length < 2) continue;
          foreach (SlimeMoment m in values) {
            if (m.Time.Date != day || m.Situation >= 12) throw new InvalidDataException("Dia inválido.");
            if (m.Decisions!=null)
              m.Decisions.RemoveAll(d=>d.Act>=SlimeMind.FirstMovement &&
                (movementSince[d.Act]==0 || movementSince[d.Act]!=d.Revision || d.SelectedUtc.Ticks<d.Revision));
            if (m.Act >= SlimeMind.FirstMovement && m.Act < SlimeMind.ActionSlots &&
                (movementSince[m.Act] == 0 || m.Time.Ticks < movementSince[m.Act])) {
              m.Act = 255;
              m.Reward = double.NaN;
            }
          }
          train.Add(values);
        }
      }
      // Os sete dias mais recentes com registro, seguidos ou não: PC desligado não trava o treino.
      int cut = Math.Max(0, train.Count-7);
      validation = train.GetRange(cut, train.Count-cut);
      train.RemoveRange(cut, validation.Count);
      stop.ThrowIfCancellationRequested();
      if (train.Count == 0 || validation.Count != 7) {
        Finish(date, "Aguardando histórico. Preciso de sete dias com registro para comparar e de pelo menos um anterior para treinar.");
        return;
      }
      SlimeNet original = File.Exists(modelPath) ? SlimeNet.Parse(File.ReadAllBytes(modelPath)) : new SlimeNet(seed);
      ResetOldMovements(original, File.Exists(modelPath) ? File.GetLastWriteTimeUtc(modelPath).Ticks : 0);
      SlimeNet candidate = SlimeNet.Parse(original.Save());
      TimeSpan limit = TimeSpan.FromMinutes(10);
      var options = new TrainOptions {TodayUtc=date, Seed=seed, TimeLimit=limit-clock.Elapsed};
      options.Replay = m => Dream = new[] {m.State[0],m.State[1],0.0,0.0};
      if (options.TimeLimit <= TimeSpan.Zero) throw new TimeoutException();
      var report = SlimeTrainer.Run(candidate,train.ToArray(),options,stop);
      stop.ThrowIfCancellationRequested();
      if (report.TimedOut) throw new TimeoutException();
      if (report.Batches == 0) {
        Finish(date, "Sem exemplos de treino.");
        return;
      }
      SlimeNet childOriginal=null, childCandidate=null;
      if (Family!=null) {
        childOriginal=Family.ChildCopy();
        childCandidate=SlimeNet.Parse(childOriginal.Save());
        options.Seed=Family.TrainingSeed;
        options.TimeLimit=limit-clock.Elapsed;
        if (options.TimeLimit<=TimeSpan.Zero) throw new TimeoutException();
        var childReport=SlimeTrainer.Run(childCandidate,train.ToArray(),options,stop);
        stop.ThrowIfCancellationRequested();
        if (childReport.TimedOut) throw new TimeoutException();
      }
      var windows = new List<SlimeTrainer.Window>();
      SlimeTrainer.Split(validation.ToArray(), date.AddDays(7), windows, new List<SlimeTrainer.Window>(),
          () => stop.IsCancellationRequested || clock.Elapsed >= limit);
      var old = new SlimeNet.Batch(original);
      var next = new SlimeNet.Batch(candidate);
      var childOld=childOriginal==null ? null : new SlimeNet.Batch(childOriginal);
      var childNext=childCandidate==null ? null : new SlimeNet.Batch(childCandidate);
      double childBaseline=0, childScore=0;
      double baseline = 0, score = 0;
      int count = 0;
      var dailyGain=new double[validation.Count];
      var dailyCount=new int[validation.Count];
      foreach (var window in windows) {
        stop.ThrowIfCancellationRequested();
        if (clock.Elapsed >= limit) throw new TimeoutException();
        var replay = window.Day[window.Start];
        if (window.Count > 1) {
          var actual = window.Day[window.Start+1];
          double surprise = 0;
          SlimeMoment source;
          if (World != null && SlimeMoment.Transition(replay,actual,out source)) {
            World.Predict(source.State,source.Act);
            surprise = World.Surprise(actual.State);
          }
          Dream = new[] {replay.State[0],replay.State[1],surprise,0.0};
        }
        double previousLoss=old.Evaluate(window);
        double candidateLoss=next.Evaluate(window);
        baseline+=previousLoss;
        score+=candidateLoss;
        int day=validation.IndexOf(window.Day);
        dailyGain[day]+=previousLoss-candidateLoss;
        dailyCount[day]+=window.Count;
        if (childOld!=null) {
          childBaseline+=childOld.Evaluate(window);
          childScore+=childNext.Evaluate(window);
        }
        count += window.Count;
      }
      stop.ThrowIfCancellationRequested();
      if (clock.Elapsed >= limit) throw new TimeoutException();
      if (count == 0 || double.IsNaN(score+baseline) || double.IsInfinity(score+baseline))
        throw new InvalidDataException("Validação inválida.");
      for (int i=0;i<dailyGain.Length;i++)
        dailyGain[i]=dailyCount[i]>0 ? dailyGain[i]/dailyCount[i] : double.NaN;
      if (score<baseline && !ClearImprovement(dailyGain)) {
        Finish(date,"Resultado inconclusivo em sete dias. Mantive a rede atual.");
        return;
      }
      SlimeWorldModel world = null;
      if (score < baseline && clock.Elapsed < limit) {
        world = new SlimeWorldModel(seed);
        var recentDays = train.GetRange(Math.Max(0,train.Count-4), Math.Min(4,train.Count));
        using (var budget = CancellationTokenSource.CreateLinkedTokenSource(stop)) {
          budget.CancelAfter(limit-clock.Elapsed);
          var history = recentDays.ToArray();
          world.Train(history,4,budget.Token);
          if (world.RealTransitions==0) world=null;
          else world = world.ValidateImagination(history,validation.ToArray(),budget.Token,frame => Dream = frame);
        }
        stop.ThrowIfCancellationRequested();
      }
      candidate.Reset();
      string detail = String.Format(CultureInfo.GetCultureInfo("pt-BR"),
          "{0} em {1:N2} s. Erro médio em sete dias: {2:N4} → {3:N4}.",
          report.Batches == 1 ? "1 lote" : report.Batches + " lotes", clock.Elapsed.TotalSeconds, baseline/count, score/count);
      if (world != null)
        detail += world.ImaginedTransitions > 0 ? " Imaginação aprovada: " + world.ImaginedTransitions + " passos." :
                                                   " Mantive apenas os momentos reais.";
      if (consolidated>0) detail+=" Dias consolidados fora do treino: "+consolidated+".";
      CheckCandidate(date, candidate, baseline, score, stop, detail);
      if (Family!=null) {
        bool improves=childScore<=childBaseline && !double.IsInfinity(childScore);
        Family.Install(installed, improves ? childCandidate : null, installed!=null);
      }
      if (world!=null) PublishWorld(world,candidate);
    } catch (OperationCanceledException) {
      Cancelled = true;
      Summary = "Treino interrompido. A rede continua como estava.";
    } catch (TimeoutException) {
      Summary = "Limite de dez minutos atingido. Mantive a rede atual.";
      LastDay = date;
    } catch (Exception) {
      Summary = "Não consegui concluir o treino. Confira os arquivos de momentos e da rede.";
      LastDay = date;
    } finally {
      Dream = null;
      running = false;
    }
  }

  public void Observe(SlimeMoment moment) {
    if (Family!=null && !running) Family.Observe(moment);
    if ((moment.Flags & 2) != 0 || (recent.Count > 0 && moment.Time.Date!=recent.Peek().Time.Date))
      recent.Clear();
    if (recent.Count>0 && !recent.ToArray()[recent.Count-1].Consecutive(moment)) recent.Clear();
    if (recent.Count == SlimeMoment.ContextLength) recent.Dequeue();
    recent.Enqueue(moment);
  }

  public bool Adjust(SlimeInstinct instinct) {
    if (running || instinct == null || !instinct.HasModel || recent.Count < 2 ||
        (sinceAdjustment.IsRunning && sinceAdjustment.Elapsed.TotalSeconds < 60)) return false;
    sinceAdjustment.Restart();
    bool applied = instinct.net.AdjustHeads(recent.ToArray(), sinceAdjustment);
    AdjustmentMs = sinceAdjustment.Elapsed.TotalMilliseconds;
    if (applied && Family!=null) Family.Install(instinct.net,null,false);
    return applied;
  }
}

public sealed partial class SlimeNet {
  // Ajuste transitório da saída. O treino noturno lê a versão validada do disco.
  internal bool AdjustHeads(SlimeMoment[] moments, Stopwatch clock) {
    int start = moments.Length-1;
    while (start>0 && moments[start-1].Consecutive(moments[start])) start--;
    int count = moments.Length-start;
    if (count < 2) return false;
    var window = new SlimeTrainer.Window { Day=moments, Start=start, Count=count, End=moments.Length };
    var scratch = (double[])memory.Clone();
    var gradient = new double[Outputs*Head];
    var error = new double[Outputs];
    try {
      Reset();
      for (int i = start; i < moments.Length; i++) {
        if (clock.ElapsedMilliseconds >= 45) return false;
        Forward(moments[i].State, step);
        Batch.Loss(window, i, step.Output, error);
        for (int k = 0; k < Outputs; k++) {
          if (error[k] == 0) continue;
          int offset = k*Head;
          for (int j = 0; j < Units; j++) gradient[offset+j] += error[k]*memory[j];
          gradient[offset+Units] += error[k];
        }
      }
      if (clock.ElapsedMilliseconds >= 45) return false;
      for (int i = 0; i < gradient.Length; i++)
        weights[3*Gate+i] -= 0.0001 * Math.Max(-1.0, Math.Min(1.0, gradient[i]/count));
      return true;
    } finally { Array.Copy(scratch, memory, Units); }
  }
}
