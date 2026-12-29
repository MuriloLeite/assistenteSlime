using System;
using System.Collections.Generic;
using System.Globalization;
using System.Text;

// Investigações do corpo. Uma oportunidade é um resultado concluído, nunca um quadro do relógio.
public sealed class SlimeGoals {
    public enum Need { Sleep, Curiosity, Effort, Hunger, Fatigue }
    enum Phase { Watching, Testing, Adopted, Unclear, Vetoed, Reversed }
    static readonly string[] Questions={
        "Onde recupero melhor o sono?", "Onde descubro mais coisas?",
        "Qual destino exige menos esforço?", "Que fruta alivia melhor a fome?",
        "Que fruta ajuda mais quando estou cansado?" };
    // Metas mínimas da simulação. A previsão aprendida pode ser mais exigente.
    static readonly double[] Minimum={ 1.0,.55,.84,.89,.30 };
    static readonly CultureInfo Inv=CultureInfo.InvariantCulture;
    const int Days=7;
    const double Margin=.04;
    sealed class Study {
        public Phase Phase;
        public int Source=-1, Candidate=-1, Misses, Attempts, Cooldown, Failures;
        public double Forecast, Average;
        public readonly double[] Results=new double[6];
        public int First=-1;
        public bool Applied;
        public int Observed;
        public string Origin="";
        public DateTime Until;
    }
    readonly Study[] studies={new Study(),new Study(),new Study(),new Study(),new Study()};
    // A preferência local é separada das evidências e das permissões do cérebro.
    bool enabled, paused;
    internal int Revision { get; private set; }
    public bool Enabled {
        get { return enabled; }
        set { if (enabled!=value) { enabled=value; Revision++; if (!enabled) ResetWindow(); Advance(now); } }
    }
    public bool Paused {
        get { return paused; }
        set { if (paused!=value) { paused=value; Revision++; if (paused) ResetWindow(); Advance(now); } }
    }
    void ResetWindow() {
        foreach (Study s in studies) s.Observed=0;
    }
    DateTime now;
    public readonly SlimeStories Stories=new SlimeStories();
    public DateTime Now { get { return now; } }
    public SlimeQuarto Room { get; private set; }
    public Action GoalAborted;
    string roomSnapshot;
    void RememberRoom(SlimeQuarto.RoomStudy study) {
        if (study.State=="Inconclusivo" && GoalAborted!=null) GoalAborted();
        Stories.Add(SlimeStories.Kind.Study,now,study.Report,study.Id+5);
    }
    public void AttachRoom(SlimeQuarto room) {
        if (Room==room) return;
        if (Room!=null) {
            Room.StudyChanged-=RememberRoom;
            Room.AdvanceStudy(now,false);
        }
        Room=room;
        if (Room==null) { roomSnapshot=null; return; }
        // A fotografia do quarto prevalece. O registro de objetivos só pode
        // recuperar uma pergunta na mesma sequência de efeitos.
        if (Room.Studies.Length==0 && !String.IsNullOrEmpty(roomSnapshot)) {
            try { Room.LoadStudies(roomSnapshot); }
            catch (FormatException) {}
            catch (ArgumentOutOfRangeException) {}
            catch (OverflowException) {}
        }
        roomSnapshot=null;
        Room.StudyChanged+=RememberRoom;
        Room.AdvanceStudy(now,Enabled && !Paused);
    }
    int last=-1;
    public SlimeGoals(DateTime utc) { now=utc.ToUniversalTime(); }
    static bool Food(int k) { return k>=(int)Need.Hunger; }
    static int Size(int k) { return Food(k) ? 4 : 3; }
    static string Name(int k,int i) { return Food(k) ? SlimeRoutine.Fruit[i] : SlimeRefuge.Names[i]; }
    static string Show(int k,double value) {
        if (k==0) return "×"+value.ToString("F2",CultureInfo.CurrentCulture);
        if (k==(int)Need.Effort) return ((1-value)*100).ToString("F1")+" pontos por tela";
        return (value*100).ToString("F1")+"%";
    }
    public void Advance(DateTime utc) {
        if (utc>now) now=utc;
        if (Room!=null) Room.AdvanceStudy(now,Enabled && !Paused);
        for (int k=0;k<studies.Length;k++) {
            Study s=studies[k];
            if (s.Phase==Phase.Testing && now>=s.Until) Close(k,Phase.Unclear,"O prazo acabou.");
            else if (s.Phase==Phase.Watching && s.Misses>0 && now>=s.Until) studies[k]=new Study();
        }
    }
    public string Status(Need need) { return studies[(int)need].Phase.ToString(); }
    internal bool CanCompare(Need need) {
        return Enabled && !Paused && studies[(int)need].Phase==Phase.Watching;
    }
    public int Evidence(Need need) { return studies[(int)need].Misses; }
    public int Attempts(Need need) { return studies[(int)need].Attempts; }
    // Uma confirmação usa a referência, o ensaio e a réplica do mesmo estudo.
    // A soma das parcelas é a melhora observada, sem repetir o prêmio na mente.
    public double[] ConfirmationCredit(Need need) {
        Study study=studies[(int)need];
        if (study.Phase!=Phase.Adopted || study.Attempts<2) return new double[0];
        int last=study.Attempts-1;
        double gain=Math.Max(0,Math.Min(study.Results[last],study.Results[last-1])-study.Average);
        return new[] { gain*.2, gain*.3, gain*.5 };
    }
    public int Preference(Need need) {
        Study s=studies[(int)need];
        return Enabled && !Paused && s.Phase==Phase.Adopted ? s.Candidate : -1;
    }
    public bool Testing(Need need) { return studies[(int)need].Phase==Phase.Testing; }
    internal bool JustConfirmed(Need need) {
        Study s=studies[(int)need];
        return s.Phase==Phase.Adopted && !s.Applied;
    }
    public bool HasDecision { get { return last>=0 && studies[last].Phase!=Phase.Watching; } }
    void Remember(int k,string eventText) {
        Stories.Add(SlimeStories.Kind.Study,now,eventText+"\n"+Describe(k,true),k+1);
    }
    void Close(int k,Phase phase,string reason="") {
        Study s=studies[k];
        s.Phase=phase;
        s.Cooldown=phase==Phase.Unclear ? 6 : 0;
        last=k;
        if (phase==Phase.Adopted) {
            string change="Mudei de ideia sobre "+Name(k,s.Source)+". "+Motive((Need)k);
            double[] shares=ConfirmationCredit((Need)k);
            string credit="\nContribuição da referência, do ensaio e da confirmação em pontos percentuais "
                +string.Join(" / ",Array.ConvertAll(shares,v=>(100*v).ToString("F2",Inv)))+".";
            Stories.Add(SlimeStories.Kind.Study,now,"Confirmei a melhora em dois testes.\n"+Describe(k,true)+credit,k+1,change);
        }
        else if (phase==Phase.Unclear) {
            Remember(k,reason);
            if (GoalAborted!=null) GoalAborted();
        }
    }
    // Escolher não consome a tentativa. A verificação requer mais uma experiência independente.
    public int Suggest(Need need) {
        int k=(int)need;
        if (!Enabled || Paused) return -1;
        Study s=studies[k];
        if (s.Phase!=Phase.Testing && s.Phase!=Phase.Adopted) return -1;
        return s.Candidate;
    }
    public string Motive(Need need) {
        int k=(int)need;
        Study s=studies[k];
        if (s.Phase==Phase.Adopted) return "Escolhi "+Name(k,s.Candidate)+
            " porque a melhora se repetiu. "+Questions[k]+" Antes eu media "+Show(k,s.Average)+
            " e na confirmação medi "+Show(k,s.Results[s.Attempts-1])+".";
        if (s.Phase!=Phase.Testing) return "";
        return Questions[k]+" Vou "+(s.Attempts%2==0 ? "testar " : "confirmar o resultado de ")+
            Name(k,s.Candidate)+". "+EvidenceText(k,s);
    }
    // Só a conclusão de uma experiência pode abrir uma pergunta.
    internal void Observe(Need need,int option,double prediction,double actual,int alternative,bool experiment,
                          int context=0, SlimeRefuge home=null) {
        int k=(int)need;
        Study s=studies[k];
        double max=k==0 ? 2 : 1;
        if (!Enabled || Paused || s.Phase==Phase.Vetoed || s.Phase==Phase.Reversed ||
            !(actual>=0 && actual<=max && prediction>=0 && prediction<=max) ||
            option<0 || option>=Size(k)) return;
        if (s.Phase==Phase.Adopted) {
            if (option==s.Candidate) {
                s.Applied=true;
                s.Failures=actual<Threshold(s) ? s.Failures+1 : 0;
                if (s.Failures>=2) Close(k,Phase.Unclear,"Abandonei a preferência após duas novas perdas.");
            }
            return;
        }
        if (s.Phase==Phase.Testing) {
            if (!experiment || option!=s.Candidate) return;
            last=k;
            s.Results[s.Attempts++]=actual;
            if (s.Attempts%2==1) { Remember(k,"Fiz o primeiro teste. Ainda preciso confirmar."); return; }
            if (Math.Min(s.Results[s.Attempts-2],actual)>=Threshold(s)) Close(k,Phase.Adopted);
            else if (s.Attempts>=2*(Size(k)-1)) Close(k,Phase.Unclear,"Testei todas as alternativas sem confirmar a melhora.");
            else {
                s.Candidate=Next(k,s.Candidate,s.Source);
                Remember(k,"A melhora não se repetiu. Vou comparar outra opção.");
            }
            return;
        }
        if (s.Phase==Phase.Unclear) {
            if (--s.Cooldown>0) return;
            studies[k]=new Study();
            return;
        }
        string trend="";
        DateTime since=now.Ticks<TimeSpan.TicksPerDay*Days ? DateTime.MinValue : now.AddDays(-Days);
        if (s.Observed>=2 && !Food(k)) {
            double first,second;
            string origin=home!=null ? home.PreviousRests(option,since,out first,out second) :
                Stories.PreviousTrips(option,context,since,k==(int)Need.Effort,out first,out second);
            if (origin!=null && first-second>=Margin && second-actual>=Margin && actual>=Minimum[k]) {
                trend="Lembrei de "+origin+" em "+Name(k,option)+". Meus resultados pioraram em sequência ("+
                    Show(k,first)+" → "+Show(k,second)+" → "+Show(k,actual)+").";
                s.Forecast=second;
                if (k==(int)Need.Sleep) {
                    int other=home.RememberedAlternative(option,since);
                    if (other>=0) alternative=other;
                }
            }
        }
        if (s.Observed>=2 && Food(k) && actual>=Minimum[k] && Stories.RepeatedMeal(option,context,since)) {
            double result;
            int past=Stories.BetterMeal(option,context,k==(int)Need.Fatigue,actual,since,out result);
            if (past>=0) {
                trend="Comi "+Name(k,option)+" três vezes. Na última, medi "+Show(k,actual)+
                    ". Com "+Name(k,past)+" já medi "+Show(k,result)+". Quero comparar as duas frutas.";
                s.Forecast=actual;
                alternative=past;
            }
        }
        s.Observed=Math.Min(2,s.Observed+1);
        if (trend.Length==0) {
            if (s.Misses>0 && s.Source!=option) return;
            double reference=s.Misses>0 ? s.Forecast : Math.Max(Minimum[k],prediction);
            if (actual>=reference-Margin) { if (s.Misses>0) studies[k]=new Study { Observed=s.Observed }; return; }
            if (s.Misses==0) {
                s.Source=option;
                s.Forecast=reference;
                s.Until=now.AddDays(Days);
            }
            s.Misses++;
            s.Average+=(actual-s.Average)/s.Misses;
            if (s.Misses<3) return;
        } else {
            s.Source=option;
            s.Average=actual;
            s.Misses=3;
            s.Origin=trend;
        }
        s.Candidate=alternative>=0 && alternative<Size(k) && alternative!=option ? alternative : (option+1)%Size(k);
        s.First=s.Candidate;
        s.Phase=Phase.Testing;
        s.Until=now.AddDays(Days);
        last=k;
        Remember(k,trend.Length==0 ? "Decidi investigar depois de três resultados ruins." :
            Food(k) ? "Decidi comparar duas frutas pelas minhas lembranças." : "Decidi investigar a piora enquanto ainda alcanço minha meta.");
    }
    public bool Change(int id,string action) {
        if (id>studies.Length) return Room!=null && Room.ChangeStudy(id,action);
        if (id<1 || id>studies.Length) return false;
        Study s=studies[id-1];
        if (action=="vetar" && s.Phase!=Phase.Vetoed) {
            Remember(id-1,"Você vetou esta investigação.");
            Close(id-1,Phase.Vetoed);
        }
        else if (action=="desfazer" && s.Phase==Phase.Adopted) {
            Remember(id-1,"Você desfez a preferência que eu tinha adotado.");
            Close(id-1,Phase.Reversed);
        }
        else if (action=="liberar" && (s.Phase==Phase.Reversed || s.Phase==Phase.Vetoed)) studies[id-1]=new Study();
        else return false;
        Revision++;
        return true;
    }
    public void Clear(bool sleep) {
        Stories.Forget(sleep);
        Revision++;
        for (int k=0;k<studies.Length;k++) {
            if ((k==0)!=sleep) continue;
            bool veto=studies[k].Phase==Phase.Vetoed;
            studies[k]=new Study();
            if (veto) studies[k].Phase=Phase.Vetoed;
            if (last==k) last=-1;
        }
    }
    static double Threshold(Study s) {
        return Math.Max(s.Average+Margin,s.Forecast-Margin);
    }
    static int Next(int k,int option,int source) {
        int next=(option+1)%Size(k);
        return next==source ? (next+1)%Size(k) : next;
    }
    string Describe(int k,bool historical=false) {
        Study s=studies[k];
        string title="R"+(k+1)+" · "+Questions[k]+"\n";
        if (s.Phase==Phase.Vetoed) return title+"Vetado. Para liberar, digite objetivos liberar R"+(k+1)+".";
        if (s.Phase==Phase.Reversed) return title+"Preferência desfeita. Use objetivos liberar R"+(k+1)+" para retomar.";
        if (s.Misses==0) return title+"Ainda não vi um problema se repetir.";
        string evidence=EvidenceText(k,s);
        if (s.Phase==Phase.Watching) return title+evidence;
        string detail="";
        int option=s.First;
        for (int j=0;j<s.Attempts;j+=2) {
            detail+="\n"+Name(k,option)+" · primeiro teste "+Show(k,s.Results[j]);
            if (j+1<s.Attempts) detail+=" · confirmação "+Show(k,s.Results[j+1]);
            option=Next(k,option,s.Source);
        }
        if (historical) return title+evidence+detail+(s.Phase==Phase.Testing ? "\nMeu próximo teste seria com "+Name(k,s.Candidate)+"." :
            s.Phase==Phase.Adopted ? "\nPassei a preferir "+Name(k,s.Candidate)+"." : "");
        if (s.Phase==Phase.Testing) return title+evidence+detail+"\nPara confirmar, preciso de "+Show(k,Threshold(s))+
            (k==(int)Need.Effort ? " ou menos." : " ou mais.")+" Próximo teste com "+Name(k,s.Candidate)+
            ". Prazo até "+s.Until.ToString("dd/MM/yyyy HH:mm",Inv)+" UTC.";
        if (s.Phase==Phase.Unclear) return title+evidence+detail+"\nInconclusivo. Voltei à rotina.";
        return title+evidence+detail+"\nPassei a preferir "+Name(k,s.Candidate)+
            ". Para reverter, digite objetivos desfazer R"+(k+1)+".";
    }
    static string EvidenceText(int k,Study s) {
        if (s.Origin.Length>0) return s.Origin;
        return Name(k,s.Source)+" · "+s.Misses+" de 3 resultados abaixo da previsão. Esperava "+
            Show(k,s.Forecast)+" e medi em média "+Show(k,s.Average)+".";
    }
    public string Why {
        get {
            if (!Enabled) return "Minhas investigações do Refúgio estão desligadas. Use objetivos on para ativar.";
            if (Paused) return "Estou esperando o fim da pausa para investigar.";
            if (!HasDecision) return "Comparo minhas lembranças para descobrir o que piorou ou o que já funcionou melhor.";
            return Describe(last).Replace("\n"," ");
        }
    }
    public string Report() {
        var lines=new StringBuilder(!Enabled ? "Refúgio · desligado. Digite objetivos on para iniciar." :
            Paused ? "Refúgio · em pausa durante foco ou silêncio." : "Refúgio · investigações locais ativas");
        lines.Append("\nUso apenas experiências locais. Digite objetivos off para pausar. Para vetar uma pergunta, use objetivos vetar R1 com o código dela.");
        for (int k=0;k<studies.Length;k++) lines.Append("\n\n"+Describe(k));
        if (Room!=null) foreach (var study in Room.Studies) lines.Append("\n\n"+study.Report);
        return lines.ToString();
    }
    public string Save() {
        var rows=new List<string> { "1",last.ToString(Inv) };
        foreach (Study s in studies) {
            rows.Add(string.Join(",",new string[]{ ((int)s.Phase).ToString(Inv),s.Source.ToString(Inv),
                s.Candidate.ToString(Inv),s.Misses.ToString(Inv),s.Attempts.ToString(Inv),s.Cooldown.ToString(Inv),
                s.Failures.ToString(Inv),s.Forecast.ToString("R",Inv),s.Average.ToString("R",Inv),
                s.First.ToString(Inv),s.Until.Ticks.ToString(Inv),s.Applied ? "1" : "0",
                string.Join(";",Array.ConvertAll(s.Results,x=>x.ToString("R",Inv))),
                s.Observed.ToString(Inv),Convert.ToBase64String(Encoding.UTF8.GetBytes(s.Origin)) }));
        }
        string snapshot=Room!=null && Room.Studies.Length>0 ? Room.SaveStudies() : roomSnapshot;
        if (!String.IsNullOrEmpty(snapshot)) rows.Add(snapshot);
        return string.Join("|",rows.ToArray());
    }
    public void Load(string text) {
        if (string.IsNullOrEmpty(text)) return;
        string[] rows=text.Split('|');
        if ((rows.Length!=7 && rows.Length!=8) || rows[0]!="1") return;
        roomSnapshot=rows.Length==8 && rows[7].Length<5000 ? rows[7] : null;
        for (int k=0;k<studies.Length;k++) {
            try {
                string[] v=rows[2+k].Split(',');
                if ((v.Length!=13 && v.Length!=15) || (v[11]!="0" && v[11]!="1")) continue;
                var s=new Study { Phase=(Phase)int.Parse(v[0],Inv), Source=int.Parse(v[1],Inv),
                    Candidate=int.Parse(v[2],Inv), Misses=int.Parse(v[3],Inv), Attempts=int.Parse(v[4],Inv),
                    Cooldown=int.Parse(v[5],Inv), Failures=int.Parse(v[6],Inv),
                    Forecast=double.Parse(v[7],Inv), Average=double.Parse(v[8],Inv),
                    First=int.Parse(v[9],Inv), Until=new DateTime(long.Parse(v[10],Inv),DateTimeKind.Utc) };
                if (!Enum.IsDefined(typeof(Phase),s.Phase) || s.Source< -1 || s.Source>=Size(k) ||
                    s.Candidate< -1 || s.Candidate>=Size(k) || s.Misses<0 || s.Misses>3 ||
                    s.Attempts<0 || s.Attempts>2*(Size(k)-1) || s.Cooldown<0 || s.Cooldown>6 ||
                    s.Failures<0 || s.Failures>2 || (s.Misses>0 && s.Source<0)) continue;
                s.Applied=v[11]=="1";
                if (v.Length==15) {
                    s.Observed=int.Parse(v[13],Inv);
                    if (s.Observed<0 || s.Observed>2 || v[14].Length>1024) continue;
                    s.Origin=Encoding.UTF8.GetString(Convert.FromBase64String(v[14]));
                }
                string[] outcomes=v[12].Split(';');
                if (outcomes.Length!=6 || s.First< -1 || s.First>=Size(k)) continue;
                for (int j=0;j<outcomes.Length;j++) s.Results[j]=double.Parse(outcomes[j],Inv);
                double max=k==0 ? 2 : 1;
                if (!(s.Forecast>=0 && s.Forecast<=max && s.Average>=0 && s.Average<=max) ||
                    Array.Exists(s.Results,x=>!(x>=0 && x<=max))) continue;
                if (s.Phase==Phase.Watching && (s.Misses>=3 || s.Attempts!=0)) continue;
                if (s.Phase==Phase.Unclear && s.Cooldown==0) continue;
                if (s.Phase==Phase.Testing || s.Phase==Phase.Adopted || s.Phase==Phase.Unclear) {
                    if (s.Candidate<0 || s.Source==s.Candidate || s.Misses!=3 || s.First<0 || s.First==s.Source) continue;
                    int option=s.First;
                    for(int j=2;j<=s.Attempts && (j<s.Attempts || s.Phase==Phase.Testing);j+=2)
                        option=Next(k,option,s.Source);
                    if (option!=s.Candidate || (s.Phase==Phase.Testing && s.Attempts>=2*(Size(k)-1))) continue;
                    if (s.Phase==Phase.Adopted && (s.Attempts<2 || s.Attempts%2!=0 ||
                        Math.Min(s.Results[s.Attempts-2],s.Results[s.Attempts-1])<Threshold(s))) continue;
                }
                studies[k]=s;
            } catch (FormatException) { continue; }
              catch (OverflowException) { continue; }
              catch (ArgumentOutOfRangeException) { continue; }
        }
        if (!int.TryParse(rows[1],out last) || last<0 || last>=studies.Length) last=-1;
        Advance(now);
    }
}
