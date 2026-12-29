using System;
using System.Globalization;
using System.Text;

public static class SlimeEffects {
  // A compilação também aceita a mente da versão anterior, que não tem FinishEffect.
  static readonly System.Reflection.MethodInfo finish=typeof(SlimeMind).GetMethod("FinishEffect");
  static void Finish(SlimeMind mind,bool interrupted) {
    if (finish!=null) finish.Invoke(mind,new object[]{interrupted});
  }
  // Agenda independente das decisões. Os dois grupos recebem os mesmos
  // horários de digitação, refeições, carinho e troca de contexto.
  public static string Run(int days,int firstSeed) {
    return Run(days,firstSeed,3100+firstSeed,null,new DateTime(2026,1,5));
  }

  public static string Run(int days,int firstSeed,int environmentSeed,int? policySeed,DateTime start) {
    return Run(days,firstSeed,environmentSeed,policySeed,start,6);
  }

  public static string Run(int days,int firstSeed,int environmentSeed,int? policySeed,DateTime start,int seedCount) {
    var report=new StringBuilder();
    for(int i=0;i<seedCount;i++) {
      int seed=firstSeed+i;
      // A mente de comparação pode oferecer apenas o construtor original.
      var mind=new SlimeMind(seed);
      if (policySeed.HasValue) {
        var ctor=typeof(SlimeMind).GetConstructor(System.Reflection.BindingFlags.Instance |
          System.Reflection.BindingFlags.NonPublic,null,new Type[]{typeof(int),typeof(int?)},null);
        if (ctor==null) throw new NotSupportedException("Esta base aceita somente a semente original.");
        mind=(SlimeMind)ctor.Invoke(new object[]{seed,policySeed.Value+i});
      }
      var routine=new SlimeRoutine(new SlimeRefuge(start.Date));
      mind.PhysicalHops=true;
      double x=800, high=0, rest=0;
      double[] above=new double[7];
      int interruptions=0, actions=0;
      var schedule=new Random(environmentSeed+i);
      for(int day=0;day<days;day++) {
        double left=0, fed=0;
        bool active=false,trip=false;
        int typingAt=0,typingEnd=0,petAt=0;
        for(int second=0;second<8*3600;second++) {
          if(second==typingAt) {
            typingAt+=schedule.Next(180,601);
            typingEnd=second+schedule.Next(5,21);
          }
          if(second==petAt) { mind.Event("pet",8); petAt+=schedule.Next(480,901); }
          bool typing=second<typingEnd;
          DateTime now=start.Date.AddDays(day).AddHours(9).AddSeconds(second);
          double hour=now.TimeOfDay.TotalHours;
          if (second%10800==0) {
            mind.Event("fruit",8);
            double remaining=routine.Eat(mind,day%4,routine.Hunger((second-fed)/60),false);
            fed=second-180*remaining;
          }
          double hunger=routine.Hunger((second-fed)/60.0);
          bool weekend=now.DayOfWeek==DayOfWeek.Saturday || now.DayOfWeek==DayOfWeek.Sunday;
          mind.Sense(1,hour,weekend,typing,false,false,second%3600<1800 ? "code" : "chat",false,false);
          mind.Step(1,hour,false,false,hunger/100);
          if(active && typing) {
            mind.Event("interrupt",8); Finish(mind,true); routine.Cancel();
            active=false; trip=false; interruptions++; left=0;
          }
          if(left<=0 && !typing) {
            if(active) {
              bool completed=true;
              if(trip) { x=routine.Destination; completed=routine.Land(mind,x,10.5,hunger,1600); }
              Finish(mind,!completed);
            }
            string name=mind.Decide();
            active=name!="rest" && name!="sneeze";
            trip=name=="hop";
            if(trip && routine.Plan(mind,x,24,1576)<0) { active=trip=false; }
            if(active) { actions++; left=mind.Choices[mind.LastAct].Dur; }
            else left=name=="rest" ? mind.RestSeconds : 1.6;
          }
          if(!active) rest++;
          left--;
          bool any=false;
          for(int k=0;k<7;k++) if(mind.X[k]>.8) { above[k]++; any=true; }
          if(any) high++;
        }
        // Janela de sono fora do período de interação. Não há decisões nem pontuação.
        mind.Sense(0,17,false,false,false,true,"",false,false);
        mind.Step(16*3600,1,true,true,0);
      }
      report.AppendFormat(CultureInfo.InvariantCulture,
        "semente={0} critico={1} interrupcoes={2} atos={3} pausa={4:F3} porNecessidade={5}\n",
        seed,high,interruptions,actions,rest/(days*28800),String.Join(",",Array.ConvertAll(above,d=>d.ToString("F0"))));
    }
    return report.ToString();
  }
}
