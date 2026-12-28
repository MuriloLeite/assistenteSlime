"""Busca semântica local. O modelo só é baixado por solicitação explícita."""
import hashlib
import os
from pathlib import Path
import tempfile
import threading
import urllib.request

REVISAO = '953f3cbda2dea51e7e2845d697366e0f65925958'
BASE = 'https://huggingface.co/deepfile/multilingual-e5-small-onnx-qint8/resolve/' + REVISAO
ARQUIVOS = {
    'onnx/model_quint8_avx2.onnx': (118388296, '7486bedf9a52c6bab73586272c5bdc866ac077a77d6aac4ff1d8f3bdb02c7610'),
    'tokenizer.json': (17082800, 'cd98e5698b201ba914efb8c18b6709fa8735ab71dcad8d2b431e52e8bf68d932'),
}


def conferir(caminho, nome):
    tamanho, soma = ARQUIVOS[nome]
    if caminho.stat().st_size != tamanho:
        raise ValueError('Tamanho incorreto.')
    with caminho.open('rb') as arquivo:
        if hashlib.file_digest(arquivo, 'sha256').hexdigest() != soma:
            raise ValueError('Soma de verificação incorreta.')


def baixar(pasta, autorizado=False):
    if autorizado is not True:
        raise PermissionError('O download precisa de autorização.')
    pasta = Path(pasta)
    pasta.mkdir(parents=True, exist_ok=True)
    for nome, (tamanho, _) in ARQUIVOS.items():
        destino = pasta / Path(nome).name
        if destino.is_file():
            conferir(destino, nome)
            continue
        with tempfile.NamedTemporaryFile(dir=pasta, delete=False) as arquivo:
            temporario = Path(arquivo.name)
        try:
            with urllib.request.urlopen(BASE+'/'+nome, timeout=30) as resposta, temporario.open('wb') as arquivo:
                while bloco := resposta.read(65536):
                    if arquivo.tell() + len(bloco) > tamanho:
                        raise ValueError('Arquivo maior que o esperado.')
                    arquivo.write(bloco)
            conferir(temporario, nome)
            os.replace(temporario, destino)
        finally:
            temporario.unlink(missing_ok=True)


class Modelo:
    def __init__(self, pasta):
        import numpy as np
        import onnxruntime as ort
        from tokenizers import Tokenizer
        pasta = Path(pasta)
        for nome in ARQUIVOS:
            conferir(pasta / Path(nome).name, nome)
        self.np = np
        self.tokenizer = Tokenizer.from_file(str(pasta/'tokenizer.json'))
        self.tokenizer.enable_truncation(max_length=256)
        self.tokenizer.enable_padding(pad_id=1, pad_token='<pad>')
        opcoes = ort.SessionOptions()
        opcoes.intra_op_num_threads = 1
        self.sessao = ort.InferenceSession(str(pasta/'model_quint8_avx2.onnx'), opcoes,
                                           providers=['CPUExecutionProvider'])

    def vetores(self, textos):
        np = self.np
        tokens = self.tokenizer.encode_batch(textos)
        mascara = np.array([t.attention_mask for t in tokens], dtype=np.int64)
        entrada = {'input_ids': np.array([t.ids for t in tokens], dtype=np.int64),
                   'attention_mask': mascara, 'token_type_ids': np.zeros_like(mascara)}
        resultado = self.sessao.run(None, {i.name: entrada[i.name] for i in self.sessao.get_inputs()})[0]
        if resultado.ndim == 3:
            resultado = (resultado * mascara[:, :, None]).sum(1) / mascara.sum(1, keepdims=True)
        return resultado / np.maximum(np.linalg.norm(resultado, axis=1, keepdims=True), 1e-12)

    def comparar(self, pergunta, fatos):
        consulta = self.vetores(['query: '+pergunta])[0]
        notas = []
        for i in range(0, len(fatos), 16):
            lote = self.vetores(['passage: '+f.texto for f in fatos[i:i+16]])
            notas.extend((lote @ consulta).tolist())
        return dict(zip((f.id for f in fatos), notas))


class Significado:
    def __init__(self, pasta, carregar=Modelo):
        self.pasta, self.carregar = pasta, carregar
        self.trava = threading.Lock()
        self.modelo = self.timer = None

    def soltar(self):
        with self.trava:
            if self.timer:
                self.timer.cancel()
            self.timer = self.modelo = None

    def comparar(self, pergunta, fatos):
        with self.trava:
            if self.timer:
                self.timer.cancel()
            if self.modelo is None:
                self.modelo = self.carregar(self.pasta)
            try:
                return self.modelo.comparar(pergunta, fatos)
            finally:
                self.timer = threading.Timer(600, self.soltar)
                self.timer.daemon = True
                self.timer.start()


def avaliar(fatos, casos, significado):
    if len(casos) != 30:
        raise ValueError('São necessárias 30 perguntas.')
    def acertos(modelo):
        return sum(any(f.id == esperado for f in fatos.buscar(pergunta, 3, significado=modelo))
                   for pergunta, esperado in casos)
    palavras, combinado = acertos(None), acertos(significado)
    return palavras, combinado, combinado >= 24 and combinado-palavras >= 3
