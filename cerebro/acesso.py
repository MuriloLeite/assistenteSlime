"""Chave no Cofre de Credenciais; senão, o que o pacote oficial encontrar. Ela nunca passa pelo canal nem por arquivo."""
import os

FALTA = ('Falta o acesso. No seu terminal: cerebro\\.venv\\Scripts\\python.exe -m keyring set slime-8 anthropic')


def _chave():
    try:
        import keyring
        return keyring.get_password('slime-8', 'anthropic')
    except Exception:
        return None


def falta():
    """None se há com que entrar; senão, a frase do que falta."""
    try:
        import anthropic  # noqa: F401
    except ImportError:
        return 'Falta instalar o pacote. Rode cerebro\\preparar.ps1.'
    if _chave() or os.environ.get('ANTHROPIC_API_KEY') or os.environ.get('ANTHROPIC_AUTH_TOKEN'):
        return None
    if os.path.isdir(os.path.join(os.path.expanduser('~'), '.config', 'anthropic', 'credentials')):
        return None
    return FALTA


def criar_cliente():
    import anthropic
    chave = _chave()
    return anthropic.Anthropic(timeout=60.0, max_retries=2, **({'api_key': chave} if chave else {}))
