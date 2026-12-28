"""Valida somente a linguagem fechada de movimentos."""
import datetime
import json
import random

ACOES = ('pular', 'esticar', 'olhar', 'brilhar', 'falar', 'esperar')


def validar(passos):
    if not isinstance(passos, list) or not 1 <= len(passos) <= 8:
        raise ValueError('Use de um a oito passos.')
    total = 0
    for passo in passos:
        if not isinstance(passo, dict) or passo.get('faz') not in ACOES:
            raise ValueError('Movimento desconhecido.')
        fala = passo['faz'] == 'falar'
        chaves = {'faz', 'forca', 'dura'} | ({'texto'} if fala else set())
        if passo.keys() != chaves:
            raise ValueError('Campos inválidos.')
        for campo, minimo, maximo in [('forca', 0, 1), ('dura', 0.2, 3)]:
            valor = passo[campo]
            if type(valor) not in (float, int) or not minimo <= valor <= maximo:
                raise ValueError('Número fora do intervalo.')
        if fala:
            texto = passo['texto']
            if not isinstance(texto, str) or not texto.strip() or len(texto.encode('utf-16-le')) > 120 or not texto.isprintable():
                raise ValueError('Fala inválida.')
        total += passo['dura']
    if total > 15:
        raise ValueError('Duração acima de 15 segundos.')
    return passos


class Movimentos:
    def __init__(self, banco, hoje=None):
        self.banco = banco
        self.hoje = hoje or datetime.date.today

    def propor(self, passos):
        validar(passos)
        semana = self.hoje().isocalendar()
        chave = f'movimentos:{semana.year}-{semana.week:02d}'
        linha = self.banco.executar('select valor from estado where chave=?', (chave,)).fetchone()
        if linha and int(linha[0]) >= 2:
            raise ValueError('Já houve duas propostas nesta semana.')
        self.banco.executar('insert or replace into estado(chave,valor) values(?,?)',
                            (chave, str(1 + (int(linha[0]) if linha else 0))))
        return json.dumps(passos, ensure_ascii=False)

    def inventar(self):
        # Uma variação local de gestos, sem ferramentas nem texto de terceiros.
        gestos = random.sample(('pular', 'esticar', 'olhar', 'brilhar'), 3)
        passos = [dict(faz=gesto, forca=round(random.uniform(0.45, 1), 2),
                       dura=round(random.uniform(0.6, 1.5), 2)) for gesto in gestos]
        passos.insert(1, dict(faz='esperar', forca=0, dura=0.3))
        passos.append(dict(faz='falar', forca=0.5, dura=1.5,
                           texto=random.choice(('Tcharam!', 'Viu isso?', 'Ainda estou treinando.'))))
        return self.propor(passos)

    def receber(self, msg, enviar):
        if msg.get('acao') != 'inventar':
            return
        try:
            enviar('movimento', id=msg.get('id'), dados=self.inventar())
        except ValueError as erro:
            enviar('movimento', id=msg.get('id'), erro=str(erro))
