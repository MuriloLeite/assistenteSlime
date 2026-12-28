"""Resumo mensal local com contagens, sem reproduzir conversas ou textos pessoais."""
import datetime


class Capitulos:
    def __init__(self, banco, hoje=None):
        self.banco = banco
        self.hoje = hoje or datetime.date.today

    def registrar(self, valores):
        if not isinstance(valores,list) or len(valores)!=4 or any(type(x) not in (int,float) or not 0<=x<=100 for x in valores):
            return
        chave = 'carater:'+self.hoje().strftime('%Y-%m')
        dados = ','.join(f'{x:.1f}' for x in valores)
        self.banco.executar('insert or replace into estado(chave,valor) values(?,?)', (chave,dados))

    def atualizar(self):
        hoje = self.hoje()
        fim = hoje.replace(day=1)
        inicio = (fim - datetime.timedelta(days=1)).replace(day=1)
        chave = 'capitulo:'+inicio.strftime('%Y-%m')
        if self.banco.executar('select 1 from estado where chave=?', (chave,)).fetchone():
            return
        periodo = (inicio.isoformat(), fim.isoformat())
        conversas = self.banco.executar('select count(*) from conversas where inicio>=? and inicio<?', periodo).fetchone()[0]
        fatos = self.banco.executar("select count(*) from fatos where desde>=? and desde<? and origem='disse'", periodo).fetchone()[0]
        opinioes = self.banco.executar('select count(*) from opinioes where criada_em>=? and criada_em<?', periodo).fetchone()[0]
        carater = self.banco.executar("select valor from estado where chave=?", ('carater:'+inicio.strftime('%Y-%m'),)).fetchone()
        if not (conversas or fatos or opinioes or carater):
            return
        texto = (f'{inicio:%m/%Y} · Tive {conversas} conversa(s), registrei {fatos} fato(s) que você me contou '
                 f'e coloquei {opinioes} opinião(ões) ou aposta(s) no placar.')
        if carater:
            nomes = ('ousadia','falação','teimosia','ironia')
            texto += ' Terminei o mês com ' + ', '.join(f'{n} em {v}' for n,v in zip(nomes,carater[0].split(','))) + '.'
        self.banco.executar('insert or ignore into estado(chave,valor) values(?,?)', (chave, texto))

    def ler(self):
        self.atualizar()
        linhas = self.banco.executar("select valor from estado where chave like 'capitulo:%' order by chave desc")
        return '\n\n'.join(v for v, in linhas) or 'Ainda não há capítulos.'
