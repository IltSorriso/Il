import Base

# ===========================================================================
# texto.bend — parser do texto canônico de uma bolha.
#
# Cinco regras de Bend moldam este arquivo, e cada uma custou para aparecer:
#
#  1. Recursão desce numa PARTE ESTRUTURAL — por isso tudo opera sobre
#     List<Char> (via String.to_list), nunca sobre String com drop.
#  2. `match` não inspeciona valor COMPUTADO — daí a MÁQUINA DE ESTADO: um
#     laço que casa no PARÂMETRO, e um `passo` puro que devolve o próximo.
#  3. Bend proíbe recursão MÚTUA; o passo não pode chamar o laço de volta.
#  4. Laço com estado reconstruído não termina para o checador. O idioma é
#     COMBUSTÍVEL: um Nat que decresce na PRIMEIRA posição.
#  5. `+x` exige `Data`. `List<Char>` na forma curta é afim (&1);
#     `List<&2, Char>` é Data.
# ===========================================================================

# --- listas de caracteres --------------------------------------------------

def revChars(cs: List<&2, Char>, acc: List<&2, Char>) -> List<&2, Char>:
  match cs:
    case Nil{}:
      acc
    case Con{h, t}:
      revChars(t, h <> acc)

def rev(cs: List<&2, Char>) -> List<&2, Char>:
  revChars(cs, Nil{})

def nLinhas(ls: List<&2, List<&2, Char>>) -> Nat:
  match ls:
    case Nil{}:
      0n
    case Con{h, t}:
      1n+nLinhas(t)

# --- linhas ----------------------------------------------------------------

type Linhas is Data:
  L{cs: List<&2, Char>, atual: List<&2, Char>, acc: List<&2, List<&2, Char>>}

def passoLinha(b: Bool, h: Char, t: List<&2, Char>, atual: List<&2, Char>,
               acc: List<&2, List<&2, Char>>) -> Linhas:
  match b:
    case True{}:
      L{t, Nil{}, atual <> acc}
    case False{}:
      L{t, h <> atual, acc}

# Inverte a lista de linhas E cada linha. A versão anterior invertia só cada
# linha — `linhas` devolvia as linhas ao contrário e ninguém notava, porque
# nada dependia da ordem delas.
def revLinhasGo(ls: List<&2, List<&2, Char>>,
                acc: List<&2, List<&2, Char>>) -> List<&2, List<&2, Char>>:
  match ls:
    case Nil{}:
      acc
    case Con{h, t}:
      revLinhasGo(t, rev(h) <> acc)

def revLinhas(ls: List<&2, List<&2, Char>>) -> List<&2, List<&2, Char>>:
  revLinhasGo(ls, Nil{})

# Fecha a varredura: o `\n` final não cria linha vazia.
def fecha(atual: List<&2, Char>, acc: List<&2, List<&2, Char>>) -> List<&2, List<&2, Char>>:
  match atual:
    case Nil{}:
      revLinhas(acc)
    case Con{h, t}:
      revLinhas((h <> t) <> acc)

# `n` é o combustível: decresce a cada passo, e é o que prova a terminação.
def lacoLinhas(n: Nat, x: Linhas) -> List<&2, List<&2, Char>>:
  match n:
    case 0n:
      Nil{}
    case 1n+p:
      match x:
        case L{cs, atual, acc}:
          match cs:
            case Nil{}:
              fecha(atual, acc)
            case Con{+h, t}:
              lacoLinhas(p, passoLinha(Char.is_eq(h, '\n'), h, t, atual, acc))

def linhas(+s: String) -> List<&2, List<&2, Char>>:
  lacoLinhas((String.length(s) + 1n : Nat), L{String.to_list(s), Nil{}, Nil{}})

# --- prefixo ---------------------------------------------------------------

type Pref is Data:
  P{p: List<&2, Char>, s: List<&2, Char>}
  Fim{valor: Bool}

def passoPref(b: Bool, tp: List<&2, Char>, ts: List<&2, Char>) -> Pref:
  match b:
    case True{}:
      P{tp, ts}
    case False{}:
      Fim{False{}}

def lacoPref(n: Nat, x: Pref) -> Bool:
  match n:
    case 0n:
      False{}
    case 1n+p:
      match x:
        case Fim{v}:
          v
        case P{q, s}:
          match q:
            case Nil{}:
              True{}
            case Con{hp, tp}:
              match s:
                case Nil{}:
                  False{}
                case Con{hs, ts}:
                  lacoPref(p, passoPref(Char.is_eq(hp, hs), tp, ts))

def tamChars(cs: List<&2, Char>) -> Nat:
  match cs:
    case Nil{}:
      0n
    case Con{h, t}:
      1n+tamChars(t)

def temPrefixo(+p: List<&2, Char>, s: List<&2, Char>) -> Bool:
  lacoPref((tamChars(p) + 1n : Nat), P{p, s})

# --- drop -----------------------------------------------------------------

def dropN(s: List<&2, Char>, n: Nat) -> List<&2, Char>:
  match s:
    case Nil{}:
      Nil{}
    case Con{h, t}:
      match n:
        case 0n:
          h <> t
        case 1n+p:
          dropN(t, p)

# --- valor de um campo -----------------------------------------------------

def passoValor(b: Bool, chave: String, +linha: List<&2, Char>) -> Maybe<List<&2, Char>>:
  match b:
    case True{}:
      Some{dropN(linha, (String.length(chave) + 2n : Nat))}
    case False{}:
      None{}

def valorDe(+chave: String, +linha: List<&2, Char>) -> Maybe<List<&2, Char>>:
  passoValor(temPrefixo(String.to_list(chave ++ ": "), linha), chave, linha)

# --- busca do campo --------------------------------------------------------

type Busca is Data:
  B{chave: String, ls: List<&2, List<&2, Char>>}
  Achou{v: List<&2, Char>}

def passoBusca(m: Maybe<List<&2, Char>>, chave: String,
               resto: List<&2, List<&2, Char>>) -> Busca:
  match m:
    case Some{v}:
      Achou{v}
    case None{}:
      B{chave, resto}

def lacoBusca(n: Nat, x: Busca) -> Maybe<List<&2, Char>>:
  match n:
    case 0n:
      None{}
    case 1n+p:
      match x:
        case Achou{v}:
          Some{v}
        case B{+chave, ls}:
          match ls:
            case Nil{}:
              None{}
            case Con{h, t}:
              lacoBusca(p, passoBusca(valorDe(chave, h), chave, t))

def campo(chave: String, +ls: List<&2, List<&2, Char>>) -> Maybe<List<&2, Char>>:
  lacoBusca((nLinhas(ls) + 1n : Nat), B{chave, ls})

# --- exibição --------------------------------------------------------------

def mostra(v: Maybe<List<&2, Char>>) -> String:
  match v:
    case None{}:
      "(ausente)"
    case Some{cs}:
      String.from_list(cs)

# --- smoke test ------------------------------------------------------------

def TEXTO() -> String:
  "tipo: anotacao\nconteudo: blake3:abc\nlicenca: reservado\n"

def valor(chave: String) -> Maybe<List<&2, Char>>:
  campo(chave, linhas(TEXTO()))

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print("linhas   = " ++ Nat.show(nLinhas(linhas(TEXTO()))))
    IO.print("tipo     = " ++ mostra(valor("tipo")))
    IO.print("conteudo = " ++ mostra(valor("conteudo")))
    IO.print("licenca  = " ++ mostra(valor("licenca")))
    IO.print("ausente  = " ++ mostra(valor("nao-existe")))

# --- separar por vírgula ---------------------------------------------------
#
# Mesma máquina de estado de `linhas`, mas o separador é ','. Serve às listas
# de endereços (`partes`, `campos`, `especies`).

type Sep is Data:
  S{cs: List<&2, Char>, atual: List<&2, Char>, acc: List<&2, List<&2, Char>>}

def passoSep(b: Bool, h: Char, t: List<&2, Char>, atual: List<&2, Char>,
             acc: List<&2, List<&2, Char>>) -> Sep:
  match b:
    case True{}:
      S{t, Nil{}, atual <> acc}
    case False{}:
      S{t, h <> atual, acc}

def fechaSep(atual: List<&2, Char>, acc: List<&2, List<&2, Char>>) -> List<&2, List<&2, Char>>:
  match atual:
    case Nil{}:
      revLinhas(acc)
    case Con{h, t}:
      revLinhas((h <> t) <> acc)

def lacoSep(n: Nat, x: Sep) -> List<&2, List<&2, Char>>:
  match n:
    case 0n:
      Nil{}
    case 1n+p:
      match x:
        case S{cs, atual, acc}:
          match cs:
            case Nil{}:
              fechaSep(atual, acc)
            case Con{+h, t}:
              lacoSep(p, passoSep(Char.is_eq(h, ','), h, t, atual, acc))

def separa(+s: String) -> List<&2, List<&2, Char>>:
  lacoSep((String.length(s) + 1n : Nat), S{String.to_list(s), Nil{}, Nil{}})

# Para o teste: as partes entre colchetes, sem separador no fim.
def mostra2(cs: List<&2, List<&2, Char>>) -> String:
  match cs:
    case Nil{}:
      ""
    case Con{h, t}:
      "[" ++ String.from_list(h) ++ "]" ++ mostra2(t)
