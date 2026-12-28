"""Projetos de acompanhamento local de perguntas abertas."""
import datetime
from pausas import Pausas
from curiosidade import Curiosidade


class Projetos:
    def __init__(self, banco, portao, hoje=None):
        self.banco, self.portao = banco, portao
        self.hoje = hoje or datetime.date.today
        self.pausas = Pausas(banco, portao, self.hoje)
        self.curiosidade = Curiosidade(banco, portao, self.hoje)

    def propor(self, perguntas):
        if not self.portao.chaves.get('projetos') or self.portao.chaves['dormindo']:
            return
        ativos = self.banco.executar(
            "select count(*) from projetos where dono='ele' and situacao='ativo'").fetchone()[0]
        for pergunta in perguntas[:3]:
            if ativos >= 3:
                break
            if not isinstance(pergunta, str) or not 3 <= len(pergunta) <= 200 or not pergunta.endswith('?'):
                continue
            if self.banco.executar("select 1 from projetos where objetivo=?", (pergunta,)).fetchone():
                continue
            prazo = self.hoje() + datetime.timedelta(days=14)
            self.banco.executar(
                "insert into projetos(dono,nome,objetivo,situacao,prazo) values('ele',?,?,'ativo',?)",
                ('Verificar se há resposta na memória', pergunta, prazo.isoformat()))
            ativos += 1

    def avancar(self, energia, enviar):
        hoje = self.hoje()
        dia = hoje.isoformat()
        if self.portao.chaves['dormindo'] or self.portao.chaves['escondido'] or not self.portao.chaves.get('projetos'):
            return
        self.pausas.expirar()
        self.curiosidade.expirar()
        self.banco.executar("update projetos set situacao='abandonado' where dono='ele' and situacao='ativo' and prazo<?",
                            (dia,))
        self.curiosidade.avancar()
        if energia > 0 and not self.banco.executar(
                "select 1 from projetos where dono='ele' and avancou_em>=?", (dia,)).fetchone():
            atual = self.banco.executar(
                "select id,objetivo from projetos where dono='ele' and situacao='ativo' "
                "and objetivo<>? and nome<>? order by avancou_em,id limit 1",
                (Pausas.OBJETIVO, Curiosidade.NOME)).fetchone()
            if atual:
                id, pergunta = atual
                resposta = self.banco.executar(
                    "select 1 from fatos where origem='disse' and ate is null and assunto=? and texto<>?",
                    (pergunta, pergunta)).fetchone()
                self.banco.executar("update projetos set avancou_em=?,situacao=? where id=?",
                                    (dia, 'concluído' if resposta else 'ativo', id))
        if hoje.weekday() == 6 and not self.banco.executar(
                "select 1 from estado where chave='projetos:domingo' and valor>=?", (dia,)).fetchone():
            self.banco.executar("insert or replace into estado(chave,valor) values('projetos:domingo',?)", (dia,))
            estados = self.banco.executar(
                "select situacao,count(*) from projetos where dono='ele' group by situacao order by situacao")
            resumo = ', '.join(f'{total} {estado}' for estado, total in estados) or 'nenhum projeto'
            enviar('intencao', id='projetos'+dia, quer='comentar',
                   texto=f'Meus projetos até hoje: {resumo}. Digite projetos para ver os detalhes.',
                   porque='é domingo', validade=3600)

    def receber(self, msg, enviar):
        if msg.get('acao') == 'curiosidade':
            enviar('motivo_curiosidade', texto=self.curiosidade.explicar() or
                   'Ainda não tenho três experiências comparáveis para investigar.')
            return
        if msg.get('acao') == 'apagar_pausa':
            self.pausas.apagar()
        if msg.get('acao') == 'motivo_pausa':
            enviar('motivo_pausa', texto=self.pausas.explicar() or 'Ainda não tenho uma investigação de pausas.')
            return
        self.pausas.expirar()
        if msg.get('acao') == 'veto':
            self.banco.executar("update projetos set situacao='vetado' where dono='ele' and id=? and situacao='ativo'",
                                (msg.get('id'),))
        if msg.get('acao') == 'responder':
            id = msg.get('id')
            texto = msg.get('texto')
            linha = self.banco.executar("select objetivo from projetos where dono='ele' and id=? and situacao='ativo'",
                                        (id,)).fetchone()
            if (linha and linha[0] != Pausas.OBJETIVO and linha[0] not in Curiosidade.ALVOS.values()
                    and isinstance(texto, str) and 1 <= len(texto.strip()) <= 400):
                self.banco.executar("update projetos set situacao='concluído' where id=?", (id,))
                self.banco.executar("insert or replace into estado(chave,valor) values(?,?)",
                                    ('projeto:resposta:'+str(id), texto.strip()))
        linhas = []
        for dono, titulo in [('voce','Seus projetos'), ('ele','Projetos do Slime')]:
            linhas.append(titulo)
            itens = self.banco.executar(
                'select id,objetivo,situacao,prazo,avancou_em from projetos where dono=? order by id desc', (dono,))
            entradas = [f'{id} · {objetivo} · {situacao} · {prazo}' + (f' · revisado em {data}' if data else '')
                        for id,objetivo,situacao,prazo,data in itens]
            linhas.extend(entradas or ['Nenhum.'])
        explicacao = self.pausas.explicar()
        duvidas = self.curiosidade.explicar()
        if duvidas:
            linhas.extend(['', 'Perguntas que posso testar sozinho', duvidas])
        if explicacao:
            linhas.extend(['', explicacao])
            enviar('projetos', texto='\n'.join(linhas), pausa=explicacao)
        else:
            enviar('projetos', texto='\n'.join(linhas))
