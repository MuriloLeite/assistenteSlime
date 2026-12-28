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
        self.assertEqual(self.familia.ler()['fatos'],[1,2])
        self.assertNotIn('Fato',str(self.familia.ler()))
        self.fatos.anotar('Nova', 'jogos', 'disse')
        self.fatos.esquecer(2)
        self.evento('split')
        self.assertEqual(self.msgs[-1]['fatos'],1)
        self.evento('join',2)
        self.assertIsNotNone(self.familia.ler())
        self.evento('join')
        self.assertIsNone(self.familia.ler())

    def test_relevancia_e_diversidade_independentes_da_ordem(self):
        entradas = [('Adoro piano', 'música'), ('Gosto de violão', 'música'),
                    ('Cultivo flores', 'jardim'), ('Jogo tabuleiro', 'jogos'),
                    ('Gosto de brincar', 'jogos'), ('Prefiro canção', 'música')]
        for ordem in (entradas, entradas[::-1]):
            for texto, assunto in ordem:
                self.fatos.anotar(texto, assunto, 'disse')
            self.evento('split')
            compartilhados = self.familia.listar(True)
            self.assertIn('Adoro piano', compartilhados)
            self.assertIn('Cultivo flores', compartilhados)
            self.assertIn('Jogo tabuleiro', compartilhados)
            self.assertEqual(len(compartilhados.splitlines()), 3)
            self.evento('join')
            self.banco.executar('delete from fatos')

    def test_fato_local_marcado_corrigido_revogado(self):
        id = self.fatos.anotar('Adoro violão', 'voce', 'disse')
        self.evento('split')
        self.assertEqual(self.msgs[-1]['fatos'], 0)
        self.assertIn('Adoro violão', self.familia.listar())
        self.familia.receber(dict(acao='compartilhar', id=id, tema='música'), self.enviar)
        self.assertEqual(self.familia.ler()['fatos'], [id])
        self.evento('chat')
        self.assertIn('violão', self.msgs[-1]['conversa']['pai'])
        novo = self.fatos.corrigir(id, 'Prefiro piano')
        self.assertEqual(self.familia.ler()['fatos'], [novo])
        self.assertIn('Prefiro piano', self.familia.listar(True))
        self.assertNotIn('violão', self.familia.listar(True))
        self.familia.receber(dict(acao='revogar', id=novo), self.enviar)
        self.assertFalse(self.familia.ler()['fatos'])
        self.assertEqual(self.fatos.texto(novo), 'Prefiro piano')
        self.evento('join')
        self.evento('split', 2)
        self.assertEqual(self.msgs[-1]['fatos'], 0)

    def test_restricoes_e_reutilizacao_do_id(self):
        for texto, assunto, origem in [('senha=segredo123', 'voce', 'disse'), ('Saúde', 'voce', 'disse'),
                                        ('Privado', 'família', 'disse'), ('Externo', 'jogos', 'fora')]:
            id = self.fatos.anotar(texto, assunto, origem)
            self.familia.marcar(id, 'jogos')
        id = self.fatos.anotar('Piano', 'voce', 'disse')
        self.familia.marcar(id, 'família')
        self.evento('split')
        self.assertEqual(self.msgs[-1]['fatos'], 0)
        self.familia.marcar(id, 'música')
        self.fatos.esquecer(id)
        self.assertEqual(self.fatos.anotar('Outro dado', 'voce', 'disse'), id)
        self.evento('split')
        self.assertEqual(self.msgs[-1]['fatos'], 0)
        self.assertEqual(self.familia.ler()['fatos'], [])

    def test_correcao_restrita_e_revogacao_de_tema_automatico(self):
        id = self.fatos.anotar('Gosto de piano', 'voce', 'disse')
        self.familia.marcar(id, 'música')
        self.evento('split')
        self.fatos.corrigir(id, 'Saúde')
        self.assertEqual(self.familia.ler()['fatos'], [])
        self.assertNotIn('Saúde', self.familia.listar())
        automatico = self.fatos.anotar('Jogo de tabuleiro', 'jogos', 'disse')
        self.familia.marcar(automatico, 'jogos')
        self.familia.marcar(automatico, None)
        self.evento('join')
        self.evento('split', 2)
        self.assertEqual(self.familia.ler()['fatos'], [])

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
