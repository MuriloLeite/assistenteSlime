using System;
using System.Collections.Generic;
using System.Globalization;
using System.Text;

// A dor: quanto uma batida dói, quanto passa, e o que ele aprende com ela. Sempre dá para desaprender.
public sealed class SlimePain {
  double sharp, dull, sense, touch, last;
  readonly Dictionary<string, double> used = new Dictionary<string, double>();   // costume por origem
  readonly Dictionary<string, double> seen = new Dictionary<string, double>();
  sealed class Act { public string Name; public double At; public bool Hurt; }
  readonly List<Act> recent = new List<Act>();
  readonly Dictionary<string, int> days = new Dictionary<string, int>(), lastDay = new Dictionary<string, int>();
  readonly Dictionary<string, double> near = new Dictionary<string, double>(), nearSeen = new Dictionary<string, double>(), scared = new Dictionary<string, double>();
  double handled, learnedAt;

  public readonly Dictionary<string, double> Aversion = new Dictionary<string, double>();   // por ato
  public readonly Dictionary<string, double> Places = new Dictionary<string, double>();     // onde ou de quem veio
  public int Overcome;            // receios que ele venceu fazendo de novo
  public double Together, Rest = 90;   // segundos com o outro; tempo da dorzinha conforme a postura

  // Força de 0 a 1. Para quedas e batidas, value é a velocidade; para cutucão, a contagem.
  public static double Force(string origin, double value) {
    if (origin == "sacudida") return 0.35;
    if (origin == "queima") return 0.20;   // um objeto do quarto
    if (origin == "cutucao") return Math.Max(0, Math.Min(0.30, 0.08 * (value - 2)));
    double from = origin == "chao" ? 18 : origin == "outro" ? 10 : 12, to = origin == "chao" ? 40 : 30;
    return Math.Pow(Math.Max(0, Math.Min(1, (value - from) / (to - from))), 1.5);
  }

  void Pass(double now) {
    double dt = Math.Max(0, now - last);
    last = Math.Max(last, now);
    sharp *= Math.Exp(-dt / 8);
    dull *= Math.Exp(-dt / (touch > 0.5 ? 0.7 * Rest : Rest));
    handled *= Math.Exp(-dt / 600);
    sense *= Math.Exp(-dt / 1800);
    touch *= Math.Exp(-dt / 20);
    foreach (string key in new List<string>(used.Keys)) used[key] *= Math.Exp(-dt / 3600);
  }

  public void Touch(double now) { Pass(now); touch = 1; }

  public double Hit(string origin, double value, double ready, double cap, double now) {
    return Hit(origin, value, ready, cap, now, false, false);
  }
  public double Hit(string origin, double value, double ready, double cap, double now, bool others) {
    return Hit(origin, value, ready, cap, now, others, false);
  }
  // others: foi a mão ou o outro, não um ato dele
  public double Hit(string origin, double value, double ready, double cap, double now, bool others, bool byOther) {
    Pass(now);
    Fade(now);
    if (others && handled >= 2) return 0;   // maltratado demais: o corpo adormece até descansar
    double e = Force(origin, value), before;
    if (e <= 0) return 0;
    if (seen.TryGetValue(origin, out before) && now - before < 1) return 0;
    seen[origin] = now;
    double habit; used.TryGetValue(origin, out habit);
    double p = Math.Min(cap, Math.Min(1, e * ready * (1 + 0.5 * sense) * (1 - 0.6 * habit) * (1 - 0.3 * touch)));
    if (e >= 0.25) sense += 0.25 * e * (1 - sense);
    else used[origin] = habit + 0.15 * (1 - habit);
    sharp += p * (1 - sharp);
    dull += 0.35 * p * (1 - dull);
    if (others) handled += p;
    Blame(p, others, now);
    Mark(byOther || origin == "outro" ? "outro" : others ? "mao" : origin, p);
    return p;
  }

  public void Mark(string place, double p) {
    double v; Places.TryGetValue(place, out v);
    Places[place] = v + 0.3 * Math.Max(0, p - v);
    near.Remove(place);
  }

  void Blame(double p, bool others, double now) {
    foreach (Act act in recent) {
      double w = others ? 0.15 : Math.Exp(-Math.Max(0, now - act.At) / 12), a;
      Aversion.TryGetValue(act.Name, out a);
      act.Hurt = true;
      if (p <= a) continue;
      Aversion[act.Name] = a + 0.25 * w * (p - a);
      int day = (int)Math.Floor(now / 86400), before;
      if (!lastDay.TryGetValue(act.Name, out before) || before != day) {
        int n; days.TryGetValue(act.Name, out n);
        days[act.Name] = n + 1; lastDay[act.Name] = day;
      }
    }
  }

  public void Did(string name, double now) {
    Settle(now);
    recent.Add(new Act { Name = name, At = now });
    while (recent.Count > 4) recent.RemoveAt(0);
  }

  // passados 12 s sem dor, o ato deu certo e o receio dele diminui
  public void Settle(double now) {
    Pass(now);
    Fade(now);
    for (int i = recent.Count - 1; i >= 0; i--) {
      if (now - recent[i].At < 12) continue;
      double a;
      if (!recent[i].Hurt && Aversion.TryGetValue(recent[i].Name, out a)) {
        Aversion[recent[i].Name] = a * 0.7;
        if (a >= 0.1 && a * 0.7 < 0.1) Overcome++;
      }
      recent.RemoveAt(i);
    }
  }

  // o tempo também apaga: 2 dias, ou até 14 para o que doeu em dias diferentes
  void Fade(double now) {
    if (learnedAt > 0 && now > learnedAt)
      foreach (string key in new List<string>(Aversion.Keys)) {
        int n; days.TryGetValue(key, out n);
        Aversion[key] *= Math.Exp(-(now - learnedAt) / (86400 * Math.Min(14, 2 * Math.Max(1, n))));
      }
    learnedAt = Math.Max(learnedAt, now);
  }

  // Perto de onde doeu volta o receio (no máximo uma vez por minuto); ficar sem dor o desfaz.
  public double Near(string place, double now) {
    double v, since, last, fear;
    if (!Places.TryGetValue(place, out v) || v < 0.02) return 0;
    if (!near.TryGetValue(place, out since) || !nearSeen.TryGetValue(place, out last) || now - last > 2) since = near[place] = now;
    nearSeen[place] = now;
    if (now - since >= 10) { Places[place] = v * 0.85; near[place] = now; }
    if (scared.TryGetValue(place, out fear) && now - fear < 60) return 0;
    scared[place] = now;
    return 0.3 * v;
  }

  static string N(double v) { return v.ToString("R", CultureInfo.InvariantCulture); }
  public string Save() {
    var text = new StringBuilder();
    foreach (var a in Aversion) {
      int n, day; days.TryGetValue(a.Key, out n); lastDay.TryGetValue(a.Key, out day);
      text.AppendLine("a\t" + a.Key + "\t" + N(a.Value) + "\t" + n + "\t" + day);
    }
    foreach (var v in Places) text.AppendLine("v\t" + v.Key + "\t" + N(v.Value));
    text.AppendLine("t\t" + N(learnedAt) + "\t" + Overcome + "\t" + N(Together));
    return text.ToString();
  }
  public static SlimePain Load(string text) {
    var p = new SlimePain();
    foreach (string line in (text ?? "").Split('\n')) {
      string[] f = line.Trim().Split('\t');
      double v, w; int n, day;
      if (f.Length == 5 && f[0] == "a" && double.TryParse(f[2], NumberStyles.Float, CultureInfo.InvariantCulture, out v) &&
          int.TryParse(f[3], out n) && int.TryParse(f[4], out day)) { p.Aversion[f[1]] = v; p.days[f[1]] = n; p.lastDay[f[1]] = day; }
      else if (f.Length == 3 && f[0] == "v" && double.TryParse(f[2], NumberStyles.Float, CultureInfo.InvariantCulture, out v)) p.Places[f[1]] = v;
      else if (f.Length == 4 && f[0] == "t" && double.TryParse(f[1], NumberStyles.Float, CultureInfo.InvariantCulture, out v) &&
          int.TryParse(f[2], out n) && double.TryParse(f[3], NumberStyles.Float, CultureInfo.InvariantCulture, out w)) { p.learnedAt = v; p.Overcome = n; p.Together = w; }
    }
    return p;
  }

  // as duas partes e o tempo da lenta, para a mente saber quanto passaria sozinho
  public double Sharp { get { return sharp; } }
  public double Dull { get { return dull; } }
  public double Felt(double now) { Pass(now); return Math.Max(sharp, dull); }
}
