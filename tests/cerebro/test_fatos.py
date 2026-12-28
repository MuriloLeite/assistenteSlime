import datetime
import sqlite3
import tempfile
import unittest

import _caminho  # noqa: F401
from banco import Banco
from fatos import Fatos


class TesteFatos(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        self.banco = Banco(self.tmp.name)
        self.dia = datetime.date(2026, 3, 1)
        self.f = Fatos(self.banco, lambda: self.dia)

    def tearDown(self):
        self.banco.fechar()
        self.tmp.cleanup()

    def textos(self, pergunta, **kw):
        return [x.texto for x in self.f.buscar(pergunta, **kw)]

    def test_acha_sem_acento(self):
        self.f.anotar('a reunião de sexta é a mais chata', 'trabalho', 'disse')
        self.assertEqual(len(self.textos('quando é a reuniao?')), 1)

    def test_deducao_so_conta_com_3_dias_diferentes(self):
        for dia in (1, 1, 2):
            self.dia = datetime.date(2026, 3, dia)
            self.f.anotar('prefere cafe sem açúcar', 'gosto', 'deduzi')
        self.assertEqual(self.textos('cafe'), [])
        self.dia = datetime.date(2026, 3, 3)
        self.f.anotar('prefere cafe sem açúcar', 'gosto', 'deduzi')
        self.assertEqual(len(self.textos('cafe')), 1)

    def test_de_fora_nunca_vira_fato_seu(self):
        self.f.anotar('gosta de opera', 'gosto', 'fora')
        self.assertEqual(self.textos('opera'), [])

    def test_correcao_encerra_o_antigo(self):
        i = self.f.anotar('o carro é azul', 'voce', 'disse')
        self.f.corrigir(i, 'o carro é verde')
        self.assertEqual(self.textos('carro'), ['o carro é verde'])
        self.assertEqual(len(self.f.historico()), 2)

    def test_so_o_dito(self):
        for dia in (1, 2, 3):
            self.dia = datetime.date(2026, 3, dia)
            self.f.anotar('corre de manhã', 'voce', 'deduzi')
        self.assertEqual(self.textos('corre', so_dito=True), [])

    def test_esquecer_apaga_tambem_o_texto_guardado(self):
        i = self.f.anotar('tem um gato', 'voce', 'disse')
        self.banco.executar("insert into conversas(inicio,fim,mensagens) values('a','a','tenho um gato')")
        self.banco.executar("insert into envios(quando,tipo,corpo,custo) values('2026-03-01','conversa','um gato',0.5)")
        self.banco.copiar(self.dia)
        self.f.esquecer(i)
        for caminho in [self.banco.caminho] + self.banco._listar_copias():
            con = sqlite3.connect(caminho)
            self.assertEqual(con.execute('select count(*) from conversas').fetchone()[0], 0)
            self.assertEqual(con.execute('select corpo,custo from envios').fetchall(), [(None, 0.5)])
            con.close()

    def test_pontuacao_nao_quebra_e_esquecer_apaga(self):
        i = self.f.anotar('tem um gato', 'voce', 'disse')
        self.assertEqual(len(self.textos('"gato" * OR ( NEAR -')), 1)
        self.assertEqual(self.textos('" * ('), [])
        self.f.esquecer(i)
        self.assertEqual(self.textos('gato'), [])


if __name__ == '__main__':
    unittest.main()
