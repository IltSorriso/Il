import Base
import ../nucleo/blake3.bend as B

# ===========================================================================
# testes do BLAKE3 — vetores conhecidos, escritos e rodados em Bend.
#
#   bend tests/blake3.bend
#
# Os valores esperados são as 8 palavras little-endian do digest. Fixar as
# palavras (e não o hex) evita escrever conversão antes de precisar dela.
#
# Em Bend um def só chama o que está ACIMA: ajudantes primeiro, main por último.
# ===========================================================================

def veredito(b: Bool) -> String:
  match b:
    case True{}:
      "ok   "
    case False{}:
      "FALHA"

def confere(nome: String, +obtido: String, esperado: String) -> IO(Unit):
  do IO<Unit>:
    IO.print(veredito(String.eq(obtido, esperado)) ++ " " ++ nome ++ " = " ++ obtido)

# 64 bytes iguais a 'a'.
def listaDeA(n: Nat) -> List<&2, U32>:
  match n:
    case 0n:
      Nil{}
    case 1n+p:
      97 <> listaDeA(p)

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print("— BLAKE3 (um bloco) —")

    # "abc": o vetor canônico de todo hash.
    confere("abc",
      B.mostra(B.hash1([97, 98, 99])),
      "2897426276 860964408 1966847743 3045931559 1180222792 64715101 1822176765 2241707477 ")

    # "abcd": exercita o padding de bloco parcial.
    confere("abcd",
      B.mostra(B.hash1([97, 98, 99, 100])),
      "2174262412 2216320384 2765554289 2428065838 2296219856 343101352 2172853463 723474183 ")

    # 64 bytes exatos: bloco cheio, sem padding de conteúdo.
    confere("64 bytes de 'a'",
      B.mostra(B.hash1(listaDeA(64n))),
      "693185607 276783117 4248182797 2423643598 3913654971 908192685 2067465802 3347172020 ")
