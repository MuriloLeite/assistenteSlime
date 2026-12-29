using System;
using System.Threading;
using System.IO;
using System.Security.Cryptography;

// Cinco regressões independentes. A surpresa mede o erro observado, a curiosidade mede a discordância.
public sealed class SlimeWorldModel {
  public const int Inputs = 72, Hidden = 70, Outputs = 49, Models = 5;
  public const int Parameters = (Inputs+1)*Hidden + (Hidden+1)*Outputs;
  private const int Offset = (Inputs+1)*Hidden;
  private const int Magic = 0x4F444E4D; // MNDO
  private const int Version = 1, Digest = 32;
  private const int Payload = 9*sizeof(int) + Digest + Models*Parameters*sizeof(double);
  internal const int FileSize = Payload + Digest;
  private readonly double[][] weights = new double[Models][];
  private readonly Random random;
  private double[] previous;
  public int RealTransitions { get; private set; }
  public int ImaginedTransitions { get; private set; }

  public SlimeWorldModel(int seed) {
    random = new Random(seed);
    for (int m = 0; m < Models; m++) {
      weights[m] = new double[Parameters];
      for (int i = 0; i < Parameters; i++) weights[m][i] = (random.NextDouble()*2-1)*0.12;
    }
  }

  private SlimeWorldModel(SlimeWorldModel source) {
    random = new Random(0);
    RealTransitions = source.RealTransitions;
    for (int i = 0; i < Models; i++) weights[i] = (double[])source.weights[i].Clone();
  }

  internal byte[] Save(byte[] identity) {
    if (identity.Length != Digest || RealTransitions <= 0 || ImaginedTransitions > RealTransitions/5)
      throw new InvalidDataException("Modelos sem treino válido.");
    var bytes = new byte[FileSize];
    using (var writer = new BinaryWriter(new MemoryStream(bytes))) {
      writer.Write(Magic);
      writer.Write(Version);
      writer.Write((int)SlimeMoments.Version);
      writer.Write(Inputs);
      writer.Write(Hidden);
      writer.Write(Outputs);
      writer.Write(Models);
      writer.Write(RealTransitions);
      writer.Write(ImaginedTransitions);
      writer.Write(identity);
      foreach (var model in weights) foreach (double value in model) writer.Write(value);
    }
    using (var hash = SHA256.Create())
      Buffer.BlockCopy(hash.ComputeHash(bytes,0,Payload),0,bytes,Payload,Digest);
    return bytes;
  }

  internal static SlimeWorldModel Parse(byte[] bytes, byte[] identity) {
    if (bytes.Length != FileSize || identity.Length != Digest) throw new InvalidDataException("Tamanho inválido.");
    using (var hash = SHA256.Create()) {
      byte[] checksum = hash.ComputeHash(bytes,0,Payload);
      for (int i=0; i<Digest; i++)
        if (checksum[i] != bytes[Payload+i]) throw new InvalidDataException("Modelos alterados.");
    }
    using (var reader = new BinaryReader(new MemoryStream(bytes,false))) {
      if (reader.ReadInt32()!=Magic || reader.ReadInt32()!=Version || reader.ReadInt32()!=SlimeMoments.Version ||
          reader.ReadInt32()!=Inputs || reader.ReadInt32()!=Hidden || reader.ReadInt32()!=Outputs || reader.ReadInt32()!=Models)
        throw new InvalidDataException("Formato dos modelos incompatível.");
      int real = reader.ReadInt32(), imagined = reader.ReadInt32();
      if (real<=0 || imagined<0 || imagined>real/5) throw new InvalidDataException("Contagem inválida.");
      for (int i=0; i<Digest; i++)
        if (reader.ReadByte()!=identity[i]) throw new InvalidDataException("Rede ou movimentos incompatíveis.");
      var result = new SlimeWorldModel(0) { RealTransitions=real, ImaginedTransitions=imagined };
      foreach (var model in result.weights) {
        for (int i=0; i<model.Length; i++) {
          double value = reader.ReadDouble();
          if (double.IsNaN(value) || double.IsInfinity(value)) throw new InvalidDataException("Peso inválido.");
          model[i]=value;
        }
      }
      return result;
    }
  }

  private static void Validate(double[] state, int act) {
    if (state == null || state.Length != 48 || act < 0 || act >= 24) throw new ArgumentException("Estado ou ato inválido.");
    foreach (double x in state) if (double.IsNaN(x) || double.IsInfinity(x)) throw new ArgumentException("Estado inválido.");
  }

  private static void Forward(double[] w, double[] state, int act, double[] hidden, double[] result) {
    for (int i = 0; i < Hidden; i++) {
      int pos = i*(Inputs+1);
      double value = w[pos+Inputs]+w[pos+48+act];
      for (int j = 0; j < 48; j++) value += w[pos+j]*state[j];
      hidden[i] = Math.Tanh(value);
    }
    for (int i = 0; i < Outputs; i++) {
      int pos = Offset+i*(Hidden+1);
      double value = w[pos+Hidden];
      for (int j = 0; j < Hidden; j++) value += w[pos+j]*hidden[j];
      result[i] = Math.Tanh(value);
    }
  }

  public sealed class Observation {
    public double Novelty, Expected, Spread;
    public int Channel;
  }
  // Consulta os mesmos modelos uma vez e preserva a previsão usada por Surprise.
  public Observation Forecast(double[] state, int act, int channel) {
    if (channel < -1 || channel >= Outputs) throw new ArgumentOutOfRangeException("channel");
    var observation = new Observation { Channel=channel };
    double disagreement;
    Estimate(state,act,out disagreement,observation);
    observation.Novelty=disagreement;
    return observation;
  }
  private double[] Estimate(double[] state, int act, out double disagreement, Observation target=null) {
    Validate(state,act);
    var mean = new double[Outputs];
    var hidden = new double[Hidden];
    var result = new double[Outputs];
    double variance = 0;
    for (int m = 0; m < Models; m++) {
      Forward(weights[m],state,act,hidden,result);
      for (int j = 0; j < Outputs; j++) {
        double diff = result[j]-mean[j];
        mean[j] += diff/(m+1);
        double change = diff*(result[j]-mean[j]);
        variance += change;
        if (target!=null && target.Channel==j) target.Spread+=change;
      }
    }
    disagreement = Math.Sqrt(variance/(Models*Outputs));
    if (target!=null && target.Channel>=0) {
      target.Expected=mean[target.Channel];
      target.Spread=Math.Sqrt(Math.Max(0,target.Spread/Models));
    }
    return mean;
  }

  public double[] Predict(double[] state, int act) {
    double disagreement;
    previous = Estimate(state,act,out disagreement);
    return (double[])previous.Clone();
  }

  public double Curiosity(double[] state, int act) {
    double disagreement;
    Estimate(state,act,out disagreement);
    return disagreement;
  }

  public double Surprise(double[] next) {
    if (previous == null || next == null || (next.Length != 48 && next.Length != Outputs))
      throw new ArgumentException("Previsão ou resultado ausente.");
    double sum = 0;
    for (int i = 0; i < next.Length; i++) {
      double delta = previous[i]-next[i];
      sum += delta*delta;
    }
    return Math.Sqrt(sum/next.Length);
  }

  // A consulta não altera a previsão que Surprise usa nem treina os modelos.
  public int CompareSequences(double[] state, int[] acts) {
    if (RealTransitions==0 || acts==null || acts.Length<2 || acts.Length>3) return -1;
    double best=double.NegativeInfinity, baseline=0;
    int selected=-1;
    for (int i=0; i<acts.Length; i++) {
      double uncertainty;
      double[] first=Estimate(state,acts[i],out uncertainty);
      if (!(uncertainty<=0.10)) return -1;
      var next=new double[48];
      Array.Copy(first,next,48);
      double value=double.NegativeInfinity;
      for (int j=0; j<acts.Length; j++) {
        if (acts[j]==acts[i]) continue;
        double[] second=Estimate(next,acts[j],out uncertainty);
        if (!(uncertainty<=0.10)) return -1;
        value=Math.Max(value,first[48]+0.6*second[48]);
      }
      if (i==0) baseline=value;
      if (value>best) { best=value; selected=acts[i]; }
    }
    return best>baseline+0.05 ? selected : acts[0];
  }

  public void PrepareSequence(SlimeMind mind, double[] state) {
    mind.PrepareSequence(acts => CompareSequences(state,acts));
  }

  public double[][] Imagine(double[] state, int act, int realCount) {
    int max = Math.Min(10, Math.Max(0,realCount/5));
    var steps = new System.Collections.Generic.List<double[]>();
    for (int i = 0; i < max; i++) {
      double uncertainty;
      var predicted = Estimate(state,act,out uncertainty);
      if (uncertainty > 0.10) break;
      steps.Add(predicted);
      state = new double[48];
      Array.Copy(predicted,state,48);
    }
    return steps.ToArray();
  }

  // A comparação usa um professor congelado. Os passos sintéticos nunca viram arquivos de momentos.
  public int TrainImagined(SlimeWorldModel teacher, SlimeMoment[][] days, CancellationToken stop) {
    if (teacher == null || teacher == this || RealTransitions == 0 || ImaginedTransitions != 0)
      throw new ArgumentException("Falta treino real ou a imaginação já foi aplicada.");
    int remaining = RealTransitions/5;
    var hidden = new double[Hidden];
    var result = new double[Outputs];
    var back = new double[Hidden];
    int imagined = 0;
    foreach (var day in days) {
      for (int i = 0; i < day.Length && remaining > 0; i++) {
        stop.ThrowIfCancellationRequested();
        var start = day[i];
        if (!start.Direct) {
          if (i+1>=day.Length || !SlimeMoment.Transition(day[i],day[i+1],out start)) continue;
        }
        if (start.Act >= 24 || (start.Flags & 2) != 0) continue;
        var current = start;
        foreach (var prediction in teacher.Imagine(start.State, start.Act, remaining*5)) {
          stop.ThrowIfCancellationRequested();
          var next = new SlimeMoment {Act=start.Act, Reward=prediction[48]};
          Array.Copy(prediction,next.State,48);
          foreach (var w in weights) Learn(w,current,next,hidden,result,back);
          current = next;
          imagined++;
          remaining--;
        }
      }
    }
    previous = null;
    ImaginedTransitions = imagined;
    return imagined;
  }

  public SlimeWorldModel ValidateImagination(SlimeMoment[][] training, SlimeMoment[][] validation,
                                              CancellationToken stop, Action<double[]> replay) {
    if (RealTransitions == 0) return this;
    var candidate = new SlimeWorldModel(this);
    if (candidate.TrainImagined(this, training, stop) == 0) return this;
    double plainError = 0, dreamError = 0;
    int count = 0;
    foreach (var day in validation) {
      for (int i = 1; i < day.Length; i++) {
        stop.ThrowIfCancellationRequested();
        var before = day[i-1];
        var next = day[i];
        if (!SlimeMoment.Transition(day[i-1],next,out before)) continue;
        Predict(before.State,before.Act);
        candidate.Predict(before.State,before.Act);
        double actual = Surprise(next.State), imagined = candidate.Surprise(next.State);
        plainError += actual*actual;
        dreamError += imagined*imagined;
        if (replay != null && count%32 == 0)
          replay(new[] {previous[0],previous[1],actual,1.0});
        count++;
      }
    }
    previous = candidate.previous = null;
    return count > 0 && dreamError < plainError ? candidate : this;
  }

  private static void Learn(double[] w, SlimeMoment current, SlimeMoment next, double[] hidden, double[] result, double[] back) {
    Forward(w,current.State,current.Act,hidden,result);
    Array.Clear(back,0,Hidden);
    for (int i = 0; i < Outputs; i++) {
      // O retorno identificado pertence à decisão da entrada. O simulador entrega o retorno no passo seguinte.
      double target = i == 48 ? (current.UsesLinks ? current.Reward : next.Reward) : next.State[i];
      if (double.IsNaN(target)) continue;
      double delta = (result[i]-target)*(1-result[i]*result[i]);
      int pos = Offset+i*(Hidden+1);
      for (int j = 0; j < Hidden; j++) {
        back[j] += delta*w[pos+j];
        w[pos+j] -= 0.008*delta*hidden[j];
      }
      w[pos+Hidden] -= 0.008*delta;
    }
    for (int i = 0; i < Hidden; i++) {
      double delta = 0.004*back[i]*(1-hidden[i]*hidden[i]);
      int pos = i*(Inputs+1);
      for (int j = 0; j < 48; j++) w[pos+j] -= delta*current.State[j];
      w[pos+48+current.Act] -= delta;
      w[pos+Inputs] -= delta;
    }
  }

  public void Train(SlimeMoment[][] days, int passes, CancellationToken stop) {
    if (days == null || days.Length == 0 || passes < 1) throw new ArgumentException("Sem dados de treino.");
    var hidden = new double[Hidden];
    var result = new double[Outputs];
    var back = new double[Hidden];
    RealTransitions = ImaginedTransitions = 0;
    int smallest = int.MaxValue;
    for (int m = 0; m < Models; m++) {
      int transitions = 0;
      for (int pass = 0; pass < passes; pass++) {
        for (int d = 0; d < days.Length; d++) {
          SlimeMoment[] day = days[random.Next(days.Length)];
          for (int i = 1; i < day.Length; i++) {
            stop.ThrowIfCancellationRequested();
            SlimeMoment before = day[i-1], after = day[i];
            if (!SlimeMoment.Transition(day[i-1],after,out before)) continue;
            Learn(weights[m],before,after,hidden,result,back);
            transitions++;
          }
        }
      }
      smallest = Math.Min(smallest, transitions);
    }
    RealTransitions = smallest;
    previous = null;
  }
}
