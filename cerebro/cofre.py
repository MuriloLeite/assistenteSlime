"""Credencial genérica do usuário atual no Windows. Nunca grava em arquivo."""
import ctypes as c
from ctypes import wintypes as w


class Credencial(c.Structure):
    _fields_ = [('flags', w.DWORD), ('tipo', w.DWORD), ('alvo', w.LPWSTR), ('comentario', w.LPWSTR),
                ('alterada', w.FILETIME), ('tamanho', w.DWORD), ('dados', c.c_void_p),
                ('persistencia', w.DWORD), ('atributos', w.DWORD), ('lista', c.c_void_p),
                ('alias', w.LPWSTR), ('usuario', w.LPWSTR)]


class Cofre:
    def __init__(self, alvo):
        self.alvo = alvo

    def ler(self):
        api = c.WinDLL('advapi32', use_last_error=True)
        item = c.POINTER(Credencial)()
        if not api.CredReadW(self.alvo, 1, 0, c.byref(item)):
            if c.get_last_error() == 1168:
                return None
            raise c.WinError(c.get_last_error())
        try:
            return c.string_at(item.contents.dados, item.contents.tamanho).decode('utf-8')
        finally:
            api.CredFree(item)

    def gravar(self, texto):
        dados = texto.encode('utf-8')
        if not 0 < len(dados) <= 2560:
            raise ValueError('Credencial inválida.')
        item = Credencial(tipo=1, alvo=self.alvo, tamanho=len(dados), dados=c.cast(c.c_char_p(dados), c.c_void_p),
                          persistencia=2, usuario='Slime')
        if not c.WinDLL('advapi32', use_last_error=True).CredWriteW(c.byref(item), 0):
            raise c.WinError(c.get_last_error())

    def apagar(self):
        api = c.WinDLL('advapi32', use_last_error=True)
        if not api.CredDeleteW(self.alvo, 1, 0) and c.get_last_error() != 1168:
            raise c.WinError(c.get_last_error())
