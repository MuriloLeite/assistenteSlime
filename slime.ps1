# Slime mascot - corpo mole (squash & stretch por mola), pula, esparrama quando cai de alto, muda de forma conforme a situacao.
# Sair pelo menu da bandeja. (MASCOTE_PREVIEW=arquivo.png gera uma folha dos sprites)
Add-Type -Language CSharp -TypeDefinition @'
using System; using System.Runtime.InteropServices;
public class W {
 [StructLayout(LayoutKind.Sequential)] public struct PT { public int X, Y; }
 [StructLayout(LayoutKind.Sequential)] public struct Rect { public int Left, Top, Right, Bottom; }
 [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h,int i);
 [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h,int i,int v);
 [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h,IntPtr after,int x,int y,int w,int hgt,uint flags);
 [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h,out Rect rect);
 [DllImport("user32.dll")] public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);
 [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int k);
 [DllImport("user32.dll")] public static extern bool GetCursorPos(out PT p);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, System.Text.StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, System.Text.StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 [DllImport("user32.dll")] public static extern uint GetClipboardSequenceNumber();
 public static bool AnyKeyDown(int[] keys) {
  foreach (int key in keys) if (GetAsyncKeyState(key) < 0) return true;
  return false;
 }
}

public static class BlenderAudio {
 public static byte[] Reaction(int pitch, double seconds, int volume, bool shout, bool impact) {
  const int rate=22050;
  int count=(int)(rate*seconds);
  var stream=new System.IO.MemoryStream(44+count*2);
  using(var writer=new System.IO.BinaryWriter(stream)) {
   writer.Write(System.Text.Encoding.ASCII.GetBytes("RIFF")); writer.Write(36+count*2);
   writer.Write(System.Text.Encoding.ASCII.GetBytes("WAVEfmt ")); writer.Write(16);
   writer.Write((short)1); writer.Write((short)1); writer.Write(rate); writer.Write(rate*2);
   writer.Write((short)2); writer.Write((short)16);
   writer.Write(System.Text.Encoding.ASCII.GetBytes("data")); writer.Write(count*2);
   double phase=0;
   for(int i=0;i<count;i++) {
    double u=(double)i/count;
    phase+=2*Math.PI*pitch*(1+.22*Math.Sin(u*Math.PI)-.26*u+.045*Math.Sin(u*31))/rate;
    double gain=Math.Min(1,u*18)*Math.Pow(1-u,.86);
    double wave=.66*Math.Sin(phase)+(shout ? .21 : .09)*Math.Sin(2*phase)+.12*Math.Sin(3*phase);
    double thud=impact ? .68*Math.Sin(2*Math.PI*(112-44*u)*i/rate)*Math.Exp(-u*22) : 0;
    double cry=shout ? .82+.18*Math.Sin(u*39) : 1;
    writer.Write((short)Math.Max(-32767,Math.Min(32767,(gain*wave*cry+thud)*180*volume)));
   }
  }
  return stream.ToArray();
 }

 public static System.Threading.Tasks.Task<byte[]> Prepare(double[] beats, double[] lengths, double end, int master, int voice, int effects, int seed, bool release, int intensity) {
  return System.Threading.Tasks.Task.Run(() => Render(beats,lengths,end,0,master,voice,effects,seed,release,intensity));
 }

 public static byte[] FromTime(byte[] audio, double seconds) {
  const int rate = 22050, header = 44;
  if (seconds < .023) return audio;
  int offset = Math.Min(audio.Length - header, (int)(seconds * rate) * 2);
  int length = audio.Length - header - offset;
  if (length < 2) return null;
  var clip = new byte[header + length];
  Array.Copy(audio,clip,header);
  Array.Copy(BitConverter.GetBytes(length+36),0,clip,4,4);
  Array.Copy(BitConverter.GetBytes(length),0,clip,40,4);
  Buffer.BlockCopy(audio,header+offset,clip,header,length);
  int fadeSamples = Math.Min(rate/125,length/2);
  for (int i=0; i<fadeSamples; i++) {
   int start=header+i*2;
   short value=(short)(BitConverter.ToInt16(clip,start)*i/fadeSamples);
   clip[start]=(byte)(value & 255);
   clip[start+1]=(byte)((value >> 8) & 255);
  }
  return clip;
 }

 public static byte[] Render(double[] beats, double[] lengths, double end, double offset, int master, int voice, int effects, int seed, bool release, int intensity) {
  const int rate = 22050;
  const double Tau = 2 * Math.PI;
  int count = Math.Max(0, (int)((end - offset) * rate));
  var stream = new System.IO.MemoryStream(44 + count * 2);
  var random = new Random(seed);
  var pitches = new double[beats.Length];
  for (int i = 0; i < pitches.Length; i++) pitches[i] = 365 + (i % 4) * 81 + random.Next(-48, 49) + (!release ? 6*i : 0);
  using (var writer = new System.IO.BinaryWriter(stream)) {
   writer.Write(System.Text.Encoding.ASCII.GetBytes("RIFF"));
   writer.Write(36 + count * 2);
   writer.Write(System.Text.Encoding.ASCII.GetBytes("WAVEfmt "));
   writer.Write(16); writer.Write((short)1); writer.Write((short)1);
   writer.Write(rate); writer.Write(rate * 2); writer.Write((short)2); writer.Write((short)16);
   writer.Write(System.Text.Encoding.ASCII.GetBytes("data")); writer.Write(count * 2);
   double motorPhase = 0, vocalPhase = 0;
   int beat = -1;
   for (int i = 0; i < count; i++) {
    double t = offset + (double)i / rate;
    while (beat + 1 < beats.Length && t >= beats[beat + 1]) { beat++; vocalPhase = 0; }
    double since = beat < 0 ? 1 : t - beats[beat];
    double u = beat < 0 ? 1 : since / lengths[beat];
    double envelope = u < 1 ? Math.Min(1, u * 23) * Math.Pow(1 - u, .43) : 0;
    double motor = 0, thump = 0, cry = 0;
    double noise = random.NextDouble() * 2 - 1;
    double rev = release ? Math.Max(0, 1 - t / .53) : Math.Max(0, Math.Min(1, (t - .28) / .88));
    motorPhase += Tau * ((release ? 64 : 48) + rev * 84 + 6 * Math.Sin(t * 34)) / rate;
    motor = rev * (.21 * Math.Sin(motorPhase) + .12 * Math.Sin(motorPhase * 2) + .06 * noise) * (1 - .81 * envelope * voice / 100.0);
    if (since < .17) thump = Math.Exp(-since * 29) * (.51 * Math.Sin(Tau * (105 * since - 105 * since * since)) + .19 * noise + .17*Math.Sin(Tau*710*since)*Math.Exp(-since*43));
    if (envelope > 0) {
     double pitch = pitches[beat] * (1 + .46 * Math.Sin(Math.PI * u) - .40 * u + .072 * Math.Sin(t * 135));
     vocalPhase += Tau * pitch / rate;
     double tremble=.82+.18*Math.Sin(since*(57+intensity*11));
     double stress=release ? .70 : .94+.22*intensity;
     cry = stress * tremble * envelope * (.57 * Math.Sin(vocalPhase) + .23 * Math.Sin(vocalPhase * 2) + .18 * Math.Sin(vocalPhase * 3) + .09 * Math.Sin(vocalPhase * 5) + .09 * noise);
    }
    double fade = Math.Min(1, Math.Min(i / (.008 * rate), (count - i) / (.025 * rate)));
    double value = fade * master / 100.0 * ((motor + thump) * effects / 100.0 + cry * voice / 100.0);
    writer.Write((short)(Math.Tanh(value*1.18) * 30000));
   }
  }
  return stream.ToArray();
 }
}

public class Blob {
  public const int W = 64, H = 48; public const double BY = 44.0, W0 = 24, H0 = 19;
  public double cx = 32, sx = 1, sy = 1, tip, lean, wob, wobPh, edge, t, bub, armR, armRA, armL, armLA, hb, eyeDx, eyeDy, ball, wf, fxX, fxY, hX, hY, mX, mY;
  public int eye, mouth, typing, blush, wink, form, hue, bottle, cap, glasses, snack, accessory, lid, brow;
  public bool impactBare;
  public double faceLagX, faceLagY, highlightLag, eyeSpread, fluid, fluidFlow, fluidVolume;
  int[] b = new int[W*H];
  const int Ink=25, Violet=26, Lilac=27, Bronze=28, Gold=29, Shine=30, Berry=31, Rose=32, Pearl=33,
    Ember=34, Flame=35, Peach=36, WoolShadow=37, Wool=38, Ivory=39, Ocean=40, Mint=41, Ice=42,
    Navy=43, Sky=44, Frost=45, LeafDark=46, Leaf=47, Wood=48, Tan=49, Straw=50, Linen=51, Wine=52, Ruby=53, Coral=54;
  static readonly int[] pal = { 0, 0x8DF0B4, 0x55D08E, 0x33A874, 0x1F6F57, 0xF2FFF7, 0x16302B, 0xFF8FA8, 0xFF9DB5, 0xC3CAD3, 0x2A3038, 0xA8E2FF, 0x5F6368, 0xDDF6FF, 0xFFFFFF, 0xFFC9DA, 0xFF8FB3, 0xE0608F, 0xFFE066, 0x5B3FA0, 0x7B5CC9, 0xC9A8F5, 0xFFEFFB, 0xFF8A3D, 0xE04B3A,
    0x302451,0x7251B5,0xAB8DED,0x93602E,0xF0BF50,0xFFF0A3,0x9C426D,0xDB6F9B,0xF8C5DA,
    0x923B37,0xE66A45,0xFFC48B,0xB7ADC6,0xE2DCE8,0xFFF9F0,0x365E76,0x64BDAA,0xC6F6EB,
    0x354C83,0x76A9E5,0xCEE3FF,0x42644A,0x80B96D,0x725044,0xBD8A57,0xE8B96D,0xFCE2A9,0x742E45,0xCD4860,0xF4867D };
  static readonly int[][] hues = { new int[]{0x8DF0B4,0x55D08E,0x33A874,0x1F6F57}, new int[]{0xB5E4FF,0x5BA8F0,0x3578C0,0x1F4F8F}, new int[]{0xD8C0FF,0x9B6FE0,0x6A45B0,0x3F2A80}, new int[]{0xFFC4DA,0xFF8FB3,0xE0608F,0x8F2F5F}, new int[]{0xFFF0A0,0xFFD84A,0xE0A820,0x8F6010} };
  int[] pl = new int[pal.Length];
  static readonly int[] alpha = { 0, 228, 228, 228, 255, 240, 255, 255, 190, 255, 255, 255, 255, 110, 220, 235, 235, 235, 255, 255, 255, 255, 175, 255, 255 };
  double Ws, Hs;

  int At(int x,int y){ return x>=0&&x<W&&y>=0&&y<H ? b[y*W+x] : 0; }
  void Px(int x,int y,int c){ if(x>=0&&x<W&&y>=0&&y<H) b[y*W+x]=c; }
  void Rect(int x,int y,int w,int h,int c){ for(int j=0;j<h;j++) for(int i=0;i<w;i++) Px(x+i,y+j,c); }
  void Disc(double cx0,double cy0,double r,int c){
    for(int y=(int)Math.Floor(cy0-r);y<=(int)Math.Ceiling(cy0+r);y++) for(int x=(int)Math.Floor(cx0-r);x<=(int)Math.Ceiling(cx0+r);x++){
      double dx=x+0.5-cx0,dy=y+0.5-cy0; if(dx*dx+dy*dy<=r*r) Px(x,y,c); } }
  void Cap(double ax,double ay,double bx,double by,double ra,double rb,int c){
    double m=Math.Max(ra,rb), vx=bx-ax, vy=by-ay, l2=vx*vx+vy*vy;
    for(int y=(int)Math.Floor(Math.Min(ay,by)-m);y<=(int)Math.Ceiling(Math.Max(ay,by)+m);y++)
    for(int x=(int)Math.Floor(Math.Min(ax,bx)-m);x<=(int)Math.Ceiling(Math.Max(ax,bx)+m);x++){
      double px=x+0.5,py=y+0.5, t0=l2<1e-9?0:((px-ax)*vx+(py-ay)*vy)/l2; t0=t0<0?0:(t0>1?1:t0);
      double qx=ax+vx*t0-px, qy=ay+vy*t0-py, r=ra+(rb-ra)*t0; if(qx*qx+qy*qy<=r*r) Px(x,y,c); } }

  double Prof(double v){ double d=Math.Sqrt(Math.Max(0,1-Math.Pow(v,2.3))); return d*(1-tip*0.7*Math.Pow(v,1.15)); }
  double Hw(double v){ return (Ws/2)*Prof(v); }
  double Cl(double v){ return cx+lean*Ws*0.45*v*v; }

  void Body(){
    double reach=Ws*(.5+Math.Abs(lean)*.45);
    int firstX=Math.Max(0,(int)Math.Floor(cx-reach)), lastX=Math.Min(W-1,(int)Math.Ceiling(cx+reach));
    double wobble=wob*0.07*Math.Min(1.0,sy);
    for(int x=firstX;x<=lastX;x++){
      double px=x+0.5, xr=(px-cx)/(Ws/2);
      double wave=Math.Sin(xr*5.5-wobPh*.53);
      double lip=Math.Sin(xr*9.2+wobPh*.31);
      double m=1+edge*0.28*Math.Sin(xr*6.5+wobPh*0.7)+wobble*Math.Sin(xr*3.2-wobPh);
      m+=fluid*(.13*wave+.045*lip+.13*fluidFlow*xr);
      if(fluidVolume>.01) m+=fluidVolume*(.14*Math.Sin(xr*7+.6)-.06);
      m=Math.Max(.28,m);
      int firstY=Math.Max(0,(int)Math.Floor(BY-Hs*m));
      for(int y=firstY;y<(int)BY;y++){
      double py=y+0.5;
      double v=(BY-py)/(Hs*m); if(v<0||v>1) continue;
      double rowB=BY-py, hw=(Ws/2)*Prof(v)*(0.86+0.14*Math.Min(1.0,rowB/2.0));
      double dxp=px-Cl(v); if(Math.Abs(dxp)>hw) continue;
      double e=1-Math.Abs(dxp)/hw; int c = v<0.2?3 : v<0.55?2 : 1;
      if(e<0.16){ if(dxp>0) c=3; else if(v>0.3) c=1; }
      if(fluid>.22 && v>.65 && v<.82 && e>.12 && e<.48 && wave>.48) c=5;
      if(((x+y)&1)==0){ if(v>=0.2&&v<0.27) c=3; else if(v>=0.55&&v<0.62) c=2; }
      b[y*W+x]=c; } }
    if(Hs>9){                                   // brilho e bolhas internas
      double hx=Cl(0.72)-Ws*0.27+highlightLag, hy=BY-Hs*0.72, rx=Math.Max(1.3,Ws*0.07), ry=Math.Max(1.3,Hs*0.1);
      for(int y=(int)(hy-ry-1);y<=(int)(hy+ry+1);y++) for(int x=(int)(hx-rx-1);x<=(int)(hx+rx+1);x++){
        double dx=(x+0.5-hx)/rx, dy=(y+0.5-hy)/ry; if(dx*dx+dy*dy<=1 && At(x,y)!=0) Px(x,y,5); }
      int px2=(int)(hx+rx*2.3), py2=(int)(hy+ry*1.9); if(At(px2,py2)!=0) Px(px2,py2,5);
      double bx=Cl(0.34)+Ws*0.2, by=BY-Hs*(0.34+0.03*Math.Sin(t*0.05)); if(At((int)bx,(int)by)!=0) Disc(bx,by,1.5,1);
      bx=Cl(0.24)-Ws*0.06; by=BY-Hs*(0.24+0.02*Math.Cos(t*0.07)); if(Hs>12&&At((int)bx,(int)by)!=0) Disc(bx,by,1.0,1); } }

  void ArmTo(double sv,double tx,double ty){
    double sxp=Cl(sv)+Hw(sv)-1, syp=BY-Hs*sv; Cap(sxp,syp,tx,ty,2.3,1.8,2); Disc(tx,ty,2.4,2); Px((int)tx-1,(int)ty-1,1); }
  void ArmAng(int side,double ext,double ang){
    double squeeze=impactBare ? Math.Max(.22,Math.Min(1,Math.Min(sx,sy))) : 1;
    double v=0.38, sxp=Cl(v)+side*(Hw(v)-1), syp=BY-Hs*v, len=9*ext*squeeze, hx=sxp+side*Math.Cos(ang)*len, hy=syp-Math.Sin(ang)*len;
    Cap(sxp,syp,hx,hy,2.4*squeeze,1.9*squeeze,2); Disc(hx,hy,2.5*squeeze,2); Px((int)hx-1,(int)hy-1,1); hX=hx; hY=hy;
    if(form==1&&side==1&&!impactBare){ double dxw=Math.Cos(ang), dyw=-Math.Sin(ang); fxX=hx+dxw*9; fxY=hy+dyw*9; Cap(hx,hy,fxX,fxY,0.8,0.8,12); Disc(fxX,fxY,1.3,18); } }

  void Eye(int type,int x,int y,int eh){
    switch(type){
      case 0:
        if(lid==2) { Rect(x,y+eh/2,3,1,6); break; }
        int top=lid==1 ? 1 : 0;
        Rect(x,y+top,3,eh-top,6);
        Px(x+(eyeDx>0.45?1:0),y+top+(eyeDy>0.55?1:0),5); break;
      case 1: Px(x+1,y,6); Px(x,y+1,6); Px(x+2,y+1,6); break;
      case 2: Rect(x,y+eh/2,3,1,6); break;
      case 3: Rect(x,y-1,3,eh+2,6); Px(x,y-1,5); Px(x+1,y,5); break;
      case 4: Px(x,y,6); Px(x+2,y,6); Px(x+1,y+1,6); Px(x,y+2,6); Px(x+2,y+2,6); break;
      case 5: Px(x,y,7); Px(x+2,y,7); Rect(x,y+1,3,1,7); Px(x+1,y+2,7); break;
      case 6: Px(x+1,y-1,18); Rect(x,y,3,1,18); Px(x+1,y+1,18); break;
      case 7: Rect(x,y+1,3,eh,6); Px(x+1,y+1,5); Px(x+1,y+eh+1,11); Px(x+1,y+eh+2,11); break;
      case 8: Px(x,y,6); Px(x+2,y,6); Px(x+1,y+1,6); Rect(x,y+2,3,1,6); break; } }
  void Mouth(int type,int x,int y){
    switch(type){
      case 0: Px(x-1,y,6); Px(x,y+1,6); Px(x+1,y,6); break;
      case 1: Rect(x-1,y,2,2,6); break;
      case 2: Rect(x-1,y,3,1,6); break;
      case 3: Rect(x-2,y,5,1,6); Rect(x-1,y+1,3,1,7); break;
      case 4: Px(x-2,y,6); Px(x-1,y+1,6); Px(x,y,6); Px(x+1,y+1,6); Px(x+2,y,6); break;
      case 5: Rect(x-2,y,5,3,6); Rect(x-1,y+2,3,1,7); break;
      case 6: Rect(x-2,y,5,1,6); Rect(x-1,y+1,3,2,7); break;
      case 7: Px(x-2,y+1,6); Rect(x-1,y,3,1,6); Px(x+2,y+1,6); break;
      case 8: Rect(x-3,y,7,1,6); Rect(x-2,y+1,5,2,6); Rect(x-1,y+2,3,1,7); break;
      case 9: Rect(x-2,y,5,2,6); Rect(x-1,y,3,1,5); break;
      case 10: Rect(x-1,y,3,3,6); Px(x,y+1,7); break;
      case 11: Rect(x-1,y-1,3,5,6); Rect(x-2,y,5,3,6); Rect(x-1,y+2,3,1,7); break; } }
  void Face(){
    int ey=(int)Math.Round(BY-Hs*0.56+eyeDy+faceLagY), exs=(int)Math.Max(3,Math.Min(14,Math.Round(Ws*0.2)+eyeSpread)), ecx=(int)Math.Round(Cl(0.5)+eyeDx+faceLagX);
    if(impactBare && Ws<14) {
      ecx=(int)Math.Round(Cl(.5)+Math.Max(-.5,Math.Min(.5,(eyeDx+faceLagX)*.3)));
      int spacing=Ws<10 ? 1 : 2;
      for(int side=-1;side<=1;side+=2) {
        int x=ecx+side*spacing;
        Rect(x,ey,1,3,6); Px(x,ey+1,5);
      }
      int myThin=(int)Math.Max(ey+5,BY-Hs*.3);
      Rect(ecx-1,myThin,3,3,6); Px(ecx,myThin+2,7);
      mX=ecx; mY=myThin;
      return;
    }
    if(Hs<8) {
      // In a thin puddle, keep the eyes and mouth inside the remaining gel.
      int row=(int)Math.Min(BY-2,Math.Max(BY-Hs*.56,BY-Hs+1));
      for(int side=-1;side<=1;side+=2) {
        int x=ecx+side*exs;
        if(eye==8||eye==2) { Rect(x-1,row,3,1,6); Px(x-side,row-1,6); }
        else { Rect(x-1,row,3,1,6); if(Hs>=4) Px(x,row+1,6); }
      }
      int mouthRow=(int)BY-2;
      if(mouth>=0) {
        if(mouth==11||mouth==10||mouth==9) { Rect(ecx-2,mouthRow,5,1,6); Px(ecx,mouthRow-1,7); }
        else Rect(ecx-1,mouthRow,3,1,6);
      }
      mX=ecx; mY=mouthRow;
      return;
    }
    int eh=(int)Math.Max(2,Math.Min(5,Math.Round(3.6*Math.Min(1.15,sy)))); if(Hs<8) eh=2;
    int my=(int)Math.Max(ey+eh+1,Math.Round(BY-Hs*0.33));
    Eye(eye,ecx-exs-1,ey,eh); Eye(wink>0?1:eye,ecx+exs-1,ey,eh);
    if(Hs>=15 && brow!=0 && glasses==0) {
      int yb=ey-(eye==3?4:3), slope=brow<0 ? 1 : -1;
      Px(ecx-exs-1,yb,6); Px(ecx-exs,yb+slope,6);
      Px(ecx+exs+1,yb,6); Px(ecx+exs,yb+slope,6);
    }
    if(eye==7){ Px(ecx-exs-2,ey,6); Px(ecx-exs,ey-1,6); Px(ecx-exs+1,ey-2,6);
      Px(ecx+exs-1,ey-2,6); Px(ecx+exs,ey-1,6); Px(ecx+exs+2,ey,6); }
    mX=ecx; mY=my; if(mouth>=0) Mouth(mouth,ecx,my);
    if(blush>0){ Rect(ecx-exs-3,my-1,3,2,8); Rect(ecx+exs+1,my-1,3,2,8); } }

  void Laptop(){
    Rect(35,(int)BY-3,22,1,9); Rect(35,(int)BY-2,22,2,10);
    Cap(55,BY-3,57.5,BY-25,1.0,1.0,9); Cap(53.8,BY-3.5,56.2,BY-23.5,0.7,0.7,11); }
  void Notebook(){
    Rect(34,(int)BY-7,23,7,Ink);
    Rect(35,(int)BY-8,10,5,Linen); Rect(46,(int)BY-8,10,5,Ivory);
    Rect(45,(int)BY-7,1,6,Tan);
    Rect(37,(int)BY-6,6,1,Tan); Rect(48,(int)BY-6,6,1,WoolShadow);
    if(hb>0) Cap(49,BY-6,54,BY-10,.65,.65,Bronze);
  }
  void Bubble(){
    double r=1+bub*6.5, bx=Cl(0.4)+Ws*0.3+r*0.5, by=BY-Hs*0.3-r*0.4;
    Disc(bx,by,r,2); Disc(bx,by,r-1,1); Px((int)(bx-r*0.4),(int)(by-r*0.4),5); }

  void Ball(){                                   // bola de chiclete: elipse que cresce a partir do corpo
    double rx=Ws/2+ball*(21-Ws/2), ry=Hs/2+ball*(21-Hs/2); Ws=rx*2; Hs=ry*2;
    double cy=BY-ry; int th=0;
    for(int y=0;y<H;y++) for(int x=0;x<W;x++){
      double px=x+0.5, py=y+0.5, v=(BY-py)/Hs; if(v<0||v>1) continue;
      double m=1+wob*0.05*Math.Sin(((px-cx)/rx)*3.0-wobPh);
      double nx=(px-Cl(v))/(rx*m), ny=(py-cy)/(ry*m); if(nx*nx+ny*ny>1) continue;
      double lt=nx*0.55+ny*0.83; int tone = lt<-0.4?0 : lt>0.5?2 : 1;
      b[y*W+x]=(((x*5+y*3)&7)<th?15:1)+tone; }
    double hx=cx-rx*0.42, hy=cy-ry*0.5, hrx=Math.Max(1.5,rx*0.17), hry=Math.Max(1.5,ry*0.11);
    for(int y=(int)(hy-hry-1);y<=(int)(hy+hry+1);y++) for(int x=(int)(hx-hrx-1);x<=(int)(hx+hrx+1);x++){
      double dx=(x+0.5-hx)/hrx, dy=(y+0.5-hy)/hry; if(dx*dx+dy*dy<=1 && x>=0&&x<W&&y>=0&&y<H && b[y*W+x]!=0) b[y*W+x]=5; }
    int gx=(int)(hx+hrx*2.2), gy=(int)(hy+hry*2.4); if(gx>=0&&gx<W&&gy>=0&&gy<H&&b[gy*W+gx]!=0) b[gy*W+gx]=5; }

  void Tri(double x0,double y0,double x1,double y1,double x2,double y2,int c){
    int mnx=(int)Math.Floor(Math.Min(x0,Math.Min(x1,x2))), mxx=(int)Math.Ceiling(Math.Max(x0,Math.Max(x1,x2)));
    int mny=(int)Math.Floor(Math.Min(y0,Math.Min(y1,y2))), mxy=(int)Math.Ceiling(Math.Max(y0,Math.Max(y1,y2)));
    double d=(y1-y2)*(x0-x2)+(x2-x1)*(y0-y2); if(Math.Abs(d)<1e-6) return;
    for(int y=mny;y<=mxy;y++) for(int x=mnx;x<=mxx;x++){
      double px=x+0.5, py=y+0.5, a=((y1-y2)*(px-x2)+(x2-x1)*(py-y2))/d, bb=((y2-y0)*(px-x2)+(x0-x2)*(py-y2))/d, g=1-a-bb;
      if(a>=0&&bb>=0&&g>=0) Px(x,y,c); } }
  void Blade(double ax,double ay,double tx,double ty,double r){
    double mx=(ax+tx)/2, my=(ay+ty)/2;
    Cap(ax,ay,mx,my,1.0,r+1,21); Cap(mx,my,tx,ty,r+1,1.0,21); Cap(ax,ay,mx,my,0.5,r,22); Cap(mx,my,tx,ty,r,0.5,22); }
  void Spark(double x,double y,int c){
    int ix=(int)Math.Round(x), iy=(int)Math.Round(y);
    Px(ix,iy-1,c); Rect(ix-1,iy,3,1,c); Px(ix,iy+1,c);
  }
  void CozyBand(double x,double y,double width){
    int left=(int)Math.Round(x-width), top=(int)Math.Round(y);
    Rect(left-1,top-1,(int)(width*2)+3,5,WoolShadow);
    Rect(left,top,(int)(width*2)+1,3,Wool);
    Rect(left,top,(int)(width*2)+1,1,Ivory);
    for(int i=left+1;i<x+width;i+=3) Px(i,top+2,WoolShadow);
  }
  void Gem(double x,double y,int dark,int bright,int glint){
    int ix=(int)Math.Round(x), iy=(int)Math.Round(y);
    Tri(ix-3,iy,ix,iy-4,ix+3,iy,dark); Tri(ix-3,iy,ix,iy+4,ix+3,iy,dark);
    Tri(ix-2,iy,ix,iy-3,ix+2,iy,bright); Tri(ix-2,iy,ix,iy+3,ix+2,iy,bright);
    Px(ix-1,iy-1,glint); Px(ix,iy-2,glint);
  }
  void Wings(int kind){
    double open=0.55+0.45*Math.Sin(wf);
    for(int s=-1;s<=1;s+=2){
      double ax=Cl(0.6)+s*(Hw(0.6)-3), ay=BY-Hs*0.6;
      if(kind==1){
        double a1=0.5+0.55*open, L1=12+2*open, a2=-0.1-0.25*open, L2=8;
        double t1x=ax+s*Math.Cos(a1)*L1, t1y=ay-Math.Sin(a1)*L1, t2x=ax+s*Math.Cos(a2)*L2, t2y=ay-Math.Sin(a2)*L2;
        Cap(ax,ay,t1x,t1y,2,5,Violet); Cap(ax,ay,t1x,t1y,1,4,Pearl);
        Cap(ax,ay+1,t2x,t2y,2,4,Violet); Cap(ax,ay+1,t2x,t2y,1,3,Ice);
        Cap(ax,ay,t1x,t1y,0.5,0.7,Lilac); Cap(ax,ay+1,t2x,t2y,0.5,0.6,Mint);
        Spark(t1x,t1y,Shine); Px((int)t2x,(int)t2y,Ivory);
        if(s==1){ fxX=t1x; fxY=t1y; } }
      else {
        double a=0.45+0.6*open, L=15, tx=ax+s*Math.Cos(a)*L, ty=ay-Math.Sin(a)*L, bx2=ax+s*L*0.65, by2=ay+5+2*open;
        double notchX=ax+s*L*.35, notchY=ay+2;
        Tri(ax,ay-1,tx,ty,bx2,by2,Flame); Tri(ax,ay,tx,ty,notchX,notchY,Peach);
        Cap(ax,ay,tx,ty,1,1,Ember); Cap(tx,ty,bx2,by2,1,1,Ember);
        Cap(ax,ay,notchX,notchY,.7,.7,Ember); Cap(notchX,notchY,bx2,by2,.7,.7,Ember);
        Px((int)tx,(int)ty,Shine); } } }
  void Hat(){
    double tx=Cl(0.95), ty=BY-Hs*0.92, bw=Math.Max(7.0,Ws*0.34), peak=Math.Max(2,ty-15);
    Tri(tx-bw-1,ty+2,tx+bw+1,ty+2,tx+4,peak,Ink);
    Tri(tx-bw+1,ty,tx+bw-1,ty,tx+4,peak+2,Violet);
    Tri(tx+1,ty,tx+bw-1,ty,tx+4,peak+3,Ink);
    Cap(tx-bw+3,ty-4,tx+3,peak+4,.7,.6,Lilac);
    Cap(tx-bw-3,ty+1,tx+bw+3,ty+2,2,2,Ink);
    Cap(tx-bw-2,ty,tx+bw+2,ty+1,1,1,Lilac);
    Rect((int)(tx-bw*.7),(int)ty-3,(int)(bw*1.4),2,Gold);
    Gem(tx+1,ty-2,Bronze,Gold,Shine);
    Spark(tx+1,Math.Max(5,ty-10),Shine); Px((int)tx-3,(int)ty-6,Ivory);
    }
  void Dragon(){
    double tx=Cl(0.95), ty=BY-Hs*0.95, ho=Math.Min(4.0,Ws*0.16);
    for(int side=-1;side<=1;side+=2) {
      double hx=tx+side*ho;
      Tri(hx-3,ty+3,hx+3,ty+3,hx+side*4,ty-7,Ember);
      Tri(hx-2,ty+2,hx+2,ty+2,hx+side*3,ty-5,Shine);
      Px((int)hx,(int)ty,Gold);
    }
    for(int i=0;i<3;i++){ double v=0.72-i*0.22, sx0=Cl(v)-Hw(v)+1, sy0=BY-Hs*v;
      Tri(sx0,sy0-3,sx0,sy0+3,sx0-5,sy0-1,Ember); Tri(sx0,sy0-2,sx0,sy0+2,sx0-3,sy0-1,Flame); }
    double bx0=Cl(0.12)-Hw(0.12)+1;
    Cap(bx0,BY-3,bx0-8,BY-6,2.6,1.7,Ember); Cap(bx0,BY-3,bx0-8,BY-6,1.8,.9,Flame);
    Tri(bx0-6,BY-10,bx0-6,BY-3,bx0-13,BY-7,Ember); Tri(bx0-7,BY-9,bx0-7,BY-5,bx0-11,BY-7,Peach);
    }
  void Horn(){
    double tx=Cl(0.95)+1, ty=BY-Hs*0.95;
    Tri(tx-4,ty+3,tx+4,ty+3,tx+1,ty-12,Bronze);
    Tri(tx-3,ty+2,tx+3,ty+2,tx+1,ty-10,Gold);
    for(int j=0;j<10;j++){ double w=2.2*(1-j/10.0)+0.4; int y=(int)(ty+1-j); for(int x=(int)Math.Floor(tx-w);x<=(int)Math.Ceiling(tx+w);x++) Px(x,y,(j%3==1)?Shine:Gold); }
    Spark(tx+1,ty-11,Ivory);
    fxX=tx; fxY=ty-10; }
  void Mane(){
    double hx=Cl(0.8)-Hw(0.8)*0.75, hy=BY-Hs*0.8; int[] mc={Rose,Sky,Gold,Lilac,Mint};
    for(int i=0;i<5;i++){ double x=hx-i*.8+(i%2)*.6,y=hy+i*3.2;
      Disc(x,y,3.2-i*.2,Violet); Disc(x-.3,y-.4,2.5-i*.2,mc[i]); Px((int)x-1,(int)y-1,Ivory); }
    }
  void Cap(){
    double tx=Cl(0.95), ty=BY-Hs*0.92, bw=Math.Max(6.0,Ws*0.3);
    switch(cap){
      case 1:
      case 2: {
        int dark=cap==1?Navy:Wine, mid=cap==1?Sky:Ruby, light=cap==1?Frost:Coral;
        Tri(tx-bw-1,ty+2,tx+bw+1,ty+2,tx+8,ty-11,dark);
        Tri(tx-bw+1,ty,tx+bw-1,ty,tx+8,ty-9,mid);
        Tri(tx+2,ty,tx+bw-1,ty,tx+8,ty-9,dark);
        Cap(tx-bw+3,ty-3,tx+6,ty-8,.7,.8,light);
        CozyBand(tx,ty,bw+1);
        Disc(tx+9,ty-10,3.3,WoolShadow); Disc(tx+8.5,ty-10.5,2.7,Ivory);
        if(cap==1){ Spark(tx+1,ty-5,Shine); Px((int)tx-2,(int)ty-3,Shine); }
        break;
      }
      case 3:
        Disc(tx-3,ty-4,5,Ember); Disc(tx+3,ty-4,5,Ember); Disc(tx,ty-5,5.8,Ember);
        Disc(tx-3,ty-4,4,Flame); Disc(tx+3,ty-4,4,Flame); Disc(tx,ty-5,4.7,Peach);
        Cap(tx,ty-10,tx+2,ty-13,1.2,1,LeafDark); Tri(tx+1,ty-11,tx+6,ty-12,tx+4,ty-8,Leaf);
        Tri(tx-5,ty-5,tx-2,ty-5,tx-3.5,ty-8,Wood); Tri(tx+2,ty-5,tx+5,ty-5,tx+3.5,ty-8,Wood);
        Rect((int)tx-3,(int)ty-2,6,2,Wood); Px((int)tx,(int)ty-2,Shine); break;
      case 4:
        Tri(tx-bw-1,ty+2,tx+bw+1,ty+2,tx,ty-15,Ink);
        for(int j=0;j<14;j++){ double w=bw*.85*(1-j/14.0); int y=(int)(ty+1-j);
          for(int x=(int)Math.Ceiling(tx-w);x<=(int)Math.Floor(tx+w);x++) Px(x,y,(j/4)%2==0?Rose:Lilac); }
        Cap(tx-bw+1,ty,tx+bw-1,ty,1,1,Gold); Spark(tx-1,ty-4,Shine); Spark(tx+1,ty-9,Ivory);
        Disc(tx,ty-14,2.8,Bronze); Disc(tx,ty-14,2,Gold); break;
      case 5:
        Cap(tx-bw-5,ty+1,tx+bw+5,ty+1,2,2,Wood); Cap(tx-bw-4,ty,tx+bw+4,ty,1.3,1.3,Straw);
        Rect((int)(tx-bw*.7)-1,(int)ty-7,(int)(bw*1.4)+3,8,Wood);
        Rect((int)(tx-bw*.7),(int)ty-6,(int)(bw*1.4)+1,7,Straw);
        Rect((int)(tx-bw*.7),(int)ty-6,(int)(bw*1.4)+1,1,Linen);
        Rect((int)(tx-bw*.7),(int)ty-2,(int)(bw*1.4)+1,2,Ocean);
        for(int x=(int)(tx-bw+1);x<tx+bw;x+=3) Px(x,(int)ty,Tan);
        Disc(tx+bw-1,ty-1,2,Gold); Px((int)(tx+bw-1),(int)ty-1,Ivory); break;
      case 6:
        Disc(tx,ty-3,bw+1,Navy); Disc(tx,ty-3,bw,Frost);
        Tri(tx,ty-bw-2,tx+bw-1,ty+2,tx,ty+2,Sky);
        CozyBand(tx,ty,bw);
        Disc(tx,ty-bw-4,3,WoolShadow); Disc(tx-.5,ty-bw-4.5,2.4,Ivory);
        for(int i=-2;i<=2;i++) Px((int)tx+i*2,(int)ty-4+(i%2),Ivory);
        break;
      case 7:
        for(int i=-2;i<=2;i++) {
          double x=tx+i*3.6,y=ty-Math.Abs(i)*-.8;
          Tri(x-3,y+1,x+1,y+1,x-2,y-4,LeafDark); Tri(x-2,y,x+1,y,x-1,y-3,Leaf);
        }
        for(int i=-2;i<=2;i++){
          double x=tx+i*3.8,y=ty-2+Math.Abs(i)*.6; int flower=i%2==0?Rose:Lilac;
          Disc(x,y,3.1,Berry); Disc(x-1,y,1.8,flower); Disc(x+1,y,1.8,flower); Disc(x,y-1.5,1.7,Pearl);
          Disc(x,y,.9,Gold);
        }
        break;
      case 8:
        Cap(tx-6,ty+1,tx+6,ty-4,1.2,1.2,Wood);
        Tri(tx-5,ty-1,tx+7,ty-5,tx-4,ty-11,Ember);
        Tri(tx-4,ty-2,tx+5,ty-5,tx-3,ty-9,Flame);
        Tri(tx-4,ty-2,tx+1,ty-7,tx+5,ty-5,Peach);
        Cap(tx-4,ty-2,tx-3,ty-10,.7,.7,Gold); break;
    } }
  void Mushroom(){
    double x=Cl(1), y=BY-Hs+1, w=Math.Max(10,Ws*.47);
    Cap(x-w,y,x+w,y,2,2,Ember);
    for(int j=0;j<=11;j++){
      double width=w*Math.Sqrt(Math.Max(0,1-j*j/144.0));
      int row=(int)Math.Round(y-j);
      for(int px=(int)Math.Ceiling(x-width);px<=(int)Math.Floor(x+width);px++){
        double rx=(px-x)/Math.Max(1,width);
        Px(px,row,Math.Abs(rx)>.9||j==11?Ember:rx>.34?Ruby:j>6?Coral:Flame);
      }
    }
    Cap(x-w+1,y+1,x+w-1,y+1,1,1,Wood);
    Cap(x-w+2,y,x+w-2,y,1,1,Linen);
    Disc(x-5,y-5,2.6,Ivory); Disc(x+3,y-8,2.1,Ivory); Disc(x+7,y-3,1.5,Wool);
    Px((int)x-5,(int)y-5,Pearl); Px((int)x+3,(int)y-8,Pearl);
  }
  void Accessory(){
    if(accessory==1){
      double x=Cl(.65)-Ws*.35,y=BY-Hs*.68;
      Tri(x,y,x-7,y-4,x-7,y+4,Berry); Tri(x,y,x+6,y-4,x+6,y+4,Berry);
      Tri(x,y,x-6,y-3,x-6,y+3,Rose); Tri(x,y,x+5,y-3,x+5,y+3,Pearl);
      Tri(x-1,y+1,x-4,y+7,x-1,y+5,Berry); Tri(x+1,y+1,x+4,y+7,x+1,y+5,Rose);
      Disc(x,y,2.1,Bronze); Disc(x,y,1.4,Gold); Px((int)x-1,(int)y-1,Shine);
    } else if(accessory==2){
      double x=Cl(1),y=BY-Hs-2;
      if(form==1||form==6||cap>0){ y=Math.Max(8,y-8); }
      Rect((int)x-8,(int)y-4,17,6,Bronze); Rect((int)x-7,(int)y-3,15,4,Gold);
      for(int i=-1;i<=1;i++){
        double px=x+i*6, tip=y-(i==0?10:8);
        Tri(px-3,y-3,px+3,y-3,px,tip,Bronze);
        Tri(px-2,y-3,px+2,y-3,px,tip+2,Gold); Disc(px,tip,1.4,Shine);
      }
      Rect((int)x-6,(int)y,13,1,Shine); Gem(x,y-3,Berry,Rose,Ivory);
    }
  }
  void Glasses(){
    int ey=(int)Math.Round(BY-Hs*0.56), exs=(int)Math.Max(3,Math.Min(9,Math.Round(Ws*0.2))), ecx=(int)Math.Round(Cl(0.5)+eyeDx);
    for(int s=-1;s<=1;s+=2){ int x=ecx+s*exs-1; Rect(x-2,ey-2,7,1,12); Rect(x-2,ey+4,7,1,12); Rect(x-2,ey-1,1,5,12); Rect(x+4,ey-1,1,5,12); }
    Rect(ecx-exs+4,ey+1,Math.Max(1,2*exs-7),1,12); }
  void Snack(){
    int bx=(int)(cx+Ws/2)+1, by=(int)BY;
    for(int j=0;j<9;j++){ int w=6+j/4, x0=bx+(8-w)/2; for(int i=0;i<w;i++) Px(x0+i,by-9+j,((i/2)%2==0)?24:14); }
    Disc(bx+2,by-10,2.2,14); Disc(bx+5,by-11,2.2,18); Disc(bx+4,by-12,1.8,14); Disc(bx+6,by-9.5,1.6,5); }
  void Bottle(){ int bx=(int)hX, by=(int)hY; Rect(bx-1,by-6,4,6,13); Rect(bx-1,by-4,4,4,bottle); Rect(bx,by-8,2,2,18); Px(bx-1,by-6,5); }

  void EyeBig(int type,int x,int y){
    switch(type){
      case 0: Rect(x,y,4,6,6); Rect(x,y,2,2,5); break;
      case 1: Px(x,y+3,6); Px(x+1,y+2,6); Px(x+2,y+1,6); Px(x+3,y+2,6); Px(x+4,y+3,6); Px(x+2,y+2,6); break;
      case 2: Rect(x,y+3,5,1,6); Px(x,y+2,6); Px(x+4,y+2,6); break;
      case 3: Rect(x,y-1,4,8,6); Rect(x,y-1,2,2,5); break;
      case 4: Px(x,y,6); Px(x+4,y,6); Px(x+1,y+1,6); Px(x+3,y+1,6); Px(x+2,y+2,6); Px(x+1,y+3,6); Px(x+3,y+3,6); Px(x,y+4,6); Px(x+4,y+4,6); break;
      default: Eye(type,x+1,y+2,3); break; } }
  void MouthBig(int type,int x,int y){
    switch(type){
      case 0: Px(x-4,y,6); Px(x+4,y,6); Px(x-3,y+1,6); Px(x+3,y+1,6); Rect(x-2,y+2,5,1,6); break;
      case 1: Rect(x-1,y,3,3,6); Px(x,y+1,7); break;
      case 3: case 8: Rect(x-4,y,9,1,6); Rect(x-3,y+1,7,2,6); Rect(x-2,y+3,5,1,6); Rect(x-1,y+2,3,1,7); break;
      case 10: Rect(x-2,y,5,5,6); Rect(x-1,y+3,3,1,7); break;
      default: Mouth(type,x,y); break; } }
  void FaceBig(){
    double cy=BY-Hs/2; int ecx=(int)Math.Round(Cl(0.5)+eyeDx), ex=(int)Math.Round(Ws*0.2), ey=(int)Math.Round(cy-Hs*0.1), my=(int)Math.Round(cy+Hs*0.16);
    EyeBig(eye,ecx-ex-2,ey); EyeBig(wink>0?1:eye,ecx+ex-2,ey);
    mX=ecx; mY=my; if(mouth>=0) MouthBig(mouth,ecx,my);
    if(blush>0){ Rect(ecx-ex-6,my-2,4,3,8); Rect(ecx+ex+3,my-2,4,3,8); } }

  public int SplashColor { get { return pl[2]; } }
  public int SplashHighlight { get { return pl[1]; } }
  public int SplashShadow { get { return pl[3]; } }
  public int SplashOutline { get { return pl[4]; } }

  static bool OutlineSource(int n) {
    return (n>=1&&n<=3)||(n>=9&&n<=12)||(n>=15&&n<=17)||(n>=19&&n<=24&&n!=22)||n==7||n==18;
  }

  public byte[] Render(){
    var pixels = new byte[W*H*4];
    RenderInto(pixels);
    return pixels;
  }

  public void RenderInto(byte[] o){
    Array.Copy(pal,pl,pal.Length); int[] hh=hues[hue]; pl[1]=hh[0]; pl[2]=hh[1]; pl[3]=hh[2]; pl[4]=hh[3];
    if(hue==0){
      if(form==1){ pl[1]=0xC6B6FA; pl[2]=0x9880D8; pl[3]=0x7355B4; pl[4]=0x503781; }
      else if(form==2){ pl[1]=0xC7F4E1; pl[2]=0x8BD6C5; pl[3]=0x56AFAC; pl[4]=0x377E83; }
      else if(form==3){ pl[1]=0xFFC18E; pl[2]=0xE98A5B; pl[3]=0xC85D49; pl[4]=0x8A423A; }
      else if(form==4){ pl[1]=0xF6D9F3; pl[2]=0xD8ABE7; pl[3]=0xB382C8; pl[4]=0x77558F; }
      else if(form==6){ pl[1]=0xFFEDD3; pl[2]=0xDFC0A0; pl[3]=0xBD916C; pl[4]=0x806049; }
    }
    if(form==5){ pl[1]=0xF0FBFF; pl[2]=0xC5DEFA; pl[3]=0x93B0DB; pl[4]=0x6983B5; }
    Array.Clear(b,0,b.Length); Ws=W0*sx; Hs=H0*sy; Ws=Math.Min(Ws,56);
    if(!impactBare){ if(form==2) Wings(1); else if(form==3) Wings(2); }
    if(ball>0.001) Ball(); else {
      Body();
      if(form==5 && Hs>10){
        for(int i=-1;i<=1;i++){ double x=Cl(.12)+i*Ws*.25; double wave=Math.Sin(t*.08+i*1.8);
          Disc(x,BY-1.9+wave*.6,Math.Max(2,Ws*.10),2); }
      }
    }
    if(typing==2&&!impactBare){ Notebook(); ArmTo(0.4,38,BY-5); ArmTo(0.3,51,BY-5-hb*2); }
    else if(typing==1&&!impactBare){ Laptop(); ArmTo(0.45,37,BY-5.5-hb*2.5); ArmTo(0.25,42,BY-5.5-(1-hb)*2.5); }
    else { if(armR>0.03) ArmAng(1,armR,armRA); else if(form==1&&!impactBare) ArmAng(1,0.55,0.2); if(armL>0.03) ArmAng(-1,armL,armLA); }
    if(ball>0.25) FaceBig(); else Face(); if(bub>0.05) Bubble();
    if(ball<0.001&&!impactBare){
      if(form==1) Hat(); else if(form==3) Dragon(); else if(form==4){ Horn(); Mane(); }
      else if(form==6) Mushroom();
      else if(cap>0 && form!=5) Cap();
      if(form==2){ Gem(Cl(.97),BY-Hs+1,Violet,Lilac,Ivory); Spark(Cl(.97)+4,BY-Hs-2,Shine); }
      if(form==5){ Spark(Cl(.72)+Ws*.27,BY-Hs*.82,Ivory); Px((int)(Cl(.7)-Ws*.24),(int)(BY-Hs*.64),Frost); }
      Accessory();
      if(glasses>0) Glasses(); if(snack>0) Snack(); if(bottle>0) Bottle();
    }
    Array.Clear(o,0,o.Length);
    for(int y=0;y<H;y++) for(int x=0;x<W;x++){
      int c=b[y*W+x];
      if(c==0 && (OutlineSource(At(x-1,y)) || OutlineSource(At(x+1,y)) || OutlineSource(At(x,y-1)) || OutlineSource(At(x,y+1)))) c=4;
      if(c==0) continue; int v=pl[c], i=(y*W+x)*4; int a0=c<alpha.Length?alpha[c]:255; int opacity=form==5 ? a0*72/100 : a0; o[i]=(byte)(v&255); o[i+1]=(byte)((v>>8)&255); o[i+2]=(byte)((v>>16)&255); o[i+3]=(byte)opacity;
      // pre-multiplica o alfa (Pbgra32)
      int a=opacity; o[i]=(byte)(o[i]*a/255); o[i+1]=(byte)(o[i+1]*a/255); o[i+2]=(byte)(o[i+2]*a/255); }
  }
}
'@

$slimeDpiContext=[IntPtr]::Zero
try {
    $slimeDpiContext=[W]::SetThreadDpiAwarenessContext([IntPtr](-4))
    if ($slimeDpiContext -eq [IntPtr]::Zero) { $slimeDpiContext=[W]::SetThreadDpiAwarenessContext([IntPtr](-3)) }
} catch [System.Management.Automation.MethodInvocationException] {
    if ($_.Exception.InnerException -isnot [EntryPointNotFoundException]) { throw }
}
[AppContext]::SetSwitch('Switch.System.Windows.DoNotScaleForDpiChanges',$false)
try {
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms

$S = 2; $FW = [Blob]::W; $FH = [Blob]::H; $BYr = [Blob]::BY
$wb = [Windows.Media.Imaging.WriteableBitmap]::new($FW,$FH,96,96,[Windows.Media.PixelFormats]::Pbgra32,$null)
$rc = [Windows.Int32Rect]::new(0,0,$FW,$FH)
$blob = New-Object Blob
$spritePixels=[byte[]]::new($FW*$FH*4)
function Draw { $blob.RenderInto($spritePixels); $wb.WritePixels($rc,$spritePixels,$FW*4,0) }

if ($env:MASCOTE_PREVIEW) {
  $list = @(@{},@{sy=.7;eye=1;mouth=3},@{sy=1.3;sx=.88;eye=3;mouth=1;tip=.4},@{sy=.2;sx=2.2;eye=4;mouth=2;edge=1;wob=1},@{sy=.52;sx=1.39;eye=2;mouth=-1;bub=.9;blush=1},
            @{typing=1;cx=22;eyeDx=1;mouth=1;hb=1},@{sy=1.45;sx=.83;tip=.85;eye=3;mouth=1;wob=.6},@{sy=.84;sx=1.1;eye=1;mouth=3;blush=1;lean=.4},@{armR=1;armRA=.9;mouth=3;eye=0},
            @{sy=1.5;sx=.8;mouth=5;eye=2},@{sy=1.2;eye=0;mouth=1;bub=.7},@{sy=.6;sx=1.3;eye=2;mouth=0;blush=1},
            @{ball=.45;eye=3;mouth=10},@{ball=1;eye=1;mouth=3;blush=1},@{eye=5;mouth=6;blush=1;wink=1},@{eye=6;mouth=8;blush=1;bub=.5},@{eye=0;mouth=7;sy=.9},
            @{ball=.5;eye=2;mouth=1;blush=1},@{ball=1;eye=0;mouth=0;blush=1},@{ball=1;eye=3;mouth=1;blush=1},@{ball=1;eye=1;mouth=8;blush=1},
            @{form=1;eye=0;mouth=3;blush=1},@{form=2;eye=1;mouth=3;blush=1;wf=1.3},@{form=3;eye=0;mouth=0;wf=1.3},@{form=4;eye=1;mouth=3;blush=1},@{hue=1;eye=0;mouth=0},@{hue=3;eye=1;mouth=3;armR=1;armRA=1.2;bottle=7},@{form=1;armR=1;armRA=1.3;eye=1;mouth=3},@{hue=4;eye=1;mouth=3},
            @{glasses=1;eye=0;mouth=0},@{snack=1;eye=0;mouth=0},@{cap=1;eye=2;mouth=-1;sy=.8},
            @{cap=2;eye=1;mouth=3},@{cap=3;eye=0;mouth=3},@{cap=4;eye=1;mouth=3},@{cap=5;eye=0;mouth=0},@{cap=6;eye=0;mouth=3},@{cap=7;eye=1;mouth=3},@{cap=8;eye=0;mouth=0})
  $list += @(@{form=5;eye=1;mouth=3},@{form=6;eye=1;mouth=3},@{accessory=1;eye=1;mouth=3},@{accessory=2;eye=1;mouth=3})
  $rows = [math]::Ceiling($list.Count/4)
  $z = 5; $dv = [Windows.Media.DrawingVisual]::new(); [Windows.Media.RenderOptions]::SetBitmapScalingMode($dv,'NearestNeighbor')
  $dc = $dv.RenderOpen(); $dc.DrawRectangle([Windows.Media.Brushes]::SlateGray,$null,[Windows.Rect]::new(0,0,4*$FW*$z,$rows*$FH*$z))
  for ($i=0; $i -lt $list.Count; $i++) { $blob = New-Object Blob; foreach ($k in $list[$i].Keys) { $blob.$k = $list[$i][$k] }
    Draw; $c = $wb.Clone(); $dc.DrawImage($c, [Windows.Rect]::new(($i%4)*$FW*$z, [math]::Floor($i/4)*$FH*$z, $FW*$z, $FH*$z)) }
  $dc.Close(); $rt = [Windows.Media.Imaging.RenderTargetBitmap]::new(4*$FW*$z,$rows*$FH*$z,96,96,[Windows.Media.PixelFormats]::Pbgra32); $rt.Render($dv)
  $enc = [Windows.Media.Imaging.PngBitmapEncoder]::new(); $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($rt))
  $fs = [IO.File]::Create($env:MASCOTE_PREVIEW); $enc.Save($fs); $fs.Close(); return }

$bc = @{}
function Brush($hex) { if ($hex -is [Windows.Media.Brush]) { return $hex }; if (-not $bc.ContainsKey($hex)) { $bc[$hex] = [Windows.Media.BrushConverter]::new().ConvertFromString($hex) }; $bc[$hex] }
function Vis($el, $on) { $el.Visibility = if ($on) {'Visible'} else {'Collapsed'} }
function Clamp([double]$v, [double]$a, [double]$b) { [math]::Max($a, [math]::Min($b, $v)) }

# ---- elementos visuais
$cv = [Windows.Controls.Canvas]::new()
$shadow = [Windows.Shapes.Ellipse]::new(); $shadow.Height = 6; $shadow.Fill = [Windows.Media.Brushes]::Black
$img = [Windows.Controls.Image]::new(); $img.Source = $wb; $img.Width=$FW*$S; $img.Height=$FH*$S; $img.Stretch='Fill'
[Windows.Media.RenderOptions]::SetBitmapScalingMode($img,'NearestNeighbor')
$rot = [Windows.Media.RotateTransform]::new(0, 32*$S, 44*$S); $scl = [Windows.Media.ScaleTransform]::new(1, 1, 32*$S, 40*$S)
$tg = [Windows.Media.TransformGroup]::new(); [void]$tg.Children.Add($scl); [void]$tg.Children.Add($rot); $img.RenderTransform = $tg
$splashBrush = [Windows.Media.SolidColorBrush]::new()
$splashLight = [Windows.Media.SolidColorBrush]::new()
$splashDark = [Windows.Media.SolidColorBrush]::new()
$splashEdge = [Windows.Media.SolidColorBrush]::new()
function Update-SplashPalette {
    if ($q.splashColor -eq $blob.SplashColor -and $q.splashHighlight -eq $blob.SplashHighlight -and
        $q.splashShadow -eq $blob.SplashShadow -and $q.splashOutline -eq $blob.SplashOutline) { return }
    $q.splashColor = $blob.SplashColor
    $q.splashHighlight = $blob.SplashHighlight
    $q.splashShadow = $blob.SplashShadow
    $q.splashOutline = $blob.SplashOutline
    $splashBrush.Color = (Brush ('#{0:X6}' -f $q.splashColor)).Color
    $splashLight.Color = (Brush ('#{0:X6}' -f $q.splashHighlight)).Color
    $splashDark.Color = (Brush ('#{0:X6}' -f $q.splashShadow)).Color
    $splashEdge.Color = (Brush ('#{0:X6}' -f $q.splashOutline)).Color
}
$wallTrail = [Windows.Shapes.Path]::new(); $wallTrail.IsHitTestVisible = $false
$wallShine = [Windows.Shapes.Path]::new(); $wallShine.IsHitTestVisible = $false; $wallShine.StrokeThickness = 1.5
$wallThread = [Windows.Shapes.Path]::new(); $wallThread.IsHitTestVisible = $false; $wallThread.StrokeThickness = 0.8
$bt = [Windows.Controls.TextBlock]::new(); $bt.FontSize=12; $bt.FontWeight='Bold'; $bt.Foreground = Brush '#222222'; $bt.TextWrapping = 'Wrap'; $bt.MaxWidth = 260
$bubble = [Windows.Controls.Border]::new(); $bubble.Background=[Windows.Media.Brushes]::White; $bubble.CornerRadius=[Windows.CornerRadius]::new(7)
$bubble.Padding=[Windows.Thickness]::new(6,1,6,1); $bubble.BorderBrush = Brush '#444444'; $bubble.BorderThickness=[Windows.Thickness]::new(1.5); $bubble.Child=$bt
$zzz = [Windows.Controls.TextBlock]::new(); $zzz.FontSize=16; $zzz.FontWeight='Bold'; $zzz.Foreground = Brush '#BFD7FF'
$stars = @(); foreach ($i in 0..2) { $tb = [Windows.Controls.TextBlock]::new(); $tb.Text = [string][char]0x2605; $tb.FontSize = 14; $tb.Foreground = Brush '#FFD84A'; $stars += $tb }
foreach ($e in $wallTrail,$wallShine,$wallThread,$shadow,$img) { [void]$cv.Children.Add($e) }; foreach ($e in $stars) { [void]$cv.Children.Add($e) }
foreach ($e in $bubble,$zzz) { [void]$cv.Children.Add($e) }
$emo = [Windows.Controls.TextBlock]::new(); $emo.FontSize=20; $emo.FontWeight='Bold'; $emo.Visibility='Collapsed'; [void]$cv.Children.Add($emo)
$lines = @(); foreach ($i in 0..3) { $r0 = [Windows.Shapes.Rectangle]::new(); $r0.Width=2; $r0.RadiusX=1; $r0.RadiusY=1; $r0.Fill=[Windows.Media.Brushes]::White; $r0.Opacity=0; $lines += $r0; [void]$cv.Children.Add($r0) }
$rings = New-Object System.Collections.ArrayList
$parts = New-Object System.Collections.ArrayList
$mc = @(); foreach ($i in 0..1) { $e0 = [Windows.Shapes.Ellipse]::new(); $e0.Stroke = Brush '#B58CFF'; $e0.StrokeThickness = 2; $e0.StrokeDashArray = [Windows.Media.DoubleCollection]::new([double[]](3,2)); $e0.Opacity = 0; $cv.Children.Insert(0,$e0); $mc += $e0 }
$pEl = @(); foreach ($i in 0..1) { $e0 = [Windows.Shapes.Ellipse]::new(); $g0 = [Windows.Media.RadialGradientBrush]::new()
  foreach ($gs in @(@(21,10,58,0.0),@(108,59,214,0.7),@(181,140,255,1.0))) { [void]$g0.GradientStops.Add([Windows.Media.GradientStop]::new([Windows.Media.Color]::FromRgb($gs[0],$gs[1],$gs[2]), $gs[3])) }
  $e0.Fill = $g0; $e0.Stroke = Brush '#C9A8FF'; $e0.StrokeThickness = 3; $e0.Opacity = 0; $cv.Children.Insert(0,$e0); $pEl += $e0 }
$fruitEl = [Windows.Controls.Canvas]::new(); $fruitEl.Width = 24; $fruitEl.Height = 24; $fruitEl.Visibility = 'Collapsed'
$fruitView=[Windows.Controls.Viewbox]::new(); $fruitView.Width=24; $fruitView.Height=24
[void]$fruitEl.Children.Add($fruitView)
$fsc = [Windows.Media.ScaleTransform]::new(1, 1, 12, 12)
$frot=[Windows.Media.RotateTransform]::new(0,12,12)
$fruitTransform=[Windows.Media.TransformGroup]::new(); [void]$fruitTransform.Children.Add($fsc); [void]$fruitTransform.Children.Add($frot)
$fruitEl.RenderTransform=$fruitTransform; [void]$cv.Children.Add($fruitEl)
$formCols = @{ 0=@('#FFFFFF','#CFF3FF'); 1=@('#B58CFF','#FFD84A','#FFFFFF'); 2=@('#FFB8F0','#BFFFE0','#FFFFFF','#FFF2A8'); 3=@('#FF8A3D','#FFD84A','#FF5A1F'); 4=@('#FF8FB3','#A8E2FF','#FFE066','#B58CFF','#8DF0B4'); 5=@('#E9F9FF','#B9D8EC','#779CBC'); 6=@('#FF8A3D','#FFFFFF','#A8E2FF') }
$hearts = New-Object System.Collections.ArrayList; $drops = New-Object System.Collections.ArrayList

$win = [Windows.Window]::new()
$win.WindowStyle='None'; $win.AllowsTransparency=$true; $win.Background=[Windows.Media.Brushes]::Transparent
$win.Topmost=$true; $win.ShowInTaskbar=$false; $win.Content=$cv; $win.Left=0; $win.Top=0
$win.Width=[Windows.SystemParameters]::PrimaryScreenWidth; $win.Height=[Windows.SystemParameters]::PrimaryScreenHeight
$win.Add_SourceInitialized({
  $h = [Windows.Interop.WindowInteropHelper]::new($win).Handle; $q.hwnd = $h
  [void][W]::SetWindowLong($h,-20,([W]::GetWindowLong($h,-20) -bor 0x20 -bor 0x80 -bor 0x08000000)) })   # click-through

# ---- estado
$wa = [Windows.SystemParameters]::WorkArea; $sw = $win.Width; $gy0 = $wa.Bottom
$minX = 40; $maxX = $sw - 40
$q = @{ st=''; x=$sw*0.5; h=300.0; vh=0.0; vx=0.0; dir=1; t=0; fr=0; left=0; hops=0; sub=0; subT=0; happy=$false; hopV=9.0; hopVx=2.5
        sy=1.0; sv=0.0; lean=0.0; lv=0.0; tip=0.0; wob=0.0; edge=0.0; armR=0.0; armRA=0.0; cxs=32.0; sxv=1.0; bub=0.0
        lastKey=-9999; lastInput=0; lastMouse=-9999; lastHover=-9999; petT=0; sayUntil=0
        pmx=0.0; pmy=0.0; pdown=$false; drag=$false; interactive=$false; dox=0.0; doy=0.0; moved=0.0; hwnd=[IntPtr]::Zero; side=0; py=0.0; trailTop=0.0; trailH=0.0; trailOp=0.0; vs=0.0; hold=0; woff=0.0; ball=0.0; bv=0.0; armL=0.0; fh=250.0; shake=0; emoUntil=0; lastStartle=-9999; nclick=0; lastClick=-9999; mood=60.0; form=0; formUntil=0; mform=1; hue=0; hueUntil=0; pcol=1; scl=1.0; spin=0.0; pA=0.0; pB=0.0; pAs=0.0; pBs=0.0; pAt=0.0; pBt=0.0; mcs=0.0; mct=0.0; wp=0.0; bottle=0; prd=$false; alerts=[System.Collections.ArrayList]::new(); atext=''; akind=''; pomo=''; pEnd=[DateTime]::MinValue; pBreak=5; waterMin=45; postMin=60; waterAt=[DateTime]::Now.AddMinutes(45); postAt=[DateTime]::Now.AddMinutes(60); greeted=$false; cap=0; glasses=0; snack=0; quiet=$false; ctx=''; ctxAt=@{}; lastErrWin=[IntPtr]::Zero; batAt=-99999; wasOff=$false; seededDl=$false; clipSeq=0; clipAt=-99999; asking=$false; dlg=$null; dtb=$null; pmd=$false; phk=$false; fruit=$false; fx=0.0; fy=0.0; fdrag=$false; hunger=0.0; growlAt=-99999; special=''; amb=''; xp=0.0; lvl=1; fedAt=[DateTime]::Now; bday=''; weather=$true; lastDay='' }
$rnd = [Random]::new()
$keys = [int[]](@(8,9,13) + (32..90) + (96..111) + (186..226))

. (Join-Path $PSScriptRoot 'slime-data.ps1')
. (Join-Path $PSScriptRoot 'slime-world.ps1')
. (Join-Path $PSScriptRoot 'slime-play.ps1')
. (Join-Path $PSScriptRoot 'slime-gel.ps1')
$gel=New-GelEffects
$focusBadge=New-SlimeFocusBadge
[void]$cv.Children.Add($focusBadge.card)
# A trava é liberada pelo sistema também se o processo for interrompido.
$instancePath = Join-Path $PSScriptRoot 'slime.lock'
$instanceName = 'Local\AssistenteSlime-' + ([BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($instancePath.ToLowerInvariant()))).Replace('-', ''))
$activateEvent = [Threading.EventWaitHandle]::new($false, [Threading.EventResetMode]::AutoReset, $instanceName)
try {
    $instanceLock = [IO.File]::Open($instancePath, [IO.FileMode]::OpenOrCreate, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
} catch [IO.IOException] {
    [void]$activateEvent.Set()
    $activateEvent.Dispose()
    return
}
$blender=New-BlenderArt
$cv.Children.Insert($cv.Children.IndexOf($img),$blender.back)
$cv.Children.Insert($cv.Children.IndexOf($img)+1,$blender.front)
$q.blenderOpen=$false; $q.blenderX=80; $q.dizzyUntil=-1; $q.blendSadUntil=-1; $q.fruitFalling=$false; $q.fruitAngle=0; $q.fruitVy=0
$q.gazeX=0.0; $q.gazeY=0.0; $q.blinkAt=0
Reset-ShakeGesture
$notesFile = Join-Path $PSScriptRoot 'notas.txt'; $remFile = Join-Path $PSScriptRoot 'lembretes.txt'; $endHour = 18
$rem = New-Object System.Collections.ArrayList; $done = @{}
foreach ($item in @(Read-SlimeData $remFile ${function:ConvertFrom-SlimeReminders})) {
    if ($null -ne $item) { [void]$rem.Add($item) }
}
$stateFile = Join-Path $PSScriptRoot 'estado.txt'
function Get-Lvl { $n = 1; foreach ($th in 20,60,130,250,400,600) { if ($q.xp -ge $th) { $n++ } }; $n }
function Save-State {
    $lines = @('version=1', ('xp=' + $q.xp.ToString([Globalization.CultureInfo]::InvariantCulture)), ('fed=' + $q.fedAt.Ticks),
        ('bday=' + $q.bday), ('weather=' + [int]$q.weather), ('last=' + $q.lastDay), ('mood=' + $q.mood.ToString([Globalization.CultureInfo]::InvariantCulture)),
        ('waterMin=' + $q.waterMin), ('postMin=' + $q.postMin), ('manualQuiet=' + [int]$q.manualQuiet),
        ('observeWindow=' + [int]$q.observeWindow), ('observeTyping=' + [int]$q.observeTyping), ('observeCopy=' + [int]$q.observeCopy),
        ('observeDownloads=' + [int]$q.observeDownloads), ('name=' + $q.name), ('personality=' + $q.personality), ('baseHue=' + $q.baseHue),
        ('announcedLevel=' + $q.announcedLevel), ('pomo=' + $q.pomo), ('pEnd=' + $q.pEnd.Ticks), ('pBreak=' + $q.pBreak),
        ('pRemaining=' + $q.pRemaining), ('pPrevious=' + $q.pPrevious), ('fontSize=' + $q.fontSize), ('reducedMotion=' + [int]$q.reducedMotion),
        ('tasks=' + (ConvertTo-Json -InputObject @($q.tasks) -Compress -Depth 4)), ('accessory=' + $q.accessory),
        ('world=' + (ConvertTo-Json $q.world -Compress -Depth 4)), ('pWorkMinutes=' + $q.pWorkMinutes),
        ('focusDefaultMinutes=' + $q.focusDefaultMinutes), ('gelIntensity=' + $q.gelIntensity),
        ('monitor=' + $q.monitorName), ('fixed=' + [int]$q.fixed), ('position=' + ($q.x/[math]::Max(1,$sw)).ToString([Globalization.CultureInfo]::InvariantCulture)),
        ('scale=' + $S.ToString([Globalization.CultureInfo]::InvariantCulture)), ('contrast=' + [int]$q.highContrast),
        ('speechDuration=' + $q.speechDuration.ToString([Globalization.CultureInfo]::InvariantCulture)), ('soundVolume=' + $q.soundVolume),
        ('blendVoiceVolume=' + $q.blendVoiceVolume), ('blendEffectsVolume=' + $q.blendEffectsVolume),
        ('fruitMemory=' + ($q.fruitMemory -join ',')), ('playMemory=' + ($q.playMemory -join ',')),
        ('cycleCount=' + $q.cycleCount), ('cycleLeft=' + $q.cycleLeft), ('hatChoice=' + $q.hatChoice), ('blenderFear=' + [int]$q.blenderFear))
    Write-SlimeFile $stateFile ($lines -join [Environment]::NewLine)
}
$sv = Read-SlimeData $stateFile ${function:ConvertFrom-SlimeState}
if (-not $sv) { $sv = @{} }
$q.xp = $(if ($sv.xp) { [double]::Parse($sv.xp,[Globalization.CultureInfo]::InvariantCulture) } else { 0.0 })
$q.fedAt = $(if ($sv.fed) { [DateTime]::new([int64]$sv.fed) } else { [DateTime]::Now.AddMinutes(-30) })
$q.bday = [string]$sv.bday; $q.weather = ($sv.weather -ne '0'); $q.lastDay = [string]$sv.last; $q.lvl = Get-Lvl
if ($sv.mood) { $q.mood = Clamp ([double]$sv.mood) 0 100 }
if ($sv.ContainsKey('waterMin')) { $q.waterMin = [int]$sv.waterMin }
if ($sv.ContainsKey('postMin')) { $q.postMin = [int]$sv.postMin }
$q.waterAt = if ($q.waterMin -gt 0) { [DateTime]::Now.AddMinutes($q.waterMin) } else { [DateTime]::MaxValue }
$q.postAt = if ($q.postMin -gt 0) { [DateTime]::Now.AddMinutes($q.postMin) } else { [DateTime]::MaxValue }
$q.manualQuiet = ($sv.manualQuiet -eq '1'); $q.contextQuiet = $false; $q.quiet = $q.manualQuiet
foreach ($setting in 'observeWindow','observeTyping','observeCopy','observeDownloads') { $q[$setting] = ($sv[$setting] -ne '0') }
$q.name = if ($sv.name) { $sv.name } else { 'Slime' }
$q.personality = if ($sv.personality -in 'carinhoso','curioso','sonolento') { $sv.personality } else { 'curioso' }
$q.baseHue = if ($sv.baseHue -match '^[0-4]$') { [int]$sv.baseHue } else { 0 }
$q.hue = $q.baseHue; $q.speechPriority = 0; $q.commandSpeech = $false; $q.agenda = $null; $q.agendaList = $null
$q.announcedLevel = if ($sv.announcedLevel -match '^[1-7]$') { [int]$sv.announcedLevel } else { $q.lvl }
$q.accessory = if ($sv.accessory -match '^[0-2]$') { [int]$sv.accessory } else { 0 }
$q.hatChoice = if ($sv.hatChoice -match '^(-1|[0-8])$') { [int]$sv.hatChoice } else { -1 }
$q.blenderFear = $sv.blenderFear -eq '1'
$q.pRemaining = 0; $q.pPrevious = ''
if ($sv.pomo -in 'work','break','paused') {
    $q.pomo = $sv.pomo
    $q.pEnd = [DateTime]::new([long]$sv.pEnd)
    $q.pRemaining = [long]$sv.pRemaining
    $q.pPrevious = [string]$sv.pPrevious
}
if ($sv.pBreak) { $q.pBreak = [int]$sv.pBreak }
$q.fontSize = if ($sv.fontSize -match '^(12|16|20)$') { [int]$sv.fontSize } else { 12 }
$q.reducedMotion = $sv.reducedMotion -eq '1'
$q.world = Restore-SlimeWorld $sv.world
$q.pWorkMinutes = if ($sv.pWorkMinutes -match '^\d+$') { [int]$sv.pWorkMinutes } else { 25 }
$q.focusDefaultMinutes = if ($sv.focusDefaultMinutes -match '^\d{1,4}$' -and [int]$sv.focusDefaultMinutes -in 1..1440) { [int]$sv.focusDefaultMinutes } else {25}
$q.gelIntensity=if ($sv.gelIntensity -in '0','1','2') { [int]$sv.gelIntensity } else {1}
$q.cycleCount = if ($sv.cycleCount -match '^[1-8]$') {[int]$sv.cycleCount} else {1}
$q.cycleLeft = if ($sv.cycleLeft -match '^[0-8]$') {[int]$sv.cycleLeft} else {1}
$q.monitorName = [string]$sv.monitor
$q.fixed = $sv.fixed -eq '1'
$q.position = if ($sv.position -match '^(0(\.\d+)?|1(\.0+)?)$') {[double]$sv.position} else {0.5}
$q.highContrast = $sv.contrast -eq '1'
$q.speechDuration = if ($sv.speechDuration -in '1','2','3') {[double]$sv.speechDuration} else {1.0}
$q.soundVolume = if ($sv.soundVolume -match '^\d+$') {[int](Clamp ([int]$sv.soundVolume) 0 100)} else {0}
$q.blendVoiceVolume = if ($sv.blendVoiceVolume -in '0','25','50','75','100') { [int]$sv.blendVoiceVolume } else { 100 }
$q.blendEffectsVolume = if ($sv.blendEffectsVolume -in '0','25','50','75','100') { [int]$sv.blendEffectsVolume } else { 75 }
$q.fruitMemory = if ($sv.fruitMemory -match '^\d+,\d+,\d+,\d+$') { @($sv.fruitMemory -split ',' | ForEach-Object {[int]$_}) } else { @(0,0,0,0) }
$q.playMemory = if ($sv.playMemory -match '^\d+,\d+$') { @($sv.playMemory -split ',' | ForEach-Object {[int]$_}) } else { @(0,0) }
$q.tasks = [Collections.ArrayList]::new()
if ($sv.tasks) {
    $parsedTasks = ConvertFrom-Json $sv.tasks -ErrorAction Stop
    foreach ($task in $parsedTasks) { if ($task) { [void]$q.tasks.Add($task) } }
}
$bt.FontSize = $q.fontSize
$q.preferredScale = if ($sv.scale -in '1.5','2','2.5','3') {[double]$sv.scale} else {2}
$q.quiet = $q.manualQuiet -or $q.pomo -eq 'work'
$q.hiddenUntil = [DateTime]::MinValue; $q.nextSave = [DateTime]::Now.AddMinutes(1)
$q.nextBattery = [DateTime]::MinValue; $q.nextDownloads = [DateTime]::MinValue
if (Test-Path $remFile) { Save-SlimeReminders $remFile $rem }
$dlDir = Join-Path $env:USERPROFILE 'Downloads'; $seen = New-Object 'System.Collections.Generic.HashSet[string]'
$q.downloadEvents=@(); $q.downloadWatcher=$null
function Stop-DownloadWatcher {
    if ($q.downloadWatcher) { $q.downloadWatcher.EnableRaisingEvents=$false }
    foreach ($eventName in $q.downloadEvents) {
        Unregister-Event -SourceIdentifier $eventName -ErrorAction SilentlyContinue
        Remove-Event -SourceIdentifier $eventName -ErrorAction SilentlyContinue
    }
    if ($q.downloadWatcher) { $q.downloadWatcher.Dispose(); $q.downloadWatcher=$null }
    $q.downloadEvents=@()
}
function Update-DownloadWatcher {
    if (-not $q.observeDownloads) { if ($q.downloadWatcher) { Stop-DownloadWatcher }; return $false }
    if (-not $q.downloadWatcher -and (Test-Path -LiteralPath $dlDir)) {
        $watcher=[IO.FileSystemWatcher]::new($dlDir); $watcher.NotifyFilter=[IO.NotifyFilters]::FileName
        foreach ($eventType in 'Created','Renamed','Deleted','Error') {
            $eventName='SlimeDownloads-' + $eventType + '-' + $instanceName.GetHashCode()
            Register-ObjectEvent -InputObject $watcher -EventName $eventType -SourceIdentifier $eventName | Out-Null
            $q.downloadEvents += $eventName
        }
        $q.downloadWatcher=$watcher; $watcher.EnableRaisingEvents=$true
    }
    $changed=$false
    foreach ($eventName in $q.downloadEvents) {
        $events=@(Get-Event -SourceIdentifier $eventName -ErrorAction SilentlyContinue)
        if ($events.Count) {
            $changed=$true
            foreach ($event in $events) { Remove-Event -EventIdentifier $event.EventIdentifier -ErrorAction SilentlyContinue }
        }
    }
    return $changed
}
function Say($text, $frames, $priority = 0) {
    if ($q.commandSpeech) { $priority = 3 }
    if ($q.quiet -and -not $q.commandSpeech) { return }
    if ($q.fr -le $q.sayUntil -and $priority -lt $q.speechPriority) { return }
    $bt.Text = $text; $q.sayUntil = $q.fr + $frames*$q.speechDuration; $q.speechPriority = $priority; Vis $bubble $true
}
function Set-SlimeScale([double]$scale) {
    $script:S = $scale
    $q.preferredScale = $scale
    $img.Width=$FW*$S; $img.Height=$FH*$S
    $rot.CenterX=32*$S; $rot.CenterY=44*$S; $scl.CenterX=32*$S; $scl.CenterY=40*$S
    $script:minX = [math]::Min(20*$S,$sw*.4); $script:maxX = $sw-$minX
    $q.x = Clamp $q.x $minX $maxX
}
function Update-SlimeContrast {
    if ($q.highContrast) { $bubble.Background=Brush '#151B22'; $bt.Foreground=Brush '#FFFFFF' }
    else { $bubble.Background=Brush '#FFFFFF'; $bt.Foreground=Brush '#222222' }
}
function Move-SlimeMonitor([string]$deviceName) {
    $screen = [Windows.Forms.Screen]::AllScreens | Where-Object { $_.DeviceName -eq $deviceName } | Select-Object -First 1
    if (-not $screen) { $screen = [Windows.Forms.Screen]::PrimaryScreen }
    $bounds=$screen.Bounds
    $dpi=[Windows.Media.VisualTreeHelper]::GetDpi($win)
    $layout="$($screen.DeviceName)|$($bounds.X)|$($bounds.Y)|$($bounds.Width)|$($bounds.Height)|$($screen.WorkingArea.Bottom)"
    $geometry="$layout|$($dpi.DpiScaleX)|$($dpi.DpiScaleY)"
    $rect=[W+Rect]::new()
    $nativeMatches=[W]::GetWindowRect($q.hwnd,[ref]$rect) -and
        $rect.Left -eq $bounds.Left -and $rect.Top -eq $bounds.Top -and
        $rect.Right -eq $bounds.Right -and $rect.Bottom -eq $bounds.Bottom
    if ($q.monitorGeometry -eq $geometry -and $nativeMatches) { return }
    $ratio=if ($q.monitorGeometry) {$q.x/[math]::Max($sw,1)} else {$q.position}
    if (-not $nativeMatches) {
        if (-not [W]::SetWindowPos($q.hwnd,[IntPtr]::Zero,$bounds.X,$bounds.Y,$bounds.Width,$bounds.Height,0x14)) { return }
        # WPF can apply the DPI-change rectangle during the first move.
        if ([W]::GetWindowRect($q.hwnd,[ref]$rect) -and ($rect.Left -ne $bounds.Left -or $rect.Top -ne $bounds.Top -or
            $rect.Right -ne $bounds.Right -or $rect.Bottom -ne $bounds.Bottom)) {
            [void][W]::SetWindowPos($q.hwnd,[IntPtr]::Zero,$bounds.X,$bounds.Y,$bounds.Width,$bounds.Height,0x14)
        }
    }
    $origin=$win.PointFromScreen([Windows.Point]::new($bounds.Left,$bounds.Top))
    $edge=$win.PointFromScreen([Windows.Point]::new($bounds.Right,$screen.WorkingArea.Bottom))
    $script:sw=[math]::Max(100,$edge.X-$origin.X)
    $script:gy0=[math]::Max(80,$edge.Y-$origin.Y)
    $script:minX=[math]::Min(20*$S,$sw*.4); $script:maxX=$sw-$minX
    $q.x=Clamp ($sw*$ratio) $minX $maxX; $q.h=0; $q.vh=0; $q.vx=0; $q.drag=$false; $q.fdrag=$false
    $q.fx=Clamp $q.fx 20 ($sw-20); $q.fy=$gy0-14
    $q.fruitFalling=$false
    $q.wallImpact=$null
    Close-SlimeToy
    Reset-GelEffects
    $wallTrail.Data=$null; $wallShine.Data=$null; $wallThread.Data=$null
    if ($q.interactionMenu) { $q.interactionMenu.IsOpen=$false }
    $q.openMenuOnRelease=$false
    foreach ($effects in $parts,$hearts,$rings,$drops) {
        foreach ($effect in $effects) { $cv.Children.Remove($effect.el) }
        $effects.Clear()
    }
    $q.pAt=0; $q.pBt=0; $q.pAs=0; $q.pBs=0; $q.mct=0; $q.mcs=0
    if ($q.blenderOpen) {
        Set-BlenderPosition
        if ($q.st -eq 'blend') { Finish-Blending -immediate }
        else { Reset-BlenderVisual }
    }
    $dpi=[Windows.Media.VisualTreeHelper]::GetDpi($win)
    $q.monitorName=$screen.DeviceName; $q.monitorGeometry="$layout|$($dpi.DpiScaleX)|$($dpi.DpiScaleY)"
    Set-State 'idle'
}
function Play-SlimeSound([int]$frequency, [bool]$scream=$false) {
    if ($q.soundVolume -le 0 -or $q.quiet -or $q.st -eq 'blend' -or (-not $scream -and $q.lastSound -and ([DateTime]::Now-$q.lastSound).TotalMilliseconds -lt 400)) { return }
    $q.lastSound=[DateTime]::Now
    $samples=if ($scream) {9600} else {1600}; $rate=16000
    $stream=[IO.MemoryStream]::new(); $writer=[IO.BinaryWriter]::new($stream)
    $writer.Write([Text.Encoding]::ASCII.GetBytes('RIFF')); $writer.Write([int](36+$samples*2)); $writer.Write([Text.Encoding]::ASCII.GetBytes('WAVEfmt '))
    $writer.Write([int]16); $writer.Write([int16]1); $writer.Write([int16]1); $writer.Write([int]$rate); $writer.Write([int]($rate*2)); $writer.Write([int16]2); $writer.Write([int16]16)
    $writer.Write([Text.Encoding]::ASCII.GetBytes('data')); $writer.Write([int]($samples*2))
    $phase=0.0
    for ($index=0; $index -lt $samples; $index++) {
        $progress=$index/$samples
        if ($scream) {
            $pitch=$frequency*(1+.32*[math]::Sin([math]::PI*$progress)-.22*$progress+.055*[math]::Sin($progress*65))
            $phase+=2*[math]::PI*$pitch/$rate
            $voice=.65*[math]::Sin($phase)+.2*[math]::Sin(2*$phase)+.15*[math]::Sin(3*$phase)
            $value=$voice*[math]::Sin([math]::PI*$progress)*(.8+.2*[math]::Sin($progress*100))*150*$q.soundVolume
        } else { $value=[math]::Sin(2*[math]::PI*$frequency*$index/$rate)*[math]::Sin([math]::PI*$progress)*150*$q.soundVolume }
        $writer.Write([int16]$value)
    }
    $writer.Flush(); $stream.Position=0
    if ($q.soundPlayer) { $q.soundPlayer.Dispose() }
    if ($q.soundStream) { $q.soundStream.Dispose() }
    $q.soundStream=$stream; $q.soundPlayer=[Media.SoundPlayer]::new($stream); $q.soundPlayer.Play()
}
function Update-Silence {
    $wasQuiet = $q.quiet
    $q.quiet = $q.manualQuiet -or $q.contextQuiet -or $q.pomo -eq 'work' -or $q.hiddenUntil -gt [DateTime]::Now
    if ($q.pomo -eq 'work' -and -not $q.focusEffectsSuppressed) {
        foreach ($effect in $parts) { $cv.Children.Remove($effect.el) }
        $parts.Clear()
        foreach ($effect in $hearts) { $cv.Children.Remove($effect.el) }
        $hearts.Clear()
    }
    $q.focusEffectsSuppressed=$q.pomo -eq 'work'
    if ($q.quiet -and -not $wasQuiet) {
        $q.alerts.Clear(); $q.sayUntil = -1; Vis $bubble $false
        if ($q.soundPlayer) { $q.soundPlayer.Stop() }
        Stop-BlenderAudio
        if ($q.st -eq 'alert') { Set-State 'idle' }
        foreach ($item in @(Get-SlimePending $rem)) { $item.announced = $false }
    }
}
function Heart($px, $py) {
  if ($q.reducedMotion -or $q.pomo -eq 'work') { return }
  $tb = [Windows.Controls.TextBlock]::new(); $tb.Text = [string][char]0x2665; $tb.Foreground = Brush '#FF5C7A'; $tb.FontSize = 13
  [Windows.Controls.Canvas]::SetLeft($tb,$px); [Windows.Controls.Canvas]::SetTop($tb,$py); [void]$cv.Children.Add($tb)
  [void]$hearts.Add(@{ el=$tb; life=55; vx=($rnd.NextDouble()-0.5) }) }
function Droplets($n, $px, $py, $color, $ret, $full, [double]$drift=0) {
  if ($q.reducedMotion) { return }
  for ($i=0; $i -lt $n -and $drops.Count -lt 65; $i++) {
    $e=[Windows.Shapes.Ellipse]::new(); $e.Width=(1.75+$rnd.NextDouble()*2.2)*$S; $e.Height=$e.Width*1.23
    $e.Fill=Brush $color; $e.Opacity=0.9; $e.IsHitTestVisible=$false
    [void]$cv.Children.Add($e); $a = $(if ($full) { 2*[math]::PI*$rnd.NextDouble() } else { -[math]::PI*$rnd.NextDouble() }); $sp = 2.5 + 3.5*$rnd.NextDouble()
    $e.RenderTransformOrigin=[Windows.Point]::new(.5,.5)
    $turn=[Windows.Media.RotateTransform]::new(); $e.RenderTransform=$turn
    [void]$drops.Add(@{ el=$e; x=$px; y=$py; vx=[math]::Cos($a)*$sp*1.4+$drift; vy=[math]::Sin($a)*$sp; life=60; ret=$ret; on=$false; gelWidth=$e.Width; gelTurn=$turn; flat=$false }) } }
function Set-State($new) {
  if ($q.st -eq 'blend' -and $new -ne 'blend') {
    if (-not $q.blendExitAllowed) { return }
    Reset-BlenderVisual
  }
  if ($q.st -eq 'eat' -and $new -ne 'eat' -and $q.fruit) {
    Set-SlimeFruitBite 0
    $fsc.ScaleX=1; $fsc.ScaleY=1
    Start-FruitFall (Clamp $q.fy 12 ($gy0-14))
  }
  if ($q.st -eq 'toy' -and $new -ne 'toy') { Reset-SlimeToyRound }
  $q.st = $new; $q.t = 0; $q.sub = 0; $q.subT = 0; $q.happy = $false
  if ($new -notin 'inflate','float') { $q.ball = 0.0; $q.bv = 0.0 }; $q.bub = 0.0
  if ($new -ne 'portal') { $q.scl = 1.0; $q.spin = 0.0 }; if ($new -ne 'potion') { $q.bottle = 0 }; if ($new -ne 'cast') { $q.mct = 0.0 }
  if ($new -notin 'type','focus') { $q.cxs = 32.0 }
  Vis $zzz ($new -eq 'sleep')
  switch ($new) {
    'idle'    { $q.left = 110 + $rnd.Next(200) }
    'hop'     { $q.hops = 2 + $rnd.Next(4); $q.hopV = (9 + 3*$rnd.NextDouble()) * $(if ($q.mood -lt 30) { 0.75 } else { 1.0 }); $q.hopVx = 2 + 1.5*$rnd.NextDouble(); if ($rnd.Next(2)) { $q.dir = -$q.dir } }
    'excited' { $q.hops = 3 + $rnd.Next(3); $q.hopV = 7.5; $q.hopVx = 0; $q.happy = $true }
    'boing'   { $q.hops = 1; $q.hopV = 13; $q.hopVx = 0; $q.happy = ($q.mood -ge 30); Mood 1 }
    'wave'    { $q.left = 140 }
    'stretch' { $q.left = 110 }
    'cast'    { $q.mct = 1.0 }
    'flutter' { $q.fh = 90 + $rnd.Next(140); $q.left = 300 + $rnd.Next(150); $q.vh = 1.0; if ($rnd.Next(2)) { $q.dir = -$q.dir } }
    'gallop'  { $q.dir = $(if ($q.x -gt $sw/2) { -1 } else { 1 }); $q.left = 120 + $rnd.Next(60) }
    'potion'  { $q.pcol = 1 + $rnd.Next(4); if ($q.pcol -eq $q.hue) { $q.pcol = 1 + ($q.pcol % 4) }; $q.bottle = @(0,11,21,7,18)[$q.pcol] }
    'portal'  { $q.pA = Clamp ($q.x + $q.dir*130) $minX $maxX; if ([math]::Abs($q.pA - $q.x) -lt 70) { $q.pA = Clamp ($q.x - $q.dir*130) $minX $maxX }
                $q.pB = $(if ($q.x -lt $sw/2) { $sw*0.55 + $rnd.NextDouble()*($sw*0.4-60) } else { 60 + $rnd.NextDouble()*($sw*0.4-60) }); $q.pB = Clamp $q.pB $minX $maxX; $q.pAt = 1.0; $q.pBt = 0.0 }
    'startle' { $q.hops = 1; $q.hopV = 10; $q.hopVx = 2.8; $q.happy = $false; Emo '!' '#FF5C7A' 50 }
    'giggle'  { $q.left = 80; $q.shake = 14; Mood 4; Play-SlimeSound 740; Say 'Hihihi!' 60 }
    'look'    { $q.left = 150 }
    'kiss'    { $q.left = 100 }
    'dance'   { $q.left = 260 }
    'yawn'    { Say 'Aaahh~' 60 }
    'nest'    { $q.nestFrom=$q.x; $q.nestTo=Get-SlimeSleepSpot }
    'eat'     { $q.fruitFalling=$false; $q.fruitAngle=0; Set-SlimeFruitBite 0 }
    'float'   { $q.fh = 140 + $rnd.Next([int][math]::Max(60, [math]::Min(300, $gy0 - 330))); $q.left = 330 + $rnd.Next(220); $q.vh = 0.5; if ($rnd.Next(2)) { $q.dir = -$q.dir }; Say 'Wheee~' 60 }
    'morph'   { $q.morphFrom = [int]$q.form }
    'type'    { $q.cxs = 22.0 }
    'focus'   { $q.cxs = 22.0 }
    'alert'   { if ($q.akind -eq 'water') { $q.bottle = 11 } }
  } }
function Start-Ceil {
  $power=[math]::Abs($q.vh); $tangent=$q.vx
  $force=if ($power -lt 6) {0} elseif ($power -lt 14) {1} else {2}
  $q.hold=0; $q.woff=$q.x-$q.pmx
  $q.vx=0; $q.vh=0; $q.sy=@(.48,.32,.20)[$force]; $q.sv=0
  $q.wob=if ($q.reducedMotion) {0} else {@(.22,.61,1.05)[$force]}
  $q.edge=@(.15,.48,.78)[$force]
  Set-State 'ceil'
  Add-GelContact $q.x 1 $force (-$tangent) 'ceil'
  Invoke-GelDistress $force 'ceil'
  $count=if ($q.reducedMotion) {0} else {@(1,4,8)[$force]}
  for ($i=0; $i -lt $count; $i++) {
      Add-CeilingDrip ($q.x+$tangent*1.9+$rnd.Next(-27,28)) (9+$rnd.Next(7))
  }
}
function Start-Wall($side) {
  $side = [int]$side
  $speed = [math]::Abs($q.vx)
  $tangent=-$q.vh
  $impact = if ($speed -lt 6) { 0 } elseif ($speed -lt 14) { 1 } else { 2 }
  $q.side = $side; $q.py = Clamp ($gy0 - $q.h - 12*$S) 70 ($gy0 - 50); $q.vx = 0.0; $q.vh = 0.0; $q.vs = 0.0
  $q.hold = 0; $q.woff = $q.py - $q.pmy
  $q.sy = Get-GelCompression (@(0.49,0.32,0.19)[$impact]); $q.sv = 0.0
  $q.wob = if ($q.reducedMotion) { 0 } else { @(0.26,0.7,1.25)[$impact] }
  $q.edge = @(0.18,0.47,0.78)[$impact]
  Archive-GelWallTrail
  $q.wallImpact = New-WallImpact $side $q.py $impact
  $q.wallImpact.skew=Clamp ($tangent*.46) -17 17
  $q.wallImpact.tangent=$tangent
  $q.wallImpact.contactY=$q.py
  Set-State 'wall'
  if ($impact -gt 0) { Mood (-3 * $impact) }
  Invoke-GelDistress $impact 'wall'
  $px=if ($side -lt 0) {1} else {$sw-1}
  Add-GelContact $px $q.py $impact ($side*$tangent) $(if ($side -lt 0) {'left'} else {'right'})
  Start-GelSurface $(if ($side -lt 0) {'left'} else {'right'}) $px $q.py $impact ($side*$tangent)
  $count = if ($q.reducedMotion) { @(0,1,2)[$impact] } else { [int](@(0,3,8)[$impact]*$gelResponse[$q.gelIntensity]) }
  for ($i = 0; $i -lt $count; $i++) {
    $angle = ($rnd.NextDouble() - 0.5) * 1.95
    $velocity = (1.6 + $rnd.NextDouble() * (1 + $impact * 1.9)) * ($S / 2)
    $px = if ($side -lt 0) { 2 } else { $sw - 2 }
    Add-WallDrop $px ($q.py + $rnd.Next(-8,9)*$S) (-$side*[math]::Cos($angle)*$velocity) ([math]::Sin($angle)*$velocity+$tangent*.22)
  }
}
function Emo($t, $c, $f) { $emo.Text = $t; $emo.Foreground = Brush $c; $q.emoUntil = $q.fr + $f }
function Add-Experience([double]$amount) {
    $oldLevel = $q.lvl
    $q.xp += $amount
    $q.lvl = Get-Lvl
    if ($q.lvl -gt $oldLevel) { Save-State }
}
function Mood($d) { $o = $q.mood; $q.mood = Clamp ($o + $d) 0 100
  if ($d -gt 0) { Add-Experience ($d * 0.25) }
  if ($o -lt 80 -and $q.mood -ge 80) { Emo ([string][char]0x2665) '#FF5C7A' 90 } elseif ($o -ge 25 -and $q.mood -lt 25) { Emo ([string][char]0x2026) '#9FD8FF' 120 } }
function Speak($happy, $neutral, $sad) {
    $l = if ($q.mood -ge 65) { $happy } elseif ($q.mood -lt 35) { @('Um descanso seria bom.','Que tal um carinho?','Vou ficar aqui pertinho.') } else { $neutral }
    if ($q.personality -eq 'carinhoso') { $l += @('Você é meu humano favorito.','Um abraço gelatinoso!','Que bom estar aqui com você.') }
    if ($q.personality -eq 'sonolento') { $l += @('Hora de um cochilinho?','Sonhei com uma nuvem de gelatina.','Vou descansar um pouquinho.') }
    if ($q.personality -eq 'curioso') { $l += @('O que vamos descobrir hoje?','Uma aventura nos espera!','Será que existe magia por aqui?') }
    $choices = @($l | Where-Object { $_ -notin $q.recentSpeech })
    if ($choices.Count -eq 0) { $choices = @($l) }
    $phrase = $choices[$rnd.Next($choices.Count)]
    $q.recentSpeech = @(@($q.recentSpeech) + $phrase | Select-Object -Last 5)
    Say $phrase 90
}
function Tear($px, $py) { if ($q.reducedMotion) { return }; $e = [Windows.Shapes.Ellipse]::new(); $e.Width=4; $e.Height=6; $e.Fill = Brush '#8FD3FF'; $e.Opacity = 0.9; [void]$cv.Children.Add($e)
  [void]$drops.Add(@{ el=$e; x=$px; y=$py; vx=0.0; vy=0.2; life=45; ret=$false; on=$false }) }
function Ring($px, $py, $color, $mw, $fl) { if ($q.reducedMotion) { return }; $e = [Windows.Shapes.Ellipse]::new(); $e.Stroke = Brush $color; $e.StrokeThickness = 3; [void]$cv.Children.Add($e)
  [void]$rings.Add(@{ el=$e; x=$px; y=$py; mw=$mw; fl=$fl; life=26 }) }
function Start-Pop {
  $cxp = $q.x; $cyp = $gy0 - $q.h - (11 + 10*$q.ball)*$S
  Droplets 10 $cxp $cyp $splashBrush $false $true; Droplets 8 $cxp $cyp $splashLight $false $true; Ring $cxp $cyp $splashLight 150 1.0
  $q.ball = 0.0; $q.sy = 0.55; $q.sv = 0.0; $q.wob = 1.0; $q.shake = 8; $q.vx = ($rnd.NextDouble()-0.5)*3; $q.vh = 1.5
  Set-State 'fall'; Say 'POP!' 45 }
function Part([double]$px, [double]$py, [double]$vx, [double]$vy, [int]$life, [double]$size, [string]$color, [double]$grav, [bool]$star) {
  if ($q.reducedMotion -or $q.pomo -eq 'work' -or $parts.Count -gt 170) { return }
  if ($star) { $e = [Windows.Controls.TextBlock]::new(); $e.Text = [string][char]0x2605; $e.FontSize = $size*2; $e.Foreground = Brush $color }
  else { $e = [Windows.Shapes.Ellipse]::new(); $e.Width = $size; $e.Height = $size; $e.Fill = Brush $color }
  [void]$cv.Children.Add($e); [void]$parts.Add(@{ el=$e; x=$px; y=$py; vx=$vx; vy=$vy; life=$life; max=$life; g=$grav; sz=$size; star=$star }) }
function Poof($px, $py, $cols, $n) { foreach ($i in 1..$n) { $a = $rnd.NextDouble()*6.283; $sp = 1.5 + 3*$rnd.NextDouble()
  Part $px $py ([math]::Cos($a)*$sp) ([math]::Sin($a)*$sp) (30 + $rnd.Next(16)) (6 + 5*$rnd.NextDouble()) $cols[$rnd.Next($cols.Count)] 0.04 ($rnd.Next(3) -eq 0) } }
function Fantasy {
  $f = $rnd.Next(100)
  if ($q.form -eq 0) { if ($f -lt 50 -and $q.lvl -gt 1) { $q.mform = 1 + $rnd.Next([math]::Min(6, $q.lvl - 1)); Set-State 'morph' } elseif ($f -lt 75) { Set-State 'potion' } else { Set-State 'portal' } }
  else { if ($f -lt 60) { Set-State (@('','cast','flutter','breath','gallop','portal','spores')[$q.form]) } elseif ($f -lt 80) { Set-State 'potion' } else { Set-State 'portal' } } }
function Queue-Alert($text, $kind) {
    if (-not $q.quiet -and $q.alerts.Count -lt 20) { [void]$q.alerts.Add(@{ t=$text; k=$kind }) }
}
function Save-Rem { Save-SlimeReminders $remFile $rem }
function Add-Rem($due, $text, $recurrence = 'none') {
    $item = New-SlimeReminder $due $text 'scheduled' $recurrence
    [void]$rem.Add($item)
    try { Save-Rem } catch { $rem.Remove($item); throw }
    Refresh-Agenda
}
function Refresh-Agenda {
    if (-not $q.agendaList) { return }
    $selected = $q.agendaList.SelectedItem
    $q.agendaList.Items.Clear()
    $active=@($rem | Where-Object { $_.status -notin 'completed','cancelled' } | Sort-Object due)
    $term=$q.agendaSearch.Text.Trim()
    foreach ($item in $active) {
        if ($term -and $item.text.IndexOf($term,[StringComparison]::CurrentCultureIgnoreCase) -lt 0) { continue }
        $state=switch ($item.status) {
            'pending' {@{label='Pendente'; fill='#FCE5ED'; ink='#78294F'}}
            'snoozed' {@{label='Adiado'; fill='#FFF1D5'; ink='#6D4D19'}}
            default {@{label='Agendado'; fill='#E1F3EB'; ink='#275842'}}
        }
        $body=[Windows.Controls.DockPanel]::new()
        $badge=New-SlimeCard (New-SlimeLabel $state.label 12 $state.ink $true) $state.fill
        $badge.BorderThickness=[Windows.Thickness]::new(0); $badge.Padding=[Windows.Thickness]::new(8,4,8,4)
        $badge.VerticalAlignment='Top'; $badge.Margin=[Windows.Thickness]::new(10,0,0,0)
        [Windows.Controls.DockPanel]::SetDock($badge,'Right'); [void]$body.Children.Add($badge)
        $text=[Windows.Controls.StackPanel]::new()
        $repeat=switch ($item.recurrence) {'daily' {' · Diário'} 'weekly' {' · Semanal'} 'weekdays' {' · Dias úteis'} default {''}}
        [void]$text.Children.Add((New-SlimeLabel $item.text 15 '#322143' $true))
        [void]$text.Children.Add((New-SlimeLabel ($item.due.ToString('dd/MM/yyyy · HH:mm')+$repeat) 12 '#5E4E70'))
        [void]$body.Children.Add($text)
        $row=[Windows.Controls.ListBoxItem]::new()
        $row.Content=$body; $row.Tag=$item.id
        [Windows.Automation.AutomationProperties]::SetName($row,("$($item.text). $($state.label). " + $item.due.ToString('dd/MM/yyyy HH:mm') + $repeat))
        [void]$q.agendaList.Items.Add($row)
        if ($selected -and $selected.Tag -eq $item.id) { $q.agendaList.SelectedItem=$row }
    }
    $pending=@($active | Where-Object status -eq 'pending').Count
    $q.agendaSummary.Text="Pendentes $pending · Ativos $($active.Count)"
    $q.agendaEmpty.Text=if ($term) {'Nenhum lembrete corresponde à busca.'} else {'Sem lembretes ativos. Use Novo lembrete para agendar um aviso.'}
    Vis $q.agendaEmpty ($q.agendaList.Items.Count -eq 0)
}
function Edit-AgendaReminder($id) {
    $item = if ($id) { $rem | Where-Object { $_.id -eq $id } | Select-Object -First 1 } else { $null }
    $dialog = [Windows.Window]::new(); $dialog.Title = if ($item) {'Editar lembrete'} else {'Novo lembrete'}
    $dialog.Width=445; $dialog.SizeToContent='Height'; $dialog.ResizeMode='NoResize'
    $dialog.Background=Brush '#F5F0FA'; $dialog.WindowStartupLocation='CenterOwner'; $dialog.Owner=$q.agenda
    $panel = [Windows.Controls.StackPanel]::new(); $panel.Margin = [Windows.Thickness]::new(16)
    [void]$panel.Children.Add((New-SlimeLabel $dialog.Title 21 '#312044' $true))
    $description = [Windows.Controls.TextBox]::new(); $description.Text = if ($item) {$item.text} else {''}
    $dueText = [Windows.Controls.TextBox]::new(); $dueText.Text = if ($item) {$item.due.ToString('dd/MM/yyyy HH:mm')} else {[DateTime]::Now.AddMinutes(15).ToString('dd/MM/yyyy HH:mm')}
    $repeat = [Windows.Controls.ComboBox]::new()
    foreach ($label in 'Uma vez','Diário','Semanal','Dias úteis') { [void]$repeat.Items.Add($label) }
    $recurrences = @('none','daily','weekly','weekdays')
    $repeat.SelectedIndex = if ($item) {[array]::IndexOf($recurrences,$item.recurrence)} else {0}
    foreach ($field in @(@{title='Descrição';control=$description},@{title='Data e hora (dd/mm/aaaa hh:mm)';control=$dueText},@{title='Repetição';control=$repeat})) {
        $label=New-SlimeLabel $field.title 13 '#392856' $true
        $label.Margin=[Windows.Thickness]::new(0,10,0,4)
        $field.control.MinHeight=28
        [Windows.Automation.AutomationProperties]::SetName($field.control,$field.title)
        [void]$panel.Children.Add($label); [void]$panel.Children.Add($field.control)
    }
    $errorLabel=New-SlimeLabel '' 13 '#8B2C50'
    $errorLabel.Margin=[Windows.Thickness]::new(0,9,0,0); [void]$panel.Children.Add($errorLabel)
    $save=New-SlimeButton 'Salvar'; $save.IsDefault=$true
    $back=New-SlimeButton 'Voltar'; $back.IsCancel=$true; $back.Margin=[Windows.Thickness]::new(0,0,8,0)
    $save.Add_Click({
        $date = [DateTime]::MinValue
        if (-not $description.Text.Trim() -or -not [DateTime]::TryParseExact($dueText.Text,'dd/MM/yyyy HH:mm',[Globalization.CultureInfo]::InvariantCulture,[Globalization.DateTimeStyles]::None,[ref]$date)) {
            $errorLabel.Text='Preencha a descrição e uma data válida.'; return
        }
        if ($repeat.SelectedIndex -eq 3 -and $date.DayOfWeek -in 'Saturday','Sunday') {
            $errorLabel.Text='Escolha um dia útil para o primeiro aviso.'; return
        }
        $dialog.DialogResult = $true
    }.GetNewClosure())
    $dialogActions=[Windows.Controls.WrapPanel]::new(); $dialogActions.HorizontalAlignment='Right'
    $dialogActions.Margin=[Windows.Thickness]::new(0,9,0,0)
    [void]$dialogActions.Children.Add($back); [void]$dialogActions.Children.Add($save)
    [void]$panel.Children.Add($dialogActions); $dialog.Content=New-SlimeCard $panel
    if ($dialog.ShowDialog() -ne $true) { return }
    $date = [DateTime]::ParseExact($dueText.Text,'dd/MM/yyyy HH:mm',[Globalization.CultureInfo]::InvariantCulture)
    try {
        if ($item) {
            $previous = $item.Clone()
            $item.text = $description.Text.Trim(); $item.due = $date; $item.originalDue = $date
            $item.status = 'scheduled'; $item.announced = $false; $item.recurrence = $recurrences[$repeat.SelectedIndex]
            try { Save-Rem } catch { foreach ($key in $previous.Keys) { $item[$key] = $previous[$key] }; throw }
        } else { Add-Rem $date $description.Text.Trim() $recurrences[$repeat.SelectedIndex] }
        Refresh-Agenda
    } catch { [void][Windows.MessageBox]::Show('Não foi possível salvar. Tente novamente.') }
}
function Open-Agenda {
    if ($q.agenda) { [void]$q.agenda.Activate(); return }
    $d = [Windows.Window]::new()
    $d.Title='Agenda do '+$q.name; $d.Width=630; $d.Height=495; $d.MinWidth=462; $d.MinHeight=365
    $d.Background=Brush '#F5F0FA'; $d.WindowStartupLocation='CenterScreen'; $d.ShowInTaskbar=$true
    $panel=[Windows.Controls.DockPanel]::new(); $panel.Margin=[Windows.Thickness]::new(16)
    $header=[Windows.Controls.DockPanel]::new(); $header.Margin=[Windows.Thickness]::new(0,0,0,12)
    $new=New-SlimeButton 'Novo lembrete'
    $new.VerticalAlignment='Center'; $new.ToolTip='Ctrl+N'
    $new.Add_Click({Edit-AgendaReminder})
    [Windows.Controls.DockPanel]::SetDock($new,'Right'); [void]$header.Children.Add($new)
    $intro=[Windows.Controls.StackPanel]::new()
    [void]$intro.Children.Add((New-SlimeLabel 'Agenda' 24 '#312044' $true))
    $q.agendaSummary=New-SlimeLabel '' 13 '#60516F'
    [void]$intro.Children.Add($q.agendaSummary); [void]$header.Children.Add($intro)
    [Windows.Controls.DockPanel]::SetDock($header,'Top'); [void]$panel.Children.Add($header)
    $searchGroup=[Windows.Controls.StackPanel]::new()
    [void]$searchGroup.Children.Add((New-SlimeLabel 'Buscar lembretes' 13 '#392856' $true))
    $search=[Windows.Controls.TextBox]::new(); $search.ToolTip='Buscar por descrição (Ctrl+F)'; $search.Margin=[Windows.Thickness]::new(0,4,0,10)
    $search.Padding=[Windows.Thickness]::new(8,5,8,5); $search.FontSize=14; $search.BorderBrush=Brush '#CABBDD'
    [Windows.Automation.AutomationProperties]::SetName($search,'Buscar lembretes')
    [void]$searchGroup.Children.Add($search)
    $q.agendaSearch = $search
    [Windows.Controls.DockPanel]::SetDock($searchGroup,'Top'); [void]$panel.Children.Add($searchGroup)
    $buttons = [Windows.Controls.WrapPanel]::new(); $buttons.Margin = [Windows.Thickness]::new(0,10,0,0)
    [Windows.Controls.DockPanel]::SetDock($buttons,'Bottom'); [void]$panel.Children.Add($buttons)
    $q.agendaActions=@(foreach ($action in 'Editar','Adiar 10 min','Concluir','Cancelar') {
        $button=New-SlimeButton $action
        $button.Margin=[Windows.Thickness]::new(0,0,7,4); $button.IsEnabled=$false
        $button.Add_Click({
            param($sender,$eventArgs)
            $row = $q.agendaList.SelectedItem
            if (-not $row) { return }
            if ($sender.Content -eq 'Editar') { Edit-AgendaReminder $row.Tag; return }
            if ($sender.Content -eq 'Cancelar' -and [Windows.MessageBox]::Show('Cancelar este lembrete e suas futuras repetições?', 'Cancelar lembrete', 'YesNo') -ne 'Yes') { return }
            $status = switch ($sender.Content) { 'Concluir' {'completed'} 'Cancelar' {'cancelled'} default {'snoozed'} }
            try {
                [void](Set-SlimeReminderStatus $rem $row.Tag $status ([DateTime]::Now.AddMinutes(10)) $remFile)
                Refresh-Agenda
            } catch { [void][Windows.MessageBox]::Show('Não foi possível salvar o lembrete. Tente novamente.') }
        })
        [void]$buttons.Children.Add($button)
        $button
    })
    $body=[Windows.Controls.Grid]::new()
    $list=[Windows.Controls.ListBox]::new(); $q.agendaList=$list
    $list.BorderThickness=[Windows.Thickness]::new(0)
    $list.ItemContainerStyle=[Windows.Markup.XamlReader]::Parse(@'
<Style xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" TargetType="ListBoxItem">
  <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
  <Setter Property="Margin" Value="0,0,0,6"/>
  <Setter Property="Template">
    <Setter.Value>
      <ControlTemplate TargetType="ListBoxItem">
        <Border xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" x:Name="Card" Background="#FAF6FD" BorderBrush="#DED4E9" BorderThickness="1" CornerRadius="8" Padding="10">
          <ContentPresenter HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}"/>
        </Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Card" Property="Background" Value="#F0E7FA"/></Trigger>
          <Trigger Property="IsSelected" Value="True"><Setter TargetName="Card" Property="Background" Value="#E8DCF5"/><Setter TargetName="Card" Property="BorderBrush" Value="#9373B3"/></Trigger>
          <Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Card" Property="BorderBrush" Value="#6D4D88"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate>
    </Setter.Value>
  </Setter>
</Style>
'@)
    [Windows.Controls.ScrollViewer]::SetHorizontalScrollBarVisibility($list,'Disabled')
    [Windows.Automation.AutomationProperties]::SetName($list,'Lembretes ativos')
    $list.Add_SelectionChanged({
        foreach ($action in $q.agendaActions) { $action.IsEnabled=$null -ne $q.agendaList.SelectedItem }
    })
    [void]$body.Children.Add($list)
    $q.agendaEmpty=New-SlimeLabel '' 14 '#615171'
    $q.agendaEmpty.TextAlignment='Center'; $q.agendaEmpty.VerticalAlignment='Center'
    $q.agendaEmpty.Margin=[Windows.Thickness]::new(15); $q.agendaEmpty.IsHitTestVisible=$false
    [void]$body.Children.Add($q.agendaEmpty)
    [void]$panel.Children.Add((New-SlimeCard $body))
    $search.Add_TextChanged({ Refresh-Agenda })
    $d.Add_PreviewKeyDown({
        param($sender,$eventArgs)
        $control=[Windows.Input.Keyboard]::Modifiers -band [Windows.Input.ModifierKeys]::Control
        if ($eventArgs.Key -eq 'Escape') { $eventArgs.Handled=$true; $q.agenda.Close() }
        elseif ($control -and $eventArgs.Key -eq 'F') { $eventArgs.Handled=$true; [void]$q.agendaSearch.Focus() }
        elseif ($control -and $eventArgs.Key -eq 'N') { $eventArgs.Handled=$true; Edit-AgendaReminder }
        elseif ($eventArgs.Key -eq 'Enter' -and $q.agendaList.IsKeyboardFocusWithin -and $q.agendaList.SelectedItem) {
            $eventArgs.Handled=$true; Edit-AgendaReminder $q.agendaList.SelectedItem.Tag
        }
    })
    $d.Add_Closed({
        $q.agenda=$null; $q.agendaList=$null; $q.agendaSearch=$null
        $q.agendaSummary=$null; $q.agendaEmpty=$null; $q.agendaActions=$null
    })
    $d.Content = $panel; $q.agenda = $d
    Refresh-Agenda; $d.Show(); [void]$d.Activate()
}
function Update-WardrobePreview {
    $ui=$q.wardrobeUI
    if (-not $ui -or $ui.forms.SelectedIndex -lt 0) { return }
    $form=$ui.forms.SelectedIndex
    for ($i=0; $i -lt $ui.rows.Count; $i++) {
        $missing=[math]::Max(0,[math]::Ceiling($slimeFormXP[$i]-$q.xp))
        $text=if ($missing -gt 0) {"Bloqueada · faltam $missing XP"} elseif ($i -eq $q.form) {'Em uso'} else {'Disponível'}
        if ($ui.rows[$i].status.Text -ne $text) { $ui.rows[$i].status.Text=$text; $ui.rows[$i].image.Opacity=if ($missing -gt 0) {.5} else {1} }
    }
    $ui.title.Text=$slimeFormNames[$form]; $ui.hint.Text=$slimeFormAbilities[$form]
    $ui.wear.IsEnabled=$form -lt $q.lvl
    $preview=$ui.sprite
    $preview.form=$form; $preview.hue=$ui.choices.baseHue.SelectedIndex
    $preview.cap=if ($ui.choices.hatChoice.SelectedIndex -eq 0) {$q.cap} else {$ui.choices.hatChoice.SelectedIndex-1}
    $preview.accessory=$ui.choices.accessory.SelectedIndex
    $preview.eye=0; $preview.mouth=0; $preview.blush=0; $preview.armR=0; $preview.tip=0
    $t=$ui.clock.Elapsed.TotalSeconds
    $preview.wf=if ($q.reducedMotion) {1.3} else {$t*4}
    $preview.lid=if (-not $q.reducedMotion -and $t%3.1 -lt .13) {2} else {0}
    $preview.sy=if ($q.reducedMotion) {1} else {1+.045*[math]::Sin(4*$t)}
    $ui.motion.X=0; $ui.motion.Y=0; $ui.tilt.Angle=0; $ui.image.Opacity=1; $ui.effect.Opacity=0
    if ($ui.clip) {
        $seconds=$ui.clip.Elapsed.TotalSeconds
        if ($seconds -ge 1.85) { $ui.clip=$null }
        else {
            $phase=$seconds/1.85
            $wave=[math]::Sin([math]::PI*$phase)
            $preview.eye=1; $preview.mouth=3; $preview.blush=1; $preview.lid=0
            $ui.effect.Text=@('·  ○  ·','✦      ✧','✧   ·   ✧','◆     ·','✦  ✧  ✦','◌      ○','· ✦ · ✦ ·')[$form]
            $ui.effect.Opacity=if ($q.reducedMotion) {.8} else {.86*$wave}
            if (-not $q.reducedMotion) {
                switch ($form) {
                    0 { $preview.sy=1+.3*[math]::Sin(2*[math]::PI*$phase); $ui.motion.Y=-19*$wave }
                    1 { $preview.armR=$wave; $preview.armRA=1.05+.48*$wave; $ui.tilt.Angle=-5*$wave }
                    2 { $preview.wf=$seconds*18; $ui.motion.Y=-24*$wave }
                    3 { $preview.mouth=10; $preview.eye=3; $preview.sy=1+.23*$wave; $ui.motion.X=-14*$wave }
                    4 { $ui.motion.X=19*[math]::Sin(2*[math]::PI*$phase); $ui.motion.Y=-11*[math]::Abs([math]::Sin(4*[math]::PI*$phase)) }
                    5 { $ui.image.Opacity=1-.65*$wave; $ui.motion.Y=-14*$wave }
                    6 { $preview.sy=1+.24*$wave*[math]::Cos(4*[math]::PI*$phase); $ui.motion.Y=-6*$wave }
                }
            }
        }
    }
    $preview.sx=1/[math]::Sqrt($preview.sy)
    $ui.bitmap.WritePixels($rc,$preview.Render(),$FW*4,0)
}
function New-SlimeInteractionMenu {
    $menu = [Windows.Controls.ContextMenu]::new()
    $menu.Placement = 'MousePoint'
    $menu.PlacementTarget = $img
    $menu.MinWidth = 208
    $menu.FontFamily = [Windows.Media.FontFamily]::new('Segoe UI')
    $menu.FontSize = 14
    $menu.Template = [Windows.Markup.XamlReader]::Parse(@'
<ControlTemplate xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" TargetType="ContextMenu">
  <Border CornerRadius="14" Background="#FFF8FF" BorderBrush="#BDA7D5" BorderThickness="1" Padding="6">
    <StackPanel IsItemsHost="True" KeyboardNavigation.DirectionalNavigation="Cycle"/>
  </Border>
</ControlTemplate>
'@)
    $rowTemplate = [Windows.Markup.XamlReader]::Parse(@'
<ControlTemplate xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" TargetType="MenuItem">
  <Border x:Name="row" Background="Transparent" CornerRadius="8" Padding="8,5">
    <StackPanel Orientation="Horizontal">
      <ContentPresenter ContentSource="Icon" Width="32" VerticalAlignment="Center"/>
      <ContentPresenter ContentSource="Header" VerticalAlignment="Center"/>
    </StackPanel>
  </Border>
  <ControlTemplate.Triggers>
    <Trigger Property="IsHighlighted" Value="True"><Setter TargetName="row" Property="Background" Value="#E9DDF5"/></Trigger>
    <Trigger Property="IsEnabled" Value="False"><Setter TargetName="row" Property="Opacity" Value="0.45"/></Trigger>
  </ControlTemplate.Triggers>
</ControlTemplate>
'@)
    foreach ($choice in @(
        @('🍎','Alimentar','food'), @('🎀','Trocar skin','wardrobe'), @('🌀','Liquidificador','blender'),
        @('✨','Surpresa mágica','magic'), @('🌱','Cantinho mágico','world'), @('⭐','Colher estrelas','stars'),
        @('▣','Prensa de gelatina','press'), @('◆','Pinball de mesa','pinball'), @('↟','Cama elástica','trampoline')
    )) {
        $item = [Windows.Controls.MenuItem]::new()
        $icon = [Windows.Controls.TextBlock]::new()
        $icon.FontFamily = [Windows.Media.FontFamily]::new('Segoe UI Emoji')
        $icon.FontSize = 17; $icon.Text = $choice[0]
        $item.Icon = $icon; $item.Header = $choice[1]; $item.Tag = $choice[2]
        $item.Foreground = Brush '#43344F'; $item.Template = $rowTemplate
        $item.Add_Click({
            param($sender,$eventArgs)
            switch ($sender.Tag) {
                'food' { if (-not $q.fruit) { Spawn-Fruit } else { Say 'Arraste a frutinha até mim!' 180 } }
                'wardrobe' { Open-Preferences }
                'blender' { if ($q.blenderOpen) { Hide-Blender } else { Show-Blender } }
                'magic' { Fantasy }
                'world' { Open-World }
                'stars' { Open-StarGame }
                { $_ -in 'press','pinball','trampoline' } { Toggle-SlimeToy $sender.Tag }
            }
        })
        [void]$menu.Items.Add($item)
    }
    return $menu
}
function Open-SlimeInteractionMenu {
    if (-not $q.interactionMenu) { $q.interactionMenu = New-SlimeInteractionMenu }
    foreach ($item in $q.interactionMenu.Items) {
        switch ($item.Tag) {
            'food' { $item.IsEnabled = $q.st -ne 'eat' }
            'blender' { $item.Header = if ($q.blenderOpen) {'Guardar liquidificador'} else {'Liquidificador'} }
            'magic' { $item.IsEnabled = $q.st -in 'idle','hop','wave','stretch','excited','look','kiss','dance','sleep' }
            { $_ -in 'press','pinball','trampoline' } {
                $item.Header=if ($q.toy -and $q.toy.kind -eq $item.Tag) {'Guardar '+$slimeToyNames[$item.Tag].ToLowerInvariant()} else {$slimeToyNames[$item.Tag]}
            }
        }
    }
    $q.interactionMenu.IsOpen = $true
}
function Open-Preferences {
    if ($q.preferences) { [void]$q.preferences.Activate(); return }
    $d = [Windows.Window]::new(); $d.Title = 'Meu Slime'; $d.Width = 685; $d.Height = 580
    $d.MinWidth=525; $d.MinHeight=430; $d.Background=Brush '#F5F0FA'
    $d.WindowStartupLocation = 'CenterScreen'; $d.ResizeMode = 'CanResize'
    $panel=[Windows.Controls.StackPanel]::new(); $panel.Margin=[Windows.Thickness]::new(12)
    $intro=[Windows.Controls.StackPanel]::new()
    [void]$intro.Children.Add((New-SlimeLabel 'Preferências' 23 '#312044' $true))
    [void]$intro.Children.Add((New-SlimeLabel "Nível $($q.lvl) · $([int]$q.xp) XP · Humor $([int]$q.mood)% · Fome $([int]$q.hunger)%" 13 '#5E4E70'))
    $introCard=New-SlimeCard $intro '#F4EBFA'; $introCard.Margin=[Windows.Thickness]::new(0,0,0,10)
    [void]$panel.Children.Add($introCard)
    $columns=[Windows.Controls.Grid]::new()
    $stacks=@(for ($i=0; $i -lt 2; $i++) {
        [void]$columns.ColumnDefinitions.Add([Windows.Controls.ColumnDefinition]::new())
        $stack=[Windows.Controls.StackPanel]::new()
        if ($i -eq 0) { $stack.Margin=[Windows.Thickness]::new(0,0,8,0) }
        [Windows.Controls.Grid]::SetColumn($stack,$i); [void]$columns.Children.Add($stack)
        $stack
    })
    [void]$panel.Children.Add($columns)
    $groups=@{}
    foreach ($detail in @(@('Perfil e tela',0),@('Acessibilidade',0),@('Som',0),@('Privacidade',1),@('Foco e pausas',1))) {
        $group=[Windows.Controls.StackPanel]::new()
        [void]$group.Children.Add((New-SlimeLabel $detail[0] 16 '#392856' $true))
        $card=New-SlimeCard $group
        $card.Margin=[Windows.Thickness]::new(0,0,0,8)
        [void]$stacks[$detail[1]].Children.Add($card); $groups[$detail[0]]=$group
    }
    $q.wardrobeUI=New-SlimeWardrobe
    foreach ($entry in @(
        @{label='Silêncio manual'; key='manualQuiet'},
        @{label='Reagir à janela ativa'; key='observeWindow'},
        @{label='Reagir à digitação'; key='observeTyping'},
        @{label='Reagir a cópias'; key='observeCopy'},
        @{label='Avisar sobre downloads'; key='observeDownloads'},
        @{label='Reduzir partículas e tremores'; key='reducedMotion'},
        @{label='Alto contraste'; key='highContrast'},
        @{label='Ficar no cantinho escolhido'; key='fixed'}
    )) {
        $check = [Windows.Controls.CheckBox]::new(); $check.Content = $entry.label; $check.Tag = $entry.key; $check.IsChecked = $q[$entry.key]
        $check.Margin=[Windows.Thickness]::new(0,7,0,3); $check.FontSize=13
        $check.Foreground=Brush '#392856'
        $check.Add_Click({
            param($sender,$eventArgs)
            $key = [string]$sender.Tag
            $q[$key] = [bool]$sender.IsChecked
            if ($key -eq 'observeWindow' -and -not $q.observeWindow) { $q.contextQuiet = $false; $q.ctx = ''; $q.glasses = 0; $q.snack = 0 }
            if ($key -eq 'observeCopy') { $q.clipSeq = 0 }
            if ($key -eq 'observeTyping') { $q.lastKey = -9999 }
            if ($key -eq 'observeDownloads') { $seen.Clear(); $q.seededDl = $false; if (-not $q.observeDownloads) { Stop-DownloadWatcher } }
            if ($key -eq 'highContrast') { Update-SlimeContrast }
            $menuQuiet.Checked = $q.manualQuiet
            Update-Silence
            try { Save-State } catch { [void][Windows.MessageBox]::Show('Não foi possível salvar a preferência.') }
        })
        $groupName=if ($entry.key -like 'observe*') {'Privacidade'} elseif ($entry.key -eq 'manualQuiet') {'Som'} elseif ($entry.key -eq 'fixed') {'Perfil e tela'} else {'Acessibilidade'}
        [void]$groups[$groupName].Children.Add($check)
    }
    foreach ($entry in @(
        @{label='Nome (até 32 caracteres)'; key='name'; values=$null},
        @{label='Personalidade'; key='personality'; values=@('carinhoso','curioso','sonolento')},
        @{label='Tamanho do texto'; key='fontSize'; values=@(12,16,20)},
        @{label='Escala do Slime'; key='scale'; values=@(1.5,2.0,2.5,3.0)},
        @{label='Duração dos balões'; key='speechDuration'; values=@(1.0,2.0,3.0)},
        @{label='Intensidade das brincadeiras'; key='gelIntensity'; values=$slimeIntensities},
        @{label='Volume de som'; key='soundVolume'; values=@(0,25,50,75,100)},
        @{label='Voz do liquidificador'; key='blendVoiceVolume'; values=@(0,25,50,75,100)},
        @{label='Efeitos do liquidificador'; key='blendEffectsVolume'; values=@(0,25,50,75,100)},
        @{label='Foco em minutos'; key='focusDefaultMinutes'; values=@(15,25,30,45,60)},
        @{label='Pausa em minutos'; key='pBreak'; values=@(3,5,10,15)},
        @{label='Ciclos por sessão'; key='cycleCount'; values=@(1,2,3,4,5,6,7,8)},
        @{label='Monitor'; key='monitorName'; values=@([Windows.Forms.Screen]::AllScreens | ForEach-Object {$_.DeviceName})}
    )) {
        $groupName=switch ($entry.key) {
            {$_ -in 'fontSize','speechDuration','gelIntensity'} {'Acessibilidade'}
            {$_ -in 'soundVolume','blendVoiceVolume','blendEffectsVolume'} {'Som'}
            {$_ -in 'focusDefaultMinutes','pBreak','cycleCount'} {'Foco e pausas'}
            default {'Perfil e tela'}
        }
        $label=New-SlimeLabel $entry.label 13 '#392856'
        $label.Margin=[Windows.Thickness]::new(0,8,0,3)
        [void]$groups[$groupName].Children.Add($label)
        if ($entry.key -eq 'name') {
            $control = [Windows.Controls.TextBox]::new(); $control.Text = $q.name; $control.MaxLength = 32
            $control.Add_LostFocus({
                param($sender,$eventArgs)
                $name=$sender.Text.Trim()
                if ($name -and $name -ne $q.name) {
                    $previous=$q.name; $q.name=$name
                    try { Save-State } catch { $q.name=$previous; $sender.Text=$previous; [void][Windows.MessageBox]::Show('Não foi possível salvar o nome.') }
                }
            })
        } else {
            $control = [Windows.Controls.ComboBox]::new(); $control.Tag = $entry.key
            $values=$entry.values
            if ($entry.key -in 'soundVolume','focusDefaultMinutes','pBreak' -and $q[$entry.key] -notin $values) {
                $values=@($values+$q[$entry.key] | Sort-Object -Unique)
            }
            foreach ($value in $values) { [void]$control.Items.Add($value) }
            if ($entry.key -eq 'scale') { $control.SelectedItem = [double]$S }
            elseif ($entry.key -eq 'gelIntensity') { $control.SelectedIndex=$q.gelIntensity }
            else { $control.SelectedItem = $q[$entry.key] }
            $control.Add_SelectionChanged({
                param($sender,$eventArgs)
                switch ($sender.Tag) {
                    'fontSize' { $q.fontSize = [int]$sender.SelectedItem; $bt.FontSize = $q.fontSize }
                    'personality' { $q.personality = [string]$sender.SelectedItem }
                    'scale' { Set-SlimeScale ([double]$sender.SelectedItem) }
                    'speechDuration' { $q.speechDuration=[double]$sender.SelectedItem }
                    'gelIntensity' { $q.gelIntensity=[int]$sender.SelectedIndex }
                    'soundVolume' { $q.soundVolume=[int]$sender.SelectedItem; Play-SlimeSound 660 }
                    'blendVoiceVolume' { $q.blendVoiceVolume=[int]$sender.SelectedItem }
                    'blendEffectsVolume' { $q.blendEffectsVolume=[int]$sender.SelectedItem }
                    'focusDefaultMinutes' { $q.focusDefaultMinutes=[int]$sender.SelectedItem }
                    'pBreak' { $q.pBreak=[int]$sender.SelectedItem }
                    'cycleCount' { $q.cycleCount=[int]$sender.SelectedItem }
                    'monitorName' { Move-SlimeMonitor ([string]$sender.SelectedItem) }
                }
                Update-WardrobePreview
                try { Save-State } catch { [void][Windows.MessageBox]::Show('Não foi possível salvar a preferência.') }
            })
        }
        $control.MinHeight=27; $control.FontSize=13; $control.BorderBrush=Brush '#CABBDD'
        [Windows.Automation.AutomationProperties]::SetName($control,$entry.label)
        [void]$groups[$groupName].Children.Add($control)
    }
    $tabs=[Windows.Controls.TabControl]::new(); $tabs.Margin=[Windows.Thickness]::new(14)
    foreach ($section in @(@('Guarda-roupa',$q.wardrobeUI.root),@('Preferências',$panel))) {
        $tab=[Windows.Controls.TabItem]::new(); $tab.Header=$section[0]
        $scroll=[Windows.Controls.ScrollViewer]::new(); $scroll.VerticalScrollBarVisibility='Auto'; $scroll.Content=$section[1]
        $tab.Content=$scroll; [void]$tabs.Items.Add($tab)
    }
    $q.wardrobeUI.tabs=$tabs
    $q.wardrobeUI.timer=[Windows.Threading.DispatcherTimer]::new()
    $q.wardrobeUI.timer.Interval=[TimeSpan]::FromMilliseconds(65)
    $q.wardrobeUI.timer.Add_Tick({
        if ($q.preferences.IsVisible -and $q.preferences.WindowState -ne 'Minimized' -and $q.wardrobeUI.tabs.SelectedIndex -eq 0) {
            Update-WardrobePreview
        }
    })
    $d.Add_Closed({ $q.wardrobeUI.timer.Stop(); $q.preferences=$null; $q.wardrobeUI=$null })
    $d.Add_KeyDown({ param($sender,$eventArgs) if ($eventArgs.Key -eq 'Escape') { $q.preferences.Close() } })
    $d.Content=$tabs; $q.preferences=$d
    Update-WardrobePreview; $d.Show(); $q.wardrobeUI.timer.Start()
}
function Refresh-Tasks {
    if (-not $q.taskList) { return }
    $q.taskList.Items.Clear()
    foreach ($task in @($q.tasks | Sort-Object completed, @{Expression={switch ($_.priority) {'Alta' {0} 'Normal' {1} default {2}}}})) {
        $row = [Windows.Controls.ListBoxItem]::new()
        $row.Content = $(if ($task.completed) {'✓'} else {'○'}) + ' · ' + $task.priority + ' · ' + $task.text
        $row.Tag = $task.id; [void]$q.taskList.Items.Add($row)
    }
}
function Open-Tasks {
    if ($q.taskWindow) { [void]$q.taskWindow.Activate(); return }
    $d = [Windows.Window]::new(); $d.Title = 'Tarefas do dia'; $d.Width = 490; $d.Height = 410; $d.WindowStartupLocation = 'CenterScreen'
    $panel = [Windows.Controls.DockPanel]::new(); $panel.Margin = [Windows.Thickness]::new(14)
    $top = [Windows.Controls.StackPanel]::new(); [Windows.Controls.DockPanel]::SetDock($top,'Top')
    $description = [Windows.Controls.TextBox]::new(); $description.ToolTip = 'Nova tarefa'; $description.Margin = [Windows.Thickness]::new(0,0,0,6)
    $priority = [Windows.Controls.ComboBox]::new(); foreach ($label in 'Alta','Normal','Baixa') { [void]$priority.Items.Add($label) }; $priority.SelectedIndex = 1
    $add = [Windows.Controls.Button]::new(); $add.Content = 'Adicionar tarefa'; $add.Margin = [Windows.Thickness]::new(0,6,0,6)
    $q.taskDescription = $description; $q.taskPriority = $priority
    $add.Add_Click({
        $text = $q.taskDescription.Text.Trim()
        if (-not $text) { return }
        $task = [pscustomobject]@{id=[guid]::NewGuid().ToString('N');text=$text;priority=[string]$q.taskPriority.SelectedItem;completed=$false;rewarded=$false;completedDay=''}
        [void]$q.tasks.Add($task)
        try { Save-State; $q.taskDescription.Clear(); Refresh-Tasks }
        catch { $q.tasks.Remove($task); [void][Windows.MessageBox]::Show('Não foi possível salvar a tarefa.') }
    })
    foreach ($control in @($description,$priority,$add)) { [void]$top.Children.Add($control) }
    [void]$panel.Children.Add($top)
    $toggle = [Windows.Controls.Button]::new(); $toggle.Content = 'Concluir / desfazer'; $toggle.Margin = [Windows.Thickness]::new(0,8,0,0)
    [Windows.Controls.DockPanel]::SetDock($toggle,'Bottom'); [void]$panel.Children.Add($toggle)
    $toggle.Add_Click({
        $selected = $q.taskList.SelectedItem
        if (-not $selected) { return }
        $task = $q.tasks | Where-Object {$_.id -eq $selected.Tag} | Select-Object -First 1
        $previous = @{completed=$task.completed; rewarded=$task.rewarded; completedDay=$task.completedDay; xp=$q.xp; level=$q.lvl}
        try {
            $task.completed = -not $task.completed
            $task.completedDay = if ($task.completed) {[DateTime]::Today.ToString('yyyyMMdd')} else {''}
            if ($task.completed -and -not $task.rewarded) { $task.rewarded = $true; $q.xp += 5; $q.lvl = Get-Lvl }
            Save-State
            if ($task.completed) { Say 'Uma tarefa concluída! Parabéns!' 180 1 }
            Refresh-Tasks
        } catch {
            $task.completed=$previous.completed; $task.rewarded=$previous.rewarded; $task.completedDay=$previous.completedDay; $q.xp=$previous.xp; $q.lvl=$previous.level
            [void][Windows.MessageBox]::Show('Não foi possível salvar a tarefa.')
        }
    })
    $list = [Windows.Controls.ListBox]::new(); $q.taskList = $list; [void]$panel.Children.Add($list)
    $d.Add_Closed({ $q.taskWindow=$null; $q.taskList=$null; $q.taskDescription=$null; $q.taskPriority=$null })
    $d.Content = $panel; $q.taskWindow = $d; Refresh-Tasks; $d.Show()
}
function Open-Notes {
    if ($q.notesWindow) { [void]$q.notesWindow.Activate(); return }
    $d = [Windows.Window]::new(); $d.Title = 'Caderno do Slime'; $d.Width = 620; $d.Height = 510; $d.WindowStartupLocation = 'CenterScreen'
    $panel = [Windows.Controls.DockPanel]::new(); $panel.Margin = [Windows.Thickness]::new(14)
    $search = [Windows.Controls.TextBox]::new(); $search.ToolTip = 'Buscar no caderno'; $search.Margin = [Windows.Thickness]::new(0,0,0,8)
    $q.notesSearch = $search; [Windows.Controls.DockPanel]::SetDock($search,'Top'); [void]$panel.Children.Add($search)
    $buttons = [Windows.Controls.WrapPanel]::new(); [Windows.Controls.DockPanel]::SetDock($buttons,'Bottom'); [void]$panel.Children.Add($buttons)
    $editor = [Windows.Controls.TextBox]::new(); $editor.AcceptsReturn = $true; $editor.TextWrapping = 'Wrap'; $editor.VerticalScrollBarVisibility = 'Auto'
    [void]$panel.Children.Add($editor)
    $editor.Text = if (Test-Path $notesFile) {[IO.File]::ReadAllText($notesFile)} else {''}
    $q.notesEditor = $editor
    $search.Add_TextChanged({
        $term = $q.notesSearch.Text
        if ($term) {
            $index = $q.notesEditor.Text.IndexOf($term,[StringComparison]::CurrentCultureIgnoreCase)
            if ($index -ge 0) { $q.notesEditor.Select($index,$term.Length); $q.notesEditor.ScrollToLine($q.notesEditor.GetLineIndexFromCharacterIndex($index)) }
        }
    })
    foreach ($action in 'Salvar','Exportar texto') {
        $button = [Windows.Controls.Button]::new(); $button.Content=$action; $button.Margin=[Windows.Thickness]::new(0,8,6,0); $button.Padding=[Windows.Thickness]::new(8)
        $button.Add_Click({
            param($sender,$eventArgs)
            try {
                if ($sender.Content -eq 'Salvar') { Write-SlimeFile $notesFile $q.notesEditor.Text }
                else {
                    $file = [Microsoft.Win32.SaveFileDialog]::new(); $file.Filter = 'Texto (*.txt)|*.txt'; $file.FileName = 'notas-slime.txt'
                    if ($file.ShowDialog() -eq $true) { [IO.File]::WriteAllText($file.FileName,$q.notesEditor.Text,[Text.UTF8Encoding]::new($true)) }
                }
            } catch { [void][Windows.MessageBox]::Show('Não foi possível gravar o caderno.') }
        })
        [void]$buttons.Children.Add($button)
    }
    $d.Add_Closed({ $q.notesWindow=$null; $q.notesSearch=$null; $q.notesEditor=$null })
    $d.Content=$panel; $q.notesWindow=$d; $d.Show()
}
function Invoke-SlimeCommand([string]$text) {
    $q.commandSpeech = $true
    try { Run-Cmd $text }
    catch { Say 'Não consegui executar o comando. Confira os dados e tente novamente.' 240 }
    finally { $q.commandSpeech = $false }
}
function Run-Cmd($t) {
  $t = $t.Trim(); if (-not $t) { return }
  if ($t -match '^(\d+)\s*(min|m|h)?\s+(.+)$') { $n = [double]$Matches[1]; if ($Matches[2] -eq 'h') { $n *= 60 }; if ($n -lt 1 -or $n -gt 525600) { Say 'Escolha de 1 minuto a 1 ano.' 200; return }; Add-Rem ([DateTime]::Now.AddMinutes($n)) $Matches[3]; Say ('Combinado! Te aviso em ' + $n + ' min.') 140 }
  elseif ($t -match '^(\d{1,2}):(\d{2})\s+(.+)$') { if ([int]$Matches[1] -gt 23 -or [int]$Matches[2] -gt 59) { Say 'Use um horário válido, de 00:00 a 23:59.' 220; return }; $dt = [DateTime]::Today.AddHours([int]$Matches[1]).AddMinutes([int]$Matches[2]); $day = 'hoje'; if ($dt -le [DateTime]::Now) { $dt = $dt.AddDays(1); $day = 'amanhã' }; Add-Rem $dt $Matches[3]; Say ('Anotado! Te aviso ' + $day + ' às ' + $dt.ToString('HH:mm')+'.') 220 }
  elseif ($t -match '^anota\w*:?\s+(.+)$') {
    $line = (Get-Date -Format 'dd/MM HH:mm') + ' ' + $Matches[1]
    $previous = if (Test-Path $notesFile) {[IO.File]::ReadAllText($notesFile)} else {''}
    $updated = if ($previous) {$previous.TrimEnd("`r","`n") + [Environment]::NewLine + $line} else {$line}
    Write-SlimeFile $notesFile $updated
    if ($q.notesEditor) { $q.notesEditor.Text = $q.notesEditor.Text.TrimEnd("`r","`n") + [Environment]::NewLine + $line }
    Say 'Anotei no papiro!' 120; Emo ([string][char]0x270E) '#FFD84A' 90
  }
  elseif ($t -match '^notas$') { Open-Notes }
  elseif ($t -match '^tarefas$') { Open-Tasks }
  elseif ($t -match '^(casa|cantinho|mochila|jardim|album)$') { Open-World }
  elseif ($t -match '^estrelas$') { Open-StarGame }
  elseif ($t -match '^liquidificador(?:\s+(on|off))?$') { if ($Matches[1] -eq 'off' -or (-not $Matches[1] -and $q.blenderOpen)) { Hide-Blender } else { Show-Blender } }
  elseif ($t -eq 'soltar' -and $q.st -eq 'blend') { Press-BlenderButton }
  elseif ($t -eq 'soltar' -and $q.st -eq 'toy') { Complete-SlimeToy }
  elseif ($t -match '^(prensa|pinball|cama(?: el[aá]stica)?)$') {
    $kind=if ($t -eq 'prensa') {'press'} elseif ($t -eq 'pinball') {'pinball'} else {'trampoline'}
    Toggle-SlimeToy $kind
  }
  elseif ($t -eq 'guardar brinquedo') { Close-SlimeToy }
  elseif ($t -match '^intensidade\s+(suave|padr[aã]o|ca[oó]tico)$') {
    $q.gelIntensity=if ($Matches[1] -eq 'suave') {0} elseif ($Matches[1] -like 'padr*') {1} else {2}
    Save-State; Say ("Intensidade: "+$slimeIntensities[$q.gelIntensity]) 105
  }
  elseif ($t -match '^(comida|fruta)$') { if (-not $q.fruit -and $q.st -ne 'eat') { Spawn-Fruit } }
  elseif ($t -match '^resumo\s+(on|off)$') { $q.world.summaryEnabled = $Matches[1] -eq 'on'; Save-State; Say 'Preferência do resumo salva.' 180 }
  elseif ($t -match '^expediente\s+(\d{1,2})$') { $hour=[int]$Matches[1]; if ($hour -gt 23) { Say 'Escolha uma hora de 0 a 23.' 160; return }; $q.world.endHour=$hour; Save-State; Say 'Horário atualizado.' 180 }
  elseif ($t -match '^(lembretes|agenda)$') { Open-Agenda }
  elseif ($t -match '^(pomodoro|foco)(\s+(\d+))?$') { $m = $(if ($Matches[3]) { [double]$Matches[3] } else { $q.focusDefaultMinutes }); if ($m -lt 1 -or $m -gt 1440) { Say 'Escolha de 1 a 1440 minutos.' 200; return }; $q.pomo = 'work'; $q.pWorkMinutes = [int]$m; $q.cycleLeft=$q.cycleCount; $q.pEnd = [DateTime]::Now.AddMinutes($m); Update-Silence; Set-State 'focus'; Save-State; Say ('Foco por ' + $m + ' min! Fico quietinho.') 200 }
  elseif ($t -match '^(parar|cancelar)$') { $q.pomo = ''; Update-Silence; Save-State; Say 'Ok, parei o pomodoro.' 120 }
  elseif ($t -match '^foco por meia hora$') { Run-Cmd 'foco 30' }
  elseif ($t -match '^pausar$' -and $q.pomo -in 'work','break') { $q.pRemaining = [math]::Max([long]0,($q.pEnd-[DateTime]::Now).Ticks); $q.pPrevious = $q.pomo; $q.pomo = 'paused'; Update-Silence; Save-State; Say 'Pausado.' 180 }
  elseif ($t -match '^retomar$' -and $q.pomo -eq 'paused') { $q.pomo = $q.pPrevious; $q.pEnd = [DateTime]::Now.AddTicks($q.pRemaining); Update-Silence; Save-State; Say 'Vamos continuar!' 180 }
  elseif ($t -match '^tempo$') { $focus=Get-SlimeFocusStatus; Say $(if ($focus) {"$($focus.title) · $($focus.time) restantes"} else {'Nenhuma sessão de foco em andamento.'}) 250 }
  elseif ($t -match '^pausa\s+(\d+)$') { $minutes = [double]$Matches[1]; if ($minutes -lt 1 -or $minutes -gt 1440) { Say 'Escolha de 1 a 1440 minutos.' 160; return }; $q.pBreak = [int]$minutes; Save-State; Say 'Duração da pausa salva.' 160 }
  elseif ($t -match '^ciclos\s+([1-8])$') { $q.cycleCount=[int]$Matches[1]; Save-State; Say 'Quantidade de ciclos salva.' 160 }
  elseif ($t -match '^(?:me lembra de |me lembra )?amanh[ãa] [àa]s (\d{1,2})(?:h|:(\d{2}))\s+(.+)$') { $hour=[int]$Matches[1]; $minute=if ($Matches[2]) {[int]$Matches[2]} else {0}; if ($hour -gt 23 -or $minute -gt 59) { Say 'Horário inválido.' 160; return }; Add-Rem ([DateTime]::Today.AddDays(1).AddHours($hour).AddMinutes($minute)) $Matches[3]; Say 'Combinado, amanhã!' 180 }
  elseif ($t -match '^me lembra amanh[ãa]$') { Say 'Qual horário e o que devo lembrar? Digite amanhã às 19h estudar.' 320 }
  elseif ($t -match '^(agua|\u00e1gua)\s+(\d+)$') { $m = [double]$Matches[2]; if ($m -gt 525600) { Say 'Intervalo muito longo.' 160; return }; $q.waterMin = [int]$m; $q.waterAt = $(if ($q.waterMin -gt 0) { [DateTime]::Now.AddMinutes($q.waterMin) } else { [DateTime]::MaxValue }); Save-State; Say ('Combinado, a cada ' + $q.waterMin + ' min!') 120 }
  elseif ($t -match '^postura\s+(\d+)$') { $m = [double]$Matches[1]; if ($m -gt 525600) { Say 'Intervalo muito longo.' 160; return }; $q.postMin = [int]$m; $q.postAt = $(if ($q.postMin -gt 0) { [DateTime]::Now.AddMinutes($q.postMin) } else { [DateTime]::MaxValue }); Save-State; Say 'Combinado!' 120 }
  elseif ($t -match '^anivers\w*\s+(\d{1,2})/(\d{1,2})$') { $day = [int]$Matches[1]; $month = [int]$Matches[2]; if ($month -lt 1 -or $month -gt 12 -or $day -lt 1 -or $day -gt [DateTime]::DaysInMonth(2000,$month)) { Say 'Essa data não existe. Use dia/mês.' 200; return }; $q.bday = ('{0:00}/{1:00}' -f $day,$month); Save-State; Say 'Anotado! Não vou esquecer o seu aniversário!' 160 }
  elseif ($t -match '^silencio\s+(on|off)$') { $q.manualQuiet = ($Matches[1] -eq 'on'); $menuQuiet.Checked = $q.manualQuiet; Update-Silence; Save-State; Say $(if ($q.manualQuiet) {'Modo silencioso ativado.'} else {'Silêncio manual desativado.'}) 180 }
  elseif ($t -match '^(meu slime|configuracoes|preferencias)$') { Open-Preferences }
  elseif ($t -match '^privacidade\s+(janela|digitacao|copia|downloads)\s+(on|off)$') {
    $setting = @{janela='observeWindow';digitacao='observeTyping';copia='observeCopy';downloads='observeDownloads'}[$Matches[1]]
    $q[$setting] = ($Matches[2] -eq 'on')
    if ($setting -eq 'observeWindow' -and -not $q.observeWindow) { $q.contextQuiet = $false; $q.ctx = ''; $q.glasses = 0; $q.snack = 0; Update-Silence }
    if ($setting -eq 'observeTyping') { $q.lastKey = -9999 }
    if ($setting -eq 'observeCopy') { $q.clipSeq = 0 }
    if ($setting -eq 'observeDownloads') { $seen.Clear(); $q.seededDl = $false; if (-not $q.observeDownloads) { Stop-DownloadWatcher } }
    Save-State; Say 'Preferência salva.' 180
  }
  elseif ($t -match '^nome\s+(.{1,32})$') { $q.name = $Matches[1]; Save-State; Say ('Agora me chamo ' + $q.name + '!') 180 }
  elseif ($t -match '^personalidade\s+(carinhoso|curioso|sonolento)$') { $q.personality = $Matches[1]; Save-State; Say 'Vou experimentar esse jeitinho!' 180 }
  elseif ($t -match '^cor\s+(verde|azul|roxo|rosa|amarelo)$') { $q.baseHue = @{verde=0;azul=1;roxo=2;rosa=3;amarelo=4}[$Matches[1]]; $q.hue = $q.baseHue; $q.hueUntil = 0; Save-State; Say 'Gostou da minha cor?' 180 }
  elseif ($t -match '^texto\s+(12|16|20)$') { $q.fontSize = [int]$Matches[1]; $bt.FontSize = $q.fontSize; Save-State; Say 'Tamanho do texto atualizado.' 180 }
  elseif ($t -match '^movimento\s+(reduzido|normal)$') { $q.reducedMotion = ($Matches[1] -eq 'reduzido'); Save-State; Say 'Preferência de movimento salva.' 180 }
  elseif ($t -match '^tamanho\s+(pequeno|normal|grande|gigante)$') { Set-SlimeScale (@{pequeno=1.5;normal=2;grande=2.5;gigante=3}[$Matches[1]]); Save-State; Say 'Tamanho ajustado!' 160 }
  elseif ($t -match '^contraste\s+(on|off)$') { $q.highContrast=$Matches[1] -eq 'on'; Update-SlimeContrast; Save-State; Say 'Contraste atualizado.' 180 }
  elseif ($t -match '^balao\s+(1|2|3)$') { $q.speechDuration=[double]$Matches[1]; Save-State; Say 'Duração atualizada.' 180 }
  elseif ($t -match '^som\s+(\d{1,3})$') { if ([int]$Matches[1] -gt 100) { Say 'Escolha de 0 a 100.' 160; return }; $q.soundVolume=[int]$Matches[1]; Save-State; Play-SlimeSound 660; Say 'Volume atualizado.' 180 }
  elseif ($t -match '^fixar\s+(on|off)$') { $q.fixed=$Matches[1] -eq 'on'; Save-State; Say 'Posição atualizada.' 180 }
  elseif ($t -match '^memorias\s+limpar$') { $q.fruitMemory=@(0,0,0,0); $q.playMemory=@(0,0); $q.blenderFear=$false; Save-State; Say 'Memórias de preferências limpas.' 180 }
  elseif ($t -match '^memorias$') { $fruit=@('maçã','laranja','uva','pera')[[array]::IndexOf($q.fruitMemory,[int]($q.fruitMemory | Measure-Object -Maximum).Maximum)]; $n=($q.fruitMemory | Measure-Object -Sum).Sum; $games=($q.playMemory | Measure-Object -Sum).Sum; $play=if ($q.playMemory[0] -ge $q.playMemory[1]) {'pular'} else {'carinho'}; Say ("Fruta favorita: $(if ($n) {$fruit} else {'a descobrir'}). Brincadeira: $(if ($games) {$play} else {'a descobrir'}).") 280 }
  elseif ($t -match '^monitor\s+(\d+)$') { $screens=[Windows.Forms.Screen]::AllScreens; $index=[int]$Matches[1]-1; if ($index -lt 0 -or $index -ge $screens.Count) { Say 'Monitor indisponível.' 180; return }; Move-SlimeMonitor $screens[$index].DeviceName; Save-State }
  elseif ($t -match '^acessorio\s+(nenhum|laco|coroa)$') { $q.accessory = @{nenhum=0;laco=1;coroa=2}[$Matches[1]]; Save-State; Say 'Adorei o visual!' 160 }
  elseif ($t -match '^chapeu\s+(automatico|nenhum|sono|natal|abobora|festa|palha|inverno|flores|folha)$') { $q.hatChoice=@{automatico=-1;nenhum=0;sono=1;natal=2;abobora=3;festa=4;palha=5;inverno=6;flores=7;folha=8}[$Matches[1]]; Update-WardrobePreview; Save-State; Say 'Chapéu escolhido!' 160 }
  elseif ($t -match '^forma\s+(normal|mago|fada|dragao|unicornio|fantasma|cogumelo)$') {
    $form = @{normal=0;mago=1;fada=2;dragao=3;unicornio=4;fantasma=5;cogumelo=6}[$Matches[1]]
    if ($form -ge $q.lvl) { Say 'Essa forma ainda está bloqueada. Consulte o grimório.' 200; return }
    if ($q.drag -or $q.st -in 'fall','wall','ceil','eat','portal','morph') { Say 'Espere eu terminar esta brincadeira.' 180; return }
    $q.mform = $form; Set-State 'morph'
  }
  elseif ($t -match '^grimorio$') { $forms = @('Mago (20 XP)','Fada (60 XP)','Dragãozinho (130 XP)','Unicórnio (250 XP)','Fantasma (400 XP)','Cogumelo (600 XP)'); $lines = for ($i=0; $i -lt $forms.Count; $i++) { $(if ($q.lvl -ge ($i+2)) {'✓ '} else {'🔒 '}) + $forms[$i] }; Say ($lines -join "`n") 600 }
  elseif ($t -match '^xp\s+(\d+)$') { $q.xp = [double]$Matches[1]; $q.lvl = Get-Lvl; Save-State; Say ('Nível ' + $q.lvl + '!') 120 }
  elseif ($t -match '^clima\s+(on|off)$') { $q.weather = ($Matches[1] -eq 'on'); Save-State; Say 'Combinado!' 100 }
  elseif ($t -match '^(nivel|n.vel|status)$') { Say ('Nível ' + $q.lvl + ' (' + [int]$q.xp + ' xp) | humor ' + [int]$q.mood + ' | fome ' + [int]$q.hunger) 300 }
  else { Say ('N'+[char]0xE3+'o entendi... Tente: 15 reuni'+[char]0xE3+'o | 14:30 ligar | anota pão | pomodoro | notas | lembretes | agua 30 | postura 60') 400 } }
function Open-Ask {
  if ($q.asking) { return }; $q.asking = $true
  $d = [Windows.Window]::new(); $d.Title = 'Assistente'; $d.Width = 400; $d.Height = 170; $d.Topmost = $true; $d.WindowStyle = 'ToolWindow'; $d.ResizeMode = 'NoResize'; $d.ShowInTaskbar = $false
  $d.WindowStartupLocation='Manual'
  $localX=Clamp ($q.x-200) 10 ([math]::Max(10,$sw-420))
  $localY=[math]::Max(10,$gy0-$q.h-280)
  $desktopPoint=$win.PointToScreen([Windows.Point]::new($localX,$localY))
  $d.Add_SourceInitialized({
    $dialogHandle=[Windows.Interop.WindowInteropHelper]::new($d).Handle
    [void][W]::SetWindowPos($dialogHandle,[IntPtr]::Zero,[int]$desktopPoint.X,[int]$desktopPoint.Y,0,0,0x15)
  }.GetNewClosure())
  $sp = [Windows.Controls.StackPanel]::new(); $sp.Margin = [Windows.Thickness]::new(10)
  $hint = [Windows.Controls.TextBlock]::new(); $hint.Text = 'Ex.: 15 reuni'+[char]0xE3+'o  |  14:30 ligar  |  anota comprar p'+[char]0xE3+'o  |  pomodoro  |  notas  |  lembretes  |  agua 30  |  postura 60  |  nivel  |  aniversario 15/03'; $hint.TextWrapping = 'Wrap'; $hint.FontSize = 11; $hint.Margin = [Windows.Thickness]::new(0,0,0,6)
  $tb = [Windows.Controls.TextBox]::new(); $tb.FontSize = 14
  [void]$sp.Children.Add($hint); [void]$sp.Children.Add($tb); $d.Content = $sp; $q.dlg = $d; $q.dtb = $tb
  $tb.Add_KeyDown({ param($snd, $ev) if ($ev.Key -eq 'Return') { $tx = $snd.Text; $q.dlg.Close(); Invoke-SlimeCommand $tx } elseif ($ev.Key -eq 'Escape') { $q.dlg.Close() } })
  $d.Add_Closed({ $q.asking = $false })
  $d.Show(); [void]$d.Activate(); [void]$tb.Focus() }
function Check-Window {
  $h = [W]::GetForegroundWindow(); if ($h -eq [IntPtr]::Zero -or $q.asking -or ($q.agenda -and $q.agenda.IsActive)) { return }
  $sb = New-Object System.Text.StringBuilder 256; [void][W]::GetWindowText($h, $sb, 256); $title = $sb.ToString()
  $sc = New-Object System.Text.StringBuilder 64; [void][W]::GetClassName($h, $sc, 64); $cls = $sc.ToString()
  $p0 = [uint32]0; [void][W]::GetWindowThreadProcessId($h, [ref]$p0); $pn = ''; try { $pn = [Diagnostics.Process]::GetProcessById($p0).ProcessName.ToLower() } catch {}
  $ctx = ''
  if ($pn -eq 'excel' -or $title -match 'Google Sheets|Planilhas') { $ctx = 'sheet' }
  elseif ($pn -in 'vlc','wmplayer' -or $title -match 'YouTube|Netflix|Prime Video|Disney|Twitch|HBO') { $ctx = 'video' }
  elseif ($pn -in 'zoom','teams','ms-teams' -or $title -match 'Meet -|Zoom Meeting|Microsoft Teams') { $ctx = 'meet' }
  elseif ($pn -in 'code','devenv','idea64','pycharm64','windowsterminal','wt','cmd') { $ctx = 'code' }
  elseif ($pn -eq 'winword') { $ctx = 'doc' }
  if ($cls -eq '#32770' -and $title -match 'erro|error|falha|failed' -and $h -ne $q.lastErrWin) { $q.lastErrWin = $h; Say ('Eita! Deu erro a'+[char]0xED+'...') 160; Mood (-1)
    if ($q.h -lt 2 -and $q.st -in 'idle','hop','wave','stretch','look','kiss','dance') { Set-State 'startle' } }
  if ($ctx -ne $q.ctx) { $q.ctx = $ctx; $q.glasses = [int]($ctx -eq 'sheet'); $q.snack = [int]($ctx -eq 'video'); $q.contextQuiet = ($ctx -in 'video','meet'); Update-Silence
    if ($ctx -and (-not $q.ctxAt.ContainsKey($ctx) -or ($q.fr - $q.ctxAt[$ctx]) -gt 10800)) { $q.ctxAt[$ctx] = $q.fr
      Say (@{ sheet='Planilha? Eu ajudo a contar!'; video='Sess'+[char]0xE3+'o pipoca! Shh...'; meet='Reuni'+[char]0xE3+'o! Vou ficar quietinho...'; code='Programando? Eu tor'+[char]0xE7+'o por voc'+[char]0xEA+'!'; doc='Escrevendo? Capricha!' }[$ctx]) 160 } } }
function Check-Battery {
  $pw = [Windows.Forms.SystemInformation]::PowerStatus; if ([int]$pw.BatteryChargeStatus -band 128) { return }
  $pct = [int]($pw.BatteryLifePercent*100); $on = ($pw.PowerLineStatus -eq 'Online')
  if (-not $on -and $pct -le 20 -and ($q.fr - $q.batAt) -gt 36000) { $q.batAt = $q.fr; Queue-Alert ('Bateria em ' + $pct + '%... preciso de energia!') 'weak' }
  if ($on -and $q.wasOff -and $pct -lt 95) { Queue-Alert 'Energia! Obrigado~' 'cheer' }
  $q.wasOff = -not $on }
function Check-Downloads {
  if (-not (Test-Path $dlDir)) { return }
  $new = @(); $current = New-Object 'System.Collections.Generic.HashSet[string]'
  foreach ($fi in ([IO.DirectoryInfo]$dlDir).EnumerateFiles()) {
    if ($fi.Extension -in '.crdownload','.part','.tmp','.download','.opdownload') { continue }
    $identity = $fi.Name + '|' + $fi.CreationTimeUtc.Ticks
    [void]$current.Add($identity)
    if (-not $seen.Contains($identity)) { $new += $fi.Name }
  }
  $seen.Clear(); $seen.UnionWith($current)
  if ($q.seededDl -and $new.Count -gt 0) { Queue-Alert $(if ($new.Count -gt 1) { [string]$new.Count + ' downloads prontos!' } else { 'Download pronto: ' + $(if ($new[0].Length -gt 30) { $new[0].Substring(0,30) + '...' } else { $new[0] }) }) 'cheer' }
  $q.seededDl = $true }
function LevelUp($level) { $nm = @('','','Mago','Fada','Dragãozinho','Unicórnio','Fantasma','Cogumelo')[[math]::Min(7,$level)]; Say ('Subi para o nível ' + $level + '! Nova forma: ' + $nm) 450 1; Play-SlimeSound 880; $q.announcedLevel = $level; Save-State }
function Get-Special($n) { $md = $n.Month*100 + $n.Day
  if ($q.bday -and ('{0:00}/{1:00}' -f $n.Day, $n.Month) -eq $q.bday) { return 'aniv' }
  if ($md -ge 1220 -and $md -le 1226) { return 'natal' }
  if ($md -eq 1231 -or $md -eq 101) { return 'anonovo' }
  if ($md -ge 1025 -and $md -le 1031) { return 'halloween' }
  if ($md -eq 612) { return 'namorados' }
  return '' }
function Spawn-Fruit {
    $q.fruit = $true; $q.fx = 80 + $rnd.NextDouble()*[math]::Max(0,($sw - 160)); $q.fy = $gy0 - 14
    $q.fruitColor = $rnd.Next(4)
    $maximum = ($q.fruitMemory | Measure-Object -Maximum).Maximum
    if ($maximum -ge 3 -and $rnd.Next(100) -lt 60) { $q.fruitColor = [array]::IndexOf($q.fruitMemory,[int]$maximum) }
    Set-SlimeFruitBite 0
    $fsc.ScaleX = 1.0; $fsc.ScaleY = 1.0; Start-FruitFall (-14)
    if ($q.reducedMotion) { $q.fy=$gy0-14; $q.fruitFalling=$false }
    Say 'Olha a frutinha! Arraste até mim!' 240
}
function Tick-Assistant {
  $now = [DateTime]::Now; $h = $now.Hour; $key = $now.ToString('yyyyMMdd')
  Move-SlimeMonitor $q.monitorName
  if ($q.hiddenUntil -ne [DateTime]::MinValue -and $q.hiddenUntil -le $now) { Show-Slime }
  if ($q.observeWindow) { try { Check-Window } catch {} }
  if ($activateEvent.WaitOne(0)) { Open-Agenda }
  $before = @(Get-SlimePending $rem).Count
  Update-SlimeReminders $rem $now $remFile
  $pending = @(Get-SlimePending $rem)
  if ($pending.Count -ne $before) { Refresh-Agenda }
  $tray.Text = "Slime · $($pending.Count) lembrete(s) pendente(s)"
  if (-not $q.quiet -and ($q.fr -gt $q.sayUntil -or $q.speechPriority -lt 2)) {
    $unannounced = @($pending | Where-Object { -not $_.announced })
    if ($unannounced.Count -gt 0) {
      $message = if ($pending.Count -eq 1) { 'Lembrete: ' + $pending[0].text } else { $pending.Count.ToString() + ' lembretes pendentes!' }
      Say ($message + ' Abra a agenda para concluir ou adiar.') 700 2
      foreach ($item in $unannounced) { $item.announced = $true }
      Emo '!' '#FF5C7A' 100
    }
  }
  if (-not $q.quiet -and $q.fr -gt $q.sayUntil -and $q.announcedLevel -lt $q.lvl) { LevelUp ($q.announcedLevel + 1) }
  if (-not $q.greeted -and $q.fr -gt 240) { $q.greeted = $true; Queue-Alert ($(if ($h -lt 5 -or $h -ge 18) { 'Boa noite!' } elseif ($h -lt 12) { 'Bom dia!' } else { 'Boa tarde!' }) + ' (Bot'+[char]0xE3+'o do meio em mim ou Ctrl+Alt+L: lembretes e mais)') 'cheer' }
  if ($h -eq 12 -and -not $done.ContainsKey('l' + $key)) { $done['l' + $key] = 1; Queue-Alert ('Hora do almo'+[char]0xE7+'o! J'+[char]0xE1+' comeu?') 'cheer' }
  if ($q.world.summaryEnabled -and $h -ge $q.world.endHour -and $q.world.lastSummary -ne $key -and -not $q.quiet -and $q.fr -gt $q.sayUntil) {
    $completed = @($q.tasks | Where-Object {$_.completed -and $_.completedDay -eq $key}).Count
    $focusMinutes = if ($q.world.focusDay -eq $key) {$q.world.focusMinutes} else {0}
    Say ("Fim do expediente! $completed tarefa(s), $focusMinutes min de foco e $($pending.Count) lembrete(s) pendente(s).") 600 1
    $q.world.lastSummary=$key; Save-State
  }
  $sp = Get-Special $now; $mo = $now.Month; $q.special = $sp
  $q.cap = $(if ($sp -eq 'natal') { 2 } elseif ($sp -eq 'halloween') { 3 } elseif ($sp -in 'aniv','anonovo') { 4 } elseif ($h -ge 22 -or $h -lt 5) { 1 } elseif ($mo -in 12,1,2) { 5 } elseif ($mo -in 3,4,5) { 8 } elseif ($mo -in 6,7,8) { 6 } else { 7 })
  $q.amb = $(if (-not $q.weather) { '' } elseif ($sp -eq 'natal' -or $mo -in 6,7,8) { 'snow' } elseif ($mo -in 3,4,5) { 'leaf' } elseif ($mo -in 9,10,11) { 'petal' } else { '' })
  if ($sp -and -not $done.ContainsKey($sp + $now.Year)) { $done[$sp + $now.Year] = 1; Queue-Alert (@{ natal='Feliz Natal!'; anonovo='Feliz Ano Novo!'; halloween='Buuu! Doces ou travessuras?'; namorados='Feliz Dia dos Namorados!'; aniv='Parabéns! Hoje é o seu dia!' }[$sp]) 'cheer' }
  $q.hunger = Clamp (($now - $q.fedAt).TotalMinutes/3) 0 100
  $canAskForFood = -not $q.quiet -and $q.st -notin 'eat','nest','sleep','wake'
  if ($q.hunger -ge 60 -and $canAskForFood -and -not $q.fruit -and -not $q.fdrag) { Spawn-Fruit }
  if ($q.hunger -ge 60 -and $canAskForFood -and ($q.fr - $q.growlAt) -gt 18000) { $q.growlAt = $q.fr; Say 'Grrr... barriguinha roncando!' 160; $q.shake = 10 }
  if ($q.hunger -ge 80) { $q.mood = Clamp ($q.mood - 0.1) 0 100 }
  $dk = $now.ToString('yyyyMMdd'); if ($q.lastDay -ne $dk) { if ($q.lastDay) { Queue-Alert 'Que bom te ver de novo! Guardei uma surpresa pra você.' 'cheer' }; $q.lastDay = $dk; Add-Experience 8; Save-State }
  if ($now -ge $q.nextSave) { Save-State; $q.nextSave = $now.AddMinutes(1) }
  if ($now -ge $q.waterAt) { $q.waterAt = $now.AddMinutes($(if ($q.quiet) { 5 } else { $q.waterMin })); if (-not $q.quiet) { Queue-Alert ('Hora de beber '+[char]0xE1+'gua!') 'water' } }
  if ($now -ge $q.postAt) { $q.postAt = $now.AddMinutes($(if ($q.quiet) { 5 } else { $q.postMin })); if (-not $q.quiet) { Queue-Alert 'Alongue as costas e relaxe os ombros!' 'stretch' } }
  if ($q.pomo -eq 'work' -and $now -ge $q.pEnd) {
    $q.pomo='break'; $q.cycleLeft=[math]::Max(0,$q.cycleLeft-1); $q.pEnd=$now.AddMinutes($q.pBreak)
    Add-WorldFocus $q.pWorkMinutes; Update-Silence; Save-State
    if ($q.st -eq 'focus') { Set-State 'stretch' }
    Queue-Alert "Pausa de $($q.pBreak) min. Alongue as costas e beba água." 'stretch'
  }
  elseif ($q.pomo -eq 'break' -and $now -ge $q.pEnd) {
    if ($q.cycleLeft -gt 0) { $q.pomo='work'; $q.pEnd=$now.AddMinutes($q.pWorkMinutes); Update-Silence; Set-State 'focus' }
    else { $q.pomo=''; Update-Silence; Queue-Alert 'Acabou a pausa! Bora de novo?' 'bell' }
    Save-State
  }
  if ($q.observeCopy) { $cs = [W]::GetClipboardSequenceNumber(); if ($cs -ne $q.clipSeq) { if (-not $q.quiet -and $q.clipSeq -ne 0 -and ($q.fr - $q.clipAt) -gt 1200) { $q.clipAt = $q.fr; Say (@('Guardei no ba'+[char]0xFA+'!','Copiado! Tudo guardadinho~')[$rnd.Next(2)]) 90; Emo ([string][char]0x2726) '#FFD84A' 60 }; $q.clipSeq = $cs } }
  if ($now -ge $q.nextBattery) { $q.nextBattery = $now.AddSeconds(10); try { Check-Battery } catch {} }
  $downloadsChanged=Update-DownloadWatcher
  if ($q.observeDownloads -and ($downloadsChanged -or $now -ge $q.nextDownloads)) {
      $q.nextDownloads=$now.AddSeconds($(if ($q.downloadWatcher) {30} else {5}))
      try { Check-Downloads } catch {}
  }
  Update-SlimeFocusBadge
  Refresh-World }
function Next-State {
  if ($q.pomo -eq 'work') { Set-State 'focus'; return }
  if ($q.quiet -or $q.fixed) { Set-State 'idle'; return }
  $r = $rnd.Next(100)
  if ($q.personality -eq 'sonolento' -and $r -lt 35) { Set-State 'yawn'; return }
  if ($q.personality -eq 'carinhoso' -and $r -lt 35) { Set-State ('wave','kiss')[$rnd.Next(2)]; return }
  if ($r -lt 20) { Set-State 'hop' } elseif ($r -lt 26) { Set-State 'idle' } elseif ($r -lt 33) { Set-State 'wave' }
  elseif ($r -lt 39) { Set-State 'stretch' } elseif ($r -lt 45) { Set-State 'excited' } elseif ($r -lt 52) { Set-State 'look' }
  elseif ($r -lt 56) { Set-State 'kiss' } elseif ($r -lt 59) { Set-State 'sneeze' } elseif ($r -lt 67) { Set-State 'dance' }
  elseif ($r -lt 73) { Set-State 'inflate' } else { Fantasy } }
Set-State 'fall'; $q.vh = -2.0

$timer = [Windows.Threading.DispatcherTimer]::new(); $timer.Interval = [TimeSpan]::FromMilliseconds(16)
$timer.Add_Tick({ try {
  $hk = (([W]::GetAsyncKeyState(0x11) -band 0x8000) -ne 0) -and (([W]::GetAsyncKeyState(0x12) -band 0x8000) -ne 0) -and (([W]::GetAsyncKeyState(0x4C) -band 0x8000) -ne 0)
  $hkc=$hk -and -not $q.phk; $q.phk=$hk
  if ($cv.Visibility -eq 'Collapsed') { if ($hkc) { Open-Ask }; return }
  $q.fr++; $q.t++; $fr = $q.fr
  # --- entradas
  $pt=[W+PT]::new(); [void][W]::GetCursorPos([ref]$pt)
  $m = $win.PointFromScreen([Windows.Point]::new($pt.X,$pt.Y)); $mx = $m.X; $my = $m.Y
  $simDown = $null
  if ($env:MASCOTE_SIM) { if ($null -eq $q.simT -and $fr -ge 220 -and $q.st -eq 'idle' -and $q.h -lt 1) { $q.simT = $fr }; $f2 = if ($null -eq $q.simT) { -1 } else { $fr - $q.simT }
    if ($f2 -lt 0) { $q.sx0 = $q.x; $q.sy0 = $gy0 - $q.h - 20; $mx = -500.0; $my = -500.0; $simDown = $false }
    elseif ($f2 -le $(if ($env:MASCOTE_SIM -like 'throw*') { 14 } else { 30 })) { if ($f2 -gt 3) { $q.sx0 = if ($env:MASCOTE_SIM -like '*left') { [math]::Max(0, $q.sx0 - 30) } elseif ($env:MASCOTE_SIM -like '*right') { [math]::Min($sw, $q.sx0 + 30) } else { $q.sx0 }
      $q.sy0 = if ($env:MASCOTE_SIM -eq 'up') { [math]::Max(0, $q.sy0 - 30) } else { $q.sy0 } }; $mx = $q.sx0; $my = $q.sy0; $simDown = $true }
    else { $mx = $q.sx0; $my = $q.sy0; $simDown = $false }
    if ($fr -ge 215 -and $fr % 8 -eq 0 -and $fr -lt 520) { Add-Content "$env:TEMP\slime-sim.log" ("{0} {1} x={2} h={3} side={4} down={5} mx={6}" -f $fr,$q.st,[int]$q.x,[int]$q.h,$q.side,$simDown,[int]$mx) } }
  $msp = [math]::Abs($mx-$q.pmx) + [math]::Abs($my-$q.pmy)
  if ($msp -gt 2) { $q.lastMouse = $fr; $q.lastInput = $fr }
  $q.pmx = $mx; $q.pmy = $my
  $down = if ($null -ne $simDown) { $simDown } else { ([W]::GetAsyncKeyState(1) -band 0x8000) -ne 0 }; $click = $down -and -not $q.pdown; $q.pdown = $down; $rd = ([W]::GetAsyncKeyState(2) -band 0x8000) -ne 0; $rclick = $rd -and -not $q.prd; $q.prd = $rd; $md = ([W]::GetAsyncKeyState(4) -band 0x8000) -ne 0; $mclick = $md -and -not $q.pmd; $q.pmd = $md
  if ($click) { $q.lastInput = $fr }
  if ($q.observeTyping -and $fr % 4 -eq 0 -and [W]::AnyKeyDown($keys)) { $q.lastKey=$fr; $q.lastInput=$fr }
  $typing = (($fr - $q.lastKey) -lt 90) -and -not $env:MASCOTE_SIM
  $baseY = $gy0 - $q.h; $cx = $q.x
  $hw = [math]::Max(24, 12*$q.sxv*$S) + 6
  $hov = ($mx -gt $cx-$hw) -and ($mx -lt $cx+$hw) -and ($my -gt $baseY-(19*$q.sy+3)*$S-6) -and ($my -lt $baseY+6)
  if ($q.st -in 'drag','fall','toy','boing','hop','excited','startle' -and -not $gel.transform.Matrix.IsIdentity) {
      $local=$img.PointFromScreen($win.PointToScreen([Windows.Point]::new($mx,$my)))
      $half=[math]::Max(12,12*$q.sxv)*$S
      $hov=([math]::Abs($local.X-$q.cxs*$S) -le $half+5) -and
          ($local.Y -ge (44-19*$q.sy)*$S-7) -and ($local.Y -le 44*$S+5)
  }
  if ($q.st -eq 'wall') { $wd = 19*$q.sy*$S + 14; $hl = 12*$q.sxv*$S + 6
    $hov = ($my -gt $q.py-$hl) -and ($my -lt $q.py+$hl) -and $(if ($q.side -lt 0) { $mx -lt $wd } else { $mx -gt $sw-$wd }) }
  if ($q.st -eq 'ceil') { $hov = ($mx -gt $q.x-$hw) -and ($mx -lt $q.x+$hw) -and ($my -lt 19*$q.sy*$S+10) }
  if ($q.st -in 'inflate','float') { $rb = (11 + 10*$q.ball)*$S + 6; $hov = ([math]::Abs($mx-$cx) -lt $rb) -and ($my -gt $baseY-2*$rb) -and ($my -lt $baseY+6) }
  if ($q.st -eq 'portal') { $hov = $false }
  $menuOpen = $q.interactionMenu -and $q.interactionMenu.IsOpen
  if (-not $menuOpen -and $rclick -and $hov -and -not $q.drag -and -not $q.fdrag -and $q.hiddenUntil -le [DateTime]::Now) { $q.openMenuOnRelease = $true }
  if ($q.openMenuOnRelease -and -not $rd) {
      $q.openMenuOnRelease = $false
      Open-SlimeInteractionMenu
      $menuOpen = $q.interactionMenu.IsOpen
  }
  if ($menuOpen) {
      $hov = $false
      $click = $false
      $mclick = $false
      $hkc = $false
      $typing = $false
      $msp = 0
  }
  if ($hov -and ($fr - $q.lastHover) -gt 72000 -and $q.lvl -ge 2 -and $q.st -in 'idle','hop','wave','stretch','excited') { Say 'Que bom te ver! Vamos brincar?' 180 }
  if ($hov) { $q.lastHover = $fr; if (($fr-$q.lastMouse) -lt 25) { $q.petT++ } } elseif ($q.petT -gt 0) { $q.petT-- }
  $fhov = $q.fruit -and $q.st -ne 'eat' -and ([math]::Abs($mx-$q.fx) -lt 20) -and ([math]::Abs($my-$q.fy) -lt 20)
  if ($menuOpen) { $fhov = $false }
  if ($q.hiddenUntil -gt [DateTime]::Now) { $hov=$false; $fhov=$false; $q.drag=$false; $q.fdrag=$false }
  if ($click -and $fhov -and -not $q.drag) { $q.fdrag = $true; $q.fruitFalling=$false; $q.fruitAngle=0; $fsc.ScaleX=1; $fsc.ScaleY=1 }
  if ($q.fdrag) { if ($down) { $q.fx = $mx; $q.fy = $my } else { $q.fdrag = $false
      if ([math]::Abs($q.fx-$cx) -lt 70 -and [math]::Abs($q.fy-($baseY-15*$S)) -lt 70 -and $q.h -lt 2 -and $q.st -in 'idle','hop','wave','stretch','excited','look','kiss','dance','nest','sleep','wake','yawn','focus','type') { Set-State 'eat' }
      else { $q.fx=Clamp $q.fx 20 ($sw-20); Start-FruitFall (Clamp $q.fy 12 ($gy0-14)) } } }
  Update-FruitFall
  $blenderControl = -not $menuOpen -and (Test-BlenderButton $mx $my)
  $toyControl=if (-not $menuOpen) {Test-SlimeToyControl $mx $my} else {''}
  $want = $hov -or $q.drag -or $fhov -or $q.fdrag -or $blenderControl -or [bool]$toyControl
  if ($want -ne $q.interactive) { $q.interactive = $want
    $ex = [W]::GetWindowLong($q.hwnd,-20); $ex = if ($want) { $ex -band (-bnot 0x20) } else { $ex -bor 0x20 }
    [void][W]::SetWindowLong($q.hwnd,-20,$ex); $win.Cursor = if ($want) { [Windows.Input.Cursors]::Hand } else { [Windows.Input.Cursors]::Arrow } }
  $st0 = $q.st
  if ($st0 -ne 'sleep') { if (($fr-$q.lastInput) -gt 900) { $q.mood = Clamp ($q.mood - 0.012) 0 100 } else { $q.mood += (55-$q.mood)*0.0002 } }
  if (($mclick -and $hov) -or $hkc) { Open-Ask }
  if ($q.hue -ne $q.baseHue -and $fr -gt $q.hueUntil) { $q.hue = $q.baseHue; Poof $q.x ($gy0 - $q.h - 20*$S) @('#FFFFFF','#CFF3FF') 14; Say 'Puff! Minha cor voltou.' 60 }
  if ($env:MASCOTE_FORCE) { $fl = $env:MASCOTE_FORCE -split ','
    if ($fr -ge 60 -and ($fr-60) % 150 -eq 0) { $k = [int](($fr-60)/150); if ($k -lt $fl.Count) { if ($fl[$k] -like 'mood*') { $q.mood = [double]($fl[$k] -replace 'mood','') } elseif ($fl[$k] -eq 'hungry') { $q.fedAt = [DateTime]::Now.AddMinutes(-200) } elseif ($fl[$k] -like 'xp*') { $q.xp = [double]($fl[$k] -replace 'xp',''); $q.lvl = Get-Lvl } elseif ($fl[$k] -like 'alert*') { Queue-Alert 'Teste de alerta' ($fl[$k] -replace 'alert','') } elseif ($fl[$k] -like 'cmd*') { Run-Cmd (($fl[$k] -replace 'cmd','') -replace '_',' ') } elseif ($fl[$k] -like 'form*') { $q.mform = [int]($fl[$k] -replace 'form',''); Set-State 'morph' } else { Set-State $fl[$k] } } }
    if ($fr % 15 -eq 0) { Add-Content "$env:TEMP\slime-force.log" ("{0} {1} x={2} h={3} ball={4} mood={5}" -f $fr,$q.st,[int]$q.x,[int]$q.h,$q.ball,[int]$q.mood) } }
  # --- transicoes globais
  if ($click -and $blenderControl -and -not $q.drag) { Press-BlenderButton }
  elseif ($click -and $toyControl -eq 'stop' -and -not $q.drag) {
    if ($st0 -eq 'toy') { Complete-SlimeToy } else { Close-SlimeToy }
  }
  elseif ($click -and $toyControl -eq 'press' -and $st0 -eq 'toy') { $q.toy.pressing=$true }
  elseif ($st0 -in 'blend','toy') { }
  elseif ($click -and $hov -and -not $q.fdrag -and $st0 -in 'inflate','float') { Start-Pop }
  elseif ($click -and $hov -and $st0 -eq 'wall' -and -not $q.drag -and -not $q.fdrag) {
    $q.drag = $true; $q.woff = $q.py - $my; $q.hold = 0
    $win.Cursor = [Windows.Input.Cursors]::SizeAll
  }
  elseif ($click -and $hov -and -not $q.drag -and -not $q.fdrag -and $st0 -notin 'type','portal','morph','eat') {
    if ($st0 -eq 'ceil') { $q.h = $gy0 - 19*$q.sy*$S; $baseY = $gy0 - $q.h }
    $q.drag = $true; $q.dox = $mx - $q.x; $q.doy = $my - $baseY; $q.moved = 0.0; $q.vx = 0.0; $q.vh = 0.0; Reset-ShakeGesture; $win.Cursor = [Windows.Input.Cursors]::SizeAll; Set-State 'drag'; Say ($(if ($q.mood -ge 70) { 'Eba, passeio!' } elseif ($q.mood -lt 30) { 'Ai... me solta...' } else { 'Uwa!' })) 40 }
  elseif ($q.drag) { }
  elseif ($st0 -eq 'flee') { }
  elseif ($q.pomo -eq 'work' -and $st0 -in 'idle','hop','wave','stretch','excited','type','look','kiss','dance','yawn','nest','sleep','wake') { Set-State 'focus' }
  elseif (Test-BlenderFear) { Start-BlenderEscape }
  elseif (-not $q.quiet -and ($q.fr -gt $q.sayUntil -or $q.speechPriority -lt 2) -and $q.alerts.Count -gt 0 -and $st0 -in 'idle','hop','wave','stretch','excited','look','kiss','dance','sleep','yawn','type','focus' -and $q.h -lt 2) { $a0 = $q.alerts[0]; $q.alerts.RemoveAt(0); $q.atext = $a0.t; $q.akind = $a0.k; Set-State 'alert' }
  elseif ($typing -and $st0 -notin 'type','wall','ceil','fall','land','peel','splat','plop','inflate','float','morph','cast','flutter','breath','gallop','potion','portal','focus','alert','eat','nest','sleep','wake') { Set-State 'type' }
  elseif ($q.petT -gt 20 -and $q.h -lt 2 -and $st0 -in 'idle','hop','wave','stretch','excited','sleep','look','kiss','dance','yawn') { Set-State 'pet' }
  elseif ($msp -gt 60 -and -not $q.quiet -and -not $hov -and $q.h -lt 2 -and ($fr-$q.lastStartle) -gt 600 -and $st0 -in 'idle','hop','wave','stretch','look','kiss','dance' -and [math]::Abs($mx-$cx) -lt 150 -and [math]::Abs($my-($baseY-20*$S)) -lt 120) {
    $q.lastStartle = $fr; $q.dir = $(if ($mx -lt $cx) { 1 } else { -1 }); Set-State 'startle' }
  elseif ($q.form -ne 0 -and $fr -gt $q.formUntil -and $st0 -in 'idle','hop' -and $q.h -lt 2) { $q.mform = 0; Set-State 'morph' }
  elseif ($st0 -in 'idle','hop' -and ($fr-$q.lastInput) -gt 1500) { Set-State 'yawn' }

  $fxs = $q.x - $q.cxs*$S + $blob.fxX*$S; $fys = $baseY - 45*$S + $blob.fxY*$S; $mxs = $q.x - $q.cxs*$S + $blob.mX*$S; $mys = $baseY - 45*$S + $blob.mY*$S
  # --- alvos por estado
  $motionState=$q.st; $motionX=$q.x; $motionHeight=$q.h
  $syT=1.0 + 0.03*[math]::Sin($fr/18); $leanT=0.0; $tipT=0.0; $eye=0; $mouth=0; $blush=0; $bias=1.0; $eyeDx=0.0; $armT=0.0; $armA=0.9; $tp=0; $hb=0; $armLT=0.0; $armLA=0.9; $wink=0
  $eyeDy=0.0; $brow=0; $lid=0; $visualLift=0.0; $spriteOpacity=1.0
  $fluidTarget=0.0; $flowTarget=0.0; $volumeTarget=0.0
  if ($q.st -in 'morph','cast','breath','potion','portal','look','kiss','sneeze','dance','yawn','focus' -and $q.h -gt 0) { $q.vh -= 0.6; $q.h += $q.vh; if ($q.h -le 0) { $q.h = 0; $q.vh = 0 } }
  switch ($q.st) {
    'idle'  {
              if ($q.mood -gt 75) { $mouth=3; $blush=1 }
              elseif ($q.mood -lt 30) { $mouth=7; $syT=0.9+0.02*[math]::Sin($fr/18); if ($q.mood -lt 22 -and $rnd.Next(70) -eq 0) { Tear ($cx + $(if ($rnd.Next(2)) { 10 } else { -12 })) ($baseY - 9*$q.sy*$S) } }
              if ($q.t -eq 45 -and -not $q.quiet -and $rnd.Next(4) -eq 0) { Speak @('Que dia bom!','Adoro voc'+[char]0xEA+'!','Hoje est'+[char]0xE1+' '+[char]0xF3+'timo~','Vamos brincar?') @('Hm...','La la la~','Oi!','Cad'+[char]0xEA+' todo mundo?') @('Estou meio tristinho...','Ningu'+[char]0xE9+'m me quer...','Snif...','Ser'+[char]0xE1+' que gostam de mim?') }
              if ($q.t -gt $q.left) { Next-State } }
    'hop'   { }
    'excited' { }
    'boing' { }
    'wave'  { $armT=1.0; $armA = 0.95 + 0.4*[math]::Sin($q.t/4); $mouth=3; if ($q.t -gt $q.left) { Next-State } }
    'stretch' { $syT=1.5; $mouth=1; $eyeDx = [math]::Round([math]::Sin($q.t/18)*1.4)
              if ($q.t -gt $q.left) { $q.sy = 0.62; $q.sv = 0; $q.wob = 1.0; Next-State } }
    'inflate' { $eyeDx=0.0; $q.bub=0.0
              if ($q.t -lt 25) { $syT=1.25; $tipT=0.15; $eye=2; $mouth=1 }                      # inspira, esticando
              else { $tt = $q.t-25; $k = [int][math]::Min(2, [math]::Floor($tt/38)); $syT=1.0
                if ($tt % 38 -eq 0 -and $tt -lt 114) { $q.wob = 1.0; $q.bv += 0.04; $q.shake = 6; if ($tt -eq 0) { Say 'Puuuf...' 70 } }
                $q.bv = ($q.bv + (@(0.34,0.67,1.0)[$k] - $q.ball)*0.09)*0.8; $q.ball = Clamp ($q.ball + $q.bv) 0 1.04
                if ($tt -lt 114) { $eye=2; $mouth=1; $blush=1; if ($k -eq 2) { $eye=3 } } else { $eye=0; $mouth=0; $blush=1 }
                if ($q.t -gt 130) { $q.h += ($q.t-130)*0.01 } }
              if ($q.t -ge 150) { Set-State 'float' } }
    'float' { $eye=0; $mouth=0; $blush=1; $syT=1.0; $q.ball=1.0; $q.wob=0.25
              $tgt = $q.fh + 14*[math]::Sin($q.t/32); $q.vh = $q.vh*0.95 + ($tgt-$q.h)*0.0008; $q.h += $q.vh
              $q.vx += (($q.dir*0.8 + 0.5*[math]::Sin($q.t/70)) - $q.vx)*0.03; $q.x += $q.vx
              if ($q.x -gt $maxX - 30) { $q.dir = -1 } elseif ($q.x -lt $minX + 30) { $q.dir = 1 }
              $leanT = $q.vx*0.12
              if ($q.t -gt $q.left) { Start-Pop } }
    'morph' {
        $profile=$slimeMorphs[[int]$q.mform]; $pose=Get-SlimeMorphPose $q.mform $q.t
        $syT=$pose.stretch; $eye=$pose.eye; $mouth=$pose.mouth; $armT=$pose.arm
        $visualLift=$pose.lift*$S/2; $q.spin=$pose.spin; $spriteOpacity=$pose.opacity
        $armA=1.35; $blush=[int]($q.t -ge $profile.change -and $q.mform -in 2,4,6)
        if ($q.t -eq $profile.change) {
            $q.form=$q.mform; $q.formUntil=$fr+1500+$rnd.Next(900)
            $seenBefore=$q.world.formsSeen
            $q.world.formsSeen=$q.world.formsSeen -bor (1 -shl $q.form)
            if (-not $q.reducedMotion) { $q.sy=$syT; $q.sv=0 }
            Mood 2
            if ($seenBefore -ne $q.world.formsSeen) {
                try { Save-State } catch { Write-Warning 'Não foi possível salvar a descoberta no álbum.' }
            }
            Show-SlimeMorphReveal $q.form $q.x ($gy0-$q.h-$visualLift)
        }
        if ($q.t -ge $profile.end) { Set-State 'idle' }
    }
    'cast'  { $armT=1.0; $mouth=3; $eye=0; $q.mct = $(if ($q.t -lt 95) { 1.0 } else { 0.0 })
              $armA = $(if ($q.t -lt 20) { 0.5 + 0.9*($q.t/20) } else { 1.4 + 0.18*[math]::Sin($q.t/4) })
              if ($q.t -eq 20) { Say 'Abracadabra!' 80 }
              if ($q.t -ge 20 -and $q.t -lt 90 -and $q.t % 2 -eq 0) { Part $fxs $fys (($rnd.NextDouble()-0.5)*3) (-2 - 2*$rnd.NextDouble()) 40 5 @('#FFD84A','#B58CFF','#FFFFFF')[$rnd.Next(3)] 0.04 ($rnd.Next(2) -eq 0)
                Part ($cx + ($rnd.NextDouble()-0.5)*110) ($gy0 - 6) 0 (-1.5 - 1.5*$rnd.NextDouble()) 45 4 '#D9C2FF' (-0.01) $false }
              if ($q.t -eq 55) { if ($rnd.Next(2)) { foreach ($i in 1..22) { Part ($rnd.NextDouble()*$sw) (-10) 0 (1.5 + 2*$rnd.NextDouble()) 150 6 @('#FFD84A','#FFFFFF','#B58CFF','#FF8FB3')[$rnd.Next(4)] 0.03 $true } } else { foreach ($i in 1..9) { Heart ($cx + $rnd.Next(-90,90)) ($baseY - $rnd.Next(20,130)) } } }
              if ($q.t -gt 105) { Next-State } }
    'spores' { $eye=1; $mouth=3; $syT=1+0.08*[math]::Sin($q.t/5)
               if ($q.t -eq 1) { Say 'Esporos de luz!' 100 }
               if ($q.t % 3 -eq 0) { Part ($cx+($rnd.NextDouble()-0.5)*34) ($baseY-24*$S) (($rnd.NextDouble()-0.5)*2) -1.4 75 4 '#FFF2A8' -0.01 $true }
               if ($q.t -gt 115) { Next-State } }
    'flutter' { $eye=1; $mouth=3; $blush=1; $syT=1.05
              if ($q.t -lt $q.left) { $tgt = $q.fh + 12*[math]::Sin($q.t/20); $q.vh = $q.vh*0.93 + ($tgt-$q.h)*0.0008; $q.h += $q.vh
                $q.vx += (($q.dir*1.1 + 0.5*[math]::Sin($q.t/50)) - $q.vx)*0.04; $q.x += $q.vx; if ($q.x -gt $maxX-30) { $q.dir = -1 } elseif ($q.x -lt $minX+30) { $q.dir = 1 }; $leanT = $q.vx*0.1 }
              else { $q.vx *= 0.95; $q.x += $q.vx; $q.vh = [math]::Max(-1.6, $q.vh - 0.05); $q.h += $q.vh
                if ($q.h -le 0) { $q.h = 0; $q.vh = 0; $q.sy = 0.8; $q.sv = 0.0; $q.wob = 1.0; Say 'Que passeio lindo!' 60; Set-State 'idle' } }
              if ($q.t % 3 -eq 0) { Part $fxs $fys (($rnd.NextDouble()-0.5)*0.8) 0.3 45 5 @('#FFB8F0','#BFFFE0','#FFFFFF','#FFF2A8')[$rnd.Next(4)] 0.02 ($rnd.Next(3) -eq 0) } }
    'breath' { $mouth=5; $eye=2
              if ($q.t -lt 30) { $syT=1.4; $tipT=0.3; if ($q.t % 6 -eq 0) { Part ($cx - 6) ($baseY - 8*$S) (-0.4) (-0.8) 30 7 '#B8B8B8' (-0.01) $false; Part ($cx + 6) ($baseY - 8*$S) 0.4 (-0.8) 30 7 '#B8B8B8' (-0.01) $false } }
              elseif ($q.t -lt 78) { $syT=0.85; $eye=3; $mouth=10; if ($q.t -eq 30) { Say 'RAWR!' 50; $q.shake = 10 }
                foreach ($i in 1..3) { Part ($mxs + $q.dir*10) $mys ($q.dir*(4 + 3*$rnd.NextDouble())) (-0.6 + 1.2*$rnd.NextDouble()) (20 + $rnd.Next(12)) (10 + 6*$rnd.NextDouble()) @('#FF5A1F','#FF8A3D','#FFD84A','#FFF2A8')[$rnd.Next(4)] (-0.03) $false } }
              else { $eye=0; $mouth=0 }
              if ($q.t -gt 95) { Mood 1; Next-State } }
    'gallop' { $eye=1; $mouth=3; $blush=1; $q.x += $q.dir*5.0; $q.h = 14*[math]::Abs([math]::Sin($q.t*0.28)); $syT = 1.0 + 0.12*[math]::Cos($q.t*0.56); $leanT = $q.dir*0.28
              if ($q.x -gt $maxX) { $q.x = $maxX; $q.dir = -1 } elseif ($q.x -lt $minX) { $q.x = $minX; $q.dir = 1 }
              if ($q.t % 2 -eq 0) { $rb4 = @('#FF6B6B','#FFD84A','#7BE88B','#6BB8FF'); foreach ($j in 0..3) { Part ($cx - $q.dir*14) ($baseY - 10*$S - $q.h*0.3 + ($j-1.5)*7) 0 (-0.1) 40 8 $rb4[$j] 0.0 $false } }
              if ($q.t % 7 -eq 0) { Part $fxs $fys (($rnd.NextDouble()-0.5)*2) (-1) 35 5 '#FFFFFF' 0.03 $true }
              if ($q.t -gt $q.left) { $q.h = 0; Set-State 'excited'; Say 'Hiiiii!' 70 } }
    'potion' { $armT=1.0; $eye=0; $mouth=0; $pc4 = @('#FFFFFF','#5BA8F0','#9B6FE0','#FF8FB3','#FFD84A')[$q.pcol]
              if ($q.t -lt 20) { $armA = 0.4 + 0.9*($q.t/20) }
              elseif ($q.t -lt 55) { $armA = 1.3 + 0.12*[math]::Sin($q.t*0.7); $mouth=1; $eye=2; if ($q.t % 7 -eq 0) { Part ($cx + 8*$S) ($baseY - 26*$S) 0.3 (-1.2) 28 5 '#CFF3FF' (-0.02) $false } }
              if ($q.t -eq 55) { $q.bottle = 0; $q.hue = $q.pcol; $q.hueUntil = $fr + 1300 + $rnd.Next(800); $q.sy = 1.6; $q.sv = 0.0; $q.wob = 1.0; $q.shake = 10; Poof $cx ($baseY - 20*$S) @($pc4,'#FFFFFF') 22; Say 'Glub! Que gosto diferente!' 80 }
              if ($q.t -gt 55) { $eye=3; $mouth=3 }
              if ($q.t -gt 90) { Set-State 'excited' } }
    'portal' { $eye=3; $mouth=1
              if ($q.t -lt 20) { $eye=0; $mouth=0 }
              elseif ($q.t -lt 70) { $u = ($q.t-20)/50; $e3 = $u*$u*(3-2*$u); $q.x += ($q.pA-$q.x)*0.07; $q.scl = [math]::Max(0.02, 1-$e3); $q.spin = $e3*540 }
              elseif ($q.t -eq 70) { $q.scl = 0.02; $q.pAt = 0.0; $q.x = $q.pB; $q.pBt = 1.0 }
              elseif ($q.t -lt 100) { $q.scl = 0.02 }
              elseif ($q.t -lt 150) { $u = ($q.t-100)/50; $e3 = $u*$u*(3-2*$u); $q.scl = [math]::Max(0.02, $e3); $q.spin = -(1-$e3)*540; $eye=3; $mouth=3 }
              else { $q.scl = 1.0; $q.spin = 0.0; $q.pBt = 0.0; Set-State 'excited'; Say 'Tcharam!' 70; $q.shake = 8 } }
    'focus' {
        $tp=2; $eyeDx=1.2; $eyeDy=.65; $syT=.93+.015*[math]::Sin($q.t/18)
        $hb=[int](-not $q.reducedMotion -and $q.t%150 -ge 136)
        if ($q.pomo -ne 'work') { Set-State 'idle' }
    }
    'alert' { $k0 = $q.akind
              if ($q.t -eq 1) { Say $q.atext 700 1; if ($k0 -eq 'bell') { Emo '!' '#FF5C7A' 90 } }
              if ($k0 -eq 'water') { $armT=1.0; $eye=0; $mouth=0; if ($q.t -lt 20) { $armA = 0.4 + 0.9*($q.t/20) } else { $armA = 1.3 + 0.12*[math]::Sin($q.t*0.7); $mouth=1; $eye=2 }; if ($q.t -gt 80) { $q.bottle = 0; Mood 1; Next-State } }
              elseif ($k0 -eq 'stretch') { $syT=1.55; $armT=1.0; $armA=1.35; $armLT=1.0; $armLA=1.35; $mouth=5; $eye=2; if ($q.t -gt 110) { Next-State } }
              elseif ($k0 -eq 'weak') { $syT=0.78; $eye=0; $mouth=7; if ($q.t % 30 -eq 5) { Tear ($cx + $(if ($rnd.Next(2)) { 10 } else { -12 })) ($baseY - 9*$q.sy*$S) }; if ($q.t -gt 150) { Next-State } }
              else { $q.h = 12*[math]::Abs([math]::Sin($q.t*0.2)); $armT=1.0; $armA=1.2+0.3*[math]::Sin($q.t/3); $armLT=1.0; $armLA=1.2+0.3*[math]::Sin($q.t/3+2); $eye = $(if ($k0 -eq 'bell') { 3 } else { 1 }); $mouth=3
                if ($k0 -eq 'cheer' -and $q.t -eq 5) { Poof $cx ($baseY - 20*$S) @('#FFD84A','#FF8FB3','#FFFFFF') 14; Heart ($cx + 10) ($baseY - 40*$S) }
                if ($q.t -gt 140) { $q.h = 0; Next-State } } }
    'eat' {
        $fruit=[int]$q.fruitColor; $meal=$slimeMeals[$fruit]
        $bite=[array]::IndexOf($meal.bites,[int]$q.t)
        $eye=if ($q.t -lt $meal.bites[0]-4) {0} else {1}
        $mouth=if ($q.fruit -and $q.t%8 -lt 4) {1} else {3}
        $blush=[int]($q.t -ge $meal.bites[0])
        $eyeDx=Clamp (($q.fx-$cx)/(12*$S)) -2 2; $eyeDy=.5
        if ($q.fruit) {
            $pull=if ($q.t -lt 7) {.12} else {.25}
            $q.fx+=($mxs-$q.fx)*$pull; $q.fy+=($mys-$q.fy)*$pull
            $squeeze=if ($fruit -eq 3 -and $q.t -lt $meal.bites[0] -and $q.t -gt 12) {.77} else {1.0}
            $fsc.ScaleY += ($squeeze-$fsc.ScaleY)*.30; $fsc.ScaleX=1+(1-$fsc.ScaleY)*.42
        }
        if ($bite -ge 0) {
            $eye=2; $mouth=10; $syT=if ($fruit -eq 3) {.82} else {.94}
            Play-SlimeSound $meal.note
            $pieces=if ($fruit -eq 1) {7} else {3}
            for ($i=0; $i -lt $pieces; $i++) {
                Part $mxs $mys (($rnd.NextDouble()-.5)*4) (-.5-$rnd.NextDouble()*2) 23 (2+$i%3) $meal.crumbs .12 $false
            }
            if ($bite -eq 2) { Complete-SlimeMeal $fruit }
            else { Set-SlimeFruitBite ($bite+1) }
        }
        if ($q.t -eq $meal.finish) { Say $meal.text 82; Heart $cx ($baseY-30*$S) }
        if ($q.t -ge $meal.finish+20) { Set-State $(if ($q.pomo -eq 'work') {'focus'} else {'idle'}) }
    }
    'yawn'  {
        $u=Clamp ($q.t/64) 0 1
        $open=[math]::Sin([math]::PI*$u)
        $syT=1+.32*$open-.43*$u*$u
        $eye=if ($open -gt .28 -or $u -gt .83) {2} else {0}
        $mouth=if ($open -gt .55) {5} elseif ($open -gt .20) {1} else {0}
        $armT=.72*$open; $armLT=$armT; $armA=1.3; $armLA=1.3
        if ($q.t -ge 64) { Set-State 'nest' }
    }
    'startle' { }
    'giggle' { $eye=1; $mouth=8; $blush=1; $syT=0.9+0.12*[math]::Sin($q.t*0.9); $leanT=0.18*[math]::Sin($q.t*0.45)
              if ($q.h -gt 0) { $q.vh -= 0.6; $q.h += $q.vh; if ($q.h -le 0) { $q.h=0; $q.vh=0 } }
              if ($q.t -gt $q.left) { Set-State 'idle' } }
    'look'  { $eye=0; $mouth=0; $eyeDx=[math]::Round(2.2*[math]::Sin($q.t/20)); $leanT=0.12*[math]::Sin($q.t/20); if ($q.t -eq 2) { Emo '?' '#FFD84A' 90 }
              if ($q.t -gt $q.left) { Next-State } }
    'kiss'  { $eye=0; $wink=1; $mouth=4; $blush=1; if ($q.t -eq 30) { Heart ($cx + 10*$S) ($baseY - 30*$S); Heart ($cx + 16*$S) ($baseY - 38*$S); Mood 1 }
              if ($q.t -gt $q.left) { Next-State } }
    'sneeze' { if ($q.t -lt 45) { $syT=1.0+0.4*($q.t/45); $eye=2; $mouth=5; $tipT=0.2*($q.t/45) }
              elseif ($q.t -eq 45) { $q.sy=0.5; $q.sv=0.0; $q.wob=1.0; $eye=2; $mouth=1; $q.shake=10; Say 'Atchim!' 50; Droplets 8 ($cx + $q.dir*14*$S) ($baseY - 16*$S) '#CFF3FF' $false }
              else { $eye = if ($q.t -lt 75) { 2 } else { 0 }; $mouth = if ($q.t -lt 75) { 1 } else { 0 }; if ($q.t -lt 60) { $q.x = Clamp ($q.x - $q.dir*1.5) $minX $maxX } }
              if ($q.t -gt 95) { Set-State 'idle' } }
    'dance' { $eye=1; $mouth=3; $blush=1; $leanT=0.35*[math]::Sin($q.t/9); $syT=0.88+0.14*[math]::Sin($q.t/4.5+1.0); $q.x = Clamp ($q.x + 0.9*[math]::Cos($q.t/18)) $minX $maxX
              if ($q.t % 55 -eq 1) { Emo ([string][char]$(if ($rnd.Next(2)) { 0x266A } else { 0x266B })) '#7FB8FF' 50 }
              if ($q.t -gt $q.left) { Next-State } }
    'nest' {
        $u=Clamp ($q.t/58) 0 1; $ease=$u*$u*(3-2*$u)
        $q.x=$q.nestFrom+($q.nestTo-$q.nestFrom)*$ease
        $step=if ($q.reducedMotion -or $q.fixed) {0} else {[math]::Sin($q.t*.42)*(1-$u)}
        $syT=.91-.32*$ease+.045*$step; $eye=if ($u -lt .58) {0} else {2}
        $lid=1; $mouth=0; $armT=.52*[math]::Sin([math]::PI*$u); $armA=1.32
        if (($fr-$q.lastInput) -lt 3) { Set-State 'wake' }
        elseif ($u -ge 1) { Set-State 'sleep' }
    }
    'sleep' {
        $amplitude=if ($q.reducedMotion) {.012} else {.047}
        $syT=.52+$amplitude*[math]::Sin($q.t/22); $eye=2; $mouth=-1; $blush=1
        $zzz.Text=if ($q.reducedMotion) {'zZ'} else {@('z','zZ','zZz')[[int]([math]::Floor($q.t/47))%3]}
        $zzz.Opacity=if ($q.reducedMotion) {.5} else {.42+.22*[math]::Sin($q.t/27)}
        [Windows.Controls.Canvas]::SetLeft($zzz,$q.x+14*$S)
        [Windows.Controls.Canvas]::SetTop($zzz,($gy0-17*$S-16))
        if (($fr-$q.lastInput) -lt 3) { Set-State 'wake' }
    }
    'wake' {
        $u=Clamp ($q.t/35) 0 1
        $syT=.55+.45*$u+.23*[math]::Sin([math]::PI*$u)
        $eye=if ($u -lt .23) {2} else {0}; $lid=[int]($u -lt .6)
        $mouth=if ($u -lt .58) {1} else {0}
        $armT=.7*[math]::Sin([math]::PI*$u); $armLT=$armT; $armA=1.4; $armLA=1.4
        if ($u -ge 1) { Set-State 'idle' }
    }
    'pet'   { $syT=0.84 + 0.04*[math]::Sin($q.t/5); $leanT = (Clamp (($mx-$cx)/70) -1 1)*0.5; $eye = $(if ($q.t -lt 8) { 0 } elseif ($q.petT -gt 90 -or $q.mood -gt 80) { 5 } else { 1 }); $mouth=3; $blush=1; $bias=1.0 + 0.035*[math]::Sin($q.t/5+1)
              if ($q.t -eq 3) { Speak @('Prrr~','Que gostoso!','Mais um pouquinho!') @('Prrr~','Hihi','Gostoso...') @('Ah... obrigado...','Eu precisava disso...','Snif... obrigado') }
              if ($fr % 14 -eq 0 -and ($fr-$q.lastMouse) -lt 20) { Heart ($mx + $rnd.Next(-12,12)) ($my - 18); Mood 1.2 }
              if ($q.mood -lt 35 -and $fr % 40 -eq 0) { Tear ($cx + $(if ($rnd.Next(2)) { 10 } else { -12 })) ($baseY - 9*$q.sy*$S) }
              if (($fr-$q.lastHover) -gt 40) { $q.petT = 0; Set-State 'excited' } }
    'drag'  { $tipT=0.85; $syT = 1.4 + (Clamp ([math]::Abs($q.vh)*0.02) 0 0.25); $leanT = Clamp (-$q.vx*0.05) -0.8 0.8; $eye=3; $mouth=10; $q.wob = 0.6
              if ([math]::Abs($q.vx)+[math]::Abs($q.vh) -lt 3) { $q.mood = Clamp ($q.mood + 0.02) 0 100; if ($q.mood -ge 35) { $eye=1; $mouth=3; $blush=1 } else { $eye=0; $mouth=7 } }
              if ($down) { $nx = Clamp ($mx-$q.dox) 14 ($sw-14); $nh = Clamp ($gy0 - ($my-$q.doy)) 0 ($gy0 - 22*$S)
                $shaken=Update-ShakeGesture ($nx-$q.x) ($nh-$q.h) ([DateTime]::Now)
                if ($shaken) {
                    Invoke-GelDistress 2 'shake'
                    $q.dizzyUntil=$fr+180
                    $eye=4; $mouth=2; $tipT=.45; $syT=.88+.18*[math]::Sin($fr*1.4); $q.wob=1.5
                    if (-not $q.reducedMotion) { $q.shake=5; $q.spin=18*[math]::Sin($fr*.8) }
                } else { $q.spin=0 }
                $q.vx = ($nx-$q.x)*0.5 + $q.vx*0.5; $q.vh = ($nh-$q.h)*0.5 + $q.vh*0.5; $q.moved += [math]::Abs($nx-$q.x) + [math]::Abs($nh-$q.h); $q.x = $nx; $q.h = $nh
                if ($q.vx -lt -5 -and $q.x -le 20) { Start-Wall (-1) }
                elseif ($q.vx -gt 5 -and $q.x -ge $sw-20) { Start-Wall 1 }
                elseif ($q.vh -gt 5 -and $q.h -ge $gy0 - 24*$S) { Start-Ceil } }
              else { $q.drag = $false; $win.Cursor = [Windows.Input.Cursors]::Hand
                if (Test-BlenderDrop $mx $my) { Start-Blending }
                elseif (Test-SlimeToyDrop $mx $my) { Start-SlimeToy }
                elseif ($q.moved -lt 8) {
                    $gel.pokes=if ($fr-$gel.pokeAt -lt 74) {$gel.pokes+1} else {1}
                    $gel.pokeAt=$fr
                    if ($gel.pokes -ge 3) { Set-State 'flinch'; Invoke-GelDistress ([math]::Min(2,$gel.pokes-2)) 'poke' }
                    else { Set-State 'boing' }
                }
                else { $q.vx = Clamp $q.vx -24 24; $q.vh = Clamp $q.vh -24 24; if ($q.h -lt 40) { $q.vh = [math]::Max($q.vh, 4 + [math]::Abs($q.vx)*0.2) }
                  $spd = [math]::Abs($q.vx)+[math]::Abs($q.vh); Set-State 'fall'
                  if ($spd -gt 14) { if ($q.mood -ge 60) { Mood 1; Say 'Wheee!' 50 } else { Mood (-2); Say 'Ai ai ai!' 50 } }
                  elseif ($spd -lt 6 -and $q.h -lt 60) { Mood 3; Say ($(if ($q.mood -ge 60) { 'Gostei do passeio!' } else { 'Obrigado...' })) 60 } } } }
    'flinch' {
        $syT=Get-GelCompression $(if ($q.t -lt 11) {.48} else {.83})
        $eye=if ($q.t -lt 9) {8} elseif ($q.t -lt 21) {7} else {0}
        $mouth=if ($q.t -lt 11) {11} else {7}; $brow=-1
        if ($q.t -ge 30) { Set-State 'idle' }
    }
    'toy' {
        $toyPose=Update-SlimeToy ($down -and -not $menuOpen)
        $syT=$toyPose.stretch; $eye=$toyPose.eye; $mouth=$toyPose.mouth
        $brow=$toyPose.brow; $armT=$toyPose.arm; $armLT=$toyPose.arm; $armA=$toyPose.armAngle; $armLA=$toyPose.armAngle
        $fluidTarget=$toyPose.gel; $flowTarget=$toyPose.flow; $volumeTarget=$toyPose.volume
        $bias=$toyPose.width
        if (-not $q.reducedMotion) { $q.spin=$toyPose.tilt }
    }
    'blend' {
        $elapsed = $q.blendClock.Elapsed.TotalSeconds
        if ($elapsed -ge $blendDuration -and -not $q.blendReleaseClock) { Press-BlenderButton }
        if ($q.blendReleaseClock) {
            $release = $q.blendReleaseClock.Elapsed.TotalSeconds
            if ($release -ge $blendReleaseDuration) { Finish-Blending }
            else {
                $u = $release / $blendReleaseDuration
                $start = $q.blendRelease
                $q.x = $start.x + ((Get-BlenderExitX)-$start.x)*$u
                $q.h = $start.h*(1-$u)
                if (-not $q.reducedMotion) { $q.h += 125*[math]::Sin([math]::PI*$u) }
                $q.spin = $start.spin*(1-$u)
                $eye=4; $mouth=1; $syT=.76 - .47*[math]::Pow($u,3)
                $fluidTarget=(1-$u)*.85; $volumeTarget=(1-$u)*.6
                $q.scl = [math]::Min(1,2.25/$S) + (1-[math]::Min(1,2.25/$S))*$u
                Draw-BlenderMix @{amount=$start.amount*(1-$u); hit=0; power=1-$u; side=1; since=1; spin=$elapsed*5} $elapsed $true
                Update-BlenderAudio $release $true
            }
        } else {
            $pose = Get-BlenderPose $elapsed
            $q.x=$pose.x; $q.h=$pose.h; $q.spin=$pose.angle; $q.blendAmount=$pose.amount
            $eye=if ($pose.hit -gt .56) { 8 } elseif ($pose.voice) { 7 } else { 3 }
            $mouth=if ($pose.voice) { 11 } else { 7 }
            $brow=if ($pose.hit -gt .46) {-1} else {1}
            $tipT=.08+.22*$pose.travel; $syT=$pose.stretch; $bias=$pose.width
            $fluidTarget=Clamp (.24+.45*$pose.power+.63*$pose.hit) 0 1
            $flowTarget=[math]::Sin($pose.spin)*(.5+.45*$pose.power)
            $volumeTarget=Clamp ($pose.hit*.95+.17*$pose.amount) 0 1
            $armT=.6; $armLT=.6; $armA=1.0; $armLA=1.0
            if ($pose.beat -ge 0 -and $pose.beat -ne $q.blendBeat) {
                $q.blendBeat=$pose.beat
                $force=Clamp ($blendBeatForce[$pose.beat]*$gelResponse[$q.gelIntensity]) 0 1
                $q.sy=Clamp (1-.85*$force) .14 1
                if ($q.reducedMotion) { $q.sy=1+($q.sy-1)*.68 }
                $q.sv=0; $eye=8; $mouth=11; $brow=-1
                if ($pose.beat -in 0,5,9,13,16) {
                    $cries=@('AAAAH!','Minha geleia!','Me tira daqui!','Ai, as lâminas!','Nããão!')
                    Say $cries[@(0,5,9,13,16).IndexOf($pose.beat)] 24 2
                }
            }
            $q.wob=if ($q.reducedMotion) { 0 } else { .6 + 2.0*$pose.hit }
            $q.scl=[math]::Min(1,2.25/$S)
            Draw-BlenderMix $pose $elapsed $false
            Update-BlenderAudio $elapsed $false
        }
    }
    'flee' {
        $eye=3; $mouth=10; $tipT=.25; $syT=.92+.18*[math]::Sin($q.t*.7); $leanT=$q.dir*.35
        if (-not $q.blenderOpen -or -not $q.blenderFear) {
            $q.h=0; Set-State 'idle'
        } else {
            $distance=$q.fleeTarget-$q.x
            $step=if ($q.reducedMotion) {3.5} else {6.5}
            $q.x+=([math]::Sign($distance)*[math]::Min($step,[math]::Abs($distance)))
            $q.h=if ($q.reducedMotion) {0} else {14*[math]::Abs([math]::Sin($q.t*.36))}
            if ([math]::Abs($q.fleeTarget-$q.x) -lt 1) {
                $q.h=0; $q.vx=0; $q.vh=0; Set-State 'idle'
                Say 'Ufa... longe daquele liquidificador!' 130
            }
        }
    }
    'fall' {
        $previousX=$q.x; $previousH=$q.h
        $q.vh -= .6
        $nextX=$q.x+$q.vx; $nextH=$q.h+$q.vh
        $half=Clamp (12*$S*$q.sxv) (9*$S) (23*$S)
        # Resolve wall and floor crossings on the same movement segment.
        $wallFraction=2.0; $floorFraction=2.0; $wallSide=0
        if ($q.vx -lt -.5 -and $nextX -le $half) { $wallFraction=Clamp (($half-$previousX)/$q.vx) 0 1; $wallSide=-1 }
        elseif ($q.vx -gt .5 -and $nextX -ge $sw-$half) { $wallFraction=Clamp (($sw-$half-$previousX)/$q.vx) 0 1; $wallSide=1 }
        if ($q.vh -lt 0 -and $nextH -le 0) { $floorFraction=Clamp (-$previousH/$q.vh) 0 1 }
        $q.x=Clamp $nextX 14 ($sw-14); $q.h=$nextH
        $q.vx*=.99
        $pose=Get-SlimeAirPose $q.vh $q.vx $q.h $false
        $syT=$pose.stretch; $eye=$pose.eye; $mouth=$pose.mouth; $eyeDy=$pose.gaze; $brow=$pose.brow
        $tipT=$pose.tip; $q.spin=$pose.rotation; $leanT=Clamp (-$q.vx*.034) -.55 .55
        if ($wallFraction -le 1 -and $wallFraction -lt $floorFraction) {
            $q.x=if ($wallSide -lt 0) {$half} else {$sw-$half}
            $q.h=[math]::Max(0,$previousH+($nextH-$previousH)*$wallFraction)
            Start-Wall $wallSide
            $syT=$q.sy; $eye=8; $mouth=11; $tipT=0; $leanT=0
        }
        elseif ($q.vh -gt 0 -and $q.h -ge $gy0-24*$S) { Start-Ceil }
        elseif ($floorFraction -le 1 -or $q.h -le 0) {
            if ($floorFraction -le 1) { $q.x=Clamp ($previousX+($nextX-$previousX)*$floorFraction) $minX $maxX }
            Start-SlimeLanding (-$q.vh)
            $syT=$q.landing.compression; $eye=2; $mouth=2; $tipT=0; $leanT=0
        }
    }
    {$_ -in 'land','splat'} {
        if (-not $q.landing) { Start-SlimeLanding 17 }
        $pose=Get-SlimeLandingPose $q.t
        $syT=$pose.stretch; $eye=$pose.eye; $mouth=$pose.mouth; $eyeDy=$pose.gaze
        $q.x=Clamp ($q.landing.origin+$q.landing.slide*$pose.slideProgress) $minX $maxX
        if ($q.st -eq 'splat' -and $q.t -eq 54) { Say 'Ufa... voltei!' 53 }
        if ($q.t -ge $q.landing.length) { Set-State 'idle' }
    }
    'wall'  { $eye=0; $mouth=2; $impact=$q.wallImpact; $strength=$impact.strength
              $settle = @(15,27,40)[$strength]
              $bodyHalf = (15 + $strength*2)*$S
              if ($q.drag) {
                if ($down) {
                  $q.hold++; $q.t = [math]::Min($q.t,$settle); $eye=3; $mouth=1
                  $distance = if ($q.side -lt 0) { $mx } else { $sw-$mx }
                  if ($impact.pull -lt 1) { $impact.threadStart = $q.py }
                  $impact.pull = Clamp (($distance - 9*$S)*0.55) 0 (20*$S)
                  $syT = 0.37 + $impact.pull/(50*$S)
                  $q.py += ((Clamp ($my+$q.woff) 60 ($gy0-$bodyHalf)) - $q.py)*0.35
                  if ($impact.pull -ge 20*$S) {
                    $q.x = Clamp $(if ($q.side -lt 0) { 24*$S } else { $sw - 24*$S }) $minX $maxX
                    $q.h = [math]::Max(0,$gy0 - $q.py - 9*$S)
                    $q.dox = $mx - $q.x; $q.doy = $my - ($gy0 - $q.h); $q.vx = 0.0; $q.vh = 0.0
                    $impact.pull = 0
                    Set-State 'drag'; Say 'Pop!' 30; Play-SlimeSound 370
                  }
                } else {
                  $q.drag = $false; $impact.pull = 0
                  $win.Cursor = [Windows.Input.Cursors]::Hand; $q.t = [math]::Max($q.t,$settle)
                }
              } elseif ($q.t -lt $settle) {
                $settling = $q.t / $settle
                $syT = Get-GelCompression (@(0.49,0.32,0.19)[$strength] + @(0.05,0.14,0.27)[$strength]*$settling)
                if (-not $q.reducedMotion) {
                    $syT += (.045+.055*$strength)*[math]::Sin($q.t*.54)*(1-$settling)
                    if ($strength -eq 2 -and $q.t -ge 6 -and $q.t -le 22) {
                        $syT+=.2*[math]::Sin([math]::PI*($q.t-6)/16)
                    }
                }
                $eye = if ($strength -gt 0) { 4 } else { 0 }
                $slip=if ($q.reducedMotion) {0} else {$impact.tangent*.23*[math]::Exp(-$q.t*.14)}
                $q.py=Clamp ($q.py+.13+$slip) $bodyHalf ($gy0-$bodyHalf)
              } else {
                $q.vs = [math]::Min(2.1+0.28*$strength, $q.vs + 0.035)
                $pulse = if ($q.reducedMotion) { 0.75 } else { 0.28 + 0.72*[math]::Pow([math]::Sin($q.t/12),2) }
                $spd = $q.vs*$pulse*($S/2)
                $q.py += $spd; $syT = .49 + .19*$pulse; $mouth=1
                $leanT = if ($q.reducedMotion) { 0 } else { $q.side*(0.12 + 0.24*$pulse) }
                if (-not $q.reducedMotion -and $strength -gt 0 -and $q.t -ge $impact.nextDrip -and $q.py -lt $gy0-$bodyHalf) {
                  $impact.nextDrip = $q.t + $rnd.Next(29,48)
                  $px = if ($q.side -lt 0) { 5*$S } else { $sw - 5*$S }
                  Add-WallDrop $px ($q.py + $bodyHalf*0.6) (-$q.side*0.22*$S) (0.35*$S)
                }
              }
              if ($q.st -eq 'wall' -and -not $q.drag -and $q.py + $bodyHalf -ge $gy0) {
                $impact.threadStart = $q.py
                Set-State 'peel'
              } }
    'peel'  { $eye=2; $mouth=2; $syT=0.32 + 0.28*[math]::Sin([math]::PI*$q.t/20); $leanT=0
              if ($q.t -ge 20) { $q.x=if ($q.side -lt 0) {26*$S} else {$sw-26*$S}; $q.h=0; $q.vx=-$q.side*5; Start-SlimeLanding 11 } }
    'ceil'  { $eye=0; $mouth=2
              if ($q.drag) {
                if ($down) { $q.hold++; $q.t = [math]::Min($q.t, 35); $syT = 0.34; $eye = if ($q.hold -lt 40) { 4 } else { 3 }; $mouth = 1
                  $q.x += ((Clamp ($mx + $q.woff) 40 ($sw - 40)) - $q.x)*0.35
                  if ($my -gt 19*$q.sy*$S + 90) { $q.h = $gy0 - 19*$q.sy*$S; $q.dox = $mx - $q.x; $q.doy = $my - ($gy0 - $q.h); $q.vx = 0.0; $q.vh = 0.0; Set-State 'drag'; Say 'Pop!' 30 } }
                else { $q.drag = $false; $win.Cursor = [Windows.Input.Cursors]::Hand; $q.t = [math]::Max($q.t, 30) } }
              elseif ($q.t -lt 40) { $syT = 0.34; $eye = 4; $leanT = 0 }
              else { $syT = 0.34 + ($q.t-40)*0.028; $tipT = 0.6; $eye = 3; $mouth = 1; $q.wob = 0.6
                if (-not $q.reducedMotion -and $rnd.Next(14) -eq 0) { Add-CeilingDrip ($q.x + $rnd.Next(-10,10)) (19*$q.sy*$S) } }
              if (-not $q.drag -and $q.t -gt 75) { $q.h = $gy0 - 24*$S; $q.vh = -1.0; $q.vx = 0.0; $q.sy = 1.3; $q.sv = 0.0; Set-State 'fall' } }
    'plop'  { $syT = if ($q.t -lt 35) { 0.3 } else { 1.0 }; $eye = if ($q.t -lt 35) { 2 } else { 0 }; $blush = 1
              if ($q.t -gt 85) { Set-State 'idle' } }
    'type'  { $tp=1; $eyeDx=1.0; $mouth=1; $hb = if (([int]([math]::Floor($q.t/4)) % 2) -eq 0) {1} else {0}
              if ($q.h -gt 0) { $q.vh -= 0.6; $q.h += $q.vh; if ($q.h -le 0) { $q.h=0; $q.vh=0 } }
              if (-not $typing) { Mood 3; Set-State 'excited'; Say 'Pronto!' 70 } }
  }
  # saltos (hop / excited / boing)
  if ($q.st -in 'hop','excited','boing','startle') {
    switch ($q.sub) {
      0 {
        $q.subT++
        $windup=if ($q.st -eq 'boing') {10} elseif ($q.st -eq 'startle') {5} else {8}
        $u=Clamp ($q.subT/$windup) 0 1
        $depth=if ($q.reducedMotion) {.22} elseif ($q.st -eq 'boing') {.48} else {.36}
        $syT=1-$depth*$u*$u; $eye=2; $mouth=2; $brow=-1
        if ($q.subT -ge $windup) {
            if ($q.x+$q.dir*60 -gt $maxX -or $q.x+$q.dir*60 -lt $minX) { $q.dir=-$q.dir }
            $q.vh=$q.hopV; $q.vx=$q.dir*$q.hopVx; $q.sub=1
            $syT=if ($q.reducedMotion) {1.13} else {1.41}
            $q.sy=$syT; $q.sv=0; $eye=3; $mouth=1; $brow=1
            if ($q.st -eq 'boing') {
                Play-SlimeSound 660
                Say ($(if ($q.mood -ge 70) {'Hihi!'} elseif ($q.mood -lt 30) {'Hm?'} else {'Boing!'})) 60
            }
        }
      }
      1 {
        $q.h+=$q.vh; $q.vh-=.6; $q.x=Clamp ($q.x+$q.vx) $minX $maxX
        $pose=Get-SlimeAirPose $q.vh $q.vx $q.h $q.happy
        $syT=$pose.stretch; $tipT=$pose.tip; $q.spin=$pose.rotation
        $eye=$pose.eye; $mouth=$pose.mouth; $brow=$pose.brow; $eyeDy=$pose.gaze
        $leanT=Clamp ($q.vx*.1) -.5 .5; $blush=[int]($q.happy -and $q.vh -ge -7)
        if ($q.h -le 0 -and $q.vh -lt 0) {
            Start-SlimeLanding (-$q.vh) -jump
            $syT=$q.landing.compression; $eye=2; $mouth=2; $tipT=0; $leanT=0
        }
      }
      2 {
        $q.subT++; $pose=Get-SlimeLandingPose $q.subT
        $syT=$pose.stretch; $eye=$pose.eye; $mouth=$pose.mouth
        if ($q.subT -ge $q.landing.length) {
            $q.hops--
            if ($q.hops -gt 0) { $q.sub=0; $q.subT=0 }
            elseif ($q.st -in 'boing','startle') { Set-State 'idle' }
            else { Next-State }
        }
      }
    }
  }
  if ($motionState -in 'fall','hop','excited','boing','startle','flutter','float','type' -and (Test-BlenderLanding $motionX $motionHeight $q.x $q.h)) {
      Start-Blending
      $eye=7; $mouth=7
  }
  elseif ($motionState -in 'fall','hop','excited','boing','startle','flutter','float' -and (Test-SlimeToyLanding $motionHeight $q.h $q.x)) {
      Start-SlimeToy
  }
  if ($q.st -eq 'excited' -and $q.sub -eq 1 -and [math]::Abs($q.vh) -lt 4) { $eye=6; $mouth=8 }
  if ($q.st -eq 'startle' -and $q.sub -eq 1 -and $q.vh -gt 0) { $eye=3; $mouth=10; $brow=1 }
  if ($q.st -eq 'hop' -and $q.sub -eq 1 -and [math]::Abs($q.vh) -lt 5) {
    if ($q.mood -lt 30) { $mouth=7 } elseif ($q.mood -gt 80) { $eye=1; $mouth=3; $blush=1 }
  }
  $q.wp += $(if ($q.st -eq 'flutter') { 0.7 } elseif ($q.h -gt 2) { 0.55 } elseif ($q.form -eq 2) { 0.14 } else { 0.1 })
  if ($q.st -in 'type','focus') { $q.cxs = 22.0 }
  if ($rnd.Next(300) -eq 0 -and $q.st -eq 'idle') { $q.wob = 0.7 }
  if (-not $q.blinkAt -or $fr -gt $q.blinkAt+5) { $q.blinkAt=$fr+$rnd.Next(96,230) }
  if ($eye -eq 0 -and $fr -ge $q.blinkAt) { $lid=if ($fr -in $q.blinkAt,($q.blinkAt+5)) {1} else {2} }
  if (-not $q.reducedMotion -and $q.st -in 'idle','look','wave','pet') {
      $nearby=[math]::Abs($mx-$cx) -lt 180*$S -and [math]::Abs($my-$baseY) -lt 126*$S
      if ($nearby -and -not $menuOpen) {
          $eyeDx=Clamp (($mx-$cx)/(30*$S)) -2.2 2.2
          $eyeDy=Clamp (($my-($baseY-13*$S))/(43*$S)) -1.15 .85
          if ($q.st -eq 'look' -and $eyeDy -lt -.8) { $brow=1 }
      }
  }
  $q.gazeX += ($eyeDx-$q.gazeX)*.26
  $q.gazeY += ($eyeDy-$q.gazeY)*.30

  # --- molas (squash & stretch)
  $q.sv = ($q.sv + ($syT - $q.sy)*0.22)*0.82; $q.sy = Clamp ($q.sy + $q.sv) 0.12 1.9
  $q.lv = ($q.lv + ($leanT - $q.lean)*0.18)*0.8; $q.lean += $q.lv
  $q.tip += ($tipT-$q.tip)*0.15; $q.wob *= 0.96; $q.edge *= 0.975
  $q.armR += ($armT-$q.armR)*0.15; $q.armRA = $armA; $q.armL += ($armLT-$q.armL)*0.15; $q.armLA = $armLA
  $q.sxv = (Clamp (1/[math]::Sqrt($q.sy)) 0.68 2.3) * $bias
  if ($q.st -in 'wall','peel') { $q.sxv = Clamp (0.86/[math]::Pow($q.sy,0.66)) 1.0 2.25 }
  if ($q.st -eq 'toy') { Update-ToyBodyContact }
  $blob.cx=$q.cxs; $blob.sx=$q.sxv; $blob.sy=$q.sy; $blob.tip=$q.tip; $blob.lean=$q.lean; $blob.wob=$q.wob; $blob.wobPh=$fr*0.5; $blob.edge=$q.edge; $blob.t=$fr
  $blob.eye=$eye; $blob.mouth=$mouth; $blob.blush=$blush; $blob.eyeDx=$eyeDx; $blob.typing=$tp; $blob.hb=$hb; $blob.armR=$q.armR; $blob.armRA=$q.armRA; $blob.bub=$q.bub; $blob.armL=$q.armL; $blob.armLA=$q.armLA; $blob.ball=$q.ball; $blob.wink=$wink; $blob.form=$(if ($q.ball -gt 0.001) { 0 } else { $q.form }); $blob.hue=$q.hue; $blob.wf=$q.wp; $blob.bottle=$q.bottle; $blob.cap=$q.cap; $blob.glasses=$q.glasses; $blob.snack=$q.snack
  $blob.eyeDx=$q.gazeX; $blob.eyeDy=$q.gazeY; $blob.brow=$brow; $blob.lid=$lid
  Update-GelDeformation
  $blob.faceLagX=if ($q.reducedMotion) {0} else {$gel.faceX}
  $blob.faceLagY=if ($q.reducedMotion) {0} else {$gel.faceY}
  $blob.highlightLag=$blob.faceLagX*.82
  if ($q.st -in 'drag','fall') {
      $fluidTarget=[math]::Min(.9,([math]::Abs($q.vx)+[math]::Abs($q.vh))/28)
      $flowTarget=Clamp ($q.vx/20) -1 1
  } elseif ($q.st -in 'wall','peel','ceil','splat') {
      $fluidTarget=[math]::Max(.28,$q.wob*.75)
      $volumeTarget=Clamp ((.68-$q.sy)*1.6) 0 .90
  }
  if ($q.reducedMotion) { $fluidTarget*=.28; $flowTarget=0; $volumeTarget*=.6 }
  $blob.fluid+=($fluidTarget-$blob.fluid)*.42
  $blob.fluidFlow+=($flowTarget-$blob.fluidFlow)*.32
  $blob.fluidVolume+=($volumeTarget-$blob.fluidVolume)*.45
  $blob.eyeSpread=if ($q.st -eq 'splat' -and -not $q.reducedMotion) { 5*(1-(Clamp (($q.t-8)/21) 0 1)) } else { 0 }
  if ($gel.flash -gt 0) {
      $gel.flash--
      if ($q.st -in 'drag','land','splat','wall','ceil','toy','flinch') {
          $blob.eye=if ($gel.flash -gt 7) {8} elseif ($gel.strain -gt .5) {4} else {7}
          $blob.mouth=if ($gel.flash -gt 9) {11} else {9}
          $blob.brow=-1
      }
  }
  if ($q.st -eq 'boing' -and $q.t -eq 1) { $q.playMemory[0]++ }
  if ($q.st -eq 'pet' -and $q.t -eq 1) { $q.playMemory[1]++; Play-SlimeSound 740 }
  if ($q.dizzyUntil -ge $fr -and $q.st -in 'drag','fall','idle','hop','splat') { $blob.eye=4; $blob.mouth=2 }
  if ($q.blendSadUntil -ge $fr -and $q.st -in 'fall','idle','hop','splat') { $blob.eye=7; $blob.mouth=7 }
  $blob.accessory = $q.accessory
  if ($q.hatChoice -ge 0) { $blob.cap=$q.hatChoice }
  elseif ($q.st -in 'nest','sleep','wake') { $blob.cap=1 }
  # Keep the flattened silhouette and expression visible until the body recovers.
  $blob.impactBare=($q.st -in 'wall','peel','ceil' -or ($q.st -eq 'blend' -and $q.blendBeat -ge 0) -or ($q.st -eq 'splat' -and $q.t -lt $q.landing.length*.8) -or ($q.st -eq 'land' -and $q.sy -lt .9) -or ($q.st -eq 'toy' -and ($q.toy.reverse -gt 0 -or $q.toy.pressure -ge .48)))
  $slowPose=$q.st -in 'idle','sleep','focus'
  if (-not $slowPose -or $fr % 2 -eq 0) { Draw; Update-SplashPalette }

  # --- posicao e overlays
  $baseY = $gy0 - $q.h
  $img.Opacity = $spriteOpacity
  $bx = $q.x; $by = $baseY
  $jx = 0.0; if ($q.shake -gt 0) { $q.shake--; if (-not $q.reducedMotion) { $jx = [math]::Sin($fr*2.7)*[math]::Min(4,$q.shake*0.5) } }; $hd = (19*$q.sy + 23*$q.ball)*$S; $scl.ScaleX = $q.scl; $scl.ScaleY = $q.scl
  if ($q.st -eq 'ceil') { $rot.Angle = 180; [Windows.Controls.Canvas]::SetLeft($img, $q.x - 32*$S); [Windows.Controls.Canvas]::SetTop($img, -44*$S) }
  elseif ($q.st -in 'wall','peel') {
    $px0 = if ($q.side -lt 0) { 0 } else { $sw }; $bx = $px0 - $q.side*$q.wallImpact.pull; $by = $q.py; $ang = if ($q.side -lt 0) { 90 } else { -90 }
    if ($q.st -eq 'peel') { $u = Clamp ($q.t/20) 0 1; $e2 = $u*$u*(3-2*$u); $xt = if ($q.side -lt 0) { 26*$S } else { $sw - 26*$S }
      $ang = $ang*(1-$e2); $bx = $px0 + ($xt-$px0)*$e2; $by = $q.py + ($gy0 - $S - $q.py)*$e2
      if (-not $q.reducedMotion) { $by -= 6*$S*[math]::Sin([math]::PI*$e2) } }
    $rot.Angle = $ang; [Windows.Controls.Canvas]::SetLeft($img, $bx - 32*$S); [Windows.Controls.Canvas]::SetTop($img, $by - 44*$S)
  }
  else { $rot.Angle = $q.spin
    [Windows.Controls.Canvas]::SetLeft($img, $q.x - $q.cxs*$S + $jx); [Windows.Controls.Canvas]::SetTop($img, $baseY - 45*$S - $visualLift) }
  if ($q.wallImpact) { Update-WallGel $bx ($by - $(if ($q.st -eq 'peel') { 3*$S } else { 0 })) }
  if ($gel.splash) { Update-GelSurface }
  Update-GelRibbon
  if ($gel.marks.Count) { Update-GelContacts }
  if ($q.st -eq 'blend' -or $img.Clip) { Update-BlenderBodyClip }
  $shadowHeight=$q.h+$visualLift
  $shadow.Width = 24*$q.sxv*$S*0.95*(1+0.8*$q.ball)*$q.scl*(Clamp (1 - $shadowHeight/360) 0.4 1)
  $shadow.Height = (2.1 + 1.4*(Clamp (1 - $shadowHeight/180) 0 1))*$S
  $shadow.Opacity = if ($q.st -in 'wall','peel','ceil','blend') { 0 } else { 0.28*$spriteOpacity*(Clamp (1 - $shadowHeight/240) 0.05 1) }
  [Windows.Controls.Canvas]::SetLeft($shadow, $q.x - $shadow.Width/2); [Windows.Controls.Canvas]::SetTop($shadow, $gy0 - 3)
  if ($focusBadge.card.Visibility -eq 'Visible') {
      $badgeX=if ($q.x+143 -lt $sw) {$q.x+34} else {$q.x-139}
      [Windows.Controls.Canvas]::SetLeft($focusBadge.card,(Clamp $badgeX 3 ([math]::Max(3,$sw-106))))
      [Windows.Controls.Canvas]::SetTop($focusBadge.card,([math]::Max(5,($baseY-40))))
  }
  if ($fr -gt $q.sayUntil) { Vis $bubble $false }
  else { if ($q.st -eq 'blend') { Set-BlenderSpeechPosition }
    elseif ($q.st -eq 'ceil') { [Windows.Controls.Canvas]::SetLeft($bubble, [math]::Max(0,$q.x - $bubble.ActualWidth/2)); [Windows.Controls.Canvas]::SetTop($bubble, 19*$q.sy*$S + 14) }
    elseif ($q.st -eq 'wall') { [Windows.Controls.Canvas]::SetLeft($bubble, $(if ($q.side -lt 0) { 40 } else { $sw - 40 - $bubble.ActualWidth })); [Windows.Controls.Canvas]::SetTop($bubble, $q.py - 50) }
    else { [Windows.Controls.Canvas]::SetLeft($bubble, [math]::Max(0,$q.x - $bubble.ActualWidth/2)); [Windows.Controls.Canvas]::SetTop($bubble, $baseY - $hd - 14 - [math]::Max(28, $bubble.ActualHeight)) } }
  if ($fr -gt $q.emoUntil) { Vis $emo $false } else { Vis $emo $true; [Windows.Controls.Canvas]::SetLeft($emo, $q.x + 12*$S); [Windows.Controls.Canvas]::SetTop($emo, $baseY - $hd - 36 - 3*[math]::Sin($fr/4)) }
  $fs = (-not $q.reducedMotion -and $q.st -eq 'fall' -and $q.vh -lt -11)
  foreach ($i in 0..3) { $l = $lines[$i]
    if ($fs) { $ln = [math]::Min(70, -$q.vh*3.2); $l.Height = $ln; $l.Opacity = 0.45; [Windows.Controls.Canvas]::SetLeft($l, $q.x - 27 + 18*$i); [Windows.Controls.Canvas]::SetTop($l, $baseY - $hd - $ln - 4 - (($fr*7 + $i*31) % 30)) } else { $l.Opacity = 0 } }
  for ($i=$rings.Count-1; $i -ge 0; $i--) { $r = $rings[$i]; $r.life--
    if ($r.life -le 0) { $cv.Children.Remove($r.el); $rings.RemoveAt($i); continue }
    $u = 1 - $r.life/26; $w = 16 + $u*$r.mw; $r.el.Width = $w; $r.el.Height = $w*$r.fl; $r.el.Opacity = (1-$u)*0.7; $r.el.StrokeThickness = 1 + 3*(1-$u)
    [Windows.Controls.Canvas]::SetLeft($r.el, $r.x - $w/2); [Windows.Controls.Canvas]::SetTop($r.el, $r.y - $w*$r.fl/2) }
  $q.mcs += ($q.mct - $q.mcs)*0.12; $q.pAs += ($q.pAt - $q.pAs)*0.15; $q.pBs += ($q.pBt - $q.pBs)*0.15
  if ($q.mcs -gt 0.03) { $mw = 170*$q.mcs; $mh = 40*$q.mcs
    $mc[0].Width = $mw; $mc[0].Height = $mh; [Windows.Controls.Canvas]::SetLeft($mc[0], $q.x - $mw/2); [Windows.Controls.Canvas]::SetTop($mc[0], $gy0 - $mh/2 - 2); $mc[0].Opacity = 0.9*$q.mcs; $mc[0].StrokeDashOffset = $fr*0.15
    $mc[1].Width = $mw*0.62; $mc[1].Height = $mh*0.62; [Windows.Controls.Canvas]::SetLeft($mc[1], $q.x - $mw*0.31); [Windows.Controls.Canvas]::SetTop($mc[1], $gy0 - $mh*0.31 - 2); $mc[1].Opacity = 0.9*$q.mcs; $mc[1].StrokeDashOffset = -$fr*0.2 }
  else { $mc[0].Opacity = 0; $mc[1].Opacity = 0 }
  foreach ($i in 0..1) { $pss = $(if ($i -eq 0) { $q.pAs } else { $q.pBs }); $pxp = $(if ($i -eq 0) { $q.pA } else { $q.pB }); $pe = $pEl[$i]
    if ($pss -gt 0.03) { $pw = 56*$pss; $ph = 100*$pss; $pe.Width = $pw; $pe.Height = $ph; [Windows.Controls.Canvas]::SetLeft($pe, $pxp - $pw/2); [Windows.Controls.Canvas]::SetTop($pe, $gy0 - $ph); $pe.Opacity = [math]::Min(1, $pss*1.2)
      if ($fr % 2 -eq 0) { $a = $rnd.NextDouble()*6.283; Part ($pxp + [math]::Cos($a)*$pw/2) ($gy0 - $ph/2 + [math]::Sin($a)*$ph/2) (-[math]::Sin($a)*1.2) ([math]::Cos($a)*1.2) 22 4 @('#C9A8FF','#7FE8FF','#FFFFFF')[$rnd.Next(3)] 0.0 $false } }
    else { $pe.Opacity = 0 } }
  if ($q.form -in 1,2,4 -and $q.ball -lt 0.01 -and $q.st -notin 'wall','peel','ceil','flutter','cast','morph' -and $fr % 14 -eq 0) { Part $fxs $fys (($rnd.NextDouble()-0.5)) (-0.4 - 0.4*$rnd.NextDouble()) 36 4 $formCols[[int]$q.form][$rnd.Next($formCols[[int]$q.form].Count)] 0.01 ($rnd.Next(2) -eq 0) }
  if ($q.fruit) {
    Vis $fruitEl $true
    $bob=if ($q.fdrag -or $q.st -eq 'eat' -or $q.fruitFalling -or $q.pomo -eq 'work' -or $q.reducedMotion) {0} else {2*[math]::Sin($fr/12)}
    $frot.Angle=if ($q.reducedMotion) {0} else {$q.fruitAngle}
    if (-not $q.fruitFalling -and $q.st -ne 'eat') { $fsc.ScaleX+=(1-$fsc.ScaleX)*.2; $fsc.ScaleY+=(1-$fsc.ScaleY)*.2 }
    [Windows.Controls.Canvas]::SetLeft($fruitEl,$q.fx-12); [Windows.Controls.Canvas]::SetTop($fruitEl,$q.fy-12+$bob)
  } else { Vis $fruitEl $false }
  if ($q.amb -and $q.pomo -ne 'work' -and $fr % 45 -eq 0) { $ax0 = $rnd.NextDouble()*$sw
    if ($q.amb -eq 'snow') { Part $ax0 (-10) (($rnd.NextDouble()-0.5)*0.5) (0.8 + 0.6*$rnd.NextDouble()) 800 (4 + 3*$rnd.NextDouble()) '#FFFFFF' 0.0 $false }
    elseif ($q.amb -eq 'leaf') { Part $ax0 (-10) (0.3 + 0.5*$rnd.NextDouble()) (0.9 + 0.5*$rnd.NextDouble()) 800 7 @('#E8923A','#C9552B','#D9A441')[$rnd.Next(3)] 0.0 $false }
    else { Part $ax0 (-10) (($rnd.NextDouble()-0.5)*0.8) (0.7 + 0.4*$rnd.NextDouble()) 800 6 @('#FFB8D0','#FFFFFF','#FFD8E8')[$rnd.Next(3)] 0.0 $false } }
  if ($q.special -in 'anonovo','aniv' -and $fr % 120 -eq 40) { Poof ($sw*(0.15 + 0.7*$rnd.NextDouble())) (60 + 200*$rnd.NextDouble()) @('#FFD84A','#FF5C7A','#7FE8FF','#B58CFF','#8DF0B4') 28 }
  if ($q.special -eq 'namorados' -and $fr % 90 -eq 0) { Heart ($rnd.NextDouble()*$sw) ($gy0 - 10) }
  for ($i=$parts.Count-1; $i -ge 0; $i--) { $p = $parts[$i]; $p.life--
    if ($p.life -le 0) { $cv.Children.Remove($p.el); $parts.RemoveAt($i); continue }
    $p.x += $p.vx; $p.y += $p.vy; $p.vy += $p.g; $f0 = $p.life/$p.max; $p.el.Opacity = [math]::Min(1, $f0*1.6)
    if ($p.star) { [Windows.Controls.Canvas]::SetLeft($p.el, $p.x - $p.sz); [Windows.Controls.Canvas]::SetTop($p.el, $p.y - $p.sz) }
    else { $w0 = $p.sz*(0.35 + 0.65*$f0); $p.el.Width = $w0; $p.el.Height = $w0; [Windows.Controls.Canvas]::SetLeft($p.el, $p.x - $w0/2); [Windows.Controls.Canvas]::SetTop($p.el, $p.y - $w0/2) } }
  $dizzy = ($q.dizzyUntil -ge $fr) -or ($q.st -eq 'splat' -and $q.t -lt 60) -or ($q.st -in 'wall','ceil' -and $q.hold -lt 40 -and $q.t -lt 40)
  if ($q.st -eq 'wall') { $stx = if ($q.side -lt 0) { 40 } else { $sw - 40 }; $sty = $q.py - 6 } elseif ($q.st -eq 'ceil') { $stx = $q.x; $sty = 19*$S + 24 } else { $stx = $q.x; $sty = $baseY - 30 }
  foreach ($i in 0..2) { $sv2 = $stars[$i]; if ($dizzy) { Vis $sv2 $true; $a = $q.t/9 + $i*2.09
      [Windows.Controls.Canvas]::SetLeft($sv2, $stx + 22*[math]::Cos($a) - 7); [Windows.Controls.Canvas]::SetTop($sv2, $sty + 7*[math]::Sin($a)) } else { Vis $sv2 $false } }
  for ($i=$drops.Count-1; $i -ge 0; $i--) { $d = $drops[$i]; $d.life--
    if ($d.life -le 0) { $cv.Children.Remove($d.el); $drops.RemoveAt($i); continue }
    if (-not $d.on) { $d.x += $d.vx; $d.y += $d.vy; $d.vy += 0.35; if ($d.y -ge $gy0 - 5) { if ($d.ret) { $d.on = $true } else { $d.vy = 0; $d.vx = 0; $d.y = $gy0 - 5 } } }
    else { $dx = $q.x - $d.x; $d.x += [math]::Sign($dx)*[math]::Min(2.2,[math]::Abs($dx)); if ([math]::Abs($dx) -lt 4) { $d.life = 0 } }
    if ($d.gelTurn) {
        $grounded=$d.on -or ($d.y -ge $gy0-5)
        if ($grounded) {
            $d.el.Width=$d.gelWidth*1.6; $d.el.Height=$d.gelWidth*.46
            $d.gelTurn.Angle=0; $d.flat=$true
        } else {
            $speed=[math]::Sqrt($d.vx*$d.vx+$d.vy*$d.vy)
            $stretch=1+(Clamp ($speed*.10) 0 .8)
            $d.el.Width=$d.gelWidth/[math]::Sqrt($stretch)
            $d.el.Height=$d.gelWidth*$stretch
            if ($speed -gt .4) { $d.gelTurn.Angle=[math]::Atan2($d.vy,$d.vx)*180/[math]::PI-90 }
        }
    }
    $d.x=Clamp $d.x 0 ($sw-$d.el.Width)
    $visibleY=Clamp $d.y 0 ($gy0-$d.el.Height)
    $d.el.Opacity = [math]::Min(0.9, $d.life/20); [Windows.Controls.Canvas]::SetLeft($d.el,$d.x); [Windows.Controls.Canvas]::SetTop($d.el,$visibleY) }
  for ($i=$hearts.Count-1; $i -ge 0; $i--) { $h = $hearts[$i]; $h.life--
    if ($h.life -le 0) { $cv.Children.Remove($h.el); $hearts.RemoveAt($i) }
    else { $h.el.Opacity = $h.life/55; [Windows.Controls.Canvas]::SetTop($h.el, [Windows.Controls.Canvas]::GetTop($h.el) - 0.8); [Windows.Controls.Canvas]::SetLeft($h.el, [Windows.Controls.Canvas]::GetLeft($h.el) + $h.vx) } }
} catch { Add-Content "$env:TEMP\slime-err.log" ("{0} [{1}] {2} @ {3}" -f $q.fr, $q.st, $_.Exception.Message, $_.InvocationInfo.PositionMessage.Split("`n")[1]) } })
$assistantTimer = [Windows.Threading.DispatcherTimer]::new()
$assistantTimer.Interval = [TimeSpan]::FromSeconds(1)
$assistantTimer.Add_Tick({
    try { Tick-Assistant } catch { Write-Warning 'Falha na atualização da agenda ou das preferências.' }
})
function Show-Slime {
    $q.hiddenUntil = [DateTime]::MinValue
    $cv.Visibility = 'Visible'
    $timer.Interval=[TimeSpan]::FromMilliseconds(16)
    $menuHide.Text = 'Ocultar por 30 min'
    Update-Silence
}
function Hide-Slime {
    if ($q.st -eq 'blend') { Hide-Blender }
    if ($q.toy) { Close-SlimeToy }
    $q.hiddenUntil = [DateTime]::Now.AddMinutes(30)
    $cv.Visibility = 'Collapsed'
    $timer.Interval=[TimeSpan]::FromMilliseconds(64)
    if ($q.interactionMenu) { $q.interactionMenu.IsOpen=$false }
    $q.openMenuOnRelease=$false
    if ($q.interactive) {
        $q.interactive=$false
        [void][W]::SetWindowLong($q.hwnd,-20,([W]::GetWindowLong($q.hwnd,-20) -bor 0x20))
    }
    $q.drag = $false; $q.fdrag = $false
    if ($q.st -eq 'drag') { Set-State 'fall' }
    $menuHide.Text = 'Mostrar Slime'
    Update-Silence
}
$tray = [Windows.Forms.NotifyIcon]::new()
$tray.Icon = [Drawing.SystemIcons]::Information
$tray.Text = 'Assistente Slime'
$tray.ContextMenuStrip = [Windows.Forms.ContextMenuStrip]::new()
$menuPreferences = $tray.ContextMenuStrip.Items.Add('Meu Slime')
$menuPreferences.Add_Click({ Open-Preferences })
$menuAgenda = $tray.ContextMenuStrip.Items.Add('Agenda')
$menuAgenda.Add_Click({ Open-Agenda })
$menuTasks = $tray.ContextMenuStrip.Items.Add('Tarefas')
$menuTasks.Add_Click({ Open-Tasks })
$menuNotes = $tray.ContextMenuStrip.Items.Add('Caderno')
$menuNotes.Add_Click({ Open-Notes })
$menuWorld = $tray.ContextMenuStrip.Items.Add('Cantinho mágico')
$menuWorld.Add_Click({ Open-World })
$menuBlender=$tray.ContextMenuStrip.Items.Add('Liquidificador')
$menuBlender.Add_Click({ if ($q.blenderOpen) { Hide-Blender } else { Show-Blender } })
foreach ($kind in 'press','pinball','trampoline') {
    $menuToy=$tray.ContextMenuStrip.Items.Add($slimeToyNames[$kind])
    $menuToy.Tag=$kind
    $menuToy.Add_Click({param($sender,$eventArgs) Toggle-SlimeToy ([string]$sender.Tag)})
}
$menuFood=$tray.ContextMenuStrip.Items.Add('Jogar fruta')
$menuFood.Add_Click({ if (-not $q.fruit -and $q.st -ne 'eat') { Spawn-Fruit } })
$menuCommands = $tray.ContextMenuStrip.Items.Add('Comandos')
$menuCommands.Add_Click({ Open-Ask })
$menuQuiet = $tray.ContextMenuStrip.Items.Add('Modo silencioso')
$menuQuiet.Checked = $q.manualQuiet
$menuQuiet.Add_Click({
    $q.manualQuiet = -not $q.manualQuiet
    $menuQuiet.Checked = $q.manualQuiet
    Update-Silence
    try { Save-State } catch { [void][Windows.MessageBox]::Show('Não foi possível salvar a preferência.') }
})
$menuHide = $tray.ContextMenuStrip.Items.Add('Ocultar por 30 min')
$menuHide.Add_Click({ if ($q.hiddenUntil -gt [DateTime]::Now) { Show-Slime } else { Hide-Slime } })
$menuExit = $tray.ContextMenuStrip.Items.Add('Sair')
$menuExit.Add_Click({ $win.Close() })
$tray.Add_DoubleClick({ Open-Agenda })
$win.Add_Loaded({ $tray.Visible = $true; Set-SlimeScale $q.preferredScale; Update-SlimeContrast; Move-SlimeMonitor $q.monitorName; Update-SlimeFocusBadge; $timer.Start(); $assistantTimer.Start() })
try {
    [void]$win.ShowDialog()
} finally {
    $timer.Stop()
    $assistantTimer.Stop()
    if ($q.asking -and $q.dlg) { $q.dlg.Close() }
    if ($q.agenda) { $q.agenda.Close() }
    if ($q.preferences) { $q.preferences.Close() }
    if ($q.taskWindow) { $q.taskWindow.Close() }
    if ($q.notesWindow) { $q.notesWindow.Close() }
    if ($q.worldWindow) { $q.worldWindow.Close() }
    if ($q.starWindow) { $q.starWindow.Close() }
    try { Save-State } catch { Write-Warning 'Não foi possível salvar o estado ao sair.' }
    $tray.Visible = $false
    $tray.Dispose()
    Stop-DownloadWatcher
    Stop-BlenderAudio
    if ($q.soundPlayer) { $q.soundPlayer.Dispose() }
    if ($q.soundStream) { $q.soundStream.Dispose() }
    $activateEvent.Dispose()
    $instanceLock.Dispose()
}
} finally {
    if ($slimeDpiContext -ne [IntPtr]::Zero) { [void][W]::SetThreadDpiAwarenessContext($slimeDpiContext) }
}
