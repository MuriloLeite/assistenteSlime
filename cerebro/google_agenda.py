"""Google Agenda em memória. O processo do cérebro é o único dono da credencial."""
import base64
import datetime as dt
import hashlib
import json
import os
import re
import secrets
import threading
import time
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.error import HTTPError
from urllib.parse import parse_qs, urlencode, urlsplit
from urllib.request import HTTPRedirectHandler, Request, build_opener

from arquivos import _caminho
from cofre import Cofre
from filtro import limpar

ESCOPO = 'https://www.googleapis.com/auth/calendar.events.owned.readonly'
AUTORIZAR = 'https://accounts.google.com/o/oauth2/v2/auth'
TOKEN = 'https://oauth2.googleapis.com/token'
REVOGAR = 'https://oauth2.googleapis.com/revoke'
EVENTOS = 'https://www.googleapis.com/calendar/v3/calendars/primary/events'
FALTA = 'Use google agenda conectar e selecione o JSON do cliente OAuth para computador.'


class SemRedirecionamento(HTTPRedirectHandler):
    def redirect_request(self, *args):
        return None


def solicitar(url, campos=None, acesso=None):
    dados = urlencode(campos).encode('ascii') if campos is not None else None
    pedido = Request(url, data=dados)
    if acesso:
        pedido.add_header('Authorization', 'Bearer ' + acesso)
    with build_opener(SemRedirecionamento).open(pedido, timeout=12) as resposta:
        corpo = resposta.read(1024*1024 + 1)
        if len(corpo) > 1024*1024:
            raise ValueError('Resposta grande demais.')
        return json.loads(corpo) if corpo else {}


def cliente(caminho):
    arquivo = _caminho(caminho)
    if arquivo.suffix.lower() != '.json' or arquivo.stat().st_size > 32768:
        raise ValueError('Cliente inválido.')
    dados = json.loads(arquivo.read_text(encoding='utf-8-sig'))['installed']
    id, segredo = dados['client_id'], dados['client_secret']
    if not re.fullmatch(r'[a-zA-Z0-9_-]+\.apps\.googleusercontent\.com', id) or not isinstance(segredo, str) or not segredo:
        raise ValueError('Cliente inválido.')
    return {'client_id': id, 'client_secret': segredo}


def autorizar(id, ativo):
    estado = secrets.token_urlsafe(32)
    verificador = secrets.token_urlsafe(64)
    desafio = base64.urlsafe_b64encode(hashlib.sha256(verificador.encode()).digest()).decode().rstrip('=')
    retorno = {}

    class Receber(BaseHTTPRequestHandler):
        timeout = 2

        def log_message(self, *args):
            pass

        def do_GET(self):
            url = urlsplit(self.path)
            dados = parse_qs(url.query)
            certo = (url.path == '/' and self.headers.get('Host') == endereco[7:-1]
                     and secrets.compare_digest(dados.get('state', [''])[0].encode(), estado.encode()))
            if certo:
                retorno['codigo'] = dados.get('code', [''])[0]
            self.send_response(200 if certo else 400)
            self.send_header('Content-Type', 'text/plain; charset=utf-8')
            self.send_header('Cache-Control', 'no-store')
            self.end_headers()
            self.wfile.write('Volte ao Slime para conferir o resultado.'.encode())

    with HTTPServer(('127.0.0.1', 0), Receber) as servidor:
        servidor.timeout = 0.5
        endereco = 'http://127.0.0.1:%d/' % servidor.server_port
        parametros = dict(client_id=id, redirect_uri=endereco, response_type='code', scope=ESCOPO,
                          access_type='offline', prompt='consent', state=estado, code_challenge=desafio,
                          code_challenge_method='S256', include_granted_scopes='false')
        os.startfile(AUTORIZAR + '?' + urlencode(parametros))
        fim = time.monotonic() + 180
        while ativo() and not retorno and time.monotonic() < fim:
            servidor.handle_request()
    if not retorno.get('codigo') or not ativo():
        raise ValueError('Autorização cancelada ou vencida.')
    return dict(grant_type='authorization_code', code=retorno['codigo'], redirect_uri=endereco,
                code_verifier=verificador)


def validar_token(dados):
    if (dados.get('scope', '').split() != [ESCOPO] or dados.get('token_type', '').lower() != 'bearer'
            or not dados.get('access_token')):
        raise ValueError('Permissão diferente de leitura.')


def listar(acesso, agora, pedir):
    campos = dict(timeMin=agora.isoformat(), timeMax=(agora+dt.timedelta(days=7)).isoformat(),
                  singleEvents='true', orderBy='startTime', maxResults=100, showDeleted='false',
                  fields='nextPageToken,items(start,end,summary,status,visibility)')
    dados = pedir(EVENTOS + '?' + urlencode(campos), acesso=acesso)
    linhas = []
    for item in dados['items'][:100]:
        if item.get('status') == 'cancelled':
            continue
        inicio = item['start']
        if 'dateTime' in inicio:
            data = dt.datetime.fromisoformat(inicio['dateTime'])
            if data.tzinfo is None:
                continue
            quando = data.astimezone().strftime('%d/%m %H:%M')
        else:
            quando = dt.date.fromisoformat(inicio['date']).strftime('%d/%m') + ' · Dia inteiro'
        titulo = item.get('summary', 'Sem título') if item.get('visibility') not in ('private','confidential') else 'Ocupado'
        titulo = limpar(' '.join(titulo.split())[:150])[0]
        titulo = re.sub(r'[\x00-\x1f\x7f\u202a-\u202e\u2066-\u2069]', '', titulo)
        linhas.append(quando + '  ·  ' + titulo)
    if dados.get('nextPageToken'):
        linhas.append('Exibindo os primeiros 100 eventos.')
    return '\n'.join(linhas) or 'Nenhum evento nos próximos sete dias.'


class GoogleAgenda:
    def __init__(self, portao, enviar, cofre=None, pedir=solicitar, consentir=autorizar):
        self.portao, self.enviar = portao, enviar
        self.cofre = cofre or Cofre('Slime-8/GoogleAgenda')
        self.pedir, self.consentir = pedir, consentir
        self.portao.acao('google_agenda', 1, chave='internet', sai=True)
        self.geracao = 0
        self.trava = threading.Lock()
        self.ocupado = False
        self.desligando = False

    def permitido(self):
        return (self.portao.decidir('google_agenda', 'primary', 1, False) == 'livre'
                and self.portao.chaves['escondido'] is False)

    def cancelar(self):
        with self.trava:
            self.geracao += 1
            self.ocupado = self.desligando
            self.enviar('google_agenda', limpar=True)

    def revogar(self, token):
        try:
            self.pedir(REVOGAR, {'token': token})
        except (OSError, ValueError):
            return False
        return True

    def executar(self, acao, caminho, geracao):
        def ativo():
            return self.geracao == geracao and self.permitido()

        salvo = self.cofre.ler()
        if acao == 'desligar':
            self.cofre.apagar()
            if salvo and (not self.permitido() or not self.revogar(json.loads(salvo)['refresh_token'])):
                return 'Acesso local removido. Revogue o acesso também na sua Conta Google.'
            return 'Google Agenda desligado. Acesso local removido.'
        if not ativo():
            return 'Ative a internet e deixe o Slime visível e acordado.'
        if acao == 'conectar':
            if salvo:
                return 'Já existe uma conexão. Desligue antes de trocar de conta.'
            app = cliente(caminho)
            campos = self.consentir(app['client_id'], ativo)
        else:
            if not salvo:
                return FALTA
            app = json.loads(salvo)
            campos = {'grant_type': 'refresh_token'}
        if not ativo():
            return
        try:
            dados = self.pedir(TOKEN, {**app, **campos})
        except HTTPError as erro:
            if acao == 'ler' and erro.code == 400 and ativo():
                self.cofre.apagar()
                return 'Acesso expirado ou revogado. ' + FALTA
            raise
        try:
            validar_token(dados)
            if acao == 'conectar':
                app['refresh_token'] = dados['refresh_token']
                if not isinstance(app['refresh_token'], str) or not app['refresh_token']:
                    raise ValueError('Falta a autorização de renovação.')
                with self.trava:
                    if ativo():
                        self.cofre.gravar(json.dumps(app))
                    else:
                        raise ValueError('Conexão cancelada.')
        except (KeyError, ValueError, OSError, TypeError, AttributeError):
            if ativo():
                self.cofre.apagar()
            token = dados.get('refresh_token') or app.get('refresh_token') or dados.get('access_token')
            if token and (not self.permitido() or not self.revogar(token)):
                return 'Acesso recusado. Revogue a conexão na sua Conta Google.'
            return 'Acesso recusado. O Slime aceita somente a permissão de leitura solicitada.'
        if ativo():
            try:
                return listar(dados['access_token'], dt.datetime.now(dt.timezone.utc), self.pedir)
            except HTTPError as erro:
                if erro.code == 401 and ativo():
                    self.cofre.apagar()
                    return 'Acesso revogado. ' + FALTA
                raise

    def receber(self, msg):
        acao = msg.get('acao')
        if acao not in ('conectar', 'ler', 'desligar'):
            return
        if acao == 'desligar':
            self.cancelar()
        with self.trava:
            if self.ocupado:
                self.enviar('google_agenda', texto='Já existe uma consulta em andamento.')
                return
            self.ocupado = True
            self.desligando = acao == 'desligar'
            geracao = self.geracao

        def trabalho():
            try:
                texto = self.executar(acao, msg.get('caminho'), geracao)
            except (OSError, ValueError, TypeError, KeyError, AttributeError, OverflowError):
                texto = ('Não consegui remover o acesso. Confira o Cofre do Windows e sua Conta Google.'
                         if acao == 'desligar' else 'Confira o cliente OAuth, a autorização e a conexão com o Google.')
            with self.trava:
                if acao == 'desligar':
                    self.desligando = self.ocupado = False
                if geracao == self.geracao:
                    self.ocupado = False
                    if texto:
                        self.enviar('google_agenda', texto=texto, externo=True, origem='Google Agenda',
                                    desligado=acao == 'desligar')

        threading.Thread(target=trabalho, daemon=True).start()
