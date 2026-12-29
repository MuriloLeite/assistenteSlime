using System;
using System.Globalization;
using System.Collections.Generic;

// O ambiente afeta a recuperação. A escolha só consulta experiências anteriores.
public sealed class SlimeRefuge {
    // A evidência da dupla pertence a uma geração. Uma sugestão herdada
    // pode ser testada, mas não equivale a duas escolhas independentes.
    internal sealed class PairEvidence {
        internal int Generation, Choice=-1, Matches;
        internal readonly double[] Gain, Count;
        internal PairEvidence(int options) {
            Gain=new double[options];
            Count=new double[options];
        }
        internal void Start(int generation) {
            if (Generation==generation) return;
            Generation=generation;
            Choice=-1;
            Matches=0;
            Array.Clear(Count,0,Count.Length);
            Array.Clear(Gain,0,Gain.Length);
        }
        internal int Shared { get { return Matches>=2 ? Choice : -1; } }
        internal void Observe(int twin,double result,int parent,bool independent) {
            if (Generation<=0 || twin<0 || twin>=Count.Length) return;
            Count[twin]++;
            Gain[twin]+=(result-Gain[twin])/Count[twin];
            if (independent) Confirm(twin,result,parent);
        }
        internal void Confirm(int twin,double result,int parent) {
            if (parent!=twin || result<=0) {
                Choice=-1;
                Matches=0;
                return;
            }
            Matches=Choice==twin ? Math.Min(2,Matches+1) : 1;
            Choice=twin;
        }
        internal string Save() {
            var data=new List<string> { Generation.ToString(Invariant), Choice.ToString(Invariant), Matches.ToString(Invariant) };
            for (int i=0;i<Count.Length;i++) {
                data.Add(Count[i].ToString(Invariant));
                data.Add(Gain[i].ToString("R",Invariant));
            }
            return string.Join(";",data.ToArray());
        }
        internal void Load(string row,int generation) {
            string[] fields=row.Split(';');
            if (fields.Length!=3+Count.Length*2) return;
            int gen,choice,matches;
            if (!int.TryParse(fields[0],out gen) || gen!=generation || gen<1 ||
                !int.TryParse(fields[1],out choice) || choice< -1 || choice>=Count.Length ||
                !int.TryParse(fields[2],out matches) || matches<0 || matches>2 || (choice<0)!=(matches==0)) return;
            var counts=new double[Count.Length];
            var gains=new double[Gain.Length];
            for (int i=0;i<Count.Length;i++) {
                if (!double.TryParse(fields[3+2*i],NumberStyles.Float,Invariant,out counts[i]) ||
                    !(counts[i]>=0 && counts[i]<=10000000) || counts[i]!=Math.Floor(counts[i]) ||
                    !double.TryParse(fields[4+2*i],NumberStyles.Float,Invariant,out gains[i]) ||
                    !(gains[i]>=-1 && gains[i]<=1) || (counts[i]==0 && gains[i]!=0)) return;
            }
            if (choice>=0 && counts[choice]<matches) return;
            Generation=gen;
            Choice=choice;
            Matches=matches;
            Array.Copy(counts,Count,Count.Length);
            Array.Copy(gains,Gain,Gain.Length);
        }
    }
    public bool UseFamilyCommunication=true;
    readonly PairEvidence sleepPair=new PairEvidence(3);
    int twinChoice=-1;
    public int SharedTraditionSite { get { return sleepPair.Shared; } }
    public int TwinVisits(int site) { return (int)sleepPair.Count[site]; }
    public int ChooseTwinBed() {
        if (generation==0 || sleeping==null || Goals.Paused) return -1;
        if (twinChoice>=0 || napTime>0) return TwinBed;
        int site=0;
        double best=double.MinValue;
        for (int i=0;i<3;i++) {
            double score=sleepPair.Count[i]>0 ? sleepPair.Gain[i] : RateAt(i)-1;
            if (score>best) { site=i; best=score; }
        }
        twinChoice=site;
        practicing=true;
        return site;
    }
    static readonly CultureInfo Invariant = CultureInfo.InvariantCulture;
    internal static readonly string[] Names = { "Alcova", "Jardim", "Janela" };
    public SlimeGoals Goals { get; private set; }
    static readonly double[] Light = { .08, .30, .65 };
    static readonly double[] Heat = { 0, 1, -2 };
    static readonly double[] Exposure = { .05, .15, .35 };
    readonly int[] count = new int[3];
    readonly double[] expected = new double[3];
    readonly int[] recent = new int[3];
    int episodes;
    DateTime clock;
    double before, elapsed;
    int current = -1;
    // Só o sono concluído deixa um episódio. Previsões e sonhos não entram no histórico.
    public const int Capacity = 24;
    readonly List<Rest> memories = new List<Rest>(Capacity);
    Rest sleeping;
    int chosen = -1, sleepRevision;
    enum Goal { First, Compare, Best, Other, Experiment, Learned, Remembered }
    Goal goal;
    public int MemoryCount { get { return memories.Count; } }
    public string LastChoice { get { return Recall(-1); } }

    sealed class Rest {
        public int Id, Site, Lamp, Pillow, Previous;
        public DateTime At;
        public Goal Goal;
        public double Pressure, After, Seconds, Temperature, Forecast, PreviousScore, Recovery;
        public bool Changed;
        public string Save() {
            return string.Join(";", new string[] { Id.ToString(Invariant), Site.ToString(Invariant),
                At.Ticks.ToString(Invariant), ((int)Goal).ToString(Invariant),
                Lamp.ToString(Invariant), Pillow.ToString(Invariant), Temperature.ToString("R",Invariant),
                Pressure.ToString("R",Invariant), After.ToString("R",Invariant), Seconds.ToString("R",Invariant),
                Forecast.ToString("R",Invariant), Previous.ToString(Invariant), PreviousScore.ToString("R",Invariant),
                Changed ? "1" : "0" });
        }
        public static Rest Read(string row) {
            var f = row.Split(';');
            if (f.Length != 14) throw new FormatException();
            var e = new Rest {
                Id=int.Parse(f[0],Invariant), Site=int.Parse(f[1],Invariant),
                At=new DateTime(long.Parse(f[2],Invariant),DateTimeKind.Utc),
                Goal=(Goal)int.Parse(f[3],Invariant), Lamp=int.Parse(f[4],Invariant),
                Pillow=int.Parse(f[5],Invariant), Temperature=Number(f[6],30),
                Pressure=Number(f[7],1), After=Number(f[8],1), Seconds=Number(f[9],31536000),
                Forecast=Number(f[10],2), Previous=int.Parse(f[11],Invariant),
                PreviousScore=Number(f[12],2), Changed=f[13]=="1"
            };
            if (e.Site<0 || e.Site>2 || e.Lamp < -1 || e.Lamp>2 || e.Pillow<0 || e.Pillow>2 ||
                e.Previous < -1 || e.Previous>2 || !Enum.IsDefined(typeof(Goal),e.Goal) ||
                e.Seconds<30 || e.After<=0 || e.After>=e.Pressure || (f[13]!="0" && f[13]!="1"))
                throw new FormatException();
            e.Recovery=Measure(e.Pressure,e.After,e.Seconds);
            if (e.Recovery < .1 || e.Recovery > 2) throw new FormatException();
            return e;
        }
    }

    static double Measure(double start, double end, double seconds) {
        return 1500 * Math.Log(start / end) / seconds;
    }
    static string Rate(double value) { return "×" + value.ToString("F2",CultureInfo.CurrentCulture); }
    internal static string Place(int site) { return site==0 ? "na Alcova" : site==1 ? "no Jardim" : "na Janela"; }
    static string LightAt(Rest e) { return e.Lamp==e.Site ? "luz acesa" : "luz apagada"; }
    string Explain(Rest e) {
        if (e.Goal==Goal.Remembered) {
            Rest source=Similar(e.Site,e.Lamp,e.Pillow,e.Id);
            string evidence=source==null ? "Lembrei de um descanso em condições parecidas." :
                "No descanso #"+source.Id+" "+Place(e.Site)+" ("+LightAt(source)+
                (source.Pillow==source.Site ? ", com almofada" : ", sem almofada")+") recuperei "+Rate(source.Recovery)+".";
            return evidence+" Por isso, preferi dormir "+Place(e.Site)+" com previsão de "+Rate(e.Forecast)+".";
        }
        if (e.Goal==Goal.Experiment) return "Dormi " + Place(e.Site) + " para testar se eu me recuperaria melhor.";
        if (e.Goal==Goal.Learned) return "Dormi " + Place(e.Site) + " porque confirmei a melhora em dois descansos.";
        if (e.Goal==Goal.First) return "Escolhi dormir " + Place(e.Site) + " para conhecer esse canto.";
        if (e.Goal==Goal.Compare) return "Voltei a dormir " + Place(e.Site) + " depois de 12 ou mais descansos em outros cantos. Queria comparar de novo.";
        if (e.Goal==Goal.Other) return "Dormi " + Place(e.Site) + " sem escolher o canto.";
        if (e.Previous>=0 && e.Previous!=e.Site) {
            Rest prior=memories.Find(r => r.Id==e.Id-1 && r.Site==e.Previous);
            if (prior!=null) {
                string result="No descanso #" + prior.Id + ", " + Place(prior.Site) +
                    " (" + LightAt(prior) + (prior.Changed ? " no início" : "") +
                    "), " + (prior.Forecast>0 ? "eu esperava " + Rate(prior.Forecast) + " e medi " : "medi ") +
                    Rate(prior.Recovery) + ". ";
                return result + "Escolhi dormir " + Place(e.Site) + " porque a previsão ali era melhor: " +
                    Rate(e.Forecast) + " contra " + Rate(e.PreviousScore) + " " + Place(e.Previous) + ".";
            }
        }
        return "Escolhi dormir " + Place(e.Site) + " porque era o canto com a melhor previsão de recuperação (" + Rate(e.Forecast) + ").";
    }
    public string Recall(int site) {
        for (int i=memories.Count-1; i>=0; i--) {
            Rest e=memories[i];
            if (e.Id==(site<0 ? episodes : recent[site])) return Explain(e);
        }
        if (site>=0 && count[site]==0) return "Ainda não dormi " + Place(site) + ".";
        return episodes==0 ? "Ainda não completei um descanso no Refúgio." :
            "Tenho a experiência acumulada, mas não guardei os detalhes desse descanso.";
    }
    public string LastChange() {
        DateTime time;
        return LastChange(out time);
    }
    internal string LastChange(out DateTime time) {
        time=DateTime.MinValue;
        for (int i=memories.Count-1; i>0; i--) {
            Rest e=memories[i], prior=memories[i-1];
            if (prior.Id!=e.Id-1 || prior.Site!=e.Previous || e.Site==prior.Site) continue;
            if (e.Goal==Goal.Remembered ||
                (e.Goal==Goal.Best && prior.Goal==Goal.Best && e.Forecast>e.PreviousScore)) {
                time=e.At;
                return "Mudei de ideia no descanso #" + e.Id + ". " + Explain(e);
            }
        }
        return "Ainda não tenho dois descansos registrados que mostrem uma mudança de preferência.";
    }
    internal DateTime MemoryTime(int index) { return memories[memories.Count-1-index].At; }
    public string MemoryTitle(int index) {
        Rest e=memories[memories.Count-1-index];
        return "#" + e.Id + "   " + Names[e.Site] + "   ·   " + e.At.ToLocalTime().ToString("dd/MM/yyyy HH:mm",Invariant);
    }
    public string MemoryText(int index) {
        Rest e=memories[memories.Count-1-index];
        string prediction=e.Forecast>0 ? "Eu esperava " + Rate(e.Forecast) + "." : "Era minha primeira vez ali.";
        return Explain(e) + "\n\nQuando me deitei: " + LightAt(e) + ", " +
            (e.Pillow==e.Site ? "com almofada" : "sem almofada") + ", " +
            e.Temperature.ToString("F1",CultureInfo.CurrentCulture) + " °C." +
            (e.Changed ? " A luz ou a almofada mudou durante o sono." : "") +
            "\n" + prediction + " Minha recuperação foi " + Rate(e.Recovery) + " em " +
            TimeSpan.FromSeconds(Math.Round(e.Seconds)).ToString("c",Invariant) + " de sono." +
            "\nPressão de sono: " + e.Pressure.ToString("P1") + " → " + e.After.ToString("P1") + ".";
    }
    // A tradição resume resultados da família. Ela nunca vira uma lembrança pessoal.
    sealed class Habit {
        public int Site, Origin, First, Last, Tests, Successes;
        public double Mean, LastRate;
        public string Save() {
            return string.Join(";",new string[] { Site.ToString(Invariant), Origin.ToString(Invariant),
                First.ToString(Invariant), Last.ToString(Invariant), Mean.ToString("R",Invariant),
                Tests.ToString(Invariant), Successes.ToString(Invariant), LastRate.ToString("R",Invariant) });
        }
        public static Habit Read(string row, int total, int child) {
            var f=row.Split(';');
            if (f.Length!=8) throw new FormatException();
            var h=new Habit { Site=int.Parse(f[0],Invariant), Origin=int.Parse(f[1],Invariant),
                First=int.Parse(f[2],Invariant), Last=int.Parse(f[3],Invariant), Mean=Number(f[4],2),
                Tests=int.Parse(f[5],Invariant), Successes=int.Parse(f[6],Invariant), LastRate=Number(f[7],2) };
            if (h.Site<0 || h.Site>2 || h.Origin<0 || h.Last>total ||
                h.Tests<0 || h.Tests>total || h.Successes<0 || h.Successes>h.Tests ||
                (h.Tests==0)!=(h.LastRate==0)) throw new FormatException();
            if (child>0 && h.Origin==child && h.Tests==0 && h.First==0 && h.Last==0 && h.Mean==0) return h;
            int needed=child>0 && h.Origin==child ? h.Tests : 3;
            if (h.First<1 || h.Last-h.First+1<needed || h.Mean<1.10) throw new FormatException();
            return h;
        }
    }
    Habit habit;
    int generation, parentGeneration, retiredAt, retiredSite=-1, previousOrigin;
    internal int ChildGeneration { get { return generation; } }
    internal int ParentGeneration { get { return parentGeneration; } }
    double retiredRate;
    bool Testing { get { return habit!=null && habit.Origin==generation && generation>0; } }
    double napTime, napRecovery;
    bool practicing;
    public int TraditionSite { get { return habit==null || Testing ? -1 : habit.Site; } }
    public int SharedTests { get { return habit==null ? 0 : habit.Tests; } }
    public int Confirmations { get { return habit==null ? 0 : habit.Successes; } }
    public int InheritedSite { get { return generation>0 && UseFamilyCommunication ? TraditionSite : -1; } }
    public int ConfirmedByTwin { get; private set; }
    public int TwinBed {
        get { return !practicing || sleeping==null ? -1 : twinChoice>=0 ? twinChoice :
            UseFamilyCommunication && habit!=null ? habit.Site : -1; }
    }
    public string Tradition {
        get {
            if (habit==null) return retiredSite<0 ? "Ainda estou descobrindo onde vale a pena dormir." :
                "Deixei de passar adiante o costume de dormir " + Place(retiredSite) +
                ". A recuperação deixou de compensar.";
            if (Testing) return "Deixei o costume da geração " + previousOrigin + " de dormir " + Place(retiredSite) +
                " após medir " + Rate(retiredRate) + ". O gêmeo da geração " + generation + " está testando dormir " +
                Place(habit.Site) + ". Já fez " + habit.Tests + " de 3 cochilos.";
            string source="Aprendi a dormir " + Place(habit.Site) + " na geração " + habit.Origin +
                ". Três descansos entre #" + habit.First + " e #" + habit.Last +
                " deram uma recuperação média de " + Rate(habit.Mean) + ".";
            if (retiredSite>=0 && habit.First>retiredAt) source+=" Antes, a geração " + previousOrigin +
                " dormia " + Place(retiredSite) + ". A última recuperação ali foi " + Rate(retiredRate) + ".";
            if (generation>0 && UseFamilyCommunication) source+=" Passei o costume ao gêmeo da geração " + generation + ".";
            if (SharedTraditionSite==habit.Site) source+=" Os dois escolheram esse canto de forma independente em duas ocasiões.";
            if (habit.Tests>0) source+=" Na família, o costume funcionou em " + habit.Successes +
                " de " + habit.Tests + " cochilos do gêmeo. Última recuperação " + Rate(habit.LastRate) + ".";
            return source;
        }
    }
    void Retire(double rate) {
        ConfirmedByTwin=-1;
        retiredAt=episodes;
        retiredSite=habit.Site;
        previousOrigin=habit.Origin;
        retiredRate=rate;
        habit=null;
        practicing=false;
        if (generation==0) return;
        int alternative=(retiredSite+1)%3, other=(retiredSite+2)%3;
        if (expected[other]>expected[alternative]) alternative=other;
        if (expected[alternative]>0 && Lamp!=alternative)
            habit=new Habit { Site=alternative, Origin=generation };
    }
    void LearnHabit(int parent) {
        if (habit!=null || LastSite<0 || count[0]==0 || count[1]==0 || count[2]==0) return;
        int n=0, first=0;
        Rest latest=memories[memories.Count-1];
        double sum=0;
        for (int i=memories.Count-1; i>=0; i--) {
            Rest r=memories[i];
            if (r.Id<=retiredAt) break;
            if (r.Site!=LastSite) continue;
            if (r.Pillow!=latest.Pillow || r.Lamp!=latest.Lamp) break;
            if (r.Changed || r.Lamp==r.Site || r.Recovery<1.10 || r.Goal==Goal.Other) return;
            sum+=r.Recovery;
            first=r.Id;
            if (++n==3) break;
        }
        if (n<3) return;
        for (int i=0; i<3; i++)
            if (i!=LastSite && sum/3 < expected[i]+.05) return;
        habit=new Habit { Site=LastSite, Origin=parent, First=first, Last=episodes, Mean=sum/3 };
    }
    public void SplitFamily(int child) {
        if (child<1 || child==generation) return;
        sleepPair.Start(child);
        twinChoice=-1;
        ConfirmedByTwin=-1;
        if (Testing) habit=null;
        practicing=false;
        generation=child;
        parentGeneration=child-1;
        LearnHabit(child-1);
    }
    public void JoinFamily() {
        ConfirmedByTwin=-1;
        if (Testing) {
            if (habit.Successes<3) habit=null;
            else {
                if (UseFamilyCommunication) expected[habit.Site]=habit.Mean;
                Reason="O gêmeo da geração " + generation + " me ensinou a descansar " +
                    Place(habit.Site) + ". A recuperação média foi " + Rate(habit.Mean) + ".";
            }
        }
        if (generation>0) parentGeneration=generation;
        generation=0;
        twinChoice=-1;
        practicing=false;
    }
    // Só conta o tempo em que o gêmeo já chegou ao canto e está dormindo.
    public void TickTwin(double seconds, bool resting) {
        if (!practicing || sleeping==null) return;
        if (!resting && napTime==0) return;
        if (!resting || seconds<=0 || seconds>120 || double.IsNaN(seconds)) {
            practicing=false;
            return;
        }
        if (sleeping.Changed || Goals.Paused) { practicing=false; return; }
        napTime+=seconds;
        int site=TwinBed;
        if (site<0) { practicing=false; return; }
        napRecovery+=seconds*RateAt(site);
    }
    void UpdateHabit(Rest rest) {
        if (practicing && napTime>=30 && twinChoice>=0 && !rest.Changed && !Goals.Paused) {
            sleepPair.Observe(twinChoice,napRecovery/napTime-1,rest.Site,
                rest.Goal!=Goal.Other && rest.Recovery>1 && sleepRevision==Goals.Revision);
        }
        if (habit!=null && practicing && napTime>=30 && (twinChoice<0 || twinChoice==habit.Site) && (!Testing || habit.Tests<3)) {
            double rate=napRecovery/napTime;
            habit.Tests++;
            habit.LastRate=rate;
            if (rate>=1.10) habit.Successes++;
            if (Testing) {
                if (rate<1.10 || rate<retiredRate+.05) habit=null;
                else {
                    if (habit.Tests==1) habit.First=episodes;
                    habit.Last=episodes;
                    habit.Mean+=(rate-habit.Mean)/habit.Tests;
                }
            } else {
                ConfirmedByTwin=rate>=1.10 ? habit.Site : -1;
                if (rate<1 || habit.Tests-habit.Successes>=5) Retire(rate);
            }
        }
        practicing=false;
        twinChoice=-1;
        if (habit!=null && !Testing && rest.Site==habit.Site && rest.Recovery<1.05) Retire(rest.Recovery);
        if (habit!=null && !Testing && rest.Site==habit.Site && !rest.Changed && rest.Goal!=Goal.Other) {
            double alternative=0;
            for (int i=0;i<3;i++) if (i!=rest.Site) alternative=Math.Max(alternative,expected[i]);
            if (rest.Recovery<alternative && expected[rest.Site]<alternative) Retire(rest.Recovery);
        }
        if (generation==0) LearnHabit(parentGeneration);
    }
    public void ForgetSleep() {
        Goals.Clear(true);
        sleepPair.Start(0);
        twinChoice=-1;
        ConfirmedByTwin=-1;
        habit=null;
        retiredAt=0;
        retiredSite=-1;
        retiredRate=0;
        previousOrigin=0;
        practicing=false;
        memories.Clear();
        Array.Clear(count,0,3); Array.Clear(expected,0,3); Array.Clear(recent,0,3);
        episodes=0; LastRecovery=0;
        sleeping=null; chosen=current=LastSite=-1;
        Reason="Ainda não dormi no Refúgio.";
    }
    public int Pillow { get; private set; }
    public int Lamp { get; private set; }
    public double Water { get; private set; }
    public double Growth { get; private set; }
    public int LastSite { get; private set; }
    public double LastRecovery { get; private set; }
    public double LastSleepBenefit {
        get {
            if (memories.Count==0) return double.NaN;
            Rest rest=memories[memories.Count-1];
            if (rest.Changed) return double.NaN;
            double ordinary=rest.Pressure*Math.Exp(-rest.Seconds/1500);
            return 1.2*(ordinary*ordinary-rest.After*rest.After);
        }
    }
    public string Reason { get; private set; }
    public int Current { get { return current; } }
    public int Episodes { get { return episodes; } }
    public int Visits(int site) { return count[site]; }
    public double Expected(int site) { return expected[site]; }
    public string Name(int site) { return Names[site]; }
    public double Brightness(int site) { return Lamp == site ? 1 : Light[site]; }
    public double Temperature(int site) {
        return 20 + Heat[site] + 1.5 * Math.Sin((clock.TimeOfDay.TotalHours - 8) * Math.PI / 12);
    }
    public double Interruption(int site) { return Exposure[site]; }

    public SlimeRefuge(DateTime now) {
        Goals=new SlimeGoals(now);
        ConfirmedByTwin=-1;
        clock = now.ToUniversalTime();
        Water = .75;
        Pillow = 0;
        Lamp = LastSite = -1;
        Reason = "Ainda não dormi no Refúgio.";
    }

    public void Advance(DateTime now) {
        now = now.ToUniversalTime();
        Goals.Advance(now);
        if (now <= clock) return;
        double hours = (now - clock).TotalHours;
        double used = Math.Min(Water, hours / 36.0);
        Growth = Math.Min(1, Growth + used * .5);
        Water -= used;
        clock = now;
    }
    public void Refill() { Water = 1; }
    public void MovePillow(int site) {
        if (site < 0 || site >= 3) throw new ArgumentOutOfRangeException("site");
        if (sleeping != null && (Pillow==current) != (site==current)) sleeping.Changed=true;
        Pillow = site;
    }
    public void ToggleLight(int site) {
        if (site < 0 || site >= 3) throw new ArgumentOutOfRangeException("site");
        if (sleeping != null && (Lamp==current || site==current)) sleeping.Changed=true;
        Lamp = Lamp == site ? -1 : site;
    }
    public double RecoveryRate {
        get { return current<0 ? 1 : RateAt(current); }
    }
    double RateAt(int site) {
        double temperature = Math.Abs(Temperature(site) - 20);
        double rate = 1.48 - .72 * Brightness(site) - .045 * temperature - .35 * Exposure[site];
        if (Pillow == site) rate += .05;
        return Math.Max(.4, Math.Min(1.6, rate));
    }
    Rest Similar(int site,int lamp,int pillow,int beforeId) {
        for (int i=memories.Count-1;i>=0;i--) {
            Rest r=memories[i];
            if (r.Id<beforeId && r.Site==site && !r.Changed && r.Goal!=Goal.Other &&
                (r.Lamp==site)==(lamp==site) && (r.Pillow==site)==(pillow==site)) return r;
        }
        return null;
    }
    internal int RememberedAlternative(int site,DateTime since) {
        int best=-1;
        double rate=0;
        for (int i=0;i<3;i++) {
            if (i==site) continue;
            Rest rest=Similar(i,Lamp,Pillow,episodes+1);
            if (rest!=null && rest.At>=since && rest.Recovery>rate) {
                best=i;
                rate=rest.Recovery;
            }
        }
        return best;
    }
    internal string PreviousRests(int site,DateTime since,out double first,out double second) {
        first=second=0;
        if (memories.Count<3) return null;
        Rest a=memories[memories.Count-3], b=memories[memories.Count-2], c=memories[memories.Count-1];
        if (a.Id+1!=b.Id || b.Id+1!=c.Id || a.At<since) return null;
        foreach (Rest r in new[]{a,b}) {
            if (r.Site!=site || r.Changed || r.Goal==Goal.Other ||
                (r.Lamp==site)!=(c.Lamp==site) || (r.Pillow==site)!=(c.Pillow==site)) return null;
        }
        first=a.Recovery;
        second=b.Recovery;
        return "dois descansos (#"+a.Id+" e #"+b.Id+")";
    }
    double RecalledRate(int site) {
        Rest r=Similar(site,Lamp,Pillow,episodes+1);
        return r==null ? expected[site] : .6*expected[site]+.4*r.Recovery;
    }
    int Select(int site, Goal motive) {
        sleepRevision=Goals.Revision;
        chosen=site;
        goal=motive;
        Reason=Explain(Snapshot(site));
        return site;
    }
    Rest Snapshot(int site) {
        return new Rest { Id=episodes+1, Site=site, At=clock, Goal=chosen==site ? goal : Goal.Other,
            Lamp=Lamp, Pillow=Pillow, Temperature=Temperature(site),
            Forecast=chosen==site && goal==Goal.Remembered ? RecalledRate(site) : expected[site],
            Previous=LastSite, PreviousScore=LastSite<0 ? 0 : expected[LastSite] };
    }
    public int Choose() {
        int option=Goals.Suggest(SlimeGoals.Need.Sleep);
        if (option>=0 && Goals.Testing(SlimeGoals.Need.Sleep)) return Select(option,Goal.Experiment);
        for (int i = 0; i < 3; i++) {
            if (count[i] == 0) {
                return Select(i,Goal.First);
            }
        }
        int best = 0, oldest = 0;
        for (int i = 1; i < 3; i++) {
            if (expected[i] > expected[best]) best = i;
            if (recent[i] < recent[oldest]) oldest = i;
        }
        // A confirmação tem a primeira oportunidade de uso. Depois, retomamos as revisitas.
        if (option>=0 && Goals.JustConfirmed(SlimeGoals.Need.Sleep)) return Select(option,Goal.Learned);
        if (episodes - recent[oldest] >= 12) {
            return Select(oldest,Goal.Compare);
        }
        if (option>=0) return Select(option,Goal.Learned);
        int recalled=best;
        for(int i=0;i<3;i++) if (RecalledRate(i)>RecalledRate(recalled)) recalled=i;
        return recalled!=best ? Select(recalled,Goal.Remembered) : Select(best,Goal.Best);
    }
    public void Begin(int site, double pressure) {
        practicing=false;
        sleeping=null;
        if (site < 0 || site >= 3 || pressure <= 0 || pressure > 1 || double.IsNaN(pressure)) {
            chosen=-1;
            current = -1;
            return;
        }
        current = site;
        twinChoice=-1;
        practicing=UseFamilyCommunication && generation>0 && habit!=null && (!Testing || habit.Tests<3);
        napTime=napRecovery=0;
        sleeping=Snapshot(site);
        chosen=-1;
        sleeping.Pressure=pressure;
        Reason=Explain(sleeping);
        elapsed = 0;
        before = pressure;
    }
    public void Tick(double seconds) {
        if (current < 0) return;
        if (seconds > 120 || seconds < 0 || double.IsNaN(seconds)) { sleeping=null; current = -1; return; }
        elapsed += seconds;
    }
    public bool Finish(double after) {
        int site = current;
        Rest rest=sleeping;
        sleeping=null;
        current = -1;
        if (site < 0 || elapsed < 30 || !(after > 0 && after < before)) return false;
        // Normaliza pela duração do sono. Não usa a qualidade do ambiente como recompensa.
        double recovery = Measure(before,after,elapsed);
        if (!(recovery >= .1 && recovery <= 2) || elapsed>31536000) return false;
        rest.Seconds=elapsed;
        rest.After=after;
        rest.Recovery=recovery;
        if (memories.Count == Capacity) memories.RemoveAt(0);
        memories.Add(rest);
        LastRecovery = recovery;
        LastSite = site;
        count[site]++;
        recent[site] = ++episodes;
        double old = expected[site];
        if (!rest.Changed && rest.Goal!=Goal.Other && sleepRevision==Goals.Revision) {
            int alternative=(site+1)%3;
            int other=(site+2)%3;
            if (expected[other]>expected[alternative]) alternative=other;
            Goals.Observe(SlimeGoals.Need.Sleep,site,rest.Forecast,recovery,alternative,rest.Goal==Goal.Experiment,0,this);
        }
        expected[site] = count[site] == 1 ? recovery : old + .55 * (recovery - old);
        UpdateHabit(rest);
        Reason = "Dormi " + Place(site) + ". " + (count[site] == 1 ? "Minha primeira medida foi " + Rate(recovery) + "." :
            "Esperava " + Rate(old) + " e observei " + Rate(recovery) + ".");
        return true;
    }

    public string Save() {
        var fields = new List<string> { "2", clock.Ticks.ToString(Invariant), Water.ToString("R",Invariant),
            Growth.ToString("R",Invariant), Pillow.ToString(Invariant), Lamp.ToString(Invariant),
            LastSite.ToString(Invariant), LastRecovery.ToString("R",Invariant) };
        for (int i = 0; i < 3; i++) {
            fields.Add(count[i].ToString(Invariant));
            fields.Add(expected[i].ToString("R",Invariant));
            fields.Add(recent[i].ToString(Invariant));
        }
        foreach (Rest rest in memories) fields.Add(rest.Save());
        string home=string.Join("|", fields.ToArray());
        if (habit==null && retiredSite<0 && generation==0 && parentGeneration==0) return home;
        return home+"~"+parentGeneration.ToString(Invariant)+"~"+generation.ToString(Invariant)+"~"+
            retiredAt.ToString(Invariant)+"~"+retiredSite.ToString(Invariant)+"~"+(habit==null ? "" : habit.Save())+
            "~"+previousOrigin.ToString(Invariant)+"~"+retiredRate.ToString("R",Invariant)+
            (sleepPair.Generation>0 ? "~"+sleepPair.Save() : "");
    }
    void RestoreFamily(string[] parts) {
        if (parts.Length!=8 && parts.Length!=9) return;
        int parent, child, end, site;
        if (!int.TryParse(parts[1],out parent) || !int.TryParse(parts[2],out child) ||
            !int.TryParse(parts[3],out end) || !int.TryParse(parts[4],out site) ||
            parent<0 || child<0 || (child!=0 && child-1!=parent) || end<0 || end>episodes ||
            site < -1 || site>2) return;
        int origin;
        double rate;
        if (!int.TryParse(parts[6],out origin) || origin<0 || origin>parent ||
            !double.TryParse(parts[7],NumberStyles.Float,Invariant,out rate) || !(rate>=0 && rate<=2)) return;
        previousOrigin=origin;
        retiredRate=rate;
        parentGeneration=parent;
        generation=child;
        if (parts.Length==9) sleepPair.Load(parts[8],child>0 ? child : parent);
        retiredAt=end;
        retiredSite=site;
        if (parts[5].Length==0) return;
        try {
            var saved=Habit.Read(parts[5],episodes,child);
            if (child>0 && saved.Origin==child && site>=0 && saved.Site!=site &&
                saved.Tests<=3 && saved.Successes==saved.Tests) habit=saved;
            else if (saved.Origin<=parent && saved.First>end && count[saved.Site]>0) habit=saved;
        } catch (FormatException) { return; }
          catch (OverflowException) { return; }
    }
    static double Number(string value, double limit) {
        double n = double.Parse(value, Invariant);
        if (!(n >= 0 && n <= limit)) throw new FormatException();
        return n;
    }
    public static SlimeRefuge Load(string text, DateTime now) {
        if (string.IsNullOrEmpty(text)) return new SlimeRefuge(now);
        try {
            string[] parts=text.Split('~');
            string[] items = parts[0].Split('|');
            if (items.Length < 17 || (items[0] != "1" && items[0] != "2")) throw new FormatException();
            var clock = new DateTime(long.Parse(items[1], Invariant), DateTimeKind.Utc);
            var state = new SlimeRefuge(clock);
            state.Water = Number(items[2],1);
            state.Growth = Number(items[3],1);
            state.MovePillow(int.Parse(items[4],Invariant));
            state.Lamp = int.Parse(items[5],Invariant);
            state.LastSite = int.Parse(items[6],Invariant);
            state.LastRecovery = Number(items[7],2);
            if (state.Lamp < -1 || state.Lamp > 2 || state.LastSite < -1 || state.LastSite > 2)
                throw new FormatException();
            for (int i = 0; i < 3; i++) {
                state.count[i] = int.Parse(items[8+i*3],Invariant);
                state.expected[i] = Number(items[9+i*3],2);
                state.recent[i] = int.Parse(items[10+i*3],Invariant);
                if (state.count[i] < 0 || state.count[i] > 10000000 || state.recent[i] < 0)
                    throw new FormatException();
                state.episodes += state.count[i];
            }
            for (int i = 0; i < 3; i++)
                if (state.recent[i] > state.episodes || (state.count[i] == 0) != (state.recent[i] == 0))
                    throw new FormatException();
            if (state.LastSite >= 0) {
                if (state.recent[state.LastSite] != state.episodes || state.episodes == 0) throw new FormatException();
                state.Reason = "Meu último descanso foi " + Place(state.LastSite) +
                    ". Recuperação ×" + state.LastRecovery.ToString("F2",CultureInfo.CurrentCulture) + ".";
            } else if (state.episodes > 0) throw new FormatException();
            // Um registro incompleto não invalida a casa nem os outros episódios.
            if (items[0]=="2") {
                int lastId=Math.Max(0,state.episodes-Capacity);
                for (int i=Math.Max(17,items.Length-Capacity); i<items.Length; i++) {
                    try {
                        Rest rest=Rest.Read(items[i]);
                        if (rest.Id<=lastId || rest.Id>state.episodes ||
                            rest.At>clock || rest.Id>state.recent[rest.Site] ||
                            (rest.Id==state.episodes && (rest.Site!=state.LastSite ||
                              Math.Abs(rest.Recovery-state.LastRecovery)>.000001))) continue;
                        state.memories.Add(rest);
                        lastId=rest.Id;
                    } catch (FormatException) { continue; }
                      catch (OverflowException) { continue; }
                      catch (ArgumentOutOfRangeException) { continue; }
                }
            }
            state.RestoreFamily(parts);
            state.Advance(now);
            return state;
        } catch (FormatException) { return new SlimeRefuge(now); }
          catch (OverflowException) { return new SlimeRefuge(now); }
          catch (ArgumentOutOfRangeException) { return new SlimeRefuge(now); }
    }
}
