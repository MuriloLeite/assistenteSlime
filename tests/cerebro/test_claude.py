import glob
import json
import os
import re
import tempfile
import unittest

import _caminho  # noqa: F401
import claude
from banco import Banco
from energia import Energia
from falso import SDK, Bloco, N
from portao import Portao

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')


class Erro(Exception):
    def __init__(self, status=None, msg=''):
        super().__init__(msg)
        self.status_code = status


class TesteClaude(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        self.banco = Banco(self.tmp.name)
        self.portao = Portao(self.banco)
        self.portao.ajustar('claude', True)

    def tearDown(self):
        self.banco.fechar()
        self.tmp.cleanup()

    def cliente(self, sdk, teto=5.0):
        return claude.Claude(self.banco, Energia(self.banco, teto), self.portao, lambda: sdk)

    def pedir(self, sdk, tipo='conversa', texto='oi', **kw):
        return self.cliente(sdk, **kw).pedir(tipo, 'sou o slime', [{'role': 'user', 'content': texto}])

    def test_pedido_certo_e_registrado(self):
        sdk = SDK()
        r = self.pedir(sdk)
        p = sdk.pedidos[0]
        self.assertEqual(p['model'], 'claude-haiku-5-5')
        self.assertEqual(p['thinking'], {'type': 'adaptive'})
        self.assertEqual(p['output_config'], {'effort': 'medium'})
        self.assertGreaterEqual(p['max_tokens'], 1024)
        self.assertEqual(r.texto, 'oi')
        self.assertIsNone(r.falha)
        linha = self.banco.executar('select modelo,tokens_entrada,tokens_saida,custo from envios').fetchone()
        self.assertEqual(linha[:3], ('claude-haiku-5-5', 100, 10))
        self.assertAlmostEqual(linha[3], (100 * 0.10 + 10 * 0.50) / 1e6)

    def test_dorme_e_chave_desligada_nao_saem(self):
        sdk = SDK()
        self.portao.dormir(True)
        self.assertTrue(self.pedir(sdk).falha)
        self.portao.dormir(False)
        self.portao.ajustar('claude', False)
        self.assertTrue(self.pedir(sdk).falha)
        self.assertEqual(sdk.pedidos, [])
        self.assertEqual(self.banco.executar('select count(*) from envios').fetchone()[0], 0)

    def test_triagem_exige_resumo(self):
        sdk = SDK()
        self.assertTrue(self.pedir(sdk, 'triagem').falha)
        self.portao.ajustar('privacidade', 'resumo')
        self.assertIsNone(self.pedir(sdk, 'triagem').falha)

    def test_reserva_conta_o_texto_das_paginas_pesquisadas(self):
        c = claude.Claude(self.banco, Energia(self.banco, 50.0), self.portao, None)
        base = dict(max_tokens=10, messages=[])
        ferramentas = [{'name': 'web_search', 'max_uses': 3},
                       {'name': 'web_fetch', 'max_uses': 1, 'max_content_tokens': 3000}]
        sem = c._reservar('pesquisa', base).estimativa
        com = c._reservar('pesquisa', dict(base, tools=ferramentas)).estimativa
        self.assertGreater(com - sem, 3*0.01 + 63000*0.10/1e6)

    def test_segredo_e_trocado_no_envio_e_no_registro(self):
        sdk = SDK()
        self.pedir(sdk, texto='minha senha=abacaxi123')
        corpo = self.banco.executar('select corpo from envios').fetchone()[0]
        for s in (corpo, json.dumps(sdk.pedidos[0], ensure_ascii=False)):
            self.assertIn('[removido]', s)
            self.assertNotIn('abacaxi', s)

    def test_teto_corta_sem_enviar(self):
        sdk = SDK()
        r = self.pedir(sdk, teto=0.001)
        self.assertTrue(r.falha)
        self.assertEqual(sdk.pedidos, [])

    def test_gigante_e_recusado_antes(self):
        sdk = SDK()
        self.assertTrue(self.pedir(sdk, texto='a ' * 200000).falha)
        self.assertEqual(sdk.pedidos, [])

    def test_cada_falha_vira_frase_sem_erro_tecnico(self):
        conexao = type('APIConnectionError', (Exception,), {})()
        resposta = lambda stop: N(content=[Bloco(type='text', text='meia')], stop_reason=stop,
                                  usage=N(input_tokens=1, output_tokens=1, cache_read_input_tokens=0, cache_creation_input_tokens=0))
        casos = [SDK(erro=conexao), SDK(erro=Erro(401)), SDK(erro=Erro(400, 'credit balance is too low')),
                 SDK(erro=Erro(429)), SDK(erro=Erro(500)), SDK(erro=ValueError('json')),
                 SDK(resposta('refusal')), SDK(resposta('max_tokens'))]
        frases = []
        for sdk in casos:
            r = self.pedir(sdk)
            self.assertTrue(r.falha)
            self.assertEqual((r.texto, r.conteudo), ('', []))
            self.assertIsNone(re.search(r'Error|Exception|[45]\d\d|Traceback', r.falha), r.falha)
            frases.append(r.falha)
        self.assertGreaterEqual(len(set(frases)), 6)

    def test_so_o_haiku_aparece_no_codigo(self):
        for f in glob.glob(os.path.join(RAIZ, 'cerebro', '*.*')) + glob.glob(os.path.join(RAIZ, 'slime*.ps1')):
            with open(f, encoding='utf-8-sig', errors='ignore') as h:
                nomes = set(re.findall(r'claude-(?:opus|sonnet|haiku|fable)[\w-]*', h.read()))
            self.assertLessEqual(nomes, {'claude-haiku-5-5'}, f)


if __name__ == '__main__':
    unittest.main()
