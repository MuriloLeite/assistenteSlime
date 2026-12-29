using System;
using System.Globalization;

// Tempo de atividade local. Ele planta, rega e colhe quando está em casa; a planta cresce com o app aberto.
public sealed class SlimeWorkshop {
    public const int Interval = 60;    // um serviço por minuto de casa
    public const int Capacity = 6;
    public const int Foods = 14;       // 3 é a pera, que não se planta; 10 a 13 são pratos
    public const int Dish = 10;
    const int CookRest = 900;
    const int LabRest = 600;
    static readonly int[] minutes = {60,60,60,0,20,35,45,60,120,90,0,0,0,0}, yields = {1,1,1,0,2,3,2,3,1,2,0,0,0,0};
    // salada, sopa, torta, geleia: os dois ingredientes de cada uma. Ele não conhece: descobre tentando.
    static readonly int[,] recipes = {{4,7},{6,7},{0,8},{2,5}};
    private readonly System.Collections.Generic.HashSet<int> tried = new System.Collections.Generic.HashSet<int>();
    private int cookWait;
    public static int Minutes(int food) { return minutes[food]; }
    public static int Yield(int food) { return yields[food]; }
    private readonly int[] plots = new int[3], crops = new int[3], grown = new int[3], stock = new int[Foods];
    private int seconds, turn, seed, labWait, sows;
    public bool Enabled { get; set; }
    public int LabStage { get; private set; }
    public int Successes { get; private set; }
    public int Accidents { get; private set; }
    public int LastPlot { get; private set; }
    public int LastCrop { get; private set; }
    public int LastCropStage { get; private set; }
    public int Risk { get { return Math.Max(10, 35 - Math.Min(Successes,5)*5); } }
    public int Plot(int i) { return plots[i]; }
    public int Crop(int i) { return crops[i]; }
    public int Stock(int i) { return stock[i]; }
    static int Recipe(int a,int b) {
        for (int r=0;r<4;r++) if (recipes[r,0]==a && recipes[r,1]==b) return Dish+r;
        return -1;
    }
    public bool Knows(int dish) { int r=dish-Dish; return r>=0 && r<4 && tried.Contains(recipes[r,0]*Dish+recipes[r,1]); }
    // Primeiro o prato que já sabe; senão, com sobra dos dois, uma mistura ainda não tentada. -1 se nada.
    int Pair() {
        var fresh=new System.Collections.Generic.List<int>();
        for (int a=0;a<Dish;a++) for (int b=a+1;b<Dish;b++) {
            if (stock[a]==0 || stock[b]==0) continue;
            int dish=Recipe(a,b);
            if (dish>=0 && Knows(dish) && stock[dish]<Capacity) return a*Dish+b;
            if (stock[a]>1 && stock[b]>1 && !tried.Contains(a*Dish+b)) fresh.Add(a*Dish+b);
        }
        return fresh.Count==0 ? -1 : fresh[new Random(unchecked(seed+tried.Count)).Next(fresh.Count)];
    }
    bool Actionable(int slot) {
        if (slot==4) return cookWait==0 && Pair()>=0;
        if (slot==3) return labWait==0;
        return plots[slot]<2 || (plots[slot]==4 && stock[crops[slot]]<Capacity);
    }
    // Próxima tarefa (0-2 canteiro, 3 bancada, -1 nada). Due: hora de caminhar até lá. Ready: o próximo tique age.
    public int Next { get { for (int i=0;i<5;i++) if (Actionable((turn+i)%5)) return (turn+i)%5; return -1; } }
    public bool Due { get { return Enabled && seconds>=Interval-20 && Next>=0; } }
    public bool Ready { get { return Enabled && seconds>=Interval-1 && Next>=0; } }

    public SlimeWorkshop(int seed) {
        this.seed=seed;
        Enabled=true;
        LastPlot=-1;
    }

    // O que falta na geladeira puxa mais; o que já está plantado, menos.
    int Choose() {
        var weight=new double[Foods]; double total=0;
        for (int f=0;f<Dish;f++) {
            if (yields[f]==0) continue;
            double w=1.0/((1+stock[f])*(1+stock[f]));
            for (int i=0;i<3;i++) if (plots[i]>0 && crops[i]==f) w*=.3;
            weight[f]=w; total+=w;
        }
        var random=new Random(unchecked(seed+31*++sows)); random.Next();
        double at=random.NextDouble()*total;
        int pick=0;
        for (int f=0;f<Dish;f++) if (weight[f]>0) { pick=f; if ((at-=weight[f])<0) break; }
        return pick;
    }

    public string Tick(bool available) {
        if (!Enabled) return "";
        for (int i=0;i<3;i++)
            if (plots[i]==2 || plots[i]==3) {
                int full=minutes[crops[i]]*60;
                if (++grown[i]>=full) plots[i]=4; else if (grown[i]>=full/2) plots[i]=3;
            }
        if (labWait>0) labWait--;
        if (cookWait>0) cookWait--;
        if (!available) return "";
        if (seconds<Interval) seconds++;
        int slot=Next;
        if (seconds<Interval || slot<0) return "";
        seconds=0;
        turn=(slot+1)%5;
        if (slot==4) {
            int pair=Pair(), a=pair/Dish, b=pair%Dish, dish=Recipe(a,b);
            stock[a]--; stock[b]--; tried.Add(pair); cookWait=CookRest;
            if (dish>=0) stock[dish]++;
            LastCrop=dish;
            return "cozinha";
        }
        if (slot<3) {
            LastPlot=slot;
            LastCropStage=plots[slot];
            if (plots[slot]==0) { crops[slot]=Choose(); plots[slot]=1; }
            else if (plots[slot]==1) { plots[slot]=2; grown[slot]=0; }
            else { stock[crops[slot]]=Math.Min(Capacity,stock[crops[slot]]+yields[crops[slot]]); plots[slot]=0; }
            LastCrop=crops[slot];
            return "horta";
        }
        labWait=LabRest;
        if (LabStage==1) {
            // Uma experiência fictícia. A experiência reduz a chance de acidente, sem eliminá-la.
            int roll=new Random(unchecked(seed+Successes+Accidents)).Next(100);
            if (roll<Risk) {
                Accidents++;
                LabStage=3;
                return "estouro";
            }
            Successes++;
            LabStage=2;
        } else {
            LabStage=1;
        }
        return "laboratorio";
    }

    public bool Put(int index) {
        if (index<0 || index>=Foods || stock[index]>=Capacity) return false;
        stock[index]++;
        return true;
    }

    public bool Take(int index) {
        if (index<0 || index>=Foods || stock[index]==0) return false;
        stock[index]--;
        return true;
    }

    public string Save() {
        var values=new System.Collections.Generic.List<int>(new[] {3,seed,Enabled ? 1 : 0,seconds,turn,LabStage,Successes,Accidents,LastPlot,LastCropStage,LastCrop,labWait,sows});
        for (int i=0;i<3;i++) { values.Add(crops[i]); values.Add(plots[i]); values.Add(grown[i]); }
        values.AddRange(stock);
        values.Add(cookWait);
        // as misturas já tentadas, 18 por número
        var bits=new int[5];
        foreach (int pair in tried) { int i=pair/Dish, j=pair%Dish, n=i*(2*Dish-i-1)/2+j-i-1; bits[n/18]|=1<<(n%18); }
        values.AddRange(bits);
        return string.Join(",",values.ConvertAll(n=>n.ToString(CultureInfo.InvariantCulture)));
    }

    static bool In(int value,int min,int max) { return value>=min && value<=max; }

    public static SlimeWorkshop Load(string saved, int seed) {
        var fresh=new SlimeWorkshop(seed);
        if (String.IsNullOrEmpty(saved) || saved.Length>600) return fresh;
        string[] fields=saved.Split(',');
        var n=new int[fields.Length];
        for (int i=0;i<n.Length;i++)
            if (!int.TryParse(fields[i],NumberStyles.Integer,CultureInfo.InvariantCulture,out n[i])) return fresh;
        bool old=n.Length==16 && n[0]==1;
        bool two=n.Length==32 && n[0]==2;   // dez comidas, sem cozinha
        if (!old && !two && !(n.Length==42 && n[0]==3)) return fresh;
        if (!In(n[2],0,1) || !In(n[3],0,180) || !In(n[4],0,4) || !In(n[5],0,3) || !In(n[6],0,10000000) || !In(n[7],0,10000000) ||
            !In(n[8],-1,2) || !In(n[9],0,4)) return fresh;
        var r=new SlimeWorkshop(n[1]) { Enabled=n[2]==1, seconds=Math.Min(n[3],Interval-1), turn=n[4], LabStage=n[5],
            Successes=n[6], Accidents=n[7], LastPlot=n[8], LastCropStage=n[9] };
        if (old) {   // o canteiro i era da fruta i
            for (int i=0;i<3;i++) {
                if (!In(n[10+i],0,4) || !In(n[13+i],0,Capacity)) return fresh;
                r.crops[i]=i; r.plots[i]=n[10+i]; r.stock[i]=n[13+i];
                if (r.plots[i]==3) r.grown[i]=minutes[i]*30;
            }
            r.LastCrop=Math.Max(0,r.LastPlot);
            return r;
        }
        if (!In(n[10],-1,Foods-1) || !In(n[11],0,LabRest) || !In(n[12],0,100000000)) return fresh;
        r.LastCrop=n[10]; r.labWait=n[11]; r.sows=n[12];
        for (int i=0;i<3;i++) {
            int c=n[13+3*i], stage=n[14+3*i], g=n[15+3*i];
            if (!In(c,0,Foods-1) || yields[c]==0 || !In(stage,0,4) || !In(g,0,minutes[c]*60)) return fresh;
            r.crops[i]=c; r.plots[i]=stage; r.grown[i]=g;
        }
        for (int i=0;i<(two ? Dish : Foods);i++) { if (!In(n[22+i],0,Capacity)) return fresh; r.stock[i]=n[22+i]; }
        if (!two) {
            if (!In(n[36],0,CookRest)) return fresh;
            r.cookWait=n[36];
            for (int a=0,k=0;a<Dish;a++) for (int b=a+1;b<Dish;b++,k++) if ((n[37+k/18] & (1<<(k%18)))!=0) r.tried.Add(a*Dish+b);
        }
        return r;
    }
}
