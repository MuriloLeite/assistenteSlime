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
        self._rapidas = {}
        self._epoca = 0
        self._ajustes = []
        self._fila = queue.Queue()
        self._candidatos = []
        self._ids = itertools.count(1)

    def registrar(self, tipo, funcao, rapida=None):
        self._funcoes[tipo] = funcao
        if rapida:
            self._rapidas[tipo] = rapida

    def valido(self, msg):
        return msg.get('_epoca', self._epoca) == self._epoca

    def ao_ajustar(self, funcao):
        self._ajustes.append(funcao)

    def trabalhar(self, funcao):
        self._fila.put(funcao)

    def candidato(self, funcao):
        """funcao(sentido) devolve o que quer fazer (com `prioridade`) ou None."""
        self._candidatos.append(funcao)

    def _ordenar(self, sentido):
        candidatos = [c for f in self._candidatos if (c := f(sentido))]
        return sorted(candidatos, key=lambda c: PRIORIDADE[c['prioridade']])

    def _intencao(self, sentido, candidato):
        escolhido = dict(candidato)
        del escolhido['prioridade']
        escolhido.setdefault('validade', 600)
        escolhido.setdefault('urgencia', 0.5)
        escolhido['id'] = next(self._ids)
        self._anotar(sentido.get('que'), escolhido['quer'], None, escolhido['porque'])
        return escolhido

    def ciclo(self, sentido) -> dict | None:
        candidatos = self._ordenar(sentido)
        return self._intencao(sentido, candidatos[0]) if candidatos else None

    def sentido(self, msg):
        # Na pausa o corpo conhece a agenda e pode revalidar os dois candidatos.
        candidatos = self._ordenar(msg)
        limite = 2 if msg.get('que') == 'pausa' else 1
        for candidato in candidatos[:limite]:
            self.canal.enviar('intencao', **self._intencao(msg, candidato))

    def reacao(self, msg):
        """O que o corpo fez com a intenção, e por quê."""
        self._anotar(str(msg.get('id')), None, msg.get('como'), msg.get('motivo'))

    def _anotar(self, vi, quis, fiz, porque):
        if self.banco:
            quando = datetime.datetime.now(datetime.timezone.utc).isoformat(timespec='seconds')
            self.banco.executar('insert into monologo(quando,vi,quis,fiz,porque) values(?,?,?,?,?)',
                                (quando, vi, quis, fiz, porque))

    def _ajustar(self, chave, valor):
        if chave in ('dormindo','escondido','privacidade','claude') and self.portao and self.portao.chaves.get(chave)!=valor:
            self._epoca += 1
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
                if tipo in self._rapidas:
                    msg = dict(msg, _epoca=self._epoca)
                    if self._rapidas[tipo](msg):
                        continue
            except Exception:
                logging.exception('falha no ajuste')
                continue
            if funcao := self._funcoes.get(tipo):
                self.trabalhar(lambda f=funcao, m=msg: f(m))
        self.trabalhar(None)
        operario.join(1)
