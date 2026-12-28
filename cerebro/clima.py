"""Previsão por cidade, com intervalo persistente e validade limitada."""
import datetime
import json
import re
import urllib.parse
import urllib.request

import filtro


class SemRedirecionamento(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args):
        return None


def buscar(url, dados):
    consulta = url + '?' + urllib.parse.urlencode(dados)
    with urllib.request.build_opener(SemRedirecionamento()).open(consulta, timeout=6) as resposta:
        return json.loads(resposta.read(128 * 1024))


class Clima:
    def __init__(self, banco, portao, buscar=buscar, agora=None):
        self.banco, self.portao, self.buscar = banco, portao, buscar
        self.agora = agora or (lambda: datetime.datetime.now(datetime.timezone.utc))
        portao.acao('clima', 1, 'internet', sai=True)

    def permitido(self, cidade):
        return self.portao.decidir('clima', cidade, 1, False) == 'livre'

    def consultar(self, cidade):
        if not isinstance(cidade, str) or not re.fullmatch(r"[^\W\d_][^\W\d_]*(?:[ .’'-][^\W\d_]+)*", cidade):
            return
        if len(cidade) > 80 or filtro.limpar(cidade)[1] or not self.permitido(cidade):
            return
        agora = int(self.agora().timestamp())
        linha = self.banco.executar("select valor from estado where chave='clima'").fetchone()
        cache = json.loads(linha[0]) if linha else {}
        if cache.get('cidade') != cidade:
            cache = {'cidade': cidade}
        if agora >= cache.get('tentativa', 0) + 1800:
            cache['tentativa'] = agora
            self.salvar(cache)
            try:
                if 'posicao' not in cache:
                    dados = self.buscar('https://geocoding-api.open-meteo.com/v1/search',
                                        {'name': cidade, 'count': 1})
                    lugar = dados['results'][0]
                    cache['posicao'] = {k: float(lugar[k]) for k in ('latitude', 'longitude')}
                if not self.permitido(cidade):
                    return
                atual = self.buscar('https://api.open-meteo.com/v1/forecast',
                                    dict(cache['posicao'], current='temperature_2m,weather_code'))['current']
                graus = float(atual['temperature_2m'])
                codigo = int(atual['weather_code'])
                if not -90 <= graus <= 65 or not 0 <= codigo <= 99:
                    raise ValueError()
                chuva = 51 <= codigo <= 67 or 80 <= codigo <= 82 or codigo >= 95
                cache['tempo'] = dict(temperatura=graus, chuva=chuva, validade=agora + 10800)
                self.salvar(cache)
            except (ValueError, TypeError, OSError, KeyError, IndexError, OverflowError):
                pass
        tempo = cache.get('tempo')
        if tempo and agora < tempo['validade'] and self.permitido(cidade):
            return tempo

    def salvar(self, cache):
        self.banco.executar("insert or replace into estado(chave,valor) values('clima',?)",
                            (json.dumps(cache),))

    def receber(self, msg, enviar):
        tempo = self.consultar(msg.get('cidade'))
        enviar('clima', id=msg.get('id'), tempo=tempo)
