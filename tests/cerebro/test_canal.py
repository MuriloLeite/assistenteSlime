import io
import json
import threading
import time
import unittest

import os

import _caminho  # noqa: F401
from canal import Canal
from nucleo import Nucleo


def canal(entrada: bytes):
    saida = io.BytesIO()
    return Canal(io.BytesIO(entrada), saida), saida


class TesteCanal(unittest.TestCase):
    def test_acento_e_emoji_vao_e_voltam(self):
        c, saida = canal('{"v":1,"tipo":"fala","texto":"reunião 🙈"}\n'.encode())
        msg = next(c.ler())
        self.assertEqual(msg['texto'], 'reunião 🙈')
        c.enviar('intencao', texto=msg['texto'])
        self.assertEqual(json.loads(saida.getvalue())['texto'], 'reunião 🙈')

    def test_invalida_e_gigante_sao_descartadas(self):
        lixo = b'isto nao e json\n' + b'[1,2]\n' + b'{"tipo":"fala","texto":"' + b'x' * 70000 + b'"}\n'
        c, _ = canal(lixo + b'{"tipo":"ola"}\n')
        self.assertEqual([m['tipo'] for m in c.ler()], ['ola'])

    def test_tipo_desconhecido_e_ignorado_e_fim_do_canal_encerra(self):
        c, _ = canal(b'{"tipo":"novidade"}\n{"tipo":"fala"}\n')
        visto = []
        n = Nucleo(c)
        n.registrar('fala', lambda m: visto.append(m['tipo']))
        fio = threading.Thread(target=n.rodar)
        fio.start()
        fio.join(2)
        self.assertFalse(fio.is_alive())
        self.assertEqual(visto, ['fala'])

    def test_pedido_lento_nao_impede_o_ajuste(self):
        c, saida = canal(b'{"tipo":"fala"}\n{"tipo":"ajuste","chave":"dormindo","valor":true}\n')
        n = Nucleo(c)
        ordem = []
        n.registrar('fala', lambda m: (time.sleep(0.5), ordem.append('fala')))
        n.ao_ajustar(lambda chave, valor: ordem.append(chave))
        n.rodar()
        self.assertEqual(ordem[0], 'dormindo')
        self.assertIn(b'"confirmado"', saida.getvalue())


if __name__ == '__main__':
    unittest.main()
