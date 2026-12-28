import datetime
import tempfile
import unittest

import _caminho  # noqa: F401
from banco import Banco
from opiniao import Opiniao
from portao import Portao


class TesteRevisao(unittest.TestCase):
    def setUp(self):
        pasta = tempfile.TemporaryDirectory()
        self.addCleanup(pasta.cleanup)
        banco = Banco(pasta.name)
        self.addCleanup(banco.fechar)
        self.agora = datetime.datetime(2026, 1, 2, 17, 59).astimezone()
        self.op = Opiniao(None, banco, Portao(banco), lambda: self.agora)
        self.recados = []

    def revisar(self, *tarefas):
        self.op.receber(dict(acao='semana', expediente=18, tarefas=list(tarefas)),
                        lambda tipo, **msg: self.recados.append(msg))

    def test_sexta_e_placar(self):
        self.revisar()
        self.assertEqual(self.recados, [])
        self.agora += datetime.timedelta(minutes=1)
        self.revisar(dict(text='Relatório', completed=True, completedDay='20251230'),
                     dict(text='Revisão', atividade='20251229', gasto=20),
                     dict(text='Entrega', priority='Alta', adiada=3),
                     dict(text='Antiga', completed=True, completedDay='20251226'))
        self.revisar()
        self.assertEqual(len(self.recados), 1)
        item = self.recados[0]['itens'][0]
        self.assertTrue(item['semanal'])
        for nome in ('Relatório', 'Revisão', 'Entrega'):
            self.assertIn(nome, item['motivo'])
        self.assertNotIn('Antiga', item['motivo'])
        self.assertIn('Entrega', item['tese'])
        self.assertEqual(item['conferir_em'], '09/01/2026 18:00')
        self.agora += datetime.timedelta(days=3)
        self.op = Opiniao(None, self.op.banco, self.op.portao, lambda: self.agora)
        self.revisar()
        self.assertEqual(self.op.placar()['total'], 1)
        self.agora += datetime.timedelta(days=4)
        self.assertTrue(self.op.vencidas()[0]['vencida'])
        self.assertTrue(self.op.conferir(item['id'], True))

    def test_recupera_na_segunda(self):
        self.agora += datetime.timedelta(days=2)
        self.revisar()
        self.assertEqual(self.recados, [])
        self.agora += datetime.timedelta(days=1)
        self.revisar(dict(text='Hoje', completed=True, completedDay='20260105'),
                     dict(text='Nova', criada='20260105', priority='Alta'),
                     dict(text='Pendente', criada='20251229'))
        item = self.recados[0]['itens'][0]
        self.assertNotIn('Hoje', item['motivo'])
        self.assertIn('Pendente', item['tese'])
        self.assertEqual(item['conferir_em'], '09/01/2026 18:00')
        self.revisar()
        self.assertEqual(self.op.placar()['total'], 1)

    def test_horario_alternativo_e_pendencias(self):
        self.agora = self.agora.replace(hour=13, minute=0)
        self.op.receber(dict(acao='semana', expediente=13, parcial=True, tarefas=[
            dict(text='Contrato', atividade='20251219', adiadaAte='20260110'),
            dict(text='Reunião', atividade='20251231', priority='Normal')
        ]), lambda tipo, **msg: self.recados.append(msg))
        item = self.recados[0]['itens'][0]
        self.assertIn('14 dias', item['motivo'])
        self.assertIn('parcial', item['motivo'])
        self.assertIn('Reunião', item['tese'])
        self.assertEqual(item['conferir_em'], '09/01/2026 13:00')
