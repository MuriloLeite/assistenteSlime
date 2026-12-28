"""Referências locais, válidas apenas enquanto existe um filho."""
import datetime
import json
import unicodedata

from filtro import limpar
from opiniao import restrito

TEMAS = {'arte', 'código', 'desenho', 'escrita', 'jardim', 'jogos', 'música', 'programação', 'slime'}
CHAVE = 'linhagem:filho'


def tema(assunto, texto):
    assunto = unicodedata.normalize('NFC', (assunto or '').strip().casefold())
    if assunto in TEMAS and isinstance(texto, str) and not limpar(texto)[1] and not restrito(texto):
        return assunto


class Linhagem:
    def __init__(self, banco, fatos, hoje=None):
        self.banco, self.fatos = banco, fatos
        self.hoje = hoje or datetime.date.today

    def herdar(self, geracao):
        # Só IDs. Uma correção ou exclusão da fonte também vale para o filho.
        fatos = [f.id for f in self.fatos.listar() if tema(f.assunto, f.texto)]
        opinioes = self.banco.executar('select id,assunto,tese from opinioes order by id desc')
        op = [id for id, assunto, tese in opinioes if tema(assunto,tese)]
        dados = dict(geracao=geracao, fatos=fatos[1::2], opinioes=op[::2])
        self.banco.executar('insert or replace into estado(chave,valor) values(?,?)', (CHAVE,json.dumps(dados)))
        return dados

    def ler(self):
        linha = self.banco.executar('select valor from estado where chave=?', (CHAVE,)).fetchone()
        return json.loads(linha[0]) if linha else None

    def dialogo(self, dados, canto=None):
        dia = self.hoje().isoformat()
        ultimo = self.banco.executar("select valor from estado where chave='linhagem:dialogo'").fetchone()
        if ultimo and ultimo[0] >= dia:
            return
        # O Refúgio é a fonte. Só recebemos o índice de um canto já testado pelo filho.
        if type(canto) is int and 0 <= canto < 3:
            lugar = ('na Alcova', 'no Jardim', 'na Janela')[canto]
            self.banco.executar("insert or replace into estado(chave,valor) values('linhagem:dialogo',?)", (dia,))
            return {'filho': 'Experimentei dormir ' + lugar + '. Descansei bem por lá.',
                    'pai': 'Foi ali que aprendi a descansar melhor.', 'dia': dia, 'canto': canto}
        opinioes = self.banco.executar('select id,assunto,tese from opinioes order by id desc').fetchall()
        for id, assunto, texto in opinioes:
            if id not in dados['opinioes'] or not tema(assunto,texto):
                continue
            for outro, novo_assunto, novo in opinioes:
                if outro <= id or tema(novo_assunto,novo) != tema(assunto,texto) or texto.casefold() == novo.casefold():
                    continue
                self.banco.executar("insert or replace into estado(chave,valor) values('linhagem:dialogo',?)", (dia,))
                return {'filho':'Eu ainda acho que '+texto[:110], 'pai':'Eu mudei de ideia. '+novo[:110], 'dia':dia}

    def receber(self, msg, enviar):
        geracao = msg.get('geracao')
        if type(geracao) is not int or geracao < 1:
            return
        dados = self.ler()
        if msg.get('acao') == 'join':
            if dados and dados['geracao'] == geracao:
                self.banco.executar('delete from estado where chave=?', (CHAVE,))
            return
        if msg.get('acao') == 'split' and (not dados or dados['geracao'] != geracao):
            dados = self.herdar(geracao)
        if not dados or dados['geracao'] != geracao:
            return
        fatos = [f for f in self.fatos.listar() if f.id in dados['fatos'] and tema(f.assunto,f.texto)]
        op = self.banco.executar('select id,assunto,tese from opinioes').fetchall()
        count = sum(1 for id, assunto, tese in op if id in dados['opinioes'] and tema(assunto,tese))
        enviar('linhagem', geracao=geracao, fatos=len(fatos), opinioes=count,
               conversa=self.dialogo(dados, msg.get('canto')) if msg.get('acao')=='chat' else None)
