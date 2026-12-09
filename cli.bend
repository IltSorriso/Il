import Base
import nucleo/arquivo.bend as Arquivo
import nucleo/blake3.bend as B
import nucleo/deposito.bend as D
import nucleo/juiz.bend as J
import nucleo/texto.bend as T

# ===========================================================================
# cli.bend — a porta de entrada do Il.
#
#   bend cli.bend <arquivo>...
#
# Para cada arquivo:
#   - o NOME é o endereço dos seus bytes?   (invariante do acervo)
#   - se for bolha, o juiz aprova? com que motivo?
#
# O depósito é montado com TODOS os arquivos dados, então objetos que se citam
# (mídia, seções, licenças) resolvem. É assim que um acervo se verifica.
# ===========================================================================

# --- nomes de motivo -------------------------------------------------------

def nomeMotivo(m: J.Motivo) -> String:
  match m:
    case J.Forma{}:
      "forma"
    case J.EspecieDesconhecida{}:
      "especie-desconhecida"
    case J.ConteudoAusente{}:
      "conteudo-ausente"
    case J.ConteudoForjado{}:
      "conteudo-forjado"
    case J.TamanhoDivergente{}:
      "tamanho-divergente"
    case J.ReuniaoQuebrada{}:
      "reuniao-quebrada"
    case J.PrazoInvalido{}:
      "prazo-invalido"
    case J.LicencaAusente{}:
      "licenca-ausente"
    case J.LicencaNaoResolve{}:
      "licenca-nao-resolve"
    case J.LicencaNaoECatalogo{}:
      "licenca-nao-e-catalogo"
    case J.EmpacotadoInvalido{}:
      "empacotado-invalido"
    case J.PacoteNaoResolve{}:
      "pacote-nao-resolve"

def mostraV(v: J.Veredito) -> String:
  match v:
    case J.Ok{}:
      "Ok"
    case J.Erro{m}:
      "Erro: " ++ nomeMotivo(m)

def marca(b: Bool) -> String:
  match b:
    case True{}:
      "ok"
    case False{}:
      "DIVERGE"

# --- os primeiros bytes (o `tipo` está na primeira linha) ------------------

# Converter 64 KiB para String estoura a pilha (`String.from_list` é recursivo),
# então só os primeiros bytes viram texto.
def primeiros(n: Nat, bs: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n:
      Nil{}
    case 1n+p:
      match bs:
        case Nil{}:
          Nil{}
        case Con{h, t}:
          h <> primeiros(p, t)

def ehBolha(bs: List<&2, U32>) -> Bool:
  String.starts_with(D.textoDe(primeiros(64n, bs)), "tipo: ")

def ouTexto(m: Maybe<List<&2, Char>>) -> String:
  match m:
    case None{}:
      "texto"
    case Some{+cs}:
      String.from_list(cs)

def casoTipo(b: Bool, +t: String) -> String:
  match b:
    case True{}:
      ouTexto(T.campo("tipo", T.linhas(t)))
    case False{}:
      "texto"

def decideTipo(+t: String) -> String:
  casoTipo(String.starts_with(t, "tipo: "), t)

def tipoDe(bs: List<&2, U32>) -> String:
  decideTipo(D.textoDe(primeiros(64n, bs)))

# --- último segmento de um caminho -----------------------------------------

def casoBarra(b: Bool, h: Char, +atual: List<&2, Char>) -> List<&2, Char>:
  match b:
    case True{}:
      Nil{}
    case False{}:
      h <> atual

def ultimo(cs: List<&2, Char>, +atual: List<&2, Char>) -> String:
  match cs:
    case Nil{}:
      String.from_list(T.rev(atual))
    case Con{+h, t}:
      ultimo(t, casoBarra(Char.is_eq(h, '/'), h, atual))

# "a/b/c" -> "c"
def basename(+s: String) -> String:
  ultimo(String.to_list(s), Nil{})

# --- relatório -------------------------------------------------------------

def casoVeredito(b: Bool, +corpo: List<&2, U32>, itens: List<&2, D.Item>) -> IO(Unit):
  match b:
    case True{}:
      IO.print("  veredito  (não é bolha — só o endereço)")
    case False{}:
      IO.print("  veredito  " ++ mostraV(J.conferir(D.textoDe(corpo), itens)))

def vereditoDe(+tipo: String, +corpo: List<&2, U32>, itens: List<&2, D.Item>) -> IO(Unit):
  casoVeredito(String.eq(tipo, "texto"), corpo, itens)

def mostraItem(it: D.Item, +itens: List<&2, D.Item>) -> IO(Unit):
  match it:
    case D.I{+endereco, +tipo, +corpo}:
      do IO<Unit>:
        +calc : String = B.enderecoDeBytes(corpo)
        IO.print("  arquivo   " ++ endereco ++ "  (" ++ Nat.show(B.tamU(corpo)) ++ " bytes)")
        IO.print("  endereço  " ++ calc)
        IO.print("  nome      " ++ marca(String.eq(calc, endereco)))
        vereditoDe(tipo, corpo, itens)

def julgaItens(xs: List<&2, D.Item>, +itens: List<&2, D.Item>) -> IO(Unit):
  match xs:
    case Nil{}:
      IO.pure(Unit, Unit{})
    case Con{h, t}:
      do IO<Unit>:
        mostraItem(h, itens)
        IO.print("")
        julgaItens(t, itens)

# --- carregar o depósito ---------------------------------------------------

def carrega(paths: List<String>, acc: List<&2, D.Item>) -> IO(List<&2, D.Item>):
  match paths:
    case Nil{}:
      IO.pure(List<&2, D.Item>, acc)
    case Con{+p, t}:
      do IO<List<&2, D.Item>>:
        +bs : List<&2, U32> <- IO.try(List<&2, U32>, Arquivo.ler(p))
        carrega(t, D.I{basename(p), tipoDe(bs), bs} <> acc)

# --- entrada ---------------------------------------------------------------

def vazio(xs: List<String>) -> Bool:
  match xs:
    case Nil{}:
      True{}
    case Con{h, t}:
      False{}

def verifica(paths: List<String>) -> IO(Unit):
  do IO<Unit>:
    IO.print("Il — verificação de acervo")
    IO.print("")
    +itens : List<&2, D.Item> <- carrega(paths, Nil{})
    julgaItens(itens, itens)

def casoResto(xs: List<String>) -> IO(Unit):
  match xs:
    case Nil{}:
      IO.print("uso: bend cli.bend <arquivo>...")
    case Con{h, t}:
      verifica(h <> t)

# `IO.args()` inclui o nome do programa na frente: descarta o primeiro.
def despacha(paths: List<String>) -> IO(Unit):
  match paths:
    case Nil{}:
      IO.print("uso: bend cli.bend <arquivo>...")
    case Con{_prog, resto}:
      casoResto(resto)

def main() -> IO(Unit):
  do IO<Unit>:
    paths : List<String> <- IO.args()
    despacha(paths)
