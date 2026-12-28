import datetime
import tempfile
import unittest

import _caminho
from banco import Banco
from experimentos import Experimentos
from portao import Portao
from projetos import Projetos


class TesteProjetos(unittest.TestCase):
    def setUp(self):
        pasta = tempfile.TemporaryDirectory()
        self.addCleanup(pasta.cleanup)
        self.banco = Banco(pasta.name)
        self.addCleanup(self.banco.fechar)
        self.portao = Portao(self.banco)
        self.dia = datetime.date(2026, 12, 27)
        self.projetos = Projetos(self.banco, self.portao, lambda: self.dia)
        self.exp = Experimentos(self.banco, lambda: self.dia, lambda n: 0)
        self.recados = []

    def enviar(self, tipo, **dados):
        self.recados.append(dados)

    def test_projetos(self):
        self.projetos.propor(['Qual?'])
        self.assertFalse(self.banco.executar('select * from projetos').fetchall())
        self.portao.ajustar('projetos', True)
        self.projetos.propor(['A?', 'Qual?', 'Quando?', 'Onde?'])
        self.projetos.propor(['Outro?'])
        self.assertEqual(len(self.banco.executar('select * from projetos').fetchall()), 3)
        self.projetos.avancar(0, self.enviar)
        self.projetos.avancar(1, self.enviar)
        self.projetos.avancar(1, self.enviar)
        self.assertEqual(len(self.recados), 1)
        self.assertEqual(self.banco.executar('select count(avancou_em) from projetos').fetchone()[0], 1)
        self.projetos.receber(dict(acao='veto', id=1), self.enviar)
        self.projetos.receber(dict(acao='responder', id=2, texto='Resposta'), self.enviar)
        self.dia += datetime.timedelta(days=15)
        self.projetos.avancar(1, self.enviar)
        self.projetos.receber(dict(acao='listar'), self.enviar)
        for estado in ('vetado', 'concluído', 'abandonado'):
            self.assertIn(estado, self.recados[-1]['texto'])

    def test_experimento(self):
        self.exp.iniciar()
        self.exp.iniciar()
        id = self.exp.atual()[0]
        for _ in range(19):
            self.exp.registrar(id, 'a', True)
            self.exp.registrar(id, 'b', False)
        self.exp.registrar(id, 'a', True)
        self.assertTrue(self.exp.atual())
        self.exp.registrar(id, 'b', False)
        self.assertIsNone(self.exp.atual())
        self.exp.receber(dict(acao='listar'), self.enviar)
        self.assertIn('curtas', self.recados[-1]['texto'])

    def test_domingo_inclui_abandonados(self):
        self.portao.ajustar('projetos', True)
        self.projetos.propor(['Qual?'])
        self.dia += datetime.timedelta(days=21)
        self.projetos.avancar(0, self.enviar)
        self.projetos.avancar(1, self.enviar)
        self.assertEqual(len(self.recados), 1)
        self.assertIn('1 abandonado', self.recados[0]['texto'])

    def test_amostra_unica_e_retomada(self):
        self.exp.receber(dict(acao='iniciar'), self.enviar)
        amostra = self.recados[-1]
        self.exp.receber(dict(acao='listar'), self.enviar)
        self.assertEqual(amostra['amostra'], self.recados[-1]['amostra'])
        msg = dict(amostra, acao='reacao', positivo=True, curioso=True)
        self.exp.receber(msg, self.enviar)
        self.exp.receber(msg, self.enviar)
        self.assertEqual(self.exp.atual()[4], 1)
        self.assertIn('curiosidade alta: 1', self.recados[-1]['texto'])
        self.exp = Experimentos(self.banco, lambda: self.dia)
        self.exp.receber(dict(acao='retomar'), self.enviar)
        self.assertEqual(self.recados[-1]['id'], amostra['id'])
        self.assertFalse(self.recados[-1]['mostrar'])
        self.dia += datetime.timedelta(days=14)
        self.exp.receber(dict(acao='retomar'), self.enviar)
        self.assertIsNone(self.exp.atual())

    def test_interromper_e_prazo(self):
        self.exp.iniciar()
        self.exp.receber(dict(acao='parar'), self.enviar)
        self.assertIsNone(self.exp.atual())
        self.exp.iniciar()
        self.dia += datetime.timedelta(days=14)
        self.exp.receber(dict(acao='listar'), self.enviar)
        self.assertEqual(self.recados[-1]['texto'], 'Não deu para saber.')
