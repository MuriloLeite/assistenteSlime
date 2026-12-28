using System;
using System.Globalization;
using System.Text;

// O registro contém somente contagens e diferenças de perdas. Nunca lê texto ou janelas.
public sealed class SlimeReview {
  private static readonly CultureInfo Invariant = CultureInfo.InvariantCulture;
  private static readonly CultureInfo Local = CultureInfo.GetCultureInfo("pt-BR");
  private sealed class Day {
    internal bool HasNetwork;
    internal readonly int[] Counts = new int[SlimeGate.Heads];
    internal readonly double[] Gains = new double[SlimeGate.Heads];
    internal int Applied;
    internal double AppliedGain;
  }
  private readonly Day[] days = new Day[43];
  private readonly DateTime start;
  private int latest = -1;
  private bool earned;
  public bool Stalled { get { return latest == 42 && !earned; } }
  public bool Dirty { get; private set; }

  public SlimeReview(DateTime utc) {
    start = utc.Date;
  }

  public void Attach(SlimeGate gate) {
    gate.Scored = Record;
  }

  public void Observe(DateTime utc, bool hasNetwork) {
    int index = (utc.Date-start).Days;
    if (index < 0 || index < latest) return;
    if (index >= 42) {
      if (latest == 42 || earned) return;
      int registered = 0;
      foreach (Day day in days) if (day != null) registered++;
      if (registered < 42) return;
      index = 42;
    }
    if (days[index] == null) {
      days[index] = new Day();
      latest = index;
      Dirty = true;
    }
    if (hasNetwork && !days[index].HasNetwork) {
      days[index].HasNetwork = true;
      Dirty = true;
    }
  }

  private void Record(DateTime date, int head, bool applied, double gain) {
    int index = (date.Date-start).Days;
    if (index < 0 || index >= days.Length || days[index] == null) return;
    Day day = days[index];
    day.Counts[head]++;
    day.Gains[head] += gain;
    if (applied) {
      earned = true;
      day.Applied++;
      day.AppliedGain += gain;
    }
    Dirty = true;
  }

  public void Saved() { Dirty = false; }

  public string Save() {
    var text = new StringBuilder(start.ToString("yyyy-MM-dd", Invariant));
    for (int i = 0; i <= latest; i++) {
      Day day = days[i];
      if (day == null) continue;
      text.AppendFormat(Invariant, "\n{0}|{1}|{2}|{3:R}", i, day.HasNetwork ? 1 : 0, day.Applied, day.AppliedGain);
      for (int h = 0; h < SlimeGate.Heads; h++)
        text.AppendFormat(Invariant, "|{0}|{1:R}", day.Counts[h], day.Gains[h]);
    }
    return text.ToString();
  }

  public static SlimeReview Parse(string record) {
    if (string.IsNullOrEmpty(record)) return null;
    string[] lines = record.Split('\n');
    DateTime date;
    if (lines.Length > 44 || !DateTime.TryParseExact(lines[0], "yyyy-MM-dd", Invariant,
        DateTimeStyles.AssumeUniversal | DateTimeStyles.AdjustToUniversal, out date)) return null;
    var review = new SlimeReview(date);
    try {
      for (int i = 1; i < lines.Length; i++) {
        string[] p = lines[i].Split('|');
        if (p.Length != 12 || (p[1] != "0" && p[1] != "1")) return null;
        int index = int.Parse(p[0], Invariant);
        if (index <= review.latest || index >= review.days.Length) return null;
        var day = new Day { HasNetwork = p[1] == "1", Applied = int.Parse(p[2],Invariant),
                            AppliedGain = double.Parse(p[3],Invariant) };
        long count = 0;
        for (int h = 0; h < SlimeGate.Heads; h++) {
          day.Counts[h] = int.Parse(p[4+h*2],Invariant);
          day.Gains[h] = double.Parse(p[5+h*2],Invariant);
          if (day.Counts[h] < 0 || double.IsNaN(day.Gains[h]) || double.IsInfinity(day.Gains[h])) return null;
          count += day.Counts[h];
        }
        if (day.Applied < 0 || day.Applied > count || double.IsNaN(day.AppliedGain) ||
            double.IsInfinity(day.AppliedGain) || (!day.HasNetwork && count != 0)) return null;
        review.earned |= day.Applied > 0;
        review.days[index] = day;
        review.latest = index;
      }
    } catch (FormatException) { return null; }
      catch (OverflowException) { return null; }
    return review;
  }

  private static string Cell(int count, double gain) {
    return count == 0 ? "—" : count + " / " + (gain/count).ToString("+0.0000;-0.0000;0.0000", Local);
  }

  public string Markdown() {
    int recorded = 0, evaluated = 0, worse = 0, controlled = 0;
    var rows = new StringBuilder();
    for (int i = 0; i < 21 && i <= latest; i++) {
      Day day = days[i];
      rows.Append("| ").Append(start.AddDays(i).ToString("dd/MM/yyyy", Invariant)).Append(" | ");
      if (day == null) rows.Append("Sem registro | — | — | — | — | — |");
      else {
        recorded++;
        int count = 0;
        foreach (int n in day.Counts) count += n;
        if (count > 0) evaluated++;
        if (day.Applied > 0) controlled++;
        if (day.AppliedGain < 0) worse++;
        rows.Append(!day.HasNetwork ? "Sem rede" : count == 0 ? "Sem exemplos" : "Avaliado");
        for (int h = 0; h < SlimeGate.Heads; h++) rows.Append(" | ").Append(Cell(day.Counts[h],day.Gains[h]));
        rows.Append(" | ").Append(Cell(day.Applied,day.AppliedGain)).Append(" |");
      }
      rows.Append('\n');
    }
    return String.Format(Local, "Período UTC de {0:dd/MM/yyyy} a {1:dd/MM/yyyy}. Dias com registro: {2} de 21. " +
        "Dias com comparação: {3}. Dias com decisões do Instinto avaliadas: {4}. Dias com perda no comando: {5}.\n\n" +
        "Cada célula mostra exemplos / ganho médio sobre a versão 7.0. A última coluna inclui só previsões sob comando da rede. " +
        "Enquanto o período estiver aberto, o dia atual é parcial. Um traço indica ausência de exemplos.\n\n" +
        "| Dia | Estado | Ações | Falas | Situação | Presença | No comando |\n" +
        "| --- | --- | ---: | ---: | ---: | ---: | ---: |\n{6}",
        start, start.AddDays(20), recorded, evaluated, controlled, worse, rows.ToString().TrimEnd('\n'));
  }
}
