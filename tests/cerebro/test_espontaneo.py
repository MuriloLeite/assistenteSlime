import datetime
import json
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'cerebro'))
import espontaneo
from local import ConversaLocal as Local

ESTADO = {'fato': 'a pessoa está há 95 minutos sem pausa', 'hora': '15:10', 'posicao': 'direita', 'outras_telas': True}


def decisao(passos, falar=0):
    return json.dumps({'vontade': 'sair daqui', 'passos': passos, 'falar': falar})


def respostas(*textos):
    fila = list(textos)
    return lambda mensagens, formato=False, temperatura=0: fila.pop(0)


class Espontaneo(unittest.TestCase):
    def test_dormindo_nao_pensa_e_em_casa_so_com_o_que_ha_la(self):
        pode = espontaneo.pode
        self.assertTrue(pode({'dormindo': False, 'escondido': False}, {}))
        self.assertTrue(pode({'dormindo': False, 'escondido': True}, {'atividades': ['janela']}))
        self.assertFalse(pode({'dormindo': False, 'escondido': True}, {}))
        self.assertFalse(pode({'dormindo': True, 'escondido': False}, {}))

    def test_sem_assunto_nao_chama_modelo(self):
        for estado in ({}, {'fato': 'nada de novo; momento livre', 'memoria': ['já contei']}):
            self.assertEqual(espontaneo.pensar(estado, [], respostas()), ('', []))

    def test_propensao_zero_nao_escreve_fala(self):
        self.assertEqual(espontaneo.pensar(ESTADO, [], respostas(decisao(['olhar'])), lambda: 0), ('', ['olhar']))

    def test_sequencia_e_fala_sao_do_modelo(self):
        r = espontaneo.pensar(ESTADO, [], respostas(decisao(['ir_outra_tela', 'pular'], 5), 'Outra tela.'), lambda: 0)
        self.assertEqual(r, ('Outra tela.', ['ir_outra_tela', 'pular']))

    def test_sem_vontade_de_falar_nem_escreve(self):
        # a fila só tem a decisão: pedir a frase estouraria
        self.assertEqual(espontaneo.pensar(ESTADO, [], respostas(decisao(['olhar'])), lambda: .5), ('', ['olhar']))

    def test_sem_modelo_ou_resposta_ruim_fica_calado(self):
        for saida in (None, 'não é json', '[]', '{}', json.dumps({'passos': 3, 'falar': 9})):
            self.assertEqual(espontaneo.pensar(ESTADO, [], respostas(saida), lambda: 0), ('', []))
        self.assertEqual(espontaneo.pensar(ESTADO, [], respostas(decisao(['pular'], 9), None), lambda: 0), ('', ['pular']))

    def test_sequencia_invalida_e_descartada_inteira(self):
        for passos in (['pular', 'voar'], ['olhar'] * 5, ['ir_direita'], ['usar_brinquedo'], [3], [['pular']]):
            self.assertEqual(espontaneo.pensar(ESTADO, [], respostas(decisao(passos)), lambda: .5), ('', []))

    def test_so_oferece_o_que_da_para_fazer(self):
        self.assertNotIn('ir_direita', espontaneo.acoes(ESTADO))
        self.assertNotIn('ir_outra_tela', espontaneo.acoes({'posicao': 'centro'}))
        self.assertIn('usar_brinquedo', espontaneo.acoes({'brinquedo_aberto': 'Cama elástica'}))

    def test_descarta_repeticao_texto_longo_e_numero(self):
        for fala in ('Você demorou para voltar!', 'a' * 91, 'Já são 95 minutos.', 'A pessoa voltou.'):
            self.assertEqual(espontaneo.escrever(ESTADO, ['Você demorou para voltar.'], respostas(fala)), '')

    def test_situacao_em_palavras(self):
        texto = espontaneo.situacao(dict(ESTADO, em_casa='colheu 2 frutas', luz='tarde', fome_de_0_a_100=70, humor_de_0_a_100=20))
        self.assertEqual(texto, 'a pessoa está há muito tempo sem pausa; em casa: colheu frutas; tarde; estou com fome; '
                                'estou de mau humor')

    def test_o_jeito_vem_do_estado_e_nao_do_programa(self):
        for texto in (espontaneo.DECIDIR, espontaneo.FALAR):
            self.assertNotRegex(texto, 'irônic|seco|sem fofura|entusiasmo|animação')
        vistos = []
        def modelo(mensagens, formato=False, temperatura=0.8):
            vistos.append(mensagens)
            return '{"vontade":"ver","passos":[],"falar":10}' if formato else 'Oi.'
        espontaneo.pensar(dict(ESTADO, personalidade=['ranzinza', 'inquieto']), [], modelo, sorte=lambda: 0)
        self.assertEqual(len(vistos), 2)
        for mensagens in vistos:
            self.assertIn('ranzinza, inquieto', mensagens[0]['content'])
            self.assertEqual([m['role'] for m in mensagens], ['system', 'user'])   # sem falas de amostra

    def test_ele_so_sabe_o_efeito_do_que_ja_fez(self):
        vistos = []
        def modelo(mensagens, formato=False, temperatura=0.8):
            vistos.append(mensagens)
            return '{"vontade":"ver","passos":[],"falar":0}'
        espontaneo.pensar(ESTADO, [], modelo, efeitos={'pular': 'a fome diminuiu'})
        pedido = json.loads(vistos[0][1]['content'])['acoes_possiveis']
        self.assertIn('já fiz: a fome diminuiu', pedido['pular'])
        self.assertIn('nunca fiz', pedido['acenar'])

    def test_pode_mudar_a_aparencia_menos_para_o_que_ja_usa(self):
        possiveis = espontaneo.acoes(dict(ESTADO, vestindo=['chapeu_abobora', 'cor_roxo']))
        self.assertIn('chapeu_palha', possiveis)
        self.assertNotIn('chapeu_abobora', possiveis)
        self.assertNotIn('cor_roxo', possiveis)
        self.assertIn('como estou: na cabeça: abóbora', espontaneo.situacao(dict(ESTADO, corpo='na cabeça: abóbora')))

    def test_a_conversa_nao_corta_o_que_ele_sente(self):
        local = Local.__new__(Local)
        local.ultimo = None
        local.conversa = type('C', (), {'agora': staticmethod(lambda: datetime.datetime.now(datetime.timezone.utc))})()
        local.dialogar = lambda texto: local.corpo
        corpo = ('na cabeça: chapéu de palha; enfeite: nenhum; cor: turquesa; agora: sendo carregado; '
                 'o que fiz por último: fechou os olhos e amoleceu; com fome; meu corpo dói; com sono; '
                 'estou com receio; me sinto só; aqui é gostoso de ficar; meu corpo está quente; estou sem força')
        self.assertEqual(local.responder('oi', {'corpo': corpo}, 'opiniao'), corpo)

    def test_as_acoes_dizem_so_o_que_o_corpo_faz(self):
        textos = ' '.join([*espontaneo.GESTOS.values(), *espontaneo.LUGARES.values()]).casefold()
        for motivo in ('fome', 'com', 'comer', 'comida', 'tédio', 'frio', 'sol', 'horta', 'descansar', 'brinc', 'casa', 'cochil'):
            self.assertNotRegex(textos, rf'\b{motivo}')

    def test_os_prompts_nao_explicam_o_mundo(self):
        vistos = []
        local = Local.__new__(Local)
        local.modelo = lambda mensagens: vistos.append(mensagens) or 'Não sei.'
        local.jeito, local.historico = [], []
        local.conversa = type('C', (), {'nao_guardar': True})()
        local.dialogar('o que é isso?')
        for prompt in (espontaneo.DECIDIR, espontaneo.FALAR, vistos[0][0]['content']):
            self.assertIn('viveu' if 'Eu sou' not in prompt else 'vivi', prompt)
            for palavra in ('horta', 'comida', 'planilha', 'computador', 'criatura de gelatina'):
                self.assertNotIn(palavra, prompt)

    def test_o_estado_leva_o_outro_e_o_que_lembra(self):
        texto = espontaneo.situacao({'fato': 'x', 'outro': 'há outro corpo perto', 'lembro': ['bati no outro']})
        self.assertIn('há outro corpo perto', texto)
        self.assertIn('eu lembro: bati no outro', texto)

    def test_dentro_de_casa_escolhe_entre_o_que_ha_la(self):
        estado = {'fato': 'estou do outro lado da porta', 'atividades': ['janela', 'comer', 'inventada']}
        self.assertEqual(sorted(espontaneo.acoes(estado)), ['casa:comer', 'casa:janela', 'casa:sair'])

    def test_conversa_leva_o_que_ele_ve(self):
        vistos = []
        local = Local.__new__(Local)
        local.modelo = lambda mensagens: vistos.append(mensagens) or 'Vejo.'
        local.jeito, local.historico = [], []
        local.conversa = type('C', (), {'nao_guardar': True})()
        local.vejo = 'planilha ▒ vendas'
        local.dialogar('o que você vê?')
        self.assertIn('planilha ▒ vendas', vistos[0][0]['content'])


if __name__ == '__main__':
    unittest.main()
