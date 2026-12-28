using System.Linq;
using System;
using System.Text.RegularExpressions;
using System.Globalization;

// A prova só guarda contagens. Não guarda gravações nem transcrições.
public sealed class SlimeVoiceScore {
  public int Count { get; private set; }
  public int Words { get; private set; }
  public int Errors { get; private set; }
  public double Slowest { get; private set; }
  public bool Approved { get { return Count==20 && Words>0 && Errors*10<=Words && Slowest<=3; } }

  static string[] Tokens(string text) {
    return Regex.Split((text ?? "").ToLower(CultureInfo.GetCultureInfo("pt-BR")),@"[^\p{L}\p{Nd}]+").Where(w=>w.Length>0).ToArray();
  }
  public void Record(string spoken,string recognized,double seconds) {
    if (Count>=20 || seconds<0 || double.IsNaN(seconds)) throw new ArgumentException("Prova inválida.");
    string[] expected=Tokens(spoken.Trim()), got=Tokens((recognized ?? "").Trim());
    int a=expected.Length,b=got.Length;
    if (a==0) throw new ArgumentException("Frase vazia.");
    int[,] distance=new int[a+1,b+1];
    for (int i=0;i<=a;i++) distance[i,0]=i;
    for (int j=0;j<=b;j++) distance[0,j]=j;
    for (int i=1;i<=a;i++) for (int j=1;j<=b;j++)
      distance[i,j]=Math.Min(Math.Min(distance[i-1,j]+1,distance[i,j-1]+1),
                              distance[i-1,j-1]+(expected[i-1]==got[j-1]?0:1));
    Words+=a;
    Errors+=distance[a,b];
    Slowest=Math.Max(Slowest,seconds);
    Count++;
  }
}
