"""Orçamento: porção diária = teto ÷ 30, acumula até 3 dias; metade do mês fica para o que você pede.
A reserva é gravada em `envios` pelo pior caso antes do envio: se cair no meio, fica como gasta."""
import datetime
import threading
from dataclasses import dataclass

SEUS = ('conversa', 'opiniao', 'decidir', 'trabalho', 'arquivo', 'pesquisa', 'delegar')


@dataclass
class Reserva:
    id: int
    estimativa: float


class Energia:
    def __init__(self, banco, teto, agora=None):
        self.banco, self.teto = banco, teto
        self.agora = agora or (lambda: datetime.datetime.now(datetime.timezone.utc))
        self._trava = threading.Lock()

    def _hoje(self):
        # relógio atrasado não devolve saldo: vale o envio mais novo
        ultimo = self.banco.executar('select max(quando) from envios').fetchone()[0]
        agora = self.agora().isoformat(timespec='seconds')
        return datetime.date.fromisoformat(max(agora, ultimo or '')[:10])

    def _mes(self, hoje, so_dele=False):
        sql = 'select coalesce(sum(custo),0) from envios where substr(quando,1,7)=?'
        if so_dele:
            sql += ' and tipo not in (%s)' % ','.join('?' * len(SEUS))
        return self.banco.executar(sql, (hoje.isoformat()[:7], *(SEUS if so_dele else ()))).fetchone()[0]

    def _saldo(self, hoje):
        porcao = self.teto / 30
        gasto = dict(self.banco.executar(
            'select substr(quando,1,10), sum(custo) from envios where substr(quando,1,7)=? group by 1',
            (hoje.isoformat()[:7],)))
        if not gasto:
            return porcao
        dia = datetime.date.fromisoformat(min(gasto))
        saldo = 0.0
        while dia <= hoje:
            saldo = min(saldo + porcao, 3 * porcao) - gasto.get(dia.isoformat(), 0.0)
            dia += datetime.timedelta(days=1)
        return saldo

    def reservar(self, tipo, estimativa, diario=True):
        """`diario=False`: pedido confirmado e maior que a porção do dia; só o teto do mês o segura."""
        with self._trava:
            hoje = self._hoje()
            if (diario and estimativa > self._saldo(hoje)) or self._mes(hoje) + estimativa > self.teto:
                return None
            if tipo not in SEUS and self._mes(hoje, so_dele=True) + estimativa > self.teto / 2:
                return None
            quando = hoje.isoformat() + self.agora().isoformat(timespec='seconds')[10:]
            linha = self.banco.executar('insert into envios(quando,tipo,custo) values(?,?,?)', (quando, tipo, estimativa))
            return Reserva(linha.lastrowid, estimativa)

    def acertar(self, reserva, custo):
        self.banco.executar('update envios set custo=? where id=?', (custo, reserva.id))

    def nivel(self):
        with self._trava:
            hoje = self._hoje()
            if self._mes(hoje) >= self.teto:
                return 0.0
            return max(0.0, min(1.0, self._saldo(hoje) / (self.teto / 30)))
