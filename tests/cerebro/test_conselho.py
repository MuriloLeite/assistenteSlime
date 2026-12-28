import unittest
import tempfile

import _caminho
from banco import Banco
from claude import Claude, Resposta
from conselho import decidir
from energia import Energia
from falso import Falso, SDK, texto
from portao import Portao


class TesteConselho(unittest.TestCase):
    def test_orcamento_e_filtro_do_canal_real_com_sdk_falso(self):
        with tempfile.TemporaryDirectory() as pasta:
            banco = Banco(pasta)
            try:
                portao = Portao(banco)
                sdk = SDK()
                cliente = Claude(banco, Energia(banco, 5), portao, lambda: sdk)
                self.assertIn('desligado', decidir(cliente, 'A ou B?')['texto'])
                self.assertFalse(sdk.pedidos)
                portao.ajustar('claude', True)
                def criar(**pedido):
                    sdk.pedidos.append(pedido)
                    if len(sdk.pedidos) == 4:
                        sdk.resposta.content[0].text = '{"conclusao":"A","divergencia":"Prazo","mudaria":"Se B couber"}'
                    return sdk.resposta
                sdk.create = criar
                self.assertIn('vozes', decidir(cliente, 'A ou B? senha=teste123'))
                self.assertEqual(len(sdk.pedidos), 4)
                self.assertNotIn('teste123', str(sdk.pedidos))
                self.assertTrue(all(p['max_tokens'] == 1024 for p in sdk.pedidos))
                self.assertEqual(banco.executar("select count(*) from envios where tipo='decidir'").fetchone()[0], 4)
            finally:
                banco.fechar()

    def test_quatro_pedidos_independentes(self):
        c = Falso(texto('Risco de atraso.'), texto('Teste menor.'), texto('Há outra opção.'),
                  Resposta(dados=dict(conclusao='Teste primeiro.', divergencia='Prazo ou escopo.',
                                      mudaria='Se faltar tempo.')))
        r = decidir(c, 'Publico hoje?')
        self.assertEqual(len(c.pedidos), 4)
        for pedido, nome in zip(c.pedidos[:3], ('Cauteloso', 'Prático', 'Do contra')):
            self.assertIn(nome, pedido['sistema'])
            self.assertEqual(pedido['mensagens'], [{'role': 'user', 'content': 'Publico hoje?'}])
            self.assertFalse(pedido['ferramentas'])
        for frase in ('Risco de atraso.', 'Teste menor.', 'Há outra opção.'):
            self.assertIn(frase, str(c.pedidos[-1]['mensagens']))
        self.assertEqual(len(r['vozes']), 4)
        for frase in ('Teste primeiro.', 'Prazo ou escopo.', 'Se faltar tempo.'):
            self.assertIn(frase, r['texto'])

    def test_para_na_primeira_falha(self):
        c = Falso(texto('Risco.'), Resposta(falha='Sem saldo'))
        self.assertEqual(decidir(c, 'A ou B?'), {'texto': 'Sem saldo'})
        self.assertEqual(len(c.pedidos), 2)

    def test_descarta_sintese_incompleta(self):
        c = Falso(texto('A'), texto('B'), texto('C'), Resposta(dados={'conclusao': 'A'}))
        self.assertNotIn('vozes', decidir(c, 'A ou B?'))

    def test_sem_pergunta_ou_assunto_restrito(self):
        c = Falso()
        for pergunta in ('  ', 'Qual remédio tomar?', 'Comprar ações da bolsa?'):
            self.assertNotIn('vozes', decidir(c, pergunta))
        self.assertFalse(c.pedidos)
