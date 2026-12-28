import os
import subprocess
import tempfile
import unittest
from pathlib import Path

import _caminho
from arquivos import Pastas
from banco import Banco
from falso import Falso, texto
from portao import Portao


class TesteArquivos(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.raiz = Path(tmp.name).resolve()
        self.pasta = self.raiz / 'Projeto'
        self.pasta.mkdir()
        self.arq = self.pasta / 'a.txt'
        self.arq.write_text('senha=abc12345', encoding='utf8')
        self.p = Pastas()
        self.p.permitir(self.pasta)

    def test_limites_e_filtro(self):
        self.assertNotIn('abc12345', self.p.ler(self.arq))
        self.assertIn('Material de terceiros', self.p.ler(self.arq))
        for data in (b'a\x00b', b'\xff\xfe', b'x'*200001):
            self.arq.write_bytes(data)
            with self.assertRaises(ValueError):
                self.p.ler(self.arq)
        self.arq.write_bytes(b'a'*200000)
        self.p.ler(self.arq)
        with self.assertRaises(ValueError):
            self.p.ler([self.arq]*3)

    def test_caminhos(self):
        for nome in ('..\\fora.txt','CON.txt','AUX','a.txt:fluxo','x.lnk','.env','a.url','a.txt.'):
            with self.assertRaises(ValueError):
                self.p.ler(self.pasta / nome)
        with self.assertRaises(ValueError):
            self.p.ler(r'\\servidor\pasta\a.txt')
        if os.name == 'nt':
            self.assertIn('removido', self.p.ler(str(self.arq).upper()))
            link = self.pasta / 'junção'
            subprocess.run(['cmd','/c','mklink','/J',str(link),str(self.raiz)],check=True,capture_output=True)
            try:
                with self.assertRaises(ValueError):
                    self.p.ler(link / 'Projeto' / 'a.txt')
            finally:
                link.rmdir()

    def test_git_sem_configuracao_do_projeto(self):
        def git(*args):
            subprocess.run(['git',*args],cwd=self.pasta,check=True,capture_output=True)
        git('init')
        git('add','a.txt')
        git('config','core.fsmonitor','false-command')
        git('config','diff.external','false-command')
        self.assertNotIn('a.txt', self.p.mudancas(self.pasta))
        self.arq.write_text('novo')
        self.assertIn('a.txt', self.p.mudancas(self.pasta))
        self.arq.unlink()
        self.assertIn('Excluído', self.p.mudancas(self.pasta))

    def test_permissoes_persistem_e_podem_ser_revogadas(self):
        banco = Banco(self.raiz / 'dados')
        self.addCleanup(banco.fechar)
        Pastas(banco).permitir(self.pasta)
        p = Pastas(banco)
        self.assertIn('removido', p.ler(self.arq))
        avisos = []
        p.receber({'acao': 'revogar'}, lambda tipo, **m: avisos.append(m))
        self.assertTrue(avisos)
        with self.assertRaises(ValueError):
            Pastas(banco).ler(self.arq)

    def test_envio_unico(self):
        self.p.portao = Portao(None)
        self.p.portao.ajustar('claude', True)
        self.p.portao.ajustar('privacidade','aberto')
        self.p.claude = Falso(texto('ok'))
        fora = self.raiz / 'outro.txt'
        fora.write_text('abc')
        with self.assertRaises(ValueError):
            self.p.ler(fora)
        self.p.preparar(fora, '1')
        self.assertFalse(self.p.claude.pedidos)
        fora.write_text('mudou')
        self.p.enviar('1')
        self.assertNotIn('mudou', str(self.p.claude.pedidos))
        with self.assertRaises(ValueError):
            self.p.enviar('1')
        self.p.preparar(fora,'2')
        self.p.portao.ajustar('privacidade','resumo')
        with self.assertRaises(ValueError):
            self.p.enviar('2')
        self.assertEqual(len(self.p.claude.pedidos),1)
