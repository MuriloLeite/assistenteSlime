import os
import subprocess
import tempfile
import unittest
from pathlib import Path

import _caminho
from arquivos import Pastas
from banco import Banco


class TesteArquivos(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.raiz = Path(tmp.name).resolve()
        self.pasta = self.raiz / 'Projeto'
        self.pasta.mkdir()
        self.arq = self.pasta / 'a.txt'
        self.arq.write_text('x', encoding='utf8')
        banco = Banco(self.raiz / 'dados')
        self.addCleanup(banco.fechar)
        self.p = Pastas(banco)
        self.p.permitir(self.pasta)

    def test_caminhos(self):
        for nome in ('..\\fora.txt','CON.txt','AUX','a.txt:fluxo','x.lnk','.env','a.url','a.txt.'):
            with self.assertRaises(ValueError):
                self.p.permitir(self.pasta / nome)
        with self.assertRaises(ValueError):
            self.p.permitir(r'\\servidor\pasta\a.txt')
        if os.name == 'nt':
            self.p.permitir(str(self.pasta).upper())
            link = self.pasta / 'junção'
            subprocess.run(['cmd','/c','mklink','/J',str(link),str(self.raiz)],check=True,capture_output=True)
            try:
                with self.assertRaises(ValueError):
                    self.p.permitir(link / 'Projeto')
            finally:
                link.rmdir()
