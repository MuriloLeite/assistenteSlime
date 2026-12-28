import datetime
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import _caminho
import servidor_mcp
from delegar import Delegar
from banco import Banco
from fatos import Fatos
from portao import Portao
from arquivos import Pastas


class TesteDelegar(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.pasta = Path(temp.name)
        self.banco = Banco(self.pasta)
        self.addCleanup(self.banco.fechar)
        self.p = Portao(self.banco)
        self.p.chaves.update(claude=True, internet=True, privacidade='aberto')
        self.pastas = Pastas(self.banco)
        self.pastas.permitir(self.pasta)
        self.saida = []
        self.d = Delegar(self.p, self.pastas, lambda tipo, **msg: self.saida.append((tipo, msg)))

    def test_fatos_e_caixa(self):
        fatos = Fatos(self.banco)
        fatos.anotar('Projeto local', 'Aurora', 'disse')
        fatos.anotar('Outro projeto', 'Outro', 'disse')
        with patch.object(servidor_mcp, 'DADOS', self.pasta):
            self.assertNotIn('Projeto local', servidor_mcp.sobre_projeto('Aurora'))
            self.banco.executar("insert into estado values('mcp:Aurora','1')")
            self.assertIn('Projeto local', servidor_mcp.sobre_projeto('Aurora'))
            self.assertNotIn('Outro projeto', servidor_mcp.sobre_projeto('Outro'))
            self.banco.executar("delete from estado where chave='mcp:Aurora'")
            self.assertNotIn('Projeto local', servidor_mcp.sobre_projeto('Aurora'))
            data = (datetime.datetime.now()+datetime.timedelta(days=1)).strftime('%Y-%m-%d %H:%M')
            self.assertIn('confirmação', servidor_mcp.lembrar_me('Revisar', data))
            self.assertEqual(len(list((self.pasta/'caixa').glob('mcp-*.json'))), 1)

    @patch('delegar.threading.Thread')
    @patch('delegar.subprocess.Popen')
    @patch('delegar.shutil.which', return_value='claude.exe')
    def test_confirmacao_entrada_e_revogacao(self, exe, popen, thread):
        texto = 'Quais são os arquivos principais?'
        pedido = dict(acao='propor', pasta=str(self.pasta), texto=texto)
        self.d.receber(pedido)
        conf = dict(acao='confirmar', id=self.saida[-1][1]['id'], sim=True)
        self.d.receber(dict(conf, sim=1))
        popen.assert_not_called()
        self.d.receber(pedido)
        conf['id'] = self.saida[-1][1]['id']
        self.d.receber(conf)
        self.d.receber(conf)
        popen.assert_called_once()
        args = popen.call_args.args[0]
        self.assertNotIn(texto, args)
        self.assertIn('Read,Grep,Glob', args)
        self.assertFalse(popen.call_args.kwargs['shell'])
        proc = popen.return_value
        proc.returncode = 0
        proc.communicate.return_value = (b'{"result":"texto externo"}', None)
        self.d.concluir(texto)
        proc.communicate.assert_called_once_with(texto.encode(), timeout=900)
        self.assertEqual(self.saida[-1][0], 'delegacao')
        self.d.receber(pedido)
        conf['id'] = self.saida[-1][1]['id']
        self.p.chaves['internet'] = False
        self.d.receber(conf)
        popen.assert_called_once()
