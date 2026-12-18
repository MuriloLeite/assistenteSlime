# Slime mascot - corpo mole (squash & stretch por mola), pula, esparrama quando cai de alto, muda de forma conforme a situacao.
# Esc = sair.  (MASCOTE_PREVIEW=arquivo.png gera so uma folha dos sprites)
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms
Add-Type -Language CSharp -TypeDefinition @'
using System; using System.Runtime.InteropServices;
public class W {
 [StructLayout(LayoutKind.Sequential)] public struct PT { public int X, Y; }
 [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h,int i);
 [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h,int i,int v);
 [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int k);
 [DllImport("user32.dll")] public static extern bool GetCursorPos(out PT p);
 [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, System.Text.StringBuilder s, int n);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetClassName(IntPtr h, System.Text.StringBuilder s, int n);
 [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 [DllImport("user32.dll")] public static extern uint GetClipboardSequenceNumber(); }

public class Blob {
  public const int W = 64, H = 48; public const double BY = 44.0, W0 = 24, H0 = 19;
  public double cx = 32, sx = 1, sy = 1, tip, lean, wob, wobPh, edge, t, bub, armR, armRA, armL, armLA, hb, eyeDx, ball, wf, fxX, fxY, hX, hY, mX, mY;
  public int eye, mouth, typing, blush, wink, form, hue, bottle, cap, glasses, snack;                 // eye: 0 aberto 1 feliz 2 fechado 3 surpreso 4 tonto | mouth: -1 nenhuma 0 sorriso 1 o 2 reta 3 aberta 4 gatinho 5 bocejo
  int[] b = new int[W*H];
  static readonly int[] pal = { 0, 0x8DF0B4, 0x55D08E, 0x33A874, 0x1F6F57, 0xF2FFF7, 0x16302B, 0xFF8FA8, 0xFF9DB5, 0xC3CAD3, 0x2A3038, 0xA8E2FF, 0x5F6368, 0xDDF6FF, 0xFFFFFF, 0xFFC9DA, 0xFF8FB3, 0xE0608F, 0xFFE066, 0x5B3FA0, 0x7B5CC9, 0xC9A8F5, 0xFFEFFB, 0xFF8A3D, 0xE04B3A };
  static readonly int[][] hues = { new int[]{0x8DF0B4,0x55D08E,0x33A874,0x1F6F57}, new int[]{0xB5E4FF,0x5BA8F0,0x3578C0,0x1F4F8F}, new int[]{0xD8C0FF,0x9B6FE0,0x6A45B0,0x3F2A80}, new int[]{0xFFC4DA,0xFF8FB3,0xE0608F,0x8F2F5F}, new int[]{0xFFF0A0,0xFFD84A,0xE0A820,0x8F6010} };
  int[] pl = new int[25];
  static readonly int[] alpha = { 0, 228, 228, 228, 255, 240, 255, 255, 190, 255, 255, 255, 255, 110, 220, 235, 235, 235, 255, 255, 255, 255, 175, 255, 255 };
  double Ws, Hs;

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
    for(int y=0;y<H;y++) for(int x=0;x<W;x++){
      double px=x+0.5, py=y+0.5, xr=(px-cx)/(Ws/2);
      double m=1+edge*0.28*Math.Sin(xr*6.5+wobPh*0.7)+wob*0.07*Math.Sin(xr*3.2-wobPh)*Math.Min(1.0,sy);
      double v=(BY-py)/(Hs*m); if(v<0||v>1) continue;
      double rowB=BY-py, hw=(Ws/2)*Prof(v)*(0.86+0.14*Math.Min(1.0,rowB/2.0));
      double dxp=px-Cl(v); if(Math.Abs(dxp)>hw) continue;
      double e=1-Math.Abs(dxp)/hw; int c = v<0.2?3 : v<0.55?2 : 1;
      if(e<0.16){ if(dxp>0) c=3; else if(v>0.3) c=1; }
      if(((x+y)&1)==0){ if(v>=0.2&&v<0.27) c=3; else if(v>=0.55&&v<0.62) c=2; }
      b[y*W+x]=c; }
    if(Hs>9){                                   // brilho e bolhas internas
      double hx=Cl(0.72)-Ws*0.27, hy=BY-Hs*0.72, rx=Math.Max(1.3,Ws*0.07), ry=Math.Max(1.3,Hs*0.1);
      for(int y=(int)(hy-ry-1);y<=(int)(hy+ry+1);y++) for(int x=(int)(hx-rx-1);x<=(int)(hx+rx+1);x++){
        double dx=(x+0.5-hx)/rx, dy=(y+0.5-hy)/ry; if(dx*dx+dy*dy<=1 && b[y*W+x]!=0) b[y*W+x]=5; }
      int px2=(int)(hx+rx*2.3), py2=(int)(hy+ry*1.9); if(b[py2*W+px2]!=0) b[py2*W+px2]=5;
      double bx=Cl(0.34)+Ws*0.2, by=BY-Hs*(0.34+0.03*Math.Sin(t*0.05)); if(b[(int)by*W+(int)bx]!=0) Disc(bx,by,1.5,1);
      bx=Cl(0.24)-Ws*0.06; by=BY-Hs*(0.24+0.02*Math.Cos(t*0.07)); if(Hs>12&&b[(int)by*W+(int)bx]!=0) Disc(bx,by,1.0,1); } }

  void ArmTo(double sv,double tx,double ty){
    double sxp=Cl(sv)+Hw(sv)-1, syp=BY-Hs*sv; Cap(sxp,syp,tx,ty,2.3,1.8,2); Disc(tx,ty,2.4,2); Px((int)tx-1,(int)ty-1,1); }
  void ArmAng(int side,double ext,double ang){
    double v=0.38, sxp=Cl(v)+side*(Hw(v)-1), syp=BY-Hs*v, len=9*ext, hx=sxp+side*Math.Cos(ang)*len, hy=syp-Math.Sin(ang)*len;
    Cap(sxp,syp,hx,hy,2.4,1.9,2); Disc(hx,hy,2.5,2); Px((int)hx-1,(int)hy-1,1); hX=hx; hY=hy;
    if(form==1&&side==1){ double dxw=Math.Cos(ang), dyw=-Math.Sin(ang); fxX=hx+dxw*9; fxY=hy+dyw*9; Cap(hx,hy,fxX,fxY,0.8,0.8,12); Disc(fxX,fxY,1.3,18); } }

  void Eye(int type,int x,int y,int eh){
    switch(type){
      case 0: Rect(x,y,3,eh,6); Px(x,y,5); break;
      case 1: Px(x+1,y,6); Px(x,y+1,6); Px(x+2,y+1,6); break;
      case 2: Rect(x,y+eh/2,3,1,6); break;
      case 3: Rect(x,y-1,3,eh+2,6); Px(x,y-1,5); Px(x+1,y,5); break;
      case 4: Px(x,y,6); Px(x+2,y,6); Px(x+1,y+1,6); Px(x,y+2,6); Px(x+2,y+2,6); break;
      case 5: Px(x,y,7); Px(x+2,y,7); Rect(x,y+1,3,1,7); Px(x+1,y+2,7); break;
      case 6: Px(x+1,y-1,18); Rect(x,y,3,1,18); Px(x+1,y+1,18); break; } }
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
      case 10: Rect(x-1,y,3,3,6); Px(x,y+1,7); break; } }
  void Face(){
    int ey=(int)Math.Round(BY-Hs*0.56), exs=(int)Math.Max(3,Math.Min(9,Math.Round(Ws*0.2))), ecx=(int)Math.Round(Cl(0.5)+eyeDx);
    int eh=(int)Math.Max(2,Math.Min(5,Math.Round(3.6*Math.Min(1.15,sy)))); if(Hs<8) eh=2;
    int my=(int)Math.Max(ey+eh+1,Math.Round(BY-Hs*0.33));
    Eye(eye,ecx-exs-1,ey,eh); Eye(wink>0?1:eye,ecx+exs-1,ey,eh);
    mX=ecx; mY=my; if(mouth>=0) Mouth(mouth,ecx,my);
    if(blush>0){ Rect(ecx-exs-3,my-1,3,2,8); Rect(ecx+exs+1,my-1,3,2,8); } }

  void Laptop(){
    Rect(35,(int)BY-3,22,1,9); Rect(35,(int)BY-2,22,2,10);
    Cap(55,BY-3,57.5,BY-25,1.0,1.0,9); Cap(53.8,BY-3.5,56.2,BY-23.5,0.7,0.7,11); }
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
  void Wings(int kind){
    double open=0.55+0.45*Math.Sin(wf);
    for(int s=-1;s<=1;s+=2){
      double ax=Cl(0.6)+s*(Hw(0.6)-3), ay=BY-Hs*0.6;
      if(kind==1){
        double a1=0.5+0.55*open, L1=12+2*open, a2=-0.1-0.25*open, L2=8;
        double t1x=ax+s*Math.Cos(a1)*L1, t1y=ay-Math.Sin(a1)*L1, t2x=ax+s*Math.Cos(a2)*L2, t2y=ay-Math.Sin(a2)*L2;
        Blade(ax,ay,t1x,t1y,4.6); Blade(ax,ay+1,t2x,t2y,3.2);
        if(s==1){ fxX=t1x; fxY=t1y; } }
      else {
        double a=0.45+0.6*open, L=13, tx=ax+s*Math.Cos(a)*L, ty=ay-Math.Sin(a)*L, bx2=ax+s*L*0.55, by2=ay+4+2*open;
        Tri(ax,ay-1,tx,ty,bx2,by2,23); Cap(ax,ay,tx,ty,0.9,0.9,24); Cap(tx,ty,bx2,by2,0.9,0.9,24); Cap(ax,ay,bx2,by2,0.8,0.8,24); } } }
  void Hat(){
    double tx=Cl(0.95), ty=BY-Hs*0.92, bw=Math.Max(6.0,Ws*0.32);
    Tri(tx-bw,ty+1,tx+bw,ty+1,tx+3,ty-14,20); Tri(tx+1,ty+1,tx+bw,ty+1,tx+3,ty-14,19);
    Rect((int)(tx-bw-3),(int)ty+1,(int)(bw*2+7),2,19); Rect((int)(tx-bw-2),(int)ty,(int)(bw*2+5),1,20);
    Rect((int)(tx-bw*0.7),(int)ty-1,(int)(bw*1.4),1,18);
    int sx=(int)tx+1, sy=(int)ty-7; Px(sx,sy-1,18); Rect(sx-1,sy,3,1,18); Px(sx,sy+1,18); }
  void Dragon(){
    double tx=Cl(0.95), ty=BY-Hs*0.95, ho=Math.Min(4.0,Ws*0.16);
    Tri(tx-ho-2,ty+2,tx-ho+1.5,ty+2,tx-ho-3,ty-5,9); Tri(tx+ho-1.5,ty+2,tx+ho+2,ty+2,tx+ho+3,ty-5,9);
    for(int i=0;i<3;i++){ double v=0.72-i*0.22, sx0=Cl(v)-Hw(v)+1, sy0=BY-Hs*v; Tri(sx0,sy0-2,sx0,sy0+2,sx0-4,sy0-1,24); }
    double bx0=Cl(0.12)-Hw(0.12)+1; Cap(bx0,BY-3,bx0-6,BY-6,2.0,1.0,2); Tri(bx0-8,BY-9,bx0-8,BY-4,bx0-12,BY-7,24); }
  void Horn(){
    double tx=Cl(0.95)+1, ty=BY-Hs*0.95;
    for(int j=0;j<10;j++){ double w=2.2*(1-j/10.0)+0.4; int y=(int)(ty+1-j); for(int x=(int)Math.Floor(tx-w);x<=(int)Math.Ceiling(tx+w);x++) Px(x,y,(j%3==1)?5:18); }
    fxX=tx; fxY=ty-10; }
  void Mane(){
    double hx=Cl(0.8)-Hw(0.8)*0.75, hy=BY-Hs*0.8; int[] mc={7,11,18,21,7};
    for(int i=0;i<5;i++) Disc(hx-i*0.8+(i%2)*0.6, hy+i*3.2, 2.6-i*0.2, mc[i]); }
  void Cap(){
    double tx=Cl(0.95), ty=BY-Hs*0.92, bw=Math.Max(6.0,Ws*0.3);
    switch(cap){
      case 1: Tri(tx-bw,ty+1,tx+bw,ty+1,tx+9,ty-6,20); Rect((int)(tx-bw-1),(int)ty,(int)(bw*2+2),2,14); Disc(tx+9,ty-5,2.2,14); break;
      case 2: Tri(tx-bw,ty+1,tx+bw,ty+1,tx+8,ty-8,24); Rect((int)(tx-bw-1),(int)ty,(int)(bw*2+2),2,14); Disc(tx+9,ty-8,2.2,14); break;
      case 3: Disc(tx,ty-2,4.6,23); Rect((int)tx-1,(int)ty-9,2,3,3); Px((int)tx-2,(int)ty-3,19); Px((int)tx+1,(int)ty-3,19); Rect((int)tx-1,(int)ty,3,1,19); break;
      case 4: for(int j=0;j<12;j++){ double w=bw*0.7*(1-j/12.0); int y=(int)(ty+1-j); for(int x=(int)Math.Floor(tx-w);x<=(int)Math.Ceiling(tx+w);x++) Px(x,y,((j/3)%2==0)?7:18); } Disc(tx,ty-12,1.8,11); break;
      case 5: Rect((int)(tx-bw-5),(int)ty+1,(int)(bw*2+10),2,18); Rect((int)(tx-bw*0.6),(int)ty-3,(int)(bw*1.2),4,18); Rect((int)(tx-bw*0.6),(int)ty-1,(int)(bw*1.2),1,24); break;
      case 6: Tri(tx-bw,ty+1,tx+bw,ty+1,tx,ty-7,11); Rect((int)(tx-bw-1),(int)ty,(int)(bw*2+2),2,14); Disc(tx,ty-8,2.0,14); break;
      case 7: Disc(tx-5,ty,2.0,7); Disc(tx-1,ty-1.5,2.2,18); Disc(tx+4,ty-0.5,2.0,5); Disc(tx-3,ty+0.5,1.0,2); Disc(tx+1.5,ty,1.0,2); break;
      case 8: Tri(tx-3,ty+1,tx+5,ty-1,tx+1,ty-6,23); Tri(tx+1,ty+1,tx+5,ty-1,tx+1,ty-6,24); break; } }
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

  public byte[] Render(){
    Array.Copy(pal,pl,pal.Length); int[] hh=hues[hue]; pl[1]=hh[0]; pl[2]=hh[1]; pl[3]=hh[2]; pl[4]=hh[3];
    Array.Clear(b,0,b.Length); Ws=W0*sx; Hs=H0*sy; Ws=Math.Min(Ws,56);
    if(form==2) Wings(1); else if(form==3) Wings(2);
    if(ball>0.001) Ball(); else Body();
    if(typing>0){ Laptop(); ArmTo(0.45,37,BY-5.5-hb*2.5); ArmTo(0.25,42,BY-5.5-(1-hb)*2.5); }
    else { if(armR>0.03) ArmAng(1,armR,armRA); else if(form==1) ArmAng(1,0.55,0.2); if(armL>0.03) ArmAng(-1,armL,armLA); }
    if(ball>0.25) FaceBig(); else Face(); if(bub>0.05) Bubble();
    if(ball<0.001){ if(form==1) Hat(); else if(form==3) Dragon(); else if(form==4){ Horn(); Mane(); } else if(cap>0) Cap(); if(glasses>0) Glasses(); if(snack>0) Snack(); if(bottle>0) Bottle(); }
    byte[] o=new byte[W*H*4];
    for(int y=0;y<H;y++) for(int x=0;x<W;x++){
      int c=b[y*W+x];
      if(c==0){ bool e=false; int[] d={-1,0,1,0,0,-1,0,1};
        for(int k=0;k<4&&!e;k++){ int nx=x+d[k*2], ny=y+d[k*2+1]; if(nx<0||nx>=W||ny<0||ny>=H) continue; int n=b[ny*W+nx]; if((n>=1&&n<=3)||(n>=9&&n<=12)||(n>=15&&n<=17)||(n>=19&&n<=24&&n!=22)||n==7||n==18) e=true; }
        if(e) c=4; }
      if(c==0) continue; int v=pl[c], i=(y*W+x)*4; o[i]=(byte)(v&255); o[i+1]=(byte)((v>>8)&255); o[i+2]=(byte)((v>>16)&255); o[i+3]=(byte)alpha[c];
      // pre-multiplica o alfa (Pbgra32)
      int a=alpha[c]; o[i]=(byte)(o[i]*a/255); o[i+1]=(byte)(o[i+1]*a/255); o[i+2]=(byte)(o[i+2]*a/255); }
    return o; }
}
'@

$S = 2; $FW = [Blob]::W; $FH = [Blob]::H; $BYr = [Blob]::BY
$wb = [Windows.Media.Imaging.WriteableBitmap]::new($FW,$FH,96,96,[Windows.Media.PixelFormats]::Pbgra32,$null)
$rc = [Windows.Int32Rect]::new(0,0,$FW,$FH)
$blob = New-Object Blob
function Draw { $wb.WritePixels($rc, $blob.Render(), $FW*4, 0) }

if ($env:MASCOTE_PREVIEW) {
  $list = @(@{},@{sy=.7;eye=1;mouth=3},@{sy=1.3;sx=.88;eye=3;mouth=1;tip=.4},@{sy=.2;sx=2.2;eye=4;mouth=2;edge=1;wob=1},@{sy=.52;sx=1.39;eye=2;mouth=-1;bub=.9;blush=1},
            @{typing=1;cx=22;eyeDx=1;mouth=1;hb=1},@{sy=1.45;sx=.83;tip=.85;eye=3;mouth=1;wob=.6},@{sy=.84;sx=1.1;eye=1;mouth=3;blush=1;lean=.4},@{armR=1;armRA=.9;mouth=3;eye=0},
            @{sy=1.5;sx=.8;mouth=5;eye=2},@{sy=1.2;eye=0;mouth=1;bub=.7},@{sy=.6;sx=1.3;eye=2;mouth=0;blush=1},
            @{ball=.45;eye=3;mouth=10},@{ball=1;eye=1;mouth=3;blush=1},@{eye=5;mouth=6;blush=1;wink=1},@{eye=6;mouth=8;blush=1;bub=.5},@{eye=0;mouth=7;sy=.9},
            @{ball=.5;eye=2;mouth=1;blush=1},@{ball=1;eye=0;mouth=0;blush=1},@{ball=1;eye=3;mouth=1;blush=1},@{ball=1;eye=1;mouth=8;blush=1},
            @{form=1;eye=0;mouth=3;blush=1},@{form=2;eye=1;mouth=3;blush=1;wf=1.3},@{form=3;eye=0;mouth=0;wf=1.3},@{form=4;eye=1;mouth=3;blush=1},@{hue=1;eye=0;mouth=0},@{hue=3;eye=1;mouth=3;armR=1;armRA=1.2;bottle=7},@{form=1;armR=1;armRA=1.3;eye=1;mouth=3},@{hue=4;eye=1;mouth=3},
            @{glasses=1;eye=0;mouth=0},@{snack=1;eye=0;mouth=0},@{cap=1;eye=2;mouth=-1;sy=.8},
            @{cap=2;eye=1;mouth=3},@{cap=3;eye=0;mouth=3},@{cap=4;eye=1;mouth=3},@{cap=5;eye=0;mouth=0},@{cap=6;eye=0;mouth=3},@{cap=7;eye=1;mouth=3},@{cap=8;eye=0;mouth=0})
  $z = 5; $dv = [Windows.Media.DrawingVisual]::new(); [Windows.Media.RenderOptions]::SetBitmapScalingMode($dv,'NearestNeighbor')
  $dc = $dv.RenderOpen(); $dc.DrawRectangle([Windows.Media.Brushes]::SlateGray,$null,[Windows.Rect]::new(0,0,4*$FW*$z,10*$FH*$z))
  for ($i=0; $i -lt $list.Count; $i++) { $blob = New-Object Blob; foreach ($k in $list[$i].Keys) { $blob.$k = $list[$i][$k] }
    Draw; $c = $wb.Clone(); $dc.DrawImage($c, [Windows.Rect]::new(($i%4)*$FW*$z, [math]::Floor($i/4)*$FH*$z, $FW*$z, $FH*$z)) }
  $dc.Close(); $rt = [Windows.Media.Imaging.RenderTargetBitmap]::new(4*$FW*$z,10*$FH*$z,96,96,[Windows.Media.PixelFormats]::Pbgra32); $rt.Render($dv)
  $enc = [Windows.Media.Imaging.PngBitmapEncoder]::new(); $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($rt))
  $fs = [IO.File]::Create($env:MASCOTE_PREVIEW); $enc.Save($fs); $fs.Close(); return }

$bc = @{}
function Brush($hex) { if (-not $bc.ContainsKey($hex)) { $bc[$hex] = [Windows.Media.BrushConverter]::new().ConvertFromString($hex) }; $bc[$hex] }
function Vis($el, $on) { $el.Visibility = if ($on) {'Visible'} else {'Collapsed'} }
function Clamp([double]$v, [double]$a, [double]$b) { [math]::Max($a, [math]::Min($b, $v)) }

# ---- elementos visuais
$cv = [Windows.Controls.Canvas]::new()
$shadow = [Windows.Shapes.Ellipse]::new(); $shadow.Height = 6; $shadow.Fill = [Windows.Media.Brushes]::Black
$img = [Windows.Controls.Image]::new(); $img.Source = $wb; $img.Width=$FW*$S; $img.Height=$FH*$S; $img.Stretch='Fill'
[Windows.Media.RenderOptions]::SetBitmapScalingMode($img,'NearestNeighbor')
$rot = [Windows.Media.RotateTransform]::new(0, 32*$S, 44*$S); $scl = [Windows.Media.ScaleTransform]::new(1, 1, 32*$S, 40*$S)
$tg = [Windows.Media.TransformGroup]::new(); [void]$tg.Children.Add($scl); [void]$tg.Children.Add($rot); $img.RenderTransform = $tg
$trail2 = [Windows.Shapes.Rectangle]::new(); $trail2.Width = 4; $trail2.RadiusX = 2; $trail2.RadiusY = 2; $trail2.Fill = Brush '#B8FFD6'; $trail2.Opacity = 0
$trail = [Windows.Shapes.Rectangle]::new(); $trail.Width = 12; $trail.RadiusX = 5; $trail.RadiusY = 5; $trail.Fill = Brush '#55D08E'; $trail.Opacity = 0
$bt = [Windows.Controls.TextBlock]::new(); $bt.FontSize=12; $bt.FontWeight='Bold'; $bt.Foreground = Brush '#222222'; $bt.TextWrapping = 'Wrap'; $bt.MaxWidth = 260
$bubble = [Windows.Controls.Border]::new(); $bubble.Background=[Windows.Media.Brushes]::White; $bubble.CornerRadius=[Windows.CornerRadius]::new(7)
$bubble.Padding=[Windows.Thickness]::new(6,1,6,1); $bubble.BorderBrush = Brush '#444444'; $bubble.BorderThickness=[Windows.Thickness]::new(1.5); $bubble.Child=$bt
$zzz = [Windows.Controls.TextBlock]::new(); $zzz.FontSize=16; $zzz.FontWeight='Bold'; $zzz.Foreground = Brush '#BFD7FF'
$stars = @(); foreach ($i in 0..2) { $tb = [Windows.Controls.TextBlock]::new(); $tb.Text = [string][char]0x2605; $tb.FontSize = 14; $tb.Foreground = Brush '#FFD84A'; $stars += $tb }
foreach ($e in $trail,$trail2,$shadow,$img) { [void]$cv.Children.Add($e) }; foreach ($e in $stars) { [void]$cv.Children.Add($e) }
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
$fBody = [Windows.Shapes.Ellipse]::new(); $fBody.Width = 22; $fBody.Height = 21; $fBody.Fill = Brush '#E8423F'; [Windows.Controls.Canvas]::SetLeft($fBody,1); [Windows.Controls.Canvas]::SetTop($fBody,3)
$fHi = [Windows.Shapes.Ellipse]::new(); $fHi.Width = 6; $fHi.Height = 4; $fHi.Fill = [Windows.Media.Brushes]::White; $fHi.Opacity = 0.6; [Windows.Controls.Canvas]::SetLeft($fHi,5); [Windows.Controls.Canvas]::SetTop($fHi,7)
$fStem = [Windows.Shapes.Rectangle]::new(); $fStem.Width = 2; $fStem.Height = 5; $fStem.Fill = Brush '#6B4423'; [Windows.Controls.Canvas]::SetLeft($fStem,11); [Windows.Controls.Canvas]::SetTop($fStem,0)
$fLeaf = [Windows.Shapes.Ellipse]::new(); $fLeaf.Width = 8; $fLeaf.Height = 5; $fLeaf.Fill = Brush '#55D08E'; [Windows.Controls.Canvas]::SetLeft($fLeaf,13); [Windows.Controls.Canvas]::SetTop($fLeaf,1)
foreach ($e0 in $fBody,$fHi,$fStem,$fLeaf) { [void]$fruitEl.Children.Add($e0) }
$fsc = [Windows.Media.ScaleTransform]::new(1, 1, 12, 12); $fruitEl.RenderTransform = $fsc; [void]$cv.Children.Add($fruitEl)
$formCols = @{ 0=@('#FFFFFF','#CFF3FF'); 1=@('#B58CFF','#FFD84A','#FFFFFF'); 2=@('#FFB8F0','#BFFFE0','#FFFFFF','#FFF2A8'); 3=@('#FF8A3D','#FFD84A','#FF5A1F'); 4=@('#FF8FB3','#A8E2FF','#FFE066','#B58CFF','#8DF0B4') }
$stains = New-Object System.Collections.ArrayList; $hearts = New-Object System.Collections.ArrayList; $drops = New-Object System.Collections.ArrayList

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
$keys = @(8,9,13) + (32..90) + (96..111) + (186..226)

$notesFile = Join-Path $PSScriptRoot 'notas.txt'; $remFile = Join-Path $PSScriptRoot 'lembretes.txt'; $endHour = 18
$rem = New-Object System.Collections.ArrayList; $done = @{}
if (Test-Path $remFile) { foreach ($ln in (Get-Content $remFile -Encoding UTF8)) { $pr = $ln -split '\|',2; if ($pr.Count -eq 2) { try { [void]$rem.Add(@{ due=[DateTime]::new([int64]$pr[0]); text=$pr[1] }) } catch {} } } }
$stateFile = Join-Path $PSScriptRoot 'estado.txt'
function Get-Lvl { $n = 1; foreach ($th in 20,60,130,250) { if ($q.xp -ge $th) { $n++ } }; $n }
function Save-State { Set-Content $stateFile @(('xp=' + [math]::Round($q.xp,1).ToString([Globalization.CultureInfo]::InvariantCulture)), ('fed=' + $q.fedAt.Ticks), ('bday=' + $q.bday), ('weather=' + [int]$q.weather), ('last=' + $q.lastDay)) -Encoding UTF8 }
$sv = @{}; if (Test-Path $stateFile) { foreach ($ln in (Get-Content $stateFile -Encoding UTF8)) { $kv = $ln -split '=',2; if ($kv.Count -eq 2) { $sv[$kv[0]] = $kv[1] } } }
$q.xp = $(if ($sv.xp) { [double]$sv.xp } else { 0.0 }); $q.fedAt = $(if ($sv.fed) { [DateTime]::new([int64]$sv.fed) } else { [DateTime]::Now.AddMinutes(-30) }); $q.bday = [string]$sv.bday; $q.weather = ($sv.weather -ne '0'); $q.lastDay = [string]$sv.last; $q.lvl = Get-Lvl
$dlDir = Join-Path $env:USERPROFILE 'Downloads'; $seen = New-Object 'System.Collections.Generic.HashSet[string]'
function Say($text, $frames) { $bt.Text = $text; $q.sayUntil = $q.fr + $frames; Vis $bubble $true }
function Heart($px, $py) {
  $tb = [Windows.Controls.TextBlock]::new(); $tb.Text = [string][char]0x2665; $tb.Foreground = Brush '#FF5C7A'; $tb.FontSize = 13
  [Windows.Controls.Canvas]::SetLeft($tb,$px); [Windows.Controls.Canvas]::SetTop($tb,$py); [void]$cv.Children.Add($tb)
  [void]$hearts.Add(@{ el=$tb; life=55; vx=($rnd.NextDouble()-0.5) }) }
function Droplets($n, $px, $py, $color, $ret, $full) {
  foreach ($i in 1..$n) { $e = [Windows.Shapes.Ellipse]::new(); $e.Width=7; $e.Height=7; $e.Fill = Brush $color; $e.Opacity = 0.9
    [void]$cv.Children.Add($e); $a = $(if ($full) { 2*[math]::PI*$rnd.NextDouble() } else { -[math]::PI*$rnd.NextDouble() }); $sp = 2.5 + 3.5*$rnd.NextDouble()
    [void]$drops.Add(@{ el=$e; x=$px; y=$py; vx=[math]::Cos($a)*$sp*1.4; vy=[math]::Sin($a)*$sp; life=60; ret=$ret; on=$false }) } }
function Set-State($new) {
  $q.st = $new; $q.t = 0; $q.sub = 0; $q.subT = 0; $q.happy = $false
  if ($new -notin 'inflate','float') { $q.ball = 0.0; $q.bv = 0.0 }; $q.bub = 0.0
  if ($new -ne 'portal') { $q.scl = 1.0; $q.spin = 0.0 }; if ($new -ne 'potion') { $q.bottle = 0 }; if ($new -ne 'cast') { $q.mct = 0.0 }
  if ($new -notin 'type','focus') { $q.cxs = 32.0 }
  Vis $zzz ($new -eq 'sleep')
  switch ($new) {
    'idle'    { $q.left = 110 + $rnd.Next(200) }
    'hop'     { $q.hops = 2 + $rnd.Next(4); $q.hopV = (9 + 3*$rnd.NextDouble()) * $(if ($q.mood -lt 30) { 0.75 } else { 1.0 }); $q.hopVx = 2 + 1.5*$rnd.NextDouble(); if ($rnd.Next(2)) { $q.dir = -$q.dir } }
    'excited' { $q.hops = 3 + $rnd.Next(3); $q.hopV = 7.5; $q.hopVx = 0; $q.happy = $true }
    'boing'   { $q.hops = 1; $q.hopV = 13; $q.hopVx = 0; $q.happy = ($q.mood -ge 30); Mood 1; Say ($(if ($q.mood -ge 70) { 'Hihi!' } elseif ($q.mood -lt 30) { 'Hm?' } else { 'Boing!' })) 60 }
    'wave'    { $q.left = 140 }
    'stretch' { $q.left = 110 }
    'cast'    { $q.mct = 1.0 }
    'flutter' { $q.fh = 90 + $rnd.Next(140); $q.left = 300 + $rnd.Next(150); $q.vh = 1.0; if ($rnd.Next(2)) { $q.dir = -$q.dir } }
    'gallop'  { $q.dir = $(if ($q.x -gt $sw/2) { -1 } else { 1 }); $q.left = 120 + $rnd.Next(60) }
    'potion'  { $q.pcol = 1 + $rnd.Next(4); if ($q.pcol -eq $q.hue) { $q.pcol = 1 + ($q.pcol % 4) }; $q.bottle = @(0,11,21,7,18)[$q.pcol] }
    'portal'  { $q.pA = Clamp ($q.x + $q.dir*130) $minX $maxX; if ([math]::Abs($q.pA - $q.x) -lt 70) { $q.pA = Clamp ($q.x - $q.dir*130) $minX $maxX }
                $q.pB = $(if ($q.x -lt $sw/2) { $sw*0.55 + $rnd.NextDouble()*($sw*0.4-60) } else { 60 + $rnd.NextDouble()*($sw*0.4-60) }); $q.pB = Clamp $q.pB $minX $maxX; $q.pAt = 1.0; $q.pBt = 0.0 }
    'startle' { $q.hops = 1; $q.hopV = 10; $q.hopVx = 2.8; $q.happy = $false; Emo '!' '#FF5C7A' 50 }
    'giggle'  { $q.left = 80; $q.shake = 14; Mood 4; Say 'Hihihi!' 60 }
    'look'    { $q.left = 150 }
    'kiss'    { $q.left = 100 }
    'dance'   { $q.left = 260 }
    'yawn'    { Say 'Aaahh~' 60 }
    'float'   { $q.fh = 140 + $rnd.Next([int][math]::Max(60, [math]::Min(300, $gy0 - 330))); $q.left = 330 + $rnd.Next(220); $q.vh = 0.5; if ($rnd.Next(2)) { $q.dir = -$q.dir }; Say 'Wheee~' 60 }
    'splat'   { $q.left = 110 }
    'type'    { $q.cxs = 22.0 }
    'focus'   { $q.cxs = 22.0 }
    'alert'   { if ($q.akind -eq 'water') { $q.bottle = 11 } }
  } }
function Stain($side, $py, $pw) {
  $els = @(); $mh = 56 + 34*$pw
  $defs = @(,@(0.0, 0.0, 18.0, $mh))
  foreach ($i in 1..7) { $sz = 4 + 6*$rnd.NextDouble(); $defs += ,@((8 + 36*$rnd.NextDouble()), (($rnd.NextDouble()-0.5)*120*$pw), $sz, $sz) }
  foreach ($d0 in $defs) { $e = [Windows.Shapes.Ellipse]::new(); $e.Width = $d0[2]; $e.Height = $d0[3]; $e.Fill = Brush '#55D08E'; $e.Opacity = 0.5
    [Windows.Controls.Canvas]::SetLeft($e, $(if ($side -lt 0) { $d0[0] - 4 } else { $sw - $d0[0] - $d0[2] + 4 })); [Windows.Controls.Canvas]::SetTop($e, $py + $d0[1] - $d0[3]/2)
    $cv.Children.Insert(0,$e); $els += $e }
  [void]$stains.Add(@{ els=$els; life=420 }) }
function WallSplash($side, $px, $py, $n) {
  foreach ($i in 1..$n) { $e = [Windows.Shapes.Ellipse]::new(); $e.Width=6; $e.Height=6; $e.Fill = Brush '#55D08E'; $e.Opacity = 0.9; [void]$cv.Children.Add($e)
    $a = ($rnd.NextDouble()-0.5)*1.8; $sp = 3 + 4*$rnd.NextDouble()
    [void]$drops.Add(@{ el=$e; x=$px; y=$py; vx=(-$side*[math]::Cos($a)*$sp); vy=([math]::Sin($a)*$sp - 1); life=70; ret=$false; on=$false }) } }
function Drip($px, $py) {
  $e = [Windows.Shapes.Ellipse]::new(); $e.Width=5; $e.Height=7; $e.Fill = Brush '#55D08E'; $e.Opacity = 0.9; [void]$cv.Children.Add($e)
  [void]$drops.Add(@{ el=$e; x=$px; y=$py; vx=0.0; vy=0.5; life=90; ret=$false; on=$false }) }
function Start-Ceil {
  $pw = Clamp ([math]::Abs($q.vh)/9) 0.4 1.2
  $q.hold = 0; $q.woff = $q.x - $q.pmx
  $q.vx = 0.0; $q.vh = 0.0; $q.sy = 0.14; $q.sv = 0.0; $q.wob = 1.0; $q.edge = 1.0; Set-State 'ceil'; Mood (-8); Say ($(if ($q.mood -lt 40) { 'Ai!! Doeu!!' } else { 'Ai!' })) 50
  $els = @(); $w0 = 56 + 30*$pw
  $defs = @(,@(0.0, 0.0, $w0, 16.0)); foreach ($i in 1..7) { $sz = 4 + 6*$rnd.NextDouble(); $defs += ,@((($rnd.NextDouble()-0.5)*130*$pw), (8 + 30*$rnd.NextDouble()), $sz, $sz) }
  foreach ($d0 in $defs) { $e = [Windows.Shapes.Ellipse]::new(); $e.Width = $d0[2]; $e.Height = $d0[3]; $e.Fill = Brush '#55D08E'; $e.Opacity = 0.5
    [Windows.Controls.Canvas]::SetLeft($e, $q.x + $d0[0] - $d0[2]/2); [Windows.Controls.Canvas]::SetTop($e, $d0[1] - 8); $cv.Children.Insert(0,$e); $els += $e }
  [void]$stains.Add(@{ els=$els; life=420 })
  foreach ($i in 1..(6 + [int](6*$pw))) { $e = [Windows.Shapes.Ellipse]::new(); $e.Width=6; $e.Height=6; $e.Fill = Brush '#55D08E'; $e.Opacity = 0.9; [void]$cv.Children.Add($e)
    [void]$drops.Add(@{ el=$e; x=$q.x; y=14.0; vx=(($rnd.NextDouble()-0.5)*7); vy=(1 + 3*$rnd.NextDouble()); life=70; ret=$false; on=$false }) } }
function Start-Wall($side) {
  $side = [int]$side
  $pw = Clamp ([math]::Abs($q.vx)/9) 0.4 1.2
  $q.side = $side; $q.py = Clamp ($gy0 - $q.h - 12*$S) 70 ($gy0 - 50); $q.trailTop = $q.py; $q.vx = 0.0; $q.vh = 0.0; $q.vs = 0.0
  $q.hold = 0; $q.woff = $q.py - $q.pmy
  $q.sy = 0.14; $q.sv = 0.0; $q.wob = 1.0; $q.edge = 1.0; Set-State 'wall'; Mood (-8); Say ($(if ($q.mood -lt 40) { 'Ai!! Doeu!!' } else { 'Aah!' })) 50
  Stain $side $q.py $pw; WallSplash $side $(if ($side -lt 0) { 6 } else { $sw - 6 }) $q.py (6 + [int](6*$pw)) }
function Emo($t, $c, $f) { $emo.Text = $t; $emo.Foreground = Brush $c; $q.emoUntil = $q.fr + $f }
function Mood($d) { $o = $q.mood; $q.mood = Clamp ($o + $d) 0 100
  if ($d -gt 0) { $ol = $q.lvl; $q.xp += $d*0.25; $q.lvl = Get-Lvl; if ($q.lvl -gt $ol) { LevelUp } }
  if ($o -lt 80 -and $q.mood -ge 80) { Emo ([string][char]0x2665) '#FF5C7A' 90 } elseif ($o -ge 25 -and $q.mood -lt 25) { Emo ([string][char]0x2026) '#9FD8FF' 120 } }
function Speak($happy, $neutral, $sad) { $l = if ($q.mood -ge 65) { $happy } elseif ($q.mood -lt 35) { $sad } else { $neutral }; Say ($l[$rnd.Next($l.Count)]) 90 }
function Tear($px, $py) { $e = [Windows.Shapes.Ellipse]::new(); $e.Width=4; $e.Height=6; $e.Fill = Brush '#8FD3FF'; $e.Opacity = 0.9; [void]$cv.Children.Add($e)
  [void]$drops.Add(@{ el=$e; x=$px; y=$py; vx=0.0; vy=0.2; life=45; ret=$false; on=$false }) }
function Ring($px, $py, $color, $mw, $fl) { $e = [Windows.Shapes.Ellipse]::new(); $e.Stroke = Brush $color; $e.StrokeThickness = 3; [void]$cv.Children.Add($e)
  [void]$rings.Add(@{ el=$e; x=$px; y=$py; mw=$mw; fl=$fl; life=26 }) }
function Start-Pop {
  $cxp = $q.x; $cyp = $gy0 - $q.h - (11 + 10*$q.ball)*$S
  Droplets 10 $cxp $cyp '#55D08E' $false $true; Droplets 8 $cxp $cyp '#8DF0B4' $false $true; Ring $cxp $cyp '#8DF0B4' 150 1.0
  $q.ball = 0.0; $q.sy = 0.55; $q.sv = 0.0; $q.wob = 1.0; $q.shake = 8; $q.vx = ($rnd.NextDouble()-0.5)*3; $q.vh = 1.5
  Set-State 'fall'; Say 'POP!' 45 }
function Part([double]$px, [double]$py, [double]$vx, [double]$vy, [int]$life, [double]$size, [string]$color, [double]$grav, [bool]$star) {
  if ($parts.Count -gt 170) { return }
  if ($star) { $e = [Windows.Controls.TextBlock]::new(); $e.Text = [string][char]0x2605; $e.FontSize = $size*2; $e.Foreground = Brush $color }
  else { $e = [Windows.Shapes.Ellipse]::new(); $e.Width = $size; $e.Height = $size; $e.Fill = Brush $color }
  [void]$cv.Children.Add($e); [void]$parts.Add(@{ el=$e; x=$px; y=$py; vx=$vx; vy=$vy; life=$life; max=$life; g=$grav; sz=$size; star=$star }) }
function Poof($px, $py, $cols, $n) { foreach ($i in 1..$n) { $a = $rnd.NextDouble()*6.283; $sp = 1.5 + 3*$rnd.NextDouble()
  Part $px $py ([math]::Cos($a)*$sp) ([math]::Sin($a)*$sp) (30 + $rnd.Next(16)) (6 + 5*$rnd.NextDouble()) $cols[$rnd.Next($cols.Count)] 0.04 ($rnd.Next(3) -eq 0) } }
function Fantasy {
  $f = $rnd.Next(100)
  if ($q.form -eq 0) { if ($f -lt 50 -and $q.lvl -gt 1) { $q.mform = 1 + $rnd.Next([math]::Min(4, $q.lvl - 1)); Set-State 'morph' } elseif ($f -lt 75) { Set-State 'potion' } else { Set-State 'portal' } }
  else { if ($f -lt 60) { Set-State (@('','cast','flutter','breath','gallop')[$q.form]) } elseif ($f -lt 80) { Set-State 'potion' } else { Set-State 'portal' } } }
function Queue-Alert($text, $kind) { [void]$q.alerts.Add(@{ t=$text; k=$kind }) }
function Save-Rem { Set-Content $remFile (@($rem | ForEach-Object { [string]$_.due.Ticks + '|' + $_.text })) -Encoding UTF8 }
function Add-Rem($due, $text) { [void]$rem.Add(@{ due=$due; text=$text }); Save-Rem }
function Run-Cmd($t) {
  $t = $t.Trim(); if (-not $t) { return }
  if ($t -match '^(\d+)\s*(min|m|h)?\s+(.+)$') { $n = [int]$Matches[1]; if ($Matches[2] -eq 'h') { $n *= 60 }; Add-Rem ([DateTime]::Now.AddMinutes($n)) $Matches[3]; Say ('Combinado! Te aviso em ' + $n + ' min.') 140 }
  elseif ($t -match '^(\d{1,2}):(\d{2})\s+(.+)$') { $dt = [DateTime]::Today.AddHours([int]$Matches[1]).AddMinutes([int]$Matches[2]); if ($dt -le [DateTime]::Now) { $dt = $dt.AddDays(1) }; Add-Rem $dt $Matches[3]; Say ('Anotado! Te aviso '+$dt.ToString('HH:mm')+'.') 140 }
  elseif ($t -match '^anota\w*:?\s+(.+)$') { Add-Content $notesFile ((Get-Date -Format 'dd/MM HH:mm') + ' ' + $Matches[1]) -Encoding UTF8; Say 'Anotei no papiro!' 120; Emo ([string][char]0x270E) '#FFD84A' 90 }
  elseif ($t -match '^notas$') { $nl = @(); if (Test-Path $notesFile) { $nl = @(Get-Content $notesFile -Encoding UTF8 | Select-Object -Last 3) }; Say $(if ($nl.Count) { $nl -join ' | ' } else { 'Nenhuma nota ainda.' }) 500 }
  elseif ($t -match '^lembretes$') { Say $(if ($rem.Count) { (@($rem | ForEach-Object { $_.due.ToString('HH:mm') + ' ' + $_.text }) -join ' | ') } else { 'Sem lembretes.' }) 500 }
  elseif ($t -match '^(pomodoro|foco)(\s+(\d+))?$') { $m = $(if ($Matches[3]) { [int]$Matches[3] } else { 25 }); $q.pomo = 'work'; $q.pEnd = [DateTime]::Now.AddMinutes($m); Set-State 'focus'; Say ('Foco por ' + $m + ' min! Fico quietinho.') 200 }
  elseif ($t -match '^(parar|cancelar)$') { $q.pomo = ''; Say 'Ok, parei o pomodoro.' 120 }
  elseif ($t -match '^(agua|\u00e1gua)\s+(\d+)$') { $q.waterMin = [int]$Matches[2]; $q.waterAt = $(if ($q.waterMin -gt 0) { [DateTime]::Now.AddMinutes($q.waterMin) } else { [DateTime]::MaxValue }); Say ('Combinado, a cada ' + $q.waterMin + ' min!') 120 }
  elseif ($t -match '^postura\s+(\d+)$') { $q.postMin = [int]$Matches[1]; $q.postAt = $(if ($q.postMin -gt 0) { [DateTime]::Now.AddMinutes($q.postMin) } else { [DateTime]::MaxValue }); Say 'Combinado!' 120 }
  elseif ($t -match '^anivers\w*\s+(\d{1,2})/(\d{1,2})$') { $q.bday = ('{0:00}/{1:00}' -f [int]$Matches[1], [int]$Matches[2]); Save-State; Say 'Anotado! Não vou esquecer o seu aniversário!' 160 }
  elseif ($t -match '^xp\s+(\d+)$') { $q.xp = [double]$Matches[1]; $q.lvl = Get-Lvl; Save-State; Say ('Nível ' + $q.lvl + '!') 120 }
  elseif ($t -match '^clima\s+(on|off)$') { $q.weather = ($Matches[1] -eq 'on'); Save-State; Say 'Combinado!' 100 }
  elseif ($t -match '^(nivel|n.vel|status)$') { Say ('Nível ' + $q.lvl + ' (' + [int]$q.xp + ' xp) | humor ' + [int]$q.mood + ' | fome ' + [int]$q.hunger) 300 }
  else { Say ('N'+[char]0xE3+'o entendi... Tente: 15 reuni'+[char]0xE3+'o | 14:30 ligar | anota pão | pomodoro | notas | lembretes | agua 30 | postura 60') 400 } }
function Open-Ask {
  if ($q.asking) { return }; $q.asking = $true
  $d = [Windows.Window]::new(); $d.Title = 'Assistente'; $d.Width = 400; $d.Height = 170; $d.Topmost = $true; $d.WindowStyle = 'ToolWindow'; $d.ResizeMode = 'NoResize'; $d.ShowInTaskbar = $false
  $d.WindowStartupLocation = 'Manual'; $d.Left = [math]::Max(10, [math]::Min($sw - 420, $q.x - 200)); $d.Top = [math]::Max(10, $gy0 - $q.h - 280)
  $sp = [Windows.Controls.StackPanel]::new(); $sp.Margin = [Windows.Thickness]::new(10)
  $hint = [Windows.Controls.TextBlock]::new(); $hint.Text = 'Ex.: 15 reuni'+[char]0xE3+'o  |  14:30 ligar  |  anota comprar p'+[char]0xE3+'o  |  pomodoro  |  notas  |  lembretes  |  agua 30  |  postura 60  |  nivel  |  aniversario 15/03'; $hint.TextWrapping = 'Wrap'; $hint.FontSize = 11; $hint.Margin = [Windows.Thickness]::new(0,0,0,6)
  $tb = [Windows.Controls.TextBox]::new(); $tb.FontSize = 14
  [void]$sp.Children.Add($hint); [void]$sp.Children.Add($tb); $d.Content = $sp; $q.dlg = $d; $q.dtb = $tb
  $tb.Add_KeyDown({ param($snd, $ev) if ($ev.Key -eq 'Return') { $tx = $snd.Text; $q.dlg.Close(); Run-Cmd $tx } elseif ($ev.Key -eq 'Escape') { $q.dlg.Close() } })
  $d.Add_Closed({ $q.asking = $false })
  $d.Show(); [void]$d.Activate(); [void]$tb.Focus() }
function Check-Window {
  $h = [W]::GetForegroundWindow(); if ($h -eq [IntPtr]::Zero) { return }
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
  if ($ctx -ne $q.ctx) { $q.ctx = $ctx; $q.glasses = [int]($ctx -eq 'sheet'); $q.snack = [int]($ctx -eq 'video'); $q.quiet = ($ctx -in 'video','meet')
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
  $new = @(); foreach ($fi in ([IO.DirectoryInfo]$dlDir).EnumerateFiles()) { if ($seen.Add($fi.Name) -and $fi.Extension -notin '.crdownload','.part','.tmp','.download','.opdownload') { $new += $fi.Name } }
  if ($q.seededDl -and $new.Count -gt 0) { Queue-Alert $(if ($new.Count -gt 1) { [string]$new.Count + ' downloads prontos!' } else { 'Download pronto: ' + $(if ($new[0].Length -gt 30) { $new[0].Substring(0,30) + '...' } else { $new[0] }) }) 'cheer' }
  $q.seededDl = $true }
function LevelUp { $nm = @('','','Mago','Fada','Dragãozinho','Unicórnio')[[math]::Min(5,$q.lvl)]; Queue-Alert ('Subi para o nível ' + $q.lvl + '!' + $(if ($q.lvl -ge 2) { ' Nova forma: ' + $nm })) 'cheer'; Save-State }
function Get-Special($n) { $md = $n.Month*100 + $n.Day
  if ($q.bday -and ('{0:00}/{1:00}' -f $n.Day, $n.Month) -eq $q.bday) { return 'aniv' }
  if ($md -ge 1220 -and $md -le 1226) { return 'natal' }
  if ($md -eq 1231 -or $md -eq 101) { return 'anonovo' }
  if ($md -ge 1025 -and $md -le 1031) { return 'halloween' }
  if ($md -eq 612) { return 'namorados' }
  return '' }
function Spawn-Fruit { $q.fruit = $true; $q.fx = 80 + $rnd.NextDouble()*($sw - 160); $q.fy = $gy0 - 14; $fBody.Fill = Brush @('#E8423F','#FFA53A','#7B5CC9','#9BD94A')[$rnd.Next(4)]; $fsc.ScaleX = 1.0; $fsc.ScaleY = 1.0; Say 'Estou com fome... arraste a frutinha até mim!' 240 }
function Tick-Assistant {
  $now = [DateTime]::Now; $h = $now.Hour; $key = $now.ToString('yyyyMMdd')
  for ($i = $rem.Count - 1; $i -ge 0; $i--) { if ($rem[$i].due -le $now) { Queue-Alert ('Lembrete: ' + $rem[$i].text) 'bell'; $rem.RemoveAt($i); Save-Rem } }
  if (-not $q.greeted -and $q.fr -gt 240) { $q.greeted = $true; Queue-Alert ($(if ($h -lt 5 -or $h -ge 18) { 'Boa noite!' } elseif ($h -lt 12) { 'Bom dia!' } else { 'Boa tarde!' }) + ' (Bot'+[char]0xE3+'o do meio em mim ou Ctrl+Alt+L: lembretes e mais)') 'cheer' }
  if ($h -eq 12 -and -not $done.ContainsKey('l' + $key)) { $done['l' + $key] = 1; Queue-Alert ('Hora do almo'+[char]0xE7+'o! J'+[char]0xE1+' comeu?') 'cheer' }
  if ($h -ge $endHour -and $h -lt 23 -and -not $done.ContainsKey('e' + $key)) { $done['e' + $key] = 1; Queue-Alert 'Fim do expediente! Hora de descansar~' 'cheer' }
  $sp = Get-Special $now; $mo = $now.Month; $q.special = $sp
  $q.cap = $(if ($sp -eq 'natal') { 2 } elseif ($sp -eq 'halloween') { 3 } elseif ($sp -in 'aniv','anonovo') { 4 } elseif ($h -ge 22 -or $h -lt 5) { 1 } elseif ($mo -in 12,1,2) { 5 } elseif ($mo -in 3,4,5) { 8 } elseif ($mo -in 6,7,8) { 6 } else { 7 })
  $q.amb = $(if (-not $q.weather) { '' } elseif ($sp -eq 'natal' -or $mo -in 6,7,8) { 'snow' } elseif ($mo -in 3,4,5) { 'leaf' } elseif ($mo -in 9,10,11) { 'petal' } else { '' })
  if ($sp -and -not $done.ContainsKey($sp + $now.Year)) { $done[$sp + $now.Year] = 1; Queue-Alert (@{ natal='Feliz Natal!'; anonovo='Feliz Ano Novo!'; halloween='Buuu! Doces ou travessuras?'; namorados='Feliz Dia dos Namorados!'; aniv='Parabéns! Hoje é o seu dia!' }[$sp]) 'cheer' }
  $q.hunger = [math]::Min(100, ($now - $q.fedAt).TotalMinutes/3)
  if ($q.hunger -ge 60 -and -not $q.fruit -and -not $q.fdrag) { Spawn-Fruit }
  if ($q.hunger -ge 60 -and ($q.fr - $q.growlAt) -gt 18000) { $q.growlAt = $q.fr; Say 'Grrr... barriguinha roncando!' 160; $q.shake = 10 }
  if ($q.hunger -ge 80) { $q.mood = Clamp ($q.mood - 0.1) 0 100 }
  $dk = $now.ToString('yyyyMMdd'); if ($q.lastDay -ne $dk) { $q.lastDay = $dk; $q.xp += 8; $q.lvl = Get-Lvl; Save-State }
  if ($q.fr % 3600 -eq 30) { Save-State }
  if ($now -ge $q.waterAt) { $q.waterAt = $now.AddMinutes($(if ($q.quiet) { 5 } else { $q.waterMin })); if (-not $q.quiet) { Queue-Alert ('Hora de beber '+[char]0xE1+'gua!') 'water' } }
  if ($now -ge $q.postAt) { $q.postAt = $now.AddMinutes($(if ($q.quiet) { 5 } else { $q.postMin })); if (-not $q.quiet) { Queue-Alert 'Alongue as costas e relaxe os ombros!' 'stretch' } }
  if ($q.pomo -eq 'work' -and $now -ge $q.pEnd) { $q.pomo = 'break'; $q.pEnd = $now.AddMinutes($q.pBreak); Queue-Alert ('Pausa de ' + $q.pBreak + ' min! Alongue e beba '+[char]0xE1+'gua~') 'cheer' }
  elseif ($q.pomo -eq 'break' -and $now -ge $q.pEnd) { $q.pomo = ''; Queue-Alert 'Acabou a pausa! Bora de novo?' 'bell' }
  try { Check-Window } catch {}
  $cs = [W]::GetClipboardSequenceNumber(); if ($cs -ne $q.clipSeq) { if ($q.clipSeq -ne 0 -and ($q.fr - $q.clipAt) -gt 1200) { $q.clipAt = $q.fr; Say (@('Guardei no ba'+[char]0xFA+'!','Copiado! Tudo guardadinho~')[$rnd.Next(2)]) 90; Emo ([string][char]0x2726) '#FFD84A' 60 }; $q.clipSeq = $cs }
  if ($q.fr % 600 -eq 30) { try { Check-Battery } catch {} }
  if ($q.fr % 300 -eq 30) { try { Check-Downloads } catch {} } }
function Next-State {
  if ($q.pomo -eq 'work') { Set-State 'focus'; return }
  if ($q.quiet) { Set-State 'idle'; return }
  $r = $rnd.Next(100)
  if ($r -lt 20) { Set-State 'hop' } elseif ($r -lt 26) { Set-State 'idle' } elseif ($r -lt 33) { Set-State 'wave' }
  elseif ($r -lt 39) { Set-State 'stretch' } elseif ($r -lt 45) { Set-State 'excited' } elseif ($r -lt 52) { Set-State 'look' }
  elseif ($r -lt 56) { Set-State 'kiss' } elseif ($r -lt 59) { Set-State 'sneeze' } elseif ($r -lt 67) { Set-State 'dance' }
  elseif ($r -lt 73) { Set-State 'inflate' } else { Fantasy } }
Set-State 'fall'; $q.vh = -2.0

$timer = [Windows.Threading.DispatcherTimer]::new(); $timer.Interval = [TimeSpan]::FromMilliseconds(16)
$timer.Add_Tick({ try {
  if ([W]::GetAsyncKeyState(0x1B) -band 0x8000) { $win.Close(); return }
  $q.fr++; $q.t++; $fr = $q.fr
  if ($fr % 60 -eq 30) { Tick-Assistant }
  # --- entradas
  $pt = New-Object W+PT; [void][W]::GetCursorPos([ref]$pt)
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
  $hk = (([W]::GetAsyncKeyState(0x11) -band 0x8000) -ne 0) -and (([W]::GetAsyncKeyState(0x12) -band 0x8000) -ne 0) -and (([W]::GetAsyncKeyState(0x4C) -band 0x8000) -ne 0); $hkc = $hk -and -not $q.phk; $q.phk = $hk
  if ($click) { $q.lastInput = $fr }
  foreach ($k in $keys) { if ([W]::GetAsyncKeyState($k) -band 0x8000) { $q.lastKey = $fr; $q.lastInput = $fr; break } }
  $typing = (($fr - $q.lastKey) -lt 90) -and -not $env:MASCOTE_SIM
  $baseY = $gy0 - $q.h; $cx = $q.x
  $hw = [math]::Max(24, 12*$q.sxv*$S) + 6
  $hov = ($mx -gt $cx-$hw) -and ($mx -lt $cx+$hw) -and ($my -gt $baseY-(19*$q.sy+3)*$S-6) -and ($my -lt $baseY+6)
  if ($q.st -eq 'wall') { $wd = 19*$q.sy*$S + 14; $hl = 12*$q.sxv*$S + 6
    $hov = ($my -gt $q.py-$hl) -and ($my -lt $q.py+$hl) -and $(if ($q.side -lt 0) { $mx -lt $wd } else { $mx -gt $sw-$wd }) }
  if ($q.st -eq 'ceil') { $hov = ($mx -gt $q.x-$hw) -and ($mx -lt $q.x+$hw) -and ($my -lt 19*$q.sy*$S+10) }
  if ($q.st -in 'inflate','float') { $rb = (11 + 10*$q.ball)*$S + 6; $hov = ([math]::Abs($mx-$cx) -lt $rb) -and ($my -gt $baseY-2*$rb) -and ($my -lt $baseY+6) }
  if ($q.st -eq 'portal') { $hov = $false }
  if ($hov -and ($fr - $q.lastHover) -gt 72000 -and $q.lvl -ge 2 -and $q.st -in 'idle','hop','wave','stretch','excited') { Say 'Hmpf! Me deixou esperando... mas te perdoo!' 180 }
  if ($hov) { $q.lastHover = $fr; if (($fr-$q.lastMouse) -lt 25) { $q.petT++ } } elseif ($q.petT -gt 0) { $q.petT-- }
  $fhov = $q.fruit -and $q.st -ne 'eat' -and ([math]::Abs($mx-$q.fx) -lt 20) -and ([math]::Abs($my-$q.fy) -lt 20)
  if ($click -and $fhov -and -not $q.drag) { $q.fdrag = $true }
  if ($q.fdrag) { if ($down) { $q.fx = $mx; $q.fy = $my } else { $q.fdrag = $false
      if ([math]::Abs($q.fx-$cx) -lt 70 -and [math]::Abs($q.fy-($baseY-15*$S)) -lt 70 -and $q.h -lt 2 -and $q.st -in 'idle','hop','wave','stretch','excited','look','kiss','dance','sleep','yawn','focus','type') { Set-State 'eat' } else { $q.fx = Clamp $q.fx 20 ($sw-20); $q.fy = $gy0 - 14 } } }
  $want = $hov -or $q.drag -or $fhov -or $q.fdrag
  if ($want -ne $q.interactive) { $q.interactive = $want
    $ex = [W]::GetWindowLong($q.hwnd,-20); $ex = if ($want) { $ex -band (-bnot 0x20) } else { $ex -bor 0x20 }
    [void][W]::SetWindowLong($q.hwnd,-20,$ex); $win.Cursor = if ($want) { [Windows.Input.Cursors]::Hand } else { [Windows.Input.Cursors]::Arrow } }
  $st0 = $q.st
  if ($st0 -ne 'sleep') { if (($fr-$q.lastInput) -gt 900) { $q.mood = Clamp ($q.mood - 0.012) 0 100 } else { $q.mood += (55-$q.mood)*0.0002 } }
  if (($mclick -and $hov) -or $hkc) { Open-Ask }
  if ($q.hue -ne 0 -and $fr -gt $q.hueUntil) { $q.hue = 0; Poof $q.x ($gy0 - $q.h - 20*$S) @('#FFFFFF','#CFF3FF') 14; Say 'Puff! Cor normal' 60 }
  if ($env:MASCOTE_FORCE) { $fl = $env:MASCOTE_FORCE -split ','
    if ($fr -ge 60 -and ($fr-60) % 150 -eq 0) { $k = [int](($fr-60)/150); if ($k -lt $fl.Count) { if ($fl[$k] -like 'mood*') { $q.mood = [double]($fl[$k] -replace 'mood','') } elseif ($fl[$k] -eq 'hungry') { $q.fedAt = [DateTime]::Now.AddMinutes(-200) } elseif ($fl[$k] -like 'xp*') { $q.xp = [double]($fl[$k] -replace 'xp',''); $q.lvl = Get-Lvl } elseif ($fl[$k] -like 'alert*') { Queue-Alert 'Teste de alerta' ($fl[$k] -replace 'alert','') } elseif ($fl[$k] -like 'cmd*') { Run-Cmd (($fl[$k] -replace 'cmd','') -replace '_',' ') } elseif ($fl[$k] -like 'form*') { $q.mform = [int]($fl[$k] -replace 'form',''); Set-State 'morph' } else { Set-State $fl[$k] } } }
    if ($fr % 15 -eq 0) { Add-Content "$env:TEMP\slime-force.log" ("{0} {1} x={2} h={3} ball={4} mood={5}" -f $fr,$q.st,[int]$q.x,[int]$q.h,$q.ball,[int]$q.mood) } }
  # --- transicoes globais
  if ($click -and $hov -and -not $q.fdrag -and $st0 -in 'inflate','float') { Start-Pop }
  elseif ($rclick -and $hov -and -not $q.drag -and $st0 -in 'idle','hop','wave','stretch','excited','look','kiss','dance','sleep') { Fantasy }
  elseif ($click -and $hov -and -not $q.drag -and -not $q.fdrag -and $st0 -notin 'type','portal','morph','eat') {
    if ($st0 -eq 'wall') { $q.x = Clamp $(if ($q.side -lt 0) { 22*$S } else { $sw - 22*$S }) $minX $maxX; $q.h = $gy0 - ($q.py + 12*$S); $baseY = $gy0 - $q.h }
    if ($st0 -eq 'ceil') { $q.h = $gy0 - 19*$q.sy*$S; $baseY = $gy0 - $q.h }
    $q.drag = $true; $q.dox = $mx - $q.x; $q.doy = $my - $baseY; $q.moved = 0.0; $q.vx = 0.0; $q.vh = 0.0; $win.Cursor = [Windows.Input.Cursors]::SizeAll; Set-State 'drag'; Say ($(if ($q.mood -ge 70) { 'Eba, passeio!' } elseif ($q.mood -lt 30) { 'Ai... me solta...' } else { 'Uwa!' })) 40 }
  elseif ($q.drag) { }
  elseif ($q.alerts.Count -gt 0 -and $st0 -in 'idle','hop','wave','stretch','excited','look','kiss','dance','sleep','yawn','type','focus' -and $q.h -lt 2) { $a0 = $q.alerts[0]; $q.alerts.RemoveAt(0); $q.atext = $a0.t; $q.akind = $a0.k; Set-State 'alert' }
  elseif ($typing -and $st0 -notin 'type','wall','ceil','fall','peel','splat','plop','inflate','float','morph','cast','flutter','breath','gallop','potion','portal','focus','alert','eat') { Set-State 'type' }
  elseif ($q.petT -gt 20 -and $q.h -lt 2 -and $st0 -in 'idle','hop','wave','stretch','excited','sleep','look','kiss','dance','yawn') { Set-State 'pet' }
  elseif ($msp -gt 60 -and -not $q.quiet -and -not $hov -and $q.h -lt 2 -and ($fr-$q.lastStartle) -gt 600 -and $st0 -in 'idle','hop','wave','stretch','look','kiss','dance' -and [math]::Abs($mx-$cx) -lt 150 -and [math]::Abs($my-($baseY-20*$S)) -lt 120) {
    $q.lastStartle = $fr; $q.dir = $(if ($mx -lt $cx) { 1 } else { -1 }); Set-State 'startle' }
  elseif ($q.form -ne 0 -and $fr -gt $q.formUntil -and $st0 -in 'idle','hop') { $q.mform = 0; Set-State 'morph' }
  elseif ($st0 -in 'idle','hop' -and ($fr-$q.lastInput) -gt 1500) { Set-State 'yawn' }

  $fxs = $q.x - $q.cxs*$S + $blob.fxX*$S; $fys = $baseY - 45*$S + $blob.fxY*$S; $mxs = $q.x - $q.cxs*$S + $blob.mX*$S; $mys = $baseY - 45*$S + $blob.mY*$S
  # --- alvos por estado
  $syT=1.0 + 0.03*[math]::Sin($fr/18); $leanT=0.0; $tipT=0.0; $eye=0; $mouth=0; $blush=0; $bias=1.0; $eyeDx=0.0; $armT=0.0; $armA=0.9; $tp=0; $hb=0; $armLT=0.0; $armLA=0.9; $wink=0
  if ($q.st -in 'morph','cast','breath','potion','portal','look','kiss','sneeze','dance','yawn','focus' -and $q.h -gt 0) { $q.vh -= 0.6; $q.h += $q.vh; if ($q.h -le 0) { $q.h = 0; $q.vh = 0 } }
  switch ($q.st) {
    'idle'  { $eyeDx = [math]::Round([math]::Sin($fr/45))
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
    'morph' { $mc0 = $formCols[[int]$q.mform]; $eye=2; $mouth=1
              if ($q.t -lt 28) { $syT = 0.62 - 0.1*($q.t/28); $q.wob = 0.8; $q.shake = 3
                if ($q.t % 2 -eq 0) { $a = $rnd.NextDouble()*6.283; $rr = 70 + 30*$rnd.NextDouble(); Part ($cx + [math]::Cos($a)*$rr) ($baseY - 20*$S + [math]::Sin($a)*$rr*0.6) (-[math]::Cos($a)*3) (-[math]::Sin($a)*1.8) 22 6 $mc0[$rnd.Next($mc0.Count)] 0 ($rnd.Next(3) -eq 0) } }
              elseif ($q.t -eq 28) { $q.form = $q.mform; $q.formUntil = $fr + 1500 + $rnd.Next(900); $q.sy = 1.7; $q.sv = 0.0; $q.wob = 1.0; $q.shake = 12; Mood 2
                Ring $cx ($baseY - 20*$S) $mc0[0] 170 1.0; Poof $cx ($baseY - 20*$S) $mc0 26
                Say (@('Puff! De volta ao normal','Abracadabra!','Brilha, brilha~','Roooar! Sou um drag'+[char]0xE3+'o!','P'+[char]0xF4+'nei m'+[char]0xE1+'gico!')[$q.mform]) 90 }
              else { $eye=3; $mouth=3; if ($q.t -gt 50) { Set-State 'excited' } } }
    'cast'  { $armT=1.0; $mouth=3; $eye=0; $q.mct = $(if ($q.t -lt 95) { 1.0 } else { 0.0 })
              $armA = $(if ($q.t -lt 20) { 0.5 + 0.9*($q.t/20) } else { 1.4 + 0.18*[math]::Sin($q.t/4) })
              if ($q.t -eq 20) { Say 'Abracadabra!' 80 }
              if ($q.t -ge 20 -and $q.t -lt 90 -and $q.t % 2 -eq 0) { Part $fxs $fys (($rnd.NextDouble()-0.5)*3) (-2 - 2*$rnd.NextDouble()) 40 5 @('#FFD84A','#B58CFF','#FFFFFF')[$rnd.Next(3)] 0.04 ($rnd.Next(2) -eq 0)
                Part ($cx + ($rnd.NextDouble()-0.5)*110) ($gy0 - 6) 0 (-1.5 - 1.5*$rnd.NextDouble()) 45 4 '#D9C2FF' (-0.01) $false }
              if ($q.t -eq 55) { if ($rnd.Next(2)) { foreach ($i in 1..22) { Part ($rnd.NextDouble()*$sw) (-10) 0 (1.5 + 2*$rnd.NextDouble()) 150 6 @('#FFD84A','#FFFFFF','#B58CFF','#FF8FB3')[$rnd.Next(4)] 0.03 $true } } else { foreach ($i in 1..9) { Heart ($cx + $rnd.Next(-90,90)) ($baseY - $rnd.Next(20,130)) } } }
              if ($q.t -gt 105) { Next-State } }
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
    'focus' { $tp=1; $eyeDx=1.0; $mouth=0; $hb = $(if (([int]([math]::Floor($q.t/9)) % 2) -eq 0) { 1 } else { 0 }); if ($q.pomo -ne 'work') { Set-State 'idle' } }
    'alert' { $k0 = $q.akind
              if ($q.t -eq 1) { Say $q.atext 700; if ($k0 -eq 'bell') { Emo '!' '#FF5C7A' 90 } }
              if ($k0 -eq 'water') { $armT=1.0; $eye=0; $mouth=0; if ($q.t -lt 20) { $armA = 0.4 + 0.9*($q.t/20) } else { $armA = 1.3 + 0.12*[math]::Sin($q.t*0.7); $mouth=1; $eye=2 }; if ($q.t -gt 80) { $q.bottle = 0; Mood 1; Next-State } }
              elseif ($k0 -eq 'stretch') { $syT=1.55; $armT=1.0; $armA=1.35; $armLT=1.0; $armLA=1.35; $mouth=5; $eye=2; if ($q.t -gt 110) { Next-State } }
              elseif ($k0 -eq 'weak') { $syT=0.78; $eye=0; $mouth=7; if ($q.t % 30 -eq 5) { Tear ($cx + $(if ($rnd.Next(2)) { 10 } else { -12 })) ($baseY - 9*$q.sy*$S) }; if ($q.t -gt 150) { Next-State } }
              else { $q.h = 12*[math]::Abs([math]::Sin($q.t*0.2)); $armT=1.0; $armA=1.2+0.3*[math]::Sin($q.t/3); $armLT=1.0; $armLA=1.2+0.3*[math]::Sin($q.t/3+2); $eye = $(if ($k0 -eq 'bell') { 3 } else { 1 }); $mouth=3
                if ($k0 -eq 'cheer' -and $q.t -eq 5) { Poof $cx ($baseY - 20*$S) @('#FFD84A','#FF8FB3','#FFFFFF') 14; Heart ($cx + 10) ($baseY - 40*$S) }
                if ($q.t -gt 140) { $q.h = 0; Next-State } } }
    'eat'   { $u = [math]::Min(1, $q.t/20)
              if ($q.t -lt 20) { $eye=3; $mouth=10; $q.fx += ($mxs-$q.fx)*0.25; $q.fy += ($mys-$q.fy)*0.25; $fsc.ScaleX = 1-$u; $fsc.ScaleY = 1-$u }
              else { $eye=1; $blush=1; $mouth = $(if (([int]([math]::Floor($q.t/6)) % 2) -eq 0) { 10 } else { 1 }); $syT = 1.0 + 0.08*[math]::Sin($q.t*0.9) }
              if ($q.t -eq 20) { $q.fruit = $false; $fsc.ScaleX = 1.0; $fsc.ScaleY = 1.0 }
              if ($q.t -eq 62) { $q.fedAt = [DateTime]::Now; $q.hunger = 0.0; Say 'Nham nham! Delícia, obrigado!' 140; foreach ($i in 1..4) { Heart ($cx + $rnd.Next(-30,30)) ($baseY - $rnd.Next(30,70)) }; Mood 6; $q.xp += 5; $q.lvl = Get-Lvl; Save-State }
              if ($q.t -gt 95) { Set-State 'idle' } }
    'yawn'  { $syT=1.35; $eye=2; $mouth=5; if ($q.t -gt 70) { Set-State 'sleep' } }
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
    'sleep' { $syT=0.52; $eye=2; $mouth=-1; $blush=1
              $zzz.Text = @('z','zZ','zZz')[[int]([math]::Floor($q.t/40)) % 3]
              [Windows.Controls.Canvas]::SetLeft($zzz, $cx + 18*$S); [Windows.Controls.Canvas]::SetTop($zzz, $baseY - 26*$S - 6*[math]::Sin($q.t/15))
              if (($fr-$q.lastInput) -lt 3) { Say ($(if ($q.mood -lt 40) { 'Voc'+[char]0xEA+' voltou...' } else { 'Hm?' })) 60; Mood 4; Set-State 'stretch' } }
    'pet'   { $syT=0.84 + 0.07*[math]::Sin($fr/3); $leanT = (Clamp (($mx-$cx)/70) -1 1)*0.5; $eye = $(if ($q.petT -gt 90 -or $q.mood -gt 80) { 5 } else { 1 }); $mouth=3; $blush=1; $bias=1.0 + 0.05*[math]::Sin($fr/3+1)
              if ($q.t -eq 3) { Speak @('Prrr~','Que gostoso!','Mais um pouquinho!') @('Prrr~','Hihi','Gostoso...') @('Ah... obrigado...','Eu precisava disso...','Snif... obrigado') }
              if ($fr % 14 -eq 0 -and ($fr-$q.lastMouse) -lt 20) { Heart ($mx + $rnd.Next(-12,12)) ($my - 18); Mood 1.2 }
              if ($q.mood -lt 35 -and $fr % 40 -eq 0) { Tear ($cx + $(if ($rnd.Next(2)) { 10 } else { -12 })) ($baseY - 9*$q.sy*$S) }
              if (($fr-$q.lastHover) -gt 40) { $q.petT = 0; Set-State 'excited' } }
    'drag'  { $tipT=0.85; $syT = 1.4 + (Clamp ([math]::Abs($q.vh)*0.02) 0 0.25); $leanT = Clamp (-$q.vx*0.05) -0.8 0.8; $eye=3; $mouth=10; $q.wob = 0.6
              if ([math]::Abs($q.vx)+[math]::Abs($q.vh) -lt 3) { $q.mood = Clamp ($q.mood + 0.02) 0 100; if ($q.mood -ge 35) { $eye=1; $mouth=3; $blush=1 } else { $eye=0; $mouth=7 } }
              if ($down) { $nx = Clamp ($mx-$q.dox) 14 ($sw-14); $nh = Clamp ($gy0 - ($my-$q.doy)) 0 ($gy0 - 22*$S)
                $q.vx = ($nx-$q.x)*0.5 + $q.vx*0.5; $q.vh = ($nh-$q.h)*0.5 + $q.vh*0.5; $q.moved += [math]::Abs($nx-$q.x) + [math]::Abs($nh-$q.h); $q.x = $nx; $q.h = $nh
                if ($q.vx -lt -5 -and $q.x -le 20) { Start-Wall (-1) }
                elseif ($q.vx -gt 5 -and $q.x -ge $sw-20) { Start-Wall 1 }
                elseif ($q.vh -gt 5 -and $q.h -ge $gy0 - 24*$S) { Start-Ceil } }
              else { $q.drag = $false; $win.Cursor = [Windows.Input.Cursors]::Hand
                if ($q.moved -lt 8) { if (($fr-$q.lastClick) -lt 70) { $q.nclick++ } else { $q.nclick = 1 }; $q.lastClick = $fr; if ($q.nclick -ge 3) { $q.nclick = 0; Set-State 'giggle' } else { Set-State 'boing' } }
                else { $q.vx = Clamp $q.vx -24 24; $q.vh = Clamp $q.vh -24 24; if ($q.h -lt 40) { $q.vh = [math]::Max($q.vh, 4 + [math]::Abs($q.vx)*0.2) }
                  $spd = [math]::Abs($q.vx)+[math]::Abs($q.vh); Set-State 'fall'
                  if ($spd -gt 14) { if ($q.mood -ge 60) { Mood 1; Say 'Wheee!' 50 } else { Mood (-2); Say 'Ai ai ai!' 50 } }
                  elseif ($spd -lt 6 -and $q.h -lt 60) { Mood 3; Say ($(if ($q.mood -ge 60) { 'Gostei do passeio!' } else { 'Obrigado...' })) 60 } } } }
    'fall'  { $eye=3; $mouth=10; $tipT=0.95; $syT = 1.25 + (Clamp ([math]::Abs($q.vh)*0.03) 0 0.5); $leanT=0.0; $q.wob=0.0; $q.vh -= 0.6; $q.h += $q.vh; $q.x += $q.vx; $q.vx *= 0.99; $q.x = Clamp $q.x 14 ($sw-14)
              if ($q.x -le 18 -and $q.vx -lt -0.5) { Start-Wall (-1) }
              elseif ($q.x -ge $sw-18 -and $q.vx -gt 0.5) { Start-Wall 1 }
              elseif ($q.vh -gt 0 -and $q.h -ge $gy0 - 24*$S) { Start-Ceil }
              elseif ($q.h -le 0) { $q.h = 0; $imp = -$q.vh; $q.vh = 0
                if ($imp -gt 12.5) { $q.sy = 0.18; $q.sv = 0; $q.edge = 1.0; $q.wob = 1.0; $q.shake = 14; Mood (-8); Droplets 9 $cx ($gy0 - 10) '#55D08E' $true; Ring $cx ($gy0 - 2) '#BFFFE0' (120 + $imp*5) 0.18; Say 'Splat!' 50; Set-State 'splat' }
                else { $q.sy = 1 - [math]::Min(0.5, $imp*0.05); $q.sv = 0; $q.wob = 1.0; $q.vx = 0; if ($imp -gt 6) { Ring $cx ($gy0 - 2) '#BFFFE0' 60 0.2 }; Set-State 'idle' } } }
    'splat' { if ($q.t -lt 60) { $syT=0.2; $eye=4; $mouth=2 }
              elseif ($q.t -lt 84) { $u=($q.t-60)/24; $syT=0.2+$u*$u*1.1; $tipT=0.35*$u; $eye=2; $mouth=1 }
              else { $syT=1.0 }
              if ($q.t -eq 60) { $q.wob = 1.0 }
              if ($q.t -eq 84) { Droplets 6 $cx ($baseY - 20) '#FFF6A8' $false $true; Speak @('Uff~ de novo!','Que aventura!') @('Ai... doeu','Uff~') @('Por que faz isso comigo?','Isso machuca...','Snif...') }
              if ($q.t -ge 84 -and $q.t -lt 104) { $a = ($q.t-84)/20; $q.h = 10*[math]::Sin([math]::PI*$a); $eye = $(if ($q.mood -ge 35) { 1 } else { 0 }); $mouth = $(if ($q.mood -ge 35) { 3 } else { 7 }); if ($q.mood -lt 35 -and $q.t % 10 -eq 0) { Tear ($cx + $(if ($rnd.Next(2)) { 10 } else { -12 })) ($baseY - 9*$q.sy*$S) } }
              if ($q.t -ge 104) { $q.h = 0 }
              if ($q.t -gt $q.left) { Set-State 'idle' } }
    'wall'  { $eye=0; $mouth=2
              if ($q.drag) {
                if ($down) { $q.hold++; $q.t = [math]::Min($q.t, 35); $syT = 0.34; $eye = if ($q.hold -lt 40) { 4 } else { 3 }; $mouth = 1; $leanT = 0
                  $q.py += ((Clamp ($my + $q.woff) 70 ($gy0 - 12*$q.sxv*$S - 2)) - $q.py)*0.35; $q.trailTop = $q.py
                  if ($(if ($q.side -lt 0) { $mx -gt 90 } else { $mx -lt $sw - 90 })) {      # arrancou da parede
                    $q.x = Clamp $(if ($q.side -lt 0) { 22*$S } else { $sw - 22*$S }) $minX $maxX; $q.h = $gy0 - ($q.py + 12*$S)
                    $q.dox = $mx - $q.x; $q.doy = $my - ($gy0 - $q.h); $q.vx = 0.0; $q.vh = 0.0; Set-State 'drag'; Say 'Pop!' 30 } }
                else { $q.drag = $false; $win.Cursor = [Windows.Input.Cursors]::Hand; $q.t = [math]::Max($q.t, 30) } }   # soltou: comeca a escorrer
              elseif ($q.t -lt 40) { $syT = 0.34; $eye = 4; $leanT = 0; $q.py += 0.08 }          # grudado, tonto
              else { $q.vs = [math]::Min(1.7, $q.vs + 0.03); $s0 = [math]::Sin($q.t/14); $spd = $q.vs*(0.25 + 0.75*$s0*$s0); $q.py += $spd
                $syT = 0.52 - 0.05*$spd; $leanT = $q.side*(0.22 + 0.3*$spd); $mouth = 1; $bias = 1.0 + 0.03*$spd
                if ($q.t % 38 -eq 0) { $q.wob = 0.7 }
                if ($rnd.Next(45) -eq 0) { Drip $(if ($q.side -lt 0) { 14 } else { $sw - 14 }) ($q.py + 10*$q.sxv*$S) } }
              if (-not $q.drag -and $q.py + 12*$q.sxv*$S -ge $gy0) { Set-State 'peel' } }
    'peel'  { $eye=2; $mouth=2; $syT=0.4; $leanT=0
              if ($q.t -ge 16) { $q.x = if ($q.side -lt 0) { 26*$S } else { $sw - 26*$S }; $q.h = 0; $q.sy = 0.25; $q.sv = 0.0; $q.wob = 1.0; $q.edge = 0.8; Say 'Plop~' 50; Set-State 'plop' } }
    'ceil'  { $eye=0; $mouth=2
              if ($q.drag) {
                if ($down) { $q.hold++; $q.t = [math]::Min($q.t, 35); $syT = 0.34; $eye = if ($q.hold -lt 40) { 4 } else { 3 }; $mouth = 1
                  $q.x += ((Clamp ($mx + $q.woff) 40 ($sw - 40)) - $q.x)*0.35
                  if ($my -gt 19*$q.sy*$S + 90) { $q.h = $gy0 - 19*$q.sy*$S; $q.dox = $mx - $q.x; $q.doy = $my - ($gy0 - $q.h); $q.vx = 0.0; $q.vh = 0.0; Set-State 'drag'; Say 'Pop!' 30 } }
                else { $q.drag = $false; $win.Cursor = [Windows.Input.Cursors]::Hand; $q.t = [math]::Max($q.t, 30) } }
              elseif ($q.t -lt 40) { $syT = 0.34; $eye = 4; $leanT = 0 }
              else { $syT = 0.34 + ($q.t-40)*0.028; $tipT = 0.6; $eye = 3; $mouth = 1; $q.wob = 0.6
                if ($rnd.Next(14) -eq 0) { Drip ($q.x + $rnd.Next(-10,10)) (19*$q.sy*$S) } }
              if (-not $q.drag -and $q.t -gt 75) { $q.h = $gy0 - 24*$S; $q.vh = -1.0; $q.vx = 0.0; $q.sy = 1.3; $q.sv = 0.0; Set-State 'fall' } }
    'plop'  { $syT = if ($q.t -lt 35) { 0.3 } else { 1.0 }; $eye = if ($q.t -lt 35) { 2 } else { 0 }; $blush = 1
              if ($q.t -gt 85) { Set-State 'idle' } }
    'type'  { $tp=1; $eyeDx=1.0; $mouth=1; $hb = if (([int]([math]::Floor($q.t/4)) % 2) -eq 0) {1} else {0}
              if ($q.h -gt 0) { $q.vh -= 0.6; $q.h += $q.vh; if ($q.h -le 0) { $q.h=0; $q.vh=0 } }
              if (-not $typing) { Mood 3; Set-State 'excited'; Say 'Pronto!' 70 } }
  }
  # saltos (hop / excited / boing)
  if ($q.st -in 'hop','excited','boing','startle') {
    if ($q.happy) { $eye=1; $mouth=3; $blush=1 }
    switch ($q.sub) {
      0 { $syT=0.7; $eye = if ($q.happy) {1} else {2}; $q.subT++
          if ($q.subT -gt 9) { if ($q.x + $q.dir*60 -gt $maxX -or $q.x + $q.dir*60 -lt $minX) { $q.dir = -$q.dir }
            $q.vh = $q.hopV; $q.vx = $q.dir*$q.hopVx; $q.sy = 1.28; $q.sv = 0.05; $q.sub = 1 } }
      1 { $q.h += $q.vh; $q.vh -= 0.6; $q.x += $q.vx; $q.x = Clamp $q.x $minX $maxX
          $syT = 1 + (Clamp ([math]::Abs($q.vh)*0.03) 0 0.3); $leanT = Clamp ($q.vx*0.1) -0.5 0.5; if (-not $q.happy) { $eye=0; $mouth = if ($q.vh -gt 0) {1} else {0} }
          if ($q.h -le 0 -and $q.vh -lt 0) { $imp = -$q.vh; $q.h = 0; $q.vh = 0; $q.vx = 0; $q.sy = 1 - [math]::Min(0.5, $imp*0.05); $q.sv = 0; $q.wob = 1.0; $q.sub = 2; $q.subT = 0 } }
      2 { $q.subT++; $syT = 1.0
          if ($q.subT -gt 17) { $q.hops--; if ($q.hops -gt 0) { $q.sub = 0; $q.subT = 0 } else { if ($q.st -in 'boing','startle') { Set-State 'idle' } else { Next-State } } } }
    } }
  if ($q.st -eq 'excited' -and $q.sub -eq 1) { $eye=6; $mouth=8 }
  if ($q.st -eq 'startle') { $eye=3; $mouth=10 }
  if ($q.st -eq 'hop') { if ($q.mood -lt 30) { $mouth=7 } elseif ($q.mood -gt 80) { $eye=1; $mouth=3; $blush=1 } }
  $q.wp += $(if ($q.st -eq 'flutter') { 0.7 } elseif ($q.h -gt 2) { 0.55 } elseif ($q.form -eq 2) { 0.14 } else { 0.1 })
  if ($q.st -in 'type','focus') { $q.cxs = 22.0 }
  if ($rnd.Next(300) -eq 0 -and $q.st -eq 'idle') { $q.wob = 0.7 }
  if ($eye -eq 0 -and ($fr % 190) -lt 5) { $eye = 2 }

  # --- molas (squash & stretch)
  $q.sv = ($q.sv + ($syT - $q.sy)*0.22)*0.82; $q.sy = Clamp ($q.sy + $q.sv) 0.12 1.9
  $q.lv = ($q.lv + ($leanT - $q.lean)*0.18)*0.8; $q.lean += $q.lv
  $q.tip += ($tipT-$q.tip)*0.15; $q.wob *= 0.96; $q.edge *= 0.975
  $q.armR += ($armT-$q.armR)*0.15; $q.armRA = $armA; $q.armL += ($armLT-$q.armL)*0.15; $q.armLA = $armLA
  $q.sxv = (Clamp (1/[math]::Sqrt($q.sy)) 0.68 2.3) * $bias
  $blob.cx=$q.cxs; $blob.sx=$q.sxv; $blob.sy=$q.sy; $blob.tip=$q.tip; $blob.lean=$q.lean; $blob.wob=$q.wob; $blob.wobPh=$fr*0.5; $blob.edge=$q.edge; $blob.t=$fr
  $blob.eye=$eye; $blob.mouth=$mouth; $blob.blush=$blush; $blob.eyeDx=$eyeDx; $blob.typing=$tp; $blob.hb=$hb; $blob.armR=$q.armR; $blob.armRA=$q.armRA; $blob.bub=$q.bub; $blob.armL=$q.armL; $blob.armLA=$q.armLA; $blob.ball=$q.ball; $blob.wink=$wink; $blob.form=$(if ($q.ball -gt 0.001) { 0 } else { $q.form }); $blob.hue=$q.hue; $blob.wf=$q.wp; $blob.bottle=$q.bottle; $blob.cap=$q.cap; $blob.glasses=$q.glasses; $blob.snack=$q.snack
  Draw

  # --- posicao e overlays
  $baseY = $gy0 - $q.h
  $jx = 0.0; if ($q.shake -gt 0) { $q.shake--; $jx = [math]::Sin($fr*2.7)*[math]::Min(4,$q.shake*0.5) }; $hd = (19*$q.sy + 23*$q.ball)*$S; $scl.ScaleX = $q.scl; $scl.ScaleY = $q.scl
  if ($q.st -eq 'ceil') { $rot.Angle = 180; [Windows.Controls.Canvas]::SetLeft($img, $q.x - 32*$S); [Windows.Controls.Canvas]::SetTop($img, -44*$S); $q.trailOp *= 0.985 }
  elseif ($q.st -in 'wall','peel') {
    $px0 = if ($q.side -lt 0) { 0 } else { $sw }; $bx = $px0; $by = $q.py; $ang = if ($q.side -lt 0) { 90 } else { -90 }
    if ($q.st -eq 'peel') { $u = Clamp ($q.t/16) 0 1; $e2 = $u*$u*(3-2*$u); $xt = if ($q.side -lt 0) { 26*$S } else { $sw - 26*$S }
      $ang = $ang*(1-$e2); $bx = $px0 + ($xt-$px0)*$e2; $by = $q.py + ($gy0 - $S - $q.py)*$e2 - 12*[math]::Sin([math]::PI*$e2) }
    $rot.Angle = $ang; [Windows.Controls.Canvas]::SetLeft($img, $bx - 32*$S); [Windows.Controls.Canvas]::SetTop($img, $by - 44*$S)
    if ($q.st -eq 'wall') { $q.trailOp = 0.5; $q.trailH = $q.py - $q.trailTop } else { $q.trailOp *= 0.985 } }
  else { $rot.Angle = $q.spin; $q.trailOp *= 0.985
    [Windows.Controls.Canvas]::SetLeft($img, $q.x - $q.cxs*$S + $jx); [Windows.Controls.Canvas]::SetTop($img, $baseY - 45*$S) }
  $trail.Opacity = $q.trailOp; $trail2.Opacity = [math]::Min(0.7,$q.trailOp*1.3); $trail.Height = [math]::Max(0,$q.trailH); $trail2.Height = $trail.Height; [Windows.Controls.Canvas]::SetTop($trail2,$q.trailTop); [Windows.Controls.Canvas]::SetLeft($trail2, $(if ($q.side -lt 0) { 4 } else { $sw - 8 })); [Windows.Controls.Canvas]::SetTop($trail,$q.trailTop); [Windows.Controls.Canvas]::SetLeft($trail, $(if ($q.side -lt 0) { 0 } else { $sw - 10 }))
  $shadow.Width = 24*$q.sxv*$S*0.95*(1+0.8*$q.ball)*$q.scl*(Clamp (1 - $q.h/500) 0.4 1); $shadow.Opacity = $(if ($q.st -in 'wall','peel','ceil') { 0 } else { 0.28*(Clamp (1 - $q.h/330) 0.05 1) })
  [Windows.Controls.Canvas]::SetLeft($shadow, $q.x - $shadow.Width/2); [Windows.Controls.Canvas]::SetTop($shadow, $gy0 - 3)
  if ($fr -gt $q.sayUntil) { Vis $bubble $false }
  else { if ($q.st -eq 'ceil') { [Windows.Controls.Canvas]::SetLeft($bubble, [math]::Max(0,$q.x - $bubble.ActualWidth/2)); [Windows.Controls.Canvas]::SetTop($bubble, 19*$q.sy*$S + 14) }
    elseif ($q.st -eq 'wall') { [Windows.Controls.Canvas]::SetLeft($bubble, $(if ($q.side -lt 0) { 40 } else { $sw - 40 - $bubble.ActualWidth })); [Windows.Controls.Canvas]::SetTop($bubble, $q.py - 50) }
    else { [Windows.Controls.Canvas]::SetLeft($bubble, [math]::Max(0,$q.x - $bubble.ActualWidth/2)); [Windows.Controls.Canvas]::SetTop($bubble, $baseY - $hd - 14 - [math]::Max(28, $bubble.ActualHeight)) } }
  if ($fr -gt $q.emoUntil) { Vis $emo $false } else { Vis $emo $true; [Windows.Controls.Canvas]::SetLeft($emo, $q.x + 12*$S); [Windows.Controls.Canvas]::SetTop($emo, $baseY - $hd - 36 - 3*[math]::Sin($fr/4)) }
  $fs = ($q.st -eq 'fall' -and $q.vh -lt -9)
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
  if ($q.fruit) { Vis $fruitEl $true; $bob = $(if ($q.fdrag -or $q.st -eq 'eat') { 0 } else { 2*[math]::Sin($fr/12) }); [Windows.Controls.Canvas]::SetLeft($fruitEl, $q.fx - 12); [Windows.Controls.Canvas]::SetTop($fruitEl, $q.fy - 12 + $bob) } else { Vis $fruitEl $false }
  if ($q.amb -and $fr % 45 -eq 0) { $ax0 = $rnd.NextDouble()*$sw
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
  $dizzy = ($q.st -eq 'splat' -and $q.t -lt 60) -or ($q.st -in 'wall','ceil' -and $q.hold -lt 40 -and $q.t -lt 40)
  if ($q.st -eq 'wall') { $stx = if ($q.side -lt 0) { 40 } else { $sw - 40 }; $sty = $q.py - 6 } elseif ($q.st -eq 'ceil') { $stx = $q.x; $sty = 19*$S + 24 } else { $stx = $q.x; $sty = $baseY - 30 }
  foreach ($i in 0..2) { $sv2 = $stars[$i]; if ($dizzy) { Vis $sv2 $true; $a = $q.t/9 + $i*2.09
      [Windows.Controls.Canvas]::SetLeft($sv2, $stx + 22*[math]::Cos($a) - 7); [Windows.Controls.Canvas]::SetTop($sv2, $sty + 7*[math]::Sin($a)) } else { Vis $sv2 $false } }
  for ($i=$stains.Count-1; $i -ge 0; $i--) { $st1 = $stains[$i]; $st1.life--
    if ($st1.life -le 0) { foreach ($e in $st1.els) { $cv.Children.Remove($e) }; $stains.RemoveAt($i) }
    else { foreach ($e in $st1.els) { $e.Opacity = [math]::Min(0.5, $st1.life/150*0.5) } } }
  for ($i=$drops.Count-1; $i -ge 0; $i--) { $d = $drops[$i]; $d.life--
    if ($d.life -le 0) { $cv.Children.Remove($d.el); $drops.RemoveAt($i); continue }
    if (-not $d.on) { $d.x += $d.vx; $d.y += $d.vy; $d.vy += 0.35; if ($d.y -ge $gy0 - 5) { if ($d.ret) { $d.on = $true } else { $d.vy = 0; $d.vx = 0; $d.y = $gy0 - 5 } } }
    else { $dx = $q.x - $d.x; $d.x += [math]::Sign($dx)*[math]::Min(2.2,[math]::Abs($dx)); if ([math]::Abs($dx) -lt 4) { $d.life = 0 } }
    $d.el.Opacity = [math]::Min(0.9, $d.life/20); [Windows.Controls.Canvas]::SetLeft($d.el,$d.x); [Windows.Controls.Canvas]::SetTop($d.el,$d.y) }
  for ($i=$hearts.Count-1; $i -ge 0; $i--) { $h = $hearts[$i]; $h.life--
    if ($h.life -le 0) { $cv.Children.Remove($h.el); $hearts.RemoveAt($i) }
    else { $h.el.Opacity = $h.life/55; [Windows.Controls.Canvas]::SetTop($h.el, [Windows.Controls.Canvas]::GetTop($h.el) - 0.8); [Windows.Controls.Canvas]::SetLeft($h.el, [Windows.Controls.Canvas]::GetLeft($h.el) + $h.vx) } }
} catch { Add-Content "$env:TEMP\slime-err.log" ("{0} [{1}] {2} @ {3}" -f $q.fr, $q.st, $_.Exception.Message, $_.InvocationInfo.PositionMessage.Split("`n")[1]) } })
$win.Add_Loaded({ $timer.Start() })
[void]$win.ShowDialog()
