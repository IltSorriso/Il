import Base
import ../nucleo/blake3.bend as B

# ===========================================================================
# testes/endereco.bend — o BLAKE3 do núcleo contra ENDEREÇOS REAIS do corpus.
#
#   bend tests/endereco.bend
#
# Os nomes dos arquivos em `corpus/` são endereços calculados por OUTRA
# implementação, antes deste projeto existir. Se os nossos baterem, o BLAKE3 em
# Bend concorda com o mundo — e é a primeira verificação fim-a-fim do projeto.
# ===========================================================================

def veredito(b: Bool) -> String:
  match b:
    case True{}:
      "ok   "
    case False{}:
      "FALHA"

def confere(nome: String, +obtido: String, esperado: String) -> IO(Unit):
  do IO<Unit>:
    IO.print(veredito(String.eq(obtido, esperado)) ++ " " ++ nome)

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print("— endereço: BLAKE3 do núcleo × corpus real —")

    confere("'conteudo do segundo arquivo\\n'",
      B.enderecoDe("conteudo do segundo arquivo\n"),
      "blake3:989ad5738929d9a2afe8d6c43957cecc53c6743f79824ace6db97bd8d41e7c9a")

    confere("'conteudo do primeiro arquivo\\n'",
      B.enderecoDe("conteudo do primeiro arquivo\n"),
      "blake3:6b4b8735c57428cda66f408dac9d799a3fe06c26559aeb1f916e8d6e660a6629")

    confere("'O texto do objeto de exemplo.\\n'",
      B.enderecoDe("O texto do objeto de exemplo.\n"),
      "blake3:80e9979a153677f0b5ca3e83772212c235eddac2a707d0a602476d1d65c28491")

    confere("'Primeira parte: ...\\n'",
      B.enderecoDe("Primeira parte: o todo e a reuniao das partes.\n"),
      "blake3:5d2082f476c0673da581460a531590c77e9044312926aa3f811098b579270fe9")

    confere("'Segunda parte: ...\\n'",
      B.enderecoDe("Segunda parte: a ordem e declarada pela bolha.\n"),
      "blake3:a3dc50b258f4a112d4a375161cb0fbd97e1d771d563a11f4e152ec65b9559d6e")
