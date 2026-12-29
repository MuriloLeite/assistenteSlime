using System;
using System.Collections.Generic;
using System.Globalization;

// Experiências do corpo. Só as aterrissagens e as refeições concluídas produzem resultados.
public sealed class SlimeRoutine {
    static readonly CultureInfo Inv = CultureInfo.InvariantCulture;
    internal static readonly string[] Fruit = { "maçã", "laranja", "uva", "pera" };
    static readonly double[] Fullness = { .94, .84, .76, .90 };
    static readonly double[] Relief = { .18, .36, .55, .26 };
    static readonly double[] Position = { .14, .5, .86 };
    readonly SlimeRefuge home;

    // Médias recentes. Cada alternativa retém a data relativa da sua última tentativa.
    sealed class Result {
        public int Trials, Last;
        public double Gain, Cost;
        public void Record(int id, double gain, double cost) {
            double weight=Trials==0 ? 1 : .45;
            Gain+=weight*(gain-Gain);
            Cost+=weight*(cost-Cost);
            Trials++;
            Last=id;
        }
        public string Save() {
            return Trials.ToString(Inv)+","+Last.ToString(Inv)+","+Gain.ToString("R",Inv)+","+Cost.ToString("R",Inv);
        }
        public static Result Load(string row) {
            string[] f=row.Split(',');
            if (f.Length!=4) throw new FormatException();
            var r=new Result { Trials=int.Parse(f[0],Inv), Last=int.Parse(f[1],Inv),
                Gain=Read(f[2],1), Cost=Read(f[3],1) };
            if (r.Trials<0 || r.Trials>10000000 || r.Last<r.Trials ||
                (r.Trials==0 && (r.Last!=0 || r.Gain!=0 || r.Cost!=0))) throw new FormatException();
            return r;
        }
    }
    readonly Result[] places={ new Result(),new Result(),new Result() };
    readonly Result[] foods={ new Result(),new Result(),new Result(),new Result() };
    public int Trips { get; private set; }
    public int Meals { get; private set; }
    public int Site { get; private set; }
    public int Hops { get; private set; }
    public double Destination { get; private set; }
    public double Exertion { get; private set; }
    public string RouteReason { get; private set; }
    public string FoodReason { get; private set; }
    public int Visits(int i) { return places[i].Trials; }
    public int Tastes(int i) { return foods[i].Trials; }
    public double Effort(int i) { return places[i].Cost; }
    public double Discovery(int i) { return places[i].Gain; }
    public double Satiety(int i) { return foods[i].Gain; }
    public SlimeRoutine(SlimeRefuge refuge) {
        home=refuge;
        Site=-1;
        RouteReason="Ainda não explorei o Refúgio.";
        FoodReason="Ainda estou descobrindo o que me faz bem.";
    }
    static double Unit(double x) { return Math.Max(0,Math.Min(1,x)); }
    static string Points(double fraction) { return (100*fraction).ToString("0.0",CultureInfo.CurrentCulture); }
    static int Oldest(Result[] results) {
        int oldest=0;
        for (int i=1;i<results.Length;i++) if (results[i].Last<results[oldest].Last) oldest=i;
        return oldest;
    }
    // Posição lógica em fração da área útil. A distância é medida em larguras de tela.
    double Terrain(int i) {
        return 1+.12*Math.Abs(home.Temperature(i)-20)+.6*home.Interruption(i);
    }
    double Interest(int i) {
        double interest=.48+.36*home.Brightness(i);
        if (i==1) interest+=.30*home.Water+.18*home.Growth;
        if (i==0 && home.Pillow==i) interest+=.08;
        return Math.Min(1,interest);
    }
    public int Plan(SlimeMind mind, double x, double left, double right) {
        Cancel();
        if (!(right-left>=100 && x>=left && x<=right) || mind.Focus || mind.Concentrated ||
            mind.Sleeping || !mind.Present || mind.Ctx=="meet" || mind.Ctx=="video") return -1;
        double start=(x-left)/(right-left);
        double reserve=Math.Min(mind.Energy,1-mind.X[0]);
        bool conserve=reserve<.35;
        if (reserve<.16) {
            RouteReason="Vou esperar um pouco. Estou com pouca disposição ou muita fome.";
            return -1;
        }
        double best=double.NegativeInfinity;
        int choice=-1;
        routeTest=null;
        routeRevision=home.Goals.Revision;
        if (!conserve) {
            foreach (var need in new[]{SlimeGoals.Need.Curiosity,SlimeGoals.Need.Effort}) {
                int option=home.Goals.Suggest(need);
                if (option<0 || Math.Abs(Position[option]-start)<.04) continue;
                bool testing=home.Goals.Testing(need);
                if (!testing && Trips-places[Oldest(places)].Last>=9 && !home.Goals.JustConfirmed(need)) continue;
                if (choice<0 || testing) { routeTest=need; choice=option; }
                if (testing) break;
            }
        }
        SlimeStories.Evidence reminder=null;
        int baseline=-1;
        double baselineScore=double.NegativeInfinity;
        for (int i=0;i<3 && !routeTest.HasValue;i++) {
            double distance=Math.Abs(Position[i]-start);
            if (distance<.04) continue;
            Result r=places[i];
            double benefit=r.Trials==0 ? .55 : r.Gain;
            double cost=r.Trials==0 ? .12 : r.Cost;
            double interest=(.35+mind.X[4])*(1-.45*mind.F[(int)(Position[i]*16)]);
            double effort=distance*(conserve ? 9 : 1.2);
            double revisit=!conserve && (r.Trials==0 || Trips-r.Last>=9) ? 2+(Trips-r.Last)*.01 : 0;
            double original=benefit*interest-(cost+.08)*effort+revisit;
            if (original>baselineScore) { baselineScore=original; baseline=i; }
            var memory=r.Trials==0 ? null : home.Goals.Stories.Find(SlimeStories.Kind.Trip,i,Conditions(i));
            if (memory!=null) {
                benefit=.6*benefit+.4*memory.Gain;
                cost=.6*cost+.4*memory.Cost;
            }
            double score=benefit*interest-(cost+.08)*effort+revisit;
            if (score>best) { best=score; choice=i; reminder=memory; }
        }
        if (choice<0) return -1;
        Site=choice;
        Destination=left+(right-left)*Position[choice];
        Hops=conserve ? 2 : Math.Max(6,(int)Math.Ceiling(Math.Abs(x-Destination)/180));
        startX=x;
        span=right-left;
        travel=spent=0;
        Result prior=places[choice];
        string motive=conserve ? "vou poupar energia" : prior.Trials==0 ? "quero conhecer esse canto" :
            Trips-prior.Last>=9 ? "quero comparar de novo" :
            "nas últimas visitas aliviei em média " + Points(prior.Gain) + "% da curiosidade";
        RouteReason="Vou explorar " + home.Name(choice) + ". " + char.ToUpper(motive[0])+motive.Substring(1)+".";
        if (routeTest.HasValue) RouteReason=home.Goals.Motive(routeTest.Value);
        bool preference=routeTest.HasValue ? !home.Goals.Testing(routeTest.Value) :
            !conserve && prior.Trials>0 && Trips-prior.Last<9;
        if (reminder!=null) RouteReason+=" "+reminder.Recall;
        if (baseline>=0 && baseline!=choice) RouteReason+=" Pelas médias, eu teria ido "+SlimeRefuge.Place(baseline)+".";
        tripChange=preference ? home.Goals.Stories.Change(SlimeStories.Kind.Trip,choice,RouteReason) : "";
        tripReason=RouteReason;
        landings=0;
        return choice;
    }
    SlimeGoals.Need? routeTest, foodTest;
    int routeRevision, foodRevision;
    int landings, offered=-1;
    string tripReason, tripChange, mealChange;
    int Conditions(int site) { return (home.Lamp==site ? 1 : 0)+(home.Pillow==site ? 2 : 0); }
    double startX, span, travel, spent;
    public void Cancel() {
        if (Site>=0) RouteReason="O caminho até " + home.Name(Site) + " foi interrompido.";
        Site=-1; Hops=0;
    }
    public double Hunger(double minutes) { return Math.Min(100,Math.Max(0,minutes)/3+Exertion); }
    // A mente já decide quando pular. O custo depende do que o corpo de fato percorreu.
    public bool Land(SlimeMind mind, double x, double height, double hunger, double screen) {
        if (Site<0 || !(x>=0 && x<=screen && screen>0 && height>0 && height<30 && hunger>=0 && hunger<=100)) {
            if (Site>=0 && mind.ObservingEffect && mind.LastAct==0) mind.FailEffect();
            Cancel(); return false;
        }
        double distance=Math.Abs(x-startX)/span;
        double effort=(.005*height/10 + .065*distance)*Terrain(Site);
        double before=mind.X[1];
        mind.X[1]=Unit(before+effort);
        spent+=mind.X[1]-before;
        Exertion=Math.Min(100,Exertion+effort*2);
        mind.X[0]=Unit(hunger/100+effort*.02);
        mind.Pos=Math.Max(0,Math.Min(15,(int)(16*x/screen)));
        travel+=distance;
        landings++;
        startX=x;
        Hops--;
        if (Math.Abs(x-Destination)>Math.Max(3,span*.012)) {
            if (Hops<=0 || mind.Energy<.16) {
                string name=home.Name(Site);
                if (mind.ObservingEffect && mind.LastAct==0) mind.FailEffect();
                Cancel();
                RouteReason="Parei antes de chegar a " + name + ". O cansaço subiu " + Points(spent) + " pontos.";
            }
            return false;
        }
        double curiosity=mind.X[4];
        double novelty=1/(1+.20*Math.Min(6,places[Site].Trials));
        double discovery=Interest(Site)*(.55+.45*novelty);
        mind.X[4]=curiosity*(1-discovery);
        mind.X[3]*=1-.45*discovery;
        double restGain=curiosity-mind.X[4];
        mind.Arrived(restGain);
        bool comparable=curiosity>=.04 && travel>.01;
        if (comparable) {
            Result previous=places[Site];
            double gain=restGain/curiosity, cost=Math.Min(1,spent/travel);
            int a=(Site+1)%3, b=(Site+2)%3;
            if (routeRevision==home.Goals.Revision) {
                home.Goals.Observe(SlimeGoals.Need.Curiosity,Site,previous.Gain,gain,
                    places[a].Gain>=places[b].Gain ? a : b,routeTest==SlimeGoals.Need.Curiosity,Conditions(Site));
                home.Goals.Observe(SlimeGoals.Need.Effort,Site,previous.Trials==0 ? 0 : 1-previous.Cost,1-cost,
                    places[a].Cost<=places[b].Cost ? a : b,routeTest==SlimeGoals.Need.Effort,Conditions(Site));
            }
            previous.Record(++Trips,gain,cost);
        }
        string destination=SlimeRefuge.Place(Site);
        int site=Site;
        bool lit=home.Lamp==Site;
        Cancel();
        RouteReason="Cheguei " + destination + ". A curiosidade caiu " + Points(restGain) +
            " pontos e o cansaço subiu " + Points(spent) + " pontos.";
        string story=tripReason+"\n"+RouteReason+
            " Percorri "+Points(travel)+"% da largura útil em "+landings+(landings==1 ? " salto." : " saltos.")+
            " Luz "+(lit ? "acesa" : "apagada")+
            ". Água "+Points(home.Water)+"%. Broto "+Points(home.Growth)+"%.";
        if (comparable) home.Goals.Stories.Observe(SlimeStories.Kind.Trip,home.Goals.Now,story,
            site,Conditions(site),restGain/curiosity,Math.Min(1,spent/travel),tripChange);
        else home.Goals.Stories.Add(SlimeStories.Kind.Trip,home.Goals.Now,story);
        return true;
    }

    public int Favorite(double fatigue) {
        return Favorite(fatigue,true);
    }
    int Favorite(double fatigue,bool recall) {
        int best=-1;
        double value=-1;
        for (int i=0;i<4;i++) {
            Result r=foods[i];
            if (r.Trials<2) return -1;
            double score=r.Gain+Unit(fatigue)*r.Cost;
            var memory=recall ? home.Goals.Stories.Find(SlimeStories.Kind.Meal,i,fatigue>=.25 ? 1 : 0) : null;
            if (memory!=null) score=.6*score+.4*(memory.Gain+Unit(fatigue)*memory.Cost);
            if (score>value) { value=score; best=i; }
        }
        return best;
    }
    // Metades são comparadas só com metades. As médias pessoais usam porções inteiras.
    sealed class FamilyMeal {
        public int Generation, Original, Rival, Samples;
        public bool Tired, Merged, Tried;
        public readonly double[] Results=new double[4];
        public bool Improved {
            get { return Samples==4 && Math.Min(Results[1],Results[3])>=Math.Max(Results[0],Results[2])+.04; }
        }
        public int NextFruit { get { return Samples%2==0 ? Original : Rival; } }
        public string Describe() {
            string source="Geração "+Generation+" · "+(Tired ? "cansaço" : "fome")+". Recebi a preferência por "+Fruit[Original]+
                ". "+(Samples<4 ? "Quero comparar com " : "Comparei com ")+Fruit[Rival]+".";
            if (Samples<4) return source+" Completamos "+Samples+" de 4 refeições juntos.";
            string rates=" "+Fruit[Original]+" aliviou "+Points((Results[0]+Results[2])/2)+
                "% em média e "+Fruit[Rival]+" aliviou "+Points((Results[1]+Results[3])/2)+"%.";
            if (!Improved) return source+rates+" Mantivemos "+Fruit[Original]+".";
            if (!Merged) return source+rates+" Vou sugerir "+Fruit[Rival]+" quando nos juntarmos.";
            return source+rates+" O gêmeo me ensinou a testar "+Fruit[Rival]+
                (Tried ? ". Já fiz minha própria comparação." : " na próxima oportunidade.");
        }
        public string Save() {
            return string.Join(",",new[]{Generation.ToString(Inv),Original.ToString(Inv),Rival.ToString(Inv),
                Samples.ToString(Inv),Tired ? "1":"0",Merged ? "1":"0",Tried ? "1":"0",
                string.Join(";",Array.ConvertAll(Results,x=>x.ToString("R",Inv)))});
        }
        public static FamilyMeal Load(string row) {
            string[] f=row.Split(',');
            if (f.Length!=8) return null;
            var m=new FamilyMeal { Generation=int.Parse(f[0],Inv), Original=int.Parse(f[1],Inv),
                Rival=int.Parse(f[2],Inv), Samples=int.Parse(f[3],Inv),
                Tired=f[4]=="1", Merged=f[5]=="1", Tried=f[6]=="1" };
            if (m.Generation<=0 || m.Original<0 || m.Original>=4 || m.Rival<0 || m.Rival>=4 ||
                m.Original==m.Rival || m.Samples<0 || m.Samples>4 || (m.Merged && m.Samples!=4) ||
                (m.Tried && !m.Merged)) return null;
            for(int i=4;i<=6;i++) if (f[i]!="0" && f[i]!="1") return null;
            string[] scores=f[7].Split(';');
            if (scores.Length!=4) return null;
            for(int i=0;i<4;i++) {
                m.Results[i]=Read(scores[i],.5);
                if ((i<m.Samples)!=(m.Results[i]>0)) return null;
            }
            return m;
        }
    }
    FamilyMeal tradition, trial;
    bool familyOffer;
    readonly SlimeRefuge.PairEvidence mealPair=new SlimeRefuge.PairEvidence(4);
    int twinOffer=-1;
    int twinBite=-1;
    double twinGain;
    public int SharedFruit { get { return home.ChildGeneration>0 && home.ChildGeneration!=mealPair.Generation ? -1 : mealPair.Shared; } }
    public int TwinTastes(int fruit) { return (int)mealPair.Count[fruit]; }
    public int ChooseTwinFood(double fatigue) {
        if (home.ChildGeneration==0 || home.Goals.Paused) return -1;
        mealPair.Start(home.ChildGeneration);
        int best=0;
        double score=double.MinValue;
        for (int i=0;i<4;i++) {
            // A primeira escolha usa o valor esperado da porção. Depois
            // predominam as próprias refeições, nunca a média do outro.
            double estimate=(Fullness[i]+Unit(fatigue)*Relief[i])*.5;
            double value=mealPair.Count[i]>0 ? mealPair.Gain[i] : estimate;
            if (value>score) { score=value; best=i; }
        }
        return twinOffer=best;
    }
    public void TwinBite(SlimeMind mind,int fruit,bool shared) {
        if (mind.Child==null || home.ChildGeneration==0 || fruit<0 || fruit>=4 || twinBite==fruit) return;
        mealPair.Start(home.ChildGeneration);
        double portion=shared ? .5 : 1;
        double hunger=mind.Child.Hunger, fatigue=mind.Child.Fatigue;
        mind.Child.Hunger=hunger*(1-Fullness[fruit]*portion);
        mind.Child.Fatigue=fatigue*(1-Relief[fruit]*portion*(.5+.5*hunger));
        twinGain=hunger>=.1 ? (hunger-mind.Child.Hunger)/hunger+(fatigue-mind.Child.Fatigue) : 0;
        if (hunger>=.1 && !home.Goals.Paused)
            mealPair.Observe(fruit,Math.Min(1,twinGain),-1,false);
        twinBite=shared && hunger>=.1 ? fruit : -1;
    }
    public string FoodTradition {
        get {
            string history=tradition==null ? "" : tradition.Describe();
            if (SharedFruit>=0) history+=(history=="" ? "" : "\n")+"A dupla escolheu "+Fruit[SharedFruit]+" de forma independente em duas refeições.";
            if (trial!=null && trial.Generation==home.ChildGeneration)
                return trial.Describe()+(history=="" ? "" : "\n"+history);
            if (history!="") return history;
            if (Array.Exists(foods,f=>f.Trials<2)) return "Ainda estou aprendendo. Preciso provar cada fruta duas vezes sozinho.";
            return "Com o gêmeo, posso comparar duas frutas em quatro refeições compartilhadas.";
        }
    }
    public void MergeMeals() {
        if (home.UseFamilyCommunication && trial!=null && trial.Generation==home.ChildGeneration && trial.Samples==4) {
            trial.Merged=true;
            tradition=trial;
        }
        DiscardTrial();
    }
    public void DiscardTrial() {
        trial=null;
        familyOffer=false;
        twinOffer=-1;
        twinBite=-1;
    }
    int FamilyChoice(double fatigue,SlimeGoals.Need need) {
        if (!home.UseFamilyCommunication) return -1;
        int generation=home.ChildGeneration;
        if (trial!=null && trial.Generation!=generation) trial=null;
        if (!home.Goals.CanCompare(need)) return -1;
        bool tired=need==SlimeGoals.Need.Fatigue;
        if (generation==0) {
            if (tradition==null || !tradition.Improved || tradition.Tried || tradition.Tired!=tired) return -1;
            FoodReason=tradition.Describe();
            mealChange=home.Goals.Stories.Change(SlimeStories.Kind.Meal,tradition.Rival,FoodReason);
            familyOffer=true;
            return tradition.Rival;
        }
        if (trial==null) {
            int original=Favorite(fatigue);
            if (original<0 || Array.Exists(foods,f=>f.Trials<2)) return -1;
            if (tradition!=null && tradition.Tired==tired)
                original=tradition.Improved ? tradition.Rival : tradition.Original;
            int rival=-1;
            for (int i=0;i<foods.Length;i++) {
                if (i==original) continue;
                if (rival<0 || (tired ? foods[i].Cost>foods[rival].Cost : foods[i].Gain>foods[rival].Gain)) rival=i;
            }
            trial=new FamilyMeal { Generation=generation, Original=original, Rival=rival, Tired=tired };
        }
        if (trial.Tired!=tired || trial.Samples==4) return -1;
        FoodReason="Quero dividir "+Fruit[trial.NextFruit]+" com o gêmeo. "+trial.Describe();
        familyOffer=true;
        return trial.NextFruit;
    }
    public int ChooseFood(double fatigue) {
        if (home.ChildGeneration>0) mealPair.Start(home.ChildGeneration);
        twinOffer=-1;
        twinBite=-1;
        familyOffer=false;
        mealChange="";
        offered=SelectFood(fatigue);
        return offered;
    }
    int SelectFood(double fatigue) {
        foodTest=null;
        foodRevision=home.Goals.Revision;
        SlimeGoals.Need main=fatigue>=.25 ? SlimeGoals.Need.Fatigue : SlimeGoals.Need.Hunger;
        int proposed=home.Goals.Suggest(main);
        int oldest=Oldest(foods);
        bool testing=home.Goals.Testing(main);
        if (proposed>=0 && (testing || Meals-foods[oldest].Last<8 || home.Goals.JustConfirmed(main))) {
            FoodReason=home.Goals.Motive(main);
            if (testing) foodTest=main;
            else mealChange=home.Goals.Stories.Change(SlimeStories.Kind.Meal,proposed,FoodReason);
            return proposed;
        }
        if (proposed<0 && Meals-foods[oldest].Last<8) {
            int family=FamilyChoice(fatigue,main);
            if (family>=0) return family;
        }
        int best=Favorite(fatigue);
        if (best<0 || Meals-foods[oldest].Last>=8) {
            FoodReason="Quero experimentar " + Fruit[oldest] + " para comparar os resultados.";
            return oldest;
        }
        FoodReason="Escolhi " + Fruit[best] + ". Nas últimas refeições, ela aliviou " +
            Points(foods[best].Gain) + "% da fome e " + Points(foods[best].Cost) + "% do cansaço em média.";
        var memory=home.Goals.Stories.Find(SlimeStories.Kind.Meal,best,fatigue>=.25 ? 1 : 0);
        if (memory!=null) FoodReason+=" "+memory.Recall;
        int baseline=Favorite(fatigue,false);
        if (baseline!=best) FoodReason+=" Sem essa lembrança, eu teria escolhido "+Fruit[baseline]+".";
        mealChange=home.Goals.Stories.Change(SlimeStories.Kind.Meal,best,FoodReason);
        return best;
    }
    public double Eat(SlimeMind mind, int fruit, double hunger, bool shared, double sleepy=0, double bored=0) {
        if (fruit<0 || fruit>=4 || !(hunger>=0 && hunger<=100)) throw new ArgumentOutOfRangeException();
        double portion=shared ? .5 : 1;
        mind.BeginMeal(hunger/100);
        double tired=mind.X[1];
        double remaining=hunger*(1-Fullness[fruit]*portion);
        mind.X[0]=remaining/100;
        mind.X[1]=tired*(1-Relief[fruit]*portion*(.5+.5*hunger/100));
        Exertion=0;
        // o efeito secreto entra antes de fechar a medida, senão ele nunca aprende o que a fruta faz
        mind.S=Math.Max(0,Math.Min(1,mind.S+sleepy));
        mind.X[2]=mind.S;
        mind.X[3]=Math.Max(0,Math.Min(1,mind.X[3]+bored));
        mind.EndMeal();
        bool validOffer=familyOffer && offered==fruit && hunger>=10 && home.Goals.Enabled &&
            !home.Goals.Paused && foodRevision==home.Goals.Revision;
        if (shared && hunger>=10 && twinBite==fruit && home.ChildGeneration==mealPair.Generation &&
            twinOffer>=0 && !home.Goals.Paused && offered==fruit && !familyOffer && foodRevision==home.Goals.Revision)
            mealPair.Confirm(fruit,twinGain,twinOffer);
        twinOffer=-1;
        twinBite=-1;
        if (!shared && hunger>=10) {
            double relief=tired>0 ? (tired-mind.X[1])/tired : foods[fruit].Cost;
            double gain=(hunger-remaining)/hunger;
            bool eligible=!foodTest.HasValue || foodRevision==home.Goals.Revision;
            if (eligible && tired<.25) {
                home.Goals.Observe(SlimeGoals.Need.Hunger,fruit,foods[fruit].Gain,gain,0,
                    foodTest==SlimeGoals.Need.Hunger);
            } else if (eligible) {
                double scale=.5+.5*hunger/100;
                home.Goals.Observe(SlimeGoals.Need.Fatigue,fruit,0,Math.Min(1,relief/scale),2,
                    foodTest==SlimeGoals.Need.Fatigue,1);
            }
            foods[fruit].Record(++Meals,gain,relief);
        }
        string lesson="";
        if (validOffer) {
            if (shared && trial!=null && trial.Generation==home.ChildGeneration && trial.Samples<4 &&
                trial.NextFruit==fruit && trial.Tired==(tired>=.25)) {
                trial.Results[trial.Samples++]=trial.Tired ? (tired-mind.X[1])/tired : (hunger-remaining)/hunger;
                lesson="\n"+trial.Describe();
            } else if (!shared && tradition!=null && home.ChildGeneration==0 &&
                tradition.Rival==fruit && tradition.Tired==(tired>=.25)) {
                tradition.Tried=true;
                lesson="\n"+tradition.Describe();
            }
        }
        familyOffer=false;
        string choice=offered==fruit ? FoodReason+"\n" : "";
        string change=offered==fruit ? mealChange : null;
        offered=-1;
        foodTest=null;
        FoodReason="Comi " + Fruit[fruit] + (shared ? " com o gêmeo" : "") + ". Fome de " +
            Points(hunger/100) + " para " + Points(remaining/100) + "%. Cansaço de " +
            Points(tired) + " para " + Points(mind.X[1]) + "%.";
        string story=choice+FoodReason+
            (shared ? " Dividimos a fruta. Fiquei com metade." : hunger<10 ? " Eu estava com pouca fome." : "")+
            (shared || hunger<10 ? " Deixei essa refeição fora da comparação individual." : "")+lesson;
        if (!shared && hunger>=10 && tired>0)
            home.Goals.Stories.Observe(SlimeStories.Kind.Meal,home.Goals.Now,story,fruit,tired>=.25 ? 1 : 0,
                (hunger-remaining)/hunger,(tired-mind.X[1])/tired,change);
        else home.Goals.Stories.Add(SlimeStories.Kind.Meal,home.Goals.Now,story);
        return remaining;
    }
    public string Report() {
        var lines=new List<string> { "EXPLORAÇÃO",RouteReason };
        for (int i=0;i<3;i++) {
            Result r=places[i];
            lines.Add(home.Name(i)+" · "+r.Trials+" visitas"+(r.Trials==0 ? "" :
                " · curiosidade aliviada "+Points(r.Gain)+"% · esforço por tela "+Points(r.Cost)));
        }
        lines.Add("\nALIMENTAÇÃO");
        lines.Add(FoodReason);
        for (int i=0;i<4;i++) {
            Result r=foods[i];
            lines.Add(Fruit[i]+" · "+r.Trials+" refeições"+(r.Trials==0 ? "" :
                " · fome aliviada "+Points(r.Gain)+"% · cansaço aliviado "+Points(r.Cost)+"%"));
        }
        return string.Join("\n",lines.ToArray());
    }
    public void ForgetFood() {
        mealPair.Start(0);
        twinOffer=-1;
        twinBite=-1;
        tradition=trial=null;
        familyOffer=false;
        offered=-1;
        foodTest=null;
        for (int i=0;i<4;i++) foods[i]=new Result();
        Meals=0;
        FoodReason="Ainda estou descobrindo o que me faz bem.";
    }
    public void Forget() {
        home.Goals.Clear(false);
        Cancel();
        ForgetFood();
        for (int i=0;i<3;i++) places[i]=new Result();
        Trips=0;
        RouteReason="Ainda não explorei o Refúgio.";
    }
    public string Save() {
        var fields=new List<string> { "1",Exertion.ToString("R",Inv) };
        foreach (Result r in places) fields.Add(r.Save());
        foreach (Result r in foods) fields.Add(r.Save());
        string data=string.Join("|",fields.ToArray());
        if (tradition==null && trial==null && mealPair.Generation==0) return data;
        return data+"~"+(tradition==null ? "" : tradition.Save())+"~"+(trial==null ? "" : trial.Save())+
            (mealPair.Generation>0 ? "~"+mealPair.Save() : "");
    }
    static double Read(string value,double max) {
        double n=double.Parse(value,Inv);
        if (!(n>=0 && n<=max)) throw new FormatException();
        return n;
    }
    public static SlimeRoutine Load(SlimeRefuge home,string text) {
        var routine=new SlimeRoutine(home);
        if (string.IsNullOrEmpty(text)) return routine;
        string[] family=text.Split('~');
        string[] fields=family[0].Split('|');
        if (fields.Length!=9 || fields[0]!="1") return routine;
        try { routine.Exertion=Read(fields[1],100); }
        catch (FormatException) { return routine; }
        catch (OverflowException) { return routine; }
        routine.Trips=Restore(fields,2,routine.places);
        routine.Meals=Restore(fields,5,routine.foods);
        if (family.Length==4) routine.mealPair.Load(family[3],home.ChildGeneration>0 ? home.ChildGeneration : home.ParentGeneration);
        if ((family.Length==3 || family.Length==4) && !Array.Exists(routine.foods,x=>x.Trials<2)) {
            try {
                FamilyMeal history=FamilyMeal.Load(family[1]);
                FamilyMeal current=FamilyMeal.Load(family[2]);
                if (history!=null && history.Merged) routine.tradition=history;
                if (current!=null && !current.Merged && current.Generation==home.ChildGeneration) routine.trial=current;
            } catch (FormatException) { }
              catch (OverflowException) { }
        }
        for (int i=0;i<3;i++) {
            Result r=routine.places[i];
            if (routine.Trips>0 && r.Last==routine.Trips)
                routine.RouteReason="Na última exploração fui até "+home.Name(i)+
                    ". Ali aliviei em média "+Points(r.Gain)+"% da curiosidade.";
        }
        for (int i=0;i<4;i++) {
            Result r=routine.foods[i];
            if (routine.Meals>0 && r.Last==routine.Meals)
                routine.FoodReason="A última fruta que comparei foi "+Fruit[i]+
                    ". A redução média da fome com ela foi de "+Points(r.Gain)+"%.";
        }
        var stories=home.Goals.Stories;
        routine.RouteReason=stories.Latest(SlimeStories.Kind.Trip) ?? routine.RouteReason;
        routine.FoodReason=stories.Latest(SlimeStories.Kind.Meal) ?? routine.FoodReason;
        return routine;
    }
    static int Restore(string[] rows,int offset,Result[] results) {
        int total=0;
        var loaded=new Result[results.Length];
        try {
            for (int i=0;i<results.Length;i++) {
                loaded[i]=Result.Load(rows[offset+i]);
                total+=loaded[i].Trials;
            }
        } catch (FormatException) { return 0; }
          catch (OverflowException) { return 0; }
        var seen=new HashSet<int>();
        foreach (Result r in loaded) if (r.Last>total || (r.Last>0 && !seen.Add(r.Last))) return 0;
        if (total>0 && !seen.Contains(total)) return 0;
        Array.Copy(loaded,results,loaded.Length);
        return total;
    }
}
