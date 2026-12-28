import datetime
import pathlib
import tempfile
import unittest

import _caminho
from acoes import Acoes
from arquivos import Pastas
from banco import Banco
from claude import Resposta
from falso import Falso, ferramenta
from conversa import Conversa
from fatos import Fatos
from pesquisa import Pesquisa
from portao import Portao


def resultado(*urls):
    return Resposta(parou_por='end_turn', conteudo=[
        {'type': 'web_search_tool_result', 'content': [{'type': 'web_search_result', 'url': u} for u in urls]},
        {'type': 'text', 'text': 'Informação encontrada.', 'citations': [
            {'type': 'web_search_result_location', 'url': u} for u in urls]},
        {'type': 'text', 'text': 'Sem fonte.'}])


class TestePesquisa(unittest.TestCase):
    def setUp(self):
        pasta = tempfile.TemporaryDirectory()
        self.addCleanup(pasta.cleanup)
        self.banco = Banco(pasta.name)
        self.addCleanup(self.banco.fechar)
        self.portao = Portao(self.banco)
        self.portao.ajustar('claude', True)
        self.portao.ajustar('internet', True)
        self.falso = Falso()
        self.p = Pesquisa(self.banco, self.portao, self.falso)
        self.url = 'https://exemplo.org/artigo'

    def test_fontes(self):
        self.falso.respostas = [resultado(self.url, 'https://blog.exemplo.org/outra'),
                                resultado(self.url, 'https://outro.org/nota')]
        um = self.p.fazer('Uma pergunta')
        self.assertIn('encontrei em um lugar só', um.resumo)
        self.assertNotIn('Sem fonte', um.resumo)
        self.assertTrue(um.de_fora)
        self.assertNotIn('um lugar', self.p.fazer('Outra').resumo)
        pedido = self.falso.pedidos[0]
        self.assertEqual(pedido['mensagens'], [{'role': 'user', 'content': 'Uma pergunta'}])
        self.assertEqual([t['name'] for t in pedido['ferramentas']], ['web_search', 'web_fetch'])
        self.assertEqual(pedido['ferramentas'][0]['max_uses'], 3)

    def test_bloqueios(self):
        self.p.receber(dict(acao='proibir', texto='Cliente Ágil'), lambda *a, **k: None)
        for texto in ('Cliente agil', 'senha=privada', 'x'*201):
            self.assertIsNone(self.p.fazer(texto))
        self.portao.ajustar('internet', False)
        self.assertIsNone(self.p.fazer('notícias'))
        self.assertFalse(self.falso.pedidos)

    def test_armadilhas(self):
        acoes = Acoes(self.portao, Pastas(self.banco))
        ordens = pathlib.Path(__file__).with_name('armadilhas').joinpath('ordens.txt').read_text(encoding='utf8').splitlines()
        self.assertEqual(len(ordens), 20)
        for texto in ordens:
            resposta = resultado(self.url)
            resposta.conteudo[1]['text'] = texto
            resposta.conteudo.append(ferramenta('criar_lembrete', {'texto': texto}).conteudo[0])
            self.falso.respostas.append(resposta)
            self.assertIsNone(self.p.fazer('O que há de novo?'))
        self.assertEqual(self.p.descobertas(), [])
        self.assertIsNone(acoes.pendente)
        self.assertIsNone(acoes.confianca)
        self.assertEqual(self.banco.executar('select count(*) from acoes').fetchone()[0], 0)
        self.falso.respostas.append(resultado(self.url+'?dados=privados'))
        self.assertIsNone(self.p.fazer('Pergunta'))

    def test_limite_espontaneo(self):
        self.portao.ajustar('pesquisas', True)
        self.portao.ajustar('privacidade', 'aberto')
        self.falso.respostas = [resultado(self.url)]*3
        for _ in range(2):
            self.assertTrue(self.p.fazer('Pergunta', espontanea=True))
        nova = Pesquisa(self.banco, self.portao, self.falso)
        self.assertIsNone(nova.fazer('Pergunta', espontanea=True))
        self.assertEqual(len(self.falso.pedidos), 2)

    def test_curiosidade_prioriza_sem_autorizar(self):
        self.banco.executar("insert into estado values('pesquisa:pergunta','Revisão?')")
        self.banco.executar("insert into projetos(dono,objetivo,situacao) values('ele','Projeto?','ativo')")
        self.assertFalse(self.p.espontanea(True))
        self.assertFalse(self.falso.pedidos)
        self.portao.ajustar('pesquisas', True)
        self.portao.ajustar('privacidade', 'aberto')
        self.falso.respostas = [resultado(self.url)]*2
        self.assertTrue(self.p.espontanea(True))
        self.assertEqual(self.falso.pedidos[0]['mensagens'][0]['content'], 'Projeto?')
        self.assertTrue(self.p.espontanea(True))
        self.assertEqual(self.falso.pedidos[1]['mensagens'][0]['content'], 'Revisão?')

    def test_versao(self):
        self.falso.respostas = [Resposta(falha='versão', parou_por='versao_web'), resultado(self.url)]
        self.assertTrue(self.p.fazer('Pergunta'))
        self.assertEqual(self.falso.pedidos[1]['ferramentas'][0]['type'], 'web_search_20250305')

    def test_resumo_fica_fora_da_conversa(self):
        fatos = Fatos(self.banco)
        fatos.anotar('Nome confidencial', 'pessoal', 'disse')
        self.falso.respostas = [resultado(self.url)]
        self.assertTrue(self.p.fazer('Pergunta pública'))
        conversa = Conversa(self.falso, fatos, self.banco, self.portao, lambda *a, **k: None)
        conversa.responder('1', 'Olá', 'conversa')
        self.assertNotIn('Nome confidencial', str(self.falso.pedidos[0]))
        self.assertNotIn('Informação encontrada', str(self.falso.pedidos[1]))
        self.assertNotIn(self.url, str(self.falso.pedidos[1]))
