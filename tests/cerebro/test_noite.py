import datetime
import tempfile
import unittest

import _caminho  # noqa: F401
from banco import Banco
from claude import Resposta
from falso import Falso
from fatos import Fatos
from noite import Noite


class TesteNoite(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        self.banco = Banco(self.tmp.name)
        self.fatos = Fatos(self.banco)
        self.fatos.anotar('mora no centro', 'voce', 'disse')
        self.claude = Falso()
        self.ditas = []
        self.privacidade = 'resumo'
        self.dia = datetime.date(2026, 3, 1)

    def tearDown(self):
        self.banco.fechar()
        self.tmp.cleanup()

    def noite(self):
        return Noite(self.claude, self.fatos, self.banco, lambda t, **c: self.ditas.append(c), lambda: self.privacidade)

    def total(self):
        return self.banco.executar('select count(*) from fatos').fetchone()[0]

    def test_fechado_nao_envia(self):
        self.privacidade = 'fechado'
        self.noite().ausente(self.dia)
        self.assertEqual(self.claude.pedidos, [])

    def test_uma_vez_por_dia_e_busca_depois_de_reiniciar_sem_cobrar_de_novo(self):
        self.noite().ausente(self.dia)
        self.noite().ausente(self.dia)
        self.assertEqual(len(self.claude.pedidos), 1)
        self.claude.lotes['lote1'] = Resposta(dados={'propostos': [{'texto': 'acorda cedo', 'assunto': 'voce'}],
                                                     'contradicoes': [{'a': 1, 'b': 1, 'pergunta': 'Qual vale?'}], 'perguntas': []})
        self.noite().buscar()
        self.noite().buscar()
        self.assertEqual(self.total(), 2)
        self.assertEqual([c['texto'] for c in self.ditas], ['Qual vale?'])
        self.assertIsNone(self.banco.executar("select ate from fatos where id=1").fetchone()[0])

    def test_resultado_invalido_ou_vencido_nao_muda_nada(self):
        for resposta in (Resposta(falha='lote vencido'), Resposta(dados={'propostos': 'torto'}), Resposta(dados={'propostos': [{}]})):
            self.dia += datetime.timedelta(days=1)
            self.noite().ausente(self.dia)
            self.claude.lotes['lote1'] = resposta
            self.noite().buscar()
            self.assertEqual(self.total(), 1)
            self.assertEqual(self.ditas, [])
            del self.claude.lotes['lote1']


if __name__ == '__main__':
    unittest.main()
