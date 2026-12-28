import json
import tempfile
import unittest

import _caminho  # noqa: F401
from banco import Banco
from claude import Claude, Resposta
from energia import Energia
from falso import Falso, SDK
from portao import Portao
from trabalho import Trabalho


class TesteTrabalho(unittest.TestCase):
    def setUp(self):
        pasta = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        self.addCleanup(pasta.cleanup)
        self.banco = Banco(pasta.name)
        self.addCleanup(self.banco.fechar)
        self.portao = Portao(self.banco)
        self.claude = Falso()
        self.trabalho = Trabalho(self.claude, self.portao)
        self.itens = [{'texto': 'Revisar reunião', 'prioridade': 'Alta', 'previsto': 45, 'gasto': 5},
                      {'texto': 'Escrever roteiro', 'prioridade': 'Normal', 'previsto': 20, 'gasto': 0}]

    def ligar(self):
        self.portao.ajustar('claude', True)
        self.portao.ajustar('privacidade', 'aberto')

    def test_nao_envia_tarefas_sem_permissao(self):
        for chave, valor in (('privacidade', 'fechado'), ('privacidade', 'resumo'),
                             ('claude', False), ('dormindo', True), ('escondido', True)):
            self.ligar()
            self.portao.ajustar(chave, valor)
            self.assertIn('falha', self.trabalho.sugerir(self.itens))
            self.assertIn('falha', self.trabalho.dividir(self.itens[0]))
        self.assertFalse(self.claude.pedidos)

    def test_divide_so_a_escolhida_e_devolve_apenas_proposta(self):
        self.ligar()
        self.claude.respostas.append(Resposta(dados={'passos': ['Rever pauta', 'Enviar pauta']}))
        self.assertEqual(self.trabalho.dividir(self.itens[0]), {'passos': ['Rever pauta', 'Enviar pauta']})
        pedido = self.claude.pedidos[0]
        self.assertNotIn('roteiro', str(pedido))
        self.assertIn('Revisar reunião', str(pedido))
        self.assertFalse(pedido['ferramentas'])
        self.assertEqual(len(self.itens), 2)

    def test_sugere_exatamente_uma_da_lista(self):
        self.ligar()
        for escolha in (0, 3, -1, True, '1', [1, 2]):
            self.claude.respostas.append(Resposta(dados={'numero': escolha, 'motivo': 'cabe agora'}))
            self.assertIn('falha', self.trabalho.sugerir(self.itens))
        self.claude.respostas.append(Resposta(dados={'numero': 2, 'motivo': 'Cabe no intervalo.'}))
        self.assertEqual(self.trabalho.sugerir(self.itens), {'numero': 2, 'motivo': 'Cabe no intervalo.'})

    def test_recusa_lista_invalida_e_falha_sem_rede(self):
        self.ligar()
        self.assertIn('falha', self.trabalho.sugerir([]))
        self.assertFalse(self.claude.pedidos)
        for passos in ([], ['só um'], ['x', '  '], ['a', 'A'], ['a', 'b\ncomando'], ['a', 'b'*401], [2, 3]):
            self.claude.respostas.append(Resposta(dados={'passos': passos}))
            self.assertIn('falha', self.trabalho.dividir(self.itens[0]))
        self.claude.respostas.append(Resposta(falha='Sem rede'))
        self.assertEqual(self.trabalho.sugerir(self.itens), {'falha': 'Sem rede'})

    def test_portao_e_filtro_tambem_na_saida_real_com_sdk_falso(self):
        sdk = SDK()
        sdk.resposta.content[0].text = json.dumps({'passos': ['Testar', 'Publicar']})
        self.ligar()
        cliente = Claude(self.banco, Energia(self.banco, 5), self.portao, lambda: sdk)
        self.trabalho.claude = cliente
        segredo = 'sk-ant-' + 'z'*40
        self.assertIn('passos', self.trabalho.dividir(dict(self.itens[0], texto=segredo, extra='oculto')))
        self.assertNotIn(segredo, str(sdk.pedidos))
        self.assertNotIn('oculto', str(sdk.pedidos))
        self.portao.ajustar('privacidade', 'resumo')
        self.assertTrue(cliente.pedir('trabalho', 's', []).falha)
        self.assertEqual(len(sdk.pedidos), 1)
