import datetime
import tempfile
import threading
import unittest

import _caminho  # noqa: F401
from banco import Banco
from energia import Energia


class TesteEnergia(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        self.banco = Banco(self.tmp.name)
        self.agora = datetime.datetime(2026, 3, 10, 12, tzinfo=datetime.timezone.utc)

    def tearDown(self):
        self.banco.fechar()
        self.tmp.cleanup()

    def energia(self, teto=3.0):
        return Energia(self.banco, teto, lambda: self.agora)

    def test_no_teto_a_proxima_nao_sai(self):
        e = self.energia()                      # porção 0,10; acumula até 0,30
        self.assertIsNotNone(e.reservar('conversa', 0.08))
        self.assertIsNone(e.reservar('conversa', 0.08))
        self.assertLess(e.nivel(), 0.25)

    def test_acerto_devolve_a_diferenca(self):
        e = self.energia()
        r = e.reservar('conversa', 0.09)
        e.acertar(r, 0.001)
        self.assertIsNotNone(e.reservar('conversa', 0.09))

    def test_acumula_ate_3_dias(self):
        e = self.energia()
        e.acertar(e.reservar('conversa', 0.01), 0.01)
        self.agora += datetime.timedelta(days=9)
        self.assertIsNotNone(e.reservar('conversa', 0.29))
        self.assertIsNone(e.reservar('conversa', 0.05))

    def test_metade_do_mes_e_sua(self):
        e = self.energia()                      # teto 3: a metade dele é 1,50
        e.acertar(e.reservar('noite', 0.01), 1.5)
        self.agora += datetime.timedelta(days=20)
        self.assertIsNone(e.reservar('noite', 0.01))
        self.assertIsNotNone(e.reservar('conversa', 0.01))

    def test_duas_ao_mesmo_tempo_nao_passam_juntas(self):
        e = self.energia()
        ok = []
        fios = [threading.Thread(target=lambda: ok.append(e.reservar('conversa', 0.08))) for _ in range(8)]
        [f.start() for f in fios]
        [f.join() for f in fios]
        self.assertEqual(sum(r is not None for r in ok), 1)

    def test_queda_no_meio_fica_como_gasta_e_relogio_atrasado_nao_devolve(self):
        self.energia().reservar('conversa', 0.1)
        self.assertEqual(self.energia().nivel(), 0.0)
        self.agora -= datetime.timedelta(days=5)
        self.assertEqual(self.energia().nivel(), 0.0)

    def test_virada_de_mes(self):
        e = self.energia(0.3)
        e.acertar(e.reservar('conversa', 0.005), 0.3)
        self.assertIsNone(e.reservar('conversa', 0.001))
        self.agora = datetime.datetime(2026, 4, 1, 1, tzinfo=datetime.timezone.utc)
        self.assertIsNotNone(e.reservar('conversa', 0.005))


if __name__ == '__main__':
    unittest.main()
