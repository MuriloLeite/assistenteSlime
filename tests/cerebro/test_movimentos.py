import datetime
import json
import tempfile
import unittest

import _caminho
from banco import Banco
from movimentos import Movimentos, validar


class TesteMovimentos(unittest.TestCase):
    def test_invalidos(self):
        passo = dict(faz='pular', forca=1, dura=2)
        for dados in ([], [passo]*9, [passo]*8, [dict(passo, faz='executar')], [dict(passo, texto='oi')],
                      [dict(passo, dura=float('nan'))], [dict(passo, forca=True)], [dict(passo, faz='falar')]):
            with self.assertRaises(ValueError):
                validar(dados)

    def test_semana(self):
        pasta = tempfile.TemporaryDirectory()
        self.addCleanup(pasta.cleanup)
        banco = Banco(pasta.name)
        self.addCleanup(banco.fechar)
        dia = datetime.date(2026, 12, 25)
        mov = Movimentos(banco, lambda: dia)
        passo = [dict(faz='olhar', forca=0.2, dura=1)]
        mov.propor(passo)
        mov.propor(passo)
        with self.assertRaises(ValueError):
            mov.propor(passo)
        dia += datetime.timedelta(days=7)
        mov.propor(passo)

    def test_inventar(self):
        with tempfile.TemporaryDirectory() as pasta:
            banco = Banco(pasta)
            try:
                mov = Movimentos(banco)
                mensagens = []
                for i in range(3):
                    mov.receber(dict(acao='inventar', id=i), lambda tipo, **m: mensagens.append(m))
                for proposta in mensagens[:2]:
                    passos = validar(json.loads(proposta['dados']))
                    self.assertEqual(len(passos), 5)
                    self.assertEqual(passos[-1]['faz'], 'falar')
                self.assertIn('duas propostas', mensagens[2]['erro'])
                self.assertEqual(mensagens[2]['id'], 2)
            finally:
                banco.fechar()
