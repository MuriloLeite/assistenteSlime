"""vida.db: tabelas, migração, cópias diárias e recuperação."""
import datetime
import glob
import json
from contextlib import contextmanager
import logging
import os
import shutil
import sqlite3
import threading

MIGRACOES = [[
    'create table fatos(id integer primary key, texto text not null, assunto text, origem text, certeza real, vezes integer, desde text, ate text, usado_em text)',
    "create virtual table fatos_busca using fts5(texto, tokenize='unicode61 remove_diacritics 2')",
    'create trigger fatos_i after insert on fatos begin insert into fatos_busca(rowid,texto) values(new.id,new.texto); end',
    'create trigger fatos_d after delete on fatos begin delete from fatos_busca where rowid=old.id; end',
    'create trigger fatos_u after update of texto on fatos begin update fatos_busca set texto=new.texto where rowid=old.id; end',
    'create table opinioes(id integer primary key, tese text, motivo text, faria text, certeza real, assunto text, como_conferir text, conferir_em text, resultado text, util integer)',
    'create table projetos(id integer primary key, dono text, nome text, objetivo text, situacao text, prazo text, avancou_em text)',
    'create table experimentos(id integer primary key, hipotese text, jeito_a text, jeito_b text, medida text, inicio text, fim text, placar_a real, placar_b real, conclusao text)',
    'create table habilidades(id integer primary key, nome text, passos text, posicao integer, situacao text, nota real)',
    'create table acoes(id integer primary key, quando text, nome text, alvo text, nivel integer, porque text, autorizou text, desfazer text, resultado text)',
    'create table envios(id integer primary key, quando text, tipo text, modelo text, corpo text, tokens_entrada integer, tokens_saida integer, tokens_cache integer, buscas integer, custo real)',
    'create table concessoes(id integer primary key, acao text, alvo text, desde text, suspensa_em text)',
    'create table monologo(id integer primary key, quando text, vi text, esperava text, quis text, fiz text, porque text)',
    'create table conversas(id integer primary key, inicio text, fim text, mensagens text)',
], [
    'alter table fatos add column visto_em text',
    'create table estado(chave text primary key, valor text)',
], [
    'alter table opinioes add column criada_em text',
    'alter table opinioes add column pedida integer not null default 1',
    'alter table opinioes add column lembrada_em text',
    'create index opinioes_dia on opinioes(pedida, criada_em)',
    'create index opinioes_pendentes on opinioes(conferir_em) where resultado is null',
], [
    'alter table opinioes add column semana text',
    'create unique index opinioes_semana on opinioes(semana)',
], [
    'alter table experimentos add column amostras_a integer not null default 0',
    'alter table experimentos add column amostras_b integer not null default 0',
]]
COPIAS = 7


class BancoNovo(Exception):
    """O banco é de uma versão que este código não conhece: não tocar."""


def _sadio(caminho):
    try:
        con = sqlite3.connect(caminho)
        try:
            return con.execute('pragma quick_check').fetchone()[0] == 'ok'
        finally:
            con.close()
    except sqlite3.DatabaseError as erro:
        if 'locked' in str(erro):
            raise
        return False


class Banco:
    def __init__(self, pasta):
        self.pasta = pasta
        self.copias = os.path.join(pasta, 'copias')
        os.makedirs(self.copias, exist_ok=True)
        self.caminho = os.path.join(pasta, 'vida.db')
        self.perdeu = False
        self._trava = threading.RLock()
        if os.path.exists(self.caminho) and not _sadio(self.caminho):
            self._recuperar()
        self.db = sqlite3.connect(self.caminho, isolation_level=None, check_same_thread=False)
        try:
            self._migrar()
        except BaseException:
            self.db.close()
            raise

    def _listar_copias(self):
        return sorted(glob.glob(os.path.join(self.copias, 'vida-*.db')))

    def _recuperar(self):
        marca = datetime.datetime.now().strftime('%Y%m%d%H%M%S')
        os.replace(self.caminho, os.path.join(self.pasta, f'vida.corrompida-{marca}.db'))
        for copia in reversed(self._listar_copias()):
            if _sadio(copia):
                shutil.copyfile(copia, self.caminho)
                break
        self.perdeu = True
        logging.error('banco corrompido; recuperado da cópia')

    def _migrar(self):
        versao = self.db.execute('pragma user_version').fetchone()[0]
        if versao > len(MIGRACOES):
            raise BancoNovo(versao)
        for i in range(versao, len(MIGRACOES)):
            self.db.execute('begin')
            try:
                for sql in MIGRACOES[i]:
                    self.db.execute(sql)
                self.db.execute(f'pragma user_version={i + 1}')
                self.db.execute('commit')
            except BaseException:
                self.db.execute('rollback')
                raise

    def executar(self, sql, params=()):
        with self._trava:
            return self.db.execute(sql, params)

    @contextmanager
    def transacao(self):
        with self._trava:
            self.db.execute('begin')
            try:
                yield self.db
                self.db.commit()
            except BaseException:
                self.db.rollback()
                raise

    @staticmethod
    def atualizar_referencias(con, antigo, novo=None):
        # A chave inteira do SQLite pode ser reutilizada depois de apagar um fato.
        for chave in ('linhagem:marcas', 'linhagem:filho'):
            linha = con.execute('select valor from estado where chave=?', (chave,)).fetchone()
            if not linha:
                continue
            dados = json.loads(linha[0])
            if chave == 'linhagem:marcas':
                if str(antigo) not in dados:
                    continue
                marca = dados.pop(str(antigo))
                if novo is not None:
                    dados.setdefault(str(novo), marca)
            else:
                if antigo not in dados['fatos']:
                    continue
                dados['fatos'] = list(dict.fromkeys(novo if i == antigo else i for i in dados['fatos']
                                                    if i != antigo or novo is not None))
            con.execute('update estado set valor=? where chave=?', (json.dumps(dados), chave))

    def copiar(self, hoje):
        # o monólogo não precisa durar mais que três meses
        self.executar('delete from monologo where quando<?', ((hoje - datetime.timedelta(days=90)).isoformat(),))
        destino = os.path.join(self.copias, f'vida-{hoje.isoformat()}.db')
        with self._trava:
            if not os.path.exists(destino):
                temporario = destino + '.tmp'
                con = sqlite3.connect(temporario)
                try:
                    self.db.backup(con)
                finally:
                    con.close()
                os.replace(temporario, destino)
            for velha in self._listar_copias()[:-COPIAS]:
                os.remove(velha)

    # o que foi conversado vira lembrança; o que ele viveu no corpo não é sobre você e fica
    @staticmethod
    def apagar_conversado(con):
        con.execute("delete from estado where chave like 'vivi:%' and valor like '%A pessoa disse %'")

    def apagar_fato(self, id):
        with self._trava:
            for caminho in [self.caminho] + self._listar_copias():
                con = sqlite3.connect(caminho, isolation_level=None)
                try:
                    con.execute('pragma secure_delete=on')
                    con.execute('begin')
                    self.atualizar_referencias(con, id)
                    con.execute('delete from fatos where id=?', (id,))
                    # o fato pode estar reescrito em qualquer conversa ou envio: sai o texto todo, o custo fica
                    con.execute('delete from conversas')
                    self.apagar_conversado(con)
                    con.execute('update envios set corpo=null')
                    con.commit()
                    con.execute("insert into fatos_busca(fatos_busca) values('optimize')")
                    con.execute('vacuum')
                finally:
                    con.close()

    def fechar(self):
        self.db.close()
