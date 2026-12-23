"""Uma linha lê, outra trabalha: um pedido lento não impede `dorme` de ser ouvido."""
import datetime
import itertools
import logging
import queue
import threading

PRIORIDADE = {'pedido': 0, 'prazo': 1, 'impulso': 2, 'diferenca': 3}


class Nucleo:
    def __init__(self, canal, banco=None, portao=None):
        self.canal, self.banco, self.portao = canal, banco, portao
        self._funcoes = {}
        self._ajustes = []
        self._fila = queue.Queue()
        self._candidatos = []
        self._ids = itertools.count(1)

    def registrar(self, tipo, funcao):
        self._funcoes[tipo] = funcao

    def ao_ajustar(self, funcao):
        self._ajustes.append(funcao)

    def trabalhar(self, funcao):
        self._fila.put(funcao)

    def candidato(self, funcao):
        """funcao(sentido) devolve o que quer fazer (com `prioridade`) ou None."""
        self._candidatos.append(funcao)

    def ciclo(self, sentido) -> dict | None:
        """Um candidato por vez: pedido seu, prazo, impulso, diferença."""
        candidatos = [c for f in self._candidatos if (c := f(sentido))]
        if not candidatos:
            return None
        escolhido = dict(min(candidatos, key=lambda c: PRIORIDADE[c['prioridade']]))
        del escolhido['prioridade']
        escolhido.setdefault('validade', 600)
        escolhido.setdefault('urgencia', 0.5)
        escolhido['id'] = next(self._ids)
        self._anotar(sentido.get('que'), escolhido['quer'], None, escolhido['porque'])
        return escolhido

    def sentido(self, msg):
        if intencao := self.ciclo(msg):
            self.canal.enviar('intencao', **intencao)

    def reacao(self, msg):
        """O que o corpo fez com a intenção, e por quê."""
        self._anotar(str(msg.get('id')), None, msg.get('como'), msg.get('motivo'))

    def _anotar(self, vi, quis, fiz, porque):
        if self.banco:
            quando = datetime.datetime.now(datetime.timezone.utc).isoformat(timespec='seconds')
            self.banco.executar('insert into monologo(quando,vi,quis,fiz,porque) values(?,?,?,?,?)',
                                (quando, vi, quis, fiz, porque))

    def _ajustar(self, chave, valor):
        for funcao in self._ajustes:
            funcao(chave, valor)

    def _trabalhador(self):
        while (funcao := self._fila.get()) is not None:
            try:
                funcao()
            except Exception:
                logging.exception('falha no trabalho')

    def rodar(self):
        operario = threading.Thread(target=self._trabalhador, daemon=True)
        operario.start()
        for msg in self.canal.ler():
            tipo = msg['tipo']
            try:
                if tipo == 'ajuste':
                    self._ajustar(msg.get('chave'), msg.get('valor'))
                    self.canal.enviar('confirmado', chave=msg.get('chave'))
                    continue
                if tipo == 'ola':
                    for chave in ('claude', 'internet', 'privacidade', 'dormindo', 'escondido'):
                        if chave in msg:
                            self._ajustar(chave, msg[chave])
            except Exception:
                logging.exception('falha no ajuste')
                continue
            if funcao := self._funcoes.get(tipo):
                self.trabalhar(lambda f=funcao, m=msg: f(m))
        self.trabalhar(None)
        operario.join(1)
