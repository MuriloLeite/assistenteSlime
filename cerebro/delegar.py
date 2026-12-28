"""Uma delegação por vez, autorizada para uma pasta e uma pergunta específicas."""
import datetime as dt
import json
import secrets
import shutil
import subprocess
import threading

from arquivos import _caminho
from filtro import arquivos_de_segredo, limpar

TETO = 0.30
SEGREDOS = ','.join(f'Read(**/{p})' for p in arquivos_de_segredo())


class Delegar:
    def __init__(self, portao, pastas, enviar, energia):
        self.portao, self.pastas, self.enviar, self.energia = portao, pastas, enviar, energia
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
        if acao in ('permitir', 'pastas', 'revogar'):
            try:
                if acao == 'permitir':
                    texto = 'Pasta autorizada para a delegação: ' + self.pastas.permitir(msg.get('pasta'))
                elif acao == 'revogar':
                    self.cancelar()
                    self.pastas.revogar()
                    texto = 'Autorizações de pastas removidas.'
                else:
                    texto = '\n'.join(self.pastas.lista()) or 'Nenhuma pasta autorizada.'
            except (OSError, ValueError):
                texto = 'Não consegui autorizar essa pasta. Use um caminho local completo.'
            return self.enviar('acao', texto=texto)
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
                    '--max-budget-usd', f'{TETO:.2f}', '--permission-prompts', 'none', '--permission-mode', 'dontAsk',
                    # sem --allowedTools: a leitura vale só dentro da pasta (cwd); fora dela, dontAsk nega
                    '--tools', 'Read,Grep,Glob', '--disallowedTools', SEGREDOS,
                    '--strict-mcp-config', '--no-session-persistence', '--setting-sources', '',
                    '--disable-slash-commands']
            reserva = self.energia.reservar('delegar', TETO, diario=False)
            if not reserva:
                return self.enviar('acao', texto='O teto do mês não cobre essa delegação.')
            self.energia.banco.executar('update envios set modelo=?,corpo=? where id=?',
                                        ('claude-haiku-5-5', json.dumps({'pasta': str(pasta), 'pergunta': texto},
                                                                        ensure_ascii=False), reserva.id))
            try:
                if _caminho(pasta) != pasta or not self.pastas._autorizado(pasta):
                    raise ValueError()
                self.processo = subprocess.Popen(args, cwd=pasta, shell=False, stdin=subprocess.PIPE,
                                                 stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                                                 creationflags=getattr(subprocess, 'CREATE_NO_WINDOW', 0))
            except (OSError, ValueError):
                self.energia.acertar(reserva, 0.0)
                return self.enviar('acao', texto='Não consegui iniciar a delegação.')
            self.reserva = reserva
        threading.Thread(target=self.concluir, args=(texto,), daemon=True).start()

    def _acertar(self, dados):
        """Sem custo informado (cancelada, queda), a reserva fica como gasta."""
        try:
            custo = json.loads(dados)['total_cost_usd']
        except (KeyError, TypeError, ValueError):
            return
        if type(custo) in (int, float) and 0 <= custo < 100:
            self.energia.acertar(self.reserva, custo)

    def concluir(self, texto):
        p = self.processo
        try:
            dados, _ = p.communicate(texto.encode('utf-8'), timeout=900)
            self._acertar(dados)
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
