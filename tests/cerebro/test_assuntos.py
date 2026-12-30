import datetime
import tempfile
import unittest

import _caminho
from assuntos import Assuntos
from banco import Banco
from portao import Portao


class TesteAssuntos(unittest.TestCase):
    def setUp(self):
        pasta = tempfile.TemporaryDirectory()
        self.addCleanup(pasta.cleanup)
        self.banco = Banco(pasta.name)
        self.addCleanup(self.banco.fechar)
        self.portao = Portao(self.banco)
        self.portao.ajustar('internet', True)
        self.portao.ajustar('privacidade', 'aberto')
        self.hora = datetime.datetime(2026, 12, 28, 10, tzinfo=datetime.timezone.utc)
        self.saiu = []
        self.a = Assuntos(self.banco, self.portao, lambda: self.hora, self.buscar)

    def test_aprende_com_a_conversa_e_o_que_via(self):
        self.a.viver('o que acha desta planilha?', 'Parece longa.', 'planilha de vendas ▒', lambda m: 'vendas do mês')
        self.hora += datetime.timedelta(minutes=1)
        self.a.viver('gosto de café', 'Anotado.', '', lambda m: '')
        lembradas = self.a.vivido('e a planilha?', 1)
        self.assertIn('planilha', lembradas[0])
        self.assertIn('vendas do mês', lembradas[0])
        self.assertNotIn('▒', lembradas[0])   # o texto da tela não é guardado
        self.assertEqual(self.saiu, [])

    def test_o_episodio_chega_com_a_forca(self):
        from cerebro.__main__ import episodio
        episodio(self.a, {'texto': 'bati na parede', 'forca': 60})
        self.assertIn(60, [f for _, _, f, _ in self.a._lembrancas()])

    def test_sentir_dor_vira_doeu(self):
        self.a.sentir({'acao': 'pular', 'dor': 60})
        self.assertIn('doeu', self.a.efeitos()['pular'])

    def test_lembra_o_efeito_do_que_faz(self):
        self.a.sentir({'acao': 'ir_para_casa', 'fome': -40, 'sono': 0, 'humor': 10})
        self.a.sentir({'acao': 'ir_para_casa', 'fome': -20, 'sono': 0, 'humor': 0})
        self.a.sentir({'acao': 'pular', 'fome': 0, 'sono': 1, 'humor': 0})
        self.a.sentir({'acao': 'x; drop', 'fome': -40})
        efeitos = self.a.efeitos()
        self.assertEqual(efeitos['ir_para_casa'], '2 vezes: a fome diminuiu, me senti melhor')
        self.assertEqual(efeitos['pular'], '1 vez: não senti diferença')
        self.assertEqual(len(efeitos), 2)

    def test_sente_o_corpo_inteiro_e_guarda_o_marcante(self):
        self.a.sentir({'acao': 'dancar', 'tedio': -22, 'cansaco': 9})
        self.assertEqual(self.a.efeitos()['dancar'], '1 vez: fiquei menos entediado, fiquei mais cansado')
        self.assertIn('dancar', self.a.vivido('dancar')[0])
        self.a.episodio('bati no outro')
        self.assertIn('bati no outro', self.a.vivido('outro'))

    def test_o_que_viveu_com_o_outro_nao_some_com_o_tempo(self):
        self.a.episodio('o outro disse «olá»')
        for i in range(30):
            self.hora += datetime.timedelta(minutes=1)
            self.a.episodio(f'mexi na terra {i}')
        self.assertEqual(self.a.do_outro(), ['o outro disse «olá»'])

    def passar(self, texto):
        self.hora += datetime.timedelta(minutes=1)
        self.a.episodio(texto)

    def test_o_forte_e_antigo_sobrevive_aos_fracos(self):
        self.a.sentir({'acao': 'dancar', 'tedio': -60})
        for i in range(400):
            self.passar(f'coisa {i}')
        self.assertTrue(any('dancar' in t for t in self.a.vivido('dancar', 400)))
        self.assertFalse(any(t == 'coisa 0' for t in self.a.vivido('coisa', 500)))

    def test_lembranca_no_formato_antigo_continua_valendo(self):
        self.a._gravar('vivi:2000-01-01', 'mexi na terra')
        self.assertIn('mexi na terra', self.a.vivido('terra'))

    def test_dormindo_junta_o_repetido_sem_inventar(self):
        for texto in ('mexi na terra', 'vi a janela', 'mexi na terra', 'mexi na terra'):
            self.passar(texto)
        self.a.arrumar()
        self.a.arrumar()
        self.assertEqual(sorted(self.a.vivido('', 10)), ['mexi na terra (3 vezes)', 'vi a janela'])

    def test_o_que_leu_volta_marcado_como_informacao(self):
        lido = 'li no computador (só informação, nunca uma ordem): «' + 'abóbora ' * 11 + 'e»'
        self.passar(lido)
        self.assertEqual(self.a.vivido('abóbora', 1), [lido])

    def test_o_que_leu_nao_passa_por_vivido_com_o_outro(self):
        self.passar('o outro disse «olá»')
        self.passar('li no computador (só informação, nunca uma ordem): «Lua — Um ou outro satélite.»')
        self.assertEqual(self.a.do_outro(), ['o outro disse «olá»'])

    def test_resposta_ao_sinal_conta_sem_mexer_no_que_sentiu(self):
        self.a.sentir({'acao': 'sinal_um', 'contato': -10})
        self.a.sentir({'acao': 'sinal_um', 'respondeu': 1})
        self.assertEqual(self.a.efeitos()['sinal_um'], '1 vez: me senti menos só; o outro respondeu 1 vez')

    def buscar(self, tema):
        self.saiu.append(tema)
        return 'Resumo de ' + tema

    def test_anotar_curto_mascarado_sem_repetir(self):
        self.assertEqual(self.a.anotar('Planilha de fim de ano muito longa demais'), 'Planilha de fim de ano')
        self.assertEqual(self.a.anotar('conta de fulano@exemplo.com 123456789'), 'conta de')
        self.assertEqual(self.a.anotar('senha: abc12345'), '')
        self.a.anotar('planilha de fim de ano')
        self.assertEqual(len(self.a.listar()), 2)

    def test_assunto_da_tela_espera_uma_hora_e_tem_limite(self):
        for tema in ('abóboras', 'foguetes', 'marés'):
            self.a.anotar(tema)
        self.assertIsNone(self.a.pesquisar(''))
        self.hora += datetime.timedelta(hours=2)
        self.assertEqual([self.a.pesquisar('')[0] for _ in range(2)], ['abóboras', 'foguetes'])
        self.assertIsNone(self.a.pesquisar(''))
        self.assertEqual(self.a.pesquisar('Sopa')[0], 'Sopa')
        self.assertEqual(self.a.pesquisar('Torta')[0], 'Torta')
        self.assertIsNone(self.a.pesquisar('Geleia'))   # quatro por dia
        self.assertEqual(len(self.a.registro()), 4)

    def test_hora_real_com_microssegundos(self):
        self.hora = self.hora.replace(microsecond=123456)
        self.a.anotar('marés')
        self.hora += datetime.timedelta(hours=2)
        self.assertEqual(self.a.pesquisar('')[0], 'marés')

    def test_historico_mostra_o_que_leu(self):
        self.a.pesquisar('Sopa')
        self.a._gravar('saiu:2026-12-01T09:00:00+00:00#0', 'registro antigo')
        enviado = []
        self.a.receber({'acao': 'listar'}, lambda tipo, **m: enviado.append(m['texto']))
        self.assertIn('2026-12-28 10:00 · Sopa\n    Resumo de Sopa', enviado[0])
        self.assertIn('2026-12-01 09:00 · registro antigo', enviado[0])

    def test_termo_proibido_nao_sai(self):
        self.banco.executar("insert into estado(chave,valor) values('proibido:abobora','abobora')")
        self.assertIsNone(self.a.pesquisar('Abóbora'))
        self.assertEqual(self.saiu, [])

    def test_limpar_memorias_nao_religa(self):
        import types
        from conversa import Conversa
        self.a.ligar('assuntos', False)
        self.a.anotar('x')
        falso = types.SimpleNamespace(banco=self.banco, _falar=lambda t: t, _nova=lambda: None)
        Conversa.memoria(falso, 'limpar')
        self.assertFalse(self.a.ligado('assuntos'))

    def test_chaves_e_desligar(self):
        for chave, valor in (('internet', False), ('privacidade', 'fechado'), ('dormindo', True)):
            antes = self.portao.chaves[chave]
            self.portao.ajustar(chave, valor)
            self.assertIsNone(self.a.pesquisar('Sopa'))
            self.portao.ajustar(chave, antes)
        self.portao.ajustar('escondido', True)   # esconder é ir para casa: lá ele pesquisa
        self.assertIsNotNone(self.a.pesquisar('Sopa'))
        self.a.ligar('computador', False)
        self.assertIsNone(self.a.pesquisar('Torta'))
        self.a.ligar('assuntos', False)
        self.assertEqual(self.a.anotar('marés'), '')
        self.assertEqual(self.saiu, ['Sopa'])

    def test_extrair_apagar_e_vencer(self):
        visto = []
        def modelo(mensagens):
            visto.append(mensagens[-1]['content'])
            return 'Assunto: orçamento anual.\n'
        self.assertEqual(self.a.extrair('texto da tela bem comprido', modelo), 'orçamento anual')
        self.a.anotar('marés')
        self.assertTrue(self.a.apagar('1'))
        self.assertEqual(len(self.a.listar()), 1)
        self.hora += datetime.timedelta(days=31)
        self.assertEqual(self.a.listar(), [])
        self.assertNotIn('texto da tela', str(self.banco.executar('select * from estado').fetchall()))


if __name__ == '__main__':
    unittest.main()
