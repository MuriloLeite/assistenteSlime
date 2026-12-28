using System;
using System.IO;
using System.Security.Cryptography;

// GRU de uma camada. A memória pertence à instância e acompanha o arquivo salvo.
public sealed partial class SlimeNet {
  public const int Inputs = 48, Units = 64, Outputs = 39;
  public const int Disturb = 24, Next = 25, Leave = 37, Return = 38;
  private const int Row = Inputs + Units + 1;
  private const int Gate = Units * Row;
  private const int Head = Units + 1;
  private const int Magic = 0x54454E53; // SNET
  private const int Version = 1;
  private readonly double[] weights = new double[3 * Gate + Outputs * Head];
  private readonly double[] memory = new double[Units];
  private readonly Frame step = new Frame();
  private sealed class Frame {
    internal readonly double[] Input = new double[Inputs], Previous = new double[Units];
    internal readonly double[] Update = new double[Units], Reset = new double[Units];
    internal readonly double[] ResetMemory = new double[Units], Candidate = new double[Units];
    internal readonly double[] Hidden = new double[Units], Output = new double[Outputs];
  }
  public int ParameterCount { get { return weights.Length; } }
  public SlimeNet Fork(int seed) {
    var child = new SlimeNet();
    double mean = 0, variance = 0;
    foreach (double weight in weights) mean += weight;
    mean /= weights.Length;
    foreach (double weight in weights) variance += (weight-mean)*(weight-mean);
    double sigma = .02*Math.Sqrt(variance/weights.Length);
    var rng = new Random(seed);
    for (int i = 0; i < weights.Length; i++) {
      double noise = Math.Sqrt(-2*Math.Log(1-rng.NextDouble()))*Math.Cos(2*Math.PI*rng.NextDouble());
      child.weights[i] = weights[i]+sigma*noise;
    }
    return child;
  }
  public void ClearMovement(int slot) {
    if (slot < 12 || slot >= Disturb) throw new ArgumentOutOfRangeException("slot");
    Array.Clear(weights,3*Gate+slot*Head,Head);
    step.Output[slot] = 0;
  }

  private SlimeNet() {}

  public SlimeNet(int seed) {
    var random = new Random(seed);
    Initialize(random, 0, 3 * Units, Row, Units);
    Initialize(random, 3 * Gate, Outputs, Head, Outputs);
  }

  private void Initialize(Random random, int offset, int rows, int width, int fanOut) {
    double scale = Math.Sqrt(6.0 / (width - 1 + fanOut));
    for (int i = 0; i < rows; i++) {
      for (int j = 0; j < width - 1; j++)
        weights[offset + i * width + j] = (random.NextDouble() * 2.0 - 1.0) * scale;
    }
  }

  public void Reset() {
    Array.Clear(memory, 0, Units);
  }

  private static double Sigmoid(double value) {
    return 1.0 / (1.0 + Math.Exp(-value));
  }

  private double Affine(int offset, double[] input, double[] recurrent) {
    double sum = weights[offset + Row - 1];
    for (int i = 0; i < Inputs; i++) sum += weights[offset + i] * input[i];
    for (int i = 0; i < Units; i++) sum += weights[offset + Inputs + i] * recurrent[i];
    return sum;
  }

  // Atos 0–23, risco de incomodar, 12 probabilidades de situação, saída e retorno.
  public double[] Step(double[] state) {
    Forward(state, step);
    return (double[])step.Output.Clone();
  }

  private void Forward(double[] state, Frame frame) {
    if (state == null || state.Length != Inputs) throw new ArgumentException("Esperados 48 valores.", "state");
    double[] input = frame.Input;
    Array.Copy(memory, frame.Previous, Units);
    for (int i = 0; i < Inputs; i++)
      input[i] = double.IsNaN(state[i]) ? 0.0 : Math.Max(-1.0, Math.Min(1.0, state[i]));

    for (int i = 0; i < Units; i++) {
      frame.Update[i] = Sigmoid(Affine(i * Row, input, memory));
      frame.Reset[i] = Sigmoid(Affine(Gate + i * Row, input, memory));
      frame.ResetMemory[i] = memory[i] * frame.Reset[i];
    }
    for (int i = 0; i < Units; i++) {
      frame.Candidate[i] = Math.Tanh(Affine(2 * Gate + i * Row, input, frame.ResetMemory));
      memory[i] = frame.Update[i] * memory[i] + (1.0 - frame.Update[i]) * frame.Candidate[i];
      frame.Hidden[i] = memory[i];
    }

    double[] result = frame.Output;
    for (int i = 0; i < Outputs; i++) {
      int offset = 3 * Gate + i * Head;
      double sum = weights[offset + Units];
      for (int j = 0; j < Units; j++) sum += weights[offset + j] * memory[j];
      result[i] = sum;
    }
    result[Disturb] = Sigmoid(result[Disturb]);
    result[Leave] = Sigmoid(result[Leave]);
    result[Return] = Sigmoid(result[Return]);
    double maximum = result[Next];
    for (int i = Next + 1; i < Leave; i++) maximum = Math.Max(maximum, result[i]);
    double total = 0.0;
    for (int i = Next; i < Leave; i++) {
      result[i] = Math.Exp(result[i] - maximum);
      total += result[i];
    }
    for (int i = Next; i < Leave; i++) result[i] /= total;
  }

  private const int Payload = 8 + (3 * Gate + Outputs * Head + Units) * sizeof(double);
  private const int Digest = 32;

  public byte[] Save() {
    var bytes = new byte[Payload + Digest];
    using (var writer = new BinaryWriter(new MemoryStream(bytes))) {
      writer.Write(Magic);
      writer.Write(Version);
      foreach (double weight in weights) writer.Write(weight);
      foreach (double value in memory) writer.Write(value);
    }
    using (var hash = SHA256.Create())
      Buffer.BlockCopy(hash.ComputeHash(bytes, 0, Payload), 0, bytes, Payload, Digest);
    return bytes;
  }

  public static SlimeNet Parse(byte[] data) {
    if (data == null || data.Length != Payload + Digest) throw new InvalidDataException("Tamanho inválido.");
    using (var hash = SHA256.Create()) {
      byte[] digest = hash.ComputeHash(data, 0, Payload);
      for (int i = 0; i < Digest; i++)
        if (digest[i] != data[Payload + i]) throw new InvalidDataException("Rede alterada.");
    }
    using (var reader = new BinaryReader(new MemoryStream(data, false))) {
      if (reader.ReadInt32() != Magic || reader.ReadInt32() != Version)
        throw new InvalidDataException("Formato de rede desconhecido.");
      var net = new SlimeNet();
      ReadValues(reader, net.weights);
      ReadValues(reader, net.memory);
      return net;
    }
  }

  private static void ReadValues(BinaryReader reader, double[] values) {
    for (int i = 0; i < values.Length; i++) {
      double value = reader.ReadDouble();
      if (double.IsNaN(value) || double.IsInfinity(value)) throw new InvalidDataException("Valor inválido.");
      values[i] = value;
    }
  }
}
