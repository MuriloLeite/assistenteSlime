"""Código comum, fora do modelo: quem pede é a ferramenta, e o modelo não tem como se autorizar."""
import datetime
import json
import logging


def _agora():
    return datetime.datetime.now(datetime.timezone.utc).isoformat(timespec='microseconds')


class Portao:
    def __init__(self, banco):
        self.banco = banco
        self.acoes = {}
        self.chaves = {'dormindo': False, 'claude': False, 'internet': False, 'escondido': False,
                       'privacidade': 'fechado', 'opinioes': False, 'pesquisas': False, 'projetos': False}

    def acao(self, nome, nivel, chave=None, sai=False, desfazer=None):
        self.acoes[nome] = (nivel, chave, sai, desfazer)

    def ajustar(self, chave, valor):
        if chave in self.chaves:
            self.chaves[chave] = valor

    def dormir(self, ligado):
        self.ajustar('dormindo', ligado)

    def decidir(self, acao: str, alvo: str, nivel: int, de_fora: bool) -> str:
        try:
            registro = self.acoes.get(acao)
            if registro is None or registro[0] != nivel:
                return 'negar'
            _, chave, sai, _ = registro
            if self.chaves['dormindo'] is not False and (sai or nivel >= 1):
                return 'negar'
            if nivel == 0:
                return 'livre'
            if nivel == 1:
                return 'livre' if self.chaves.get(chave) is True else 'negar'
            if nivel == 2:
                return 'perguntar' if de_fora or self.chaves['escondido'] is not False else 'avisar'
            if nivel == 3:
                if self.chaves['escondido'] is not False:
                    return 'negar'
                if de_fora or acao != 'mover':
                    return 'perguntar'
                concessao = self.banco.executar(
                    'select 1 from concessoes where acao=? and alvo=? and suspensa_em is null', (acao, alvo)).fetchone()
                return 'livre' if concessao else 'perguntar'
            return 'negar'
        except Exception:
            logging.exception('portão')
            return 'negar'

    def registrar(self, nome, alvo, porque, autorizou, desfazer=None, resultado=None, quando=None) -> int:
        nivel = self.acoes[nome][0]
        return self.banco.executar(
            'insert into acoes(quando,nome,alvo,nivel,porque,autorizou,desfazer,resultado) values(?,?,?,?,?,?,?,?)',
            (quando or _agora(), nome, alvo, nivel, porque, autorizou, json.dumps(desfazer) if desfazer is not None else None,
             resultado)).lastrowid

    def suspender(self, nome, alvo):
        self.banco.executar('update concessoes set suspensa_em=? where acao=? and alvo=? and suspensa_em is null',
                            (_agora(), nome, alvo))
        if nome == 'mover':
            self.banco.executar('delete from estado where chave=?', ('confianca:mover:'+alvo,))
            self.banco.executar("delete from estado where chave like 'rotina:mover:%' and json_extract(valor,'$.pasta')=?",
                               (alvo,))

    def desfazer(self, id=None) -> bool:
        sql = 'select id,nome,desfazer,alvo,quando,nivel from acoes where desfazer is not null and resultado is null'
        linha = self.banco.executar(sql + (' and id=?' if id else ' order by id desc'), (id,) if id else ()).fetchone()
        if not linha or not (funcao := self.acoes.get(linha[1], (0, 0, 0, None))[3]):
            return False
        if linha[5] == 2 and datetime.datetime.fromisoformat(linha[4]) < datetime.datetime.now(datetime.timezone.utc) - datetime.timedelta(days=7):
            return False
        self.suspender(linha[1], linha[3])
        if linha[1] == 'mover':
            self.banco.executar("update acoes set resultado='desfazendo' where id=?", (linha[0],))
        try:
            funcao(json.loads(linha[2]))
        except (ValueError, OSError):
            if linha[1] == 'mover':
                self.banco.executar('update acoes set resultado=null where id=?', (linha[0],))
            raise
        self.banco.executar("update acoes set resultado='desfeita' where id=?", (linha[0],))
        return True
