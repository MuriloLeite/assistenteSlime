using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Threading;

public sealed class TrainOptions {
  public Action<SlimeMoment> Replay;
  public int Seed = 1, Passes = 1;
  public DateTime TodayUtc = DateTime.UtcNow.Date;
  public TimeSpan TimeLimit = TimeSpan.FromMinutes(10);
}

public sealed class TrainReport {
  public int Batches, Sequences, OldSequences;
  public double Loss;
  public bool Cancelled, TimedOut;
  public TimeSpan Elapsed;
}

public static class SlimeTrainer {
  internal const int Length = SlimeMoment.ContextLength, BatchSize = 16;
  internal sealed class Window {
    internal SlimeMoment[] Day;
    internal int Start, Count, End;
  }

  private static bool Break(SlimeMoment previous, SlimeMoment current) {
    return !previous.Consecutive(current);
  }

  internal static void Split(SlimeMoment[][] days, DateTime today, List<Window> recent, List<Window> old,
                             Func<bool> interrupted = null) {
    DateTime cutoff = today.Date.AddDays(-7);
    DateTime older = today.Date.AddDays(-30);
    foreach (SlimeMoment[] day in days) {
      if (interrupted != null && interrupted()) return;
      if (day == null || day.Length == 0 || day[0].Time >= cutoff) continue;
      int start = 0;
      while (start < day.Length && day[start].Time < cutoff) {
        int end = start + 1;
        while (end < day.Length && day[end].Time < cutoff && !Break(day[end-1], day[end])) {
          if (end % 1024 == 0 && interrupted != null && interrupted()) return;
          end++;
        }
        for (int i = start; i < end; i += Length) {
          var window = new Window { Day = day, Start = i, Count = Math.Min(Length, end-i), End = end };
          if (day[i].Time.Date < older) old.Add(window);
          else recent.Add(window);
        }
        start = end;
      }
    }
  }

  internal static int Reaction(Window window, int index) {
    SlimeMoment spoken = window.Day[index];
    if ((spoken.Flags & 1) == 0) return -1;
    for (int i = index + 1; i < window.End; i++) {
      SlimeMoment next = window.Day[i];
      if (next.Time.Ticks - spoken.Time.Ticks > TimeSpan.TicksPerMinute) break;
      if ((next.Flags & (1 | SlimeMoment.SpeechBoundary)) != 0) break;
      if ((next.Flags & SlimeMoment.Disturbed) != 0) return 1;
      if ((next.Flags & SlimeMoment.Welcomed) != 0) return 0;
    }
    return -1;
  }

  private static void Shuffle(List<Window> windows, Random random) {
    for (int i = windows.Count-1; i > 0; i--) {
      int j = random.Next(i+1);
      Window temp = windows[i];
      windows[i] = windows[j];
      windows[j] = temp;
    }
  }

  private static bool Stop(TrainReport report, Stopwatch clock, TimeSpan limit, CancellationToken stop) {
    report.Elapsed = clock.Elapsed;
    report.Cancelled = stop.IsCancellationRequested;
    report.TimedOut = report.Elapsed >= limit;
    return report.Cancelled || report.TimedOut;
  }

  public static TrainReport Run(SlimeNet net, SlimeMoment[][] days, TrainOptions o, CancellationToken stop) {
    if (net == null || days == null || o == null) throw new ArgumentNullException();
    if (o.Passes < 1 || o.TimeLimit <= TimeSpan.Zero) throw new ArgumentOutOfRangeException("o");
    var report = new TrainReport();
    var clock = Stopwatch.StartNew();
    var recent = new List<Window>();
    var old = new List<Window>();
    TimeSpan limit = o.TimeLimit < TimeSpan.FromMinutes(10) ? o.TimeLimit : TimeSpan.FromMinutes(10);
    if (Stop(report, clock, limit, stop)) return report;
    Split(days, o.TodayUtc, recent, old, () => Stop(report, clock, limit, stop));
    if (Stop(report, clock, limit, stop) || recent.Count + old.Count == 0) return report;
    var random = new Random(o.Seed);
    var work = SlimeNet.Parse(net.Save());
    var batch = new SlimeNet.Batch(work);
    for (int pass = 0; pass < o.Passes; pass++) {
      Shuffle(recent, random);
      Shuffle(old, random);
      bool mixed = recent.Count > 0 && old.Count > 0;
      int stride = mixed ? BatchSize/2 : BatchSize;
      int size = Math.Max(recent.Count, old.Count);
      for (int start = 0; start < size; start += stride) {
        int count = 0;
        int take = Math.Min(stride, size-start);
        int fresh = recent.Count == 0 ? 0 : take;
        int oldCount = old.Count == 0 ? 0 : take;
        for (int i = 0; i < fresh + oldCount; i++) {
          if (Stop(report, clock, limit, stop)) return report;
          // A lista menor é reutilizada para manter a proporção em todos os lotes.
          Window window = i < fresh ? recent[(start+i) % recent.Count] : old[(start+i-fresh) % old.Count];
          if (o.Replay != null && i == 0) o.Replay(window.Day[window.Start]);
          count += window.Count;
          report.Loss += batch.Accumulate(window);
        }
        batch.Apply(count);
        report.Batches++;
        report.Sequences += fresh + oldCount;
        report.OldSequences += oldCount;
      }
    }
    if (!Stop(report, clock, limit, stop)) net.Adopt(work);
    return report;
  }
}

public sealed partial class SlimeNet {
  internal void Adopt(SlimeNet trained) {
    Array.Copy(trained.weights, weights, weights.Length);
    Reset();
  }

  internal sealed class Batch {
    private readonly SlimeNet net;
    private readonly Frame[] history = new Frame[SlimeTrainer.Length];
    private readonly double[][] errors = new double[SlimeTrainer.Length][];
    private readonly double[] hidden = new double[Units], reset = new double[Units];
    private readonly double[] first, second;
    internal readonly double[] Gradient;
    private double beta1 = 1.0, beta2 = 1.0;

    internal Batch(SlimeNet net) {
      this.net = net;
      Gradient = new double[net.ParameterCount];
      first = new double[net.ParameterCount];
      second = new double[net.ParameterCount];
      for (int i = 0; i < history.Length; i++) {
        history[i] = new Frame();
        errors[i] = new double[Outputs];
      }
    }

    private static double Binary(double[] output, double[] error, int head, int target, double weight) {
      double p = output[head];
      error[head] = weight * (p - target);
      return -weight * Math.Log(Math.Max(1e-15, target == 1 ? p : 1.0-p));
    }

    internal static double Loss(SlimeTrainer.Window window, int index, double[] output, double[] error) {
      Array.Clear(error, 0, Outputs);
      SlimeMoment m = window.Day[index];
      double loss = 0.0;
      if (m.Decisions!=null) {
        foreach (var d in m.Decisions) {
          if (!d.Eligible || !d.Credited || d.Act>=Disturb) continue;
          double delta=output[d.Act]-d.Result;
          error[d.Act]+=2*delta;
          loss+=delta*delta;
        }
      } else if (m.Direct && m.Act < Disturb && !double.IsNaN(m.Reward)) {
        double delta = output[m.Act] - m.Reward;
        error[m.Act] = 2.0 * delta;
        loss += delta * delta;
      }
      int reaction = SlimeTrainer.Reaction(window, index);
      if (reaction >= 0) loss += Binary(output, error, Disturb, reaction, 1.0);
      if (index+1 < window.End && m.Consecutive(window.Day[index+1])) {
        int situation = window.Day[index+1].Situation;
        if (situation < 12) {
          for (int i = Next; i < Leave; i++) error[i] = 0.5 * output[i];
          error[Next+situation] -= 0.5;
          loss -= 0.5 * Math.Log(Math.Max(1e-15, output[Next+situation]));
          int head = m.Situation == 0 ? Return : Leave;
          int changed = (m.Situation == 0) != (situation == 0) ? 1 : 0;
          loss += Binary(output, error, head, changed, 0.5);
        }
      }
      return loss;
    }

    internal double Evaluate(SlimeTrainer.Window window) {
      net.Reset();
      double loss = 0.0;
      for (int i = 0; i < window.Count; i++) {
        int index = window.Start+i;
        net.Forward(window.Day[index].State, history[i]);
        loss += Loss(window, index, history[i].Output, errors[i]);
      }
      return loss;
    }

    internal double Accumulate(SlimeTrainer.Window window) {
      double loss = Evaluate(window);
      Array.Clear(hidden, 0, Units);
      for (int i = window.Count-1; i >= 0; i--) Backward(history[i], errors[i]);
      return loss;
    }

    // Derivada de uma linha afim e contribuição para o estado anterior.
    private void GateGradient(int offset, double delta, double[] input, double[] state, double[] carry) {
      for (int j = 0; j < Inputs; j++) Gradient[offset+j] += delta * input[j];
      for (int j = 0; j < Units; j++) {
        int k = offset + Inputs + j;
        Gradient[k] += delta * state[j];
        carry[j] += delta * net.weights[k];
      }
      Gradient[offset+Row-1] += delta;
    }

    private void Backward(Frame frame, double[] error) {
      for (int i = 0; i < Outputs; i++) {
        double delta = error[i];
        if (delta == 0.0) continue;
        int offset = 3 * Gate + i * Head;
        for (int j = 0; j < Units; j++) {
          Gradient[offset+j] += delta * frame.Hidden[j];
          hidden[j] += delta * net.weights[offset+j];
        }
        Gradient[offset+Units] += delta;
      }
      Array.Clear(reset, 0, Units);
      for (int i = 0; i < Units; i++) {
        double candidate = frame.Candidate[i];
        double delta = hidden[i] * (1.0-frame.Update[i]) * (1.0-candidate*candidate);
        GateGradient(2*Gate+i*Row, delta, frame.Input, frame.ResetMemory, reset);
      }
      // Primeiro forme todos os deltas. A soma recorrente mistura as 64 unidades.
      for (int i = 0; i < Units; i++) {
        double z = frame.Update[i], r = frame.Reset[i];
        double dz = hidden[i] * (frame.Previous[i]-frame.Candidate[i]) * z * (1.0-z);
        double dr = reset[i] * frame.Previous[i] * r * (1.0-r);
        hidden[i] = hidden[i]*z + reset[i]*r;
        frame.Update[i] = dz;
        frame.Reset[i] = dr;
      }
      for (int i = 0; i < Units; i++) {
        GateGradient(i*Row, frame.Update[i], frame.Input, frame.Previous, hidden);
        GateGradient(Gate+i*Row, frame.Reset[i], frame.Input, frame.Previous, hidden);
      }
    }

    internal void Apply(int count) {
      double square = 0.0;
      foreach (double g in Gradient) square += g*g;
      if (double.IsNaN(square) || double.IsInfinity(square)) throw new ArithmeticException("Gradiente inválido.");
      double scale = 1.0 / Math.Max(count, Math.Sqrt(square));
      beta1 *= 0.9;
      beta2 *= 0.999;
      for (int i = 0; i < Gradient.Length; i++) {
        double g = Gradient[i] * scale;
        first[i] = 0.9*first[i] + 0.1*g;
        second[i] = 0.999*second[i] + 0.001*g*g;
        net.weights[i] -= 0.001 * (first[i]/(1.0-beta1)) / (Math.Sqrt(second[i]/(1.0-beta2)) + 1e-8);
        Gradient[i] = 0.0;
      }
    }
  }
}
