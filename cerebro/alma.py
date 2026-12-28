"""Cópia consistente do SQLite. As permissões e filas de ações pertencem à instalação."""
import sqlite3
import sys
from pathlib import Path

from banco import MIGRACOES


def abrir_leitura(path):
    return sqlite3.connect(Path(path).resolve().as_uri() + '?mode=ro', uri=True, timeout=5)


def validar(path):
    db = abrir_leitura(path)
    try:
        db.execute('pragma trusted_schema=off')
        if db.execute('pragma user_version').fetchone()[0] != len(MIGRACOES):
            raise ValueError('Versão do banco incompatível.')
        if db.execute('pragma integrity_check').fetchone() != ('ok',):
            raise ValueError('Banco inválido.')
        if db.execute('select count(*) from concessoes').fetchone()[0] or db.execute('select count(*) from acoes').fetchone()[0]:
            raise ValueError('Permissões na cópia.')
        if db.execute("select count(*) from estado where chave not like 'capitulo:%' and chave not like 'carater:%'").fetchone()[0]:
            raise ValueError('Estado fora da lista permitida.')
        if db.execute('select count(*) from envios where corpo is not null').fetchone()[0]:
            raise ValueError('Envios privados.')
        for table in ('fatos','opinioes','projetos','experimentos','habilidades','monologo','conversas'):
            db.execute('select * from '+table+' limit 1').fetchone()
    finally:
        db.close()


def copiar(origem, destino):
    src = abrir_leitura(origem)
    dst = sqlite3.connect(destino)
    try:
        src.backup(dst)
        dst.execute('pragma secure_delete=on')
        dst.execute('delete from concessoes')
        dst.execute('delete from acoes')
        dst.execute("delete from estado where chave not like 'capitulo:%' and chave not like 'carater:%'")
        dst.execute('update envios set corpo=null')
        dst.commit()
        dst.execute('vacuum')
    finally:
        dst.close()
        src.close()
    validar(destino)


if __name__ == '__main__':
    if sys.argv[1] == 'copiar':
        copiar(sys.argv[2],sys.argv[3])
    elif sys.argv[1] == 'validar':
        validar(sys.argv[2])
    else:
        raise SystemExit(1)
