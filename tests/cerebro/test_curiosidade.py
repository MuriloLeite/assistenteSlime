import datetime
import tempfile
import unittest
from unittest.mock import Mock

import _caminho
from banco import Banco
from portao import Portao
from projetos import Projetos


class TesteCuriosidade(unittest.TestCase):
    def setUp(self):
        pasta = tempfile.TemporaryDirectory()
        self.addCleanup(pasta.cleanup)
        self.banco = Banco(pasta.name)
        self.addCleanup(self.banco.fechar)
        self.portao = Portao(self.banco)
        self.portao.ajustar('projetos', True)
        self.dia = datetime.date(2026, 12, 27)
        self.projetos = Projetos(self.banco, self.portao, lambda: self.dia)
        self.c = self.projetos.curiosidade
        self.enviar = Mock()

    def observar(self, alvo, resultados, esperado=.2, divergencia=.08):
        for atual in resultados:
            self.c.observar(dict(alvo=alvo, previsto=esperado, observado=atual, discordancia=divergencia))

    def avancar(self):
        self.projetos.avancar(0, self.enviar)

    def test_mesma_discordancia_perguntas_distintas_escolha_com_mais_evidencia(self):
        self.observar('retorno', [0, 1, 0], .5)
        self.observar('salto', [.7, .7, .7])
        self.avancar()
        self.assertEqual(self.c._projeto('salto')[1], 'ativo')
        self.assertIsNone(self.c._projeto('retorno'))
        self.assertIn('pular', self.c.explicar())
        self.assertIn('20.0%', self.c.explicar())
        self.assertIn('70.0%', self.c.explicar())
        self.observar('salto', [.2, 1, .2])
        self.assertTrue(self.c._ler('salto')['rebaixado'])
        self.avancar()
        self.assertIn('digitação', self.c.explicar())
        self.assertIn('Reduzi', self.c.explicar())
        self.observar('salto', [.2, 1, .2] * 20)
        self.assertEqual(self.c._projeto('salto')[1], 'inconclusivo')
        self.assertEqual(self.c._ler('salto')['testes'], 6)
        self.assertEqual(self.c._projeto('retorno')[1], 'ativo')
        self.avancar()
        self.assertEqual(self.banco.executar('select count(*) from projetos').fetchone()[0], 2)

    def test_erros_posteriores_sao_separados_da_amostra_inicial(self):
        self.observar('salto', [.5, .6])
        self.avancar()
        self.assertFalse(self.c._projeto('salto'))
        self.observar('salto', [.7])
        self.avancar()
        self.observar('salto', [.6]*3, divergencia=0)
        recarga = Projetos(self.banco, self.portao, lambda: self.dia)
        self.assertEqual(self.c.explicar(), recarga.curiosidade.explicar())
        self.assertEqual(self.c._ler('salto')['testes'], 3)
        self.observar('salto', [.6]*3)
        self.assertEqual(self.c._projeto('salto')[1], 'concluído')
        self.assertIn('simulação', self.c.explicar())
        self.assertAlmostEqual(self.c._ler('salto')['depois'], 0)
        self.projetos.receber({'acao':'listar'}, self.enviar)
        self.assertIn('pular', self.enviar.call_args.kwargs['texto'])
        self.projetos.receber({'acao':'curiosidade'}, self.enviar)
        self.assertEqual(self.enviar.call_args.kwargs['texto'], self.c.explicar())
        self.assertFalse(self.banco.executar("select 1 from projetos where objetivo like '%?'").fetchone())

    def test_veto_sobrevive_e_resposta_manual_nao_conta_como_prova(self):
        self.observar('retorno', [1]*3)
        self.avancar()
        numero = self.c._projeto('retorno')[0]
        self.projetos.receber(dict(acao='responder', id=numero, texto='sim'), self.enviar)
        self.assertEqual(self.c._projeto('retorno')[1], 'ativo')
        self.projetos.receber(dict(acao='veto', id=numero), self.enviar)
        self.c = Projetos(self.banco, self.portao, lambda: self.dia).curiosidade
        self.observar('retorno', [1]*15)
        self.assertEqual(self.c._projeto('retorno')[1], 'vetado')
        self.assertEqual(self.c._ler('retorno')['testes'], 0)

    def test_recusa_sinais_invalidos_e_respeita_permissoes(self):
        for chave, bloqueio in [('projetos', False), ('dormindo', True), ('escondido', True)]:
            self.portao.ajustar(chave, bloqueio)
            self.observar('salto', [.9]*3)
            self.portao.ajustar(chave, not bloqueio)
        self.observar('salto', [float('nan'), -1, True, 'texto', None, 1.2])
        self.observar('salto', [.5]*3, divergencia=.01)
        self.observar('retorno', [.1]*3)
        self.observar('janela privada', [1]*3)
        self.assertFalse(self.c._ler('salto'))
        self.assertFalse(self.c._ler('retorno'))
        self.observar('salto', [.5]*3)
        self.portao.ajustar('projetos', False)
        self.avancar()
        self.assertIsNone(self.c._projeto('salto'))
        self.portao.ajustar('projetos', True)
        self.avancar()
        self.portao.ajustar('projetos', False)
        self.observar('salto', [.5]*6)
        self.assertEqual(self.c._ler('salto')['testes'], 0)

    def test_um_erro_grande_nao_e_escondido_pela_media(self):
        self.observar('salto', [.7]*3)
        self.avancar()
        self.observar('salto', [.7]*5 + [.2])
        dados = self.c._ler('salto')
        self.assertLess(dados['depois'], dados['antes'])
        self.assertEqual(dados['acertos'], 5)
        self.assertEqual(self.c._projeto('salto')[1], 'inconclusivo')
        self.assertIn('5 de 6', self.c.explicar())

    def test_limite_validade_e_encerramento(self):
        self.projetos.propor(['Qual?', 'Como?', 'Onde?'])
        self.observar('salto', [.7]*3)
        self.avancar()
        self.assertIsNone(self.c._projeto('salto'))
        self.dia += datetime.timedelta(days=15)
        self.avancar()
        self.assertIsNone(self.c._projeto('salto'))
        self.observar('salto', [.7]*3)
        self.avancar()
        self.dia += datetime.timedelta(days=15)
        self.avancar()
        self.assertEqual(self.c._projeto('salto')[1], 'inconclusivo')
        self.assertIn('inconclusivo', self.c.explicar())

    def test_energia_e_memoria_generica_nao_decidem_uma_medida_local(self):
        self.observar('salto', [.65]*3)
        self.avancar()
        self.projetos.propor(['Como resolver outra coisa?'])
        self.projetos.avancar(1, self.enviar)
        avancou = self.banco.executar('select objetivo from projetos where avancou_em is not null').fetchone()
        self.assertEqual(avancou[0], 'Como resolver outra coisa?')
        self.assertEqual(self.c._ler('salto')['testes'], 0)
        self.assertEqual(self.c._projeto('salto')[1], 'ativo')

    def test_prioriza_o_retorno_e_descarta_medidas_brutas(self):
        self.observar('retorno', [1, 1, 1], .2)
        self.observar('salto', [.1, .9, .3], .4)
        self.avancar()
        self.assertIsNone(self.c._projeto('salto'))
        self.assertIn('digitação', self.c.explicar())
        self.c.observar(dict(alvo='retorno', previsto=.123456, observado=1,
                              discordancia=.07, titulo='título privado', tecla='conteúdo privado'))
        self.assertEqual(self.c._ler('retorno')['testes'], 1)
        self.assertNotIn('privado', str(self.c._ler('retorno')))
        self.assertNotIn('0.123456', str(self.c._ler('retorno')))
