"""O que ele sabe de você. Só vira fato o que você disse ou o que se repetiu em 3 dias diferentes."""
import datetime
import re
from dataclasses import dataclass

CERTEZA = {'disse': 1.0, 'deduzi': 0.5, 'fora': 0.3}


@dataclass
class Fato:
    id: int
    texto: str
    assunto: str
    origem: str
    certeza: float


class Fatos:
    def __init__(self, banco, hoje=None):
        self.banco = banco
        self.hoje = hoje or datetime.date.today

    def anotar(self, texto, assunto, origem):
        texto, hoje = ' '.join(texto.split()), self.hoje().isoformat()
        for id, velho, antiga, visto in self.banco.executar(
                'select id,texto,origem,visto_em from fatos where ate is null').fetchall():
            if velho.casefold() == texto.casefold():
                if origem == 'disse':
                    self.banco.executar("update fatos set origem='disse',certeza=1,visto_em=? where id=?", (hoje, id))
                elif antiga == 'deduzi' and visto != hoje:
                    self.banco.executar('update fatos set vezes=vezes+1,visto_em=? where id=?', (hoje, id))
                return id
        return self.banco.executar(
            'insert into fatos(texto,assunto,origem,certeza,vezes,desde,visto_em) values(?,?,?,?,1,?,?)',
            (texto, assunto, origem, CERTEZA[origem], hoje, hoje)).lastrowid

    _VALE = "ate is null and origem<>'fora' and (origem='disse' or vezes>=3)"

    def listar(self, so_dito=False):
        sql = f'select id,texto,assunto,origem,certeza from fatos where {self._VALE}'
        if so_dito:
            sql += " and origem='disse'"
        return [Fato(*l) for l in self.banco.executar(sql + ' order by id').fetchall()]

    def buscar(self, pergunta, limite=8, so_dito=False, significado=None):
        palavras = [p for p in re.findall(r'\w+', pergunta) if len(p) > 2][:30]
        if not palavras:
            return []
        acertos = {}
        for p in palavras:
            for (id,) in self.banco.executar('select rowid from fatos_busca where fatos_busca match ?', (f'"{p}"*',)).fetchall():
                acertos[id] = acertos.get(id, 0) + 1
        hoje = self.hoje()
        notas = []
        candidatos = self.listar(so_dito)
        sentidos = significado.comparar(pergunta, candidatos) if significado and candidatos else {}
        for f in candidatos:
            if f.id not in acertos and f.id not in sentidos:
                continue
            visto, usado = self.banco.executar('select visto_em,usado_em from fatos where id=?', (f.id,)).fetchone()
            dias = max(0, (hoje - datetime.date.fromisoformat(visto or hoje.isoformat())).days)
            palavra = acertos.get(f.id, 0) / len(palavras)
            nota = 0.3 * palavra + 0.3 * sentidos[f.id] if f.id in sentidos else 0.5 * palavra
            nota += 0.2 * 0.5 ** (dias / 30) + 0.2 * f.certeza + 0.1 * bool(usado)
            notas.append((nota, f))
        return [f for _, f in sorted(notas, key=lambda n: -n[0])[:limite]]

    def usar(self, ids):
        for id in ids:
            self.banco.executar('update fatos set usado_em=? where id=?', (self.hoje().isoformat(), id))

    def corrigir(self, id, texto):
        from linhagem import seguro
        with self.banco.transacao() as con:
            linha = con.execute('select assunto from fatos where id=? and ate is null', (id,)).fetchone()
            if not linha:
                return
            con.execute('update fatos set ate=? where id=?', (self.hoje().isoformat(), id))
            self.banco.apagar_conversado(con)
            novo = self.anotar(texto, linha[0], 'disse')
            self.banco.atualizar_referencias(con, id, novo if seguro(texto) else None)
            return novo

    def historico(self):
        return self.banco.executar('select id,texto,desde,ate from fatos order by id').fetchall()

    def texto(self, id):
        linha = self.banco.executar('select texto from fatos where id=?', (id,)).fetchone()
        return linha and linha[0]

    def esquecer(self, id):
        self.banco.apagar_fato(id)
