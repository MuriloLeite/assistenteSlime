using System;
using System.IO;
using System.Text;
using System.Security;
using System.Security.Cryptography;
using System.Runtime.InteropServices;
using System.Threading.Tasks;
using System.Diagnostics;
using System.Collections.Generic;
using System.Text.RegularExpressions;
using System.Globalization;

// Formato 1: cabeçalho, sal, IV, conteúdo AES-CBC e HMAC do arquivo inteiro antes do MAC.
public static class SlimeSoul {
  static readonly byte[] Header=Encoding.ASCII.GetBytes("SLIMEALMA1");
  static readonly string[] Files={"estado.txt","lembretes.txt","notas.txt","vida.txt","diario.txt"};
  static readonly string[] Data={"vida.db","momentos","redes","copias","desfazer","o-que-saiu.txt"};
  static readonly string[] Networks={"atual.bin","filho.bin","placar.txt","revisao.txt","noite.txt"};
  static readonly UTF8Encoding Utf8=new UTF8Encoding(false,true);
  const int Limit=256*1024*1024;
  const string Journal=".alma-troca";
  static string DataRoot(string root) { return Path.Combine(root,"cerebro","dados"); }
  static string Temporary(string root) { return Path.Combine(root,".alma-"+Guid.NewGuid().ToString("N")); }
  static bool Exists(string path) { return File.Exists(path) || Directory.Exists(path); }
  static void Move(string path,string destination) {
    Directory.CreateDirectory(Path.GetDirectoryName(destination));
    if (Directory.Exists(path)) Directory.Move(path,destination);
    else File.Move(path,destination);
  }
  static void DeleteFolder(string folder) {
    if (Directory.Exists(folder)) Directory.Delete(folder,true);
  }
  static bool Allowed(string name) {
    if (Array.IndexOf(Files,name)>=0 || name=="cerebro/dados/vida.db") return true;
    if (Regex.IsMatch(name,@"^cerebro/dados/momentos/\d{4}-\d{2}-\d{2}\.(bin|dec|sum)\z")) return true;
    if (!name.StartsWith("cerebro/dados/redes/",StringComparison.Ordinal)) return false;
    string file=name.Substring("cerebro/dados/redes/".Length);
    return Array.IndexOf(Networks,file)>=0 || Regex.IsMatch(file,@"^anterior-\d{19}\.bin\z");
  }
  static byte[] ReadExact(BinaryReader reader,int size) {
    if (size<0 || size>Limit) throw new InvalidDataException();
    byte[] data=reader.ReadBytes(size);
    if (data.Length!=size) throw new EndOfStreamException();
    return data;
  }
  static void Database(string root,string python,string action,string file) {
    var helper=Path.Combine(root,"cerebro","alma.py");
    string args="-B \""+helper+"\" "+action+" ";
    if (action=="copiar") args+="\""+Path.Combine(DataRoot(root),"vida.db")+"\" ";
    args+="\""+file+"\"";
    using (var p=Process.Start(new ProcessStartInfo(python,args) {UseShellExecute=false,CreateNoWindow=true})) {
      if (!p.WaitForExit(60000)) { p.Kill(); throw new IOException("Tempo excedido no banco."); }
      if (p.ExitCode!=0) throw new InvalidDataException("Banco inválido ou inacessível.");
    }
  }
  static void CheckData(string name,byte[] bytes) {
    if (name=="vida.txt" && SlimeMind.Parse(Utf8.GetString(bytes).TrimStart('\uFEFF'))==null)
      throw new InvalidDataException("Vida inválida.");
    if (name=="estado.txt" && !Regex.IsMatch(Utf8.GetString(bytes).TrimStart('\uFEFF'),@"^version=1\r?\n"))
      throw new InvalidDataException("Estado incompatível.");
    if (name.EndsWith(".bin",StringComparison.Ordinal) && name.Contains("/redes/") && !name.EndsWith("filho.bin"))
      SlimeNet.Parse(bytes);
    if (name.EndsWith("/filho.bin",StringComparison.Ordinal)) {
      SlimeLineage.ValidateArchive(bytes);
    }
    if (name.Contains("/momentos/") && name.EndsWith(".dec",StringComparison.Ordinal)) {
      if (bytes.Length%SlimeMoments.DecisionSize!=0) throw new InvalidDataException("Decisão cortada.");
      for (int i=0;i<bytes.Length;i+=SlimeMoments.DecisionSize)
        if (bytes[i]!=1) throw new InvalidDataException("Versão de decisão inválida.");
    }
    if (name.Contains("/momentos/") && name.EndsWith(".bin",StringComparison.Ordinal)) {
      if (bytes.Length%64!=0) throw new InvalidDataException("Momento cortado.");
      DateTime day=DateTime.ParseExact(Path.GetFileNameWithoutExtension(name),"yyyy-MM-dd",CultureInfo.InvariantCulture);
      for (int i=0;i<bytes.Length;i+=64) {
        if (bytes[i+8]!=1 || bytes[i+11]>=12 || new DateTime(BitConverter.ToInt64(bytes,i)).Date!=day)
          throw new InvalidDataException("Momento inválido.");
      }
    }
    if (name.EndsWith("/revisao.txt") && SlimeReview.Parse(Utf8.GetString(bytes).TrimStart('\uFEFF'))==null)
      throw new InvalidDataException("Revisão inválida.");
    if (name.EndsWith("/placar.txt")) {
      string[] parts=Utf8.GetString(bytes).TrimStart('\uFEFF').Split(new[]{'\n'},2);
      if (parts.Length!=2 || SlimeGate.Parse(parts[1])==null) throw new InvalidDataException("Placar inválido.");
    }
    if (name.EndsWith(".txt")) Utf8.GetString(bytes);
  }

  static byte[] FileData(string path) {
    long length=new FileInfo(path).Length;
    if (length>Limit) throw new InvalidDataException("Arquivo muito grande.");
    using (var stream=new FileStream(path,FileMode.Open,FileAccess.Read,FileShare.ReadWrite))
    using (var reader=new BinaryReader(stream)) return ReadExact(reader,(int)length);
  }

  static byte[] Pack(string root,string python) {
    var names=new List<string>(Files);
    foreach (string dir in new[]{"momentos","redes"}) {
      string path=Path.Combine(DataRoot(root),dir);
      if (!Directory.Exists(path)) continue;
      foreach (string item in Directory.GetFiles(path)) {
        string name="cerebro/dados/"+dir+"/"+Path.GetFileName(item);
        if (Allowed(name)) names.Add(name);
      }
    }
    string db=Path.Combine(DataRoot(root),"vida.db");
    string snapshot=Temporary(root);
    try {
      if (File.Exists(db)) {
        Database(root,python,"copiar",snapshot);
        names.Add("cerebro/dados/vida.db");
      }
      using (var stream=new MemoryStream())
      using (var writer=new BinaryWriter(stream,Utf8)) {
        foreach (string name in names) {
          string path=name=="cerebro/dados/vida.db" ? snapshot : Path.Combine(root,name);
          if (!File.Exists(path)) continue;
          var data=FileData(path);
          if (name=="estado.txt") {
            string text=Utf8.GetString(data).TrimStart('\uFEFF');
            text=Regex.Replace(text,@"(?m)^(internet|claude|contrato|observeWindow|observeTyping|observeCopy|observeDownloads|lerTela)=.*$","$1=0");
            text=Regex.Replace(text,@"(?m)^privacidade=.*$","privacidade=fechado");
            data=Utf8.GetBytes(text);
          }
          CheckData(name,data);
          if (stream.Length+data.Length+256>Limit) throw new InvalidDataException("Alma muito grande.");
          writer.Write(name); writer.Write(data.Length); writer.Write(data);
        }
        writer.Write("");
        return stream.ToArray();
      }
    } finally { File.Delete(snapshot); }
  }

  static void Unpack(string root,string python,byte[] contents,string stage) {
    var names=new HashSet<string>(StringComparer.Ordinal);
    using (var reader=new BinaryReader(new MemoryStream(contents,false),Utf8)) {
      while (true) {
        string name=reader.ReadString();
        if (name=="") break;
        if (!Allowed(name) || !names.Add(name)) throw new InvalidDataException("Entrada inválida.");
        byte[] bytes=ReadExact(reader,reader.ReadInt32());
        CheckData(name,bytes);
        string path=Path.Combine(stage,name);
        Directory.CreateDirectory(Path.GetDirectoryName(path));
        File.WriteAllBytes(path,bytes);
        if (name=="cerebro/dados/vida.db") Database(root,python,"validar",path);
      }
      if (reader.BaseStream.Position!=reader.BaseStream.Length || !names.Contains("estado.txt") || !names.Contains("vida.txt"))
        throw new InvalidDataException("Alma incompleta.");
      foreach (string name in names) if (name.EndsWith(".sum",StringComparison.Ordinal)) {
        string source=Path.ChangeExtension(Path.Combine(stage,name),".bin");
        if (!File.Exists(source) || SlimeMoments.CheckedSummary(source,SlimeMoments.Read(source))=="")
          throw new InvalidDataException("Resumo sem momentos correspondentes.");
      }
    }
  }

  static byte[] Derive(SecureString password,byte[] salt) {
    if (password.Length==0) throw new ArgumentException("Informe uma senha.");
    IntPtr ptr=Marshal.SecureStringToGlobalAllocUnicode(password);
    byte[] raw=new byte[password.Length*2];
    try {
      Marshal.Copy(ptr,raw,0,raw.Length);
      using (var kdf=new Rfc2898DeriveBytes(raw,salt,600000,HashAlgorithmName.SHA256))
        return kdf.GetBytes(64);
    } finally {
      Array.Clear(raw,0,raw.Length);
      Marshal.ZeroFreeGlobalAllocUnicode(ptr);
    }
  }

  static byte[] Slice(byte[] bytes,int offset,int count) {
    var part=new byte[count]; Array.Copy(bytes,offset,part,0,count); return part;
  }

  static byte[] Crypt(byte[] input,byte[] keys,byte[] iv,bool encrypt) {
    using (var aes=Aes.Create()) {
      aes.KeySize=256; aes.Mode=CipherMode.CBC; aes.Padding=PaddingMode.PKCS7;
      aes.Key=Slice(keys,0,32); aes.IV=iv;
      using (var crypt=encrypt ? aes.CreateEncryptor() : aes.CreateDecryptor())
        return crypt.TransformFinalBlock(input,0,input.Length);
    }
  }

  public static void Export(string root,string destination,string python,SecureString password) {
    string temporary=destination+"."+Guid.NewGuid().ToString("N")+".tmp";
    byte[] keys=null, contents=null;
    try {
      var salt=new byte[32]; var iv=new byte[16];
      using (var random=RandomNumberGenerator.Create()) { random.GetBytes(salt); random.GetBytes(iv); }
      keys=Derive(password,salt);
      contents=Pack(root,python);
      var ciphertext=Crypt(contents,keys,iv,true);
      using (var file=new FileStream(temporary,FileMode.CreateNew,FileAccess.ReadWrite,FileShare.None))
      using (var mac=new HMACSHA256(Slice(keys,32,32))) {
        file.Write(Header,0,Header.Length); file.Write(salt,0,salt.Length); file.Write(iv,0,iv.Length);
        file.Write(ciphertext,0,ciphertext.Length);
        file.Position=0;
        var tag=mac.ComputeHash(file);
        file.Write(tag,0,tag.Length);
        file.Flush(true);
      }
      if (File.Exists(destination)) File.Replace(temporary,destination,null);
      else File.Move(temporary,destination);
    } finally {
      if (keys!=null) Array.Clear(keys,0,keys.Length);
      if (contents!=null) Array.Clear(contents,0,contents.Length);
      File.Delete(temporary);
    }
  }

  public static string Prepare(string root,string archive,string python,SecureString password) {
    byte[] data=FileData(archive);
    int offset=Header.Length+48;
    if (data.Length<offset+48 || (data.Length-offset-32)%16!=0)
      throw new InvalidDataException("Arquivo cortado ou inválido.");
    for (int i=0;i<Header.Length;i++)
      if (data[i]!=Header[i]) throw new InvalidDataException("Formato ou versão incompatível.");
    byte[] keys=Derive(password,Slice(data,Header.Length,32)), contents=null;
    string stage=Temporary(root);
    try {
      using (var mac=new HMACSHA256(Slice(keys,32,32))) {
        byte[] tag=mac.ComputeHash(data,0,data.Length-32);
        int difference=0;
        for (int i=0;i<tag.Length;i++) difference|=tag[i]^data[data.Length-32+i];
        if (difference!=0) throw new InvalidDataException("Senha incorreta ou arquivo alterado.");
      }
      contents=Crypt(Slice(data,offset,data.Length-offset-32),keys,Slice(data,Header.Length+32,16),false);
      Directory.CreateDirectory(stage);
      Unpack(root,python,contents,stage);
      return stage;
    } catch { DeleteFolder(stage); throw; }
    finally {
      Array.Clear(keys,0,keys.Length);
      if (contents!=null) Array.Clear(contents,0,contents.Length);
    }
  }

  static IEnumerable<string> Targets() {
    foreach (string name in Files) yield return name;
    foreach (string name in Data) yield return "cerebro/dados/"+name;
  }
  static string CheckedFolder(string root,string name) {
    if (!Regex.IsMatch(name,@"^\.alma-[a-f0-9]{32}\z")) throw new InvalidDataException("Pasta de recuperação inválida.");
    return Path.Combine(root,name);
  }
  public static void Recover(string root) {
    string marker=Path.Combine(root,Journal);
    if (!File.Exists(marker)) return;
    string[] lines=File.ReadAllLines(marker);
    if (lines.Length!=2) throw new InvalidDataException("Recuperação incompleta.");
    string stage=CheckedFolder(root,lines[0]), backup=CheckedFolder(root,lines[1]);
    if (!Directory.Exists(backup) || !Directory.Exists(stage)) throw new InvalidDataException("Recuperação indisponível.");
    foreach (string name in Targets()) {
      string source=Path.Combine(root,name), old=Path.Combine(backup,name), next=Path.Combine(stage,name);
      if (Exists(source) && !Exists(next) && (Exists(old) || File.Exists(Path.Combine(backup,"ausente-"+name.Replace('/','_')))))
        Move(source,next);
      if (Exists(old) && !Exists(source)) Move(old,source);
    }
    File.Delete(marker);
    DeleteFolder(stage);
    DeleteFolder(backup);
  }
  public static string Apply(string root,string stage,Action afterBackup) {
    if (CheckedFolder(root,Path.GetFileName(stage))!=stage) throw new InvalidDataException("Pasta inválida.");
    string backup=Temporary(root), marker=Path.Combine(root,Journal);
    Directory.CreateDirectory(backup);
    try {
      foreach (string name in Targets()) {
        if (!Exists(Path.Combine(root,name))) File.WriteAllBytes(Path.Combine(backup,"ausente-"+name.Replace('/','_')),new byte[0]);
      }
      using (var stream=new FileStream(marker,FileMode.CreateNew,FileAccess.Write,FileShare.None))
      using (var writer=new StreamWriter(stream,Utf8)) {
        writer.WriteLine(Path.GetFileName(stage)); writer.WriteLine(Path.GetFileName(backup));
        writer.Flush(); stream.Flush(true);
      }
      foreach (string name in Targets()) {
        string source=Path.Combine(root,name);
        if (Exists(source)) Move(source,Path.Combine(backup,name));
      }
      if (afterBackup!=null) afterBackup();
      foreach (string name in Targets()) {
        string next=Path.Combine(stage,name);
        if (Exists(next)) Move(next,Path.Combine(root,name));
      }
      File.Delete(marker);
    } catch {
      if (File.Exists(marker)) Recover(root);
      else DeleteFolder(backup);
      throw;
    }
    DeleteFolder(stage);
    return backup;
  }

  public static Task<string> Begin(string root,string file,string python,SecureString password,bool importing) {
    return Task.Factory.StartNew(() => {
      using (password) {
        if (importing) return Prepare(root,file,python,password);
        Export(root,file,python,password);
        return file;
      }
    },System.Threading.CancellationToken.None,TaskCreationOptions.None,TaskScheduler.Default);
  }
  public static void Discard(string root,string stage) {
    if (CheckedFolder(root,Path.GetFileName(stage))==stage) DeleteFolder(stage);
  }
}
