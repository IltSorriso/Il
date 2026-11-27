import Base
import ../../nucleo/blake3.bend as B

def ciclo(n: Nat, +i: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n:
      B.reverseU(acc, Nil{})
    case 1n+p:
      ciclo(p, (Nat.add(i, 1n) : Nat), U32.from_nat(Nat.mod(i, 256n)) <> acc)

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print(B.enderecoDeBytes(ciclo(262144n, 0n, Nil{})))
