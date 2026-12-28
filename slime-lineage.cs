using System;
using System.IO;
using System.Globalization;
using System.Security.Cryptography;
using System.Threading;

// Duas previsões independentes, feitas antes de observar o mesmo resultado.
public sealed class SlimeLineage {
  private readonly string path;
  private SlimeNet parent, child;
  private SlimeMoment last;
  private double[] parentPrediction, childPrediction;
  private readonly double[] error = new double[SlimeNet.Outputs];
  private readonly SlimeTrainer.Window pair = new SlimeTrainer.Window {Day=new SlimeMoment[2], Count=2, End=2};
  private sealed class Score {
    internal DateTime LastDay;
    internal int Days, Samples;
    internal double Parent, Child;

    internal bool Add(DateTime time, double parentLoss, double childLoss) {
      Parent+=parentLoss; Child+=childLoss; Samples++;
      if (time.Date<=LastDay) return false;
      LastDay=time.Date; Days++;
      return true;
    }

    internal void Write(BinaryWriter writer) {
      writer.Write(LastDay.Ticks); writer.Write(Days); writer.Write(Samples);
      writer.Write(Parent); writer.Write(Child);
    }

    internal static Score Read(BinaryReader reader) {
      var score=new Score {
        LastDay=new DateTime(reader.ReadInt64(),DateTimeKind.Utc),
        Days=reader.ReadInt32(), Samples=reader.ReadInt32(),
        Parent=reader.ReadDouble(), Child=reader.ReadDouble()
      };
      if (score.Days<0 || score.Samples<score.Days || score.Parent<0 || score.Child<0 ||
          double.IsNaN(score.Parent+score.Child) || double.IsInfinity(score.Parent+score.Child))
        throw new InvalidDataException("Placar inválido.");
      return score;
    }

    internal string Describe(string label) {
      if (Samples==0) return label+" · sem comparações";
      return String.Format(CultureInfo.GetCultureInfo("pt-BR"),
        "{0} · {1} dias, {2} comparações · perda média do pai {3:N4} e do filho {4:N4}",
        label,Days,Samples,Parent/Samples,Child/Samples);
    }
  }

  private Score history=new Score(), current=new Score();
  private bool ready;
  public readonly int Generation;
  public readonly DateTime Started;
  public int Days { get { return history.Days; } }
  public int Samples { get { return history.Samples; } }
  public double ParentLoss { get { return history.Parent; } }
  public double ChildLoss { get { return history.Child; } }
  public int CurrentDays { get { return current.Days; } }
  public int CurrentSamples { get { return current.Samples; } }
  public double CurrentParentLoss { get { return current.Parent; } }
  public double CurrentChildLoss { get { return current.Child; } }
  public string Report { get { return history.Describe("Histórico")+"\n"+current.Describe("Dupla atual"); } }
  public int TrainingSeed { get; private set; }
  public SlimeNet ChildCopy() { return SlimeNet.Parse(child.Save()); }

  internal SlimeLineage(string path, int generation, DateTime started, SlimeNet model, int seed, bool validated) {
    this.path=path; Generation=generation; Started=started;
    TrainingSeed=unchecked(seed ^ (generation*7919) ^ 0x4C494E48);
    parent=SlimeNet.Parse(model.Save());
    child=parent.Fork(TrainingSeed);
    ready=validated;
    ResetPredictions();
  }

  private void ResetPredictions() {
    last=null;
    parent.Reset(); child.Reset();
    parentPrediction=childPrediction=null;
  }

  internal void Observe(SlimeMoment moment) {
    if (!ready || moment.Time < Started || moment.Situation >= 12) return;
    if (last != null && ((moment.Flags & 2) != 0 || moment.Time <= last.Time ||
                        (moment.Time-last.Time).TotalSeconds > 60)) ResetPredictions();
    if (last != null) {
      pair.Day[0]=last;
      pair.Day[1]=moment;
      double a=SlimeNet.Batch.Loss(pair,0,parentPrediction,error);
      double b=SlimeNet.Batch.Loss(pair,0,childPrediction,error);
      if (double.IsNaN(a+b) || double.IsInfinity(a+b)) { ResetPredictions(); return; }
      bool newDay=history.Add(moment.Time,a,b);
      if (current.Add(moment.Time,a,b) || newDay) Save();
    }
    last=moment;
    parentPrediction=parent.Step(moment.State);
    childPrediction=child.Step(moment.State);
  }

  public bool ChildWins(DateTime now) {
    return ready && now-Started >= TimeSpan.FromDays(3) && current.Days >= 3 &&
           current.Samples > 0 && current.Child < current.Parent;
  }

  internal void Install(SlimeNet parentModel, SlimeNet childModel, bool validated) {
    if (parentModel!=null && !parent.SameWeights(parentModel)) {
      parent=SlimeNet.Parse(parentModel.Save());
      current=new Score();
    }
    if (childModel!=null && !child.SameWeights(childModel)) {
      child=SlimeNet.Parse(childModel.Save());
      current=new Score();
    }
    ready=ready || validated;
    ResetPredictions();
    Save();
  }

  internal void ClearMovement(int slot) {
    parent.ClearMovement(slot);
    child.ClearMovement(slot);
    current=new Score();
    ResetPredictions();
    Save();
  }

  internal void Save() {
    using (var stream=new MemoryStream())
    using (var writer=new BinaryWriter(stream)) {
      writer.Write(2); writer.Write(Generation); writer.Write(Started.Ticks); writer.Write(TrainingSeed);
      writer.Write(ready); history.Write(writer); current.Write(writer);
      writer.Write(parent.WeightIdentity());
      writer.Write(child.Save());
      writer.Flush();
      using (var hash=SHA256.Create()) writer.Write(hash.ComputeHash(stream.ToArray()));
      SlimeNight.WriteAtomic(path,stream.ToArray(),null,CancellationToken.None);
    }
  }

  internal static SlimeLineage Load(string path, int generation, SlimeNet parent) {
    return Read(File.ReadAllBytes(path),path,generation,parent);
  }

  internal static void ValidateArchive(byte[] data) {
    Read(data,null,null,null);
  }

  private static SlimeLineage Read(byte[] data, string path, int? generation, SlimeNet parent) {
    using (var stream=new MemoryStream(data,false))
    using (var reader=new BinaryReader(stream)) {
      int version=reader.ReadInt32(), savedGeneration=reader.ReadInt32();
      if ((version!=1 && version!=2) || (generation.HasValue && generation.Value!=savedGeneration))
        throw new InvalidDataException("Linhagem inválida.");
      DateTime started=new DateTime(reader.ReadInt64(),DateTimeKind.Utc);
      int seed=reader.ReadInt32();
      bool ready=reader.ReadBoolean();
      var family=new SlimeLineage(path,savedGeneration,started,parent ?? new SlimeNet(seed),seed,ready && parent!=null);
      family.TrainingSeed=seed;
      family.history=Score.Read(reader);
      if (version==2) {
        var saved=Score.Read(reader);
        if (saved.Days>family.Days || saved.Samples>family.Samples || saved.Parent>family.ParentLoss || saved.Child>family.ChildLoss)
          throw new InvalidDataException("Placar atual incompatível.");
        var identity=reader.ReadBytes(32);
        if (family.ready && System.Linq.Enumerable.SequenceEqual(identity,parent.WeightIdentity())) family.current=saved;
      }
      family.child=SlimeNet.Parse(reader.ReadBytes(family.parent.Save().Length));
      if (version==2) {
        using (var hash=SHA256.Create()) {
          var checksum=hash.ComputeHash(data,0,(int)stream.Position);
          if (!System.Linq.Enumerable.SequenceEqual(checksum,reader.ReadBytes(32)))
            throw new InvalidDataException("Linhagem alterada.");
        }
      }
      if (stream.Position!=stream.Length) throw new InvalidDataException("Dados extras.");
      family.ResetPredictions();
      return family;
    }
  }
}

public sealed partial class SlimeNet {
  internal bool SameWeights(SlimeNet other) {
    return System.Linq.Enumerable.SequenceEqual(weights,other.weights);
  }

  internal byte[] WeightIdentity() {
    var bytes=new byte[weights.Length*sizeof(double)];
    Buffer.BlockCopy(weights,0,bytes,0,bytes.Length);
    using (var hash=SHA256.Create()) return hash.ComputeHash(bytes);
  }
}
