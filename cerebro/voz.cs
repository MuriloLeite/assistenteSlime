using System;
using System.Speech.Recognition;
using System.Windows;
using System.Windows.Input;
using System.Windows.Controls;
using System.Windows.Threading;
using System.Diagnostics;

public interface ISlimeSpeech : IDisposable {
  bool Complete { get; }
  string Text { get; }
  void Start();
  void Release();
}

public sealed class SlimeVoskSpeech : ISlimeSpeech {
  readonly Process process;
  volatile bool ready, complete;
  string result="";
  public bool Ready { get { return ready; } }
  public bool Complete { get { return complete; } }
  public string Text { get { return result; } }
  public SlimeVoskSpeech(string python,string script) {
    var info=new ProcessStartInfo(python,"-B \""+script+"\"") {
      UseShellExecute=false,CreateNoWindow=true,RedirectStandardInput=true,RedirectStandardOutput=true,
      StandardOutputEncoding=System.Text.Encoding.UTF8
    };
    info.EnvironmentVariables["PYTHONUTF8"]="1";
    process=Process.Start(info);
    process.OutputDataReceived+=delegate(object sender,DataReceivedEventArgs e) {
      if (!ready) { ready=e.Data=="pronto"; return; }
      result=e.Data??"";
      complete=true;
    };
    process.BeginOutputReadLine();
  }
  public void Start() {
    if (!ready || process.HasExited) throw new InvalidOperationException();
    complete=false;
    process.StandardInput.WriteLine("ouvir");
  }
  public void Release() { process.StandardInput.WriteLine("soltar"); }
  public void Dispose() {
    try { if (!process.HasExited) process.Kill(); }
    finally { process.Dispose(); }
  }
}

public sealed class SlimeLocalSpeech : ISlimeSpeech {
  readonly SpeechRecognitionEngine engine;
  volatile bool complete=true;
  string result="";
  public bool Complete { get { return complete; } }
  public string Text { get { return result; } }
  public SlimeLocalSpeech(RecognizerInfo language) {
    engine=new SpeechRecognitionEngine(language);
    engine.LoadGrammar(new DictationGrammar());
    engine.RecognizeCompleted+=Finished;
  }
  void Finished(object sender,RecognizeCompletedEventArgs args) {
    if (args.Error==null && !args.Cancelled && args.Result!=null) result=args.Result.Text;
    complete=true;
  }
  public void Start() {
    engine.SetInputToDefaultAudioDevice();
    complete=false;
    engine.RecognizeAsync(RecognizeMode.Single);
  }
  public void Release() { if (!complete) engine.RecognizeAsyncStop(); }
  public void Dispose() {
    try { if (!complete) engine.RecognizeAsyncCancel(); }
    finally { engine.Dispose(); }
  }
}

public sealed class SlimeVoiceWindow : Window {
  static readonly string[] phrases={
    "bom dia slime","abra a agenda","mostre minhas notas","quero um café","vamos estudar",
    "que horas são","preciso de água","hoje está frio","lembre de descansar","quero uma pausa",
    "vou almoçar agora","como você está","vamos jogar estrelas","qual é meu nível","abra o refúgio",
    "quero mudar de roupa","conte uma piada","hoje estou feliz","vamos dormir cedo","até amanhã slime"
  };
  readonly SlimeVoiceScore score=new SlimeVoiceScore();
  readonly TextBlock label=new TextBlock { FontSize=17,TextWrapping=TextWrapping.Wrap,Margin=new Thickness(18) };
  readonly DispatcherTimer timer=new DispatcherTimer { Interval=TimeSpan.FromMilliseconds(40) };
  readonly Stopwatch clock=new Stopwatch();
  readonly RecognizerInfo language;
  readonly bool test;
  ISlimeSpeech speech;
  readonly SlimeVoskSpeech vosk;
  public bool Approved { get { return score.Approved; } }
  public string Command { get; private set; }
  public SlimeVoiceWindow(RecognizerInfo language,bool test,string python,string script) {
    this.language=language;
    this.test=test;
    Title="Voz local";
    Width=440; Height=200; Topmost=true;
    WindowStartupLocation=WindowStartupLocation.CenterScreen;
    Content=label;
    if (language==null) vosk=new SlimeVoskSpeech(python,script);
    Prompt();
    PreviewKeyDown+=Press;
    PreviewKeyUp+=Release;
    timer.Tick+=Finish;
    Deactivated+=delegate { if (speech!=null) { Stop(); Prompt(); } };
    Closed+=delegate { Stop(); if (vosk!=null) vosk.Dispose(); };
  }
  void Prompt() {
    label.Text="Segure Espaço para falar. Solte ao terminar.\n\n"+
      (test ? String.Format("{0}/20   {1}",score.Count+1,phrases[score.Count]) : "Diga um comando.");
  }
  void Press(object sender,KeyEventArgs e) {
    if (e.Key==Key.Escape) { Close(); return; }
    if (e.Key!=Key.Space || e.IsRepeat || speech!=null) return;
    if (vosk!=null && !vosk.Ready) { label.Text="Carregando voz local. Pressione Espaço novamente."; return; }
    e.Handled=true;
    label.Text="● Ouvindo…\n"+(test?phrases[score.Count]:"");
    try {
      speech=vosk!=null ? (ISlimeSpeech)vosk : new SlimeLocalSpeech(language);
      speech.Start();
    } catch {
      Stop();
      label.Text="Falha ao iniciar a voz local. Pressione Esc para sair.";
    }
  }
  void Release(object sender,KeyEventArgs e) {
    if (e.Key!=Key.Space || speech==null || timer.IsEnabled) return;
    clock.Restart();
    label.Text="Processando…";
    try { speech.Release(); timer.Start(); }
    catch { Stop(); Prompt(); }
  }
  void Stop() {
    timer.Stop();
    if (speech!=null) {
      try {
        if (speech!=vosk) speech.Dispose();
        else if (!speech.Complete) speech.Release();
      }
      finally { speech=null; }
    }
  }
  void Finish(object sender,EventArgs e) {
    double seconds=clock.Elapsed.TotalSeconds;
    if (!speech.Complete && seconds<=3) return;
    string text=seconds<=3?speech.Text:"";
    Stop();
    if (!test) { Command=text; Close(); return; }
    score.Record(phrases[score.Count],text,seconds);
    if (score.Count<20) { Prompt(); return; }
    MessageBox.Show(this,String.Format("{0:P1} de acerto • {1:F2} s no pior caso\n{2}",
      1.0-score.Errors/(double)score.Words,score.Slowest,Approved?"Voz liberada nesta sessão.":"Repita com voz teste."),"Voz local");
    Close();
  }
}
