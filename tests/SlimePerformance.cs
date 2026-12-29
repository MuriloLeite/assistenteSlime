using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Windows;
using System.Windows.Media;

// Compilado apenas dentro da cópia de teste. Não observa dados pessoais.
public static class SlimePerformance {
    static readonly Process body=Process.GetCurrentProcess();
    static readonly CultureInfo inv=CultureInfo.InvariantCulture;
    static readonly List<double> ticks=new List<double>(4096), frames=new List<double>(4096),
        work=new List<double>(4096), decisions=new List<double>(128), resident=new List<double>(120);
    static long begin, lastTick, lastFrame, lastSample, frameStart, cpu;
    static int paints, invalid, thread, number;
    static bool active, visible;
    static double peak;
    static long Now { get { return Stopwatch.GetTimestamp(); } }
    static double Ms(long delta) { return delta*1000.0/Stopwatch.Frequency; }
    static double Quantile(List<double> items,double p) {
        if (items.Count==0) return double.NaN;
        items.Sort();
        return items[(int)Math.Ceiling(items.Count*p)-1];
    }
    public static void Begin(bool show) {
        thread=System.Threading.Thread.CurrentThread.ManagedThreadId;
        visible=show;
        ticks.Clear(); frames.Clear(); decisions.Clear(); work.Clear(); resident.Clear();
        paints=invalid=0;
        lastTick=lastFrame=frameStart=0;
        peak=0;
        body.Refresh();
        cpu=body.TotalProcessorTime.Ticks;
        lastSample=begin=Now;
        active=true;
    }
    public static void Frame(bool show) {
        if (!active) return;
        long now=Now;
        if (visible!=show || thread!=System.Threading.Thread.CurrentThread.ManagedThreadId) invalid++;
        if (lastTick>0) ticks.Add(Ms(now-lastTick));
        frameStart=lastTick=now;
        if (now-lastSample>=Stopwatch.Frequency) {
            body.Refresh();
            double memory=body.WorkingSet64/1048576.0;
            resident.Add(memory);
            peak=Math.Max(peak,memory);
            lastSample=now;
        }
    }
    public static void Paint() {
        if (!active) return;
        long now=Now;
        if (lastFrame>0) frames.Add(Ms(now-lastFrame));
        lastFrame=now;
        paints++;
    }
    public static void EndFrame() {
        if (active && frameStart>0) work.Add(Ms(Now-frameStart));
    }
    public static string Decide(SlimeMind mind) {
        long start=Now;
        string result=mind.Decide();
        if (active) decisions.Add(Ms(Now-start));
        return result;
    }
    // Mesmo fluxo nos dois binários. Mede a decisão no dispatcher sem
    // acrescentar decisões à vida real, ao registro de atos ou aos quadros.
    public static double[] Probe() {
        var mind=new SlimeMind(57);
        var gate=new SlimeGate();
        var date=new DateTime(2026,1,5);
        gate.Advance(date);
        for (int day=1;day<=7;day++) {
            for (int i=0;i<5;i++) gate.Score(0,.1,.2);
            gate.Advance(date.AddDays(day));
        }
        var policy=new SlimeInstinct(mind,new SlimeNet(811),gate);
        var reviewType=typeof(SlimeMind).Assembly.GetType("SlimeReview");
        if (reviewType!=null && reviewType.GetMethod("Watch")!=null) {
            var review=Activator.CreateInstance(reviewType,date);
            reviewType.GetMethod("Watch").Invoke(review,new object[]{mind});
        }
        var result=new List<double>(4000);
        for (int i=0;i<4500;i++) {
            double hour=9+(i%60)/60.0;
            mind.Sense(10,hour,false,false,false,false,"chat",false,false);
            mind.Step(10,hour,false,false,.2);
            var moment=new SlimeMoment {Time=date.AddDays(8).AddSeconds(i*10),Situation=5};
            policy.Observe(moment);
            long start=Now;
            mind.Decide();
            long end=Now;
            if (i>=500) result.Add(Ms(end-start));
            mind.FinishEffect(false);
        }
        return new[]{Quantile(result,.95),Quantile(result,.99)};
    }
    public static void Finish(string file) {
        active=false;
        body.Refresh();
        double seconds=Ms(Now-begin)/1000;
        double percent=(body.TotalProcessorTime.Ticks-cpu)/100000.0/seconds;
        if (invalid!=0 || (visible ? paints==0 : paints!=0) || resident.Count<1)
            throw new InvalidOperationException("Estado da cena ou amostragem inválidos.");
        var probe=Probe();
        // Memória em uso de fato: sem o lixo que o .NET ainda não recolheu, que varia vários MiB ao acaso.
        double managed=0;
        GC.Collect(); GC.WaitForPendingFinalizers(); managed=GC.GetTotalMemory(true)/1048576.0;
        body.Refresh();
        double settled=body.WorkingSet64/1048576.0;
        string row=String.Format(inv,"{0},{1},{2:F3},{3:F4},{4:F4},{5:F4},{6},{7},{8:F5},{9:F5},{10:F5},{11},{12:F5},{13:F5},{14:F5},{15:F4},{16:F4}\n",
            ++number,visible ? "visivel":"invisivel",seconds,percent,Quantile(resident,.5),peak,
            ticks.Count,paints,Quantile(ticks,.99),Quantile(frames,.99),Quantile(work,.99),decisions.Count,
            Quantile(decisions,.95),probe[0],probe[1],settled,managed);
        File.AppendAllText(file,row);
        Console.WriteLine(row.Trim());
    }
}
