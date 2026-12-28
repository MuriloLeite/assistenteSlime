"""Ele propõe um objeto para a casa. A proposta é só um desenho em blocos: não há código para rodar."""
import re

DESEJOS = ('rádio', 'poltrona', 'estante', 'banheira', 'quadro', 'tapete', 'vaso de planta', 'relógio')
LADO = 32
SISTEMA = ('Desenhe o objeto pedido em pixel art para a casa de uma criatura de gelatina. Use de 3 a 30 retângulos '
           f'dentro de uma caixa de {LADO} por {LADO}, com cores #RRGGBB. y cresce para baixo.')
_INTEIRO = {'type': 'integer'}
ESQUEMA = {'type': 'object', 'additionalProperties': False, 'required': ['nome', 'blocos'], 'properties': {
    'nome': {'type': 'string'},
    'blocos': {'type': 'array', 'items': {'type': 'object', 'additionalProperties': False,
               'required': ['x', 'y', 'w', 'h', 'cor'],
               'properties': {'x': _INTEIRO, 'y': _INTEIRO, 'w': _INTEIRO, 'h': _INTEIRO, 'cor': {'type': 'string'}}}}}}


def validar(obra):
    if not isinstance(obra, dict) or obra.keys() != {'nome', 'blocos'}:
        return
    nome, blocos = obra['nome'], obra['blocos']
    if not isinstance(nome, str) or not 1 <= len(nome.strip()) <= 30 or not nome.isprintable():
        return
    if not isinstance(blocos, list) or not 1 <= len(blocos) <= 40:
        return
    for b in blocos:
        if not isinstance(b, dict) or b.keys() != {'x', 'y', 'w', 'h', 'cor'}:
            return
        if any(type(b[c]) is not int for c in 'xywh') or not isinstance(b['cor'], str):
            return
        if not (0 <= b['x'] and 1 <= b['w'] and b['x'] + b['w'] <= LADO and 0 <= b['y'] and 1 <= b['h']
                and b['y'] + b['h'] <= LADO and re.fullmatch(r'#[0-9A-Fa-f]{6}', b['cor'])):
            return
    return dict(nome=nome.strip(), blocos=blocos)


class Obras:
    def __init__(self, claude):
        self.claude = claude

    def receber(self, msg, enviar):
        desejo = msg.get('desejo')
        if desejo not in DESEJOS:   # só o nome de um objeto conhecido sai do computador
            return
        r = self.claude.pedir('obra', SISTEMA, [dict(role='user', content='Desenhe: ' + desejo)], esquema=ESQUEMA)
        obra = None if r.falha else validar(r.dados)
        if obra:
            enviar('obra', **obra)
        else:
            enviar('obra', erro=r.falha or 'O desenho veio torto. Não vou usar.')
