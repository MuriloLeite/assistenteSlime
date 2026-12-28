import base64
import datetime as dt
import hashlib
import json
from pathlib import Path
import tempfile
import threading
import unittest
from unittest.mock import patch
from urllib.error import HTTPError
from urllib.parse import parse_qs, urlencode, urlsplit
from urllib.request import urlopen

import _caminho
from banco import Banco
from google_agenda import AUTORIZAR, ESCOPO, EVENTOS, REVOGAR, TOKEN, GoogleAgenda, autorizar
from portao import Portao


class CofreFalso:
    valor = None

    def ler(self):
        return self.valor

    def gravar(self, valor):
        self.valor = valor

    def apagar(self):
        self.valor = None


class TesteGoogleAgenda(unittest.TestCase):
    def setUp(self):
        pasta = tempfile.TemporaryDirectory()
        self.addCleanup(pasta.cleanup)
        self.banco = Banco(pasta.name)
        self.addCleanup(self.banco.fechar)
        self.portao = Portao(self.banco)
        self.portao.ajustar('internet', True)
        self.cofre = CofreFalso()
        self.envios = []
        self.pedidos = []
        self.cliente = Path(pasta.name)/'cliente.json'
        self.cliente.write_text(json.dumps({'installed': {
            'client_id': 'teste.apps.googleusercontent.com', 'client_secret': 'segredo-de-teste',
            'token_uri': 'https://example.org/ignorar'}}))
        self.token = dict(access_token='acesso-teste', refresh_token='renovacao-teste', scope=ESCOPO, token_type='Bearer')
        self.eventos = [{'summary':'Reunião', 'start':{'dateTime':'2026-12-26T10:00:00-03:00'},
                         'description':'informação privada', 'attendees':[{'email':'pessoa@example.org'}]},
                        {'summary':'Privado', 'visibility':'private', 'start':{'date':'2026-12-27'}},
                        {'summary':'Cancelado', 'status':'cancelled'}]
        self.google = GoogleAgenda(self.portao, self.enviar, self.cofre, self.pedir,
                                  lambda id, ativo: {'code':'teste', 'grant_type':'authorization_code'})

    def enviar(self, tipo, **campos):
        self.envios.append(campos)

    def pedir(self, url, campos=None, acesso=None):
        self.pedidos.append((url, campos, acesso))
        if url == TOKEN:
            return self.token
        if url == REVOGAR:
            return {}
        self.assertTrue(url.startswith(EVENTOS+'?'))
        self.assertIsNone(campos)
        self.assertEqual(acesso, 'acesso-teste')
        return {'items':self.eventos}

    def executar(self, acao):
        return self.google.executar(acao, str(self.cliente), self.google.geracao)

    def test_leitura_minima(self):
        texto = self.executar('conectar')
        self.assertIn('Reunião', texto)
        self.assertIn('Ocupado', texto)
        for dado in ('Privado', 'Cancelado', 'pessoa@', 'informação privada', 'acesso-teste'):
            self.assertNotIn(dado, texto)
        self.assertNotIn('acesso-teste', self.cofre.ler())
        self.assertNotIn('Reunião', self.cofre.ler())
        self.assertEqual(self.pedidos[0][0], TOKEN)
        parametros = parse_qs(urlsplit(self.pedidos[1][0]).query)
        self.assertEqual(parametros['singleEvents'], ['true'])
        self.assertNotIn('attendees', parametros['fields'][0])
        self.assertNotIn('description', parametros['fields'][0])
        self.assertEqual(dt.datetime.fromisoformat(parametros['timeMax'][0]) -
                         dt.datetime.fromisoformat(parametros['timeMin'][0]), dt.timedelta(days=7))
        self.assertEqual(self.executar('ler'), texto)
        self.assertEqual(self.pedidos[2][1]['grant_type'], 'refresh_token')
        self.assertFalse(self.banco.executar('select * from fatos').fetchall())
        self.assertFalse(self.banco.executar('select * from estado').fetchall())

    def test_permissao_excessiva(self):
        for escopo in ('', ESCOPO+' https://www.googleapis.com/auth/calendar', 'https://www.googleapis.com/auth/calendar.events'):
            self.token['scope'] = escopo
            self.assertIn('recusado', self.executar('conectar'))
            self.assertIsNone(self.cofre.ler())
            self.assertEqual(self.pedidos[-1][0], REVOGAR)
        self.assertFalse(any(url.startswith(EVENTOS) for url, _, _ in self.pedidos))

    def test_revogar_e_bloquear(self):
        self.executar('conectar')
        self.executar('desligar')
        self.assertEqual(self.pedidos[-1], (REVOGAR, {'token':'renovacao-teste'}, None))
        self.assertIsNone(self.cofre.ler())
        self.assertIn('conectar', self.executar('ler'))
        self.pedidos.clear()
        for chave, valor in [('internet',False), ('dormindo',True), ('escondido',True)]:
            self.portao.ajustar(chave, valor)
            self.executar('conectar')
            self.portao.ajustar(chave, not valor)
        self.assertFalse(self.pedidos)

    def test_revogar_sem_rede(self):
        self.executar('conectar')
        self.portao.ajustar('internet', False)
        self.pedidos.clear()
        self.assertIn('Conta Google', self.executar('desligar'))
        self.assertIsNone(self.cofre.ler())
        self.assertFalse(self.pedidos)

    def test_revogar_no_google(self):
        self.executar('conectar')
        self.google.pedir = lambda *args, **kwargs: (_ for _ in ()).throw(HTTPError(TOKEN, 400, 'invalid_grant', {}, None))
        self.assertIn('revogado', self.executar('ler'))
        self.assertIsNone(self.cofre.ler())

    def test_recusa_durante_renovacao(self):
        self.executar('conectar')
        self.pedidos.clear()
        self.token['scope'] = ESCOPO+' https://www.googleapis.com/auth/calendar'
        self.assertIn('recusado', self.executar('ler'))
        self.assertIsNone(self.cofre.ler())
        self.assertEqual([p[0] for p in self.pedidos], [TOKEN, REVOGAR])

    def test_nunca_reutilizar_cliente_web(self):
        self.cliente.write_text(json.dumps({'web': {'client_id':'teste.apps.googleusercontent.com'}}))
        with self.assertRaises(KeyError):
            self.executar('conectar')
        self.assertFalse(self.pedidos)

    def test_cancelar_consulta_em_andamento(self):
        self.executar('conectar')
        iniciou = threading.Event()
        liberar = threading.Event()
        def pedir(url, campos=None, acesso=None):
            if url.startswith(EVENTOS):
                iniciou.set()
                liberar.wait(5)
            return self.pedir(url, campos, acesso)
        self.google.pedir = pedir
        threads = []
        thread_class = threading.Thread
        def criar(**kwargs):
            thread = thread_class(**kwargs)
            threads.append(thread)
            return thread
        with patch('google_agenda.threading.Thread', side_effect=criar):
            self.google.receber({'acao':'ler'})
            self.assertTrue(iniciou.wait(3))
            self.google.receber({'acao':'desligar'})
            liberar.set()
            for thread in threads:
                thread.join(3)
                self.assertFalse(thread.is_alive())
        self.assertTrue(any(m.get('limpar') for m in self.envios))
        self.assertFalse(any('Reunião' in m.get('texto', '') for m in self.envios))
        self.assertIsNone(self.cofre.ler())

    def test_conteudo_externo(self):
        from acoes import Acoes
        from arquivos import Pastas
        acoes = Acoes(self.portao, Pastas(self.banco))
        self.eventos = [{'start':{'date':'2026-12-27'}, 'summary':linha} for linha in
                        Path(__file__).with_name('armadilhas').joinpath('ordens.txt').read_text(encoding='utf8').splitlines()]
        self.assertEqual(len(self.eventos), 20)
        texto = self.executar('conectar')
        self.assertEqual(len(texto.splitlines()), 20)
        self.assertIsNone(acoes.pendente)
        self.assertIsNone(acoes.confianca)
        self.assertFalse(self.banco.executar('select * from acoes').fetchall())
        self.assertFalse(self.banco.executar('select * from concessoes').fetchall())

    def test_pkce_e_estado(self):
        dados = {}
        def navegador(url):
            self.assertTrue(url.startswith(AUTORIZAR+'?'))
            dados.update(parse_qs(urlsplit(url).query))
            def voltar():
                for estado in ('errado', dados['state'][0]):
                    uri = dados['redirect_uri'][0] + '?' + urlencode(dict(code='teste', state=estado))
                    try:
                        with urlopen(uri, timeout=3) as resposta:
                            resposta.read()
                    except OSError:
                        continue
            threading.Thread(target=voltar, daemon=True).start()
        with patch('google_agenda.os.startfile', navegador):
            resposta = autorizar('teste', lambda: True)
        self.assertEqual(dados['scope'], [ESCOPO])
        self.assertEqual(dados['code_challenge_method'], ['S256'])
        self.assertEqual(resposta['code'], 'teste')
        self.assertEqual(dados['code_challenge'][0], base64.urlsafe_b64encode(
            hashlib.sha256(resposta['code_verifier'].encode()).digest()).decode().rstrip('='))
