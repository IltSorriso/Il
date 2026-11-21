import Base

# ===========================================================================
# blake3.bend — BLAKE3 em Bend puro, sem foreign.
#
# Escopo desta etapa: mensagem de UM bloco (até 64 bytes). É o suficiente para
# validar o coração — G, as 7 rodadas, a permutação, as flags e a saída XOR —
# contra vetores conhecidos. Chunk (até 1024 B) e árvore vêm depois.
#
# REPRESENTAÇÃO. O estado é `List<&2, U32>` de 16 palavras, com `nthK`/`setNth`
# em vez de array mutável: Bend não tem estado local mutável nem proíbe
# reescrever lista, e 16 elementos custam pouco. Quando a correção estiver
# provada por vetores, isto vira `Array<U32>` por desempenho — não antes.
# ===========================================================================

# --- bits ------------------------------------------------------------------

# Rotação à direita. `n` nunca é 0 aqui (16, 12, 8, 7).
def rotr(+x: U32, +n: Nat) -> U32:
  U32.or(U32.shrn(x, n), U32.shln(x, (Nat.sub(32n, n) : Nat)))

# --- lista indexada --------------------------------------------------------

def nthK(i: Nat, xs: List<&2, U32>) -> U32:
  match i:
    case 0n:
      match xs:
        case Nil{}:
          0
        case Con{h, t}:
          h
    case 1n+p:
      match xs:
        case Nil{}:
          0
        case Con{h, t}:
          nthK(p, t)

# `i` é o primeiro parâmetro, então encolhe primeiro: termina.
def setNth(v: U32, i: Nat, xs: List<&2, U32>) -> List<&2, U32>:
  match i:
    case 0n:
      match xs:
        case Nil{}:
          Nil{}
        case Con{h, t}:
          v <> t
    case 1n+p:
      match xs:
        case Nil{}:
          Nil{}
        case Con{h, t}:
          h <> setNth(v, p, t)

# --- a função G ------------------------------------------------------------
#
#   a = a + b + mx
#   d = rotr(d ^ a, 16)
#   c = c + d
#   b = rotr(b ^ c, 12)
#   a = a + b + my
#   d = rotr(d ^ a, 8)
#   c = c + d
#   b = rotr(b ^ c, 7)

def g(+s: List<&2, U32>, +a: Nat, +b: Nat, +c: Nat, +d: Nat, mx: U32, my: U32) -> List<&2, U32>:
  +va = U32.add(U32.add(nthK(a, s), nthK(b, s)), mx)
  +s1 = setNth(va, a, s)
  +vd = rotr(U32.xor(nthK(d, s1), va), 16n)
  +s2 = setNth(vd, d, s1)
  +vc = U32.add(nthK(c, s2), vd)
  +s3 = setNth(vc, c, s2)
  +vb = rotr(U32.xor(nthK(b, s3), vc), 12n)
  +s4 = setNth(vb, b, s3)
  +va2 = U32.add(U32.add(va, vb), my)
  +s5 = setNth(va2, a, s4)
  +vd2 = rotr(U32.xor(vd, va2), 8n)
  +s6 = setNth(vd2, d, s5)
  +vc2 = U32.add(vc, vd2)
  s7 = setNth(vc2, c, s6)
  +vb2 = rotr(U32.xor(vb, vc2), 7n)
  setNth(vb2, b, s7)

# --- uma rodada: 4 colunas + 4 diagonais -----------------------------------

def rodada(+s: List<&2, U32>, +m: List<&2, U32>) -> List<&2, U32>:
  t1 = g(s, 0n, 4n, 8n, 12n, nthK(0n, m), nthK(1n, m))
  t2 = g(t1, 1n, 5n, 9n, 13n, nthK(2n, m), nthK(3n, m))
  t3 = g(t2, 2n, 6n, 10n, 14n, nthK(4n, m), nthK(5n, m))
  t4 = g(t3, 3n, 7n, 11n, 15n, nthK(6n, m), nthK(7n, m))
  t5 = g(t4, 0n, 5n, 10n, 15n, nthK(8n, m), nthK(9n, m))
  t6 = g(t5, 1n, 6n, 11n, 12n, nthK(10n, m), nthK(11n, m))
  t7 = g(t6, 2n, 7n, 8n, 13n, nthK(12n, m), nthK(13n, m))
  g(t7, 3n, 4n, 9n, 14n, nthK(14n, m), nthK(15n, m))

# --- permutação da mensagem ------------------------------------------------

def permuta(+m: List<&2, U32>) -> List<&2, U32>:
  [ nthK(2n, m),  nthK(6n, m),  nthK(3n, m),  nthK(10n, m),
    nthK(7n, m),  nthK(0n, m),  nthK(4n, m),  nthK(13n, m),
    nthK(1n, m),  nthK(11n, m), nthK(12n, m), nthK(5n, m),
    nthK(9n, m),  nthK(14n, m), nthK(15n, m), nthK(8n, m) ]

# Aplica `j` permutações à mensagem (j < 7).
def permutaN(j: Nat, m: List<&2, U32>) -> List<&2, U32>:
  match j:
    case 0n:
      m
    case 1n+p:
      permutaN(p, permuta(m))

# --- as 7 rodadas ----------------------------------------------------------
#
# `n` encolhe (termina); `j` conta as permutações já aplicadas e é passado
# adiante — argumentos depois do que encolhe são livres.

def rondas(n: Nat, +j: Nat, +s: List<&2, U32>, +m: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n:
      s
    case 1n+p:
      rondas(p, (1n+j : Nat), rodada(s, permutaN(j, m)), m)

# --- estado inicial e saída ------------------------------------------------

def iv() -> List<&2, U32>:
  [ 1779033703, 3144134277, 1013904242, 2773480762,
    1359893119, 2600822924, 528734635,  1541459225 ]

def estado(+cv: List<&2, U32>, +m: List<&2, U32>, tam: U32, flags: U32) -> List<&2, U32>:
  [ nthK(0n, cv), nthK(1n, cv), nthK(2n, cv), nthK(3n, cv),
    nthK(4n, cv), nthK(5n, cv), nthK(6n, cv), nthK(7n, cv),
    nthK(0n, iv()), nthK(1n, iv()), nthK(2n, iv()), nthK(3n, iv()),
    0, 0, tam, flags ]

def saida(+s: List<&2, U32>) -> List<&2, U32>:
  [ U32.xor(nthK(0n, s), nthK(8n, s)),
    U32.xor(nthK(1n, s), nthK(9n, s)),
    U32.xor(nthK(2n, s), nthK(10n, s)),
    U32.xor(nthK(3n, s), nthK(11n, s)),
    U32.xor(nthK(4n, s), nthK(12n, s)),
    U32.xor(nthK(5n, s), nthK(13n, s)),
    U32.xor(nthK(6n, s), nthK(14n, s)),
    U32.xor(nthK(7n, s), nthK(15n, s)) ]

# --- mensagem -> 16 palavras (little-endian, com zeros) --------------------

def palavra(+i: Nat, +bs: List<&2, U32>) -> U32:
  +b0 = nthK((Nat.mul(i, 4n) : Nat), bs)
  +b1 = nthK((Nat.add(Nat.mul(i, 4n), 1n) : Nat), bs)
  +b2 = nthK((Nat.add(Nat.mul(i, 4n), 2n) : Nat), bs)
  +b3 = nthK((Nat.add(Nat.mul(i, 4n), 3n) : Nat), bs)
  U32.add(
    U32.add(b0, U32.shln(b1, 8n)),
    U32.add(U32.shln(b2, 16n), U32.shln(b3, 24n)))

# São exatamente 16 palavras: literal, sem recursão. A recursão exigiria usar
# o índice duas vezes (na chamada e no argumento), o que a afinidade recusa.
def palavras16(+bs: List<&2, U32>) -> List<&2, U32>:
  [ palavra(0n, bs),  palavra(1n, bs),  palavra(2n, bs),  palavra(3n, bs),
    palavra(4n, bs),  palavra(5n, bs),  palavra(6n, bs),  palavra(7n, bs),
    palavra(8n, bs),  palavra(9n, bs),  palavra(10n, bs), palavra(11n, bs),
    palavra(12n, bs), palavra(13n, bs), palavra(14n, bs), palavra(15n, bs) ]

# --- hash de um bloco (até 64 bytes) ---------------------------------------

# flags: CHUNK_START=1, CHUNK_END=2, ROOT=8  ->  11
def hash1(+bs: List<&2, U32>) -> List<&2, U32>:
  +m = palavras16(bs)
  saida(rondas(7n, 0n, estado(iv(), m, U32.from_nat(List.length(&2, U32, bs)), 11), m))

# --- exibição e teste ------------------------------------------------------

def mostra(ws: List<&2, U32>) -> String:
  match ws:
    case Nil{}:
      ""
    case Con{h, t}:
      U32.show(h) ++ " " ++ mostra(t)

# "abc" em bytes = [97, 98, 99]
# Esperado (palavras little-endian): 2897426276 860964408 1966847743 3045931559
#                                    1180222792 64715101 1822176765 2241707477
def main() -> IO(Unit):
  do IO<Unit>:
    IO.print("abc  = " ++ mostra(hash1([97, 98, 99])))
    IO.print("abcd = " ++ mostra(hash1([97, 98, 99, 100])))
