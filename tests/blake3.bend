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
# Os comprimentos foram escolhidos nos LIMITES: 0 e 1 (mensagem vazia e o
# menor caso), 63 e 64 (bloco parcial e bloco cheio), 100 (bloco parcial no
# meio), 1023 e 1024 (último bloco parcial e chunk cheio de 16 blocos).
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

# n bytes iguais a 'a' (97).
def as(n: Nat) -> List<&2, U32>:
  match n:
    case 0n:
      Nil{}
    case 1n+p:
      97 <> as(p)

# n bytes 'a' como LISTA (de cauda): para 64 KiB o caminho por String estoura
# a pilha em `String.to_list`, que é da Base.
def bytesA(n: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n:
      acc
    case 1n+p:
      bytesA(p, 97 <> acc)

# n caracteres 'a' como STRING (para o endereço, que recebe texto).
def asStr(n: Nat) -> String:
  match n:
    case 0n:
      ""
    case 1n+p:
      "a" ++ asStr(p)

def ESPERADO_63() -> String:
  "201730586 2236247797 1014136989 2435030700 865779923 3850601472 4267134018 2040226408 "

# O objeto de mídia do corpus é `bytes(range(256)) * 256` = 64 KiB. Aqui ele é
# RECONSTRUÍDO bit a bit, e o endereço tem de ser o nome do arquivo.
def ciclo(n: Nat, +i: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n:
      B.reverseU(acc, Nil{})
    case 1n+p:
      ciclo(p, (Nat.add(i, 1n) : Nat), U32.from_nat(Nat.mod(i, 256n)) <> acc)

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print("— BLAKE3 (chunk: até 1024 bytes) —")

    confere("0 bytes", B.mostra(B.hashChunk(as(0n))),
      "3108574127 2795633141 3930931360 1237965878 3374697371 3071459757 3398671052 1647452132 ")

    confere("1 byte", B.mostra(B.hashChunk(as(1n))),
      "3710875159 1403283929 1902468498 2733556602 1807097875 3727635540 1821184533 1596006831 ")

    confere("63 bytes", B.mostra(B.hashChunk(as(63n))),
      ESPERADO_63())

    confere("64 bytes", B.mostra(B.hashChunk(as(64n))),
      "693185607 276783117 4248182797 2423643598 3913654971 908192685 2067465802 3347172020 ")

    confere("100 bytes", B.mostra(B.hashChunk(as(100n))),
      "304316062 1690115054 2747349012 2818188946 1884318090 3821975049 1044499197 3771711980 ")

    confere("1023 bytes", B.mostra(B.hashChunk(as(1023n))),
      "1999151569 2040938442 714768094 1231515121 3544885898 2376724501 1055534266 1342348476 ")

    confere("1024 bytes", B.mostra(B.hashChunk(as(1024n))),
      "1570643034 2190072197 2390623127 2963011108 1286079718 4021535633 1956873287 3640666497 ")

    IO.print("— árvore (mensagem > 1024 bytes) —")

    confere("1025 bytes (2 chunks)", B.enderecoDe(asStr(1025n)),
      "blake3:c59d2e12583df14d951e757a42f1734d355c8c5b1db6b6a33ab2bfabeed40c7d")

    confere("1500 bytes (2 chunks)", B.enderecoDe(asStr(1500n)),
      "blake3:275245ebeca2479343a5beef65ddea497fd356f03c056b868bb2667de08ca242")

    confere("3000 bytes (3 chunks, ímpar)", B.enderecoDe(asStr(3000n)),
      "blake3:a012abdd339b966bfbf116187ba42db7a6aea0ca9d47219b0f88efdf99cd1b2e")

    confere("5000 bytes (5 chunks)", B.enderecoDe(asStr(5000n)),
      "blake3:09d0d29a5f2dc69dff0809823ca867836c3a3cfb00e12df06d92e3f0f70629e9")

    # 65536 bytes: NÃO roda. `asStr` é recursivo e `++` é O(n), então 64 KiB
    # estoura a pilha. O digest é conhecido (028712f8…), mas o caminho atual não
    # escala — precisa de Array e recursão de cauda. Limitação registrada.

    # 64 KiB: o tamanho da mídia do corpus. Exige hash direto dos bytes e
    # recursão de cauda em `bytesGo` e `tamU` — antes estourava a pilha.
    confere("65536 bytes (64 chunks)", B.enderecoDeBytes(bytesA(65536n, Nil{})),
      "blake3:028712f89696339b8c9ecbb821977d434235d8ae98821d29094933439b2b402b")

    # A MÍDIA do corpus, reconstruída a partir do padrão dela.
    confere("mídia do corpus (64 KiB, bytes 0..255)",
      B.enderecoDeBytes(ciclo(65536n, 0n, Nil{})),
      "blake3:f16c9f867cc5384c7329aa4481eba6518c50ab21bf8a615e26bad55e57569b2c")

    confere("abc", B.mostra(B.hashChunk([97, 98, 99])),
      "2897426276 860964408 1966847743 3045931559 1180222792 64715101 1822176765 2241707477 ")


