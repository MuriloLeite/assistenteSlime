"""Uma conversa: o histórico só cresce, a memória nova entra como mensagem nova e tudo tem limite."""
import datetime
import json
import os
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
    _ferramenta('criar_lembrete', 'Cria um lembrete quando ela pedir.', texto=('string', 'do que lembrar'),
                quando=('string', 'hora local, AAAA-MM-DD HH:MM')),
]
ABERTAS = [_ferramenta('ver_agenda', 'Lembretes pendentes.'), _ferramenta('ver_tarefas', 'Tarefas abertas.')]


class Conversa:
    def __init__(self, claude, fatos, banco, portao, enviar, agora=None):
        self.claude, self.fatos, self.banco, self.portao, self.enviar = claude, fatos, banco, portao, enviar
        self.agora = agora or (lambda: datetime.datetime.now(datetime.timezone.utc))
        portao.acao('criar_lembrete', 2)
        self.agenda = {}
        self._ids = 0
        self.local = ConversaLocal(self)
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

    def _guardar(self):
        self.fim = self.agora()
        dados = json.dumps({'privacidade': self.privacidade, 'mensagens': self.mensagens}, ensure_ascii=False)
        if self.linha:
            self.banco.executar('update conversas set fim=?,mensagens=? where id=?', (self.fim.isoformat(), dados, self.linha))
        else:
            self.linha = self.banco.executar('insert into conversas(inicio,fim,mensagens) values(?,?,?)',
                                             (self.fim.isoformat(), self.fim.isoformat(), dados)).lastrowid

    def _falar(self, texto, porque='você perguntou', quer='responder', **campos):
        self._ids += 1
        self.enviar('intencao', id=f'c{self._ids}', quer=quer, texto=texto, urgencia=1.0, validade=600, porque=porque, **campos)

    def responder(self, id, texto, modo, contexto=None):
        if self.corrigindo:
            self.fatos.corrigir(self.corrigindo, texto)
            self._nova()
            self.corrigindo = None
            return self._falar('Corrigido.')
        trocas = sum(1 for m in self.mensagens if m['role'] == 'user' and m['content'][-1]['type'] == 'text')
        if ((self.fim and self.agora() - self.fim > PARADA) or trocas >= TROCAS
                or self.privacidade != self.portao.chaves['privacidade']):
            self._nova()
        self.enviar('pensando', id=id, ligado=True)
        try:
            if contexto is not None:
                resposta = self.local.responder(texto, contexto, modo)
                if not self.portao.chaves['dormindo']:
                    self._falar(resposta, self.local.fonte or 'você me perguntou localmente')
            else:
                self._falar(self._trocar(texto, modo))
        finally:
            self.enviar('pensando', id=id, ligado=False)

    def _trocar(self, texto, modo):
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
        ferramentas = BASICAS + (ABERTAS if self.privacidade == 'aberto' else [])
        for _ in range(VOLTAS):
            r = self.claude.pedir(modo, IDENTIDADE, self.mensagens, ferramentas=ferramentas)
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
            if nome == 'criar_lembrete':
                datetime.datetime.strptime(entrada['quando'], '%Y-%m-%d %H:%M')
                if self.portao.decidir('criar_lembrete', entrada['texto'], 2, False) != 'avisar':
                    return 'não posso criar agora'
                self._falar(entrada['texto'], 'você pediu', 'criar_lembrete', quando=entrada['quando'])
                return 'Pedido enviado. A confirmação de gravação será mostrada pelo aplicativo.'
            if nome in ('ver_agenda', 'ver_tarefas') and self.privacidade == 'aberto':
                return '\n'.join(self.agenda.get('lembretes' if nome == 'ver_agenda' else 'tarefas', [])) or 'vazio'
            return 'ferramenta indisponível'
        except (KeyError, ValueError, TypeError):
            return 'entrada inválida'

    def memoria(self, que):
        if que == 'listar':
            fatos = self.fatos.listar()
            return self._falar('; '.join(f'{f.texto} ({f.origem}, {f.certeza:.0%})' for f in fatos) or 'Nada ainda.')
        if que == 'nao_guarda':
            self.local.limpar()
            self.nao_guardar = True
            return self._falar('Certo. Nada desta conversa vira memória.')
        if que == 'limpar':
            for tabela in ('fatos', 'opinioes', 'projetos', 'experimentos', 'habilidades', 'acoes', 'concessoes',
                           'monologo', 'conversas', 'estado'):
                self.banco.executar(f'delete from {tabela}')
            self.banco.executar('update envios set corpo=null')   # o custo fica, o texto não
            self.banco.executar("insert into fatos_busca(fatos_busca) values('optimize')")
            self.banco.executar('vacuum')
            for copia in self.banco._listar_copias():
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
        return self._falar(f'Vou apagar «{texto}». Repita `esquece isso` para confirmar.')
