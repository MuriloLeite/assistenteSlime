import io
import json
import tempfile
import unittest

from banco import Banco
from canal import Canal
from nucleo import Nucleo

import _caminho  # noqa: F401


class TesteCiclo(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        self.banco = Banco(self.tmp.name)
        self.saida = io.BytesIO()
        self.n = Nucleo(Canal(io.BytesIO(), self.saida), self.banco)

    def tearDown(self):
        self.banco.fechar()
        self.tmp.cleanup()

    def monologo(self):
        return self.banco.executar('select vi,quis,fiz,porque from monologo').fetchall()

    def test_dois_candidatos_viram_um_o_de_maior_prioridade(self):
        self.n.candidato(lambda s: {'prioridade': 'impulso', 'quer': 'comentar', 'texto': 'tédio', 'porque': 'tédio'})
        self.n.candidato(lambda s: {'prioridade': 'prazo', 'quer': 'avisar', 'texto': 'prazo', 'porque': 'vence hoje'})
        escolhido = self.n.ciclo({'tipo': 'sentido', 'que': 'ocioso'})
        self.assertEqual(escolhido['texto'], 'prazo')
        self.assertEqual(escolhido['validade'], 600)
        self.assertNotIn('prioridade', escolhido)
        self.assertEqual(self.monologo(), [('ocioso', 'avisar', None, 'vence hoje')])

    def test_sem_candidato_nao_quer_nada(self):
        self.n.candidato(lambda s: None)
        self.assertIsNone(self.n.ciclo({'que': 'ocioso'}))
        self.assertEqual(self.monologo(), [])

    def test_reacao_do_corpo_vira_linha_com_o_motivo(self):
        self.n.reacao({'tipo': 'reacao', 'id': 3, 'como': 'vencida', 'motivo': 'você digitava'})
        self.assertEqual(self.monologo(), [('3', None, 'vencida', 'você digitava')])

    def test_sentido_envia_a_intencao(self):
        self.n.candidato(lambda s: {'prioridade': 'impulso', 'quer': 'comentar', 'texto': 'oi', 'porque': 'x'})
        self.n.sentido({'que': 'ocioso'})
        msg = json.loads(self.saida.getvalue())
        self.assertEqual((msg['tipo'], msg['texto'], msg['id']), ('intencao', 'oi', 1))


if __name__ == '__main__':
    unittest.main()
