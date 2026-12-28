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

    def test_por_dia(self):
        with tempfile.TemporaryDirectory() as pasta:
            banco = Banco(pasta)
            try:
                dia = datetime.date(2026, 12, 25)
                mov = Movimentos(banco, lambda: dia)
                passo = [dict(faz='achatar', forca=0.2, dura=1), dict(faz='inclinar', forca=1, dura=1)]
                for _ in range(3):
                    mov.propor(passo)
                with self.assertRaises(ValueError):
                    mov.propor(passo)
                dia += datetime.timedelta(days=1)
                mov.propor(passo)
            finally:
                banco.fechar()

    def test_inventar_sem_fala_pronta(self):
        with tempfile.TemporaryDirectory() as pasta:
            banco = Banco(pasta)
            try:
                mensagens = []
                mov = Movimentos(banco)
                for i in range(4):
                    mov.receber(dict(acao='inventar', id=i), lambda tipo, **m: mensagens.append(m))
                for proposta in mensagens[:3]:
                    passos = validar(json.loads(proposta['dados']))
                    self.assertEqual(len(passos), 4)
                    self.assertNotIn('falar', [p['faz'] for p in passos])
                self.assertIn('hoje', mensagens[3]['erro'])
            finally:
                banco.fechar()


