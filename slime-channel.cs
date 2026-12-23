// Canal com o cérebro: dois pipes locais de mão única, só para o usuário atual. Nada aqui bloqueia quem desenha.
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Pipes;
using System.Security.AccessControl;
using System.Security.Principal;
using System.Text;
using System.Threading;

public sealed class SlimeChannel : IDisposable {
  const int LIMIT = 65536, MAX = 200;
  readonly NamedPipeServerStream output, input;
  readonly LinkedList<string> queue = new LinkedList<string>();
  readonly Queue<string> received = new Queue<string>();
  readonly ManualResetEvent stop = new ManualResetEvent(false);
  readonly AutoResetEvent pending = new AutoResetEvent(false);
  volatile bool hasOut, hasIn, dead;

  public bool Alive { get { return !dead; } }
  public bool Connected { get { return hasOut && hasIn; } }

  public SlimeChannel(string name) {
    output = Make(name + "-sentidos", PipeDirection.Out);
    input = Make(name + "-intencoes", PipeDirection.In);
    Run(Writer); Run(Reader);
  }
  static NamedPipeServerStream Make(string name, PipeDirection direction) {
    PipeSecurity mine = new PipeSecurity();
    mine.AddAccessRule(new PipeAccessRule(WindowsIdentity.GetCurrent().User, PipeAccessRights.FullControl, AccessControlType.Allow));
    return new NamedPipeServerStream(name, direction, 1, PipeTransmissionMode.Byte, PipeOptions.Asynchronous, LIMIT, LIMIT, mine);
  }
  static void Run(ThreadStart work) { Thread t = new Thread(work); t.IsBackground = true; t.Start(); }

  bool Wait(NamedPipeServerStream pipe) {
    IAsyncResult a = pipe.BeginWaitForConnection(null, null);
    if (WaitHandle.WaitAny(new WaitHandle[] { a.AsyncWaitHandle, stop }) != 0) return false;
    pipe.EndWaitForConnection(a);
    return true;
  }

  public bool Send(string json) {
    if (dead) return false;
    lock (queue) {
      if (queue.Count >= MAX) {   // cheia: sai a mais antiga que não seja pedido ou resposta seus
        LinkedListNode<string> n = queue.First;
        while (n != null && (n.Value.Contains("\"tipo\":\"fala\"") || n.Value.Contains("\"tipo\":\"resposta\""))) n = n.Next;
        queue.Remove(n ?? queue.First);
      }
      queue.AddLast(json);
    }
    pending.Set();
    return true;
  }
  public bool TryRead(out string json) {
    lock (received) { json = received.Count > 0 ? received.Dequeue() : null; }
    return json != null;
  }

  void Writer() {
    try {
      if (!Wait(output)) return;
      hasOut = true; pending.Set();
      WaitHandle[] events = { pending, stop };
      while (WaitHandle.WaitAny(events) == 0) {
        while (true) {
          string line;
          lock (queue) { if (queue.Count == 0) break; line = queue.First.Value; queue.RemoveFirst(); }
          byte[] data = Encoding.UTF8.GetBytes(line + "\n");
          output.Write(data, 0, data.Length);
        }
      }
    } catch (Exception) { dead = true; }   // o outro lado sumiu ou o canal foi fechado
  }

  void Reader() {
    try {
      if (!Wait(input)) return;
      hasIn = true;
      byte[] buffer = new byte[4096];
      MemoryStream line = new MemoryStream();
      bool skip = false;
      int count;
      while ((count = input.Read(buffer, 0, buffer.Length)) > 0) {
        for (int i = 0; i < count; i++) {
          if (buffer[i] != '\n') {
            if (skip) continue;
            line.WriteByte(buffer[i]);
            if (line.Length > LIMIT) { skip = true; line.SetLength(0); }
            continue;
          }
          if (!skip && line.Length > 0) {
            string text = Encoding.UTF8.GetString(line.ToArray());
            lock (received) { if (received.Count < MAX) received.Enqueue(text); }
          }
          skip = false; line.SetLength(0);
        }
      }
      dead = true;
    } catch (Exception) { dead = true; }
  }

  public void Dispose() {
    dead = true; stop.Set();
    output.Dispose(); input.Dispose();
  }
}
