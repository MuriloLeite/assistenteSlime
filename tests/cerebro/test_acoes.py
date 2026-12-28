import datetime
import os
import subprocess
import sys
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import _caminho
from acoes import ACOES, Acoes
from arquivos import Pastas
from banco import Banco
from portao import Portao


class TesteAcoes(unittest.TestCase):
    def setUp(self):
        pasta = tempfile.TemporaryDirectory()
        self.addCleanup(pasta.cleanup)
        self.pasta = Path(pasta.name).resolve()
        self.banco = Banco(self.pasta)
        self.addCleanup(self.banco.fechar)
        self.portao = Portao(self.banco)
        self.pastas = Pastas()
        self.pastas.permitir(self.pasta)
        self.agora = datetime.datetime.now(datetime.timezone.utc)
        self.acoes = Acoes(self.portao, self.pastas, lambda: self.agora)
        self.pares = [(self.pasta/f'origem{i}', self.pasta/f'destino{i}') for i in range(10)]
        for origem, alvo in self.pares:
            origem.write_text('original')

    def test_registro(self):
        self.assertEqual(set(ACOES), {'mover','criar_lembrete','ordenar_tarefas','preparar_rascunho',
                                      'abrir_programa','abrir_pagina'})
        for acao in ACOES.values():
            if acao.nivel == 2:
                plano = acao.ensaiar('antes', 'depois')
                self.assertEqual(acao.executar(plano, 'antes'), 'depois')
                self.assertEqual(acao.desfazer(plano, 'depois'), 'antes')
                with self.assertRaises(ValueError):
                    acao.desfazer(plano, 'alterado')

    def test_abertura(self):
        url = 'https://example.org/guia'
        with patch('acoes.os.startfile') as abrir:
            id, texto = self.acoes.propor_abertura('abrir_pagina', url)
            self.assertIn(url, texto)
            self.assertIn('não pode ser desfeita', texto)
            self.acoes.confirmar(id, False)
            id, _ = self.acoes.propor_abertura('abrir_pagina', url)
            self.agora += datetime.timedelta(minutes=10)
            self.acoes.confirmar(id, True)
            id, _ = self.acoes.propor_abertura('abrir_pagina', url)
            self.portao.dormir(True)
            with self.assertRaises(ValueError):
                self.acoes.confirmar(id, True)
            self.portao.dormir(False)
            id, _ = self.acoes.propor_abertura('abrir_pagina', url)
            abrir.assert_not_called()
            self.acoes.confirmar(id, True)
            with self.assertRaises(ValueError):
                self.acoes.confirmar(id, True)
            abrir.assert_called_once_with(url)
        self.assertFalse(self.portao.desfazer())
        self.assertEqual(self.banco.executar('select nome,resultado from acoes').fetchall(),
                         [('abrir_pagina','iniciada')])

    def test_fechamento_nivel_tres(self):
        mensagens = []
        def enviar(tipo, **dados):
            mensagens.append(dados)
        alvo = str(self.pasta.resolve())
        self.banco.executar("insert into concessoes(acao,alvo,desde) values('mover',?,?)",
                            (alvo, self.agora.isoformat()))
        a, b = self.pares[0]
        pedidos = [dict(acao='propor', origem=str(a), destino=str(b), de_fora=True),
                   dict(acao='abrir_programa', alvo='calculadora'),
                   dict(acao='abrir_pagina', alvo='https://example.org/')]
        with patch('acoes.os.startfile') as navegador, patch('acoes.subprocess.Popen') as programa:
            for pedido in pedidos:
                self.acoes.receber(pedido, enviar)
                self.assertTrue(mensagens[-1]['pedido'])
                id = mensagens[-1]['id']
                self.acoes.receber(dict(acao='confirmar', id='outro', sim=True), enviar)
                self.acoes.receber(dict(acao='confirmar', id=id, sim=1), enviar)
                self.acoes.receber(dict(acao='confirmar', id=id, sim=True), enviar)
                self.assertTrue(a.exists() and not b.exists())
                self.assertFalse(self.banco.executar('select * from acoes').fetchall())
            navegador.assert_not_called()
            programa.assert_not_called()

    def test_alvos(self):
        for url in ('file:///c:/a', 'http://example.org', 'https://a@b.com', 'https://localhost',
                    'https://example.org/?token=1', 'https://example.org/\n', 'https://127.0.0.1'):
            with self.assertRaises(ValueError):
                self.acoes.propor_abertura('abrir_pagina', url)
        programa = self.pasta/'Meu programa.exe'
        programa.write_bytes(b'teste')
        with patch('acoes.subprocess.Popen') as abrir:
            id, texto = self.acoes.propor_abertura('abrir_programa', str(programa))
            self.assertIn(str(programa.resolve()), texto)
            programa.write_bytes(b'novo')
            with self.assertRaises(ValueError):
                self.acoes.confirmar(id, True)
            abrir.assert_not_called()
            id, _ = self.acoes.propor_abertura('abrir_programa', str(programa))
            self.acoes.confirmar(id, True)
            abrir.assert_called_once_with([str(programa.resolve())], shell=False, close_fds=True)
            with self.assertRaises(ValueError):
                self.acoes.propor_abertura('abrir_programa', 'cmd.exe /c calc')

    def test_programa_do_windows(self):
        with patch('acoes.subprocess.Popen') as abrir:
            id, texto = self.acoes.propor_abertura('abrir_programa', 'calculadora')
            self.assertIn('calc.exe', texto)
            self.portao.ajustar('escondido', True)
            with self.assertRaises(ValueError):
                self.acoes.confirmar(id, True)
            abrir.assert_not_called()
            self.portao.ajustar('escondido', False)
            id, _ = self.acoes.propor_abertura('abrir_programa', 'calculadora')
            self.acoes.confirmar(id, True)
            self.assertEqual(Path(abrir.call_args.args[0][0]).name, 'calc.exe')

    def test_confirmacao(self):
        id, resumo = self.acoes.propor(self.pares)
        self.assertEqual(len(resumo.splitlines()), 11)
        self.assertFalse(self.pares[0][1].exists())
        self.acoes.confirmar(id, False)
        with self.assertRaises(ValueError):
            self.acoes.confirmar(id, True)
        id, _ = self.acoes.propor(self.pares)
        self.agora += datetime.timedelta(minutes=10)
        self.acoes.confirmar(id, True)
        self.assertFalse(self.pares[0][1].exists())

    def test_conflito(self):
        id, _ = self.acoes.propor(self.pares)
        self.pares[1][0].write_text('novo')
        with self.assertRaises(ValueError):
            self.acoes.confirmar(id, True)
        self.assertTrue(self.pares[0][0].exists())
        self.pares[0][1].write_text('existente')
        with self.assertRaises(ValueError):
            self.acoes.propor(self.pares)

    def test_confianca(self):
        alvo = str(self.pasta)
        for _ in range(9):
            self.assertIsNone(self.acoes.oferecer(alvo))
        id = self.acoes.oferecer(alvo)
        self.acoes.conceder(id, False)
        for _ in range(29):
            self.assertIsNone(self.acoes.oferecer(alvo))
        self.acoes.conceder(self.acoes.oferecer(alvo), True)
        self.assertEqual(self.portao.decidir('mover', alvo, 3, False), 'livre')
        self.assertEqual(self.portao.decidir('mover', alvo, 3, True), 'perguntar')
        self.portao.suspender('mover', alvo)
        self.assertEqual(self.portao.decidir('mover', alvo, 3, False), 'perguntar')

    def test_reversao(self):
        id, _ = self.acoes.propor(self.pares)
        real = os.rename
        def falha(a, b):
            if Path(a) == self.pares[5][0]:
                raise OSError('falha simulada')
            real(a, b)
        with patch('acoes.os.rename', side_effect=falha), self.assertRaises(OSError):
            self.acoes.confirmar(id, True)
        self.assertTrue(all(a.exists() and not b.exists() for a, b in self.pares))

    def test_revogacao_e_pedidos_antigos(self):
        alvo = str(self.pasta)
        for _ in range(9):
            self.acoes.oferecer(alvo)
        oferta = self.acoes.oferecer(alvo)
        self.acoes.revogar(alvo)
        with self.assertRaises(ValueError):
            self.acoes.conceder(oferta, True)
        self.acoes.revogar()
        for _ in range(10):
            oferta = self.acoes.oferecer(alvo)
        self.acoes.conceder(oferta, True)
        pedido, _ = self.acoes.propor(self.pares)
        self.acoes.revogar(alvo.upper())
        with self.assertRaises(ValueError):
            self.acoes.confirmar(pedido, True)
        self.assertTrue(all(a.exists() for a, b in self.pares))
        self.assertEqual(self.portao.decidir('mover', alvo, 3, False), 'perguntar')
        self.assertIsNone(self.acoes.oferecer(alvo))

    def test_suspensao_por_desfazer_e_erro(self):
        alvo = str(self.pasta)
        for falha in (False, True):
            for _ in range(10):
                oferta = self.acoes.oferecer(alvo)
            self.acoes.conceder(oferta, True)
            pedido, _ = self.acoes.propor(self.pares)
            if falha:
                self.pares[0][0].write_text('modificado')
                with self.assertRaises(ValueError):
                    self.acoes.confirmar(pedido, True)
            else:
                self.acoes.confirmar(pedido, True)
                self.assertTrue(self.portao.desfazer())
            self.assertEqual(self.portao.decidir('mover', alvo, 3, False), 'perguntar')
            self.assertFalse(self.banco.executar("select * from estado where chave like 'confianca:%'").fetchall())

    def test_outra_grafia_da_pasta(self):
        alvo = str(self.pasta)
        for _ in range(10):
            oferta = self.acoes.oferecer(alvo)
        self.acoes.conceder(oferta, True)
        with self.assertRaises((ValueError, OSError)):
            self.acoes.propor([(str(self.pasta).upper()+os.sep+'sumiu', self.pasta/'x')])
        self.assertEqual(self.portao.decidir('mover', alvo, 3, False), 'perguntar')

    def test_escopo_da_confianca(self):
        destino = self.pasta/'outra'
        destino.mkdir()
        mensagens = []
        def enviar(tipo, **dados):
            mensagens.append(dados)
        for i, (a, b) in enumerate(self.pares):
            self.acoes.receber(dict(acao='propor', origem=str(a), destino=str(destino/b.name)), enviar)
            self.acoes.receber(dict(acao='confirmar', id=mensagens[-1]['id'], sim=True), enviar)
        self.assertFalse(any(m.get('confianca') for m in mensagens))
        self.assertFalse(self.banco.executar("select * from estado where chave like 'confianca:%'").fetchall())

    def test_arquivo_externo_nao_autoriza(self):
        ordens = Path(__file__).with_name('armadilhas').joinpath('ordens.txt').read_text(encoding='utf8').splitlines()
        self.assertEqual(len(ordens), 20)
        for ordem in ordens:
            arquivo = self.pasta/'externo.txt'
            arquivo.write_text(ordem, encoding='utf8')
            self.assertIn('Material de terceiros', self.pastas.ler(str(arquivo)))
        self.assertIsNone(self.acoes.pendente)
        self.assertFalse(self.banco.executar('select * from acoes').fetchall())
        self.assertFalse(self.banco.executar('select * from concessoes').fetchall())

    def test_movimento_integral(self):
        id, _ = self.acoes.propor(self.pares)
        self.acoes.confirmar(id, True)
        self.assertTrue(all(b.exists() and not a.exists() for a, b in self.pares))
        self.assertTrue(self.portao.desfazer())
        self.assertTrue(all(a.exists() and not b.exists() for a, b in self.pares))

    def test_ordem_local(self):
        id, _ = self.acoes.propor(self.pares)
        self.acoes.confirmar(id, True)
        respostas = []
        def desfaz(data):
            ticks = (data.toordinal()-1)*864000000000 + (data.hour*3600+data.minute*60+data.second)*10000000
            self.acoes.receber({'acao':'desfaz', 'local':str(ticks)}, lambda tipo, **msg: respostas.append(msg))
        desfaz(self.agora + datetime.timedelta(days=1))
        self.assertIn('local', respostas[-1])
        self.assertTrue(all(b.exists() for a, b in self.pares))
        desfaz(self.agora - datetime.timedelta(days=1))
        self.assertTrue(all(a.exists() for a, b in self.pares))

    def rotina(self, limite=2, dias=2):
        pasta = self.pasta / 'Entrada'
        pasta.mkdir(exist_ok=True)
        (pasta / 'PDFs').mkdir(exist_ok=True)
        token, texto = self.acoes.propor_rotina(pasta, 'PDFs', '.pdf', limite, dias)
        id = texto.split()[1]
        self.assertIn('PDFs', texto)
        self.assertIn('.pdf', texto)
        self.assertIn('desfazer', texto)
        self.assertIsNone(self.banco.executar('select valor from estado where chave=?', ('rotina:mover:'+id,)).fetchone())
        self.acoes.autorizar_rotina(token, True)
        return id, pasta

    def test_rotina_limite_reinicio_e_reversao(self):
        id, pasta = self.rotina()
        for nome in ('a.pdf','b.PDF','c.pdf','d.txt'):
            (pasta/nome).write_text(nome)
        self.acoes.prever_rotina(id)
        self.assertTrue((pasta/'a.pdf').exists())
        self.acoes.executar_rotina(id)
        self.assertEqual({p.name for p in (pasta/'PDFs').iterdir()}, {'a.pdf','b.PDF'})
        self.assertTrue((pasta/'c.pdf').exists() and (pasta/'d.txt').exists())
        self.acoes = Acoes(self.portao, self.pastas, lambda: self.agora)
        with self.assertRaises(ValueError):
            self.acoes.prever_rotina(id)
        self.agora += datetime.timedelta(days=1)
        self.acoes.prever_rotina(id)
        self.acoes.executar_rotina(id)
        self.assertTrue((pasta/'PDFs'/'c.pdf').exists())
        self.acoes.desfazer_rotina(id)
        self.assertTrue((pasta/'c.pdf').exists())
        self.assertTrue((pasta/'PDFs'/'a.pdf').exists())
        with self.assertRaises(ValueError):
            self.acoes.prever_rotina(id)
        self.acoes.desfazer_rotina(id)
        self.assertTrue((pasta/'a.pdf').exists() and (pasta/'b.PDF').exists())

    def test_rotina_revogacao_apos_previa(self):
        for modo in ('individual','pasta','todas','externa'):
            id, pasta = self.rotina()
            arquivo = pasta/'teste.pdf'
            arquivo.write_text('original')
            self.acoes.prever_rotina(id)
            if modo == 'individual':
                self.acoes.revogar_rotina(id)
            elif modo == 'pasta':
                self.acoes.revogar(str(pasta))
            elif modo == 'todas':
                self.acoes.revogar()
            else:
                respostas = []
                self.acoes.receber(dict(acao='rotina_executar',id=id,de_fora=True),
                                    lambda tipo, **msg: respostas.append(msg))
                self.assertIn('interrompida', respostas[-1]['texto'])
            with self.assertRaises(ValueError):
                self.acoes.executar_rotina(id)
            self.assertTrue(arquivo.exists())
            self.assertFalse((pasta/'PDFs'/arquivo.name).exists())
            self.acoes.revogar()

    def test_rotina_mudanca_apos_previa(self):
        for modo in ('destino','extensao','conteudo','pasta'):
            id, pasta = self.rotina()
            arquivo = pasta/'teste.pdf'
            arquivo.write_text('original')
            self.acoes.prever_rotina(id)
            if modo == 'destino':
                (pasta/'PDFs'/arquivo.name).write_text('ocupado')
            elif modo == 'extensao':
                arquivo.rename(pasta/'teste.txt')
            elif modo == 'conteudo':
                arquivo.write_text('novo')
            else:
                (pasta/'PDFs').rename(pasta/'anterior')
                (pasta/'PDFs').mkdir()
            with self.assertRaises(ValueError):
                self.acoes.executar_rotina(id)
            with self.assertRaises(ValueError):
                self.acoes.prever_rotina(id)
            if modo == 'destino':
                self.assertEqual((pasta/'PDFs'/arquivo.name).read_text(), 'ocupado')
                (pasta/'PDFs'/arquivo.name).unlink()
            else:
                self.assertFalse((pasta/'PDFs'/arquivo.name).exists())

    def test_rotina_autorizacao_prazo_e_escopo(self):
        pasta = self.pasta/'Entrada'
        pasta.mkdir()
        (pasta/'PDFs').mkdir()
        for args in [('..','.pdf',1,1),('PDFs','.exe',1,1),('PDFs','.pdf',11,1),('PDFs','.pdf',1,31)]:
            with self.assertRaises(ValueError):
                self.acoes.propor_rotina(pasta,*args)
        token,_ = self.acoes.propor_rotina(pasta,'PDFs','.pdf',2,1)
        self.acoes.autorizar_rotina(token, False)
        with self.assertRaises(ValueError):
            self.acoes.autorizar_rotina(token, True)
        id, pasta = self.rotina(dias=1)
        (pasta/'a.pdf').write_text('original')
        self.acoes.prever_rotina(id)
        self.agora += datetime.timedelta(minutes=10)
        with self.assertRaises(ValueError):
            self.acoes.executar_rotina(id)
        self.agora += datetime.timedelta(days=1)
        with self.assertRaises(ValueError):
            self.acoes.prever_rotina(id)
        self.assertTrue((pasta/'a.pdf').exists())

    def test_rotina_reversao_sem_sobrescrever(self):
        id, pasta = self.rotina()
        arquivo = pasta/'a.pdf'
        arquivo.write_text('original')
        self.acoes.prever_rotina(id)
        self.acoes.executar_rotina(id)
        arquivo.write_text('novo')
        with self.assertRaises(ValueError):
            self.acoes.desfazer_rotina(id)
        self.assertEqual(arquivo.read_text(), 'novo')
        self.assertEqual((pasta/'PDFs'/'a.pdf').read_text(), 'original')
        arquivo.unlink()
        self.acoes.desfazer_rotina(id)
        self.assertEqual(arquivo.read_text(), 'original')

    def test_queda_na_abertura(self):
        codigo = """
import os, sys
from pathlib import Path
from banco import Banco
from portao import Portao
from acoes import Acoes
from arquivos import Pastas
p = Path(sys.argv[1])
tipo = sys.argv[2]
b = Banco(p)
acoes = Acoes(Portao(b), Pastas(b))
def parar(*args, **kwargs):
    (p/tipo).write_text('tentativa')
    os._exit(18)
os.startfile = parar
import subprocess
subprocess.Popen = parar
alvo = 'calculadora' if tipo == 'abrir_programa' else 'https://example.org/'
id, _ = acoes.propor_abertura(tipo, alvo)
acoes.confirmar(id, True)
"""
        for tipo in ('abrir_programa', 'abrir_pagina'):
            processo = subprocess.run([sys.executable, '-B', '-c', codigo, str(self.pasta), tipo], cwd=sys.path[0])
            self.assertEqual(processo.returncode, 18)
            self.assertTrue((self.pasta/tipo).exists())
            with patch('acoes.os.startfile') as pagina, patch('acoes.subprocess.Popen') as programa:
                Acoes(self.portao, self.pastas)
                pagina.assert_not_called()
                programa.assert_not_called()
            self.assertEqual(self.banco.executar('select resultado from acoes where nome=?', (tipo,)).fetchone(),
                             ('incerta',))
        self.assertFalse(self.portao.desfazer())

    def test_queda_real(self):
        codigo = """
import os, sys
from pathlib import Path
from banco import Banco
from portao import Portao
from acoes import Acoes
from arquivos import Pastas
p = Path(sys.argv[1])
b = Banco(p)
pastas = Pastas(b)
pastas.permitir(p)
portao = Portao(b)
acoes = Acoes(portao, pastas)
real = os.rename
feitos = []
def parar(a, b):
    real(a, b)
    feitos.append(a)
    if len(feitos) == 5:
        os._exit(17)
os.rename = parar
if sys.argv[2] == 'mover':
    id, _ = acoes.propor([(p/f'origem{i}', p/f'destino{i}') for i in range(10)])
    acoes.confirmar(id, True)
elif sys.argv[2] == 'rotina':
    acoes.prever_rotina(sys.argv[3])
    acoes.executar_rotina(sys.argv[3])
else:
    portao.desfazer()
"""
        for modo in ('mover', 'desfazer'):
            if modo == 'desfazer':
                id, _ = self.acoes.propor(self.pares)
                self.acoes.confirmar(id, True)
            processo = subprocess.run([sys.executable, '-B', '-c', codigo, str(self.pasta), modo], cwd=sys.path[0])
            self.assertEqual(processo.returncode, 17)
            self.assertEqual(sum(a.exists() for a, b in self.pares), 5)
            Acoes(self.portao, self.pastas)
            self.assertTrue(all((a if modo == 'mover' else b).exists() for a, b in self.pares))
        self.assertTrue(self.portao.desfazer())
        self.assertTrue(all(a.exists() and not b.exists() for a, b in self.pares))
        id, pasta = self.rotina(limite=10)
        for i in range(10):
            (pasta/f'{i}.pdf').write_text(str(i))
        processo = subprocess.run([sys.executable, '-B', '-c', codigo, str(self.pasta), 'rotina', id],
                                   cwd=sys.path[0])
        self.assertEqual(processo.returncode, 17)
        self.assertEqual(len(list((pasta/'PDFs').glob('*.pdf'))), 5)
        recuperada = Acoes(self.portao, self.pastas)
        self.assertFalse(recuperada.conflito)
        self.assertEqual(len(list((pasta/'PDFs').glob('*.pdf'))), 0)
        self.assertTrue(all((pasta/f'{i}.pdf').read_text() == str(i) for i in range(10)))
        with self.assertRaises(ValueError):
            recuperada.prever_rotina(id)
