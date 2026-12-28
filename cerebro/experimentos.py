"""Um experimento local por vez. Só a duração de falas espontâneas pode variar."""
import datetime
import random


class Experimentos:
    def __init__(self, banco, hoje=None, sorteio=None):
        self.banco = banco
        self.hoje = hoje or datetime.date.today
        self.sorteio = sorteio or random.randrange
        self.amostra = None

    def atual(self):
        return self.banco.executar(
            'select id,fim,placar_a,placar_b,amostras_a,amostras_b from experimentos where conclusao is null order by id desc limit 1'
        ).fetchone()

    def iniciar(self):
        if self.atual():
            return
        dia = self.hoje()
        self.banco.executar(
            'insert into experimentos(hipotese,jeito_a,jeito_b,medida,inicio,fim,placar_a,placar_b) '
            'values(?,?,?,?,?,?,0,0)', ('Falas mais curtas incomodam menos?', 'curta', 'normal', 'reação',
                                       dia.isoformat(), (dia+datetime.timedelta(days=14)).isoformat()))

    def encerrar(self, motivo):
        self.amostra = None
        self.banco.executar('update experimentos set conclusao=? where conclusao is null', (motivo,))

    def registrar(self, id, lado, positivo):
        atual = self.atual()
        if not atual or id != atual[0] or lado not in ('a','b') or type(positivo) is not bool:
            return
        if self.hoje().isoformat() >= atual[1]:
            self.concluir()
            return
        self.banco.executar(f'update experimentos set placar_{lado}=placar_{lado}+?, '
                            f'amostras_{lado}=amostras_{lado}+1 where id=?', (int(positivo), id))
        self.concluir()

    def concluir(self):
        atual = self.atual()
        if not atual:
            return
        _, fim, a, b, na, nb = atual
        if min(na, nb) >= 20:
            delta = a/na-b/nb
            if abs(delta) >= 0.25:
                self.encerrar('Falas curtas tiveram mais reações positivas.' if delta > 0 else
                              'Falas normais tiveram mais reações positivas.')
                return
        if self.hoje().isoformat() >= fim:
            self.encerrar('Não deu para saber.')

    def receber(self, msg, enviar):
        acao = msg.get('acao')
        self.concluir()
        if acao == 'iniciar':
            self.iniciar()
        elif acao == 'parar':
            self.encerrar('Interrompido a pedido.')
        elif acao == 'reacao':
            if self.amostra != (msg.get('id'), msg.get('lado'), msg.get('amostra')):
                return
            self.amostra = None
            self.registrar(msg.get('id'), msg.get('lado'), msg.get('positivo'))
            if msg.get('curioso') is True and type(msg.get('positivo')) is bool:
                chave = 'experimento:curioso:'+str(msg['id'])
                self.banco.executar("insert into estado(chave,valor) values(?,'1') "
                                    "on conflict(chave) do update set valor=cast(valor as integer)+1", (chave,))
        self.concluir()
        atual = self.atual()
        if atual:
            id, fim, a, b, na, nb = atual
            texto = f'Falas espontâneas até {fim}. Curtas: {int(a)} positivas em {na}. Normais: {int(b)} em {nb}.'
            curiosas = self.banco.executar("select valor from estado where chave=?", ('experimento:curioso:'+str(id),)).fetchone()
            if curiosas:
                texto += f' Reações em momentos de curiosidade alta: {curiosas[0]}.'
            if not self.amostra:
                self.amostra = (id, 'ab'[self.sorteio(2)], random.getrandbits(53))
            enviar('experimento', id=id, lado=self.amostra[1], amostra=self.amostra[2],
                   texto=texto, mostrar=acao in ('listar','iniciar'))
        else:
            linha = self.banco.executar('select conclusao from experimentos order by id desc limit 1').fetchone()
            enviar('experimento', texto=linha[0] if linha else 'Nenhum experimento.', mostrar=acao in ('listar','parar'))
