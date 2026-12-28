import datetime
import tempfile
import unittest
from unittest.mock import patch

import _caminho
from banco import Banco
from portao import Portao
from vigias import Vigias, ler, resolver


class TesteVigias(unittest.TestCase):
    def setUp(self):
        pasta = tempfile.TemporaryDirectory()
        self.pasta = pasta.name
        self.addCleanup(pasta.cleanup)
        self.banco = Banco(pasta.name)
        self.addCleanup(self.banco.fechar)
        self.portao = Portao(self.banco)
        self.agora = datetime.datetime(2026, 12, 25, tzinfo=datetime.timezone.utc)
        self.avisos = []
        self.url = 'https://exemplo.org/noticias'
        self.pagina = '<p>Olá</p>'
        self.vigias = Vigias(self.banco, self.portao, self.buscar, lambda: self.agora)

    def buscar(self, url):
        return (404, '', '') if url.endswith('robots.txt') else (200, '', self.pagina)

    def conferir(self):
        self.vigias.verificar(lambda tipo, **msg: self.avisos.append(msg))
        self.agora += datetime.timedelta(hours=1)

    def test_restricoes(self):
        for url in ('http://exemplo.org', 'https://localhost', 'https://127.0.0.1', 'https://a.local',
                    'https://10.0.0.2', 'https://[::1]', 'https://exemplo.org/?id=123'):
            with self.assertRaises(ValueError):
                self.vigias.adicionar(url)
        with patch('socket.getaddrinfo', return_value=[(None, None, None, None, ('192.168.1.2', 443))]):
            with self.assertRaises(ValueError):
                resolver('exemplo.org')
        with self.assertRaises(ValueError):
            ler(self.url, lambda url: (404, '', '') if url.endswith('robots.txt') else (302, 'https://localhost/', ''))
        with self.assertRaises(ValueError):
            ler(self.url, lambda url: (200, '', 'User-agent: *\nDisallow: /'))

    def test_intervalo(self):
        self.vigias.adicionar(self.url)
        self.conferir()
        self.assertEqual(self.vigias.lista()[0]['ultima'], 0)
        self.portao.ajustar('internet', True)
        self.conferir()
        self.pagina = '<p>Olá</p><script>mudou</script>'
        self.conferir()
        self.pagina = '<p>Outra notícia</p>'
        self.agora -= datetime.timedelta(minutes=1)
        self.conferir()
        self.assertFalse(self.avisos)
        self.conferir()
        self.assertEqual(len(self.avisos), 1)

    def test_interrupcao_entre_gravacao_e_exibicao(self):
        self.vigias.adicionar(self.url)
        self.portao.ajustar('internet', True)
        self.conferir()
        self.pagina = 'Mudou'
        with self.assertRaises(InterruptedError):
            self.vigias.verificar(lambda *args, **kw: self.falha_envio())
        anterior = self.vigias.lista()[0]
        self.banco.fechar()
        self.banco = Banco(self.pasta)
        self.addCleanup(self.banco.fechar)
        self.vigias = Vigias(self.banco, self.portao, self.buscar, lambda: self.agora)
        self.agora += datetime.timedelta(minutes=15)
        self.vigias.buscar = self.falha_envio
        self.vigias.verificar(lambda tipo, **msg: self.avisos.append(msg))
        self.assertEqual(self.avisos[0]['id'], anterior['aviso']['id'])
        self.assertEqual(self.avisos[0]['validade'], 2700)
        self.assertEqual(self.vigias.lista()[0]['assinatura'], anterior['assinatura'])
        self.vigias.reagir(dict(id='outro', como='entregue'))
        self.vigias.reagir(dict(id=self.avisos[0]['id'], como='segurada'))
        self.assertIn('aviso', self.vigias.lista()[0])
        self.vigias.verificar(lambda tipo, **msg: self.avisos.append(msg))
        self.assertEqual(len(self.avisos), 1)
        self.vigias.reagir(dict(id=self.avisos[0]['id'], como='entregue'))
        self.assertNotIn('aviso', self.vigias.lista()[0])
        self.vigias = Vigias(self.banco, self.portao, self.buscar, lambda: self.agora)
        self.vigias.verificar(lambda tipo, **msg: self.avisos.append(msg))
        self.assertEqual(len(self.avisos), 1)

    def falha_envio(self, *args):
        raise InterruptedError()

    def test_revogacao_validade_e_reenvio(self):
        self.vigias.adicionar(self.url)
        self.portao.ajustar('internet', True)
        self.conferir()
        self.pagina = 'Mudou'
        self.conferir()
        id = self.avisos[0]['id']
        self.agora -= datetime.timedelta(minutes=30)
        self.vigias.reagir(dict(id=id, como='adiada'))
        self.portao.ajustar('internet', False)
        self.vigias.verificar(lambda tipo, **msg: self.avisos.append(msg))
        self.assertEqual(len(self.avisos), 1)
        self.portao.ajustar('internet', True)
        self.vigias.verificar(lambda tipo, **msg: self.avisos.append(msg))
        self.assertEqual(self.avisos[1]['id'], id)
        self.vigias.receber({'acao': 'remover', 'url': self.url}, lambda *a, **kw: None)
        self.assertEqual(self.vigias.lista(), [])
        self.vigias.adicionar(self.url)
        self.agora += datetime.timedelta(minutes=30)
        self.conferir()
        self.pagina = 'Outra mudança'
        self.conferir()
        self.conferir()
        self.assertEqual(len(self.avisos), 3)
        self.assertNotIn('aviso', self.vigias.lista()[0])

    def test_pausa(self):
        self.vigias.adicionar(self.url)
        self.portao.ajustar('internet', True)
        self.vigias.buscar = lambda url: (500, '', '')
        for _ in range(4):
            self.conferir()
        self.assertEqual(self.vigias.lista()[0]['falhas'], 3)
        self.assertEqual(len(self.avisos), 1)

    def test_maximo(self):
        for i in range(12):
            self.vigias.adicionar(self.url+str(i))
        self.assertEqual(len(self.vigias.lista()), 10)
