using System;
using System.Collections.Generic;
using System.Globalization;
using System.Text;

// A escolha consulta medidas, nunca interpreta o texto do relato.
public sealed class SlimeStories {
    public enum Kind { Trip, Meal, Study }
    const int Visible=24, Limit=512, MarkLimit=64;
    public bool UseSummaries=true;
    static readonly CultureInfo Inv=CultureInfo.InvariantCulture;
    static readonly string[] Titles={"Exploração","Refeição","Investigação"};
    sealed class Entry {
        public Kind Type;
        public DateTime Time;
        public int Goal;
        public string Text;
        public int Option=-1, Context;
        public double Gain, Cost;
        public string Change;
    }
    internal sealed class Evidence {
        public double Gain, Cost;
        public string Recall;
    }
    internal void Observe(Kind kind,DateTime time,string text,int option,int context,double gain,double cost,string change) {
        Add(kind,time,text,0,change);
        Entry e=entries[entries.Count-1];
        e.Option=option;
        e.Context=context;
        e.Gain=gain;
        e.Cost=cost;
    }
    internal string PreviousTrips(int option,int context,DateTime since,bool effort,out double first,out double second) {
        first=second=0;
        Entry recent=null;
        for (int i=entries.Count-1;i>=0;i--) {
            Entry e=entries[i];
            if (e.Type!=Kind.Trip) continue;
            if (e.Time<since || e.Option!=option || e.Context!=context) break;
            if (recent==null) { recent=e; continue; }
            first=effort ? 1-e.Cost : e.Gain;
            second=effort ? 1-recent.Cost : recent.Gain;
            return "duas visitas de "+e.Time.ToLocalTime().ToString("dd/MM HH:mm",Inv)+" e "+
                recent.Time.ToLocalTime().ToString("dd/MM HH:mm",Inv);
        }
        return null;
    }
    internal bool RepeatedMeal(int option,int context,DateTime since) {
        int count=0;
        for (int i=entries.Count-1;i>=0;i--) {
            Entry e=entries[i];
            if (e.Type!=Kind.Meal) continue;
            if (e.Time<since || e.Option!=option || e.Context!=context) break;
            if (++count==2) return true;
        }
        return false;
    }
    internal int BetterMeal(int option,int context,bool fatigue,double average,DateTime since,out double value) {
        int best=-1;
        value=average+.04;
        for (int i=entries.Count-1;i>=0;i--) {
            Entry e=entries[i];
            if (e.Time<since) break;
            if (e.Type!=Kind.Meal || e.Option<0 || e.Option==option || e.Context!=context) continue;
            double result=fatigue ? e.Cost : e.Gain;
            if (result>=value-1e-9 && result<=1) { best=e.Option; value=result; }
        }
        return best;
    }
    internal Evidence Find(Kind kind,int option,int context) {
        for (int i=entries.Count-1;i>=0;i--) {
            Entry e=entries[i];
            if (e.Type!=kind || e.Option!=option || e.Context!=context) continue;
            return new Evidence { Gain=e.Gain, Cost=e.Cost,
                Recall="Lembro da experiência de "+e.Time.ToLocalTime().ToString("dd/MM HH:mm",Inv)+". "+
                    (kind==Kind.Meal ? "Com "+SlimeRoutine.Fruit[option]+" aliviei "+Percent(e.Gain)+" da fome e "+Percent(e.Cost)+" do cansaço." :
                    "Na visita "+SlimeRefuge.Place(option)+" aliviei "+Percent(e.Gain)+" da curiosidade e gastei "+Percent(e.Cost)+" de cansaço por tela.") };
        }
        return null;
    }
    static string Percent(double n) { return (100*n).ToString("F1",CultureInfo.CurrentCulture)+"%"; }
    public string LastChange(Kind kind) {
        for(int i=entries.Count-1;i>=0;i--) {
            Entry e=entries[i];
            if (e.Type==kind && !string.IsNullOrEmpty(e.Change)) return e.Change;
        }
        return "Ainda não tenho uma mudança de preferência registrada para essa atividade.";
    }
    public string LastDecision(SlimeRefuge home) {
        DateTime time;
        string sleep=home.LastChange(out time);
        for (int i=entries.Count-1;i>=0;i--) {
            Entry e=entries[i];
            if (e.Time<time) break;
            if (!string.IsNullOrEmpty(e.Change)) return e.Change;
        }
        return time==DateTime.MinValue ? "Ainda não registrei uma mudança de preferência no Refúgio." : sleep;
    }
    internal string Change(Kind kind,int choice,string evidence) {
        for(int i=entries.Count-1;i>=0;i--) {
            Entry e=entries[i];
            if (e.Type!=kind || e.Option<0 || e.Change==null) continue;
            if (e.Option==choice) break;
            string[] names=kind==Kind.Meal ? SlimeRoutine.Fruit : SlimeRefuge.Names;
            string before=kind==Kind.Meal ? "Antes comi " : "Antes visitei ";
            return "Mudei de ideia. "+before+names[e.Option]+", agora escolhi "+names[choice]+". "+evidence;
        }
        return "";
    }
    readonly List<Entry> entries=new List<Entry>();
    public int Count { get { return entries.Count; } }
    public int MarkCount { get { return entries.FindAll(e=>!String.IsNullOrEmpty(e.Change)).Count; } }
    void LimitMarks() {
        int seen=0;
        for (int i=entries.Count-1;i>=0;i--) {
            if (String.IsNullOrEmpty(entries[i].Change)) continue;
            if (++seen>MarkLimit) entries[i].Change=null;
        }
    }
    public sealed class Summary {
        public int Samples, Days, Exceptions, Neutral;
        public DateTime First, Last;
        public double Gain, Cost;
    }
    // Reconstituído das fontes retidas, inclusive depois de Forget ou de uma recarga parcial.
    public Summary Summarize(Kind kind,int option,int context) {
        if (!UseSummaries) return null;
        var result=new Summary();
        var days=new HashSet<DateTime>();
        foreach (Entry e in entries) {
            if (e.Type!=kind || e.Option!=option || e.Context!=context || e.Option<0) continue;
            if (result.Samples++==0) result.First=e.Time;
            result.Last=e.Time;
            days.Add(e.Time.Date);
            result.Gain+=e.Gain;
            result.Cost+=e.Cost;
            if (e.Gain==e.Cost) result.Neutral++;
            if (e.Gain<e.Cost) result.Exceptions++;
        }
        result.Days=days.Count;
        if (result.Days<2) return null;
        result.Gain/=result.Samples;
        result.Cost/=result.Samples;
        return result;
    }
    internal void Add(Kind kind, DateTime time, string text, int goal=0, string change="") {
        if (entries.Count==Limit) entries.RemoveAt(0);
        entries.Add(new Entry { Type=kind, Time=time, Text=text, Goal=goal, Change=change });
        if (!String.IsNullOrEmpty(change)) LimitMarks();
    }
    internal void Forget(bool sleep) {
        entries.RemoveAll(e=>sleep ? e.Goal==1 : e.Goal!=1);
    }
    internal string Latest(Kind kind) {
        for (int i=entries.Count-1;i>=0;i--) if (entries[i].Type==kind) return entries[i].Text;
        return null;
    }
    public string Recall(Kind kind) {
        return Latest(kind) ?? "Ainda não guardei uma lembrança desse tipo.";
    }
    public string Report(string filter, SlimeRefuge home) {
        var lines=new List<string>();
        int[] shown=new int[3];
        int rest=0;
        bool sleep=filter=="" || filter=="Sleep";
        for (int i=entries.Count-1;i>=0;i--) {
            Entry e=entries[i];
            if (filter!="" && filter!=e.Type.ToString()) continue;
            if (shown[(int)e.Type]++>=Visible) continue;
            while (sleep && rest<home.MemoryCount && home.MemoryTime(rest)>e.Time)
                lines.Add(home.MemoryTitle(rest)+"\n"+home.MemoryText(rest++));
            lines.Add(Titles[(int)e.Type]+"   ·   "+e.Time.ToLocalTime().ToString("dd/MM/yyyy HH:mm:ss",Inv)+"\n"+e.Text);
        }
        while (sleep && rest<home.MemoryCount)
            lines.Add(home.MemoryTitle(rest)+"\n"+home.MemoryText(rest++));
        return lines.Count==0 ? "Ainda não guardei uma lembrança desse tipo." : string.Join("\n\n",lines.ToArray());
    }
    public string Save() {
        var rows=new List<string>{"1"};
        foreach (Entry e in entries) {
            string row=((int)e.Type).ToString(Inv)+","+e.Time.Ticks.ToString(Inv)+","+e.Goal.ToString(Inv)+","+
                Convert.ToBase64String(Encoding.UTF8.GetBytes(e.Text));
            if (e.Type==Kind.Study && !string.IsNullOrEmpty(e.Change))
                row+=","+Convert.ToBase64String(Encoding.UTF8.GetBytes(e.Change));
            if (e.Option>=0) row+=","+e.Option.ToString(Inv)+","+e.Context.ToString(Inv)+","+
                e.Gain.ToString("R",Inv)+","+e.Cost.ToString("R",Inv)+","+
                (e.Change==null ? "-" : Convert.ToBase64String(Encoding.UTF8.GetBytes(e.Change)));
            rows.Add(row);
        }
        return string.Join("|",rows.ToArray());
    }
    public void Load(string data, DateTime now) {
        entries.Clear();
        if (string.IsNullOrEmpty(data)) return;
        string[] rows=data.Split('|');
        if (rows[0]!="1") return;
        DateTime previous=DateTime.MinValue;
        for (int i=Math.Max(1,rows.Length-Limit);i<rows.Length;i++) {
            string[] fields=rows[i].Split(',');
            int kind,goal;
            long ticks;
            if ((fields.Length!=4 && fields.Length!=5 && fields.Length!=9) || !int.TryParse(fields[0],out kind) || kind<0 || kind>2 ||
                !long.TryParse(fields[1],out ticks) || ticks<previous.Ticks || ticks>now.Ticks ||
                !int.TryParse(fields[2],out goal) || goal<0 || goal>100000005 || goal==6 ||
                (kind==2)!=(goal>0) || fields[3].Length>4096) continue;
            try {
                string value=new UTF8Encoding(false,true).GetString(Convert.FromBase64String(fields[3]));
                if (string.IsNullOrWhiteSpace(value)) continue;
                var date=new DateTime(ticks,DateTimeKind.Utc);
                if (fields.Length==4) Add((Kind)kind,date,value,goal);
                else if (fields.Length==5) {
                    if (kind!=2 || fields[4].Length>4096) continue;
                    Add(Kind.Study,date,value,goal,new UTF8Encoding(false,true).GetString(Convert.FromBase64String(fields[4])));
                }
                else {
                    int option,context;
                    double gain,cost;
                    if (kind==2 || !int.TryParse(fields[4],out option) || option<0 || option>(kind==0 ? 2 : 3) ||
                        !int.TryParse(fields[5],out context) || context<0 || context>(kind==0 ? 3 : 1) ||
                        !double.TryParse(fields[6],NumberStyles.Float,Inv,out gain) || !(gain>=0 && gain<=1) ||
                        !double.TryParse(fields[7],NumberStyles.Float,Inv,out cost) || !(cost>=0 && cost<=1) ||
                        fields[8].Length>4096) continue;
                    string change=fields[8]=="-" ? null : new UTF8Encoding(false,true).GetString(Convert.FromBase64String(fields[8]));
                    Observe((Kind)kind,date,value,option,context,gain,cost,change);
                }
                previous=date;
            } catch (FormatException) { continue; }
              catch (DecoderFallbackException) { continue; }
        }
    }
}
