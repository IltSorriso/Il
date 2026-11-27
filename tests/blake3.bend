import Base
import ../nucleo/blake3.bend as B

# ===========================================================================
# testes/blake3.bend — o endereço contra vetores conhecidos.
#
# O algoritmo é o do bend-collections (vendorizado em `nucleo/blake/`). O que se
# testa aqui é a FRONTEIRA: bytes → `blake3:<hex>`, e a concordância com
# endereços calculados por outras implementações.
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

def bytesA(n: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n:
      acc
    case 1n+p:
      bytesA(p, 97 <> acc)

def ciclo(n: Nat, +i: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n:
      B.reverseU(acc, Nil{})
    case 1n+p:
      ciclo(p, (Nat.add(i, 1n) : Nat), U32.from_nat(Nat.mod(i, 256n)) <> acc)

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print("— endereço: vetores conhecidos —")

    confere("abc", B.enderecoDe("abc"),
      "blake3:6437b3ac38465133ffb63b75273a8db548c558465d79db03fd359c6cd5bd9d85")

    confere("1024 bytes", B.enderecoDeBytes(bytesA(1024n, Nil{})),
      "blake3:5a1c9e5d85d9898297037e8e24f69bb0e604a84c91c3b3ef4784a374812900d9")

    confere("1025 bytes (2 chunks)", B.enderecoDeBytes(bytesA(1025n, Nil{})),
      "blake3:c59d2e12583df14d951e757a42f1734d355c8c5b1db6b6a33ab2bfabeed40c7d")

    confere("1500 bytes", B.enderecoDeBytes(bytesA(1500n, Nil{})),
      "blake3:275245ebeca2479343a5beef65ddea497fd356f03c056b868bb2667de08ca242")

    confere("3000 bytes (3 chunks, ímpar)", B.enderecoDeBytes(bytesA(3000n, Nil{})),
      "blake3:a012abdd339b966bfbf116187ba42db7a6aea0ca9d47219b0f88efdf99cd1b2e")

    confere("5000 bytes (5 chunks)", B.enderecoDeBytes(bytesA(5000n, Nil{})),
      "blake3:09d0d29a5f2dc69dff0809823ca867836c3a3cfb00e12df06d92e3f0f70629e9")

    confere("65536 bytes (64 chunks)", B.enderecoDeBytes(bytesA(65536n, Nil{})),
      "blake3:028712f89696339b8c9ecbb821977d434235d8ae98821d29094933439b2b402b")

    confere("mídia do corpus (64 KiB, bytes 0..255)",
      B.enderecoDeBytes(ciclo(65536n, 0n, Nil{})),
      "blake3:f16c9f867cc5384c7329aa4481eba6518c50ab21bf8a615e26bad55e57569b2c")
