import datetime
import tempfile
import unittest
from unittest.mock import Mock

import _caminho
from banco import Banco
from portao import Portao
from projetos import Projetos


class TestePausas(unittest.TestCase):
    def setUp(self):
        pasta = tempfile.TemporaryDirectory()
        self.addCleanup(pasta.cleanup)
        self.banco = Banco(pasta.name)
        self.addCleanup(self.banco.fechar)
        self.portao = Portao(self.banco)
        self.dia = datetime.date(2026, 12, 27)
        self.projetos = Projetos(self.banco, self.portao, lambda: self.dia)
        self.pausa = self.projetos.pausas
        self.enviar = Mock()

    def medir(self, *valores, confirmado=True):
        for valor in valores:
            self.pausa.observar(dict(segundos=valor, confirmado=confirmado))

    def abrir(self):
        self.portao.ajustar('projetos', True)
        self.medir(300, 260, 290)
        self.assertIn('Treino 0/3', self.pausa.explicar())

    def test_controles_e_minimizacao(self):
        self.medir(300, 300, 300)
        self.assertFalse(self.pausa._ler())
        self.portao.ajustar('projetos', True)
        self.medir(300, 300, 300, confirmado=False)
        self.medir(-1, 1801, float('nan'), True, '300')
        self.assertFalse(self.pausa._ler())
        self.medir(300, 310, 120, 300, 300)
        self.assertIsNone(self.pausa._projeto())
        for chave in ('dormindo', 'escondido'):
            self.portao.ajustar(chave, True)
            self.medir(310)
            self.portao.ajustar(chave, False)
        self.assertIsNone(self.pausa._projeto())
        self.medir(310)
        self.medir(230, confirmado=False)
        self.assertEqual(self.pausa._ler()['treino'], 0)
        self.assertEqual(self.pausa._ler()['saidas'], 1)
        self.assertFalse(self.banco.executar("select 1 from projetos where objetivo like '%?'").fetchone())

    def test_separacao_e_reabertura(self):
        self.abrir()
        self.medir(270, 300, 330)
        self.pausa = Projetos(self.banco, self.portao, lambda: self.dia).pausas
        self.medir(300, 270)
        self.assertEqual(self.pausa._ler()['previsao'], 300)
        self.assertEqual(self.pausa._projeto()[1], 'ativo')
        self.medir(290)
        self.assertEqual(self.pausa._projeto()[1], 'concluído')
        self.assertTrue(self.pausa._ler()['simular'])
        self.assertIn('simulação', self.pausa.explicar())
        self.projetos.receber({'acao':'listar'}, self.enviar)
        self.assertIn('Erro médio', self.enviar.call_args.kwargs['texto'])
        self.projetos.receber({'acao':'motivo_pausa'}, self.enviar)
        self.assertEqual(self.enviar.call_args.kwargs['texto'], self.pausa.explicar())
        self.projetos.receber({'acao':'apagar_pausa'}, self.enviar)
        self.assertIsNone(self.pausa._projeto())
        self.assertEqual(self.pausa._ler(), {})

    def test_simulacao_rejeita_mais_interrupcoes(self):
        self.abrir()
        self.medir(30, 30, 30, 40, 40, 40)
        self.assertTrue(self.pausa._ler()['melhorou'])
        self.assertFalse(self.pausa._ler()['simular'])

    def test_sem_melhora(self):
        self.abrir()
        self.medir(300, 300, 300, 120, 120, 120)
        self.assertIn('inconclusivo', self.pausa.explicar())

    def test_prazo_e_prioridade(self):
        self.abrir()
        self.projetos.propor(['Outro teste?'])
        self.projetos.avancar(1, self.enviar)
        self.assertEqual(self.banco.executar('select objetivo from projetos where avancou_em is not null').fetchone()[0],
                         'Outro teste?')
        self.dia += datetime.timedelta(days=15)
        self.projetos.avancar(0, self.enviar)
        self.assertEqual(self.pausa._projeto()[1], 'inconclusivo')
        self.assertIn('prazo terminou', self.pausa.explicar())

    def test_veto_e_desligamento(self):
        self.abrir()
        self.portao.ajustar('projetos', False)
        self.medir(180)
        self.assertEqual(self.pausa._ler()['treino'], 0)
        self.portao.ajustar('projetos', True)
        self.projetos.receber(dict(acao='veto', id=self.pausa._projeto()[0]), self.enviar)
        self.medir(300, 300, 300)
        self.assertIn('vetou', self.pausa.explicar())
        self.assertEqual(self.pausa._ler()['treino'], 0)

    def test_respeita_teto_de_projetos(self):
        self.portao.ajustar('projetos', True)
        self.projetos.propor(['Outra?', 'Mais uma?', 'Última?'])
        self.medir(300, 300, 300)
        self.assertIsNone(self.pausa._projeto())
