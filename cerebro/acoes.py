"""Ensaios locais. O corpo é o único que grava tarefas, notas e lembretes."""
import datetime
import hashlib
import json
import os
import re
import secrets
import subprocess
from dataclasses import dataclass
from pathlib import Path

from arquivos import _caminho
from filtro import arquivo_proibido
from vigias import endereco


PROGRAMAS = {
    'calculadora': 'calc.exe',
    'bloco de notas': 'notepad.exe',
    'explorador': 'explorer.exe',
}


def _programa(pastas, nome):
    if os.name != 'nt' or not isinstance(nome, str):
        raise ValueError('Programa inválido.')
    alias = PROGRAMAS.get(nome.casefold())
    if alias:
        windows = Path(os.environ['SystemRoot'])
        caminho = windows / ('explorer.exe' if alias == 'explorer.exe' else 'System32/' + alias)
    else:
        caminho = Path(nome)
    arquivo = _caminho(caminho)
    if arquivo.suffix.lower() != '.exe' or (not alias and not pastas._autorizado(arquivo)):
        raise ValueError('Escolha um executável autorizado.')
    return str(arquivo), _assinatura(arquivo, 256*1024*1024)


def _pagina(url):
    u = endereco(url)
    if u.netloc.lower() != u.hostname or any(not parte or parte.startswith('-') or parte.endswith('-')
                                    for parte in u.hostname.split('.')):
        raise ValueError('Domínio inválido.')
    return url


def _abrir_programa(pastas, plano):
    nome, esperado = plano
    if _programa(pastas, nome) != esperado:
        raise ValueError('O programa mudou. Faça outro pedido.')
    subprocess.Popen([esperado[0]], shell=False, close_fds=True)


def _abrir_pagina(pastas, url):
    os.startfile(_pagina(url))


@dataclass(frozen=True)
class Acao:
    nome: str
    nivel: int
    ensaiar: object
    executar: object
    desfazer: object


def _estado(antes, depois):
    if antes == depois:
        raise ValueError('Nada a mudar.')
    return {'antes': antes, 'depois': depois}


def _aplicar(plano, atual):
    if plano['antes'] != atual:
        raise ValueError('O conteúdo mudou. Confira de novo.')
    return plano['depois']


def _desfazer(plano, atual):
    if plano['depois'] != atual:
        raise ValueError('O conteúdo mudou desde a ação.')
    return plano['antes']


def _assinatura(arquivo, limite=16*1024*1024):
    info = arquivo.stat()
    if not arquivo.is_file() or info.st_size > limite:
        raise ValueError(f'Escolha um arquivo regular de até {limite//(1024*1024)} MB.')
    with arquivo.open('rb') as f:
        return [info.st_dev, info.st_ino, info.st_mtime_ns, hashlib.file_digest(f, 'sha256').hexdigest()]


def _mover(pastas, pares):
    if not 1 <= len(pares) <= 10:
        raise ValueError('Use de um a dez arquivos.')
    itens = []
    nomes = set()
    for origem, destino in pares:
        origem = _caminho(origem)
        destino = Path(destino)
        pasta = _caminho(destino.parent)
        if not pastas._autorizado(origem) or not pastas._autorizado(pasta):
            raise ValueError('Fora das pastas autorizadas.')
        if any(p.lower() in ('.git', '.venv') for path in (origem, pasta) for p in path.parts):
            raise ValueError('Pasta protegida.')
        if (not destino.name or destino.name.endswith((' ', '.')) or ':' in destino.name
                or arquivo_proibido(destino.name) or destino.suffix.lower() in ('.lnk', '.url', '.website')
                or getattr(destino, 'is_reserved', lambda: False)()):
            raise ValueError('Destino inválido.')
        alvo = pasta/destino.name
        if os.path.lexists(alvo) or origem in nomes or alvo in nomes or origem.stat().st_dev != pasta.stat().st_dev:
            raise ValueError('Destino ocupado, repetido ou em outra unidade.')
        nomes.update((origem, alvo))
        itens.append([str(origem), str(alvo), _assinatura(origem)])
    return itens


def _executar_movimento(pastas, plano):
    if _mover(pastas, [(a,b) for a,b,_ in plano]) != plano:
        raise ValueError('Um arquivo mudou. Confira de novo.')
    feitos = []
    try:
        for a, b, assinatura in plano:
            if _assinatura(Path(a)) != assinatura:
                raise ValueError('Um arquivo mudou.')
            # No Windows, rename falha se o destino já existir.
            if os.name != 'nt':
                raise ValueError('Disponível no Windows.')
            os.rename(a, b)
            feitos.append((a,b))
    except (ValueError, OSError):
        for a,b in reversed(feitos):
            os.rename(b, a)
        raise


def _voltar(pastas, plano):
    _executar_movimento(pastas, [[b,a,s] for a,b,s in reversed(plano)])


ACOES = {nome: Acao(nome, 2, _estado, _aplicar, _desfazer)
         for nome in ('criar_lembrete', 'ordenar_tarefas', 'preparar_rascunho')}
ACOES['mover'] = Acao('mover', 3, _mover, _executar_movimento, _voltar)
ACOES['abrir_programa'] = Acao('abrir_programa', 3, _programa, _abrir_programa, None)
ACOES['abrir_pagina'] = Acao('abrir_pagina', 3, _pagina, _abrir_pagina, None)


class Acoes:
    def __init__(self, portao, pastas, agora=None):
        self.portao, self.pastas = portao, pastas
        self.agora = agora or (lambda: datetime.datetime.now(datetime.timezone.utc))
        self.pendente = None
        self.confianca = None
        self.rotina_pendente = None
        self.previa = None
        self.conflito = False
        self.portao.acao('mover', 3, desfazer=lambda plano: _voltar(self.pastas, plano))
        self.portao.acao('abrir_programa', 3)
        self.portao.acao('abrir_pagina', 3, sai=True)
        self.recuperar()

    def recuperar(self):
        banco = self.portao.banco
        # Uma abertura interrompida pode já ter chegado ao Windows. Nunca a repetir.
        banco.executar("update acoes set resultado='incerta' where resultado='iniciando' "
                       "and nome in ('abrir_programa','abrir_pagina')")
        pendentes = banco.executar(
            "select id,alvo,desfazer,resultado from acoes where nome='mover' and resultado in ('movendo','desfazendo')"
        ).fetchall()
        for registro, alvo, dados, estado in pendentes:
            self.portao.suspender('mover', alvo)
            plano = json.loads(dados)
            if estado == 'desfazendo':
                plano = [[b, a, s] for a, b, s in reversed(plano)]
            feitos = []
            try:
                for a, b, assinatura in plano:
                    if os.path.lexists(a) and not os.path.lexists(b) and _assinatura(Path(a)) == assinatura:
                        continue
                    if os.path.lexists(a) or not os.path.lexists(b) or _assinatura(Path(b)) != assinatura:
                        raise ValueError('Conflito na recuperação.')
                    feitos.append([a, b, assinatura])
                if feitos:
                    _voltar(self.pastas, feitos)
            except (ValueError, OSError):
                self.conflito = True
                continue
            resultado = 'falhou' if estado == 'movendo' else None
            banco.executar('update acoes set resultado=? where id=?', (resultado, registro))

    def propor(self, pares, de_fora=False):
        self.cancelar_pedidos()
        if self.conflito:
            raise ValueError('Verifique os arquivos da movimentação interrompida.')
        try:
            plano = _mover(self.pastas, pares)
        except (ValueError, OSError):
            for origem, _ in pares:
                if isinstance(origem, (str, Path)) and Path(origem).is_absolute():
                    # resolve: a concessão é gravada com o nome longo e a caixa real da pasta.
                    self.portao.suspender('mover', str(Path(origem).parent.resolve()))
            raise
        alvo = str(Path(plano[0][0]).parent)
        if any(Path(caminho).parent != Path(alvo) for a, b, _ in plano for caminho in (a, b)):
            de_fora = True
        if self.portao.decidir('mover', alvo, 3, de_fora) == 'negar':
            raise ValueError('Ação bloqueada.')
        id = secrets.token_hex(16)
        self.pendente = (id, self.agora()+datetime.timedelta(minutes=10), plano, alvo, de_fora, 'mover')
        return id, 'Mover arquivos a pedido\n' + '\n'.join(a+' → '+b for a,b,_ in plano)

    def propor_abertura(self, nome, pedido):
        self.cancelar_pedidos()
        if nome == 'abrir_programa':
            plano = (pedido, ACOES[nome].ensaiar(self.pastas, pedido))
            alvo = plano[1][0]
            titulo = 'Abrir programa'
        elif nome == 'abrir_pagina':
            alvo = plano = ACOES[nome].ensaiar(pedido)
            titulo = 'Abrir página no navegador padrão'
        else:
            raise ValueError('Pedido inválido.')
        if self.portao.decidir(nome, alvo, 3, False) == 'negar' or self.portao.chaves['escondido']:
            raise ValueError('Ação bloqueada.')
        id = secrets.token_hex(16)
        self.pendente = (id, self.agora()+datetime.timedelta(minutes=10), plano, alvo, False, nome)
        return id, f'{titulo}\n{alvo}\n\nVocê pediu esta abertura. Esta ação não pode ser desfeita.'

    def oferecer(self, alvo):
        if self.portao.decidir('mover', alvo, 3, False) != 'perguntar':
            return
        chave = 'confianca:mover:'+alvo
        banco = self.portao.banco
        linha = banco.executar('select valor from estado where chave=?', (chave,)).fetchone()
        total = int(linha[0]) + 1 if linha else 1
        banco.executar('insert or replace into estado(chave,valor) values(?,?)', (chave, str(total)))
        if total < 10 or (total-10) % 30:
            return
        id = secrets.token_hex(16)
        self.confianca = (id, self.agora()+datetime.timedelta(minutes=10), alvo)
        return id

    def conceder(self, id, sim):
        if not self.confianca or self.confianca[0] != id:
            raise ValueError('Pedido vencido.')
        _, prazo, alvo = self.confianca
        self.confianca = None
        if sim is not True or self.agora() >= prazo:
            return 'Confiança recusada.'
        if (self.portao.decidir('mover', alvo, 3, False) != 'perguntar'
                or not self.pastas._autorizado(_caminho(alvo))):
            raise ValueError('Ação bloqueada.')
        self.portao.banco.executar('insert into concessoes(acao,alvo,desde) values(?,?,?)',
                                   ('mover', alvo, self.agora().isoformat()))
        return 'Confiança registrada para esta pasta.'

    def revogar(self, alvo=None):
        self.cancelar_pedidos()
        banco = self.portao.banco
        if alvo is None:
            banco.executar("update concessoes set suspensa_em=? where suspensa_em is null", (self.agora().isoformat(),))
            banco.executar("delete from estado where chave like 'confianca:mover:%'")
            banco.executar("delete from estado where chave like 'rotina:mover:%'")
            return 'Todas as concessões foram revogadas.'
        if not isinstance(alvo, str) or not Path(alvo).is_absolute():
            raise ValueError('Informe a pasta completa.')
        alvo = str(Path(alvo).resolve())
        pastas = banco.executar("select distinct alvo from concessoes where acao='mover' and suspensa_em is null")
        revogadas = [pasta for (pasta,) in pastas if Path(pasta) == Path(alvo)]
        for (valor,) in banco.executar("select valor from estado where chave like 'rotina:mover:%'").fetchall():
            pasta = json.loads(valor)['pasta']
            if Path(pasta) == Path(alvo) and pasta not in revogadas:
                revogadas.append(pasta)
        for pasta in revogadas:
            self.portao.suspender('mover', pasta)
        return 'Confiança revogada.' if revogadas else 'Nenhuma concessão ativa nesta pasta.'

    def cancelar_pedidos(self):
        self.confianca = self.pendente = None
        self.rotina_pendente = self.previa = None

    @staticmethod
    def _chave_rotina(id):
        if not isinstance(id, str) or not re.fullmatch('[a-f0-9]{8}', id):
            raise ValueError('Identificador inválido.')
        return 'rotina:mover:'+id

    def _pastas_rotina(self, pasta, subpasta):
        origem = _caminho(pasta)
        if not isinstance(subpasta, str) or not subpasta or Path(subpasta).name != subpasta or subpasta in ('.','..'):
            raise ValueError('Use uma subpasta direta.')
        destino = _caminho(origem/subpasta)
        if (not origem.is_dir() or not destino.is_dir() or destino.parent != origem or
                not self.pastas._autorizado(origem) or not self.pastas._autorizado(destino) or
                any(p.lower() in ('.git','.venv') for p in destino.parts) or
                self.portao.decidir('mover', str(origem), 3, False) == 'negar' or self.conflito):
            raise ValueError('Pasta ou estado indisponível.')
        return origem, destino, [[p.stat().st_dev, p.stat().st_ino] for p in (origem,destino)]

    def _validar_rotina(self, regra):
        origem, destino, identidade = self._pastas_rotina(regra['pasta'], regra['subpasta'])
        if identidade != regra['pastas'] or self.agora() >= datetime.datetime.fromisoformat(regra['ate']):
            raise ValueError('Pasta alterada ou rotina vencida.')
        return origem, destino

    def _descricao(self, regra):
        return (f"Rotina {regra['id']} · {regra['extensao']}\n{regra['pasta']} → {regra['subpasta']}\n"
                f"Até {regra['limite']} arquivos por dia UTC. Válida até {regra['ate']}.\n"
                f"Use rotina prever {regra['id']} e depois rotina executar {regra['id']}.\n"
                f"Para voltar, use rotina desfazer {regra['id']}. A reversão suspende a autorização.")

    def propor_rotina(self, pasta, subpasta, extensao, limite, dias):
        self.cancelar_pedidos()
        if (not isinstance(extensao, str) or extensao.lower() not in ('.pdf','.txt','.csv','.md','.png','.jpg','.jpeg')
                or type(limite) is not int or not 1 <= limite <= 10 or type(dias) is not int or not 1 <= dias <= 30):
            raise ValueError('Tipo, limite ou validade inválidos.')
        origem, destino, identidade = self._pastas_rotina(pasta, subpasta)
        id = secrets.token_hex(4)
        prazo = self.agora()+datetime.timedelta(days=dias)
        regra = dict(id=id, pasta=str(origem), subpasta=destino.name, pastas=identidade,
                     extensao=extensao.lower(), limite=limite, ate=prazo.isoformat())
        token = secrets.token_hex(16)
        self.rotina_pendente = (token, self.agora()+datetime.timedelta(minutes=10), regra)
        return token, self._descricao(regra)

    def autorizar_rotina(self, token, sim):
        pedido, self.rotina_pendente = self.rotina_pendente, None
        if not pedido or pedido[0] != token or self.agora() >= pedido[1]:
            raise ValueError('Pedido vencido.')
        if sim is not True:
            return 'Rotina recusada.'
        regra = pedido[2]
        self._validar_rotina(regra)
        self.portao.banco.executar('insert into estado(chave,valor) values(?,?)',
                                   (self._chave_rotina(regra['id']), json.dumps(regra)))
        return 'Rotina autorizada. '+regra['id']

    def _rotina(self, id):
        linha = self.portao.banco.executar('select valor from estado where chave=?', (self._chave_rotina(id),)).fetchone()
        if not linha:
            raise ValueError('Rotina sem autorização.')
        regra = json.loads(linha[0])
        if regra['id'] != id:
            raise ValueError('Rotina incompatível.')
        return regra

    def _plano_rotina(self, regra):
        origem, destino = self._validar_rotina(regra)
        dia = self.agora().date().isoformat()
        registros = self.portao.banco.executar(
            "select desfazer from acoes where autorizou=? and substr(quando,1,10)=? and "
            "(resultado is null or resultado='movendo')", ('rotina:'+regra['id'],dia))
        saldo = regra['limite']-sum(len(json.loads(p)) for p, in registros)
        if saldo<=0:
            raise ValueError('Limite diário atingido.')
        pares = []
        for arquivo in sorted(origem.iterdir(), key=lambda p: p.name.casefold()):
            if arquivo.suffix.lower() != regra['extensao']:
                continue
            arquivo = _caminho(arquivo)
            if arquivo.parent != origem or arquivo.stat().st_nlink != 1:
                raise ValueError('Origem inválida.')
            pares.append((arquivo, destino/arquivo.name))
            if len(pares) == saldo:
                break
        return _mover(self.pastas, pares) if pares else []

    def prever_rotina(self, id):
        self.cancelar_pedidos()
        regra = self._rotina(id)
        plano = self._plano_rotina(regra)
        if not plano:
            return 'Nenhum arquivo compatível.'
        self.previa = (regra, plano, self.agora()+datetime.timedelta(minutes=10))
        return self._descricao(regra)+'\n\nPrévia por dez minutos\n'+'\n'.join(a+' → '+b for a,b,_ in plano)

    def revogar_rotina(self, id):
        self.cancelar_pedidos()
        r = self.portao.banco.executar('delete from estado where chave=?', (self._chave_rotina(id),))
        return 'Rotina revogada.' if r.rowcount else 'Nenhuma rotina com esse número.'

    def executar_rotina(self, id):
        previa, self.previa = self.previa, None
        if not previa or previa[0]['id'] != id or self.agora() >= previa[2]:
            raise ValueError('Faça uma nova prévia.')
        regra, plano, _ = previa
        try:
            with self.portao.banco.transacao():
                if self._rotina(id) != regra or self._plano_rotina(regra) != plano:
                    raise ValueError('A prévia mudou.')
                registro = self.portao.registrar('mover', regra['pasta'], 'Rotina aprovada', 'rotina:'+id,
                                                plano, 'movendo', self.agora().isoformat())
        except (ValueError, OSError):
            self.revogar_rotina(id)
            raise
        self._mover_registrado(registro, plano)
        return f'Rotina {id} · {len(plano)} arquivo(s) movido(s). Use rotina desfazer {id}.'

    def desfazer_rotina(self, id):
        self._chave_rotina(id)
        self.cancelar_pedidos()
        if self.conflito or self.portao.chaves['dormindo'] or self.portao.chaves['escondido']:
            raise ValueError('Ação bloqueada.')
        linha = self.portao.banco.executar(
            "select id from acoes where nome='mover' and autorizou=? and resultado is null order by id desc",
            ('rotina:'+id,)).fetchone()
        if not linha or not self.portao.desfazer(linha[0]):
            return 'Nenhum lote disponível para desfazer.'
        return 'Lote desfeito. Autorização suspensa.'

    def _mover_registrado(self, registro, plano):
        try:
            _executar_movimento(self.pastas, plano)
        except (ValueError, OSError):
            self.recuperar()
            raise
        self.portao.banco.executar('update acoes set resultado=null where id=?', (registro,))

    def confirmar(self, id, sim):
        if not self.pendente or self.pendente[0] != id:
            raise ValueError('Pedido vencido.')
        _, prazo, plano, alvo, externo, nome = self.pendente
        self.pendente = None
        if sim is not True or self.agora() >= prazo:
            if nome == 'mover' and not externo:
                chave = 'confianca:mover:'+alvo
                self.portao.banco.executar("delete from estado where chave=? and cast(valor as integer)<10", (chave,))
            return 'Cancelado.'
        if self.portao.decidir(nome, alvo, 3, externo) == 'negar' or self.portao.chaves['escondido']:
            raise ValueError('Ação bloqueada.')
        if nome != 'mover':
            registro = self.portao.registrar(nome, alvo, 'Abrir a pedido', 'você', resultado='iniciando')
            try:
                ACOES[nome].executar(self.pastas, plano)
            except (ValueError, OSError):
                self.portao.banco.executar("update acoes set resultado='falhou' where id=?", (registro,))
                raise
            self.portao.banco.executar("update acoes set resultado='iniciada' where id=?", (registro,))
            return 'Abertura solicitada ao Windows.'
        registro = self.portao.registrar('mover', alvo, 'Mover arquivos', 'você', plano, 'movendo')
        self._mover_registrado(registro, plano)
        return 'Arquivos movidos. Use desfaz para voltar.'

    def receber(self, msg, enviar):
        try:
            acao = msg.get('acao')
            if isinstance(acao, str) and acao.startswith('rotina_'):
                if msg.get('de_fora', False) is not False or any(k in msg for k in ('origem','destino','pares')) or (
                        acao != 'rotina_propor' and any(k in msg for k in ('pasta','subpasta','extensao','limite','dias'))):
                    self.cancelar_pedidos()
                    raise ValueError('Origem externa.')
                id = msg.get('id')
                if acao == 'rotina_propor':
                    id, texto = self.propor_rotina(msg.get('pasta'), msg.get('subpasta'), msg.get('extensao'),
                                                  msg.get('limite'), msg.get('dias'))
                    enviar('acao', id=id, texto=texto, pedido=True, rotina=True)
                    return
                if acao == 'rotina_autorizar':
                    texto = self.autorizar_rotina(id, msg.get('sim'))
                elif acao == 'rotina_listar':
                    linhas = self.portao.banco.executar(
                        "select valor from estado where chave like 'rotina:mover:%' order by chave")
                    regras = [json.loads(v) for v, in linhas]
                    texto = '\n\n'.join(self._descricao(r) for r in regras
                                        if self.agora() < datetime.datetime.fromisoformat(r['ate']))
                    enviar('acao', rotina=True, listar=True, texto=texto or 'Nenhuma rotina ativa.')
                    return
                elif acao == 'rotina_prever':
                    enviar('acao', rotina=True, listar=True, texto=self.prever_rotina(id))
                    return
                elif acao == 'rotina_executar':
                    texto = self.executar_rotina(id)
                elif acao == 'rotina_desfazer':
                    texto = self.desfazer_rotina(id)
                elif acao == 'rotina_revogar':
                    texto = self.revogar_rotina(id)
                else:
                    return
                enviar('acao', texto=texto)
                return
            if acao in ('abrir_programa', 'abrir_pagina'):
                id, texto = self.propor_abertura(acao, msg.get('alvo'))
                enviar('acao', id=id, texto=texto, pedido=True)
                return
            if acao == 'propor':
                id, texto = self.propor([(msg.get('origem'), msg.get('destino'))], msg.get('de_fora', False) is not False)
                enviar('acao', id=id, texto=texto, pedido=True)
                return
            if acao == 'confirmar':
                alvo = self.pendente[3] if self.pendente else ''
                externo = self.pendente and self.pendente[4]
                texto = self.confirmar(msg.get('id'), msg.get('sim'))
                if not externo and texto.startswith('Arquivos movidos') and (id := self.oferecer(alvo)):
                    enviar('acao', id=id, pedido=True, confianca=True,
                           texto='Você confirmou movimentações nesta pasta. Registrar confiança?\n'+alvo+
                                 '\nOs pedidos manuais e os de origem externa ainda exigem confirmação.')
                    return
            elif acao == 'conceder':
                texto = self.conceder(msg.get('id'), msg.get('sim'))
            elif acao == 'confianca':
                linhas = self.portao.banco.executar(
                    'select distinct acao,alvo from concessoes where suspensa_em is null order by alvo')
                texto = '\n'.join(a+' · '+p for a,p in linhas) or 'Nenhuma concessão ativa.'
                enviar('acao', texto=texto, listar=True)
                return
            elif acao == 'revogar':
                texto = self.revogar(None if msg.get('todas') is True else msg.get('alvo', ''))
            elif acao == 'desfaz':
                if self.conflito:
                    enviar('acao', texto='Confira os arquivos da movimentação interrompida antes de desfazer.')
                    return
                if self.portao.chaves['dormindo'] or self.portao.chaves['escondido']:
                    raise ValueError('Ação bloqueada.')
                local = msg.get('local')
                if local:
                    ultimo = self.portao.banco.executar(
                        'select quando from acoes where desfazer is not null and resultado is null order by id desc'
                    ).fetchone()
                    desde = datetime.datetime(1, 1, 1, tzinfo=datetime.timezone.utc) + datetime.timedelta(
                        microseconds=int(local)//10)
                    if not ultimo or datetime.datetime.fromisoformat(ultimo[0]) < desde:
                        enviar('acao', local=local)
                        return
                texto = 'Ação desfeita.' if self.portao.desfazer() else 'Nenhuma ação disponível para desfazer.'
            else:
                return
        except (ValueError, OSError, TypeError, OverflowError):
            if acao in ('abrir_programa', 'abrir_pagina'):
                enviar('acao', texto='Use um programa autorizado ou uma página HTTPS sem parâmetros.')
                return
            texto = 'Ação interrompida. Confira a autorização, os arquivos e o destino.'
        enviar('acao', texto=texto)
