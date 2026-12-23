"""Claude de mentira (mesma interface) e SDK de mentira, para testar sem rede e sem custo."""
from types import SimpleNamespace as N

import _caminho  # noqa: F401
from claude import Resposta


def texto(t):
    return Resposta(texto=t, parou_por='end_turn', conteudo=[{'type': 'text', 'text': t}])


def ferramenta(nome, entrada, id='t1'):
    return Resposta(parou_por='tool_use', conteudo=[{'type': 'tool_use', 'id': id, 'name': nome, 'input': entrada}])


class Falso:
    def __init__(self, *respostas):
        self.respostas = list(respostas)
        self.pedidos = []
        self.lotes = {}

    def pedir(self, tipo, sistema, mensagens, ferramentas=None, esquema=None):
        import copy
        self.pedidos.append(copy.deepcopy(dict(tipo=tipo, sistema=sistema, mensagens=mensagens, ferramentas=ferramentas)))
        r = self.respostas.pop(0) if self.respostas else texto('ok')
        return r() if callable(r) else r

    def enviar_lote(self, tipo, sistema, mensagens, esquema):
        self.pedidos.append(dict(tipo=tipo, mensagens=mensagens))
        return 'lote1'

    def buscar_lote(self, id):
        return self.lotes.get(id)


class Bloco(N):
    def model_dump(self, **_):
        return dict(vars(self))


class SDK:
    """Imita o pacote oficial: guarda o pedido e devolve o que mandarem."""

    def __init__(self, resposta=None, erro=None):
        self.pedidos = []
        self.erro = erro
        self.resposta = resposta or N(content=[Bloco(type='text', text='oi')], stop_reason='end_turn',
                                      usage=N(input_tokens=100, output_tokens=10, cache_read_input_tokens=0, cache_creation_input_tokens=0))
        self.messages = self

    def create(self, **pedido):
        self.pedidos.append(pedido)
        if self.erro:
            raise self.erro
        return self.resposta
