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
    IdleSeconds = double.IsNaN(IdleOverride) ? SlimeIdle.Seconds() : IdleOverride;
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
      f.Write(Pack(m), 0, SIZE);
    }
  }

  public static SlimeMoment[] Read(string path) {
    List<SlimeMoment> list = new List<SlimeMoment>();
    if (!File.Exists(path)) return list.ToArray();
    byte[] all = File.ReadAllBytes(path);
    for (int o = 0; o + SIZE <= all.Length; o += SIZE) {
      if (all[o + 8] != Version) continue;
      SlimeMoment m = new SlimeMoment();
      m.Time = new DateTime(BitConverter.ToInt64(all, o), DateTimeKind.Utc);
      m.Act = all[o + 9]; m.Situation = all[o + 11]; m.Flags = all[o + 12];
      int reward = unchecked((sbyte)all[o + 10]); m.Reward = reward == -128 ? double.NaN : reward / 100.0;
      for (int i = 0; i < SlimeSenses.SIZE; i++) m.State[i] = unchecked((sbyte)all[o + 16 + i]) / 127.0;
      list.Add(m);
    }
    return list.ToArray();
  }

  // Depois de 180 dias fica 1 momento em cada 6, mais todos os que têm recompensa.
  public static void Thin(string folder, DateTime today) {
    if (!Directory.Exists(folder)) return;
    foreach (string path in Directory.GetFiles(folder, "*.bin")) {
      DateTime day;
      if (!DateTime.TryParseExact(Path.GetFileNameWithoutExtension(path), "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out day)) continue;
      if ((today.Date - day).TotalDays <= 180) continue;
      SlimeMoment[] all = Read(path);
      if (all.Length == 0 || (all[0].Flags & 8) != 0) continue;
      string temp = path + ".tmp";
      using (FileStream f = new FileStream(temp, FileMode.Create))
        for (int i = 0; i < all.Length; i++)
          if (i % 6 == 0 || !double.IsNaN(all[i].Reward)) { all[i].Flags |= 8; f.Write(Pack(all[i]), 0, SIZE); }
      File.Replace(temp, path, null);
    }
  }
}
