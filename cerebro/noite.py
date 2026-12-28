"""Uma vez por dia, com você longe: manda em lote, busca depois. Contradição vira pergunta, nunca troca sozinha."""
import json

SISTEMA = ('Você organiza a memória de um assistente. Proponha fatos duráveis que se deduzem da lista, aponte '
           'contradições (com os números dos dois fatos e uma pergunta curta) e até 3 perguntas em aberto. '
           'Não invente. Listas vazias são uma resposta válida.')


def _objeto(**campos):
    return {'type': 'object', 'additionalProperties': False, 'required': list(campos), 'properties': campos}


_TEXTO, _NUMERO = {'type': 'string'}, {'type': 'integer'}
ESQUEMA = _objeto(
    propostos={'type': 'array', 'items': _objeto(texto=_TEXTO, assunto=_TEXTO)},
    contradicoes={'type': 'array', 'items': _objeto(a=_NUMERO, b=_NUMERO, pergunta=_TEXTO)},
    perguntas={'type': 'array', 'items': _TEXTO})


class Noite:
    def __init__(self, claude, fatos, banco, enviar, privacidade):
        self.claude, self.fatos, self.banco, self.enviar, self.privacidade = claude, fatos, banco, enviar, privacidade
        self.projetos = None

    def _ler(self, chave):
        linha = self.banco.executar('select valor from estado where chave=?', (chave,)).fetchone()
        return linha and linha[0]

    def _gravar(self, chave, valor):
        self.banco.executar('insert or replace into estado(chave,valor) values(?,?)', (chave, valor))

    def ausente(self, hoje):
        if self.privacidade() == 'fechado' or self._ler('noite') == hoje.isoformat() or self._ler('lote'):
            return
        fatos = self.fatos.listar()
        if not fatos:
            return
        conversas = self.banco.executar('select count(*) from conversas where substr(fim,1,10)=?', (hoje.isoformat(),)).fetchone()[0]
        pedido = f'Fatos:\n' + '\n'.join(f'{f.id}. {f.texto}' for f in fatos) + f'\n\nHoje houve {conversas} conversa(s).'
        lote = self.claude.enviar_lote('noite', SISTEMA, [{'role': 'user', 'content': pedido}], ESQUEMA)
        if lote:
            self._gravar('lote', lote)
            self._gravar('noite', hoje.isoformat())

    def buscar(self):
        lote = self._ler('lote')
        if not lote:
            return
        resposta = self.claude.buscar_lote(lote)
        if resposta is None:
            return
        self.banco.executar("delete from estado where chave='lote'")
        try:
            dados = resposta.dados
            if resposta.falha or not dados:
                return
            propostos = [(p['texto'].strip(), p['assunto']) for p in dados['propostos']]
            perguntas = [c['pergunta'] for c in dados['contradicoes']]
            abertas = dados.get('perguntas', [])
        except (KeyError, TypeError, AttributeError):
            return   # resultado torto não mexe na memória
        for texto, assunto in propostos[:10]:
            if texto:
                self.fatos.anotar(texto, assunto, 'deduzi')
        if isinstance(abertas, list) and abertas:
            if self.projetos:
                self.projetos.propor(abertas)
            if isinstance(abertas[0], str) and len(abertas[0]) <= 200:
                self._gravar('pesquisa:pergunta', abertas[0])
        if perguntas:
            self.enviar('intencao', id='n1', quer='comentar', texto=perguntas[0], urgencia=0.3, validade=43200,
                        porque='achei duas coisas que não batem')
