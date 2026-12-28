import datetime
import tempfile
import unittest

import _caminho
from banco import Banco
from capitulos import Capitulos


class TesteCapitulos(unittest.TestCase):
    def test_carater(self):
        with tempfile.TemporaryDirectory() as pasta:
            banco=Banco(pasta)
            try:
                cap=Capitulos(banco,lambda:datetime.date(2026,12,31))
                cap.registrar([51,49,50,48])
                cap.hoje=lambda:datetime.date(2027,1,1)
                self.assertIn('ousadia em 51.0',cap.ler())
                self.assertEqual(cap.ler().count('12/2026'),1)
            finally:
                banco.fechar()
    def test_virada(self):
        pasta = tempfile.TemporaryDirectory()
        self.addCleanup(pasta.cleanup)
        banco = Banco(pasta.name)
        self.addCleanup(banco.fechar)
        banco.executar("insert into conversas(inicio,mensagens) values('2026-12-31','privado')")
        banco.executar("insert into conversas(inicio,mensagens) values('2027-01-01','privado')")
        cap = Capitulos(banco, lambda: datetime.date(2027, 1, 1))
        cap.atualizar()
        texto = cap.ler()
        self.assertIn('12/2026', texto)
        self.assertIn('1 conversa', texto)
        self.assertNotIn('privado', texto)
        self.assertEqual(texto.count('12/2026'), 1)
