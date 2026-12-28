import unittest

import _caminho  # noqa: F401
import filtro

# montados em pedaços para nenhum segredo "de verdade" ficar escrito no repositório
SEGREDOS = [
    'sk-ant-' + 'api03-' + 'a1B2' * 10,
    'AKIA' + 'ABCDEFGHIJKLMNOP',
    'ghp_' + 'a1' * 20,
    'AIza' + 'b2' * 18,
    'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjMifQ.' + 'c3' * 20,
    '-----BEGIN RSA PRIVATE KEY-----\nMIIabc\n-----END RSA PRIVATE KEY-----',
    'senha=abacaxi123', 'password: hunter22', 'API_KEY="zzz999zzz"', 'token = abc.def.ghi',
]
COMUNS = [
    'reunião amanhã às 15h', 'qual a senha do wifi?', 'preciso trocar a senha hoje', 'o token venceu?',
    'revisar o arquivo slime.ps1', 'a chave do carro sumiu', 'skate na praça sábado', 'AKIRA é um bom filme',
    'ligar para o João: 11 99999-0000', 'o commit ba9eb4e quebrou', 'https://exemplo.com/a?b=1&c=2',
    'gastei R$ 1.234,56', 'lista: pão, leite, café', 'eyJ é o começo de um JWT', 'environment é .NET',
    'private key é um conceito', 'ghp é prefixo do GitHub', 'o e-mail chegou', '"aspas" e *asteriscos*', 'UUID 123e4567-e89b-12d3-a456-426614174000',
]


class TesteFiltro(unittest.TestCase):
    def test_segredos_saem(self):
        for s in SEGREDOS:
            limpo, achados = filtro.limpar('antes ' + s + ' depois')
            self.assertIn('[removido]', limpo, s)
            self.assertTrue(achados, s)
            self.assertIn('antes ', limpo)
            for pedaco in ('abacaxi123', 'hunter22', 'zzz999', 'MIIabc', s if len(s) > 30 else 'abc.def'):
                self.assertNotIn(pedaco, limpo)

    def test_texto_comum_passa(self):
        for t in COMUNS:
            self.assertEqual(filtro.limpar(t), (t, []), t)

    def test_senha_dita_em_frase(self):
        for s in ('minha senha é abacaxi123', 'a senha do banco é hunter22', 'my password is hunter22',
                  'minha senha e zzz999'):
            limpo, achados = filtro.limpar(s)
            self.assertIn('[removido]', limpo, s)
            self.assertTrue(achados, s)
            self.assertNotRegex(limpo, 'abacaxi|hunter|zzz')
        for s in ('esqueci a senha e o usuário', 'onde eu troco a senha?'):
            self.assertEqual(filtro.limpar(s), (s, []), s)

    def test_arquivos_proibidos(self):
        for c in ('.env', 'a/.env.local', 'x\\chave.pem', 'id_rsa', 'cofre.kdbx', 'C:\\p\\.ENV'):
            self.assertTrue(filtro.arquivo_proibido(c), c)
        for c in ('slime.ps1', 'environment.py', 'notas.txt', 'id_rsa_explicado.md'):
            self.assertFalse(filtro.arquivo_proibido(c), c)


if __name__ == '__main__':
    unittest.main()
