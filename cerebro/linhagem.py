"""Referências locais, válidas apenas enquanto existe um filho."""
import datetime
import json
import re
import unicodedata

from filtro import limpar
from local import normalizar
from opiniao import restrito

TEMAS = {'arte', 'código', 'desenho', 'escrita', 'jardim', 'jogos', 'música', 'programação', 'slime'}
CHAVE = 'linhagem:filho'
MARCAS = 'linhagem:marcas'
CONCEITOS = {
    'arte': 'arte artes pintura pintar tela aquarela escultura',
    'desenho': 'desenho desenhos desenhar lápis rascunho ilustração',
    'código': 'código codificar software python funções algoritmo',
    'programação': 'programação programar programas desenvolvedor',
    'escrita': 'escrita escrever conto romance poemas poesia',
    'jardim': 'jardim jardinagem plantas flores cultivar horta',
    'jogos': 'jogo jogos jogar videogame partidas tabuleiro',
    'música': 'música musical cantar canção violão piano guitarra',
    'slime': 'slime refúgio alcova gêmeo',
}
VOCABULARIO = {t: set(normalizar(palavras).split()) for t, palavras in CONCEITOS.items()}


def seguro(texto):
    return isinstance(texto, str) and bool(texto.strip()) and not limpar(texto)[1] and not restrito(texto)


def tema(assunto, texto):
    assunto = unicodedata.normalize('NFC', (assunto or '').strip().casefold())
    if assunto in TEMAS and seguro(texto):
        return assunto


def selecionar(candidatos, limite):
    # A marca é prioritária. Dentro de cada grupo, alternar assuntos antes de repeti-los.
    notas = []
    for id, assunto, texto, marcado in candidatos:
        frase = normalizar(texto)
        palavras = set(re.findall(r'\w+', frase))
        afinidade = len(palavras & VOCABULARIO[assunto])
        notas.append((id, assunto, frase, palavras, marcado, afinidade))
    escolhidos, temas, vistos = [], {}, set()
    while notas and len(escolhidos) < limite:
        item = min(notas, key=lambda x: (-x[4], temas.get(x[1], 0), -x[5], len(x[3] & vistos), x[2], x[1]))
        notas.remove(item)
        id, assunto, _, palavras, _, _ = item
        escolhidos.append(id)
        temas[assunto] = temas.get(assunto, 0) + 1
        vistos.update(palavras)
    return escolhidos


class Linhagem:
    def __init__(self, banco, fatos, hoje=None):
        self.banco, self.fatos = banco, fatos
        self.hoje = hoje or datetime.date.today

    def _ler(self, chave):
        linha = self.banco.executar('select valor from estado where chave=?', (chave,)).fetchone()
        return json.loads(linha[0]) if linha else None

    def _guardar(self, chave, dados):
        self.banco.executar('insert or replace into estado(chave,valor) values(?,?)', (chave,json.dumps(dados)))

    def _candidatos(self, marcas):
        for f in self.fatos.listar():
            marca = marcas.get(str(f.id), f.assunto)
            assunto = tema(marca, f.texto)
            if assunto and (str(f.id) not in marcas or f.origem == 'disse'):
                yield f.id, assunto, f.texto, str(f.id) in marcas

    def herdar(self, geracao):
        marcas = self._ler(MARCAS) or {}
        candidatos = list(self._candidatos(marcas))
        limite = min(6, max(sum(c[3] for c in candidatos), len(candidatos)//2))
        opinioes = self.banco.executar('select id,assunto,tese from opinioes')
        op = [(id, tema(a,t), t, False) for id,a,t in opinioes if tema(a,t)]
        dados = dict(geracao=geracao, fatos=selecionar(candidatos, limite),
                     opinioes=selecionar(op, min(6, (len(op)+1)//2)))
        self._guardar(CHAVE,dados)
        return dados

    def ler(self):
        return self._ler(CHAVE)

    def marcar(self, id, assunto):
        with self.banco.transacao():
            marcas = self._ler(MARCAS) or {}
            dados = self.ler()
            fato = next((f for f in self.fatos.listar(so_dito=assunto is not None) if f.id == id), None)
            if not fato or not seguro(fato.texto):
                return 'Lembrança indisponível para compartilhar.'
            if assunto is not None:
                assunto = tema(assunto, fato.texto)
                if not assunto or (fato.assunto != 'voce' and not tema(fato.assunto, fato.texto)):
                    return 'Use uma lembrança elegível e um tema permitido.'
                if not marcas.get(str(id)) and sum(bool(v) for v in marcas.values()) >= 6:
                    return 'Revogue uma das seis marcações antes de compartilhar outra.'
            marcas[str(id)] = assunto
            self._guardar(MARCAS, marcas)
            if dados:
                ids = set(dados['fatos'])
                if assunto:
                    ids.add(id)
                candidatos = [c for c in self._candidatos(marcas) if c[0] in ids]
                dados['fatos'] = selecionar(candidatos, 6)
                self._guardar(CHAVE, dados)
        return 'Lembrança compartilhada.' if assunto else 'Compartilhamento revogado.'

    def listar(self, filho=False):
        marcas = self._ler(MARCAS) or {}
        dados = self.ler() or {}
        if filho:
            fontes = {c[0]: c for c in self._candidatos(marcas)}
            linhas = [f'{id} · {fontes[id][1]} · {fontes[id][2]}' for id in dados.get('fatos', []) if id in fontes]
            return '\n'.join(linhas) or 'Nenhuma lembrança compartilhada com o filho.'
        linhas = ['Temas permitidos · '+', '.join(sorted(TEMAS)),
                  'Compartilhar lembrança 7 música · Revogar lembrança 7']
        for f in self.fatos.listar():
            if seguro(f.texto) and ((f.assunto == 'voce' and f.origem == 'disse') or tema(f.assunto,f.texto)):
                status = marcas.get(str(f.id), 'sem marcação') or 'revogada'
                if f.id in dados.get('fatos', []) and status != 'revogada':
                    status += ' · com o filho'
                linhas.append(f'{f.id} · {status} · {f.texto}')
        return '\n'.join(linhas)

    def dialogo(self, dados, canto=None, fatos=()):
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
        marcado = next((f for f in fatos if f[3]), None)
        if marcado:
            self.banco.executar("insert or replace into estado(chave,valor) values('linhagem:dialogo',?)", (dia,))
            return dict(filho='Lembro do que você me contou sobre '+marcado[1]+'.',
                        pai='Foi isto que guardei. '+marcado[2][:110], dia=dia, fato=marcado[0])

    def atualizar(self, enviar):
        dados = self.ler()
        if dados:
            self.receber(dict(acao='atualizar', geracao=dados['geracao']), enviar)

    def receber(self, msg, enviar):
        acao = msg.get('acao')
        if acao in ('listar', 'consultar', 'compartilhar', 'revogar'):
            if acao in ('listar', 'consultar'):
                texto = self.listar(acao == 'consultar')
            else:
                id = msg.get('id')
                assunto = msg.get('tema') if acao == 'compartilhar' else None
                if type(id) is not int or id < 1 or (acao == 'compartilhar' and not isinstance(assunto, str)):
                    return
                texto = self.marcar(id, assunto)
                self.atualizar(enviar)
            enviar('linhagem_lista', texto=texto)
            return
        geracao = msg.get('geracao')
        if type(geracao) is not int or geracao < 1:
            return
        dados = self.ler()
        if acao == 'join':
            if dados and dados['geracao'] == geracao:
                self.banco.executar('delete from estado where chave=?', (CHAVE,))
            return
        if acao == 'split' and (not dados or dados['geracao'] != geracao):
            dados = self.herdar(geracao)
        if not dados or dados['geracao'] != geracao:
            return
        fatos = [c for c in self._candidatos(self._ler(MARCAS) or {}) if c[0] in dados['fatos']]
        op = self.banco.executar('select id,assunto,tese from opinioes').fetchall()
        count = sum(1 for id, assunto, tese in op if id in dados['opinioes'] and tema(assunto,tese))
        conversa = self.dialogo(dados, msg.get('canto'), fatos) if acao=='chat' else None
        enviar('linhagem', geracao=geracao, fatos=len(fatos), opinioes=count, conversa=conversa,
               atualizar=acao=='atualizar')
