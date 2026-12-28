"""Experiência local: tempo da saída de uma janela de reunião até retomar o trabalho."""
import datetime
import json


class Pausas:
    CHAVE = 'projetos:pausa-local'
    OBJETIVO = 'Medir a pausa entre sair da janela de reunião e retomar o trabalho'
    BASE = 120

    def __init__(self, banco, portao, hoje):
        self.banco, self.portao, self.hoje = banco, portao, hoje

    def _ler(self):
        linha = self.banco.executar('select valor from estado where chave=?', (self.CHAVE,)).fetchone()
        return json.loads(linha[0]) if linha else {}

    def _salvar(self, dados):
        self.banco.executar('insert or replace into estado(chave,valor) values(?,?)',
                            (self.CHAVE, json.dumps(dados, separators=(',', ':'))))

    def _projeto(self):
        return self.banco.executar(
            "select id,situacao,prazo from projetos where dono='ele' and objetivo=?",
            (self.OBJETIVO,)).fetchone()

    def _permitido(self):
        p = self.portao.chaves
        return p['projetos'] is True and not p['dormindo'] and not p['escondido']

    def observar(self, msg):
        if type(msg.get('confirmado')) is not bool:
            return
        segundos = msg.get('segundos')
        if not self._permitido() or type(segundos) is not int or not 0 <= segundos <= 1800:
            return
        projeto = self._projeto()
        dados = self._ler()
        dia = self.hoje().isoformat()
        if not projeto:
            if not msg['confirmado']:
                return
            divergencias = dados.get('divergencias', 0)
            if abs(segundos - self.BASE) < 60:
                if divergencias:
                    self._salvar({})
                return
            if divergencias < 2:
                self._salvar({'divergencias': divergencias + 1})
                return
            ativos = self.banco.executar(
                "select count(*) from projetos where dono='ele' and situacao='ativo'").fetchone()[0]
            if ativos >= 3:
                return
            prazo = (self.hoje() + datetime.timedelta(days=14)).isoformat()
            self.banco.executar(
                "insert into projetos(dono,nome,objetivo,situacao,prazo) values('ele',?,?,'ativo',?)",
                ('Experiência local de pausa', self.OBJETIVO, prazo))
            self._salvar({'treino': 0, 'soma': 0, 'verificacao': 0, 'antes': 0, 'depois': 0,
                          'cedo_antes': 0, 'cedo_depois': 0})
            return
        if projeto[1] != 'ativo' or dia > projeto[2] or 'treino' not in dados:
            self.expirar()
            return
        if not msg['confirmado']:
            dados['saidas'] = dados.get('saidas', 0) + 1
            self._salvar(dados)
            return
        if dados['treino'] < 3:
            dados['soma'] += segundos
            dados['treino'] += 1
            if dados['treino'] == 3:
                dados['previsao'] = round(dados['soma'] / 3)
        else:
            # A hipótese fica congelada durante a verificação. Nenhum aviso é enviado.
            palpite = dados['previsao']
            dados['verificacao'] += 1
            dados['antes'] += abs(segundos - self.BASE)
            dados['depois'] += abs(segundos - palpite)
            dados['cedo_antes'] += int(segundos > self.BASE)
            dados['cedo_depois'] += int(segundos > palpite)
            if dados['verificacao'] == 3:
                dados['melhorou'] = dados['antes'] - dados['depois'] >= 90
                dados['simular'] = dados['melhorou'] and dados['cedo_depois'] <= dados['cedo_antes']
                self.banco.executar("update projetos set situacao='concluído' where id=?", (projeto[0],))
        self._salvar(dados)

    def expirar(self):
        if self._permitido():
            self.banco.executar(
                "update projetos set situacao='inconclusivo' where dono='ele' and objetivo=? "
                "and situacao='ativo' and prazo<?", (self.OBJETIVO, self.hoje().isoformat()))

    def apagar(self):
        self.banco.executar("delete from projetos where dono='ele' and objetivo=?", (self.OBJETIVO,))
        self.banco.executar('delete from estado where chave=?', (self.CHAVE,))

    def explicar(self):
        self.expirar()
        projeto = self._projeto()
        if not projeto:
            return ''
        _, situacao, prazo = projeto
        if situacao == 'vetado':
            return 'Você vetou a investigação de pausas. Parei de coletar resultados.'
        dados = self._ler()
        if situacao == 'inconclusivo' or 'treino' not in dados:
            return 'O prazo terminou sem medidas suficientes. Mantive a espera simulada de 120 s.'
        resumo = ('Depois de sair da janela de reunião, quanto dura a pausa até voltar ao trabalho? '
                  'Errei por pelo menos 60 s três vezes seguidas ao prever 120 s. '
                  f"Treino {dados['treino']}/3. Verificação {dados['verificacao']}/3. "
                  f"Saídas sem confirmação excluídas durante o estudo: {dados.get('saidas', 0)}. ")
        if 'previsao' in dados:
            resumo += f"Previsão em teste de {dados['previsao']} s. "
        if situacao == 'ativo':
            return resumo + f'Prazo até {prazo}.'
        if dados['verificacao'] != 3:
            return resumo + 'Projeto encerrado antes de validar a hipótese.'
        resumo += (f"Erro médio de {dados['antes']/3:.0f} s antes e {dados['depois']/3:.0f} s depois. ")
        if dados.get('simular'):
            resumo += (f"Na simulação, teria sugerido cedo demais em {dados['cedo_depois']} de 3 pausas "
                       f"em vez de {dados['cedo_antes']}. A espera real continua igual.")
        else:
            resumo += 'Resultado inconclusivo. Mantive a espera anterior.'
        return resumo + ' Para apagar o estudo, digite projetos esquecer pausa.'
