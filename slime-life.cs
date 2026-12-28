// Camadas de vida: respiração, olhar em saltos, piscadas irregulares, núcleo luminoso.
// Roda por cima de qualquer estado, em passo fixo de 1/64 s, independente do ritmo de quadros.
using System;

public class Life {
 // O alvo fica no referencial da tela. O olhar e a contração chegam antes da batida.
 public string Approach;
 public double Brace;
 public void Prepare(string target, int frames, bool reduced) {
  Approach=frames>1 && frames<=6 ? target : null;
  Brace=Approach==null || reduced ? 0 : (7-frames)/5.0;
 }
 public double V = .2, A = .3, Energy = 1, Heat, Night, Dusk, Dir;
 public bool Asleep, Still;                               // dormindo; movimento reduzido
 public double Fuel = 1;
 public bool Thinking { get; set; }
 public double Orbit { get; private set; }
 public double Reply { get; private set; }
 // Brilho do halo no chão: segue o pensamento e pulsa na resposta.
 public double Halo { get { return Still || Asleep ? 0 : Math.Max(Orbit*(.8+.2*Math.Sin(phase*.9)), Reply>0 ? Math.Sin(Math.PI*Reply) : 0); } }
 double phase, hatX, hatY, hatVx, hatVy;
 int hatPx, hatPy;
 bool hatHeld;
 static double Smooth(double a, double b, double x) { x=Math.Max(0,Math.Min(1,(x-a)/(b-a))); return x*x*(3-2*x); }
 // Luz do dia por hora (0 a 24), sem degrau: entardecer quente, noite que chega aos poucos e amanhecer mais claro.
 public static double NightAt(double hour) {
  return hour<12 ? 1-Smooth(5,7,hour) : .5*Smooth(18,21,hour)+.5*Smooth(21.5,24,hour);
 }
 public static double DuskAt(double hour) {
  return hour<12 ? .6*Smooth(5,6.5,hour)*(1-Smooth(7,9,hour)) : Smooth(16.5,18.3,hour)*(1-Smooth(19,21,hour));
 }
 public void Delivered() {
  if(!Thinking && !Still && !Asleep) Reply=1;
 }
 public void CancelThinking() {
  Thinking=false; Orbit=0; Reply=0; phase=0;
 }
 public double[] Dream;
 public double Confidence = .5, Openness = .7, Curve, Tilt, Glow;
 public bool Hesitating;
 public double HesitationPhase, PointX, PointY, PointStrength;
 public int Emotion;
 public double AimX = double.NaN, AimY, BodyVx, BodyVy;   // alvo do olhar (NaN = livre) e velocidade do corpo
 public double Breath, BreathHz = .3, BreathDepth = 1, Beat, CoreX, CoreY, GazeX, GazeY, Lid, Lean;
 public int Blinks, Saccades;
 public double LastBlink, LastFix;                        // duração da última piscada e da última fixação (s)
 readonly Random r;
 readonly System.Diagnostics.Stopwatch clock = System.Diagnostics.Stopwatch.StartNew();
 double last, acc, pB, pH, cvx, cvy, tx, ty, fix = .8, nextBlink = 2, bl = -1, blDur = .14, v = .2, a = .3, lvx, lvy, px, ph;
 bool twice, placed;
 public Life(int seed) { r = new Random(seed); }

 double Gauss() { return Math.Sqrt(-2 * Math.Log(1 - r.NextDouble())) * Math.Cos(2 * Math.PI * r.NextDouble()); }
 double LogN(double median, double sigma, double lo, double hi) { return Math.Max(lo, Math.Min(hi, median * Math.Exp(sigma * Gauss()))); }
 static double Ease(double x) { return .5 - .5 * Math.Cos(Math.PI * x); }

 public void Advance(double dt) {
  acc += Math.Min(dt, .25);
  const double h = 1 / 64.0;
  while (acc >= h) { acc -= h; Step(h); }
 }

 void Step(double h) {
  if(Still || Asleep) { Orbit=0; Reply=0; }
  else {
   // A velocidade e o raio diminuem juntos. A fase não salta entre pedidos.
   Orbit=Thinking ? Math.Min(1,Orbit+8*h) : Math.Max(0,Orbit-5*h);
   phase+=7*h*Orbit;
   Reply=Thinking ? 0 : Math.Max(0,Reply-2.2*h);
  }
  if (Still || hatHeld) { hatX=hatY=hatVx=hatVy=0; }
  else {                                                  // mola frouxa: atrasa, passa um pouco e assenta
   hatVx-=h*(420*hatX+16*hatVx); hatVy-=h*(420*hatY+16*hatVy);
   hatX+=h*hatVx; hatY+=h*hatVy;
   if (Math.Abs(hatX)>2) { hatX=2*Math.Sign(hatX); hatVx=0; }
   if (hatY<-3) { hatY=-3; hatVy=0; } else if (hatY>2) { hatY=2; hatVy=0; }
  }
  v += (V - v) * h / .35; a += (Math.Min(1, A + .25 * Heat) - a) * h / .22;
  double blend = Math.Min(1, h*6);
  double certainty = Math.Max(0,Math.Min(1,Confidence));
  double face = Emotion==1 ? .35 : Emotion==2 ? -.35 : Emotion==3 ? .18 : Emotion==4 ? -.26 : 0;
  double interest = Emotion==1 ? .12 : Emotion==2 ? -.16 : Emotion==3 ? -.09 : 0;
  Openness += (Math.Max(.25,Math.Min(1,.45+.4*a+.15*certainty+interest))-Openness)*blend;
  Curve += (Math.Max(-1,Math.Min(1,v+.35*(certainty-.5)+face))-Curve)*blend;
  Tilt += (.12*(certainty-.5)+.08*v+.09*(a-.5)+face*.18-Tilt)*blend;
  Glow += (Math.Max(0,Math.Min(1,.4*a+.5*certainty+.1*v+face*.2))-Glow)*blend;
  // respiração: inspira 38%, solta 52%, pausa 10%; cada ciclo sorteia ritmo e fundo
  pB += h * BreathHz;
  if (pB >= 1) {
   pB -= 1;
   BreathHz = Asleep ? .14 : (.16 + .40 * a) * (1 + .08 * Gauss());
   BreathHz = Math.Max(.1, BreathHz);
   BreathDepth = Math.Max(.7, Math.Min(1.4, 1 + .15 * Gauss()));
  }
  Breath = (pB < .38 ? Ease(pB / .38) : pB < .90 ? 1 - Ease((pB - .38) / .52) : 0) * BreathDepth;
  // batida dupla
  pH += h * (Asleep ? .45 : .8 + 1.6 * a); pH -= Math.Floor(pH);
  double p1 = (pH - .08) / .05, p2 = (pH - .27) / .07;
  Beat = Math.Exp(-p1 * p1) + .6 * Math.Exp(-p2 * p2);
  // olhar: fixa e salta, nunca desliza
  fix -= h;
  bool aimed = !double.IsNaN(AimX);
  if (aimed && Math.Abs(AimX - tx) + Math.Abs(AimY - ty) > .9) fix = Math.Min(fix, .06);
  if (fix <= 0) {
   fix = LogN(Asleep ? 6 : 1.7 - .8 * a, .55, .25, 6); LastFix = fix;
   double ox = tx, oy = ty;
   if (aimed) { tx = AimX + .1 * Gauss(); ty = AimY + .08 * Gauss(); }
   else if (Still) { tx = 0; ty = 0; }
   else {
    tx = r.NextDouble() < .42 ? 0 : Math.Max(-1.7, Math.Min(1.7, .9 * Gauss()));
    ty = Math.Max(-.9, Math.Min(1.0, .4 * Gauss() + (v < 0 ? .35 : 0)));
   }
   if (Math.Abs(tx - ox) + Math.Abs(ty - oy) > .25) Saccades++;
  }
  double k = 1 - Math.Exp(-h / .018);
  GazeX += (tx - GazeX) * k; GazeY += (ty - GazeY) * k;
  // piscar: intervalo log-normal, 120 a 170 ms
  nextBlink -= h;
  if (bl < 0 && nextBlink <= 0) { bl = 0; blDur = .12 + .05 * r.NextDouble(); LastBlink = blDur; Blinks++; }
  if (bl >= 0) {
   bl += h; double u = bl / blDur;
   Lid = u < .3 ? u / .3 : u < .6 ? 1 : Math.Max(0, 1 - (u - .6) / .4);
   if (u >= 1) {
    bl = -1; Lid = 0;
    if (!twice && r.NextDouble() < .1) { twice = true; nextBlink = .12; }
    else { twice = false; nextBlink = LogN(Math.Max(1.5, 5.0 - 2.2 * a), .55, .8, 16); }
   }
  }
  // núcleo: vai na frente (olhar e intenção) e fica para trás quando o corpo acelera
  double ax = (BodyVx - lvx) / h, ay = (BodyVy - lvy) / h; lvx = BodyVx; lvy = BodyVy;
  if (Still) { CoreX = 0; CoreY = 0; Lean = 0; return; }
  double gx = 1.15 * GazeX + 1.6 * Dir, gy = .8 * GazeY + .5 * (Breath - .4) - 1.0 * (a - .35) + 1.6 * (1 - Energy);
  const double w = 13, z = .62;
  cvx += h * (w * w * (gx - CoreX) - 2 * z * w * cvx) - Math.Max(-400, Math.Min(400, ax)) * h * .02;
  cvy += h * (w * w * (gy - CoreY) - 2 * z * w * cvy) - Math.Max(-400, Math.Min(400, ay)) * h * .02;
  CoreX += h * cvx; CoreY += h * cvy;
  double m = Math.Sqrt(CoreX * CoreX + CoreY * CoreY * 1.6);
  if (m > 4) { CoreX *= 4 / m; CoreY *= 4 / m; cvx *= .5; cvy *= .5; }
  Lean = .028 * CoreX;
 }

 // Só muda de pixel com folga, para não tremer entre dois.
 static int Settle(double value, int shown) { return Math.Abs(value-shown)>.65 ? (int)Math.Round(value) : shown; }

 // Velocidade do corpo. O chapéu recebe o contrário de cada arranque ou parada.
 public void Move(double x, double height, double dt, string state, bool reduced) {
  Asleep = state == "sleep"; Still = reduced;
  hatHeld = state == "wall" || state == "peel" || state == "ceil" || state == "blend";
  double oldX = BodyVx, oldY = BodyVy;
  if (placed && dt > .001 && dt < .25) {
   BodyVx = (x - px) / dt / 10; BodyVy = (ph - height) / dt / 10;
   hatVx -= 1.3*Math.Max(-60,Math.Min(60,BodyVx-oldX)); hatVy -= 1.8*Math.Max(-60,Math.Min(60,BodyVy-oldY));
  } else { BodyVx = 0; BodyVy = 0; }
  px = x; ph = height; placed = true;
 }

 // Uma chamada por quadro: avança o relógio e escreve no corpo. O olhar só é assumido nos estados em repouso.
 public void Run(Blob b, string state, double x, double height, double eyeDx, double eyeDy, int dir, bool reduced) {
  double now = clock.Elapsed.TotalSeconds, dt = now - last; last = now;
  Move(x, height, dt, state, reduced);
  Dir = state == "gallop" || state == "flutter" || state == "hop" ? dir : 0;
  bool gaze = state == "idle" || state == "wave" || state == "pet";
  if (gaze && (eyeDx != 0 || eyeDy != 0)) { AimX = eyeDx; AimY = eyeDy; }
  else if (gaze || Asleep) AimX = double.NaN;
  else { AimX = eyeDx; AimY = eyeDy; }          // o núcleo continua olhando para onde os olhos vão
  if (PointStrength>0 && !Still && !Asleep) { AimX=PointX*2.2; AimY=PointY*1.3; }
  Advance(dt);
  if (gaze) { b.eyeDx = GazeX; b.eyeDy = GazeY; }
  if (b.eye == 0 && b.lid == 0) b.lid = Lid > .7 ? 2 : Lid > .25 ? 1 : 0;
  Show(b);
  if(Approach!=null) {
   b.eye=3; b.mouth=10; b.brow=-1; b.lid=0;
   b.eyeDx=Approach=="left" ? -2 : Approach=="right" ? 2 : 0;
   b.eyeDy=Approach=="ceil" ? -1.3 : Approach=="floor" ? 1.3 : 0;
   b.faceLagX=0; b.faceLagY=0;
   b.Expression=false;
   return;
  }
  b.Expression = !Still && !Asleep && !b.impactBare && (state=="idle" || state=="look" || state=="wave" ||
      state=="stretch" || state=="pet" || state=="dance" || state=="kiss" || state=="excited" || state=="giggle");
  b.Hesitation = 0;
  if (b.Expression) {
   double face = b.mouth==3 || b.mouth==4 || b.mouth==8 ? .35 : b.mouth==7 ? -.3 : 0;
   b.Open = Math.Max(.2,Math.Min(1,Openness+(b.eye==1 ? -.2 : b.eye==3 ? .25 : 0)));
   b.Curve = Math.Max(-1,Math.Min(1,Curve+face));
   b.lean += Tilt; b.Glow = Glow;
   if (Thinking) {
    b.Open=Math.Min(1,b.Open+.12*Orbit);
    b.Glow+=.2*Orbit;
   } else if (Reply>0) {
    double pulse=Math.Sin(Math.PI*Reply);
    b.Curve=Math.Min(1,b.Curve+.28*pulse);
    b.Glow+=.15*pulse;
   }
   if (Hesitating) {
     b.Hesitation = Math.Sin(Math.PI*Math.Max(0,Math.Min(1,HesitationPhase)));
     b.mouth = 0;
   }
   if (PointStrength>0) {
     b.eyeDx=2.2*PointX*PointStrength; b.eyeDy=1.2*PointY*PointStrength;
     double angle=Math.Atan2(-PointY,Math.Abs(PointX));
     if (PointX>=0) { b.armR=PointStrength; b.armRA=angle; }
     else { b.armL=PointStrength; b.armLA=angle; }
   }
  }
 }

 // Luz, respiração e clima. Quantizados para o desenho só mudar quando dá para ver.
 public void Show(Blob b) {
  b.breath = Math.Round(Breath * (Still ? .25 : 1) * 2) / 2;
  b.beat = Still || Beat < .6 ? 0 : 1;
  b.coreX = Math.Round(CoreX); b.coreY = Math.Round(CoreY);
  b.coreR = (2.0 + .5 * Energy) * (Asleep ? .86 : 1) * (Fuel < .25 ? .6 : 1);   // pouca energia: núcleo quase some
  if (Orbit>0 && !Still && !Asleep) {
   b.coreX=Math.Round(CoreX+(2.5*Math.Cos(phase)-CoreX)*Orbit);
   b.coreY=Math.Round(CoreY+(1.8*Math.Sin(phase)-CoreY)*Orbit);
  }
  b.think = Still || Asleep ? 0 : Math.Round(Orbit*(.8+.2*Math.Sin(phase*.9))*8)/8;
  b.dreamStretch = b.dreamGlow = 0; b.dreamTint = 0;
  double[] frame = Dream;
  if (Asleep && !Still && frame != null) {
   b.coreX = Math.Round(3*frame[0]); b.coreY = Math.Round(2*frame[1]);
   b.dreamGlow = Math.Min(1, Math.Max(0,frame[2])*3);
   b.coreR += 1.5*b.dreamGlow;
   bool imagined = frame.Length > 3 && frame[3] > 0;
   b.dreamTint = imagined ? 0xC993FF : (frame[1] < 0 ? 0x7EE5FF : 0xFFCA80);
   if (imagined) b.dreamStretch = .28 + .16*Math.Sin(clock.Elapsed.TotalSeconds*4);
  }
  b.pulse = Still || Asleep || Reply<=0 ? 0 : Math.Round(Math.Sin(Math.PI*Reply)*8)/8;
  b.wave = b.pulse>0 ? 1-Reply : 0;
  hatPx = Settle(hatX,hatPx); hatPy = Settle(hatY,hatPy);
  b.hatX = hatPx; b.hatY = hatPy;
  b.night = Night; b.dusk = Dusk; b.heat = Math.Round(Heat * 8) / 8;
 }
}
