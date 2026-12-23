# Husky mascot v3 - vive a propria vida; carinho passando o mouse; voo com jetpack suave; paraquedas em pixel art.
# Esc = sair.  (MASCOTE_PREVIEW=arquivo.png gera so uma folha dos sprites)
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
Add-Type -Language CSharp -TypeDefinition @'
using System; using System.Runtime.InteropServices;
public class W {
 [StructLayout(LayoutKind.Sequential)] public struct PT { public int X, Y; }
 [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h,int i);
 [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h,int i,int v);
 [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int k);
 [DllImport("user32.dll")] public static extern bool GetCursorPos(out PT p); }

public class Chute {   // copa do paraquedas em pixel art (40x19)
  public const int W = 40, H = 19;
  public static byte[] Render(){
    int[] b = new int[W*H];
    int[] pal = { 0, 0xE4572E, 0xB8401F, 0xF5F8FA, 0xC3CAD3, 0x4A2216, 0xFF8A66 };
    double[] bd = new double[6]; for(int k=0;k<=5;k++) bd[k]=20-19.5*Math.Cos(k*Math.PI/5);
    for(int y=0;y<H;y++) for(int x=0;x<W;x++){
      double px=x+0.5, py=y+0.5, ex=(px-20)/19.5, ey=(py-15)/14.5; bool inDome = py<15 && ex*ex+ey*ey<=1;
      double u=((px/ (W/5.0)) - Math.Floor(px/(W/5.0)))*2-1, sc=15+1.2+1.6*Math.Sqrt(Math.Max(0,1-u*u));   // barra recortada
      bool inSkirt = py>=15 && py<sc && Math.Abs(ex)<0.97;
      if(!(inDome||inSkirt)) continue;
      int p=0; for(int k=0;k<5;k++) if(px>=bd[k]&&px<bd[k+1]) p=k;
      bool red=(p%2==0); bool shade=(px-20)*0.5+py*0.9>14.5; bool hi=(px<16&&py<8&&ey*ey+ex*ex>0.55);
      int c = red ? (shade?2:(hi?6:1)) : (shade?4:3);
      b[y*W+x]=c; }
    byte[] o=new byte[W*H*4];
    for(int y=0;y<H;y++) for(int x=0;x<W;x++){
      int c=b[y*W+x];
      if(c==0){ bool e=(x>0&&b[y*W+x-1]!=0)||(x<W-1&&b[y*W+x+1]!=0)||(y>0&&b[(y-1)*W+x]!=0)||(y<H-1&&b[(y+1)*W+x]!=0); if(e) c=5; }
      if(c==0) continue; int v=pal[c], i=(y*W+x)*4; o[i]=(byte)(v&255); o[i+1]=(byte)((v>>8)&255); o[i+2]=(byte)((v>>16)&255); o[i+3]=255; }
    return o; }
}

public class Pup {
  public const int W = 68, H = 38, OX = 8; public const double GY = 36.0;
  public int pose, blink, pack, trot;               // pose: 0 em pe/andando, 1 sentado, 2 deitado, 3 digitando
  public double phase, stride, duty = 0.6, pitch, bow, tuck, spread, tailMode, tailWag, headPitch, open, earT, breath, hand, flame, scratch, scratchT;
  int[] b = new int[W*H];
  static readonly int[] pal = { 0, 0x343B46, 0x6D7987, 0xAAB5C2, 0xF5F8FB, 0x58CFFF, 0x12151A, 0xF58A9B, 0xC3CAD3, 0xE4572E, 0x5F6368, 0xFFD84A, 0xF25C2A, 0xA8E2FF, 0x2A3038, 0x1B1F26, 0x2B323B, 0xB4BEC9 };
  const int K=1,G=2,L=3,Wh=4,Bl=5,Dk=6,Pk=7,Tg=8,Ur=9,Nz=10,Yl=11,Rd=12,Sc=13,Xb=14,Ol=15,Fk=16,Fp=17;

  void Px(int x,int y,int c){ x+=OX; if(x>=0&&x<W&&y>=0&&y<H) b[y*W+x]=c; }
  void Rect(int x,int y,int w,int h,int c){ for(int j=0;j<h;j++) for(int i=0;i<w;i++) Px(x+i,y+j,c); }
  void Disc(double cx,double cy,double r,int c){
    for(int y=(int)Math.Floor(cy-r);y<=(int)Math.Ceiling(cy+r);y++) for(int x=(int)Math.Floor(cx-r);x<=(int)Math.Ceiling(cx+r);x++){
      double dx=x+0.5-cx,dy=y+0.5-cy; if(dx*dx+dy*dy<=r*r) Px(x,y,c); } }
  void Cap(double ax,double ay,double bx,double by,double ra,double rb,int c){
    double m=Math.Max(ra,rb), vx=bx-ax, vy=by-ay, l2=vx*vx+vy*vy;
    for(int y=(int)Math.Floor(Math.Min(ay,by)-m);y<=(int)Math.Ceiling(Math.Max(ay,by)+m);y++)
    for(int x=(int)Math.Floor(Math.Min(ax,bx)-m);x<=(int)Math.Ceiling(Math.Max(ax,bx)+m);x++){
      double px=x+0.5,py=y+0.5, t=l2<1e-9?0:((px-ax)*vx+(py-ay)*vy)/l2; t=t<0?0:(t>1?1:t);
      double qx=ax+vx*t-px, qy=ay+vy*t-py, r=ra+(rb-ra)*t; if(qx*qx+qy*qy<=r*r) Px(x,y,c); } }
  void Tri(double x0,double y0,double x1,double y1,double x2,double y2,int c){
    for(int y=(int)Math.Floor(Math.Min(y0,Math.Min(y1,y2)));y<=(int)Math.Ceiling(Math.Max(y0,Math.Max(y1,y2)));y++)
    for(int x=(int)Math.Floor(Math.Min(x0,Math.Min(x1,x2)));x<=(int)Math.Ceiling(Math.Max(x0,Math.Max(x1,x2)));x++){
      double px=x+0.5,py=y+0.5;
      double d1=(px-x1)*(y0-y1)-(x0-x1)*(py-y1), d2=(px-x2)*(y1-y2)-(x1-x2)*(py-y2), d3=(px-x0)*(y2-y0)-(x2-x0)*(py-y0);
      bool neg=d1<0||d2<0||d3<0, pos=d1>0||d2>0||d3>0; if(!(neg&&pos)) Px(x,y,c); } }

  void Torso(double hx,double hy,double cx,double cy,double rh,double rc){
    double vx=cx-hx, vy=cy-hy, l2=vx*vx+vy*vy, len=Math.Sqrt(l2), nx=-vy/len, ny=vx/len, m=Math.Max(rh,rc);
    for(int y=(int)Math.Floor(Math.Min(hy,cy)-m);y<=(int)Math.Ceiling(Math.Max(hy,cy)+m);y++)
    for(int x=(int)Math.Floor(Math.Min(hx,cx)-m);x<=(int)Math.Ceiling(Math.Max(hx,cx)+m);x++){
      double px=x+0.5,py=y+0.5, t=((px-hx)*vx+(py-hy)*vy)/l2; t=t<0?0:(t>1?1:t);
      double qx=hx+vx*t, qy=hy+vy*t, r=rh+(rc-rh)*t, dx=px-qx, dy=py-qy; if(dx*dx+dy*dy>r*r) continue;
      double s=(dx*nx+dy*ny)/r; int c = s<-0.28?K : s<0.12?G : s<0.42?L : Wh;
      if(t>0.78 && s>-0.5) c=Wh; if(t<0.1 && s>0.3) c=L; Px(x,y,c); } }

  // rabo de husky: comprido, felpudo (pincel), ponta clara
  void Tail(double x0,double y0,double cx,double cy,double x1,double y1){
    int N=14; double px=x0,py=y0;
    for(int i=1;i<=N;i++){ double t=i/(double)N,u=1-t, x=u*u*x0+2*u*t*cx+t*t*x1, y=u*u*y0+2*u*t*cy+t*t*y1;
      double r0=3.5-1.5*(i-1)/(double)N, r1=3.5-1.5*t; if(i>N-3){ r0+=0.3; r1+=0.3; }
      Cap(px,py,x,y,r0,r1, t<0.45?K:(t<0.72?G:Wh)); px=x; py=y; } }
  void TailStand(double hx,double hy){
    double m=tailMode, w=tailWag;
    double lx=hx-12,ly=hy+1,tx=hx-18,ty=hy+9, ux=hx-15,uy=hy-10,vx=hx+2,vy=hy-15;
    Tail(hx-1.5,hy-2, lx+(ux-lx)*m+w*1.2, ly+(uy-ly)*m, tx+(vx-tx)*m+w*3.2, ty+(vy-ty)*m); }

  void Leg(double jx,double jy,double px,double py,double l1,double l2,int bend,double r,int cu,int cl,int paw){
    double dx=px-jx, dy=py-jy, d=Math.Sqrt(dx*dx+dy*dy), dm=(l1+l2)*0.995;
    if(d>dm){ px=jx+dx*dm/d; py=jy+dy*dm/d; dx=px-jx; dy=py-jy; d=dm; } if(d<0.6) d=0.6;
    double a=(l1*l1-l2*l2+d*d)/(2*d), h=Math.Sqrt(Math.Max(0,l1*l1-a*a)), ux=dx/d, uy=dy/d;
    double kx=jx+ux*a-uy*h*bend, ky=jy+uy*a+ux*h*bend;
    Cap(jx,jy,kx,ky,r*1.2,r,cu); Cap(kx,ky,px,py-1,r,r*0.85,cl);
    Rect((int)Math.Round(px-1.5),(int)Math.Round(py)-2,4,2,paw); }
  void Paw(double ph,double rest,double gy,out double px,out double py){
    double p=ph-Math.Floor(ph), dx, ly=0;
    if(p<duty){ dx=stride*(0.5-p/duty); } else { double u=(p-duty)/(1-duty); dx=stride*(-0.5+u); ly=stride*0.3*Math.Sin(Math.PI*u); }
    px=rest+dx; py=gy-ly; }

  double hX,hY,hC,hS;
  double WX(double x,double y){ return hX+hC*x-hS*y; } double WY(double x,double y){ return hY+hS*x+hC*y; }
  void LDisc(double x,double y,double r,int c){ Disc(WX(x,y),WY(x,y),r,c); }
  void LCap(double ax,double ay,double bx,double by,double ra,double rb,int c){ Cap(WX(ax,ay),WY(ax,ay),WX(bx,by),WY(bx,by),ra,rb,c); }
  void LTri(double a,double b2,double c,double d,double e,double f,int col){ Tri(WX(a,b2),WY(a,b2),WX(c,d),WY(c,d),WX(e,f),WY(e,f),col); }
  void Head(double x,double y,double ang){
    hX=x; hY=y; hC=Math.Cos(ang); hS=Math.Sin(ang); double et=earT, o=open;
    LTri(0.6,-4.0, 3.4+et*0.5,-9.0, 4.2,-2.8, Fk);
    LDisc(0,0,5.4,K);
    LTri(-4.6,-2.0, -3.0+et*0.9,-10.0, 0.8,-4.4, K);
    LTri(-3.5,-3.4, -2.8+et*0.9,-7.8, -0.5,-4.5, L);
    LDisc(1.6,2.2,4.1,Wh); LDisc(-1.4,3.2,2.7,Wh);
    LCap(2.5,-3.8,3.0,0.2,0.7,1.0,Wh);
    LDisc(2.3,-0.7,2.2,K); LDisc(1.7,-3.0,0.85,Wh);
    if(blink>0) LCap(1.3,-0.6,3.3,-0.6,0.5,0.5,Dk);
    else { LDisc(2.3,-0.7,1.2,Bl); Px((int)Math.Floor(WX(3.0,-0.6)),(int)Math.Floor(WY(3.0,-0.6)),Dk); }
    LCap(3.2,1.8,7.4,2.6,2.7,1.9,Wh);
    if(o>0.08){ LCap(3.6,3.5,7.0,3.7+o*2.6,1.0,1.0,Dk); LCap(2.4,4.0,6.4,4.3+o*3.6,1.3,1.1,Wh);
                if(o>0.35) LDisc(5.7,4.5+o*3.3,1.35,Pk); }
    LDisc(8.3,1.7,1.15,Dk); }

  void Stand(){
    double by=stride*0.08*Math.Cos(phase*4*Math.PI), ay=GY-16.5-by, hx=13, cx=31;
    double hy=ay-pitch-bow*1.0, cy=ay+pitch+bow*6.0;
    double nF=trot>0?0:0.25, fH=trot>0?0:0.5, fF=trot>0?0.5:0.75, nH=trot>0?0.5:0.0;
    double[] rx={cx-0.5, cx+2.5, hx+1, hx+4}; double[] ph={nF,fF,nH,fH}; double[] px=new double[4], py=new double[4];
    for(int i=0;i<4;i++){ Paw(phase+ph[i],rx[i],GY,out px[i],out py[i]);
      py[i]-=tuck*8.0+spread*3.0; if(i<2){ px[i]+=bow*5.0+spread*3.0-tuck*2.0; } else { px[i]-=spread*3.0+tuck*1.0; } }
    TailStand(hx,hy);
    Leg(cx+2,cy+2.2,px[1],py[1],7.2,7.6,1,1.7,Fk,Fp,Fp);
    Leg(hx+4,hy+2.2,px[3],py[3],7.0,7.8,-1,1.8,Fk,Fp,Fp);
    Torso(hx,hy,cx,cy,5.4,6.2);
    if(pack>0){ double f=flame;
      if(f>0){ Cap(22,ay+8.5,22,ay+11+9*f,2.7,0.8,Rd); Cap(22,ay+8.5,22,ay+10+5.5*f,1.6,0.4,Yl); }
      Cap(22,ay-3,22,ay+4,3.2,3.2,Tg); Rect(19,(int)(ay),6,2,Ur); Rect(20,(int)(ay-4),1,7,Wh); Disc(22,ay-3.8,2.4,Nz);
      Rect(20,(int)(ay+5),4,2,Nz); Rect(19,(int)(ay+6),6,2,Nz); }
    Disc(hx+1.5,hy+2.2,4.8,G);
    Leg(hx+1,hy+2.5,px[2],py[2],7.0,7.8,-1,1.9,G,Wh,Wh);
    Cap(cx-1,cy-1.5,cx+4,cy-5.5,4.6,3.8,G); Cap(cx-1,cy-3.5,cx+3.5,cy-6.5,3.1,3.0,K);
    Disc(cx+3.5,cy+0.8,4.6,Wh);
    Leg(cx-1,cy+2.5,px[0],py[0],7.2,7.6,1,1.8,G,Wh,Wh);
    Head(cx+8.5,cy-6.8+by*0.6,headPitch+bow*0.35); }

  void Sit(bool typing){
    double br=breath*0.35, hx=11, hy=GY-8, cx=29, cy=GY-17-br, up=Math.Max(0,-headPitch);
    Tail(8,GY-7, -3,GY-3.5, -9+tailWag*4.0, GY-2.5-tailMode*12);
    Leg(cx+2.5,cy+3.5,cx+4.5,GY,7.2,7.6,1,1.7,Fk,Fp,Fp);
    Torso(hx,hy,cx,cy,5.8,5.6+br);
    Disc(12.5,GY-7.8,6.2,G); Disc(11.5,GY-6.5,3.4,L);
    if(scratch>0){ double j=Math.Sin(scratchT)*scratch; Leg(15,GY-9,cx-1+j*2.2,cy+4.5+Math.Abs(j)*1.2,7.0,7.8,-1,1.9,G,Wh,Wh); }
    else Cap(14,GY-1.7,24,GY-1.6,1.5,1.5,Wh);
    Cap(cx-1,cy-1.5,cx+4,cy-5.5,4.6,3.8,G); Cap(cx-1,cy-3.5,cx+3.5,cy-6.5,3.1,3.0,K); Disc(cx+3.5,cy+1,4.6,Wh);
    if(typing){
      Rect(35,(int)GY-3,17,1,Tg); Rect(35,(int)GY-2,17,2,Xb);
      Cap(50,GY-3,53,GY-17,1.0,1.0,Tg); Cap(48.8,GY-3.5,51.7,GY-16,0.7,0.7,Sc);
      Leg(cx+2.5,cy+3.2,42.5,GY-3-(1-hand)*1.6,7.2,7.6,1,1.7,Fk,Fp,Fp);
      Leg(cx-0.5,cy+3.5,39.5,GY-3-hand*1.6,7.2,7.6,1,1.8,G,Wh,Wh); }
    else Leg(cx-0.5,cy+3.5,cx+1.5,GY,7.2,7.6,1,1.8,G,Wh,Wh);
    Head(cx+8-up*2,cy-6.8-up*1.5,headPitch); }

  void Lie(){
    double br=breath*0.4;
    Tail(8,GY-8, -6,GY-11, 4+tailWag*2.0,GY-16.5);
    Cap(23,GY-2.5,36,GY-2.3,1.4,1.4,Fp);
    Torso(9,GY-5.5,27,GY-5.5-br,5.0,5.2+br);
    Cap(14,GY-1.6,21,GY-1.6,1.4,1.4,Wh);
    Cap(26,GY-5,29,GY-2,1.9,1.7,G); Cap(26,GY-1.8,39,GY-1.6,1.6,1.5,Wh);
    Head(36,GY-6.3+br*0.5,0.25+headPitch); }

  public byte[] Render(){
    Array.Clear(b,0,b.Length);
    if(pose==0) Stand(); else if(pose==1) Sit(false); else if(pose==2) Lie(); else Sit(true);
    byte[] o=new byte[W*H*4];
    for(int y=0;y<H;y++) for(int x=0;x<W;x++){
      int c=b[y*W+x];
      if(c==0){ bool e=(x>0&&b[y*W+x-1]!=0)||(x<W-1&&b[y*W+x+1]!=0)||(y>0&&b[(y-1)*W+x]!=0)||(y<H-1&&b[(y+1)*W+x]!=0); if(e) c=Ol; }
      if(c==0) continue; int v=pal[c], i=(y*W+x)*4; o[i]=(byte)(v&255); o[i+1]=(byte)((v>>8)&255); o[i+2]=(byte)((v>>16)&255); o[i+3]=255; }
    return o; }
}
'@

$S = 2; $FW = [Pup]::W; $FH = [Pup]::H; $GY = [Pup]::GY; $OX = [Pup]::OX
$wb = [Windows.Media.Imaging.WriteableBitmap]::new($FW,$FH,96,96,[Windows.Media.PixelFormats]::Bgra32,$null)
$rc = [Windows.Int32Rect]::new(0,0,$FW,$FH)
$pup = New-Object Pup
function Draw { $wb.WritePixels($rc, $pup.Render(), $FW*4, 0) }
$cwb = [Windows.Media.Imaging.WriteableBitmap]::new([Chute]::W,[Chute]::H,96,96,[Windows.Media.PixelFormats]::Bgra32,$null)
$cwb.WritePixels([Windows.Int32Rect]::new(0,0,[Chute]::W,[Chute]::H), [Chute]::Render(), [Chute]::W*4, 0)

if ($env:MASCOTE_PREVIEW) {
  $list = @(@{pose=0;phase=0;stride=10},@{pose=0;tailMode=1.0;stride=0},@{pose=0;phase=.1;stride=15;trot=1;tailMode=1.0;open=.7;pitch=1.2},@{pose=1;scratch=1;scratchT=1.2;blink=1;headPitch=.3},
            @{pose=1;open=.4;blink=1;headPitch=.3;tailMode=.4},@{pose=2;blink=1},@{pose=0;tuck=.55;pack=1;flame=.8;pitch=.8;open=.4;tailMode=.35;headPitch=-.1},@{pose=0;spread=.7;tailMode=.5;open=.3;headPitch=.15},
            @{pose=3;headPitch=.15;hand=1},@{pose=1;headPitch=-.9;open=.55},@{pose=0;bow=1;open=.8;tailMode=1},@{pose=1;headPitch=-.4})
  $z = 5; $dv = [Windows.Media.DrawingVisual]::new(); [Windows.Media.RenderOptions]::SetBitmapScalingMode($dv,'NearestNeighbor')
  $dc = $dv.RenderOpen(); $dc.DrawRectangle([Windows.Media.Brushes]::DimGray,$null,[Windows.Rect]::new(0,0,4*$FW*$z,3*$FH*$z))
  for ($i=0; $i -lt $list.Count; $i++) { $pup = New-Object Pup; foreach ($k in $list[$i].Keys) { $pup.$k = $list[$i][$k] }
    Draw; $c = $wb.Clone(); $dc.DrawImage($c, [Windows.Rect]::new(($i%4)*$FW*$z, [math]::Floor($i/4)*$FH*$z, $FW*$z, $FH*$z)) }
  $dc.DrawImage($cwb, [Windows.Rect]::new(10, 10, [Chute]::W*$z/2, [Chute]::H*$z/2))
  $dc.Close(); $rt = [Windows.Media.Imaging.RenderTargetBitmap]::new(4*$FW*$z,3*$FH*$z,96,96,[Windows.Media.PixelFormats]::Pbgra32); $rt.Render($dv)
  $enc = [Windows.Media.Imaging.PngBitmapEncoder]::new(); $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($rt))
  $fs = [IO.File]::Create($env:MASCOTE_PREVIEW); $enc.Save($fs); $fs.Close(); return }

function Brush($hex) { [Windows.Media.BrushConverter]::new().ConvertFromString($hex) }
function Vis($el, $on) { $el.Visibility = if ($on) {'Visible'} else {'Collapsed'} }
function Clamp($v, $a, $b) { [math]::Max($a, [math]::Min($b, $v)) }

# ---- elementos visuais
$cv = [Windows.Controls.Canvas]::new()
$shadow = [Windows.Shapes.Ellipse]::new(); $shadow.Width = 34*$S; $shadow.Height = 6; $shadow.Fill = [Windows.Media.Brushes]::Black
$img = [Windows.Controls.Image]::new(); $img.Source = $wb; $img.Width=$FW*$S; $img.Height=$FH*$S; $img.Stretch='Fill'
[Windows.Media.RenderOptions]::SetBitmapScalingMode($img,'NearestNeighbor')
$img.RenderTransformOrigin = [Windows.Point]::new(($OX+27.0)/$FW, 0.5)
$flip = [Windows.Media.ScaleTransform]::new(1,1); $img.RenderTransform = $flip
$cimg = [Windows.Controls.Image]::new(); $cimg.Source = $cwb; $cimg.Width=[Chute]::W*$S; $cimg.Height=[Chute]::H*$S; $cimg.Stretch='Fill'
[Windows.Media.RenderOptions]::SetBitmapScalingMode($cimg,'NearestNeighbor')
$clines = @(); foreach ($i in 1..4) { $l=[Windows.Shapes.Line]::new(); $l.Stroke = Brush '#8A5A44'; $l.StrokeThickness=1.2; $clines += $l }
$bt = [Windows.Controls.TextBlock]::new(); $bt.FontSize=12; $bt.FontWeight='Bold'; $bt.Foreground = Brush '#222222'
$bubble = [Windows.Controls.Border]::new(); $bubble.Background=[Windows.Media.Brushes]::White; $bubble.CornerRadius=[Windows.CornerRadius]::new(7)
$bubble.Padding=[Windows.Thickness]::new(6,1,6,1); $bubble.BorderBrush = Brush '#444444'; $bubble.BorderThickness=[Windows.Thickness]::new(1.5); $bubble.Child=$bt
$zzz = [Windows.Controls.TextBlock]::new(); $zzz.FontSize=16; $zzz.FontWeight='Bold'; $zzz.Foreground = Brush '#BFD7FF'
# borboleta
$bf = [Windows.Controls.Canvas]::new()
$wL = [Windows.Shapes.Ellipse]::new(); $wL.Height=10; $wL.Fill = Brush '#FF8FC8'; $wR = [Windows.Shapes.Ellipse]::new(); $wR.Height=10; $wR.Fill = Brush '#8FD0FF'
$bb = [Windows.Shapes.Rectangle]::new(); $bb.Width=2; $bb.Height=9; $bb.Fill = Brush '#333333'; [Windows.Controls.Canvas]::SetTop($bb,0.5)
foreach ($e in $wL,$wR,$bb) { [void]$bf.Children.Add($e) }
foreach ($e in $shadow,$img,$cimg) { [void]$cv.Children.Add($e) }; foreach ($l in $clines) { [void]$cv.Children.Add($l) }
foreach ($e in $bubble,$zzz,$bf) { [void]$cv.Children.Add($e) }
$hearts = New-Object System.Collections.ArrayList; $sparks = New-Object System.Collections.ArrayList

$win = [Windows.Window]::new()
$win.WindowStyle='None'; $win.AllowsTransparency=$true; $win.Background=[Windows.Media.Brushes]::Transparent
$win.Topmost=$true; $win.ShowInTaskbar=$false; $win.Content=$cv; $win.Left=0; $win.Top=0
$win.Width=[Windows.SystemParameters]::PrimaryScreenWidth; $win.Height=[Windows.SystemParameters]::PrimaryScreenHeight
$win.Add_SourceInitialized({
  $h = [Windows.Interop.WindowInteropHelper]::new($win).Handle; $q.hwnd = $h
  [void][W]::SetWindowLong($h,-20,([W]::GetWindowLong($h,-20) -bor 0x20 -bor 0x80 -bor 0x08000000)) })   # click-through

# ---- estado
$wa = [Windows.SystemParameters]::WorkArea; $sw = $win.Width
$ground = $wa.Bottom - $GY*$S
$minX = -($OX+2)*$S; $maxX = $sw - ($OX+53)*$S
$q = @{ st=''; x=$sw*0.4; y=-170.0; vx=0.0; vy=0.0; dir=1; t=0; fr=0; left=0; wx=0.0; wy=0.0; nWay=0
        lastKey=-9999; lastInput=0; lastMouse=-9999; lastHover=-9999; petT=0; sayUntil=0; earUntil=0; bfEnd=-1; bx=0.0; by=0.0
        pmx=0.0; pmy=0.0; pdown=$false; drag=$false; interactive=$false; dox=0.0; doy=0.0; moved=0.0; hwnd=[IntPtr]::Zero; phase=0.0; stride=0.0; tail=0.2; open=0.0; bow=0.0; hp=0.0; tuck=0.0; spread=0.0; pitch=0.0 }
$rnd = [Random]::new()
$keys = @(8,9,13) + (32..90) + (96..111) + (186..226)

function Say($text, $frames) { $bt.Text = $text; $q.sayUntil = $q.fr + $frames; Vis $bubble $true }
function Heart($px, $py) {
  $tb = [Windows.Controls.TextBlock]::new(); $tb.Text = [string][char]0x2665; $tb.Foreground = Brush '#FF5C7A'; $tb.FontSize = 13
  [Windows.Controls.Canvas]::SetLeft($tb,$px); [Windows.Controls.Canvas]::SetTop($tb,$py); [void]$cv.Children.Add($tb)
  [void]$hearts.Add(@{ el=$tb; life=55; vx=($rnd.NextDouble()-0.5) }) }
function Spark($px, $py, $dir) {
  $e = [Windows.Shapes.Ellipse]::new(); $e.Width=5; $e.Height=5; $e.Fill = Brush '#FFD84A'
  [Windows.Controls.Canvas]::SetLeft($e,$px); [Windows.Controls.Canvas]::SetTop($e,$py); [void]$cv.Children.Add($e)
  [void]$sparks.Add(@{ el=$e; life=26; x=$px; y=$py; vx=(($rnd.NextDouble()-0.5)*0.8 - $dir*0.4); vy=(1.2+$rnd.NextDouble()*1.5) }) }
function New-Waypoint { $q.wx = 40 + $rnd.Next([int]($sw - 260)); $q.wy = 50 + $rnd.Next([int]($ground*0.5)) }
function Set-State($new) {
  $q.st = $new; $q.t = 0
  Vis $cimg ($new -eq 'chute'); foreach ($l in $clines) { Vis $l ($new -eq 'chute') }; Vis $zzz ($new -eq 'sleep')
  switch ($new) {
    'walk'  { $q.left = 200 + $rnd.Next(260) }
    'sniff' { $q.left = 220 + $rnd.Next(120) }
    'sit'   { $q.left = 170 + $rnd.Next(220) }
    'howl'  { $q.left = 170; Say 'Auuuuu~' 160 }
    'yawn'  { $q.left = 90; Say 'Aaaahn...' 80 }
    'bow'   { $q.left = 80 }
    'run'   { $q.left = 110 + $rnd.Next(140) }
    'scratch' { $q.left = 150 }
    'curious' { $q.left = 150; Say '?' 90 }
    'butterfly' { $q.left = 300; $q.dir = if ($rnd.Next(2)) {1} else {-1}; $q.bx = $q.x + 100*$q.dir; $q.by = $ground - 60; $q.bfEnd = -1 }
    'fly'   { $q.nWay = 2 + $rnd.Next(3); New-Waypoint; $q.vx = 0.0; $q.vy = 0.0 }
    'chute' { if ($q.vy -lt 3) { $q.vy = 3.5 } }
    'type'  { $q.dir = 1; $q.x = [math]::Min($q.x, $sw - ($OX+54)*$S) }
  } }
function Next-State {
  $r = $rnd.Next(100)
  if ($r -lt 13) { Set-State 'sit' } elseif ($r -lt 23) { Set-State 'sniff' } elseif ($r -lt 29) { Set-State 'howl' }
  elseif ($r -lt 35) { Set-State 'bow' } elseif ($r -lt 43) { $q.dir = if ($rnd.Next(2)) {1} else {-1}; Set-State 'run' }
  elseif ($r -lt 51) { Set-State 'scratch' } elseif ($r -lt 58) { Set-State 'curious' } elseif ($r -lt 65) { Set-State 'butterfly' }
  elseif ($r -lt 82) { Set-State 'fly' } else { $q.dir = -$q.dir; Set-State 'walk' } }
Set-State 'chute'

$timer = [Windows.Threading.DispatcherTimer]::new(); $timer.Interval = [TimeSpan]::FromMilliseconds(16)
$timer.Add_Tick({
  if ([W]::GetAsyncKeyState(0x1B) -band 0x8000) { $win.Close(); return }
  $q.fr++; $q.t++; $fr = $q.fr
  # --- entradas
  $pt = New-Object W+PT; [void][W]::GetCursorPos([ref]$pt)
  $m = $win.PointFromScreen([Windows.Point]::new($pt.X,$pt.Y)); $mx = $m.X; $my = $m.Y
  $moved = [math]::Abs($mx-$q.pmx) + [math]::Abs($my-$q.pmy)
  if ($moved -gt 2) { $q.lastMouse = $fr; $q.lastInput = $fr }
  $q.pmx = $mx; $q.pmy = $my
  $down = ([W]::GetAsyncKeyState(1) -band 0x8000) -ne 0; $click = $down -and -not $q.pdown; $q.pdown = $down
  if ($click) { $q.lastInput = $fr }
  foreach ($k in $keys) { if ([W]::GetAsyncKeyState($k) -band 0x8000) { $q.lastKey = $fr; $q.lastInput = $fr; break } }
  $typing = ($fr - $q.lastKey) -lt 90
  $cx = $q.x + ($OX+27)*$S
  $onGround = $q.y -ge $ground - 2
  $hov = ($mx -gt $q.x+($OX+3)*$S-6) -and ($mx -lt $q.x+($OX+52)*$S+6) -and ($my -gt $q.y+3*$S-6) -and ($my -lt $q.y+$GY*$S+6)
  if ($hov) { $q.lastHover = $fr; if (($fr-$q.lastMouse) -lt 25) { $q.petT++ } } elseif ($q.petT -gt 0) { $q.petT-- }
  $want = $hov -or $q.drag
  if ($want -ne $q.interactive) { $q.interactive = $want
    $ex = [W]::GetWindowLong($q.hwnd,-20); $ex = if ($want) { $ex -band (-bnot 0x20) } else { $ex -bor 0x20 }
    [void][W]::SetWindowLong($q.hwnd,-20,$ex); $win.Cursor = if ($want) { [Windows.Input.Cursors]::Hand } else { [Windows.Input.Cursors]::Arrow } }
  $st0 = $q.st
  # --- transicoes globais
  if ($click -and $hov -and -not $q.drag -and $st0 -notin 'type','land') {
    $q.drag = $true; $q.dox = $mx - $q.x; $q.doy = $my - $q.y; $q.moved = 0.0; $q.vx = 0.0; $q.vy = 0.0; $win.Cursor = [Windows.Input.Cursors]::SizeAll; Set-State 'drag'; Say 'Ei!' 40 }
  elseif ($q.drag) { }
  elseif ($typing -and $st0 -notin 'type','land') { if ($onGround) { $q.y = $ground; Set-State 'type' } else { Set-State 'land' } }
  elseif ($q.petT -gt 20 -and $onGround -and $st0 -in 'walk','sniff','sit','howl','run','scratch','curious','butterfly','sleep','yawn','bow') { Set-State 'pet' }
  elseif ($st0 -in 'walk','sniff','sit','howl' -and ($fr-$q.lastInput) -gt 1500) { Set-State 'yawn' }

  # --- alvos de animacao por estado
  $pose=0; $trot=0; $v=0.0; $stride=0.0; $duty=0.6; $tailT=0.2; $wagA=0.3; $wagF=0.12; $openT=0.0; $bowT=0.0; $hpT=0.0
  $tuckT=0.0; $spreadT=0.0; $pack=0; $flame=0.0; $hand=0; $pitchT=0.0; $scr=0.0; $eyes=$false; $flap=$false
  switch ($q.st) {
    'walk'  { $v=1.5; $stride=10; $q.y=$ground; $tailT=0.3
              if ($q.t -gt $q.left) { Next-State } }
    'sniff' { $v=0.7; $stride=7; $q.y=$ground; $hpT=0.55; $tailT=0.15
              if ($q.t -gt $q.left) { Next-State } }
    'run'   { $v=4.2; $stride=15; $duty=0.42; $trot=1; $q.y=$ground; $tailT=1.0; $wagA=0.6; $wagF=0.4; $openT=0.7; $pitchT=1.0
              if ($q.t -gt $q.left) { Set-State 'sit' } }
    'sit'   { $pose=1; $q.y=$ground; $tailT=0.0; $wagA=0.6; $wagF=0.08
              if ($q.t -gt $q.left) { Next-State } }
    'howl'  { $pose=1; $q.y=$ground; $hpT=-0.95; $openT=0.55
              if ($q.t -gt $q.left) { Next-State } }
    'yawn'  { $pose=1; $q.y=$ground; $hpT=-0.55; $openT=1.0; $eyes=$true
              if ($q.t -gt $q.left) { Set-State 'sleep' } }
    'scratch' { $pose=1; $q.y=$ground; $scr=1.0; $hpT=0.3; $eyes=$true; $tailT=0.0; $wagA=0.5; $wagF=0.2; $openT=0.3
              if ($q.t -gt $q.left) { Next-State } }
    'curious' { $pose=1; $q.y=$ground; $tailT=0.15; $wagA=0.8; $wagF=0.15
              $hpT = if ($q.t -lt 70) { -0.45 } else { 0.28 }; if ($q.t -eq 70) { $q.earUntil = $fr + 16 }
              if ($q.t -gt $q.left) { Next-State } }
    'butterfly' { $pose=1; $q.y=$ground; $tailT=0.2; $wagA=0.8; $wagF=0.2; $openT=0.3
              $q.bx = $cx + $q.dir*(95 + 45*[math]::Sin($q.t/38)); $q.by = $ground - 70 + 38*[math]::Sin($q.t/23)
              $hpT = Clamp ([math]::Atan2($q.by - ($q.y+12*$S), 70)) -0.8 0.3
              if ($q.t -gt $q.left) { $q.bfEnd = $fr + 90; $q.vy = -9; Set-State 'jump'; Say '!' 40 } }
    'pet'   { $pose=1; $q.y=$ground; $openT=0.4; $tailT=0.5; $wagA=1.0; $wagF=0.5; $hpT=0.32; $eyes=$true
              if ($fr % 14 -eq 0 -and ($fr-$q.lastMouse) -lt 20) { Heart ($mx + $rnd.Next(-12,12)) ($my - 18) }
              if (($fr-$q.lastHover) -gt 40) { $q.petT = 0; if ($q.t -gt 120) { Say 'Au!' 50 }; Set-State 'bow' } }
    'sleep' { $pose=2; $q.y=$ground; $tailT=0.0; $wagA=0.1; $wagF=0.05; $eyes=$true
              $zzz.Text = @('z','zZ','zZz')[[int]([math]::Floor($q.t/40)) % 3]
              [Windows.Controls.Canvas]::SetLeft($zzz, $cx + 14*$S); [Windows.Controls.Canvas]::SetTop($zzz, $q.y + 14*$S - 6*[math]::Sin($q.t/15))
              if (($fr-$q.lastInput) -lt 3) { Set-State 'sit' } }
    'bow'   { $bowT=1.0; $tailT=1.0; $wagA=0.7; $wagF=0.45; $openT=0.8; $q.y=$ground
              if ($q.t -gt $q.left) { if ($rnd.Next(2)) { $q.dir = -$q.dir; Set-State 'run' } else { Set-State 'sit' } } }
    'jump'  { $spreadT=1.0; $openT=0.8; $tailT=1.0; $wagA=0.5; $wagF=0.4; $q.y += $q.vy; $q.vy += 0.55
              if ($q.y -ge $ground) { $q.y=$ground; Set-State 'sit' } }
    'fly'   { $pack=1; $tuckT=0.55 + 0.1*[math]::Sin($q.t/7); $tailT=0.35; $wagA=0.5; $wagF=0.3; $openT=0.4; $flap=$true; $hpT=-0.1
              $dx = $q.wx - $q.x; $dy = $q.wy - $q.y
              $q.vx += ((Clamp ($dx*0.022) -4.5 4.5) - $q.vx)*0.05; $q.vy += ((Clamp ($dy*0.035) -3.5 3.5) - $q.vy)*0.05
              $q.x += $q.vx; $q.y += $q.vy + 0.35*[math]::Sin($q.t/9); $q.x = Clamp $q.x $minX $maxX; $q.y = [math]::Min($q.y, $ground)
              if ([math]::Abs($q.vx) -gt 0.6) { $q.dir = if ($q.vx -gt 0) {1} else {-1} }
              $pitchT = Clamp (0.22*[math]::Abs($q.vx) + 0.18*$q.vy) -0.5 1.1
              $flame = 0.45 + 0.35*$rnd.NextDouble() + 0.2*(Clamp (-$q.vy/3) 0 1)
              if ([math]::Abs($dx) -lt 30 -and [math]::Abs($dy) -lt 30) { $q.nWay--; if ($q.nWay -le 0) { Say 'Ops!' 50; Set-State 'chute' } else { New-Waypoint } } }
    'chute' { $spreadT=0.7; $tailT=0.4; $wagA=0.5; $wagF=0.1; $openT=0.3; $hpT=0.1
              $q.vy += (1.3 - $q.vy)*0.07; $q.vx *= 0.97; $q.y += $q.vy; $q.x += $q.vx + 0.25*$q.dir; $q.x = Clamp $q.x $minX $maxX
              if ($q.y -ge $ground) { $q.y=$ground; Set-State 'walk' } }
    'land'  { $pack=1; $tuckT=0.55; $tailT=0.4; $flame=0.5 + 0.5*$rnd.NextDouble(); $flap=$true
              $q.vy += (6.5 - $q.vy)*0.08; $q.y += $q.vy; $pitchT=0.2
              if ($q.y -ge $ground) { $q.y=$ground; Set-State 'type' } }
    'drag'  { $spreadT=0.9 + 0.25*[math]::Sin($q.t/6); $openT=0.5; $tailT=0.5; $wagA=0.6; $wagF=0.3; $flap=$true
              if ($down) { $nx = Clamp ($mx-$q.dox) $minX $maxX; $ny = Clamp ($my-$q.doy) -60 $ground
                $q.vx = ($nx-$q.x)*0.5 + $q.vx*0.5; $q.vy = ($ny-$q.y)*0.5 + $q.vy*0.5; $q.moved += [math]::Abs($nx-$q.x) + [math]::Abs($ny-$q.y); $q.x = $nx; $q.y = $ny
                if ([math]::Abs($q.vx) -gt 1.5) { $q.dir = if ($q.vx -gt 0) {1} else {-1} } }
              else { $q.drag = $false; $win.Cursor = [Windows.Input.Cursors]::Hand; $q.vx = Clamp $q.vx -8 8; $q.vy = Clamp $q.vy -10 10
                if ($q.moved -lt 8) { Say 'Au!' 70; foreach ($i in 1..3) { Heart ($cx + $rnd.Next(-30,30)) ($q.y + 10) }
                  if ($q.y -ge $ground - 2) { $q.y=$ground; $q.vy = -8.5; Set-State 'jump' } else { Set-State 'fall' } }
                elseif ($ground - $q.y -gt 120) { Set-State 'chute' } else { Set-State 'fall' } } }
    'fall'  { $spreadT=1.0; $openT=0.6; $tailT=0.7; $wagA=0.5; $wagF=0.3; $flap=$true
              $q.vy += 0.7; $q.x += $q.vx; $q.vx *= 0.98; $q.y += $q.vy; $q.x = Clamp $q.x $minX $maxX
              if ($q.y -ge $ground) { $q.y=$ground; Say 'Uff!' 40; Set-State 'bow' } }
    'type'  { $pose=3; $tailT=0.0; $wagA=0.3; $wagF=0.2; $hpT=0.2; $hand = if (([int]([math]::Floor($q.t/4)) % 2) -eq 0) {1} else {0}
              if (-not $typing) { Set-State 'walk' } }
  }
  if ($q.st -in 'walk','sniff','run') { $q.x += $v*$q.dir
    if ($q.x -gt $maxX) { $q.dir=-1 } elseif ($q.x -lt $minX) { $q.dir=1 } }
  if ($q.st -eq 'type') { $q.dir = 1 }
  if ($rnd.Next(320) -eq 0 -or $click) { $q.earUntil = $fr + 16 }

  # --- suavizacao + marcha
  $q.tail += ($tailT-$q.tail)*0.1; $q.open += ($openT-$q.open)*0.25; $q.bow += ($bowT-$q.bow)*0.15; $q.hp += ($hpT-$q.hp)*0.12
  $q.tuck += ($tuckT-$q.tuck)*0.15; $q.spread += ($spreadT-$q.spread)*0.2; $q.pitch += ($pitchT-$q.pitch)*0.1; $q.stride += ($stride-$q.stride)*0.15
  if ($stride -gt 0 -and $v -gt 0) { $q.phase = ($q.phase + ($v/$S)*$duty/$stride) % 1 }
  $pup.pose=$pose; $pup.trot=$trot; $pup.phase=$q.phase; $pup.stride=$q.stride; $pup.duty=$duty; $pup.pitch=$q.pitch*1.2; $pup.bow=$q.bow
  $pup.tuck=$q.tuck; $pup.spread=$q.spread; $pup.tailMode=$q.tail; $pup.tailWag=[math]::Sin($fr*$wagF)*$wagA; $pup.headPitch=$q.hp; $pup.open=$q.open
  $pup.earT = if ($flap) { 0.9*[math]::Sin($fr*0.7) } elseif ($fr -lt $q.earUntil) { [math]::Sin(($q.earUntil-$fr)*0.9) } else { 0 }
  $pup.breath=[math]::Sin($fr/22); $pup.hand=$hand; $pup.pack=$pack; $pup.flame=$flame; $pup.scratch=$scr; $pup.scratchT=$fr*0.9
  $pup.blink = if ((($fr % 210) -lt 6) -or $eyes) {1} else {0}
  Draw

  # --- posicao e overlays
  $flip.ScaleX = $q.dir
  $sw1 = if ($q.st -eq 'chute') { 9*[math]::Sin($q.t/32) } else { 0 }
  [Windows.Controls.Canvas]::SetLeft($img,$q.x + $sw1); [Windows.Controls.Canvas]::SetTop($img,$q.y)
  if ($q.st -eq 'chute') {
    $hxS = if ($q.dir -eq 1) { $OX+20 } else { 2*($OX+27) - ($OX+20) }
    $Hx = $q.x + $sw1 + $hxS*$S; $Hy = $q.y + 14*$S
    $cl = $Hx - 0.9*$sw1 - 20*$S; $ct = $Hy - 84
    [Windows.Controls.Canvas]::SetLeft($cimg,$cl); [Windows.Controls.Canvas]::SetTop($cimg,$ct); $cimg.Opacity = Clamp ($q.t/8) 0 1
    $k = 0; foreach ($l in $clines) { $l.X1 = $cl + (3,14,26,37)[$k]*$S; $l.Y1 = $ct + 17*$S; $l.X2 = $Hx; $l.Y2 = $Hy; $l.Opacity = $cimg.Opacity; $k++ } }
  $alt = [math]::Max(0, $ground - $q.y)
  $shadow.Opacity = 0.3 * (Clamp (1 - $alt/320) 0.05 1); $shadow.Width = 34*$S*(Clamp (1 - $alt/700) 0.5 1)
  [Windows.Controls.Canvas]::SetLeft($shadow, $cx + $sw1 - $shadow.Width/2 - 2*$S*$q.dir); [Windows.Controls.Canvas]::SetTop($shadow, $ground + ($GY-1)*$S - 2)
  if ($fr -gt $q.sayUntil) { Vis $bubble $false }
  else { [Windows.Controls.Canvas]::SetLeft($bubble, [math]::Max(0,$cx - $bubble.ActualWidth/2)); [Windows.Controls.Canvas]::SetTop($bubble, $q.y - $(if ($q.st -eq 'chute') {100} else {12})) }
  # faiscas do jetpack
  if ($pack -gt 0 -and $fr % 2 -eq 0) { $nxc = if ($q.dir -eq 1) { $OX+22 } else { 2*($OX+27) - ($OX+22) }; Spark ($q.x + $nxc*$S - 2) ($q.y + (27+4*$flame)*$S) $q.dir }
  for ($i=$sparks.Count-1; $i -ge 0; $i--) { $p = $sparks[$i]; $p.life--
    if ($p.life -le 0) { $cv.Children.Remove($p.el); $sparks.RemoveAt($i) }
    else { $p.x += $p.vx; $p.y += $p.vy; $p.el.Width = 2 + $p.life/7; $p.el.Height = $p.el.Width; $p.el.Opacity = $p.life/26
      $p.el.Fill = if ($p.life -gt 17) { Brush '#FFD84A' } elseif ($p.life -gt 9) { Brush '#F25C2A' } else { Brush '#8A8F98' }
      [Windows.Controls.Canvas]::SetLeft($p.el,$p.x); [Windows.Controls.Canvas]::SetTop($p.el,$p.y) } }
  # borboleta
  if ($q.st -eq 'butterfly' -or $fr -lt $q.bfEnd) {
    if ($q.st -ne 'butterfly') { $q.bx += 2.2*$q.dir; $q.by -= 3 }
    $wv = 2 + 7*[math]::Abs([math]::Sin($fr*0.45)); $wL.Width=$wv; $wR.Width=$wv
    [Windows.Controls.Canvas]::SetLeft($wL,-$wv); [Windows.Controls.Canvas]::SetLeft($wR,0)
    [Windows.Controls.Canvas]::SetLeft($bf,$q.bx); [Windows.Controls.Canvas]::SetTop($bf,$q.by); Vis $bf $true } else { Vis $bf $false }
  for ($i=$hearts.Count-1; $i -ge 0; $i--) { $h = $hearts[$i]; $h.life--
    if ($h.life -le 0) { $cv.Children.Remove($h.el); $hearts.RemoveAt($i) }
    else { $h.el.Opacity = $h.life/55; [Windows.Controls.Canvas]::SetTop($h.el, [Windows.Controls.Canvas]::GetTop($h.el) - 0.8); [Windows.Controls.Canvas]::SetLeft($h.el, [Windows.Controls.Canvas]::GetLeft($h.el) + $h.vx) } }
})
$win.Add_Loaded({ $timer.Start() })
[void]$win.ShowDialog()
