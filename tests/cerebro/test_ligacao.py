"""Toda mensagem que o PowerShell manda tem quem a receba no Python."""
import re
import unittest
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]


class Ligacao(unittest.TestCase):
    def test_cada_tipo_enviado_e_registrado(self):
        enviados = set()
        for arquivo in RAIZ.glob('slime*.ps1'):
            enviados |= set(re.findall(r"Send-Brain\s+@\{\s*tipo='(\w+)'", arquivo.read_text(encoding='utf-8-sig')))
        python = ''.join(a.read_text(encoding='utf-8') for a in (RAIZ / 'cerebro').glob('*.py'))
        recebidos = set(re.findall(r"registrar\('(\w+)'", python)) | set(re.findall(r"tipo == '(\w+)'", python))
        self.assertTrue(enviados)
        self.assertEqual(sorted(enviados - recebidos), [])


if __name__ == '__main__':
    unittest.main()
