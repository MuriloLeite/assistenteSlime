import tempfile
import unittest

import os

import _caminho  # noqa: F401
from banco import Banco
from portao import Portao


class TestePortao(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        self.banco = Banco(self.tmp.name)
        p = self.p = Portao(self.banco)
        p.acao('pensar', 0)
        p.acao('pesquisar', 1, chave='internet', sai=True)
        p.acao('lembrete', 2)
        p.acao('mover', 3)

    def tearDown(self):
        self.banco.fechar()
        self.tmp.cleanup()

    def d(self, acao, nivel, de_fora=False, alvo='a'):
        return self.p.decidir(acao, alvo, nivel, de_fora)

    def test_tabela(self):
        p = self.p
        self.assertEqual(self.d('apagar', 0), 'negar')           # não registrada
        self.assertEqual(self.d('mover', 0), 'negar')            # nível diferente do registrado
        self.assertEqual(self.d('pensar', 0), 'livre')
        self.assertEqual(self.d('pesquisar', 1), 'negar')        # chave desligada
        p.ajustar('internet', True)
        self.assertEqual(self.d('pesquisar', 1), 'livre')
        p.dormir(True)
        self.assertEqual(self.d('pesquisar', 1), 'negar')        # dorme corta o que sai
        self.assertEqual(self.d('pensar', 0), 'livre')
        p.dormir(False)
        self.assertEqual(self.d('lembrete', 2), 'avisar')
        self.assertEqual(self.d('lembrete', 2, de_fora=True), 'perguntar')
        p.ajustar('escondido', True)
        self.assertEqual(self.d('lembrete', 2), 'perguntar')
        self.assertEqual(self.d('mover', 3), 'negar')
        self.banco.executar("insert into concessoes(acao,alvo,desde) values('mover','a','2026-12-23')")
        self.assertEqual(self.d('mover', 3), 'negar')
        p.ajustar('escondido', False)
        self.assertEqual(self.d('mover', 3), 'livre')
        self.assertEqual(self.d('mover', 3, alvo='b'), 'perguntar')
        self.assertEqual(self.d('mover', 3, de_fora=True), 'perguntar')
        self.banco.executar("update concessoes set suspensa_em='2026-12-23'")
        self.assertEqual(self.d('mover', 3), 'perguntar')

    def test_erro_dentro_do_portao_nega(self):
        self.banco.fechar()
        self.assertEqual(self.d('mover', 3), 'negar')

    def test_registrar_e_desfazer(self):
        feito = []
        self.p.acao('nota', 2, desfazer=feito.append)
        i = self.p.registrar('nota', 'x', 'teste', 'ele', {'id': 7})
        self.assertTrue(self.p.desfazer(i))
        self.assertEqual(feito, [{'id': 7}])
        self.assertFalse(self.p.desfazer(i))                     # não desfaz duas vezes


if __name__ == '__main__':
    unittest.main()
