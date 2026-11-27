import Base
import ./blake/blake3.bend as K

# ===========================================================================
# blake3.bend — o endereço do Il, sobre o BLAKE3 do bend-collections.
#
# O algoritmo NÃO é escrito aqui. É o de `nucleo/blake/` (MIT, de
# Giulio2002/bend-collections, commit 4a2821d), vendorizado. Este arquivo é a
# FRONTEIRA: bytes do Il entram, `blake3:<64 hex>` sai.
#
# A implementação anterior (escrita à mão neste projeto) foi APAGADA. Ela batia
# os 22 endereços do corpus, mas era 6,7x mais lenta (estado em lista) e não
# tinha prova. Ver `docs/BLAKE3-COMPARACAO.md`.
#
# O que sobra aqui são utilitários de lista e a conversão para `Array<U32>`,
# que é a forma que o BLAKE3 deles consome.
# ===========================================================================

# --- utilitários de lista (não são do hash) --------------------------------

def tamUGo(xs: List<&2, U32>, acc: Nat) -> Nat:
  match xs:
    case Nil{}:
      acc
    case Con{h, t}:
      tamUGo(t, (Nat.add(acc, 1n) : Nat))

def tamU(xs: List<&2, U32>) -> Nat:
  tamUGo(xs, 0n)

def appendU(xs: List<&2, U32>, ys: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}:
      ys
    case Con{h, t}:
      h <> appendU(t, ys)

def reverseU(xs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}:
      acc
    case Con{h, t}:
      reverseU(t, h <> acc)

# --- texto -> bytes ---------------------------------------------------------

def bytesGo(cs: List<&2, Char>, acc: List<&2, U32>) -> List<&2, U32>:
  match cs:
    case Nil{}:
      reverseU(acc, Nil{})
    case Con{h, t}:
      bytesGo(t, Char.to_u32(h) <> acc)

def bytesDe(s: String) -> List<&2, U32>:
  bytesGo(String.to_list(s), Nil{})

# --- digest -> hexadecimal (little-endian por palavra) ----------------------

def casoNivel(b: Bool, +n: Nat) -> Char:
  match b:
    case True{}:
      Char.from_u32(U32.from_nat(Nat.add(48n, n)))
    case False{}:
      Char.from_u32(U32.from_nat(Nat.add(87n, n)))

def nib(+n: Nat) -> Char:
  casoNivel(Nat.is_lt(n, 10n), n)

def bhex(+n: Nat) -> String:
  String.from_list([nib(Nat.div(Nat.mod(n, 256n), 16n)), nib(Nat.mod(n, 16n))])

def palavraHex(w: U32) -> String:
  +n = U32.to_nat(w)
  bhex(n) ++ bhex(Nat.div(n, 256n)) ++ bhex(Nat.div(n, 65536n)) ++ bhex(Nat.div(n, 16777216n))

def hexLista(xs: List<&2, U32>, acc: String) -> String:
  match xs:
    case Nil{}:
      acc
    case Con{h, t}:
      hexLista(t, acc ++ palavraHex(h))

# --- bytes -> Array<U32> (a forma que o BLAKE3 consome) ---------------------

# Menor d com 2^d >= n (o `Array.new` do Base cria 2^d posições).
# Máquina de estado: o passo decide, o laço recursa (Bend proíbe recursão mútua).
type Pot is Data:
  P{d: Nat, tam: Nat, n: Nat}
  Fim{d: Nat}

def passoPot(b: Bool, d: Nat, tam: Nat, n: Nat) -> Pot:
  match b:
    case True{}:
      Fim{d}
    case False{}:
      P{Nat.add(d, 1n), Nat.mul(tam, 2n), n}

def lacoPot(fuel: Nat, x: Pot) -> Nat:
  match fuel:
    case 0n:
      0n
    case 1n+p:
      match x:
        case Fim{d}:
          d
        case P{d, +tam, +n}:
          lacoPot(p, passoPot(Nat.is_le(n, tam), d, tam, n))

def pot2(+n: Nat) -> Nat:
  lacoPot((Nat.add(n, 1n) : Nat), P{0n, 1n, n})

# --- empacotar bytes em palavras (4 bytes little-endian cada) --------------
#
# É a forma que o BLAKE3 deles consome: `blake3(words, byte_length)`, com
# `byte_length <= 4 * words`. Um byte por palavra daria digest errado.

def or4(a: U32, b: U32, c: U32, d: U32) -> U32:
  U32.or(U32.or(a, U32.shln(b, 8n)), U32.or(U32.shln(c, 16n), U32.shln(d, 24n)))

# De cauda: 256 KiB empilhava um quadro por palavra e estourava a pilha.
def empacotaGo(xs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}:
      reverseU(acc, Nil{})
    case Con{a, Nil{}}:
      reverseU(or4(a, 0, 0, 0) <> acc, Nil{})
    case Con{a, Con{b, Nil{}}}:
      reverseU(or4(a, b, 0, 0) <> acc, Nil{})
    case Con{a, Con{b, Con{c, Nil{}}}}:
      reverseU(or4(a, b, c, 0) <> acc, Nil{})
    case Con{a, Con{b, Con{c, Con{d, t}}}}:
      empacotaGo(t, or4(a, b, c, d) <> acc)

def empacota(xs: List<&2, U32>) -> List<&2, U32>:
  empacotaGo(xs, Nil{})

def enche(xs: List<&2, U32>, +i: U32, a: Array<U32>) -> Array<U32>:
  match xs:
    case Nil{}:
      a
    case Con{h, t}:
      enche(t, U32.inc(i), Array.set(U32, a, i, h))

def paraArray(+bs: List<&2, U32>, n: Nat) -> Array<U32>:
  enche(bs, 0, Array.new(U32, pot2(n), 0))

# --- as oito palavras do digest, em lista ----------------------------------

# As 8 palavras do digest, em ordem, sem recursão: o Bend não deixa desestruturar
# um par computado, então cada passo é um `def` que recebe o par como PARÂMETRO.
# Escritos de baixo para cima porque `def` só chama o que está acima.
def passo8(p: Array<U32> & U32, acc: String) -> String:
  (a, w) = p
  acc ++ palavraHex(w)

def passo7(p: Array<U32> & U32, acc: String) -> String:
  (a, w) = p
  passo8(Array.get(U32, a, 7), acc ++ palavraHex(w))

def passo6(p: Array<U32> & U32, acc: String) -> String:
  (a, w) = p
  passo7(Array.get(U32, a, 6), acc ++ palavraHex(w))

def passo5(p: Array<U32> & U32, acc: String) -> String:
  (a, w) = p
  passo6(Array.get(U32, a, 5), acc ++ palavraHex(w))

def passo4(p: Array<U32> & U32, acc: String) -> String:
  (a, w) = p
  passo5(Array.get(U32, a, 4), acc ++ palavraHex(w))

def passo3(p: Array<U32> & U32, acc: String) -> String:
  (a, w) = p
  passo4(Array.get(U32, a, 3), acc ++ palavraHex(w))

def passo2(p: Array<U32> & U32, acc: String) -> String:
  (a, w) = p
  passo3(Array.get(U32, a, 2), acc ++ palavraHex(w))

def passo1(p: Array<U32> & U32, acc: String) -> String:
  (a, w) = p
  passo2(Array.get(U32, a, 1), acc ++ palavraHex(w))

def oitoHex(a: Array<U32>) -> String:
  passo1(Array.get(U32, a, 0), "")

def passoDigest(m: Maybe<&1, Array<U32>>) -> Maybe<String>:
  match m:
    case None{}:
      None{}
    case Some{a}:
      Some{oitoHex(a)}

# As 64 letras hex do digest, ou `None` se o BLAKE3 recusar a entrada.
def digestHex(+bs: List<&2, U32>) -> Maybe<String>:
  +ps = empacota(bs)
  passoDigest(K.blake3(paraArray(ps, tamU(ps)), tamU(bs)))

def passoEnd(m: Maybe<String>) -> String:
  match m:
    case None{}:
      ""
    case Some{h}:
      "blake3:" ++ h

def passoHV(m: Maybe<String>) -> Maybe<String>:
  match m:
    case None{}:
      None{}
    case Some{h}:
      Some{"blake3:" ++ h}

def enderecoDeBytes(+bs: List<&2, U32>) -> String:
  passoEnd(digestHex(bs))

def enderecoHV(+bs: List<&2, U32>) -> Maybe<String>:
  passoHV(digestHex(bs))

def enderecoDe(s: String) -> String:
  enderecoDeBytes(bytesDe(s))
