"""Início do cérebro: python cerebro <nome-do-canal> <pasta-de-dados>. Sai quando o corpo fecha o canal."""
import datetime
import json
import espontaneo
import logging
import os
import sys


def episodio(assuntos, msg):
    forca = msg.get('forca')
    assuntos.episodio(msg.get('texto', ''), max(0, min(100, int(forca))) if isinstance(forca, (int, float)) else 0)


def _razao(nucleo, canal, banco, portao, pasta):
    """Liga conversa, memória e noite. Só há custo quando `claude` está ligado."""
    import acesso
    from arquivos import Pastas
    from claude import Claude
    from conselho import decidir
    from conversa import Conversa
    from energia import Energia
    from fatos import Fatos
    from noite import Noite
    from clima import Clima
    from capitulos import Capitulos
    from pesquisa import Pesquisa
    from vigias import Vigias
    from experimentos import Experimentos
    from projetos import Projetos
    from movimentos import Movimentos
    from linhagem import Linhagem
    from opiniao import Opiniao
    from delegar import Delegar
    from assuntos import Assuntos
    import local
    from obras import Obras

    try:
        with open(os.path.join(pasta, 'config.json'), encoding='utf-8-sig') as f:
            teto = float(json.load(f)['teto_usd'])
    except (OSError, ValueError, KeyError, TypeError):
        teto = 5.0
    energia = Energia(banco, teto)
    claude = Claude(banco, energia, portao, acesso.criar_cliente)
    fatos = Fatos(banco)
    clima = Clima(banco, portao)
    capitulos = Capitulos(banco)
    pesquisa = Pesquisa(banco, portao, claude)
    vigias = Vigias(banco, portao)
    projetos = Projetos(banco, portao)
    movimentos = Movimentos(banco)
    linhagem = Linhagem(banco, fatos)
    experimentos = Experimentos(banco)
    conversa = Conversa(claude, fatos, banco, portao, canal.enviar)
    opiniao = Opiniao(claude, banco, portao)
    pastas = Pastas(banco)
    delegar = Delegar(portao, pastas, canal.enviar, energia)
    assuntos = Assuntos(banco, portao)
    conversa.local.vivido = assuntos.vivido
    conversa.local.do_outro = assuntos.do_outro
    obras = Obras(claude)
    noite = Noite(claude, fatos, banco, canal.enviar, lambda: portao.chaves['privacidade'])
    noite.projetos = projetos

    def nivel():
        canal.enviar('energia', nivel=energia.nivel())

    def fala(msg):
        if not nucleo.valido(msg):
            canal.enviar('pensando', id=msg.get('id'), ligado=False)
            return
        if portao.chaves['dormindo']:
            conversa._falar('Estou dormindo. Use acorda.')
            canal.enviar('pensando', id=msg.get('id'), ligado=False)
            return
        if msg.get('modo') == 'decidir' and portao.chaves['claude']:
            id = msg.get('id')
            canal.enviar('pensando', id=id, ligado=True)
            try:
                resposta = decidir(claude, str(msg.get('texto', ''))[:4000])
                if not nucleo.valido(msg):
                    return
                canal.enviar('intencao', id=id, pedido=id, quer='responder', urgencia=1.0, validade=600,
                             porque='você pediu uma decisão', **resposta)
            finally:
                canal.enviar('pensando', id=id, ligado=False)
                nivel()
            return
        if msg.get('modo') == 'opiniao' and portao.chaves['claude']:
            try:
                opiniao.receber(dict(msg, acao='pedir'), canal.enviar)
            finally:
                canal.enviar('pensando', id=msg.get('id'), ligado=False)
                nivel()
            return
        modo = msg.get('modo') or 'conversa'
        local = modo == 'local' or not portao.chaves['claude']
        texto = str(msg.get('texto', ''))[:4000]
        if local and modo == 'decidir':
            texto = 'Ajude-me a decidir. Compare alternativas, explique o risco e sugira um próximo passo. ' + texto
        if local and modo == 'opiniao':
            texto = 'Dê sua opinião, explique o motivo e diga como eu poderia conferir. ' + texto
        corrigindo = conversa.corrigindo
        resposta = conversa.responder(msg.get('id'), texto, modo,
                                      msg.get('contexto', {}) if local else None, lambda: nucleo.valido(msg))
        if local and modo == 'local' and resposta and not conversa.local.conversa.nao_guardar:
            visto = str((msg.get('contexto') or {}).get('na_tela') or '')
            assuntos.viver(texto, resposta, visto, conversa.local.modelo)
        if corrigindo:
            linhagem.atualizar(canal.enviar)
        nivel()

    def espontaneo_(msg):
        def pensar():
            estado = msg.get('estado') or {}
            if not espontaneo.pode(portao.chaves, estado):
                return
            motivo = {}
            lembradas = assuntos.vivido(' '.join(str(estado.get(c) or '') for c in ('fato', 'na_tela', 'outro')), 2)
            if lembradas:
                estado['lembro'] = lembradas
            fala, passos = espontaneo.pensar(estado, msg.get('falas') or [], efeitos=assuntos.efeitos(), motivo=motivo)
            canal.enviar('espontaneo', fala=fala, passos=passos, vontade=motivo.get('vontade', ''))
            assuntos.extrair(estado.get('na_tela'), local.conversar)   # guarda só o assunto; o texto morre aqui
        # atalho: divide o trabalhador com a conversa; separar se a demora incomodar
        nucleo.trabalhar(pensar)

    def sentido(msg):
        if msg.get('que') == 'pausa':
            if not portao.chaves['dormindo'] and not portao.chaves['escondido']:
                nucleo.sentido(msg)
            return
        if msg.get('que') == 'dia':
            capitulos.registrar(msg.get('carater'))
            capitulos.atualizar()
            projetos.avancar(0, canal.enviar)
            experimentos.receber({'acao': 'retomar'}, canal.enviar)
        if msg.get('que') == 'ocioso':
            banco.copiar(datetime.date.today())
            projetos.avancar(energia.nivel(), canal.enviar)
            if pesquisa.espontanea(msg.get('curioso') is True):
                canal.enviar('descoberta', texto='Há uma nova descoberta. Digite descobertas para ler.')
                nivel()
        if portao.chaves['claude'] is True:
            noite.buscar()
            if msg.get('que') == 'ausente':
                noite.ausente(datetime.date.today())
                nivel()
        nucleo.sentido(msg)

    def ajustar(chave, valor):
        if chave in ('claude', 'internet', 'privacidade', 'dormindo', 'escondido') and not delegar.permitido():
            delegar.cancelar()
        if chave == 'projetos' and valor is True:
            nucleo.trabalhar(lambda: projetos.avancar(0, canal.enviar))
        if chave == 'claude' and valor is True and (frase := acesso.falta()):
            canal.enviar('intencao', id='a1', quer='responder', texto=frase, urgencia=1.0, validade=600,
                         porque='você ligou o Claude')

    def placar(msg):
        opiniao.receber(msg, canal.enviar)
        if msg.get('acao') == 'sugerir':
            nivel()

    def pesquisar(msg):
        pesquisa.receber(msg, canal.enviar)
        if msg.get('acao') == 'fazer':
            nivel()

    def memoria(msg):
        if msg.get('que') == 'limpar':
            delegar.cancelar()
        conversa.memoria(msg.get('que'))
        if msg.get('que') == 'esquece':
            linhagem.atualizar(canal.enviar)

    def acesso_mcp(msg):
        nome = msg.get('assunto', '').strip()
        if msg.get('acao') == 'revogar':
            banco.executar("delete from estado where chave like 'mcp:%'")
            delegar.cancelar()
            canal.enviar('acao', texto='Acessos do Claude Code revogados.')
        elif msg.get('acao') == 'autorizar' and 1 <= len(nome) <= 100 and nome.isprintable():
            banco.executar("insert or replace into estado(chave,valor) values(?,'1')", ('mcp:'+nome,))
            canal.enviar('acao', texto='Assunto autorizado para o Claude Code. '+nome)

    nucleo.ao_ajustar(ajustar)
    def reacao(msg):
        if msg.get('origem') == 'vigia':
            vigias.reagir(msg)
        nucleo.reacao(msg)

    nucleo.registrar('reacao', reacao)
    nucleo.registrar('delegar', delegar.receber)
    nucleo.registrar('espontaneo', espontaneo_)
    nucleo.registrar('mcp', acesso_mcp)
    nucleo.registrar('fala', fala)
    nucleo.registrar('sentido', sentido)
    nucleo.registrar('clima', lambda msg: clima.receber(msg, canal.enviar))
    nucleo.registrar('capitulos', lambda msg: canal.enviar('capitulos', texto=capitulos.ler()))
    nucleo.registrar('vigias', lambda msg: vigias.receber(msg, canal.enviar))
    nucleo.registrar('projetos', lambda msg: projetos.receber(msg, canal.enviar))
    nucleo.registrar('pausa_local', projetos.pausas.observar)
    nucleo.registrar('curiosidade_local', projetos.curiosidade.observar)
    def movimento(msg):
        if portao.chaves['dormindo'] or portao.chaves['escondido']:
            canal.enviar('movimento', id=msg.get('id'), erro='Acorde o Slime para ver a prévia.')
            return
        movimentos.receber(msg, canal.enviar)

    nucleo.registrar('movimento', movimento)
    nucleo.registrar('efeito', assuntos.sentir)
    nucleo.registrar('arrumar', lambda msg: assuntos.arrumar())
    nucleo.registrar('episodio', lambda msg: episodio(assuntos, msg))
    nucleo.registrar('linhagem', lambda msg: linhagem.receber(msg, canal.enviar))
    nucleo.registrar('experimento', lambda msg: experimentos.receber(msg, canal.enviar))
    nucleo.registrar('pesquisa', pesquisar)
    nucleo.registrar('saber', lambda msg: nucleo.trabalhar(lambda: assuntos.receber(msg, canal.enviar))
                     if msg.get('acao') == 'pesquisar' else assuntos.receber(msg, canal.enviar))
    nucleo.registrar('obra', lambda msg: nucleo.trabalhar(lambda: (obras.receber(msg, canal.enviar), nivel())))
    nucleo.registrar('opiniao', placar)
    nucleo.registrar('memoria', memoria)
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
        nivel = 1.0
        if banco:
            nivel = _razao(nucleo, canal, banco, portao, pasta)

        canal.enviar('pronto', energia=nivel, pid=os.getpid())
        if aviso:
            canal.enviar('intencao', id=1, quer='avisar', texto=aviso, urgencia=0.8, validade=3600,
                         porque='aconteceu com a minha memória')
        try:
            nucleo.rodar()
        finally:
            nucleo._ajustar('dormindo', True)
        return 0
    except Exception:
        logging.exception('cérebro parou')
        return 1


if __name__ == '__main__':
    sys.exit(main())
