import datetime
import json
import tempfile
import unittest
from unittest.mock import patch

import _caminho  # noqa: F401
from banco import Banco
from claude import Resposta
from conversa import Conversa
from falso import Falso, ferramenta, texto
from fatos import Fatos
from portao import Portao


class TesteConversa(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        self.banco = Banco(self.tmp.name)
        self.portao = Portao(self.banco)
        self.fatos = Fatos(self.banco)
        self.enviados = []
        self.agora = datetime.datetime(2026, 3, 1, 10, tzinfo=datetime.timezone.utc)

    def tearDown(self):
        self.banco.fechar()
        self.tmp.cleanup()

    def conversa(self, *respostas):
        self.claude = Falso(*respostas)
        return Conversa(self.claude, self.fatos, self.banco, self.portao,
                        lambda tipo, **c: self.enviados.append((tipo, c)), lambda: self.agora)

    def ditas(self):
        return [c['texto'] for t, c in self.enviados if t == 'intencao' and c['quer'] == 'responder']

    def test_local_memoria_corrigida_e_sem_inventar(self):
        c = self.conversa()
        c.responder(1, 'Lembre que meu carro é azul', 'local', {})
        with patch('local.conversar', return_value='{"ids":[1]}'):
            c.responder(2, 'Qual a cor do meu veículo?', 'local', {})
        self.assertEqual(self.ditas()[-1], 'meu carro é azul')
        c.responder(3, 'Como você sabe?', 'local', {})
        self.assertIn('Você me contou', self.ditas()[-1])
        c.memoria('errado')
        c.responder(4, 'meu carro é verde', 'local', {})
        with patch('local.conversar', return_value='{"ids":[2]}'):
            c.responder(5, 'Qual a cor do meu veículo?', 'local', {})
        self.assertEqual(self.ditas()[-1], 'meu carro é verde')
        with patch('local.conversar', return_value='{"ids":[0]}'):
            c.responder(6, 'Qual meu telefone?', 'local', {})
        self.assertIn('Não encontrei', self.ditas()[-1])
        self.assertFalse(self.claude.pedidos)

    def test_local_amanha_inclui_a_tarde(self):
        c = self.conversa()
        amanha = self.agora.astimezone().date() + datetime.timedelta(days=1)
        dados = {'agenda': [{'dia': amanha.isoformat(), 'hora': '15:00', 'texto': 'Dentista'}]}
        c.responder(1, 'O que tenho hoje?', 'local', dados)
        c.responder(2, 'E amanhã?', 'local', dados)
        self.assertIn('Dentista', self.ditas()[-1])
        c.responder(3, 'E amanhã de manhã?', 'local', dados)
        self.assertNotIn('Dentista', self.ditas()[-1])

    def test_local_contexto_em_memoria_e_sem_modelo(self):
        c = self.conversa()
        c.local.modelo = lambda msgs: str(len(msgs))
        c.responder(1, 'Oi', 'local', {})
        c.responder(2, 'Continue', 'local', {})
        self.assertEqual(self.ditas(), ['2', '4'])
        self.agora += datetime.timedelta(minutes=31)
        c.responder(3, 'Outra conversa', 'local', {})
        self.assertEqual(self.ditas()[-1], '2')
        c.local.modelo = lambda msgs: None
        c.responder(4, 'Oi', 'local', {})
        self.assertIn('indisponível', self.ditas()[-1])
        self.assertFalse(self.claude.pedidos)

    def test_responde_e_liga_pensando_so_durante(self):
        self.conversa(texto('Depende.')).responder(1, 'vai dar certo?', 'conversa')
        self.assertEqual(self.ditas(), ['Depende.'])
        self.assertEqual([c['ligado'] for t, c in self.enviados if t == 'pensando'], [True, False])

    def test_falha_vira_frase_nao_entra_no_historico_e_pensando_desliga(self):
        c = self.conversa(Resposta(falha='Sem rede.'), texto('oi'))
        c.responder(1, 'primeira', 'conversa')
        c.responder(2, 'segunda', 'conversa')
        self.assertEqual(self.ditas(), ['Sem rede.', 'oi'])
        self.assertNotIn('primeira', json.dumps(self.claude.pedidos[1]['mensagens']))
        self.assertFalse([c for t, c in self.enviados if t == 'pensando'][-1]['ligado'])

    def test_fechado_manda_so_o_digitado_e_o_que_voce_disse(self):
        self.fatos.anotar('o gato se chama Farofa', 'voce', 'disse')
        for d in (1, 2, 3):
            self.fatos.hoje = lambda d=d: datetime.date(2026, 3, d)
            self.fatos.anotar('o gato dorme demais', 'voce', 'deduzi')
        c = self.conversa()
        c.agenda = {'tarefas': ['planilha sigilosa'], 'lembretes': ['ortodontista']}
        c.responder(1, 'e o gato?', 'conversa')
        enviado = json.dumps(self.claude.pedidos[0], ensure_ascii=False)
        self.assertIn('Farofa', enviado)
        for fora in ('dorme demais', 'sigilosa', 'ortodontista'):
            self.assertNotIn(fora, enviado)
        self.assertNotIn('ver_tarefas', enviado)
        self.portao.ajustar('privacidade', 'aberto')
        c.responder(2, 'e agora?', 'conversa')
        self.assertIn('ver_tarefas', [f['name'] for f in self.claude.pedidos[-1]['ferramentas']])

    def test_historico_so_cresce(self):
        c = self.conversa(texto('a'), texto('b'))
        c.responder(1, 'um', 'conversa')
        self.fatos.anotar('gosta de dois', 'voce', 'disse')
        c.responder(2, 'dois', 'conversa')
        p1, p2 = self.claude.pedidos
        self.assertEqual(p1['sistema'], p2['sistema'])
        self.assertEqual(json.dumps(p2['mensagens'][:1]), json.dumps(p1['mensagens']))

    def test_conversa_nova_apos_30_min_ou_mudanca_de_privacidade(self):
        c = self.conversa()
        c.responder(1, 'um', 'conversa')
        self.agora += datetime.timedelta(minutes=31)
        c.responder(2, 'dois', 'conversa')
        self.assertEqual(len(self.claude.pedidos[-1]['mensagens']), 1)
        self.portao.ajustar('privacidade', 'resumo')
        c.responder(3, 'três', 'conversa')
        self.assertEqual(len(self.claude.pedidos[-1]['mensagens']), 1)

    def test_continua_depois_de_reiniciar(self):
        self.conversa(texto('a')).responder(1, 'um', 'conversa')
        self.enviados.clear()
        c = self.conversa(texto('b'))
        self.assertEqual(self.enviados, [])            # a resposta antiga não reaparece
        c.responder(2, 'dois', 'conversa')
        self.assertEqual(len(self.claude.pedidos[0]['mensagens']), 3)

    def test_ferramenta_cria_lembrete_e_para_em_6_voltas(self):
        c = self.conversa(ferramenta('criar_lembrete', {'texto': 'ligar', 'quando': '2026-03-02 09:00'}), texto('Marcado.'))
        c.responder(1, 'me lembra de ligar amanhã às 9h', 'conversa')
        pedido = [c for t, c in self.enviados if t == 'intencao' and c['quer'] == 'criar_lembrete']
        self.assertEqual((pedido[0]['texto'], pedido[0]['quando']), ('ligar', '2026-03-02 09:00'))
        self.assertEqual(self.ditas(), [])
        self.assertEqual(len(self.claude.pedidos), 1)
        self.enviados.clear()
        c = self.conversa(*[ferramenta('lembrar', {'busca': 'x'}) for _ in range(20)])
        c.responder(2, 'laço', 'conversa')
        self.assertEqual(len(self.claude.pedidos), 6)
        self.assertEqual(len(self.ditas()), 1)

    def test_pergunta_e_ambiguidades_nao_agendam(self):
        proposta = ferramenta('criar_lembrete', {'texto': 'ligar', 'quando': '2026-03-02 09:00'})
        for frase in ('Que horas amanhã às 9h?', 'me lembra de ligar', 'me lembra amanhã às 9h ou 10h',
                      'me lembra de ligar hoje às 9h', 'me lembra de ligar amanhã às 9h?'):
            self.enviados.clear()
            c = self.conversa(proposta)
            c.responder(1, frase, 'conversa')
            self.assertEqual(len(self.ditas()), 1)
            self.assertTrue(self.ditas()[0].endswith('?'))
            self.assertFalse(c._pendentes)

    def test_resultados_independentes_fora_de_ordem(self):
        c = self.conversa(*(ferramenta('criar_lembrete', {'texto': tarefa, 'quando': '2026-03-02 09:00'})
                            for tarefa in ('ligar', 'estudar')))
        for i, tarefa in enumerate(('ligar', 'estudar')):
            c.responder(i, f'me lembra de {tarefa} amanhã às 9h', 'conversa')
        a, b = [m for t, m in self.enviados if t == 'intencao']
        self.assertNotEqual(a['id'], b['id'])
        self.assertEqual((a['pedido'], b['pedido']), (0, 1))
        c._nova()
        self.assertFalse(c.resultado_lembrete(dict(b, pedido=0, como='salvo', lembrete='id')))
        self.assertFalse(c.resultado_lembrete(dict(b, como='salvo')))
        self.assertTrue(c.resultado_lembrete(dict(b, como='salvo', lembrete='id')))
        self.assertFalse(c.resultado_lembrete(dict(b, como='salvo', lembrete='id')))
        self.assertTrue(c.resultado_lembrete(dict(a, como='falhou')))
        self.assertEqual(self.ditas(), [])

    def test_memoria_lista_corrige_e_esquece_mostrando(self):
        self.fatos.anotar('o carro é azul', 'voce', 'disse')
        c = self.conversa()
        c.memoria('listar')
        self.assertIn('o carro é azul', self.ditas()[-1])
        c.responder(1, 'qual a cor do carro?', 'conversa')
        c.memoria('errado')
        c.responder(2, 'o carro é verde', 'conversa')
        self.assertEqual(len(self.claude.pedidos), 1)      # a correção não vai para o Claude
        self.assertEqual([f.texto for f in self.fatos.buscar('carro')], ['o carro é verde'])
        c.responder(3, 'e o carro?', 'conversa')
        c.memoria('esquece')
        self.assertIn('o carro é verde', self.ditas()[-1])
        self.assertTrue(self.fatos.buscar('carro'))
        c.memoria('esquece')
        self.assertEqual(self.fatos.buscar('carro'), [])

    def test_nao_guarda_e_limpar(self):
        c = self.conversa(ferramenta('anotar_fato', {'texto': 'segredo', 'assunto': 'x', 'dito_pelo_usuario': True}), texto('ok'))
        c.memoria('nao_guarda')
        c.responder(1, 'isso', 'conversa')
        self.assertEqual(self.banco.executar('select count(*) from fatos').fetchone()[0], 0)
        self.fatos.anotar('algo', 'x', 'disse')
        self.banco.executar("insert into envios(quando,tipo,corpo,custo) values('2026-03-01','conversa','texto meu',0.5)")
        c.memoria('limpar')
        self.assertEqual(self.banco.executar('select count(*) from fatos').fetchone()[0], 0)
        self.assertEqual(self.banco.executar('select count(*) from conversas').fetchone()[0], 0)
        self.assertEqual(self.banco.executar('select corpo,custo from envios').fetchone(), (None, 0.5))

    def test_o_que_saiu_e_quanto_gastei(self):
        c = self.conversa()
        c.memoria('saiu')
        self.assertEqual(self.ditas(), ['Nada saiu daqui.'])
        self.banco.executar("insert into envios(quando,tipo,corpo,custo) values(?,'conversa','{enviado}',0.002)", (self.agora.isoformat(),))
        c.memoria('saiu')
        self.assertIn('{enviado}', [c['texto'] for t, c in self.enviados if t == 'pagina'][0])
        c.memoria('gasto')
        self.assertIn('0.0020', self.ditas()[-1])


if __name__ == '__main__':
    unittest.main()
