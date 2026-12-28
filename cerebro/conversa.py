"""Uma conversa: o histórico só cresce, a memória nova entra como mensagem nova e tudo tem limite."""
import datetime
import json
import os
import re
import uuid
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
        self._pendentes = {}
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

    def agenda_imediata(self, msg):
        if (self.corrigindo or self.portao.chaves['dormindo'] or self.portao.chaves['escondido'] or
                msg.get('modo') not in ('local','conversa',None) or not isinstance(msg.get('contexto'),dict)):
            return False
        resposta = self.consulta.agenda_imediata(str(msg.get('texto',''))[:4000], msg['contexto'])
        if resposta is None:
            return False
        pedido = msg.get('id')
        self.enviar('intencao', id='agenda-'+str(pedido), pedido=pedido, quer='responder', texto=resposta,
                    urgencia=1.0, validade=600, porque=self.consulta.fonte or 'você consultou a agenda')
        self.enviar('pensando', id=pedido, ligado=False)
        return True

    def responder(self, id, texto, modo, contexto=None, valido=lambda: True):
        if self.corrigindo:
            self.fatos.corrigir(self.corrigindo, texto)
            self._nova()
            self.corrigindo = None
            self.enviar('pensando', id=id, ligado=False)
            return self._falar('Corrigido.')
        trocas = sum(1 for m in self.mensagens if m['role'] == 'user' and m['content'][-1]['type'] == 'text')
        if ((self.fim and self.agora() - self.fim > PARADA) or trocas >= TROCAS
                or self.privacidade != self.portao.chaves['privacidade']):
            self._nova()
        self.enviar('pensando', id=id, ligado=True)
        try:
            if contexto is not None:
                resposta = self.local.responder(texto, contexto, modo)
                if not self.portao.chaves['dormindo'] and valido():
                    self._falar(resposta, self.local.fonte or 'você me perguntou localmente', pedido=id)
                if not valido():
                    self.local.limpar()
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
        direto = re.match(r'^(?:me lembr[ae](?:r)?|crie? um lembrete|agend[ae] um lembrete)\b', texto.strip(), re.I)
        pode_criar = direto and '?' not in texto and pedido is not None
        ferramentas = [f for f in BASICAS if f['name'] != 'criar_lembrete' or pode_criar]
        ferramentas += ABERTAS if self.privacidade == 'aberto' else []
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
            pedidos = [b for b in r.conteudo if b.get('name') == 'criar_lembrete']
            if pedidos:
                # Encerra a rodada antes que o modelo possa antecipar o resultado.
                del self.mensagens[antes:]
                if not pode_criar:
                    return 'Você quer que eu crie um lembrete?'
                if len(pedidos) != 1:
                    return 'Qual lembrete devo criar primeiro?'
                return self._propor_lembrete(pedido, texto, pedidos[0]['input'])
            self.mensagens.append({'role': 'user', 'content': [
                {'type': 'tool_result', 'tool_use_id': b['id'], 'content': self._usar(b['name'], b['input'], so_dito)}
                for b in r.conteudo if b['type'] == 'tool_use']})
        del self.mensagens[antes:]
        return 'Dei voltas demais e não cheguei a lugar nenhum.'

    def _propor_lembrete(self, pedido, original, entrada):
        pergunta = 'O que devo lembrar e em qual dia e horário?'
        try:
            texto = entrada['texto'].strip()
            quando = entrada['quando']
            data = datetime.datetime.strptime(quando, '%Y-%m-%d %H:%M')
        except (KeyError, TypeError, AttributeError, ValueError):
            return pergunta
        horas = re.findall(r'\b(\d{1,2})(?:h(\d{2})?|:(\d{2}))\b', original, re.I)
        if not texto or len(horas) != 1 or quando != data.strftime('%Y-%m-%d %H:%M'):
            return pergunta
        if re.search(r'\b(?:ou|talvez|se der)\b', original, re.I):
            return pergunta
        h, m, mm = horas[0]
        if (int(h), int(m or mm or 0)) != (data.hour, data.minute):
            return pergunta
        hoje = self.agora().astimezone().date()
        dias = re.findall(r'\b(hoje|amanh[ãa]|\d{4}-\d{2}-\d{2})\b', original.lower())
        if len(dias) != 1:
            return pergunta
        dia = {'hoje': hoje.isoformat(), 'amanhã': (hoje + datetime.timedelta(days=1)).isoformat()}
        if dia.get(dias[0].replace('amanha', 'amanhã'), dias[0]) != data.date().isoformat():
            return pergunta
        if self.portao.decidir('criar_lembrete', texto, 2, False) != 'avisar':
            return 'Não posso criar um lembrete agora.'
        proposta = uuid.uuid4().hex
        self._pendentes[proposta] = (pedido, quando)
        if len(self._pendentes) > 128:
            del self._pendentes[next(iter(self._pendentes))]
        self.enviar('intencao', id=proposta, pedido=pedido, quer='criar_lembrete', texto=texto,
                    quando=quando, urgencia=1.0, validade=600, porque='você pediu')

    def resultado_lembrete(self, msg):
        proposta = msg.get('id')
        if self._pendentes.get(proposta) != (msg.get('pedido'), msg.get('quando')):
            return False
        if msg.get('como') == 'salvo' and not msg.get('lembrete'):
            return False
        if msg.get('como') not in ('salvo', 'falhou'):
            return False
        del self._pendentes[proposta]
        return True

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
                # o que você desligou continua desligado
                sobra = " where chave not like 'liga:%'" if tabela == 'estado' else ''
                self.banco.executar(f'delete from {tabela}{sobra}')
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
        return self._falar(f'Vou apagar «{texto}». Também apago o texto guardado das conversas e de `o que saiu`. Repita `esquece isso` para confirmar.')
