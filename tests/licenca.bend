import Base
import ../nucleo/juiz.bend as J
import ../nucleo/deposito.bend as D
import ../nucleo/blake3.bend as B
import ../spec/licenca.bend as S
import ../spec/ponte.bend as P

# ===========================================================================
# testes/licenca.bend — diferencial entre a ESPECIFICAÇÃO e o NÚCLEO.
#
#   bend tests/licenca.bend
#
# A especificação (spec/licenca.bend) decide por CONTAGEM de objetos que casam
# endereço e tipo. O núcleo decide por CADEIA com parada no primeiro achado.
# Duas formulações da mesma regra: se concordarem em todos os casos abaixo, é
# evidência de que dizem a mesma coisa.
#
# Isto é TESTE, não prova. A lei universal (para todo v e todo depósito) está
# pendente — exige indução sobre a contagem, e não se finge que está feita.
# ===========================================================================

def veredito(b: Bool) -> String:
  match b:
    case True{}: "ok   "
    case False{}: "FALHA"

def caso(nome: String, +v: String, +itens: List<&2, D.Item>) -> IO(Unit):
  do IO<Unit>:
    IO.print(veredito(P.concordam(v, itens)) ++ " " ++ nome)

# --- endereços de teste ----------------------------------------------------

def CAT() -> String:
  "blake3:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"

def MUS() -> String:
  "blake3:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"

def FANT() -> String:
  "blake3:cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc"

def VAZIO() -> List<&2, D.Item>:
  Nil{}

def SO_CAT() -> List<&2, D.Item>:
  [ D.I{CAT(), "licenca", B.bytesDe( "") } ]

def SO_MUS() -> List<&2, D.Item>:
  [ D.I{MUS(), "musica", B.bytesDe( "") } ]

def AMBOS() -> List<&2, D.Item>:
  [ D.I{CAT(), "licenca", B.bytesDe( "") }, D.I{MUS(), "musica", B.bytesDe( "") } ]

def DOIS_IGUAIS() -> List<&2, D.Item>:
  [ D.I{CAT(), "licenca", B.bytesDe( "") }, D.I{CAT(), "licenca", B.bytesDe( "") } ]

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print("— spec × núcleo: licença —")

    caso("reservado, depósito vazio",     "reservado", VAZIO())
    caso("reservado, com catálogo",       "reservado", SO_CAT())
    caso("catálogo presente",             CAT(), SO_CAT())
    caso("catálogo ausente",              CAT(), SO_MUS())
    caso("endereço de música",            MUS(), AMBOS())
    caso("endereço fantasma",             FANT(), AMBOS())
    caso("lixo, nem reservado nem end.",  "lixo", AMBOS())
    caso("vazio, nem reservado nem end.", "", AMBOS())
    caso("depósito com dois iguais",      CAT(), DOIS_IGUAIS())
    caso("só o prefixo, sem 64",          "blake3:aaa", SO_CAT())
