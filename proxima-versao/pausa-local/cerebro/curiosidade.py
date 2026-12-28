"""Dúvidas sobre o próximo momento. Só recebemos o alvo e três medidas normalizadas."""
import datetime
import json


class Curiosidade:
    CHAVE = 'projetos:curiosidade'
    NOME = 'Curiosidade local'
    # Os objetivos locais ficam fora da pesquisa de perguntas na internet.
    ALVOS = {
        'salto': 'Prever meu cansaço depois de um salto',
        'retorno': 'Prever se a digitação recomeça na volta de uma pausa',
    }
    PERGUNTAS = {
        'salto': 'Depois de pular, quanto cansaço vou sentir no próximo momento?',
        'retorno': 'Na volta de uma pausa, haverá digitação no próximo momento?',
    }

    def __init__(self, banco, portao, hoje):
        self.banco, self.portao, self.hoje = banco, portao, hoje

    def _permitido(self):
        p = self.portao.chaves
        return p['projetos'] is True and not (p['dormindo'] or p['escondido'])

    def _ler(self, alvo):
        item = self.banco.executar('select valor from estado where chave=?',
                                   (self.CHAVE + ':' + alvo,)).fetchone()
        return json.loads(item[0]) if item else {}

    def _salvar(self, alvo, dados):
        self.banco.executar('insert or replace into estado(chave,valor) values(?,?)',
                            (self.CHAVE + ':' + alvo, json.dumps(dados, separators=(',', ':'))))

    def _projeto(self, alvo):
        return self.banco.executar(
            "select id,situacao,prazo from projetos where dono='ele' and nome=? and objetivo=?",
            (self.NOME, self.ALVOS[alvo])).fetchone()

    def observar(self, msg):
        alvo = msg.get('alvo')
        if not self._permitido() or not isinstance(alvo, str) or alvo not in self.ALVOS:
            return
        previsto, real, desvio = (msg.get(c) for c in ('previsto', 'observado', 'discordancia'))
        if not all(type(x) in (float, int) and 0 <= x <= 1 for x in (previsto, real, desvio)):
            return
        if alvo == 'retorno' and real not in (0, 1):
            return
        projeto = self._projeto(alvo)
        if projeto and projeto[1] != 'ativo':
            return
        dados = self._ler(alvo)
        if not projeto:
            if desvio < .05:
                return
            hoje = self.hoje()
            if not dados or dados['limite'] < hoje.isoformat():
                dados = dict(n=0, previsto=0, real=0, erro=0, desvio=0,
                             limite=(hoje + datetime.timedelta(days=7)).isoformat())
            if dados['n'] >= 3:
                return
            dados['n'] += 1
            dados['previsto'] += previsto
            dados['real'] += real
            dados['erro'] += abs(real - previsto)
            dados['desvio'] += desvio
            if dados['n'] == 3:
                dados['ajuste'] = (dados['real'] - dados['previsto']) / 3
                # Um erro com direção consistente tem mais chance de ser corrigido.
                dados['prioridade'] = (dados['desvio'] / 3 + abs(dados['ajuste'])) / (1 + dados['erro'] / 3)
            self._salvar(alvo, dados)
            return

        if self.hoje().isoformat() > projeto[2]:
            self.expirar()
            return
        if 'ajuste' not in dados:
            return
        # A hipótese fica fixa e é avaliada apenas em observações posteriores.
        corrigido = max(0, min(1, previsto + dados['ajuste']))
        erro = abs(real - previsto)
        novo = abs(real - corrigido)
        dados['testes'] += 1
        dados['antes'] += erro
        dados['depois'] += novo
        dados['acertos'] += int(erro - novo >= .02 - 1e-9)
        if dados['testes'] == 3 and (dados['depois'] >= dados['antes'] or dados['acertos'] < 2):
            dados['rebaixado'] = True
        if dados['testes'] == 6:
            # Com tão poucas medições, uma melhora média isolada pode ser acaso.
            melhorou = dados['acertos'] == 6
            self.banco.executar("update projetos set situacao=? where id=? and situacao='ativo'",
                                ('concluído' if melhorou else 'inconclusivo', projeto[0]))
        self._salvar(alvo, dados)

    def expirar(self):
        if self._permitido():
            self.banco.executar(
                "update projetos set situacao='inconclusivo' where dono='ele' and nome=? "
                "and situacao='ativo' and prazo<?", (self.NOME, self.hoje().isoformat()))

    def avancar(self):
        if not self._permitido():
            return
        ativos = self.banco.executar(
            "select count(*) from projetos where dono='ele' and situacao='ativo'").fetchone()[0]
        if ativos >= 3:
            return
        hoje = self.hoje()
        opcoes = []
        for alvo in self.ALVOS:
            projeto = self._projeto(alvo)
            dados = self._ler(alvo)
            if projeto:
                if projeto[1] == 'ativo' and not dados.get('rebaixado'):
                    return
                continue
            if dados.get('n') == 3 and dados['limite'] >= hoje.isoformat():
                opcoes.append((dados['prioridade'], alvo, dados))
        if not opcoes:
            return
        _, alvo, dados = max(opcoes)
        prazo = (hoje + datetime.timedelta(days=14)).isoformat()
        dados.update(testes=0, antes=0, depois=0, acertos=0)
        self._salvar(alvo, dados)
        self.banco.executar(
            "insert into projetos(dono,nome,objetivo,situacao,prazo) values('ele',?,?,'ativo',?)",
            (self.NOME, self.ALVOS[alvo], prazo))

    def explicar(self):
        self.expirar()
        linhas = []
        for alvo, pergunta in self.PERGUNTAS.items():
            projeto = self._projeto(alvo)
            if not projeto:
                continue
            numero, situacao, prazo = projeto
            if situacao == 'vetado':
                linhas.append(f'{numero} · {pergunta} Você vetou esta pergunta.')
                continue
            d = self._ler(alvo)
            if 'testes' not in d:
                continue
            sinal = 'cansaço médio' if alvo == 'salto' else 'frequência de digitação'
            relato = (f"{numero} · {pergunta} Em três experiências, previ {d['previsto']/3:.1%} "
                      f"de {sinal} e observei {d['real']/3:.1%}. Discordância média de "
                      f"{100*d['desvio']/3:.1f} pontos. Minha hipótese foi corrigir a previsão em "
                      f"{100*d['ajuste']:+.1f} pontos. ")
            n = d['testes']
            if n:
                relato += (f"Em {n} de 6 verificações, o erro médio passou de {100*d['antes']/n:.1f} "
                           f"para {100*d['depois']/n:.1f} pontos. Ganhei pelo menos dois pontos "
                           f"em {d['acertos']} de {n}. ")
            if situacao == 'ativo':
                if d.get('rebaixado'):
                    relato += 'Reduzi a prioridade porque a melhora não se repetiu. '
                relato += f'Vou aguardar outra oportunidade até {prazo}. Para parar, digite projetos vetar {numero}.'
            elif situacao == 'concluído':
                relato += 'A correção melhorou a previsão na simulação. Mantive o modelo original.'
            else:
                relato += 'Resultado inconclusivo. Encerrei a pergunta sem alterar o modelo.'
            linhas.append(relato)
        return '\n\n'.join(linhas)
