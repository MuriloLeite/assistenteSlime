import datetime
import json
import tempfile
import unittest

import _caminho  # noqa: F401
from banco import Banco
from claude import Claude, Resposta
from energia import Energia
from falso import Falso, SDK
from opiniao import Opiniao
from portao import Portao


def previsao(**mudancas):
    return dict(tese='A entrega cabe até sexta.', motivo='O teste já existe.', certeza=85,
                faria='Rodaria a suíte hoje.', assunto='código', como_conferir='A entrega saiu?',
                conferir_em='2026-05-02 10:00', permitido=True) | mudancas


class TesteOpiniao(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        self.addCleanup(self.tmp.cleanup)
        self.banco = Banco(self.tmp.name)
        self.addCleanup(self.banco.fechar)
        self.agora = datetime.datetime(2026, 5, 1, 10, tzinfo=datetime.timezone.utc)
        self.portao = Portao(self.banco)
        self.portao.ajustar('claude', True)
        self.portao.ajustar('opinioes', True)
        self.portao.ajustar('privacidade', 'aberto')
        self.claude = Falso()
        self.op = Opiniao(self.claude, self.banco, self.portao, lambda: self.agora)

    def pedir(self, **mudancas):
        self.claude.respostas.append(Resposta(dados=previsao(**mudancas)))
        return self.op.formar('Termino até sexta?', {})

    def test_rejeita_resposta_incompleta_e_invalida(self):
        for chave in ('tese', 'motivo', 'faria', 'certeza', 'como_conferir', 'conferir_em'):
            dados = previsao()
            del dados[chave]
            self.claude.respostas.append(Resposta(dados=dados))
            self.assertIn('falha', self.op.formar('Entrego?', {}))
        for campo in (dict(certeza=True), dict(certeza=101), dict(certeza=-1),
                      dict(faria='  '), dict(conferir_em='ontem'), dict(conferir_em='2000-01-01 12:00')):
            self.assertIn('falha', self.pedir(**campo))
        self.assertEqual(self.op.placar()['total'], 0)

    def test_recusa_local_e_recusa_do_modelo(self):
        for texto in ('Qual remédio tomar?', 'Devo processar o cliente?', 'Compro ações da bolsa?'):
            self.assertIn('profissional', self.op.formar(texto, {})['falha'])
        self.assertEqual(self.claude.pedidos, [])
        self.assertIn('profissional', self.pedir(permitido=False)['falha'])
        self.assertIn('profissional', self.pedir(faria='Aplique em bitcoin.')['falha'])
        self.assertEqual(self.op.placar()['total'], 0)

    def test_limites_antes_do_envio_e_reinicio(self):
        contexto = {'espontanea': True, 'tarefa': 'Rever o relatório'}
        for campo in ('foco', 'reuniao', 'digitando', 'silencio'):
            self.assertIn('falha', self.op.formar('Vale fazer?', contexto | {campo: True}))
        self.portao.ajustar('privacidade', 'fechado')
        self.assertIn('falha', self.op.formar('Vale fazer?', contexto))
        self.assertFalse(self.claude.pedidos)
        self.pedir()
        self.assertNotIn('relatório', str(self.claude.pedidos))
        self.portao.ajustar('privacidade', 'aberto')
        self.claude.respostas.extend(Resposta(dados=previsao()) for _ in range(3))
        for _ in range(3):
            self.assertIn('id', self.op.formar('Vale fazer?', contexto))
        nova = Opiniao(self.claude, self.banco, self.portao, lambda: self.agora)
        self.assertIn('falha', nova.formar('Vale fazer?', contexto))
        self.assertEqual(len(self.claude.pedidos), 4)
        self.assertIn('id', self.pedir())
        self.agora += datetime.timedelta(days=1)
        self.claude.respostas.append(Resposta(dados=previsao(conferir_em='2026-05-05 10:00')))
        self.assertIn('id', nova.formar('Vale fazer?', contexto))
        self.assertEqual(self.claude.pedidos[-1]['tipo'], 'opiniao_espontanea')

    def test_placar_utilidade_e_acerto_sao_independentes(self):
        r = self.pedir()
        self.assertTrue(self.op.avaliar(r['id'], False))
        self.assertEqual(self.op.vencidas(), [])
        self.assertFalse(self.op.conferir(r['id'], True))
        self.agora += datetime.timedelta(days=2)
        self.assertEqual(self.op.vencidas()[0]['id'], r['id'])
        self.assertTrue(self.op.conferir(r['id'], True))
        self.assertFalse(self.op.conferir(r['id'], False))
        self.assertEqual(self.op.vencidas(), [])
        self.assertEqual(self.op.placar()['irritantes'], 1)
        self.assertEqual(self.op.placar()['acertos'], 1)

    def test_canal_local_prazo_e_placar_sem_rede(self):
        recebidas = []

        def enviar(tipo, **campos):
            recebidas.append(dict(tipo=tipo, **campos))

        self.claude.respostas.append(Resposta(dados=previsao()))
        self.op.receber(dict(acao='pedir', id='f1', texto='Termino?'), enviar)
        self.assertEqual(recebidas[0]['origem'], 'pedido')
        id = recebidas[0]['itens'][0]['id']
        self.assertFalse(recebidas[-1]['ligado'])
        self.portao.ajustar('claude', False)
        self.agora += datetime.timedelta(days=2)
        self.op.receber(dict(acao='vencidas'), enviar)
        self.assertEqual(recebidas[-1]['origem'], 'prazo')
        self.op.receber(dict(acao='mostrei', id=id), enviar)
        self.assertFalse(self.op.vencidas())
        self.op.receber(dict(acao='resultado', id=id, valor=False), enviar)
        self.op.receber(dict(acao='util', id=id, valor=True), enviar)
        self.op.receber(dict(acao='placar'), enviar)
        self.assertEqual(recebidas[-1]['conferidas'], 1)
        self.assertEqual(recebidas[-1]['itens'][0]['resultado'], 'errou')
        self.assertEqual(recebidas[-1]['uteis'], 1)
        self.assertEqual(len(self.claude.pedidos), 1)

    def test_contrato_da_api_e_privacidade(self):
        sdk = SDK()
        sdk.resposta.content[0].text = json.dumps(previsao())
        self.op.claude = Claude(self.banco, Energia(self.banco, 5), self.portao, lambda: sdk)
        self.portao.ajustar('privacidade', 'fechado')
        self.assertIn('id', self.op.formar('Como planejar?', {'tarefa': 'privada'}))
        self.assertNotIn('privada', str(sdk.pedidos[0]['messages']))
        self.assertEqual(sdk.pedidos[0]['output_config']['format']['type'], 'json_schema')
        self.portao.ajustar('privacidade', 'aberto')
        self.portao.ajustar('opinioes', False)
        self.assertIn('falha', self.op.formar('Teste', {'espontanea': True, 'tarefa': 'privada'}))
        self.assertTrue(self.op.claude.pedir('opiniao_espontanea', 's', []).falha)
        self.assertEqual(len(sdk.pedidos), 1)

    def test_placar_paginado_e_falha_do_claude(self):
        self.claude.respostas.append(Resposta(falha='Sem rede'))
        self.assertEqual(self.op.formar('Termino?', {}), {'falha': 'Sem rede'})
        ids = [self.pedir()['id'] for _ in range(12)]
        self.assertEqual(self.op.placar()['total'], 12)
        self.assertEqual([r['id'] for r in self.op.placar(2)['itens']], ids[1::-1])

    def test_corrige_somente_apos_dez_resultados_do_mesmo_assunto(self):
        ids = [self.pedir()['id'] for _ in range(10)]
        self.agora += datetime.timedelta(days=2)
        for i in range(9):
            self.op.conferir(ids[i], i < 6)
        prazo = '2026-05-05 13:00'
        self.assertEqual(self.pedir(conferir_em=prazo)['certeza'], 85)
        self.op.conferir(ids[9], False)
        self.assertEqual(self.pedir(conferir_em=prazo)['certeza'], 60)
        self.assertEqual(self.pedir(assunto='agenda', conferir_em=prazo)['certeza'], 85)
        self.assertEqual(self.op.calibracao()[0]['total'], 10)
