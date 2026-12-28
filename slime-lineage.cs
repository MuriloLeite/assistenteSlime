using System;
using System.IO;
using System.Threading;

// Duas previsões independentes, feitas antes de observar o mesmo resultado.
public sealed class SlimeLineage {
  private readonly string path;
  private SlimeNet parent, child;
  private SlimeMoment last;
  private double[] parentPrediction, childPrediction;
  private readonly double[] error = new double[SlimeNet.Outputs];
  private readonly SlimeTrainer.Window pair = new SlimeTrainer.Window {Day=new SlimeMoment[2], Count=2, End=2};
  private DateTime lastDay;
  private bool ready;
  public readonly int Generation;
  public readonly DateTime Started;
  public int Days { get; private set; }
  public int Samples { get; private set; }
  public double ParentLoss { get; private set; }
  public double ChildLoss { get; private set; }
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
      ParentLoss += SlimeNet.Batch.Loss(pair,0,parentPrediction,error);
      ChildLoss += SlimeNet.Batch.Loss(pair,0,childPrediction,error);
      Samples++;
      if (moment.Time.Date > lastDay) {
        lastDay=moment.Time.Date;
        Days++;
        Save();
      }
    }
    last=moment;
    parentPrediction=parent.Step(moment.State);
    childPrediction=child.Step(moment.State);
  }

  public bool ChildWins(DateTime now) {
    return ready && now-Started >= TimeSpan.FromDays(3) && Days >= 3 && Samples > 0 &&
           ChildLoss < ParentLoss;
  }

  internal void Install(SlimeNet parentModel, SlimeNet childModel, bool validated) {
    parent=SlimeNet.Parse(parentModel.Save());
    if (childModel != null) child=childModel;
    ready=ready || validated;
    ResetPredictions();
    Save();
  }

  internal void ClearMovement(int slot) {
    parent.ClearMovement(slot);
    child.ClearMovement(slot);
    ResetPredictions();
    Save();
  }

  internal void Save() {
    using (var stream=new MemoryStream())
    using (var writer=new BinaryWriter(stream)) {
      writer.Write(1); writer.Write(Generation); writer.Write(Started.Ticks); writer.Write(TrainingSeed);
      writer.Write(ready); writer.Write(lastDay.Ticks); writer.Write(Days); writer.Write(Samples);
      writer.Write(ParentLoss); writer.Write(ChildLoss);
      writer.Write(child.Save());
      writer.Flush();
      SlimeNight.WriteAtomic(path,stream.ToArray(),null,CancellationToken.None);
    }
  }

  internal static SlimeLineage Load(string path, int generation, SlimeNet parent) {
    using (var stream=File.OpenRead(path))
    using (var reader=new BinaryReader(stream)) {
      if (reader.ReadInt32()!=1 || reader.ReadInt32()!=generation) throw new InvalidDataException("Linhagem inválida.");
      DateTime started=new DateTime(reader.ReadInt64(),DateTimeKind.Utc);
      int seed=reader.ReadInt32();
      bool ready=reader.ReadBoolean();
      var family=new SlimeLineage(path,generation,started,parent,seed,ready && parent!=null);
      family.TrainingSeed=seed;
      family.lastDay=new DateTime(reader.ReadInt64(),DateTimeKind.Utc);
      family.Days=reader.ReadInt32(); family.Samples=reader.ReadInt32();
      family.ParentLoss=reader.ReadDouble(); family.ChildLoss=reader.ReadDouble();
      if (family.Days<0 || family.Samples<family.Days || family.ParentLoss<0 || family.ChildLoss<0 ||
          double.IsNaN(family.ParentLoss+family.ChildLoss) || double.IsInfinity(family.ParentLoss+family.ChildLoss))
        throw new InvalidDataException("Placar inválido.");
      family.child=SlimeNet.Parse(reader.ReadBytes(parent.Save().Length));
      if (stream.Position!=stream.Length) throw new InvalidDataException("Dados extras.");
      family.ResetPredictions();
      return family;
    }
  }
}
