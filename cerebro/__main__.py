"""Início do cérebro: python cerebro <nome-do-canal> <pasta-de-dados>. Sai quando o corpo fecha o canal."""
import datetime
import json
import logging
import os
import sys


def _razao(nucleo, canal, banco, portao, pasta):
    """Liga conversa, memória e noite. Só há custo quando `claude` está ligado."""
    import acesso
    from claude import Claude
    from conversa import Conversa
    from energia import Energia
    from fatos import Fatos
    from noite import Noite

    try:
        with open(os.path.join(pasta, 'config.json'), encoding='utf-8-sig') as f:
            teto = float(json.load(f)['teto_usd'])
    except (OSError, ValueError, KeyError, TypeError):
        teto = 5.0
    energia = Energia(banco, teto)
    claude = Claude(banco, energia, portao, acesso.criar_cliente)
    fatos = Fatos(banco)
    conversa = Conversa(claude, fatos, banco, portao, canal.enviar)
    noite = Noite(claude, fatos, banco, canal.enviar, lambda: portao.chaves['privacidade'])

    def nivel():
        canal.enviar('energia', nivel=energia.nivel())

    def fala(msg):
        conversa.responder(msg.get('id'), str(msg.get('texto', ''))[:4000], msg.get('modo') or 'conversa')
        nivel()

    def sentido(msg):
        if msg.get('que') == 'ocioso':
            banco.copiar(datetime.date.today())
        if portao.chaves['claude'] is True:
            noite.buscar()
            if msg.get('que') == 'ausente':
                noite.ausente(datetime.date.today())
                nivel()
        nucleo.sentido(msg)

    def ajustar(chave, valor):
        if chave == 'claude' and valor is True and (frase := acesso.falta()):
            canal.enviar('intencao', id='a1', quer='responder', texto=frase, urgencia=1.0, validade=600,
                         porque='você ligou o Claude')

    def agenda(msg):
        conversa.agenda = msg

    nucleo.ao_ajustar(ajustar)
    nucleo.registrar('fala', fala)
    nucleo.registrar('sentido', sentido)
    nucleo.registrar('agenda', agenda)
    nucleo.registrar('memoria', lambda m: conversa.memoria(m.get('que')))
    return energia.nivel()


def main():
    if sys.version_info < (3, 11):
        return 3
    nome, pasta = sys.argv[1], sys.argv[2]
    os.makedirs(pasta, exist_ok=True)
    logging.basicConfig(filename=os.path.join(pasta, 'cerebro.log'), encoding='utf-8',
                        level=logging.WARNING, format='%(asctime)s %(levelname)s %(message)s')
    try:
        from banco import Banco, BancoNovo
        from canal import Canal
        from nucleo import Nucleo
        from portao import Portao

        canal = Canal.abrir(nome)
        banco, aviso = None, None
        try:
            banco = Banco(pasta)
            if banco.perdeu:
                aviso = 'Meu banco corrompeu. Perdi um dia de memória.'
        except BancoNovo:
            aviso = 'Meu banco é de uma versão mais nova. Não mexi nele.'
        portao = Portao(banco)
        nucleo = Nucleo(canal, banco, portao)
        nucleo.ao_ajustar(portao.ajustar)
        nucleo.registrar('reacao', nucleo.reacao)
        nivel = 1.0
        if banco:
            nivel = _razao(nucleo, canal, banco, portao, pasta)

        canal.enviar('pronto', energia=nivel)
        if aviso:
            canal.enviar('intencao', id=1, quer='avisar', texto=aviso, urgencia=0.8, validade=3600,
                         porque='aconteceu com a minha memória')
        nucleo.rodar()
        return 0
    except Exception:
        logging.exception('cérebro parou')
        return 1


if __name__ == '__main__':
    sys.exit(main())
