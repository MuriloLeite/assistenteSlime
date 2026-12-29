// Sentidos do Slime: relógio próprio (vale também escondido), estado de 48 números e momentos de 64 bytes.
// Só tempos, contagens e categoria da janela; nunca texto, título ou nome de arquivo.
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Runtime.InteropServices;

public sealed class SlimeContext {
  public string Ctx = "";
  public bool SeeWindow, SeeTyping, Quiet, Focus, Hidden, Twin, OnPower;
  public double Hour, Battery, NextMinutes = -1;
  public int Day, Overdue, OpenTasks;
}

public sealed class SlimeSenses {
  public const int SIZE = 48, AWAY = 300;
  [DllImport("kernel32.dll")] static extern bool GetSystemTimes(out long idle, out long kernel, out long user);

  double now, lastKey = -1e9, arrived;
  bool away;
  string ctx;
  readonly Queue<double> keys = new Queue<double>(), switches = new Queue<double>();
  readonly Dictionary<string, double> marks = new Dictionary<string, double>();
  long cpuIdle, cpuTotal;

  public double IdleOverride = double.NaN;   // só para teste
  public double IdleSeconds, Cpu;
  public bool IdleKnown { get; private set; }
  public bool Typing { get { return now - lastKey < 10; } }
  public double TypingShare { get { return Math.Min(1.0, keys.Count / 60.0); } }
  public int Switches { get { return switches.Count; } }

  public void Tick(double seconds, bool keyDown, string window) {
    if (seconds > 0) now += seconds;
    if (keyDown) { lastKey = now; keys.Enqueue(now); }
    while (keys.Count > 0 && keys.Peek() <= now - 60) keys.Dequeue();
    if (window == null) window = "";
    if (ctx != null && window != ctx) { switches.Enqueue(now); if (ctx == "meet") Mark("meetEnd"); }
    ctx = window;
    while (switches.Count > 0 && switches.Peek() <= now - 600) switches.Dequeue();
    IdleSeconds = double.IsNaN(IdleOverride) ? SlimeIdle.Sample() : IdleOverride;
    IdleKnown=!double.IsNaN(IdleSeconds);
    if (!IdleKnown) IdleSeconds=away ? AWAY : 0;
    if (IdleSeconds >= AWAY) away = true; else if (away) { away = false; arrived = now; }
    long idle, kernel, user;
    if (GetSystemTimes(out idle, out kernel, out user)) {
      long total = kernel + user, span = total - cpuTotal;
      if (cpuTotal > 0 && span > 0) Cpu = 1.0 - (double)(idle - cpuIdle) / span;
      cpuIdle = idle; cpuTotal = total;
    }
  }

  // kind: pet, throw, fruit, command, fala, touch, meetEnd
  public void Mark(string kind) { marks[kind] = now; }
  bool Within(string kind, double seconds) { double t; return marks.TryGetValue(kind, out t) && now - t < seconds; }
  double Since(string kind) { double t; return marks.TryGetValue(kind, out t) ? Math.Exp(-(now - t) / 600) : 0; }

  public int Situation(SlimeContext c) {
    string w = c.SeeWindow ? c.Ctx : "";
    bool typing = c.SeeTyping && Typing, work = w == "code" || w == "doc" || w == "sheet";
    if (IdleSeconds >= AWAY) return 0;
    if (Within("pet", 10) || Within("throw", 10) || Within("touch", 10)) return 1;
    if (w == "meet") return 2;
    if (c.Focus) return 3;
    if (w == "video") return 4;
    if (typing) return w == "code" ? 5 : (work ? 6 : 7);
    if (w == "chat") return 8;
    if (work) return 9;
    return IdleSeconds > 60 ? 10 : 11;
  }

  static double B(bool v) { return v ? 1 : 0; }

  public double[] State(SlimeMind m, SlimeContext c) {
    double[] v = new double[SIZE];
    double hour = 2 * Math.PI * c.Hour / 24, day = 2 * Math.PI * c.Day / 7;
    v[0] = Math.Sin(hour); v[1] = Math.Cos(hour); v[2] = Math.Sin(day); v[3] = Math.Cos(day);
    for (int i = 0; i < 7; i++) v[4 + i] = m.X[i];
    v[11] = m.Mood; v[12] = m.Arousal; v[13] = m.Energy;
    if (c.SeeWindow) {
      int w = Array.IndexOf(new string[] { "code", "doc", "sheet", "video", "meet", "chat" }, c.Ctx);
      v[14 + (w < 0 ? 6 : w)] = 1;
    }
    if (c.SeeTyping) { v[21] = B(Typing); v[22] = TypingShare; }
    v[23] = IdleSeconds / 1800; v[24] = Switches / 40.0; v[25] = Cpu; v[26] = c.Battery; v[27] = B(c.OnPower);
    v[28] = B(IdleSeconds >= AWAY); v[29] = B(c.Quiet); v[30] = B(c.Focus); v[31] = B(c.Hidden);
    v[32] = B(c.Twin); v[33] = m.Stage / 3.0; v[34] = (now - arrived) / 14400;
    v[35] = Since("pet"); v[36] = Since("throw"); v[37] = Since("fruit"); v[38] = Since("command"); v[39] = Since("fala"); v[40] = Since("meetEnd");
    v[41] = m.LastReward; v[42] = Math.Exp(-(m.T - m.LastActT) / 600);
    v[43] = c.Overdue / 5.0; v[44] = c.NextMinutes < 0 ? 0 : 1 - Math.Min(1.0, c.NextMinutes / 120); v[45] = c.OpenTasks / 20.0;
    if (m.Slot >= 0) { v[46] = m.Here[m.Slot]; v[47] = m.Busy[m.Slot]; }
    for (int i = 0; i < SIZE; i++) v[i] = double.IsNaN(v[i]) ? 0 : Math.Max(-1.0, Math.Min(1.0, v[i]));
    return v;
  }
}

public sealed class SlimeMoment {
  public const byte Disturbed = 16, Welcomed = 32, SpeechBoundary = 64;
  public DateTime Time;
  public int Index = -1;
  public const byte Linked = 128;
  public bool Aligned;
  public const int ContextLength=32;

  // Registros antigos só servem para contexto. Simulações já ordenadas usam entrada direta.
  public bool Direct { get { return Aligned || (!FromFile && (Flags & Linked)==0); } }

  public static bool Transition(SlimeMoment before,SlimeMoment after,out SlimeMoment action) {
    action=before;
    if (!before.Consecutive(after) || (before.Flags&8)!=0 || (after.Flags&8)!=0) return false;
    if (before.Direct) return before.Act<24;
    if (before.Decisions==null || before.Decisions.Count!=1) return false;
    var d=before.Decisions[0];
    if (!d.Eligible || d.Status!="completed" || d.SelectedUtc>after.Time ||
        d.EndUtc<d.SelectedUtc || d.EndUtc>after.Time) return false;
    action=new SlimeMoment { State=before.State, Time=before.Time, Act=(byte)d.Act, Reward=d.Result, Flags=Linked };
    return true;
  }
  public bool FromFile;
  public List<SlimeMind.Decision> Decisions;
  public bool UsesLinks { get { return FromFile || (Flags & Linked)!=0; } }
  public void Bind(SlimeMind mind) {
    mind.RememberInput(Time,Index,State);
    mind.LabelInput=Link;
  }

  public bool Consecutive(SlimeMoment next) {
    long ticks=next.Time.Ticks-Time.Ticks;
    return (next.Flags & 2)==0 && ticks>=0 && ticks<=TimeSpan.TicksPerMinute &&
           Time.Date==next.Time.Date;
  }
  // Liga pelo instante e índice. Nunca usa o último ato como substituto.
  internal void Link(SlimeMind.Decision d) {
    if (Index!=d.InputIndex || Time!=d.InputUtc || d.Act<0 || d.Act>=24 ||
        d.SelectedUtc<Time || d.SelectedUtc.Date!=Time.Date || (d.SelectedUtc-Time).TotalSeconds>60) return;
    if (Decisions==null) Decisions=new List<SlimeMind.Decision>();
    int i=Decisions.FindIndex(x=>x.Id==d.Id && x.Session==d.Session);
    if (i<0) Decisions.Add(d);
    else if (Decisions[i].EndUtc==DateTime.MinValue || Decisions[i].Status==d.Status)
      Decisions[i]=d;
  }
  public byte Act = 255, Situation, Flags;   // marcas: 1 falou, 2 cortado, 4 evento, 8 já reduzido
  public double Reward = double.NaN;
  public double[] State = new double[SlimeSenses.SIZE];
}

public static class SlimeMoments {
  public const int SIZE = 64;
  public const byte Version = 1;

  static byte[] Pack(SlimeMoment m) {
    byte[] r = new byte[SIZE];
    Array.Copy(BitConverter.GetBytes(m.Time.ToUniversalTime().Ticks), r, 8);
    r[8] = Version; r[9] = m.Act;
    if (m.Aligned) r[13]=1;
    int reward = double.IsNaN(m.Reward) ? -128 : (int)Math.Round(100 * Math.Max(-1.0, Math.Min(1.0, m.Reward)));
    r[10] = unchecked((byte)(sbyte)reward); r[11] = m.Situation; r[12] = m.Flags;
    for (int i = 0; i < SlimeSenses.SIZE; i++) r[16 + i] = unchecked((byte)(sbyte)Math.Round(127 * m.State[i]));
    return r;
  }

  public static void Append(string folder, SlimeMoment m) {
    Directory.CreateDirectory(folder);
    string path = Path.Combine(folder, m.Time.ToUniversalTime().ToString("yyyy-MM-dd", CultureInfo.InvariantCulture) + ".bin");
    using (FileStream f = new FileStream(path, FileMode.OpenOrCreate, FileAccess.Write, FileShare.Read)) {
      f.SetLength(f.Length - f.Length % SIZE);   // sobra de uma gravação interrompida
      f.Seek(0, SeekOrigin.End);
      m.Index=checked((int)(f.Position/SIZE));
      if ((m.Flags & SlimeMoment.Linked)!=0)
        for (int i=0;i<m.State.Length;i++) m.State[i]=Math.Round(m.State[i]*127)/127.0;
      f.Write(Pack(m), 0, SIZE);
    }
  }

  // Arquivo complementar diário. A chave de uma decisão é (sessão, sequência).
  // O vetor congelado fica no .bin original. Um início órfão nunca vira recompensa.
  public const int DecisionSize=96;
  static readonly string[] Status={"selected","running","completed","interrupted","blocked","unknown"};

  static void WriteDecision(BinaryWriter writer, SlimeMind.Decision d) {
    writer.Write((byte)1);
    writer.Write(d.Session.ToByteArray());
    writer.Write(d.Id);
    writer.Write(d.InputIndex);
    writer.Write(d.InputUtc.Ticks);
    writer.Write(d.SelectedUtc.Ticks);
    writer.Write(d.EndUtc.Ticks);
    writer.Write((byte)d.Act);
    writer.Write((byte)Array.IndexOf(Status,d.Status));
    writer.Write(d.Revision);
    writer.Write(d.Forecast);
    writer.Write(d.Baseline);
    writer.Write(d.Result);
    writer.Write(d.Seconds);
    writer.Write(d.Started);
  }

  public static void Record(string folder, SlimeMind mind, SlimeMoment current) {
    var events=mind.DrainDecisions();
    if (events.Length==0) return;
    string file=current.Time.ToString("yyyy-MM-dd",CultureInfo.InvariantCulture)+".dec";
    using (var stream=new FileStream(Path.Combine(folder,file),FileMode.OpenOrCreate,FileAccess.Write,FileShare.Read))
    using (var writer=new BinaryWriter(stream)) {
      stream.SetLength(stream.Length-stream.Length%DecisionSize);
      stream.Position=stream.Length;
      foreach (var d in events) {
        if (d.SelectedUtc.Date!=current.Time.Date || d.SelectedUtc>current.Time ||
            (current.Time-d.SelectedUtc).TotalSeconds>60) continue;
        WriteDecision(writer,d);
      }
    }
  }

  static void JoinDecisions(string file,List<SlimeMoment> moments) {
    if (moments.Count==0 || !File.Exists(file)) return;
    using (var stream=new FileStream(file,FileMode.Open,FileAccess.Read,FileShare.ReadWrite))
    using (var reader=new BinaryReader(stream)) {
      while (stream.Position+DecisionSize<=stream.Length) {
        long end=stream.Position+DecisionSize;
        if (reader.ReadByte()!=1) { stream.Position=end; continue; }
        var d=new SlimeMind.Decision { Session=new Guid(reader.ReadBytes(16)), Id=reader.ReadInt64(),
          InputIndex=reader.ReadInt32() };
        long input=reader.ReadInt64(), chosen=reader.ReadInt64(), finish=reader.ReadInt64();
        int slot=reader.ReadByte(), status=reader.ReadByte();
        d.Revision=reader.ReadInt64();
        d.Forecast=reader.ReadDouble();
        d.Baseline=reader.ReadDouble();
        d.Result=reader.ReadDouble();
        d.Seconds=reader.ReadDouble();
        d.Started=reader.ReadBoolean();
        if (status>=Status.Length || slot>=24 || d.InputIndex<0 || d.InputIndex>=moments.Count ||
            input<0 || chosen<input || chosen>DateTime.MaxValue.Ticks || finish<0 || finish>DateTime.MaxValue.Ticks ||
            d.Id<=0 || d.Session==Guid.Empty || d.Seconds<0 || !(d.Seconds<=60) ||
            double.IsInfinity(d.Result) || Math.Abs(d.Result)>1) continue;
        d.InputUtc=new DateTime(input,DateTimeKind.Utc);
        d.SelectedUtc=new DateTime(chosen,DateTimeKind.Utc);
        d.EndUtc=new DateTime(finish,DateTimeKind.Utc);
        d.Status=Status[status];
        d.Act=slot;
        d.Credited=!double.IsNaN(d.Result);
        SlimeMoment source=moments[d.InputIndex];
        if ((source.Flags & (SlimeMoment.Linked|8))==SlimeMoment.Linked) source.Link(d);
      }
    }
  }

  public static SlimeMoment[] Read(string path) {
    List<SlimeMoment> list = new List<SlimeMoment>();
    if (!File.Exists(path)) return list.ToArray();
    byte[] all = File.ReadAllBytes(path);
    for (int o = 0; o + SIZE <= all.Length; o += SIZE) {
      if (all[o + 8] != Version) continue;
      SlimeMoment m = new SlimeMoment { Index=o/SIZE, FromFile=true, Aligned=all[o+13]==1 && (all[o+12]&SlimeMoment.Linked)==0 };
      m.Time = new DateTime(BitConverter.ToInt64(all, o), DateTimeKind.Utc);
      m.Act = all[o + 9]; m.Situation = all[o + 11]; m.Flags = all[o + 12];
      int reward = unchecked((sbyte)all[o + 10]); m.Reward = reward == -128 ? double.NaN : reward / 100.0;
      for (int i = 0; i < SlimeSenses.SIZE; i++) m.State[i] = unchecked((sbyte)all[o + 16 + i]) / 127.0;
      list.Add(m);
    }
    JoinDecisions(Path.ChangeExtension(path,".dec"),list);
    return list.ToArray();
  }

  // O resumo descreve só os registros que ainda existem. O identificador
  // de cada fonte é o dia e o instante UTC, não o índice anterior ao corte.
  public static string Summary(SlimeMoment[] moments) {
    if (moments.Length==0) return "";
    int neutral=0, positive=0, negative=0, events=0, changes=0;
    int previous=-1;
    foreach (SlimeMoment m in moments) {
      if (double.IsNaN(m.Reward) || m.Reward==0) neutral++;
      else if (m.Reward>0) positive++;
      else negative++;
      if ((m.Flags & (4|SlimeMoment.Disturbed|SlimeMoment.Welcomed))!=0) events++;
      if (previous>=0 && previous!=m.Situation) changes++;
      previous=m.Situation;
    }
    return String.Format(CultureInfo.InvariantCulture,"1,{0},{1},{2},{3},{4},{5},{6},{7}",
      moments[0].Time.Ticks,moments[moments.Length-1].Time.Ticks,moments.Length,neutral,positive,negative,events,changes);
  }
  public static string CheckedSummary(string path,SlimeMoment[] moments) {
    string summary=Path.ChangeExtension(path,".sum");
    if (!File.Exists(summary) || new FileInfo(summary).Length>128) return "";
    string expected=Summary(moments);
    return File.ReadAllText(summary)==expected ? expected : "";
  }
  // Conservar exceções, fronteiras de contexto, recompensas e amostras neutras.
  public static void Thin(string folder, DateTime today) {
    if (!Directory.Exists(folder)) return;
    foreach (string path in Directory.GetFiles(folder, "*.bin")) {
      DateTime day;
      if (!DateTime.TryParseExact(Path.GetFileNameWithoutExtension(path), "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out day)) continue;
      if ((today.Date - day).TotalDays <= 180) continue;
      SlimeMoment[] all = Read(path);
      if (all.Length == 0 || (all[0].Flags & 8) != 0) continue;
      string temp = path + ".tmp";
      using (FileStream f = new FileStream(temp, FileMode.Create)) {
        for (int i = 0; i < all.Length; i++) {
          SlimeMoment m=all[i];
          bool boundary=i==0 || i==all.Length-1 || m.Situation!=all[i-1].Situation;
          if (!boundary && i%6!=0 && double.IsNaN(m.Reward) && (m.Flags&119)==0 && m.Decisions==null) continue;
          if (m.Decisions!=null && m.Decisions.Count==1 && m.Decisions[0].Eligible) {
            m.Act=(byte)m.Decisions[0].Act;
            m.Reward=m.Decisions[0].Result;
          }
          m.Flags|=8;
          f.Write(Pack(m),0,SIZE);
        }
      }
      File.Replace(temp, path, null);
      File.Delete(Path.ChangeExtension(path,".dec"));
      string summary=Path.ChangeExtension(path,".sum");
      File.WriteAllText(temp,Summary(Read(path)));
      if (File.Exists(summary)) File.Replace(temp,summary,null);
      else File.Move(temp,summary);
    }
  }
}
