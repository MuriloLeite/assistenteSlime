import datetime
import glob
import sqlite3
import tempfile
import unittest

import os

import _caminho  # noqa: F401
import banco
from banco import Banco, BancoNovo


def ler(caminho):
    with open(caminho, 'rb') as f:
        return f.read()


class TesteBanco(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        self.pasta = self.tmp.name
        self.abertos = []

    def tearDown(self):
        for b in self.abertos:
            b.fechar()
        self.tmp.cleanup()

    def abrir(self):
        b = Banco(self.pasta)
        self.abertos.append(b)
        return b

    def fato(self, b, texto):
        return b.executar("insert into fatos(texto,assunto,origem,certeza,vezes,desde) values(?,'x','disse',1,1,'2026-12-23')", (texto,)).lastrowid

    def busca(self, b, palavra):
        return b.executar('select texto from fatos_busca where fatos_busca match ?', (palavra,)).fetchall()

    def test_cria_a_versao_atual(self):
        b = self.abrir()
        self.assertEqual(b.executar('pragma user_version').fetchone()[0], len(banco.MIGRACOES))
        self.fato(b, 'reunião de orçamento')
        self.assertEqual(len(self.busca(b, 'reuniao')), 1)

    def test_versao_maior_nao_e_tocada(self):
        c = sqlite3.connect(os.path.join(self.pasta, 'vida.db'))
        c.execute('pragma user_version=99')
        c.close()
        antes = ler(os.path.join(self.pasta, 'vida.db'))
        with self.assertRaises(BancoNovo):
            Banco(self.pasta)
        self.assertEqual(ler(os.path.join(self.pasta, 'vida.db')), antes)

    def test_migracao_que_falha_volta_ao_anterior(self):
        self.abrir().fechar()
        original = banco.MIGRACOES
        banco.MIGRACOES = original + [['create table nova(x)', 'isto quebra']]
        try:
            with self.assertRaises(sqlite3.Error):
                Banco(self.pasta)
        finally:
            banco.MIGRACOES = original
        b = self.abrir()
        self.assertEqual(b.executar('pragma user_version').fetchone()[0], len(banco.MIGRACOES))
        self.assertEqual(b.executar("select count(*) from sqlite_master where name='nova'").fetchone()[0], 0)

    def corromper(self):
        for f in glob.glob(os.path.join(self.pasta, 'vida.db-*')):
            os.remove(f)
        with open(os.path.join(self.pasta, 'vida.db'), 'wb') as f:
            f.write(b'lixo' * 4000)

    def test_corrompido_restaura_a_copia(self):
        b = self.abrir()
        self.fato(b, 'gosta de cafe')
        b.copiar(datetime.date(2026, 12, 22))
        b.fechar()
        self.corromper()
        b = self.abrir()
        self.assertTrue(b.perdeu)
        self.assertEqual(len(self.busca(b, 'cafe')), 1)
        self.assertTrue(glob.glob(os.path.join(self.pasta, 'vida.corrompida-*.db')))

    def test_corrompido_sem_copia_comeca_vazio(self):
        self.abrir().fechar()
        self.corromper()
        b = self.abrir()
        self.assertTrue(b.perdeu)
        self.assertEqual(b.executar('select count(*) from fatos').fetchone()[0], 0)

    def test_monologo_com_mais_de_90_dias_sai(self):
        b = self.abrir()
        for quando in ('2026-09-01T10:00:00', '2026-12-20T10:00:00'):
            b.executar('insert into monologo(quando,vi) values(?,?)', (quando, 'x'))
        b.copiar(datetime.date(2026, 12, 28))
        self.assertEqual([r[0] for r in b.executar('select quando from monologo')], ['2026-12-20T10:00:00'])

    def test_guarda_7_copias_e_apagar_fato_limpa_todas(self):
        b = self.abrir()
        i = self.fato(b, 'segredoraro')
        for dia in range(1, 11):
            b.copiar(datetime.date(2026, 12, dia))
        copias = glob.glob(os.path.join(self.pasta, 'copias', '*.db'))
        self.assertEqual(len(copias), 7)
        b.apagar_fato(i)
        self.assertEqual(self.busca(b, 'segredoraro'), [])
        b.fechar()
        for f in copias + [os.path.join(self.pasta, 'vida.db')]:
            self.assertNotIn(b'segredoraro', ler(f), f)


if __name__ == '__main__':
    unittest.main()
