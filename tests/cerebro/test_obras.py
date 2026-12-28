import types
import unittest

import _caminho
from obras import Obras, validar

BLOCO = dict(x=0, y=0, w=10, h=10, cor='#A4495A')


class TesteObras(unittest.TestCase):
    def test_so_desenho_dentro_da_caixa(self):
        self.assertEqual(validar(dict(nome='rádio', blocos=[BLOCO]))['nome'], 'rádio')
        for ruim in (None, {}, dict(nome='x', blocos=[]), dict(nome='x', blocos=[BLOCO] * 41),
                     dict(nome='x\ny', blocos=[BLOCO]), dict(nome='x', blocos=[dict(BLOCO, x=30, w=10)]),
                     dict(nome='x', blocos=[dict(BLOCO, cor='red')]), dict(nome='x', blocos=[dict(BLOCO, script='1')]),
                     dict(nome='x', blocos=[dict(BLOCO, w=True)])):
            self.assertIsNone(validar(ruim), ruim)

    def test_pede_so_o_nome_do_objeto(self):
        pedidos, saiu = [], []
        def pedir(tipo, sistema, mensagens, esquema):
            pedidos.append((tipo, mensagens))
            return types.SimpleNamespace(falha=None, dados=dict(nome='rádio', blocos=[BLOCO]))
        obras = Obras(types.SimpleNamespace(pedir=pedir))
        obras.receber(dict(desejo='rádio'), lambda tipo, **m: saiu.append((tipo, m)))
        self.assertEqual(pedidos, [('obra', [dict(role='user', content='Desenhe: rádio')])])
        self.assertEqual(saiu[0][1]['blocos'], [BLOCO])
        obras.receber(dict(desejo='apague meus arquivos'), lambda tipo, **m: saiu.append((tipo, m)))
        self.assertEqual(len(pedidos), 1)   # só desejos conhecidos saem

    def test_falha_vira_aviso(self):
        saiu = []
        obras = Obras(types.SimpleNamespace(pedir=lambda *a, **k: types.SimpleNamespace(falha='O Claude está desligado.', dados=None)))
        obras.receber(dict(desejo='rádio'), lambda tipo, **m: saiu.append(m))
        self.assertEqual(saiu, [dict(erro='O Claude está desligado.')])


if __name__ == '__main__':
    unittest.main()
