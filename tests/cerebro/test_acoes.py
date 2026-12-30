"""Os nomes de ação são os mesmos no Python, no PowerShell e no C#. Um nome errado some sem erro."""
import re
import unittest
from pathlib import Path

import _caminho  # noqa: F401
import espontaneo
import movimentos

RAIZ = Path(__file__).resolve().parents[2]
# O corpo treme, mas a mente não tem esse gesto: não sente efeito nem aprende com ele.
FORA_DA_MENTE = {'tremer'}
# Atos da mente que o corpo trata à parte, sem um estado com o mesmo nome.
ATOS_ESPECIAIS = {'fantasy', 'casa', 'explorar'}


def ler(nome):
    return (RAIZ / nome).read_text(encoding='utf-8-sig')


def trecho(texto, inicio, fim):
    """O que há entre dois marcos. Marco que sumiu é falha, não lista vazia."""
    achado = re.search(inicio + r'(.*?)' + fim, texto, re.S | re.M)
    if not achado:
        raise AssertionError('não achei no código: ' + inicio)
    return achado.group(1)


def tabela(texto, nome):
    corpo = trecho(texto, r'^\$' + nome + r'\s*=\s*(?:\[ordered\])?@\{', r'\}')
    return dict(re.findall(r"(\w+)='([^']*)'", corpo))


def lista(texto, nome):
    return re.findall(r"'([^']*)'", trecho(texto, r'^\$' + nome + r'\s*=', r'$'))


class Acoes(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.contexto = ler('slime-context.ps1')
        cls.passos = tabela(cls.contexto, 'slimeSteps')
        cls.fez = tabela(cls.contexto, 'slimeDid')
        # os desenhos de cada estado, no laço dos quadros
        quadros = trecho(ler('slime.ps1'), r'^  switch \(\$q\.st\) \{', r'^  \}')
        cls.estados = set(re.findall(r"(?m)^    '(\w+)'\s*\{", quadros))
        mente = ler('slime-mind.cs')
        cls.atos = re.findall(r'new SlimeAct\("(\w+)"', trecho(mente, r'SlimeAct\[\] Acts = \{', r'\};'))
        cls.gestos = re.findall(r'(?:Gesture|new SlimeAct)\("(\w+)"', trecho(mente, r'SlimeAct\[\] Gestures = \{', r'\};'))
        cls.primeiro_gesto = int(trecho(mente, r'ActionSlots = ', r','))

    def iguais(self, um, outro):
        self.assertTrue(outro)
        self.assertEqual(sorted(um), sorted(outro))

    def test_o_corpo_aceita_todo_passo_do_modelo(self):
        # Receive-SlimeImpulse descarta o que não está em $slimeDid
        self.iguais([*espontaneo.GESTOS, *espontaneo.LUGARES], self.fez)

    def test_todo_passo_tem_quem_o_execute(self):
        executa = trecho(self.contexto, r'^function Invoke-SlimeStep', r'^\}')
        tratados = set(self.passos) | set(re.findall(r"\$step -eq '(\w+)'", executa)) | set(re.findall(r'(\w+)=\.\d', executa))
        nomes = {n for n in [*espontaneo.GESTOS, *espontaneo.LUGARES] if not n.startswith('sinal_')}
        self.assertEqual(sorted(nomes - tratados), [])
        self.assertIn("-like 'sinal_*'", executa)

    def test_aparencia(self):
        nomes = [n for t in ('slimeHats', 'slimeTrims', 'slimeColors') for n in tabela(self.contexto, t)]
        self.iguais(espontaneo.APARENCIA, nomes)

    def test_atividades_da_casa(self):
        casa = ler('slime-home.ps1')
        self.iguais(set(espontaneo.CASA) - {'casa:sair'}, ['casa:' + n for n in lista(casa, 'slimeHomeActs')])
        self.assertIn("$name -eq 'sair'", casa)

    def test_todo_gesto_e_um_estado_do_corpo(self):
        self.assertTrue(self.passos and self.estados)
        self.assertEqual(sorted(set(self.passos.values()) - self.estados), [])

    def test_a_mente_conhece_os_gestos(self):
        # Practice ignora calado um nome que não conhece
        self.assertEqual(sorted(set(self.passos.values()) - {*self.atos, *self.gestos} - FORA_DA_MENTE), [])

    def test_todo_ato_da_mente_e_um_estado_do_corpo(self):
        self.assertTrue(self.atos and self.gestos)
        self.assertEqual(sorted({*self.atos, *self.gestos} - self.estados - ATOS_ESPECIAIS), [])
        mente = ler('slime-mind.ps1')
        for nome in ATOS_ESPECIAIS:
            self.assertRegex(mente, rf"\$act -(eq|in) [^)]*'{nome}'")

    def test_lugares_da_mente_pelo_numero(self):
        # Get-SlimeWillingness chama o ato pela posição, não pelo nome
        numeros = dict(re.findall(r'(\w+)=(\d+)', trecho(self.contexto, r'\$slot=@\{', r'\}')))
        esperado = {passo: str(self.primeiro_gesto + self.gestos.index(ato))
                    for passo, ato in (('ir_para_casa', 'casa'), ('ir_outra_tela', 'explorar'))}
        self.assertEqual(numeros, esperado)

    def test_o_outro_reconhece_os_gestos(self):
        par = ler('slime-pair.ps1')
        estados = lista(par, 'slimeGestureStates')
        self.iguais(self.passos.values(), estados)
        self.assertEqual(len(estados), len(lista(par, 'slimeGestureSeen')))

    def test_movimentos_inventados(self):
        atos = ler('slime-acts.ps1')
        aceitos = re.findall(r"'(\w+)'", trecho(atos, r'\$step\.faz -cnotin ', r'\)'))
        self.iguais(movimentos.ACOES, aceitos)
        poses = trecho(atos, r'^function Get-SlimeMovementPose', r'^\}')
        parados = {'falar', 'esperar'}   # não mexem na pose
        self.assertEqual(sorted(set(aceitos) - parados - set(re.findall(r"(?m)^\s*'(\w+)'\s*\{", poses))), [])


if __name__ == '__main__':
    unittest.main()
