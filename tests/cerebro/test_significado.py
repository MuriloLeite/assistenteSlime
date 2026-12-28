import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import _caminho
from banco import Banco
from fatos import Fatos
from significado import Significado, avaliar, baixar, conferir


CASOS = [
    ('Meu carro é azul.', 'Qual a cor do veículo?'),
    ('Prefiro café sem açúcar.', 'Como gosto da bebida quente?'),
    ('Moro em Recife.', 'Onde fica minha residência?'),
    ('Meu cachorro se chama Bento.', 'Qual o nome do meu cão?'),
    ('Estudo francês.', 'Que idioma aprendo?'),
    ('A reunião é na terça.', 'Quando será o encontro?'),
    ('Corro pela manhã.', 'Em qual horário pratico corrida?'),
    ('Gosto de jazz.', 'Qual gênero musical aprecio?'),
    ('Trabalho em casa.', 'Onde é meu escritório?'),
    ('Uso Linux.', 'Qual sistema operacional utilizo?'),
    ('Tenho uma bicicleta verde.', 'Qual a cor da minha bike?'),
    ('Minha irmã é médica.', 'Qual a profissão da minha irmã?'),
    ('Meu aniversário é em maio.', 'Quando faço anos?'),
    ('Prefiro livros impressos.', 'Como gosto de ler?'),
    ('O almoço é ao meio-dia.', 'Quando faço a refeição principal?'),
    ('Gosto de chá de hortelã.', 'Qual infusão prefiro?'),
    ('O ônibus passa às oito.', 'Quando chega o transporte coletivo?'),
    ('Minha mãe mora em Salvador.', 'Onde vive minha mãe?'),
    ('O projeto se chama Aurora.', 'Como batizei o trabalho?'),
    ('Durmo cedo.', 'Qual meu hábito de sono?'),
    ('Sou vegetariano.', 'Tenho alguma restrição alimentar?'),
    ('Meu time é o Sport.', 'Para qual clube torço?'),
    ('Viajo em julho.', 'Em que mês saio de férias?'),
    ('Uso óculos para ler.', 'Preciso de lentes para leitura?'),
    ('O escritório fica no centro.', 'Onde trabalho presencialmente?'),
    ('O curso acaba em março.', 'Quando termina a formação?'),
    ('Gosto de desenhar.', 'Qual atividade artística prefiro?'),
    ('Meu gato é branco.', 'Qual a cor do felino?'),
    ('Estudo à noite.', 'Em que turno faço as lições?'),
    ('Meu celular é Android.', 'Qual sistema usa meu telefone?'),
]


def medir(modelo):
    with tempfile.TemporaryDirectory() as pasta:
        banco = Banco(pasta)
        try:
            fatos = Fatos(banco)
            casos = [(pergunta, fatos.anotar(texto, 'teste', 'disse')) for texto, pergunta in CASOS]
            return avaliar(fatos, casos, modelo)
        finally:
            banco.fechar()


class TesteSignificado(unittest.TestCase):
    def test_download_bloqueado(self):
        with self.assertRaises(PermissionError):
            baixar('pasta')
        with tempfile.TemporaryDirectory() as pasta:
            arquivo = Path(pasta)/'tokenizer.json'
            arquivo.write_bytes(b'errado')
            with self.assertRaises(ValueError):
                conferir(arquivo, 'tokenizer.json')

    def test_criterios_e_ciclo(self):
        class Simulado:
            def comparar(self, pergunta, fatos):
                esperado = dict((p, t) for t, p in CASOS)[pergunta]
                return {f.id: float(f.texto == esperado) for f in fatos}

        modelo = Significado('', lambda _: Simulado())
        self.addCleanup(modelo.soltar)
        palavras, combinado, passou = medir(modelo)
        self.assertEqual(combinado, 30)
        self.assertTrue(passou)
        self.assertLessEqual(palavras, 27)
        self.assertEqual(modelo.timer.interval, 600)
        modelo.soltar()
        self.assertIsNone(modelo.modelo)

    def test_privacidade(self):
        with tempfile.TemporaryDirectory() as pasta:
            banco = Banco(pasta)
            fatos = Fatos(banco)
            fatos.anotar('café', 'gosto', 'disse')
            fatos.anotar('chá', 'gosto', 'fora')
            modelo = unittest.mock.Mock()
            modelo.comparar.return_value = {}
            fatos.buscar('bebida', so_dito=True, significado=modelo)
            self.assertEqual([f.texto for f in modelo.comparar.call_args.args[1]], ['café'])
            banco.fechar()
