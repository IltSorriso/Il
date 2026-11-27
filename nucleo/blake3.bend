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

# `cont` é o contador do chunk (índice). Acima de 2^32 ele precisaria do
# segundo word; como o acervo nunca chega lá, o alto fica 0 e a limitação é dita.
def estado(+cv: List<&2, U32>, +m: List<&2, U32>, tam: U32, flags: U32,
           cont: Nat) -> List<&2, U32>:
  [ nthK(0n, cv), nthK(1n, cv), nthK(2n, cv), nthK(3n, cv),
    nthK(4n, cv), nthK(5n, cv), nthK(6n, cv), nthK(7n, cv),
    nthK(0n, iv()), nthK(1n, iv()), nthK(2n, iv()), nthK(3n, iv()),
    U32.from_nat(cont), 0, tam, flags ]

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

# --- camada de CHUNK (até 1024 bytes = 16 blocos) -------------------------
#
# Um chunk encadeia blocos de 64 bytes. O primeiro leva CHUNK_START (1); o
# último leva CHUNK_END (2). Quando o chunk é a raiz (mensagem inteira), o
# último bloco leva também ROOT (8) e a saída é a forma XOR; senão a saída é o
# valor de encadeamento (as 8 primeiras palavras do estado).

# As 16 palavras do bloco `j` (64 bytes a partir de 64*j).
def bloco(+j: Nat, +bs: List<&2, U32>) -> List<&2, U32>:
  +base = Nat.mul(j, 16n)
  [ palavra(Nat.add(base, 0n), bs),  palavra(Nat.add(base, 1n), bs),
    palavra(Nat.add(base, 2n), bs),  palavra(Nat.add(base, 3n), bs),
    palavra(Nat.add(base, 4n), bs),  palavra(Nat.add(base, 5n), bs),
    palavra(Nat.add(base, 6n), bs),  palavra(Nat.add(base, 7n), bs),
    palavra(Nat.add(base, 8n), bs),  palavra(Nat.add(base, 9n), bs),
    palavra(Nat.add(base, 10n), bs), palavra(Nat.add(base, 11n), bs),
    palavra(Nat.add(base, 12n), bs), palavra(Nat.add(base, 13n), bs),
    palavra(Nat.add(base, 14n), bs), palavra(Nat.add(base, 15n), bs) ]

# Comprime um bloco e devolve as 16 palavras do estado.
def comprime(+cv: List<&2, U32>, +j: Nat, +bs: List<&2, U32>,
             tam: U32, flags: U32, cont: Nat) -> List<&2, U32>:
  +m = bloco(j, bs)
  rondas(7n, 0n, estado(cv, m, tam, flags, cont), m)

def nBlocos(tam: Nat) -> Nat:
  Nat.max(1n, Nat.div(Nat.add(tam, 63n), 64n))

# `n` = blocos restantes (encolhe: termina); `ini` = 1 no primeiro bloco.
# `restante` = bytes ainda não consumidos; o último bloco usa esse tamanho.
# `raiz` = 8 quando este chunk é a raiz (leva ROOT), 0 quando é folha da árvore.
# `cont` = contador do chunk (o índice dele na mensagem).
def chunkGo(n: Nat, +j: Nat, ini: Nat, +cv: List<&2, U32>, +bs: List<&2, U32>,
            restante: Nat, raiz: Nat, +cont: Nat) -> List<&2, U32>:
  match n:
    case 0n:
      cv
    case 1n+p:
      match p:
        case 0n:
          # Último bloco: CHUNK_END e, se este chunk é a raiz, também ROOT.
          saida(comprime(cv, j, bs, U32.from_nat(restante),
                         U32.from_nat(Nat.add(ini, Nat.add(2n, raiz))), cont))
        case 1n+q:
          # O valor de encadeamento é a SAÍDA XOR do bloco (v[i]^v[i+8]).
          chunkGo(p, Nat.add(j, 1n), 0n,
                  saida(comprime(cv, j, bs, 64, U32.from_nat(ini), cont)),
                  bs, Nat.sub(restante, 64n), raiz, cont)

# BLAKE3 de mensagem de até 1024 bytes (um chunk, que é a raiz).
def hashChunk(+bs: List<&2, U32>) -> List<&2, U32>:
  +tam = List.length(&2, U32, bs)
  chunkGo(nBlocos(tam), 0n, 1n, iv(), bs, tam, 8n, 0n)

# O valor de encadeamento de um chunk (sem ROOT), para a árvore.
def chunkCV(+i: Nat, +bs: List<&2, U32>) -> List<&2, U32>:
  +tam = List.length(&2, U32, bs)
  chunkGo(nBlocos(tam), 0n, 1n, iv(), bs, tam, 0n, i)

# --- exibição e teste ------------------------------------------------------

def mostra(ws: List<&2, U32>) -> String:
  match ws:
    case Nil{}:
      ""
    case Con{h, t}:
      U32.show(h) ++ " " ++ mostra(t)

def as(n: Nat) -> List<&2, U32>:
  match n:
    case 0n:
      Nil{}
    case 1n+p:
      97 <> as(p)

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print("1     = " ++ mostra(hashChunk(as(1n))))
    IO.print("64    = " ++ mostra(hashChunk(as(64n))))
    IO.print("100   = " ++ mostra(hashChunk(as(100n))))
    IO.print("1023  = " ++ mostra(hashChunk(as(1023n))))
    IO.print("1024  = " ++ mostra(hashChunk(as(1024n))))

# --- ÁRVORE (mensagem > 1024 bytes) ---------------------------------------
#
# A árvore do BLAKE3 combina CVs de chunk aos pares. A redução por RODADAS
# (par, par, par…; o ímpar sobe sozinho) produz a mesma forma que o "maior
# potência de dois à esquerda": conferi em n = 5, 6 e 7.

# De cauda: `1n+tamU(t)` empilhava um quadro por byte e estourava a pilha em
# 64 KiB. Era o último `def` fundo do caminho do hash.
def tamUGo(xs: List<&2, U32>, acc: Nat) -> Nat:
  match xs:
    case Nil{}:
      acc
    case Con{h, t}:
      tamUGo(t, (Nat.add(acc, 1n) : Nat))

def tamU(xs: List<&2, U32>) -> Nat:
  tamUGo(xs, 0n)

def dropU(s: List<&2, U32>, n: Nat) -> List<&2, U32>:
  match s:
    case Nil{}:
      Nil{}
    case Con{h, t}:
      match n:
        case 0n:
          h <> t
        case 1n+p:
          dropU(t, p)

def takeU(s: List<&2, U32>, n: Nat) -> List<&2, U32>:
  match s:
    case Nil{}:
      Nil{}
    case Con{h, t}:
      match n:
        case 0n:
          Nil{}
        case 1n+p:
          h <> takeU(t, p)

def appendU(xs: List<&2, U32>, ys: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}:
      ys
    case Con{h, t}:
      h <> appendU(t, ys)

# Fatia a mensagem em chunks de 1024 bytes (o último pode ser menor).
# Máquina de estado: o `passo` decide, o laço recursa — nunca um chama o outro
# de volta (Bend proíbe recursão mútua).
type Ped is Data:
  Ultimo{um: List<&2, U32>}
  Mais{este: List<&2, U32>, resto: List<&2, U32>}

def passoPed(b: Bool, +bs: List<&2, U32>) -> Ped:
  match b:
    case True{}:
      Ultimo{bs}
    case False{}:
      Mais{takeU(bs, 1024n), dropU(bs, 1024n)}

def pedacos(n: Nat, x: Ped) -> List<&2, List<&2, U32>>:
  match n:
    case 0n:
      Nil{}
    case 1n+p:
      match x:
        case Ultimo{um}:
          um <> Nil{}
        case Mais{este, +resto}:
          este <> pedacos(p, passoPed(Nat.is_le(tamU(resto), 1024n), resto))

# Um nó-pai: compress(IV, esq||dir, 64, PARENT[|ROOT]).
def pai(a: List<&2, U32>, b: List<&2, U32>, flags: U32) -> List<&2, U32>:
  +m = appendU(a, b)
  saida(rondas(7n, 0n, estado(iv(), m, 64, flags, 0n), m))

# Uma rodada: combina aos pares; o ímpar do fim sobe sozinho.
def pares(cvs: List<&2, List<&2, U32>>) -> List<&2, List<&2, U32>>:
  match cvs:
    case Nil{}:
      Nil{}
    case Con{a, Nil{}}:
      a <> Nil{}
    case Con{a, Con{b, resto}}:
      pai(a, b, 4) <> pares(resto)

# Reduz até sobrarem dois CVs (a raiz é o par final). `n` é combustível.
def reduz(n: Nat, cvs: List<&2, List<&2, U32>>) -> List<&2, List<&2, U32>>:
  match n:
    case 0n:
      cvs
    case 1n+p:
      match cvs:
        case Nil{}:
          Nil{}
        case Con{a, Nil{}}:
          a <> Nil{}
        case Con{a, Con{b, Nil{}}}:
          a <> (b <> Nil{})
        case Con{a, Con{b, resto}}:
          reduz(p, pares(a <> (b <> resto)))

# Os CVs dos chunks, com o contador de cada um.
def cvsDe(cs: List<&2, List<&2, U32>>, +i: Nat) -> List<&2, List<&2, U32>>:
  match cs:
    case Nil{}:
      Nil{}
    case Con{h, t}:
      chunkCV(i, h) <> cvsDe(t, Nat.add(i, 1n))

def raiz(cvs: List<&2, List<&2, U32>>) -> Maybe<List<&2, U32>>:
  match cvs:
    case Con{a, Con{b, Nil{}}}:
      Some{pai(a, b, 12)}
    case _:
      None{}

def arvore(+bs: List<&2, U32>) -> Maybe<List<&2, U32>>:
  +ps = pedacos((Nat.add(tamU(bs), 1n) : Nat), passoPed(Nat.is_le(tamU(bs), 1024n), bs))
  raiz(reduz(64n, cvsDe(ps, 0n)))

# --- hash completo ---------------------------------------------------------

def casoHash(b: Bool, +bs: List<&2, U32>) -> Maybe<List<&2, U32>>:
  match b:
    case True{}:
      Some{hashChunk(bs)}
    case False{}:
      arvore(bs)

def hash(+bs: List<&2, U32>) -> Maybe<List<&2, U32>>:
  casoHash(Nat.is_le(tamU(bs), 1024n), bs)

# --- HEXADECIMAL -----------------------------------------------------------
#
# As 8 palavras do digest viram 64 caracteres. Cada palavra é serializada em
# LITTLE-ENDIAN (o byte menos significativo primeiro) — é o que faz o digest de
# "abc" começar em "6437b3ac", e não em "acb33764".

def casoNivel(b: Bool, n: Nat) -> Char:
  match b:
    case True{}:
      Char.from_u32(U32.from_nat(Nat.add(48n, n)))
    case False{}:
      Char.from_u32(U32.from_nat(Nat.add(87n, n)))

def nivel(+n: Nat) -> Char:
  casoNivel(Nat.is_lt(n, 10n), n)

def byteHex(+b: Nat) -> String:
  String.from_list([nivel(Nat.div(b, 16n)), nivel(Nat.mod(b, 16n))])

def palavraHex(w: U32) -> String:
  +n = U32.to_nat(w)
  String.append(
    String.append(
      byteHex(Nat.mod(n, 256n)),
      byteHex(Nat.mod(Nat.div(n, 256n), 256n))),
    String.append(
      byteHex(Nat.mod(Nat.div(n, 65536n), 256n)),
      byteHex(Nat.mod(Nat.div(n, 16777216n), 256n))))

def hex(ws: List<&2, U32>) -> String:
  match ws:
    case Nil{}:
      ""
    case Con{h, t}:
      palavraHex(h) ++ hex(t)

def passoHex(m: Maybe<List<&2, U32>>) -> Maybe<String>:
  match m:
    case None{}:
      None{}
    case Some{ws}:
      Some{"blake3:" ++ hex(ws)}

def enderecoHV(+bs: List<&2, U32>) -> Maybe<String>:
  passoHex(hash(bs))


# --- BYTES -> LISTA DE U32 -------------------------------------------------

# Recursão DE CAUDA: consome a lista e acumula ao contrário, revertendo no fim.
# A versão anterior (`h <> bytesGo(t)`) empilhava um quadro por caractere e
# estourava a pilha com dezenas de milhares de bytes.
def reverseU(xs: List<&2, U32>, acc: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}:
      acc
    case Con{h, t}:
      reverseU(t, h <> acc)

def bytesGo(cs: List<&2, Char>, acc: List<&2, U32>) -> List<&2, U32>:
  match cs:
    case Nil{}:
      reverseU(acc, Nil{})
    case Con{h, t}:
      bytesGo(t, Char.to_u32(h) <> acc)

def bytesDe(s: String) -> List<&2, U32>:
  bytesGo(String.to_list(s), Nil{})

# --- O ENDEREÇO ------------------------------------------------------------

# Endereço de qualquer tamanho: chunk até 1024 bytes, árvore acima.
# Antes usava só `hashChunk`, o que daria endereço ERRADO acima de 1024 — e o
# portão de conteúdo acusaria em falso.
def passoEnd(m: Maybe<String>) -> String:
  match m:
    case None{}: ""
    case Some{a}: a

def enderecoDe(s: String) -> String:
  passoEnd(enderecoHV(bytesDe(s)))

# Endereço direto dos BYTES, sem passar por String. É o caminho para mídia:
# `String.to_list` (da Base) é recursivo e fundo, e não serve para 64 KiB.
def enderecoDeBytes(+bs: List<&2, U32>) -> String:
  passoEnd(enderecoHV(bs))
