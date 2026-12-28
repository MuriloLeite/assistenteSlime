import io
import json
import tempfile
import threading
import runpy
from pathlib import Path
from unittest.mock import patch
import unittest

import _caminho  # noqa: F401
from banco import Banco
from canal import Canal
from nucleo import Nucleo
from portao import Portao
import local

class TesteCiclo(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(ignore_cleanup_errors=True)
        self.banco = Banco(self.tmp.name)
        self.saida = io.BytesIO()
        self.n = Nucleo(Canal(io.BytesIO(), self.saida), self.banco)

    def tearDown(self):
        self.banco.fechar()
        self.tmp.cleanup()

    def monologo(self):
        return self.banco.executar('select vi,quis,fiz,porque from monologo').fetchall()

    def test_agenda_durante_inferencia_e_cancelamento(self):
        entrou, liberar, pronta = threading.Event(), threading.Event(), threading.Event()
        respostas = []
        def lenta(*args):
            entrou.set()
            liberar.wait(5)
            return 'Resposta antiga'
        class CanalTeste:
            def enviar(self, tipo, **msg):
                if tipo == 'intencao':
                    respostas.append(msg)
                    pronta.set()
            def ler(self):
                yield dict(tipo='fala', id='f1', modo='local', texto='Conte uma história', contexto={})
                assert entrou.wait(2)
                yield dict(tipo='fala', id='f2', modo='local', texto='O que tenho hoje?', contexto={'agenda': []})
                assert pronta.wait(1)
                yield dict(tipo='ajuste', chave='dormindo', valor=True)
                yield dict(tipo='ajuste', chave='dormindo', valor=False)
                liberar.set()
        canal = CanalTeste()
        portao = Portao(self.banco)
        nucleo = Nucleo(canal, self.banco, portao)
        nucleo.ao_ajustar(portao.ajustar)
        razao = runpy.run_path(str(Path(local.__file__).with_name('__main__.py')))['_razao']
        razao(nucleo, canal, self.banco, portao, self.tmp.name)
        with patch.object(local.ConversaLocal, 'dialogar', lenta):
            try:
                nucleo.rodar()
            finally:
                liberar.set()
        self.assertEqual([r['pedido'] for r in respostas], ['f2'])
        self.assertIn('Sem lembretes', respostas[0]['texto'])

    def test_dois_candidatos_viram_um_o_de_maior_prioridade(self):
        self.n.candidato(lambda s: {'prioridade': 'impulso', 'quer': 'comentar', 'texto': 'tédio', 'porque': 'tédio'})
        self.n.candidato(lambda s: {'prioridade': 'prazo', 'quer': 'avisar', 'texto': 'prazo', 'porque': 'vence hoje'})
        escolhido = self.n.ciclo({'tipo': 'sentido', 'que': 'ocioso'})
        self.assertEqual(escolhido['texto'], 'prazo')
        self.assertEqual(escolhido['validade'], 600)
        self.assertNotIn('prioridade', escolhido)
        self.assertEqual(self.monologo(), [('ocioso', 'avisar', None, 'vence hoje')])

    def test_sem_candidato_nao_quer_nada(self):
        self.n.candidato(lambda s: None)
        self.assertIsNone(self.n.ciclo({'que': 'ocioso'}))
        self.assertEqual(self.monologo(), [])

    def test_pausa_envia_os_dois_candidatos_em_ordem_com_ids_distintos(self):
        self.n.candidato(lambda s: dict(prioridade='impulso', quer='comentar', texto='tarefa', porque='curta'))
        self.n.candidato(lambda s: dict(prioridade='prazo', quer='comentar', texto='prazo', porque='próximo'))
        self.n.sentido({'que': 'pausa'})
        itens = [json.loads(linha) for linha in self.saida.getvalue().splitlines()]
        self.assertEqual([i['texto'] for i in itens], ['prazo', 'tarefa'])
        self.assertNotEqual(itens[0]['id'], itens[1]['id'])
        self.assertEqual(len(self.monologo()), 2)

    def test_reacao_do_corpo_vira_linha_com_o_motivo(self):
        self.n.reacao({'tipo': 'reacao', 'id': 3, 'como': 'vencida', 'motivo': 'você digitava'})
        self.assertEqual(self.monologo(), [('3', None, 'vencida', 'você digitava')])

    def test_sentido_envia_a_intencao(self):
        self.n.candidato(lambda s: {'prioridade': 'impulso', 'quer': 'comentar', 'texto': 'oi', 'porque': 'x'})
        self.n.sentido({'que': 'ocioso'})
        msg = json.loads(self.saida.getvalue())
        self.assertEqual((msg['tipo'], msg['texto'], msg['id']), ('intencao', 'oi', 1))


if __name__ == '__main__':
    unittest.main()
