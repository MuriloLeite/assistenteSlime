import datetime
import tempfile
import unittest
import _caminho
from banco import Banco
from portao import Portao
from clima import Clima


class TesteClima(unittest.TestCase):
    def setUp(self):
        pasta = tempfile.TemporaryDirectory()
        self.addCleanup(pasta.cleanup)
        self.banco = Banco(pasta.name)
        self.addCleanup(self.banco.fechar)
        self.portao = Portao(self.banco)
        self.agora = datetime.datetime(2026, 12, 25, tzinfo=datetime.timezone.utc)
        self.pedidos = []
        self.clima = Clima(self.banco, self.portao, self.buscar, lambda: self.agora)

    def buscar(self, url, dados):
        self.pedidos.append((url, dados))
        if 'geocoding' in url:
            return {'results': [{'latitude': -23, 'longitude': -46}]}
        return {'current': {'temperature_2m': 32, 'weather_code': 61}}

    def test_barreiras(self):
        self.assertIsNone(self.clima.consultar('São Paulo'))
        self.portao.ajustar('internet', True)
        self.assertIsNone(self.clima.consultar('cidade?senha=1234'))
        self.portao.dormir(True)
        self.assertIsNone(self.clima.consultar('São Paulo'))
        self.assertEqual(self.pedidos, [])

    def test_intervalo_e_reinicio(self):
        self.portao.ajustar('internet', True)
        item = self.clima.consultar('São Paulo')
        self.assertTrue(item['chuva'])
        self.assertEqual(item['temperatura'], 32)
        self.assertEqual(self.pedidos[0][1]['name'], 'São Paulo')
        self.assertEqual(set(self.pedidos[1][1]), {'latitude', 'longitude', 'current'})
        self.agora += datetime.timedelta(minutes=29)
        nova = Clima(self.banco, self.portao, self.buscar, lambda: self.agora)
        self.assertEqual(nova.consultar('São Paulo'), item)
        self.assertEqual(len(self.pedidos), 2)
        self.agora += datetime.timedelta(minutes=1)
        nova.consultar('São Paulo')
        self.assertEqual(len(self.pedidos), 3)

    def test_falha_e_expiracao(self):
        self.portao.ajustar('internet', True)
        item = self.clima.consultar('São Paulo')
        self.clima.buscar = lambda *args: (_ for _ in ()).throw(OSError())
        self.agora += datetime.timedelta(minutes=30)
        self.assertEqual(self.clima.consultar('São Paulo'), item)
        self.agora += datetime.timedelta(minutes=150)
        self.assertIsNone(self.clima.consultar('São Paulo'))
