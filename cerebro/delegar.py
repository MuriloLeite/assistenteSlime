"""Uma delegação por vez, autorizada para uma pasta e uma pergunta específicas."""
import datetime as dt
import json
import secrets
import shutil
import subprocess
import threading

from arquivos import _caminho
from filtro import limpar


class Delegar:
    def __init__(self, portao, pastas, enviar):
        self.portao, self.pastas, self.enviar = portao, pastas, enviar
        self.pedido = self.processo = None
        self.trava = threading.Lock()
        portao.acao('delegar', 3, sai=True)

    def permitido(self):
        chaves = self.portao.chaves
        return (chaves['claude'] and chaves['internet'] and chaves['privacidade'] == 'aberto'
                and self.portao.decidir('delegar', '', 3, False) == 'perguntar')

    def cancelar(self):
        with self.trava:
            self.pedido = None
            if self.processo and self.processo.poll() is None:
                self.processo.kill()

    def receber(self, msg):
        acao = msg.get('acao')
        if acao == 'cancelar':
            self.cancelar()
            return
        if not self.permitido():
            return self.enviar('acao', texto='A delegação exige internet, Claude e privacidade aberta.')
        if acao == 'propor':
            exe = shutil.which('claude.exe')
            if not exe:
                return self.enviar('acao', texto='Instale o Claude Code para delegar.')
            try:
                pasta = _caminho(msg['pasta'])
                texto = msg['texto']
                if (not pasta.is_dir() or not self.pastas._autorizado(pasta)
                        or not isinstance(texto, str) or not 1 <= len(texto.strip()) <= 4000
                        or not texto.isprintable() or limpar(texto)[1]):
                    raise ValueError()
            except (KeyError, OSError, ValueError, TypeError):
                return self.enviar('acao', texto='Use uma pasta autorizada e uma pergunta sem credenciais.')
            with self.trava:
                if self.processo:
                    return self.enviar('acao', texto='Já há uma delegação em andamento.')
                id = secrets.token_hex(16)
                self.pedido = (id, dt.datetime.now() + dt.timedelta(minutes=10), exe, pasta, texto)
            return self.enviar('acao', pedido=True, delegar=True, id=id,
                               texto=f'Claude Code poderá ler arquivos da pasta {pasta} e enviá-los à Anthropic. '
                               f'Teto estimado de US$ 0,30. Pergunta: {texto}')
        if acao != 'confirmar':
            return
        with self.trava:
            if not self.pedido or msg.get('id') != self.pedido[0]:
                return
            _, prazo, exe, pasta, texto = self.pedido
            self.pedido = None
            if msg.get('sim') is not True or dt.datetime.now() >= prazo or not self.permitido():
                return
            args = [exe, '-p', '--output-format', 'json', '--model', 'claude-haiku-5-5',
                    '--max-budget-usd', '0.30', '--permission-prompts', 'none', '--permission-mode', 'dontAsk',
                    '--allowedTools', 'Read,Grep,Glob', '--tools', 'Read,Grep,Glob',
                    '--strict-mcp-config', '--no-session-persistence', '--setting-sources', '',
                    '--disable-slash-commands']
            try:
                if _caminho(pasta) != pasta or not self.pastas._autorizado(pasta):
                    raise ValueError()
                self.processo = subprocess.Popen(args, cwd=pasta, shell=False, stdin=subprocess.PIPE,
                                                 stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                                                 creationflags=getattr(subprocess, 'CREATE_NO_WINDOW', 0))
            except (OSError, ValueError):
                return self.enviar('acao', texto='Não consegui iniciar a delegação.')
        threading.Thread(target=self.concluir, args=(texto,), daemon=True).start()

    def concluir(self, texto):
        p = self.processo
        try:
            dados, _ = p.communicate(texto.encode('utf-8'), timeout=900)
            if p.returncode or not self.permitido() or len(dados) > 1000000:
                raise ValueError()
            resultado = json.loads(dados)
            if resultado.get('is_error') or not isinstance(resultado.get('result'), str):
                raise ValueError()
            resposta = limpar(resultado['result'])[0][:12000]
            self.enviar('delegacao', texto=resposta)
        except subprocess.TimeoutExpired:
            p.kill()
            p.communicate()
            self.enviar('acao', texto='Delegação interrompida após 15 minutos.')
        except (OSError, TypeError, ValueError, AttributeError):
            self.enviar('acao', texto='Delegação cancelada ou sem resultado válido.')
        finally:
            with self.trava:
                self.processo = None
