"""Única saída para a API. Ordem: dorme → chave → privacidade → filtro → reserva → envio → registro → acerto."""
import json
import logging
import os
from dataclasses import dataclass, field

import filtro
from energia import Reserva

MODELO = 'claude-haiku-5-5'
with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'precos.json'), encoding='utf-8') as _f:
    PRECOS = json.load(_f)[MODELO]
ESFORCO = {'conversa': 'medium', 'opiniao': 'high', 'decidir': 'high', 'noite': 'high', 'triagem': 'low'}
EXIGE_RESUMO = ('triagem', 'noite')
MAX_SAIDA = 4096
MAX_ENTRADA = 100_000            # acima disso o preço é 5 vezes maior

SEM_ACESSO = 'Não tenho acesso ao Claude. Falta a chave.'


@dataclass
class Resposta:
    texto: str = ''
    dados: dict | None = None
    parou_por: str = ''
    custo: float = 0.0
    conteudo: list = field(default_factory=list)
    falha: str | None = None


def _limpo(valor):
    """Filtra todo texto do pedido. Blocos de raciocínio são assinados e não podem mudar."""
    if isinstance(valor, str):
        return filtro.limpar(valor)[0]
    if isinstance(valor, list):
        return [_limpo(v) for v in valor]
    if isinstance(valor, dict):
        if valor.get('type') in ('thinking', 'redacted_thinking'):
            return valor
        return {k: _limpo(v) for k, v in valor.items()}
    return valor


def _custo(entrada, saida, leitura=0, escrita=0, fator=1.0):
    return fator * (entrada * PRECOS['entrada'] + saida * PRECOS['saida']
                    + leitura * PRECOS['cache_leitura'] + escrita * PRECOS['cache_escrita']) / 1e6


def _frase(erro):
    status = getattr(erro, 'status_code', None)
    if type(erro).__name__ in ('APIConnectionError', 'APITimeoutError'):
        return 'Sem rede. Fico só com o que já sei.'
    if status == 401 or 'authentication' in str(erro).lower() or 'api_key' in str(erro):
        return 'A chave não foi aceita.'
    if 'credit balance' in str(erro):
        return 'A conta está sem crédito.'
    if status == 429:
        return 'Pediram para eu ir mais devagar. Tente daqui a pouco.'
    if status and status >= 500:
        return 'O Claude está fora do ar. Não é comigo.'
    return 'Não consegui pensar nisso agora.'


class Claude:
    def __init__(self, banco, energia, portao, criar_cliente):
        self.banco, self.energia, self.portao = banco, energia, portao
        self._criar, self._cliente = criar_cliente, None
        portao.acao('claude', 1, chave='claude', sai=True)

    def cliente(self):
        if self._cliente is None:
            self._cliente = self._criar()
        return self._cliente

    def _preparar(self, tipo, sistema, mensagens, ferramentas, esquema):
        """Devolve (pedido, frase de recusa)."""
        if tipo in ('pesquisa', 'pesquisa_espontanea') and self.portao.chaves['internet'] is not True:
            return None, 'A internet está desligada.'
        if self.portao.decidir('claude', tipo, 1, False) != 'livre':
            return None, 'Estou dormindo.' if self.portao.chaves['dormindo'] else 'O Claude está desligado. É `claude on`.'
        if tipo in ('trabalho', 'arquivo') and (self.portao.chaves['privacidade'] != 'aberto' or self.portao.chaves['escondido']):
            return None, 'Só posso enviar tarefas e arquivos com privacidade aberta e o Slime visível.'
        if tipo == 'opiniao_espontanea' and (self.portao.chaves['privacidade'] != 'aberto'
                                           or not self.portao.chaves.get('opinioes') or self.portao.chaves['escondido']):
            return None, 'A opinião espontânea está desligada.'
        if tipo in EXIGE_RESUMO and self.portao.chaves['privacidade'] == 'fechado':
            return None, 'Com a privacidade fechada, isso não sai.'
        saida = {'effort': ESFORCO.get(tipo, 'medium')}
        if esquema:
            saida['format'] = {'type': 'json_schema', 'schema': esquema}
        pedido = dict(model=MODELO, max_tokens=1024 if tipo == 'decidir' else MAX_SAIDA,
                      thinking={'type': 'adaptive'}, output_config=saida,
                      system=[{'type': 'text', 'text': _limpo(sistema), 'cache_control': {'type': 'ephemeral'}}],
                      messages=_limpo(mensagens))
        if ferramentas:
            pedido['tools'] = ferramentas
        if len(json.dumps(pedido, ensure_ascii=False)) / 3 > MAX_ENTRADA:
            return None, 'É coisa demais de uma vez. Corte um pedaço.'
        return pedido, None

    def _reservar(self, tipo, pedido, fator=1.0):
        tokens = len(json.dumps(pedido, ensure_ascii=False).encode('utf-8')) // 2   # pior caso
        buscas = sum(t.get('max_uses', 0) for t in pedido.get('tools', []) if t.get('name') == 'web_search')
        # o texto das páginas entra como entrada; a busca não diz o tamanho, então conta 20 mil por uso
        paginas = sum(t.get('max_uses', 0) * t.get('max_content_tokens', 20_000)
                      for t in pedido.get('tools', []) if t.get('name') in ('web_search', 'web_fetch'))
        return self.energia.reservar(tipo, _custo(paginas, pedido['max_tokens'], escrita=tokens, fator=fator) + buscas * 0.01)

    def _registrar(self, reserva, pedido, uso, fator=1.0):
        entrada, saida = uso.input_tokens, uso.output_tokens
        leitura = uso.cache_read_input_tokens or 0
        escrita = uso.cache_creation_input_tokens or 0
        buscas = getattr(getattr(uso, 'server_tool_use', None), 'web_search_requests', 0) or 0
        custo = _custo(entrada, saida, leitura, escrita, fator) + buscas * 0.01
        self.banco.executar('update envios set modelo=?,tokens_entrada=?,tokens_saida=?,tokens_cache=?,buscas=? where id=?',
                            (MODELO, entrada, saida, leitura, buscas, reserva.id))
        self.energia.acertar(reserva, custo)
        return custo

    def _ler(self, msg, custo, esquema):
        # qualquer outra parada é descartada, sem executar ferramenta
        if msg.stop_reason == 'refusal':
            return Resposta(falha='Essa eu não faço.', parou_por='refusal', custo=custo)
        if msg.stop_reason not in ('end_turn', 'tool_use'):
            return Resposta(falha='Minha resposta veio cortada. Peça de outro jeito.', parou_por=str(msg.stop_reason), custo=custo)
        conteudo = [b.model_dump(mode='json', exclude_none=True) for b in msg.content]
        texto = ''.join(b['text'] for b in conteudo if b['type'] == 'text').strip()
        r = Resposta(texto=texto, parou_por=msg.stop_reason, custo=custo, conteudo=conteudo)
        if esquema:
            try:
                r.dados = json.loads(texto)
            except ValueError:
                return Resposta(falha='Respondi torto. Não vou usar.', custo=custo)
        return r

    def pedir(self, tipo, sistema, mensagens, ferramentas=None, esquema=None) -> Resposta:
        try:
            pedido, recusa = self._preparar(tipo, sistema, mensagens, ferramentas, esquema)
            if recusa:
                return Resposta(falha=recusa)
            try:
                cliente = self.cliente()
            except Exception:
                logging.exception('sem acesso')
                return Resposta(falha=SEM_ACESSO)
            reserva = self._reservar(tipo, pedido)
            if not reserva:
                return Resposta(falha='Pensei demais hoje. Sobrou energia para nada.')
            self.banco.executar('update envios set modelo=?,corpo=? where id=?',
                                (MODELO, json.dumps(pedido, ensure_ascii=False), reserva.id))
            try:
                msg = cliente.messages.create(**pedido)
            except Exception as erro:
                logging.warning('envio falhou: %s %s', type(erro).__name__, getattr(erro, 'status_code', ''))
                # sem resposta do servidor não há cobrança; queda do processo mantém a reserva
                self.energia.acertar(reserva, 0.0)
                if tipo.startswith('pesquisa') and getattr(erro, 'status_code', None) == 400 and '20260318' in str(erro):
                    return Resposta(falha='Versão da ferramenta recusada.', parou_por='versao_web')
                return Resposta(falha=_frase(erro))
            return self._ler(msg, self._registrar(reserva, pedido, msg.usage), esquema)
        except Exception:
            logging.exception('pedido ao Claude')
            return Resposta(falha='Não consegui pensar nisso agora.')

    def enviar_lote(self, tipo, sistema, mensagens, esquema):
        pedido, recusa = self._preparar(tipo, sistema, mensagens, None, esquema)
        if recusa:
            return None
        cliente = self.cliente()
        reserva = self._reservar(tipo, pedido, PRECOS['lote'])
        if not reserva:
            return None
        self.banco.executar('update envios set modelo=?,corpo=? where id=?',
                            (MODELO, json.dumps(pedido, ensure_ascii=False), reserva.id))
        try:
            lote = cliente.messages.batches.create(requests=[{'custom_id': str(reserva.id), 'params': pedido}])
        except Exception:
            logging.exception('lote não saiu')
            self.energia.acertar(reserva, 0.0)
            return None
        return lote.id

    def buscar_lote(self, id):
        """None enquanto não terminou; Resposta (com falha ou dados) quando terminou."""
        if self.portao.decidir('claude', 'noite', 1, False) != 'livre':
            return None
        try:
            cliente = self.cliente()
            if cliente.messages.batches.retrieve(id).processing_status != 'ended':
                return None
            for item in cliente.messages.batches.results(id):
                if item.result.type != 'succeeded':
                    return Resposta(falha='lote sem resultado')
                reserva = Reserva(int(item.custom_id), 0.0)
                msg = item.result.message
                return self._ler(msg, self._registrar(reserva, None, msg.usage, PRECOS['lote']), True)
            return Resposta(falha='lote vazio')
        except Exception as erro:
            if getattr(erro, 'status_code', None) == 404:
                return Resposta(falha='lote vencido')
            logging.warning('lote: %s', type(erro).__name__)
            return None
