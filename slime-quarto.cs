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
    public int LastBody { get; private set; }
    public double[] LastProbabilities { get; private set; }
    public double[] LastSimpleProbabilities { get; private set; }
    public double LastLoss { get; private set; }
    public double LastSimpleLoss { get; private set; }
    public bool UseEvidence=true;
    // Histórico curto por objeto, verbo e corpo anterior. A hipótese é congelada
    // depois de quatro observações concordantes e precisa de quatro novas provas.
    sealed class Evidence {
        public int Candidate=-1, Run, Confirmed=-1, Misses;
        public double Recent, Earlier;
        public int Samples;
        public void ObserveLoss(double loss) {
            if (Samples==0) Recent=Earlier=loss;
            Earlier+=.08*(Recent-Earlier);
            Recent+=.3*(loss-Recent);
            Samples++;
        }
        public bool Observe(int effect,double simple,double conditional) {
            if (Confirmed>=0) {
                Misses=effect==Confirmed ? 0 : Misses+1;
                if (Misses<2) return false;
                Confirmed=-1;
                Run=0;
                Misses=0;
            }
            if (effect!=Candidate) {
                Candidate=effect;
                Run=0;
            }
            if (Run>=4 && (conditional>.35 || conditional>simple+.05)) {
                Run=0;
                return false;
            }
            if (++Run<8) return false;
            Confirmed=effect;
            return true;
        }
    }
    readonly Dictionary<string,Evidence> evidence=new Dictionary<string,Evidence>();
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

    // O que cada objeto faz muda de uma vida para outra; o que não faz nada continua assim.
    public void Reshuffle(int life) {
        var r = new Random(life);
        var map = new int[Effects.Length];
        for (int i = 0; i < map.Length; i++) map[i] = i;
        for (int i = map.Length - 1; i > 1; i--) { int j = 1 + r.Next(i); int x = map[i]; map[i] = map[j]; map[j] = x; }
        foreach (var t in things) for (int i = 0; i < 4; i++) if (t.Effects[i] > 0) t.Effects[i] = map[t.Effects[i]];
    }

    static string Pair(string name, int verb) { return name + "|" + verb; }
    string Own(int obj, int verb) { return Pair(things[obj].Name, verb) + "|" + Body; }
    IEnumerable<string> Features(int obj, int verb) {
        foreach (var look in things[obj].Looks) yield return look + "|" + verb;
        yield return "corpo:" + Bodies[Body] + "|" + verb;
    }

    public double[] Probabilities(int obj,int verb) {
        var score = new double[Effects.Length];
        Score(score, Own(obj, verb), 3);
        foreach (var key in Features(obj, verb)) Score(score, key, 1);
        double max=score[0], total=0;
        foreach (double value in score) max=Math.Max(max,value);
        for (int i=0;i<score.Length;i++) {
            score[i]=Math.Exp(score[i]-max);
            total+=score[i];
        }
        for (int i=0;i<score.Length;i++) score[i]/=total;
        return score;
    }

    static int Best(double[] values) {
        int best=0;
        for (int i=1;i<values.Length;i++) if (values[i]>values[best]+1e-9) best=i;
        return best;
    }
    public int Predict(int obj,int verb) { return Best(Probabilities(obj,verb)); }

    double[] Simple(string pair) {
        var result=new double[Effects.Length];
        double total=0;
        for (int body=0;body<Bodies.Length;body++) {
            int[] n;
            if (!counts.TryGetValue(pair+"|"+body,out n)) continue;
            for (int i=0;i<n.Length;i++) { total+=n[i]; result[i]+=n[i]; }
        }
        for (int i=0;i<result.Length;i++) result[i]=(result[i]+.5)/(total+4);
        return result;
    }
    static double Loss(double[] probabilities,int actual) {
        double sum=0;
        for (int i=0;i<probabilities.Length;i++) {
            double error=probabilities[i]-(i==actual ? 1 : 0);
            sum+=error*error;
        }
        return sum;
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
        LastBody=Body;
        string pair=Pair(thing.Name,verb);
        string key=Own(obj,verb);
        LastSimpleProbabilities=Simple(pair);
        LastProbabilities=Probabilities(obj,verb);
        int guess=Best(LastProbabilities);
        int effect = thing.Effects[verb] >= 0 ? thing.Effects[verb] : random.Next(Effects.Length);
        if (Body == 3 && effect == 3) effect = 0;                  // molhado não queima: chia
        else if (Body == 1 && effect == 4) effect = 5;             // quente derrete o gelo
        else if (Body == 4 && verb == Push) effect = 6;
        bool hit = guess == effect;
        LastLoss=Loss(LastProbabilities,effect);
        LastSimpleLoss=Loss(LastSimpleProbabilities,effect);
        Evidence current;
        if (!evidence.TryGetValue(key,out current)) evidence[key]=current=new Evidence();
        current.ObserveLoss(LastLoss);
        LastDiscovery=current.Observe(effect,LastSimpleLoss,LastLoss);
        Learn(key,effect);
        foreach (var feature in Features(obj, verb)) Learn(feature,effect);
        int[] h;
        if (!history.TryGetValue(pair, out h)) history[pair] = h = new int[3];
        if (!UseEvidence) LastDiscovery=hit && h[1]>0 && h[0]==0;
        h[0] = ((h[0] << 1) | (hit ? 1 : 0)) & ((1 << Window) - 1);
        h[1] = Math.Min(Window, h[1] + 1);
        h[2] = effect;

        if (bodyLeft > 0 && --bodyLeft == 0) Body = 0;
        int state = effect == 3 ? 1 : effect == 4 ? 2 : effect == 5 ? 3 : effect == 6 ? 4 : 0;
        if (state > 0) { Body = state; bodyLeft = 3; }

        LastGuess = guess; LastHit = hit; Tries++; previous = pair;
        ObserveStudy(obj,verb,effect);
        pending=null;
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
    public sealed class RoomStudy {
        public string ObjectName, State="Aguardando oportunidade";
        public int Id, Verb, FirstBody, SecondBody, FirstEffect, SecondEffect, FirstId;
        public int FirstCheck, SecondCheck, Attempts;
        public DateTime Until;
        public int NextBody { get { return FirstCheck==0 ? FirstBody : SecondBody; } }
        public bool Open { get { return State!="Vetado" && State!="Confirmado" && State!="Refutado" && State!="Inconclusivo"; } }
        public string Question {
            get { return ObjectName+" / "+Verb+": "+Bodies[FirstBody]+" → "+Effects[FirstEffect]+
                ", "+Bodies[SecondBody]+" → "+Effects[SecondEffect]+"?"; }
        }
        public string Report {
            get { return "R"+(Id+5)+" · "+Question+" "+State+" · episódios "+FirstId+", "+Id+
                (FirstCheck>0 ? ", "+FirstCheck : "")+(SecondCheck>0 ? ", "+SecondCheck : ""); }
        }
        internal string Save() {
            return string.Join(",",ObjectName,State,Id,Verb,FirstBody,SecondBody,FirstEffect,SecondEffect,
                FirstId,FirstCheck,SecondCheck,Attempts,Until.Ticks);
        }
    }
    readonly List<RoomStudy> studies=new List<RoomStudy>();
    readonly Dictionary<string,int[]> contrast=new Dictionary<string,int[]>();
    public bool StudyInfluence=true;
    public bool StudyEnabled { get; private set; }
    public int[] Recalled { get; private set; }
    public int WithoutRecall { get; private set; }
    public double StudyGain { get; private set; }
    public int Opportunities { get; private set; }
    public event Action<RoomStudy> StudyChanged;
    DateTime clock;
    RoomStudy pending;
    public RoomStudy CurrentStudy { get { return studies.Find(s=>s.Open); } }
    public RoomStudy[] Studies { get { return studies.ToArray(); } }
    bool HasSources(RoomStudy study) {
        return episodes.Exists(e=>e.Id==study.FirstId && e.Name==study.ObjectName && e.Verb==study.Verb &&
            e.Body==study.FirstBody && e.Effect==study.FirstEffect) &&
            episodes.Exists(e=>e.Id==study.Id && e.Name==study.ObjectName && e.Verb==study.Verb &&
            e.Body==study.SecondBody && e.Effect==study.SecondEffect) &&
            (study.FirstCheck==0 || episodes.Exists(e=>e.Id==study.FirstCheck && e.Name==study.ObjectName &&
                e.Verb==study.Verb && e.Body==study.FirstBody && e.Effect==study.FirstEffect));
    }
    public void AdvanceStudy(DateTime now,bool allowed) {
        if (now>clock) clock=now;
        StudyEnabled=allowed;
        foreach (RoomStudy s in studies) {
            if (!s.Open) continue;
            if (clock>=s.Until || !things.Exists(t=>t.Name==s.ObjectName) || !HasSources(s)) CloseStudy(s,"Inconclusivo");
            else if (!allowed) s.State="Suspenso";
        }
        if (!allowed) pending=null;
        RoomStudy current=CurrentStudy;
        if (allowed && current!=null && pending==null)
            current.State=current.FirstCheck==0 ? "Aguardando oportunidade" : "Aguardando confirmação";
    }
    void CloseStudy(RoomStudy s,string state) {
        s.State=state;
        if (pending==s) pending=null;
        if (StudyChanged!=null) StudyChanged(s);
        if (StudyEnabled && CurrentStudy!=null && CurrentStudy.State=="Suspenso")
            CurrentStudy.State=CurrentStudy.FirstCheck==0 ? "Aguardando oportunidade" : "Aguardando confirmação";
    }
    public bool ChangeStudy(int id,string action) {
        RoomStudy s=studies.Find(x=>x.Id+5==id);
        if (s==null) return false;
        if (action=="vetar" && s.Open) CloseStudy(s,"Vetado");
        else if (action=="liberar" && s.State=="Vetado") {
            studies.Remove(s);
            contrast.Remove(Pair(s.ObjectName,s.Verb));
        } else return false;
        return true;
    }
    public void SuspendStudy() {
        if (pending!=null) pending.State="Suspenso";
        pending=null;
    }
    public bool ValidStudy(int action) {
        return pending!=null && pending==CurrentStudy && action==StudyChoice;
    }
    public double Opportunity() {
        if (StudyChoice<0) return 0;
        Opportunities++;
        return RecallGain();
    }
    static bool Safe(int effect) { return effect!=2 && effect!=3; }
    public int StudyChoice {
        get {
            RoomStudy s=CurrentStudy;
            if (!StudyEnabled || s==null || s.NextBody!=Body) return -1;
            int index=things.FindIndex(t=>t.Name==s.ObjectName);
            if (index<0) return -1;
            // Só usar estados já presentes e previsões sem dano conhecido.
            if (!Safe(Predict(index,s.Verb))) return -1;
            return index*4+s.Verb;
        }
    }
    void ObserveStudy(int obj,int verb,int effect) {
        if (!StudyEnabled) return;
        episodes.Add(new Episode { Id=Tries, Name=Name(obj), Verb=verb, Body=LastBody, Effect=effect });
        if (episodes.Count>MaxNotes) {
            episodes.RemoveAt(0);
            foreach (RoomStudy open in studies) if (open.Open && !HasSources(open)) CloseStudy(open,"Inconclusivo");
            foreach (string key in new List<string>(contrast.Keys))
                if (contrast[key][2]<episodes[0].Id) contrast.Remove(key);
        }
        string pair=Pair(Name(obj),verb);
        RoomStudy s=studies.Find(x=>x.ObjectName==Name(obj) && x.Verb==verb);
        if (s!=null) {
            if (s==CurrentStudy && LastBody==s.NextBody && Tries>s.Id) {
                s.Attempts++;
                bool first=s.FirstCheck==0;
                if (first) s.FirstCheck=Tries;
                else s.SecondCheck=Tries;
                if (effect!=(first ? s.FirstEffect : s.SecondEffect)) CloseStudy(s,"Refutado");
                else if (!first) CloseStudy(s,"Confirmado");
                else s.State="Aguardando confirmação";
            }
            return;
        }
        if (!Safe(effect)) { contrast.Remove(pair); return; }
        int[] prior;
        if (contrast.TryGetValue(pair,out prior) && prior[0]!=LastBody && prior[1]!=effect &&
            studies.FindAll(x=>x.Open).Count<3) {
            if (studies.Count==24) {
                int oldest=studies.FindIndex(x=>!x.Open && x.State!="Vetado");
                if (oldest<0) return;
                studies.RemoveAt(oldest);
            }
            s=new RoomStudy { ObjectName=Name(obj), Verb=verb, FirstBody=prior[0], FirstEffect=prior[1],
                FirstId=prior[2], SecondBody=LastBody, SecondEffect=effect, Id=Tries, Until=clock.AddDays(7) };
            if (CurrentStudy!=null) s.State="Suspenso";
            studies.Add(s);
            if (StudyChanged!=null) StudyChanged(s);
        }
        contrast[pair]=new[]{LastBody,effect,Tries};
    }
    sealed class Episode {
        public int Id, Verb, Body, Effect;
        public string Name;
    }
    readonly List<Episode> episodes=new List<Episode>();
    public int Counterexample { get; private set; }
    public double RecallGain() {
        Recalled=new int[0];
        Counterexample=0;
        RoomStudy s=CurrentStudy;
        if (!StudyInfluence || StudyChoice<0) return 0;
        var ids=new List<int>();
        bool first=false,second=false;
        for (int i=episodes.Count-1;i>=0;i--) {
            Episode e=episodes[i];
            if (e.Name!=s.ObjectName || e.Verb!=s.Verb) continue;
            bool a=e.Body==s.FirstBody;
            if (!a && e.Body!=s.SecondBody) continue;
            if (e.Effect!=(a ? s.FirstEffect : s.SecondEffect)) {
                if (Counterexample==0) Counterexample=e.Id;
                continue;
            }
            if (ids.Count>=3) continue;
            ids.Add(e.Id);
            if (a) first=true;
            else second=true;
        }
        if (!first || !second) return 0;
        Recalled=ids.ToArray();
        return Counterexample==0 ? .8 : .4;
    }
    static int Draw(double[] weight,double at) {
        int pick=0;
        for (int c=0;c<weight.Length;c++) if (weight[c]>0) {
            pick=c;
            if ((at-=weight[c])<0) break;
        }
        return pick;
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
            double progress=Progress(h);
            Evidence observed;
            if (UseEvidence && evidence.TryGetValue(Own(c/4,c%4),out observed)) {
                progress=observed.Samples<4 ? .4 : Math.Max(0,observed.Earlier-observed.Recent);
                if (observed.Confirmed>=0) progress=0;
                if (observed.Samples>=8 && observed.Recent>.6 && progress<.05) value=-1;
            }
            weight[c] = uniform ? 1 : Math.Exp(3 * progress + .8 * value);
            total += weight[c];
        }
        double roll=random.NextDouble();
        WithoutRecall=Draw(weight,roll*total);
        int target=StudyChoice;
        StudyGain=RecallGain();
        if (target>=0 && StudyGain>0 && !uniform) {
            double bonus=total*StudyGain*1.25;
            weight[target]+=bonus;
            total+=bonus;
        }
        int pick=Draw(weight,roll*total);
        if (target>=0 && pick==target) {
            pending=CurrentStudy;
            pending.State="Em execução";
        }
        return pick;
    }

    internal string SaveStudies() {
        var rows=new List<string> { "s1",Tries.ToString(CultureInfo.InvariantCulture) };
        foreach (RoomStudy s in studies) rows.Add(s.Save());
        return string.Join(";",rows.ToArray());
    }
    internal void LoadStudies(string snapshot) {
        string[] rows=snapshot.Split(';');
        if (rows.Length<2 || rows.Length>26 || rows[0]!="s1" || Number(rows[1],0,Tries)!=Tries)
            throw new FormatException();
        var loaded=new List<RoomStudy>();
        for (int i=2;i<rows.Length;i++) {
            string[] f=rows[i].Split(',');
            if (f.Length!=13 || !Clean(f[0])) throw new FormatException();
            var s=new RoomStudy {
                ObjectName=f[0], State=f[1], Id=Number(f[2],2,Tries), Verb=Number(f[3],0,3),
                FirstBody=Number(f[4],0,4), SecondBody=Number(f[5],0,4),
                FirstEffect=Number(f[6],0,7), SecondEffect=Number(f[7],0,7),
                FirstId=Number(f[8],1,Tries), FirstCheck=Number(f[9],0,Tries),
                SecondCheck=Number(f[10],0,Tries), Attempts=Number(f[11],0,2),
                Until=new DateTime(long.Parse(f[12],CultureInfo.InvariantCulture),DateTimeKind.Utc)
            };
            if (s.FirstId>=s.Id || s.FirstBody==s.SecondBody || s.FirstEffect==s.SecondEffect ||
                !Safe(s.FirstEffect) || !Safe(s.SecondEffect) || (s.FirstCheck!=0 && s.FirstCheck<=s.Id) ||
                (s.SecondCheck!=0 && (s.FirstCheck==0 || s.SecondCheck<=s.FirstCheck)) ||
                s.Attempts!=(s.FirstCheck==0 ? 0 : s.SecondCheck==0 ? 1 : 2) ||
                loaded.Exists(x=>x.Id==s.Id || (x.ObjectName==s.ObjectName && x.Verb==s.Verb)))
                throw new FormatException();
            if (s.Open) {
                if (s.SecondCheck!=0 || loaded.FindAll(x=>x.Open).Count>=3) throw new FormatException();
                s.State="Suspenso";
            }
            loaded.Add(s);
        }
        studies.Clear();
        studies.AddRange(loaded);
        pending=null;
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
        foreach (var h in history) {
            text.Append(h.Key).Append('=').Append(h.Value[0]).Append(' ').Append(h.Value[1]).Append(' ').Append(h.Value[2]);
            // Um dígito por corpo. Zero indica ausência de confirmação.
            int mask=0;
            for (int body=0;body<Bodies.Length;body++) {
                Evidence observed;
                if (evidence.TryGetValue(h.Key+"|"+body,out observed))
                    mask|=(observed.Confirmed+1)<<(4*body);
            }
            if (mask!=0) text.Append(' ').Append(mask);
            text.Append(';');
        }
        if (episodes.Count>0 || studies.Count>0) {
            text.Append('~').Append(SaveStudies()).Append('~');
            foreach (Episode e in episodes)
                text.Append(e.Id).Append(',').Append(e.Name).Append(',').Append(e.Verb).Append(',').Append(e.Body).Append(',').Append(e.Effect).Append(';');
        }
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
            if (part.Length<6 || part.Length>8 || part[0] != "q1") return;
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
                string pair=entry.Substring(0,eq);
                if (f.Length!=3 && f.Length!=4) return;
                fresh.history[pair] = new[] { Number(f[0], 0, (1 << Window) - 1), Number(f[1], 0, Window), Number(f[2], 0, 7) };
                int mask=f.Length==4 ? Number(f[3],0,0x88888) : 0;
                for (int body=0;body<Bodies.Length;body++) {
                    int confirmed=(mask>>(4*body)&15)-1;
                    if (confirmed>=Effects.Length) return;
                    if (confirmed>=0) fresh.evidence[pair+"|"+body]=new Evidence { Confirmed=confirmed };
                }
            }
            if (part.Length>=7) fresh.LoadStudies(part[6]);
            if (part.Length==8) foreach (string row in part[7].Split(new[]{';'},StringSplitOptions.RemoveEmptyEntries)) {
                string[] f=row.Split(',');
                if (f.Length!=5 || !Clean(f[1]) || fresh.episodes.Count>=MaxNotes) return;
                int id=Number(f[0],1,fresh.Tries);
                if (fresh.episodes.Count>0 && id<=fresh.episodes[fresh.episodes.Count-1].Id) return;
                fresh.episodes.Add(new Episode { Id=id, Name=f[1], Verb=Number(f[2],0,3),
                    Body=Number(f[3],0,4), Effect=Number(f[4],0,7) });
            }
        } catch (Exception) { return; }
        Body = fresh.Body; bodyLeft = fresh.bodyLeft; Tries = fresh.Tries;
        hits.Clear(); hits.AddRange(fresh.hits); notes.Clear(); notes.AddRange(fresh.notes);
        counts.Clear(); foreach (var c in fresh.counts) counts[c.Key] = c.Value;
        history.Clear(); foreach (var h in fresh.history) history[h.Key] = h.Value;
        evidence.Clear(); foreach (var e in fresh.evidence) evidence[e.Key]=e.Value;
        studies.Clear(); studies.AddRange(fresh.studies);
        contrast.Clear();
        episodes.Clear(); episodes.AddRange(fresh.episodes);
        foreach (Episode e in episodes) contrast[Pair(e.Name,e.Verb)]=new[]{e.Body,e.Effect,e.Id};
        pending=null;
        StudyEnabled=false;
    }
}
