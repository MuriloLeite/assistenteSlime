"""Uma linha de JSON por mensagem. Inválida, gigante ou sem tipo é descartada."""
import json
import logging
import threading

LIMITE = 65536


class Canal:
    def __init__(self, leitor, escritor):
        self.leitor = leitor
        self.escritor = escritor
        self._trava = threading.Lock()

    @classmethod
    def abrir(cls, nome):
        base = '\\\\.\\pipe\\' + nome
        return cls(open(base + '-sentidos', 'rb'), open(base + '-intencoes', 'wb', buffering=0))

    def enviar(self, tipo, **campos):
        linha = json.dumps({'v': 1, 'tipo': tipo, **campos}, ensure_ascii=False) + '\n'
        with self._trava:
            try:
                self.escritor.write(linha.encode('utf-8'))
            except (OSError, ValueError):
                logging.warning('canal fechado ao enviar %s', tipo)

    def ler(self):
        while True:
            try:
                linha = self.leitor.readline(LIMITE + 1)
                if len(linha) > LIMITE:
                    while linha and not linha.endswith(b'\n'):
                        linha = self.leitor.readline(LIMITE)
                    logging.warning('mensagem gigante descartada')
                    continue
            except OSError:
                return
            if not linha:
                return
            try:
                msg = json.loads(linha.decode('utf-8-sig'))
            except (ValueError, UnicodeDecodeError):
                logging.warning('linha inválida descartada')
                continue
            if isinstance(msg, dict) and isinstance(msg.get('tipo'), str):
                yield msg
