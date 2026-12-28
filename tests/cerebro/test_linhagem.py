import datetime
import tempfile
import unittest

import _caminho
from banco import Banco
from fatos import Fatos
from linhagem import Linhagem


class TesteLinhagem(unittest.TestCase):
    def setUp(self):
        pasta = tempfile.TemporaryDirectory()
        self.addCleanup(pasta.cleanup)
        self.banco = Banco(pasta.name)
        self.addCleanup(self.banco.fechar)
        self.fatos = Fatos(self.banco)
        self.dia = datetime.date(2026,12,26)
        self.familia = Linhagem(self.banco,self.fatos,lambda: self.dia)
        self.msgs = []

    def enviar(self, tipo, **msg):
        self.msgs.append(msg)

    def evento(self, acao, geracao=1):
        self.familia.receber(dict(acao=acao,geracao=geracao),self.enviar)

    def opiniao(self, assunto, tese):
        self.banco.executar('insert into opinioes(assunto,tese) values(?,?)',(assunto,tese))

    def test_heranca(self):
        for i in range(4):
            self.fatos.anotar('Fato '+str(i), 'jogos', 'disse')
        self.fatos.anotar('Pessoal', 'família', 'disse')
        self.fatos.anotar('Externo', 'jogos', 'fora')
        self.fatos.anotar('senha=segredo123', 'jogos', 'disse')
        self.opiniao('pessoal','Privado')
        self.opiniao('código','A primeira')
        self.opiniao('escrita','Segunda')
        self.evento('split')
        self.assertEqual(self.msgs[-1]['fatos'],2)
        self.assertEqual(self.msgs[-1]['opinioes'],1)
        self.assertEqual(self.familia.ler()['fatos'],[2,4])
        self.assertNotIn('Fato',str(self.familia.ler()))
        self.fatos.anotar('Nova', 'jogos', 'disse')
        self.fatos.esquecer(2)
        self.evento('split')
        self.assertEqual(self.msgs[-1]['fatos'],1)
        self.evento('join',2)
        self.assertIsNotNone(self.familia.ler())
        self.evento('join')
        self.assertIsNone(self.familia.ler())

    def test_tradicao_da_geracao_ativa(self):
        self.evento('split')
        for canto in (True, -1, 3, 'casa'):
            self.familia.receber(dict(acao='chat',geracao=1,canto=canto),self.enviar)
            self.assertIsNone(self.msgs[-1]['conversa'])
        self.familia.receber(dict(acao='chat',geracao=2,canto=1),self.enviar)
        self.assertIsNone(self.msgs[-1]['conversa'])
        self.familia.receber(dict(acao='chat',geracao=1,canto=1),self.enviar)
        self.assertIn('Jardim',self.msgs[-1]['conversa']['filho'])
        self.assertNotIn('canto',self.familia.ler())
        self.evento('chat')
        self.assertIsNone(self.msgs[-1]['conversa'])

    def test_dialogo_diario(self):
        self.opiniao('jogos','O azul é melhor.')
        self.evento('split')
        self.evento('chat')
        self.assertIsNone(self.msgs[-1]['conversa'])
        self.opiniao('jogos','O verde é melhor.')
        self.evento('chat')
        self.assertIn('azul',self.msgs[-1]['conversa']['filho'])
        self.assertIn('verde',self.msgs[-1]['conversa']['pai'])
        self.evento('chat')
        self.assertIsNone(self.msgs[-1]['conversa'])
        self.dia += datetime.timedelta(days=1)
        self.evento('chat')
        self.assertIsNotNone(self.msgs[-1]['conversa'])
