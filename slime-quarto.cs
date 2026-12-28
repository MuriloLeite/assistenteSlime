using System;
using System.Collections.Generic;
using System.Globalization;
using System.Text;

// Quarto que surpreende: ele palpita, experimenta, aprende e busca o que ainda tem a ensinar. Sem tela.
public sealed class SlimeQuarto {
    public static readonly string[] Effects = { "nada", "gostoso", "ruim", "queimou", "gelou", "molhou", "grudou", "brilhou" };
    public static readonly string[] Bodies = { "seco", "quente", "frio", "molhado", "grudento" };
    const int Lick = 1, Push = 2, Window = 12, MaxNotes = 30, MaxHits = 200, Cap = 50;
    sealed class Thing { public string Name; public string[] Looks; public int[] Effects; }
    readonly List<Thing> things = new List<Thing>();
    readonly Dictionary<string, int[]> counts = new Dictionary<string, int[]>();
    readonly Dictionary<string, int[]> history = new Dictionary<string, int[]>();   // par: {bits, quantos, último efeito}
    readonly List<string> notes = new List<string>(), hits = new List<string>();
    readonly Random random;
    int bodyLeft;
    string previous = "";
    public int Body { get; private set; }
    public int LastGuess { get; private set; }
    public bool LastHit { get; private set; }
    public bool LastDiscovery { get; private set; }
    public int Tries { get; private set; }
    public int Count { get { return things.Count; } }

    public SlimeQuarto(int seed) { random = new Random(seed); }
    public string Name(int obj) { return things[obj].Name; }

    static bool Clean(string s) { return !String.IsNullOrEmpty(s) && s.Length <= 30 && s.IndexOfAny(new[] { '~', ';', '=', ',', '|', ':' }) < 0; }
    public bool Add(string name, string[] looks, string[] effects) {
        if (!Clean(name) || looks == null || looks.Length == 0 || looks.Length > 6 || effects == null || effects.Length != 4) return false;
        foreach (var l in looks) if (!Clean(l)) return false;
        var e = new int[4];
        for (int i = 0; i < 4; i++) {
            e[i] = effects[i] == "?" ? -1 : Array.IndexOf(Effects, effects[i]);
            if (e[i] < 0 && effects[i] != "?") return false;
        }
        things.Add(new Thing { Name = name, Looks = looks, Effects = e });
        return true;
    }

    static string Pair(string name, int verb) { return name + "|" + verb; }
    string Own(int obj, int verb) { return Pair(things[obj].Name, verb) + "|" + Body; }
    IEnumerable<string> Features(int obj, int verb) {
        foreach (var look in things[obj].Looks) yield return look + "|" + verb;
        yield return "corpo:" + Bodies[Body] + "|" + verb;
    }

    public int Predict(int obj, int verb) {
        var score = new double[Effects.Length];
        Score(score, Own(obj, verb), 3);
        foreach (var key in Features(obj, verb)) Score(score, key, 1);
        int best = 0;
        for (int i = 1; i < score.Length; i++) if (score[i] > score[best] + 1e-9) best = i;
        return best;
    }
    void Score(double[] score, string key, int weight) {
        int[] n;
        if (!counts.TryGetValue(key, out n)) return;
        double total = 0;
        foreach (int c in n) total += c;
        for (int i = 0; i < score.Length; i++) score[i] += weight * Math.Log((n[i] + .5) / (total + 4));
    }
    void Learn(string key, int effect) {
        int[] n;
        if (!counts.TryGetValue(key, out n)) counts[key] = n = new int[Effects.Length];
        if (++n[effect] > Cap) for (int i = 0; i < n.Length; i++) n[i] /= 2;   // o velho pesa menos: dá para desaprender
    }

    public int Do(int obj, int verb) {
        var thing = things[obj];
        int guess = Predict(obj, verb);
        int effect = thing.Effects[verb] >= 0 ? thing.Effects[verb] : random.Next(Effects.Length);
        if (Body == 3 && effect == 3) effect = 0;                  // molhado não queima: chia
        else if (Body == 1 && effect == 4) effect = 5;             // quente derrete o gelo
        else if (Body == 4 && verb == Push) effect = 6;
        bool hit = guess == effect;
        Learn(Own(obj, verb), effect);
        foreach (var key in Features(obj, verb)) Learn(key, effect);

        string pair = Pair(thing.Name, verb);
        int[] h;
        if (!history.TryGetValue(pair, out h)) history[pair] = h = new int[3];
        LastDiscovery = hit && h[1] > 0 && h[0] == 0;
        h[0] = ((h[0] << 1) | (hit ? 1 : 0)) & ((1 << Window) - 1);
        h[1] = Math.Min(Window, h[1] + 1);
        h[2] = effect;

        if (bodyLeft > 0 && --bodyLeft == 0) Body = 0;
        int state = effect == 3 ? 1 : effect == 4 ? 2 : effect == 5 ? 3 : effect == 6 ? 4 : 0;
        if (state > 0) { Body = state; bodyLeft = 3; }

        LastGuess = guess; LastHit = hit; Tries++; previous = pair;
        hits.Add(hit ? "1" : "0"); if (hits.Count > MaxHits) hits.RemoveAt(0);
        notes.Add(thing.Name + "," + verb + "," + guess + "," + effect); if (notes.Count > MaxNotes) notes.RemoveAt(0);
        return effect;
    }

    public double HitRate(int lastN) {
        int n = Math.Min(lastN, hits.Count), ok = 0;
        for (int i = hits.Count - n; i < hits.Count; i++) if (hits[i] == "1") ok++;
        return n == 0 ? 0 : (double)ok / n;
    }
    public string[] Notes(int max) {
        int n = Math.Max(0, Math.Min(max, notes.Count));
        return notes.GetRange(notes.Count - n, n).ToArray();
    }

    // quanto o palpite melhorou neste par: erro da metade antiga menos o da recente
    static double Progress(int[] h) {
        if (h == null || h[1] < 4) return h == null || h[1] == 0 ? .6 : .4;
        int half = h[1] / 2, recent = 0, old = 0;
        for (int i = 0; i < half; i++) { recent += (h[0] >> i) & 1; old += (h[0] >> (i + half)) & 1; }
        return Math.Max(0, (double)(recent - old) / half);
    }
    public int Choose() {
        int n = things.Count * 4;
        if (n == 0) return -1;
        var weight = new double[n];
        double total = 0;
        bool uniform = random.NextDouble() < .1;
        for (int c = 0; c < n; c++) {
            string pair = Pair(things[c / 4].Name, c % 4);
            if (pair == previous) continue;
            int[] h;
            history.TryGetValue(pair, out h);
            int value = h == null ? 0 : h[2] == 1 || h[2] == 7 ? 1 : h[2] == 2 || h[2] == 3 ? -1 : 0;
            weight[c] = uniform ? 1 : Math.Exp(3 * Progress(h) + .8 * value);
            total += weight[c];
        }
        double at = random.NextDouble() * total;
        int pick = 0;
        for (int c = 0; c < n; c++) if (weight[c] > 0) { pick = c; if ((at -= weight[c]) < 0) break; }
        return pick;
    }

    public string Save() {
        var text = new StringBuilder("q1~").Append(Body).Append(',').Append(bodyLeft).Append(',').Append(Tries);
        text.Append('~').Append(String.Join("", hits.ToArray()));
        text.Append('~').Append(String.Join(";", notes.ToArray())).Append('~');
        foreach (var c in counts) {
            text.Append(c.Key).Append('=');
            for (int i = 0; i < c.Value.Length; i++) if (c.Value[i] > 0) text.Append(i).Append(':').Append(c.Value[i]).Append(' ');
            text[text.Length - 1] = ';';
        }
        text.Append('~');
        foreach (var h in history) text.Append(h.Key).Append('=').Append(h.Value[0]).Append(' ').Append(h.Value[1]).Append(' ').Append(h.Value[2]).Append(';');
        return text.ToString();
    }

    static int Number(string s, int min, int max) {
        int n = int.Parse(s, NumberStyles.None, CultureInfo.InvariantCulture);
        if (n < min || n > max) throw new FormatException();
        return n;
    }
    // Ou entra tudo, ou nada muda.
    public void Load(string saved) {
        if (String.IsNullOrEmpty(saved) || saved.Length > 40000) return;
        var fresh = new SlimeQuarto(0);
        try {
            var part = saved.Split('~');
            if (part.Length != 6 || part[0] != "q1") return;
            var head = part[1].Split(',');
            fresh.Body = Number(head[0], 0, Bodies.Length - 1); fresh.bodyLeft = Number(head[1], 0, 3); fresh.Tries = Number(head[2], 0, 100000000);
            if (part[2].Length > MaxHits) return;
            foreach (char c in part[2]) fresh.hits.Add(c == '1' ? "1" : "0");
            foreach (var note in part[3].Split(new[] { ';' }, StringSplitOptions.RemoveEmptyEntries)) {
                var f = note.Split(',');
                if (f.Length != 4 || fresh.notes.Count >= MaxNotes) return;
                Number(f[1], 0, 3); Number(f[2], 0, 7); Number(f[3], 0, 7);
                fresh.notes.Add(note);
            }
            foreach (var entry in part[4].Split(new[] { ';' }, StringSplitOptions.RemoveEmptyEntries)) {
                int eq = entry.IndexOf('=');
                var n = new int[Effects.Length];
                foreach (var item in entry.Substring(eq + 1).Split(' ')) { var kv = item.Split(':'); n[Number(kv[0], 0, 7)] = Number(kv[1], 0, Cap); }
                fresh.counts[entry.Substring(0, eq)] = n;
            }
            foreach (var entry in part[5].Split(new[] { ';' }, StringSplitOptions.RemoveEmptyEntries)) {
                int eq = entry.IndexOf('=');
                var f = entry.Substring(eq + 1).Split(' ');
                fresh.history[entry.Substring(0, eq)] = new[] { Number(f[0], 0, (1 << Window) - 1), Number(f[1], 0, Window), Number(f[2], 0, 7) };
            }
        } catch (Exception) { return; }
        Body = fresh.Body; bodyLeft = fresh.bodyLeft; Tries = fresh.Tries;
        hits.Clear(); hits.AddRange(fresh.hits); notes.Clear(); notes.AddRange(fresh.notes);
        counts.Clear(); foreach (var c in fresh.counts) counts[c.Key] = c.Value;
        history.Clear(); foreach (var h in fresh.history) history[h.Key] = h.Value;
    }
}
