"""Uma conversa: o histórico só cresce, a memória nova entra como mensagem nova e tudo tem limite."""
import datetime
import glob
import json
import os
import re
from local import ConversaLocal

with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'identidade.md'), encoding='utf-8') as _f:
    IDENTIDADE = _f.read()

VOLTAS = 6
TROCAS = 40
PARADA = datetime.timedelta(minutes=30)
DIAS = ('segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado', 'domingo')


def _ferramenta(nome, descricao, **campos):
    return {'name': nome, 'description': descricao, 'strict': True,
            'input_schema': {'type': 'object', 'additionalProperties': False, 'required': list(campos),
                             'properties': {k: {'type': t, 'description': d} for k, (t, d) in campos.items()}}}


BASICAS = [
    _ferramenta('lembrar', 'Busca no que você sabe sobre a pessoa.', busca=('string', 'palavras a procurar')),
    _ferramenta('anotar_fato', 'Guarda um fato sobre a pessoa.', texto=('string', 'o fato, em uma frase'),
                assunto=('string', 'uma palavra'), dito_pelo_usuario=('boolean', 'ela disse, não foi dedução sua')),
]


class Conversa:
    def __init__(self, claude, fatos, banco, portao, enviar, agora=None):
        self.claude, self.fatos, self.banco, self.portao, self.enviar = claude, fatos, banco, portao, enviar
        self.agora = agora or (lambda: datetime.datetime.now(datetime.timezone.utc))
        self._ids = 0
        self.local = ConversaLocal(self)
        self.consulta = ConversaLocal(self)
        self._nova()
        self._retomar()

    def _nova(self):
        self.local.limpar()
        self.mensagens, self.ditos, self.linha, self.fim = [], set(), None, None
        self.privacidade = self.portao.chaves['privacidade']
        self.nao_guardar = False
        self.ultimo_fato = self.corrigindo = self.apagando = None

    def _retomar(self):
        linha = self.banco.executar('select id,fim,mensagens from conversas order by id desc limit 1').fetchone()
        if linha:
            guardado = json.loads(linha[2])
            self.linha, self.fim = linha[0], datetime.datetime.fromisoformat(linha[1])
            self.mensagens, self.privacidade = guardado['mensagens'], guardado['privacidade']
        marca = self.banco.executar("select valor from estado where chave='conversa:nao_guardar'").fetchone()
        if marca:
            quando = datetime.datetime.fromisoformat(marca[0])
            if self.agora() - quando <= PARADA:
                self.nao_guardar, self.fim = True, quando

    def _guardar(self):
        self.fim = self.agora()
        if self.nao_guardar:
            return self._marcar()
        dados = json.dumps({'privacidade': self.privacidade, 'mensagens': self.mensagens}, ensure_ascii=False)
        if self.linha:
            self.banco.executar('update conversas set fim=?,mensagens=? where id=?', (self.fim.isoformat(), dados, self.linha))
        else:
            self.linha = self.banco.executar('insert into conversas(inicio,fim,mensagens) values(?,?,?)',
                                             (self.fim.isoformat(), self.fim.isoformat(), dados)).lastrowid

    # só a hora, para o pedido sobreviver a um reinício enquanto a conversa durar
    def _marcar(self):
        self.fim = self.agora()
        self.banco.executar("insert or replace into estado values('conversa:nao_guardar',?)", (self.fim.isoformat(),))

    def _vencida(self):
        return self.fim is not None and self.agora() - self.fim > PARADA

    def _falar(self, texto, porque='você perguntou', quer='responder', **campos):
        self._ids += 1
        self.enviar('intencao', id=f'c{self._ids}', quer=quer, texto=texto, urgencia=1.0, validade=600, porque=porque, **campos)

    def responder(self, id, texto, modo, contexto=None, valido=lambda: True):
        if self.corrigindo:
            self.fatos.corrigir(self.corrigindo, texto)
            self._nova()
            self.corrigindo = None
            self.enviar('pensando', id=id, ligado=False)
            return self._falar('Corrigido.')
        trocas = sum(1 for m in self.mensagens if m['role'] == 'user' and m['content'][-1]['type'] == 'text')
        if self._vencida():
            self._nova()
        elif trocas >= TROCAS or self.privacidade != self.portao.chaves['privacidade']:
            manter = self.nao_guardar          # continua sendo a mesma conversa para você
            self._nova()
            self.nao_guardar = manter
        self.enviar('pensando', id=id, ligado=True)
        try:
            if contexto is not None:
                resposta = self.local.responder(texto, contexto, modo)
                self.fim = self.agora()
                if self.nao_guardar:
                    self._marcar()
                if not self.portao.chaves['dormindo'] and valido():
                    self._falar(resposta, self.local.fonte or 'você me perguntou localmente', pedido=id)
                if not valido():
                    self.local.limpar()
                    return None
                return resposta
            else:
                resposta = self._trocar(id, texto, modo, valido)
                if resposta and valido():
                    self._falar(resposta, pedido=id)
        finally:
            self.enviar('pensando', id=id, ligado=False)

    def _trocar(self, pedido, texto, modo, valido):
        antes = len(self.mensagens)
        so_dito = self.privacidade == 'fechado'
        local = self.agora().astimezone()
        blocos = [{'type': 'text', 'text': f'[agora: {local:%Y-%m-%d %H:%M}, {DIAS[local.weekday()]}]'}]
        lembrados = self.fatos.buscar(texto, so_dito=so_dito)
        if lembrados:
            self.ultimo_fato = lembrados[0].id
            self.fatos.usar([f.id for f in lembrados])
            novos = [f for f in lembrados if f.id not in self.ditos]
            self.ditos.update(f.id for f in novos)
            if novos:
                blocos.append({'type': 'text', 'text': 'Memórias sobre a pessoa:\n' + '\n'.join(f'- {f.texto}' for f in novos)})
        blocos.append({'type': 'text', 'text': texto})
        self.mensagens.append({'role': 'user', 'content': blocos})
        ferramentas = BASICAS
        for _ in range(VOLTAS):
            r = self.claude.pedir(modo, IDENTIDADE, self.mensagens, ferramentas=ferramentas)
            if not valido():
                del self.mensagens[antes:]
                return
            if r.falha:
                del self.mensagens[antes:]
                return r.falha
            self.mensagens.append({'role': 'assistant', 'content': r.conteudo})
            if r.parou_por != 'tool_use':
                self._guardar()
                return r.texto or 'Sem resposta. Acontece.'
            self.mensagens.append({'role': 'user', 'content': [
                {'type': 'tool_result', 'tool_use_id': b['id'], 'content': self._usar(b['name'], b['input'], so_dito)}
                for b in r.conteudo if b['type'] == 'tool_use']})
        del self.mensagens[antes:]
        return 'Dei voltas demais e não cheguei a lugar nenhum.'

    def _usar(self, nome, entrada, so_dito):
        try:
            if nome == 'lembrar':
                achados = self.fatos.buscar(entrada['busca'], so_dito=so_dito)
                return '\n'.join(f.texto for f in achados) or 'nada'
            if nome == 'anotar_fato':
                if self.nao_guardar:
                    return 'a pessoa pediu para não guardar'
                self.fatos.anotar(entrada['texto'], entrada['assunto'],
                                  'disse' if entrada['dito_pelo_usuario'] else 'deduzi')
                return 'guardado'
            return 'ferramenta indisponível'
        except (KeyError, ValueError, TypeError):
            return 'entrada inválida'

    def memoria(self, que):
        if que == 'listar':
            fatos = self.fatos.listar()
            return self._falar('; '.join(f'{f.texto} ({f.origem}, {f.certeza:.0%})' for f in fatos) or 'Nada ainda.')
        if que == 'nao_guarda':
            self.local.limpar()
            if self._vencida() or self.privacidade != self.portao.chaves['privacidade']:
                self._nova()
            self.nao_guardar = True
            self._marcar()
            return self._falar('Certo. Nada desta conversa vira memória.')
        if que == 'limpar':
            for tabela in ('fatos', 'opinioes', 'projetos', 'experimentos', 'habilidades', 'acoes', 'concessoes',
                           'monologo', 'conversas', 'estado'):
                # o que você desligou continua desligado
                sobra = " where chave not like 'liga:%'" if tabela == 'estado' else ''
                self.banco.executar(f'delete from {tabela}{sobra}')
            self.banco.executar('update envios set corpo=null')   # o custo fica, o texto não
            self.banco.executar("insert into fatos_busca(fatos_busca) values('optimize')")
            self.banco.executar('vacuum')
            for copia in self.banco._listar_copias() + glob.glob(os.path.join(self.banco.pasta, 'vida.corrompida-*.db')):
                os.remove(copia)
            self._nova()
            return self._falar('Apagado. Não sei mais nada sobre você.')
        if que == 'saiu':
            linhas = self.banco.executar('select quando,tipo,custo,corpo from envios where corpo is not null order by id desc limit 50').fetchall()
            if not linhas:
                return self._falar('Nada saiu daqui.')
            texto = '\n\n'.join(f'== {q} · {t} · US$ {c:.6f}\n{corpo}' for q, t, c, corpo in linhas)
            return self.enviar('pagina', titulo='O que saiu', texto=texto[:60000])
        if que == 'gasto':
            hoje = self.agora().isoformat()
            soma = lambda n: self.banco.executar('select coalesce(sum(custo),0) from envios where substr(quando,1,?)=?', (n, hoje[:n])).fetchone()[0]
            return self._falar(f'Hoje US$ {soma(10):.4f}; no mês US$ {soma(7):.4f}.')
        texto = self.ultimo_fato and self.fatos.texto(self.ultimo_fato)
        if not texto:
            return self._falar('Não usei nenhuma memória agora há pouco.')
        if que == 'errado':
            self.corrigindo = self.ultimo_fato
            return self._falar(f'Errado: «{texto}». O certo é o quê?')
        if self.apagando == self.ultimo_fato:
            self.fatos.esquecer(self.ultimo_fato)
            self.ultimo_fato = self.apagando = None
            self._nova()   # a memória apagada não pode continuar no histórico
            return self._falar('Esquecido.')
        self.apagando = self.ultimo_fato
        return self._falar(f'Vou apagar «{texto}». Também apago o texto guardado das conversas, o que lembro delas e o de `o que saiu`. Repita `esquece isso` para confirmar.')
