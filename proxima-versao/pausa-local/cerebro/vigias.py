"""Vigias HTTPS, com confirmação local e leitura limitada a texto público."""
import datetime
import hashlib
import http.client
import ipaddress
import json
import socket
import ssl
import urllib.robotparser
import uuid
from html.parser import HTMLParser
from urllib.parse import urljoin, urlsplit

from pesquisa import fonte

LIMITE = 1024 * 1024
AGENTE = 'Slime/8.0'


class Texto(HTMLParser):
    def __init__(self):
        super().__init__()
        self.partes = []
        self.ignorar = 0

    def handle_starttag(self, tag, attrs):
        if tag in ('script', 'style', 'template', 'noscript'):
            self.ignorar += 1

    def handle_endtag(self, tag):
        if self.ignorar and tag in ('script', 'style', 'template', 'noscript'):
            self.ignorar -= 1

    def handle_data(self, data):
        if not self.ignorar:
            self.partes.extend(data.split())


def endereco(url):
    if not fonte(url):
        raise ValueError('Use um endereço HTTPS público, sem parâmetros.')
    u = urlsplit(url)
    if not u.path.isascii() or u.hostname.endswith(('.lan', '.home', '.corp', '.intranet')):
        raise ValueError('Endereço indisponível.')
    return u


def resolver(host):
    ips = [ipaddress.ip_address(item[4][0]) for item in socket.getaddrinfo(host, 443, type=socket.SOCK_STREAM)]
    if not ips or any(not ip.is_global or ip.is_multicast or ip.is_reserved or ip.is_loopback
                      or ip.is_link_local or ip.is_unspecified for ip in ips):
        raise ValueError('Destino interno.')
    return str(ips[0])


class Conexao(http.client.HTTPSConnection):
    def connect(self):
        ip = resolver(self.host)
        with socket.create_connection((ip, 443), timeout=self.timeout) as sock:
            self.sock = ssl.create_default_context().wrap_socket(sock, server_hostname=self.host)


def baixar(url):
    u = endereco(url)
    con = Conexao(u.hostname, timeout=6)
    try:
        con.request('GET', u.path or '/', headers={'User-Agent': AGENTE, 'Accept-Encoding': 'identity'})
        resposta = con.getresponse()
        if resposta.status in (301, 302, 303, 307, 308):
            return resposta.status, resposta.getheader('Location', ''), ''
        if resposta.status == 404:
            return 404, '', ''
        if resposta.status != 200 or resposta.getheader('Content-Encoding', 'identity') != 'identity':
            raise ValueError('Resposta indisponível.')
        if resposta.getheader('Content-Type', '').split(';')[0].lower() not in ('text/plain', 'text/html'):
            raise ValueError('Só texto.')
        dados = resposta.read(LIMITE+1)
        if len(dados) > LIMITE:
            raise ValueError('Página maior que 1 MB.')
        return 200, '', dados.decode('utf-8', errors='replace')
    finally:
        con.close()


def ler(url, buscar=baixar):
    for _ in range(4):
        u = endereco(url)
        status, _, regras = buscar('https://' + u.hostname + '/robots.txt')
        if status == 200:
            robo = urllib.robotparser.RobotFileParser()
            robo.parse(regras.splitlines())
            if not robo.can_fetch(AGENTE, url):
                raise ValueError('Página bloqueada pelo robots.txt.')
        elif status != 404:
            raise ValueError('Não consegui verificar robots.txt.')
        status, destino, pagina = buscar(url)
        if status == 200:
            parser = Texto()
            parser.feed(pagina)
            parser.close()
            return ' '.join(parser.partes)
        if status not in (301, 302, 303, 307, 308) or not destino:
            raise ValueError('Página indisponível.')
        url = urljoin(url, destino)
    raise ValueError('Redirecionamentos demais.')


class Vigias:
    def __init__(self, banco, portao, buscar=baixar, agora=None):
        self.banco, self.portao, self.buscar = banco, portao, buscar
        self.agora = agora or (lambda: datetime.datetime.now(datetime.timezone.utc))
        self.portao.acao('vigiar', 1, 'internet', sai=True)
        self.oferecidos = set()

    def lista(self):
        return [json.loads(v) for v, in self.banco.executar(
            "select valor from estado where chave like 'vigia:%' order by chave")]

    def guardar(self, vigia):
        self.banco.executar('insert or replace into estado(chave,valor) values(?,?)',
                            ('vigia:'+vigia['url'], json.dumps(vigia, ensure_ascii=False)))

    def adicionar(self, url):
        endereco(url)
        lista = self.lista()
        if any(v['url'] == url for v in lista):
            return 'Esse endereço já está na lista.'
        if len(lista) >= 10:
            return 'Já há dez vigias.'
        self.guardar(dict(url=url, falhas=0, ultima=0, assinatura=''))
        return 'Vigia confirmado. A primeira leitura serve de referência.'

    def _oferecer(self, vigia, agora, enviar):
        aviso = vigia.get('aviso')
        if not aviso:
            return
        id = aviso['id']
        if aviso['ate'] <= agora:
            del vigia['aviso']
            self.guardar(vigia)
            self.oferecidos.discard(id)
            return
        if id in self.oferecidos:
            return
        url = vigia['url']
        if self.portao.decidir('vigiar', url, 1, False) != 'livre':
            return
        pausado = aviso['tipo'] == 'pausa'
        texto = 'Vigia pausado após três falhas. ' if pausado else 'O texto da página mudou. '
        motivo = 'não consegui ler a página' if pausado else 'você pediu para acompanhar essa página'
        enviar('intencao', id=id, quer='avisar', texto=texto+url, porque=motivo,
               validade=aviso['ate']-agora, ate=aviso['ate'], origem='vigia', referencia=url, evento=aviso['tipo'])
        self.oferecidos.add(id)

    def reagir(self, msg):
        id = msg.get('id')
        if id not in self.oferecidos:
            return
        if msg.get('como') in ('cancelada', 'adiada'):
            self.oferecidos.discard(id)
        elif msg.get('como') in ('entregue', 'vencida'):
            for vigia in self.lista():
                if vigia.get('aviso', {}).get('id') == id:
                    del vigia['aviso']
                    self.guardar(vigia)
                    break
            self.oferecidos.discard(id)

    def verificar(self, enviar):
        if self.portao.decidir('vigiar', '', 1, False) != 'livre':
            return
        agora = int(self.agora().timestamp())
        lista = self.lista()
        for vigia in lista:
            self._oferecer(vigia, agora, enviar)
        linha = self.banco.executar("select valor from estado where chave='vigias:hora'").fetchone()
        if linha and agora < int(linha[0])+3600:
            return
        disponiveis = [v for v in lista if v['falhas'] < 3]
        if not disponiveis:
            return
        vigia = min(disponiveis, key=lambda v: v['ultima'])
        self.banco.executar("insert or replace into estado(chave,valor) values('vigias:hora',?)", (str(agora),))
        vigia['ultima'] = agora
        url = vigia['url']
        evento = None
        try:
            texto = ler(url, self.buscar)
            if self.portao.decidir('vigiar', url, 1, False) != 'livre':
                return
            assinatura = hashlib.sha256(texto.encode()).hexdigest()
            mudou = vigia['assinatura'] and vigia['assinatura'] != assinatura
            vigia.update(assinatura=assinatura, falhas=0)
            if mudou:
                evento = 'mudanca'
        except (OSError, ValueError, http.client.HTTPException):
            vigia['falhas'] += 1
            if vigia['falhas'] == 3:
                evento = 'pausa'
        if evento:
            vigia['aviso'] = dict(id='vigia'+uuid.uuid4().hex, ate=agora+3600, tipo=evento)
        # Uma única escrita SQLite torna a assinatura e o aviso indivisíveis.
        self.guardar(vigia)
        if evento:
            self._oferecer(vigia, agora, enviar)

    def receber(self, msg, enviar):
        acao = msg.get('acao')
        if acao == 'verificar':
            self.verificar(enviar)
            return
        if acao == 'adicionar':
            try:
                texto = self.adicionar(msg.get('url'))
            except ValueError:
                texto = 'Use um endereço HTTPS público, sem parâmetros.'
        elif acao == 'remover':
            for vigia in self.lista():
                if vigia['url'] == msg.get('url') and vigia.get('aviso'):
                    self.oferecidos.discard(vigia['aviso']['id'])
            self.banco.executar("delete from estado where chave=?", ('vigia:'+str(msg.get('url')),))
            texto = 'Vigia removido.'
        elif acao == 'listar':
            texto = '\n'.join(('Pausado' if v['falhas'] == 3 else 'Ativo')+' · '+v['url'] for v in self.lista())
            texto = texto or 'Nenhum vigia.'
        else:
            return
        enviar('vigias', texto=texto)
