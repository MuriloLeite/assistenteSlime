using System;
using System.Collections.Generic;

// Quanto uma batida doeria. Por enquanto só calcula: nada no comportamento usa isto.
public sealed class SlimePain {
  double sharp, dull, sense, touch, last;
  readonly Dictionary<string, double> used = new Dictionary<string, double>();   // costume por origem
  readonly Dictionary<string, double> seen = new Dictionary<string, double>();

  // Força de 0 a 1. Para quedas e batidas, value é a velocidade; para cutucão, a contagem.
  public static double Force(string origin, double value) {
    if (origin == "sacudida") return 0.35;
    if (origin == "cutucao") return Math.Max(0, Math.Min(0.30, 0.08 * (value - 2)));
    double from = origin == "chao" ? 18 : origin == "outro" ? 10 : 12, to = origin == "chao" ? 40 : 30;
    return Math.Pow(Math.Max(0, Math.Min(1, (value - from) / (to - from))), 1.5);
  }

  // shortcut: a dorzinha passa sempre em 90 s; o tempo conforme a postura entra quando a dor mexer no corpo.
  void Pass(double now) {
    double dt = Math.Max(0, now - last);
    last = Math.Max(last, now);
    sharp *= Math.Exp(-dt / 8);
    dull *= Math.Exp(-dt / (touch > 0.5 ? 63 : 90));
    sense *= Math.Exp(-dt / 1800);
    touch *= Math.Exp(-dt / 20);
    foreach (string key in new List<string>(used.Keys)) used[key] *= Math.Exp(-dt / 3600);
  }

  public void Touch(double now) { Pass(now); touch = 1; }

  public double Hit(string origin, double value, double ready, double cap, double now) {
    Pass(now);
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
    return p;
  }

  public double Felt(double now) { Pass(now); return Math.Max(sharp, dull); }
}
