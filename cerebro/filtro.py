"""Barreira local: segredo não sai, nem em texto nem em arquivo."""
import fnmatch
import re

_PADROES = [
    ('credencial OAuth', r'(?i)"(?:client_secret|refresh_token|access_token)"\s*:\s*"[^"]+"'),
    ('chave privada', r'-----BEGIN [A-Z ]*PRIVATE KEY-----.*?(?:-----END [A-Z ]*PRIVATE KEY-----|\Z)'),
    ('chave anthropic', r'sk-ant-[\w-]{20,}'),
    ('chave aws', r'\bAKIA[0-9A-Z]{16}\b'),
    ('token github', r'\b(?:gh[pousr]_[A-Za-z0-9]{30,}|github_pat_\w{40,})'),
    ('chave google', r'\bAIza[\w-]{30,}'),
    ('token jwt', r'\beyJ[\w-]{8,}\.[\w-]{8,}\.[\w-]{8,}'),
    ('senha', r'(?i)\b(?:senha|password|passwd|pwd|secret|token|api[_-]?key)["\']?\s*[=:]\s*["\']?[^\s"\']{4,}["\']?'),
    # dita em frase: "minha senha é X". Sem acento ("e") só conta se o valor tiver número.
    ('senha', r'(?i)\b(?:senha|password)\b(?:\s+(?!é\b|e\b|is\b)[^\s.,;!?]+){0,3}?\s+(?:(?:é|eh|is)\s+|e\s+(?=\S*\d))["\']?[^\s"\']{4,}'),
]
_ARQUIVOS = ('.env', '.env.*', '*.pem', '*.key', '*.pfx', 'id_rsa', 'id_ed25519', '*.kdbx')


def limpar(texto):
    achados = []
    for nome, padrao in _PADROES:
        texto, n = re.subn(padrao, '[removido]', texto, flags=re.S)
        achados += [nome] * n
    return texto, achados


def arquivos_de_segredo():
    return _ARQUIVOS


def arquivo_proibido(caminho):
    nome = re.split(r'[\\/]', caminho)[-1].lower()
    return any(fnmatch.fnmatch(nome, p) for p in _ARQUIVOS)
