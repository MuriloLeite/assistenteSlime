using System;
using System.Globalization;

// Tempo de atividade local. Cada decisão avança uma etapa, sem acumular ações enquanto o app está fechado.
public sealed class SlimeWorkshop {
    public const int Interval = 180;   // cerca de uma hora de atividade por fruta
    public const int Capacity = 6;
    private readonly int[] plots = new int[3], stock = new int[3];
    private int seconds, turn, seed;
    public bool Enabled { get; set; }
    public int LabStage { get; private set; }
    public int Successes { get; private set; }
    public int Accidents { get; private set; }
    public int LastPlot { get; private set; }
    public int LastCropStage { get; private set; }
    public int Risk { get { return Math.Max(10, 35 - Math.Min(Successes,5)*5); } }
    public int Plot(int i) { return plots[i]; }
    // Próxima tarefa (0-2 canteiro, 3 bancada). Due: hora de caminhar até lá. Ready: o próximo tique age.
    public int Next { get { return turn; } }
    public bool Due { get { return Enabled && seconds>=Interval-20; } }
    public bool Ready { get { return Enabled && seconds>=Interval-1; } }
    public int Stock(int i) { return stock[i]; }

    public SlimeWorkshop(int seed) {
        this.seed=seed;
        Enabled=true;
        LastPlot=-1;
    }

    public string Tick(bool available) {
        if (!Enabled || !available || ++seconds<Interval) return "";
        seconds=0;
        int slot=turn;
        turn=(turn+1)%4;
        if (slot<3) {
            if (plots[slot]==4 && stock[slot]>=Capacity) return "";
            LastPlot=slot;
            LastCropStage=plots[slot];
            if (plots[slot]==4) stock[slot]++;
            plots[slot]=(plots[slot]+1)%5;
            return "horta";
        }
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

    public bool Take(int index) {
        if (index<0 || index>=stock.Length || stock[index]==0) return false;
        stock[index]--;
        return true;
    }

    public string Save() {
        int[] values={1,seed,Enabled ? 1 : 0,seconds,turn,LabStage,Successes,Accidents,LastPlot,LastCropStage,
                      plots[0],plots[1],plots[2],stock[0],stock[1],stock[2]};
        return string.Join(",",Array.ConvertAll(values,n=>n.ToString(CultureInfo.InvariantCulture)));
    }

    public static SlimeWorkshop Load(string saved, int seed) {
        var fresh=new SlimeWorkshop(seed);
        if (String.IsNullOrEmpty(saved) || saved.Length>200) return fresh;
        string[] fields=saved.Split(',');
        if (fields.Length!=16) return fresh;
        var n=new int[fields.Length];
        for (int i=0;i<n.Length;i++)
            if (!int.TryParse(fields[i],NumberStyles.Integer,CultureInfo.InvariantCulture,out n[i])) return fresh;
        if (n[0]!=1 || n[2]<0 || n[2]>1 || n[3]<0 || n[3]>=Interval || n[4]<0 || n[4]>3 ||
            n[5]<0 || n[5]>3 || n[6]<0 || n[7]<0 || n[6]>10000000 || n[7]>10000000 ||
            n[8]<-1 || n[8]>2 || n[9]<0 || n[9]>4) return fresh;
        for (int i=0;i<3;i++)
            if (n[10+i]<0 || n[10+i]>4 || n[13+i]<0 || n[13+i]>Capacity) return fresh;
        var result=new SlimeWorkshop(n[1]) { Enabled=n[2]==1, seconds=n[3], turn=n[4], LabStage=n[5],
            Successes=n[6], Accidents=n[7], LastPlot=n[8], LastCropStage=n[9] };
        Array.Copy(n,10,result.plots,0,3);
        Array.Copy(n,13,result.stock,0,3);
        return result;
    }
}
