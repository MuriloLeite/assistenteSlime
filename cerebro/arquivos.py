"""Pastas que você autorizou para a delegação."""
import os
from pathlib import Path
import re
import stat

import filtro


def _caminho(valor):
    if not isinstance(valor, (str, os.PathLike)):
        raise ValueError('Caminho inválido.')
    raw = os.fspath(valor)
    p = Path(raw)
    if not p.is_absolute() or raw.startswith(('//', '\\')) or '..' in p.parts:
        raise ValueError('Use um caminho local absoluto, sem .. ou compartilhamentos.')
    for nome in p.parts[1:]:
        if (filtro.arquivo_proibido(nome) or nome.endswith((' ', '.')) or re.search(r'[<>:"|?*\x00-\x1f]', nome)
                or re.fullmatch(r'(?i:con|prn|aux|nul|com[0-9¹²³]|lpt[0-9¹²³]|conin\$|conout\$)',
                                nome.split('.')[0].rstrip())
                or nome.lower().endswith(('.lnk', '.url', '.website'))):
            raise ValueError('Nome reservado ou atalho.')
    if os.name == 'nt':
        import ctypes
        if ctypes.windll.kernel32.GetDriveTypeW(p.anchor) != 3:
            raise ValueError('Use uma unidade local fixa.')
    for componente in (*reversed(p.parents), p):
        info = componente.lstat()
        if stat.S_ISLNK(info.st_mode) or getattr(info, 'st_file_attributes', 0) & 1024:
            raise ValueError('Links e junções são bloqueados.')
    real = p.resolve(strict=True)
    if any(filtro.arquivo_proibido(n) or n.lower().endswith(('.lnk', '.url', '.website')) for n in real.parts):
        raise ValueError('Arquivo protegido ou atalho.')
    return real


class Pastas:
    def __init__(self, banco):
        self.banco = banco

    def lista(self):
        return sorted(r[0] for r in self.banco.executar("select valor from estado where chave like 'pasta:%'"))

    def permitir(self, caminho):
        p = _caminho(caminho)
        if not p.is_dir() or p == p.parent or any(n.lower() == '.git' for n in p.parts):
            raise ValueError('Escolha uma pasta, não a unidade inteira.')
        self.banco.executar('insert or replace into estado(chave,valor) values(?,?)', ('pasta:'+str(p),str(p)))
        return str(p)

    def revogar(self):
        self.banco.executar("delete from estado where chave like 'pasta:%'")

    def _autorizado(self, p):
        return any(p.is_relative_to(r) for r in self.lista())
