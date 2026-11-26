import Base
import ./texto.bend as T

# ===========================================================================
# juiz.bend — o veredito do Il v3.
#
# CAMADAS, de propósito:
#
#   conferirForma   — o texto é uma bolha canônica de espécie conhecida, com o
#                     prazo bem formado. NÃO olha o depósito, NÃO calcula hash.
#   conferirDepois  — (próxima camada) presença e endereço, que exigem BLAKE3.
#
# Separar assim não é meia-medida: é o que permite testar hoje, em Bend, tudo o
# que não depende do hash — e deixar o portão que falta NOMEADO, não escondido.
#
# O veredito é total (R21): sempre `Ok` ou `Erro{Motivo}`, com `Motivo` fechado.
# ===========================================================================

type Motivo is Data:
  Forma{}
  EspecieDesconhecida{}
  ConteudoAusente{}
  ReuniaoQuebrada{}
  PrazoInvalido{}
  LicencaAusente{}
  LicencaNaoResolve{}
  LicencaNaoECatalogo{}

type Veredito is Data:
  Ok{}
  Erro{motivo: Motivo}

# --- a tabela FECHADA de espécies (R7) -------------------------------------

type Especie is Data:
  E{nome: String, campos: List<&2, String>}

def tabela() -> List<&2, Especie>:
  [ E{"licenca",    ["tipo", "catalogo", "nome", "sigilo"]},
    E{"anotacao",   ["tipo", "conteudo", "licenca"]},
    E{"midia",      ["tipo", "conteudo", "mime", "tamanho", "licenca"]},
    E{"texto",      ["tipo", "conteudo", "licenca"]},
    E{"secao",      ["tipo", "numero", "papel", "texto", "licenca"]},
    E{"obra",       ["tipo", "titulo", "autor", "letra", "partes", "licenca"]},
    E{"pacote",     ["tipo", "nome", "partes", "empacotado", "licenca"]},
    E{"declaracao", ["tipo", "ramo", "prazo", "texto", "licenca"]},
    E{"agente",     ["tipo", "nome", "papel", "contexto", "licenca"]} ]

# --- busca na tabela (máquina de estado + combustível) ---------------------

type Busca is Data:
  B{tipo: String, tab: List<&2, Especie>}
  Achou{vs: List<&2, String>}

def passoBusca(b: Bool, vs: List<&2, String>, tipo: String,
               resto: List<&2, Especie>) -> Busca:
  match b:
    case True{}:
      Achou{vs}
    case False{}:
      B{tipo, resto}

def lacoBusca(n: Nat, x: Busca) -> Maybe<List<&2, String>>:
  match n:
    case 0n:
      None{}
    case 1n+p:
      match x:
        case Achou{vs}:
          Some{vs}
        case B{+tipo, tab}:
          match tab:
            case Nil{}:
              None{}
            case Con{e, t}:
              match e:
                case E{nome, campos}:
                  lacoBusca(p, passoBusca(String.eq(tipo, nome), campos, tipo, t))

def tamTab(tab: List<&2, Especie>) -> Nat:
  match tab:
    case Nil{}:
      0n
    case Con{h, t}:
      1n+tamTab(t)

def esperados(tipo: String) -> Maybe<List<&2, String>>:
  lacoBusca((tamTab(tabela()) + 1n : Nat), B{tipo, tabela()})

# --- forma canônica por RECONSTRUÇÃO ---------------------------------------
#
# Em vez de percorrer linhas e chaves em paralelo (frágil em Bend), reconstruímos
# o texto canônico a partir dos campos na ordem da espécie e comparamos com o
# original. Se faltar campo, o valor vira um marcador que nunca casa — e a
# comparação reprova por forma, como deve.

def passoValorTexto(v: Maybe<List<&2, Char>>) -> String:
  match v:
    case None{}:
      "<<campo-ausente>>"
    case Some{cs}:
      String.from_list(cs)

def valorTexto(chave: String, ls: List<&2, List<&2, Char>>) -> String:
  passoValorTexto(T.campo(chave, ls))

def serial(ks: List<&2, String>, +ls: List<&2, List<&2, Char>>) -> String:
  match ks:
    case Nil{}:
      ""
    case Con{+k, tk}:
      String.append(
        String.append(
          String.append(
            String.append(k, ": "),
            valorTexto(k, ls)),
          "\n"),
        serial(tk, ls))

def tamStrs(ks: List<&2, String>) -> Nat:
  match ks:
    case Nil{}:
      0n
    case Con{h, t}:
      1n+tamStrs(t)

# O texto é canônico para esta espécie? (R4)
def confereOrdem(ls: List<&2, List<&2, Char>>, +ks: List<&2, String>,
                 texto: String) -> Bool:
  String.eq(serial(ks, ls), texto)

# --- prazo AAAA-MM-DD ------------------------------------------------------
#
# Validação por posição com String.get, e não por padrão de 10 níveis: o parser
# de patterns do Bend não gosta de aninhamento profundo, e a posição é mais
# legível de qualquer jeito.

def passoChar(v: Maybe<&2, Char>, alvo: Char) -> Bool:
  match v:
    case None{}:
      False{}
    case Some{c}:
      Char.is_eq(c, alvo)

def ehHifen(+s: String, i: Nat) -> Bool:
  passoChar(String.get(s, i), '-')

def passoDigito(v: Maybe<&2, Char>) -> Bool:
  match v:
    case None{}:
      False{}
    case Some{c}:
      Char.is_digit(c)

def ehDigito(+s: String, i: Nat) -> Bool:
  passoDigito(String.get(s, i))

# Forma: AAAA-MM-DD, com hífens nas posições 4 e 7.
def prazoOk(+s: String) -> Bool:
  Bool.and(
    Bool.and(Nat.is_eq(String.length(s), 10n), ehHifen(s, 4n)),
    Bool.and(
      ehHifen(s, 7n),
      Bool.and(
        Bool.and(ehDigito(s, 0n), ehDigito(s, 1n)),
        Bool.and(
          Bool.and(ehDigito(s, 2n), ehDigito(s, 3n)),
          Bool.and(
            Bool.and(ehDigito(s, 5n), ehDigito(s, 6n)),
            Bool.and(ehDigito(s, 8n), ehDigito(s, 9n)))))))

def passoDigEm(v: Maybe<&2, Char>) -> Nat:
  match v:
    case None{}:
      0n
    case Some{c}:
      Nat.sub(U32.to_nat(Char.to_u32(c)), 48n)

def digEm(+s: String, i: Nat) -> Nat:
  passoDigEm(String.get(s, i))

# Faixa: mês 1..12, dia 1..31 (a spec não exige calendário completo — R4.1).
def faixaOk(+s: String) -> Bool:
  +mes = (Nat.add(Nat.mul(digEm(s, 5n), 10n), digEm(s, 6n)) : Nat)
  +dia = (Nat.add(Nat.mul(digEm(s, 8n), 10n), digEm(s, 9n)) : Nat)
  Bool.and(
    Bool.and(Nat.is_le(1n, mes), Nat.is_le(mes, 12n)),
    Bool.and(Nat.is_le(1n, dia), Nat.is_le(dia, 31n)))

# --- PORTÕES: tri-estado com curto-circuito (decisão D) --------------------
#
# Cada portão é `Passou`, `Falhou` ou `NaoAvaliado`. O juiz para no primeiro que
# falha, e os seguintes ficam `NaoAvaliado` — é o curto-circuito de sempre, mas
# agora o resultado CARREGA o que foi avaliado. É isso que torna a lei
# `ok ⇒ canônico` enunciável: `p.forma` está no valor, não escondido na cadeia.
#
# `passou` significa "nada falhou no que foi avaliado" — não "tudo foi
# verificado". A diferença é honesta e está no tipo.

type Portao is Data:
  Passou{}
  Falhou{}
  NaoAvaliado{}

type Portoes is Data:
  P{especie: Portao, forma: Portao, conteudo: Portao,
    reuniao: Portao, prazo: Portao, licenca: Portao}

def ehFalhou(p: Portao) -> Bool:
  match p:
    case Falhou{}:
      True{}
    case _:
      False{}

# --- saídas da cadeia ------------------------------------------------------

def semTipo() -> Portoes:
  P{NaoAvaliado{}, Falhou{}, NaoAvaliado{}, NaoAvaliado{}, NaoAvaliado{}, NaoAvaliado{}}

def falhouForma(esp: Portao) -> Portoes:
  P{esp, Falhou{}, NaoAvaliado{}, NaoAvaliado{}, NaoAvaliado{}, NaoAvaliado{}}

def falhouEspecie() -> Portoes:
  P{Falhou{}, NaoAvaliado{}, NaoAvaliado{}, NaoAvaliado{}, NaoAvaliado{}, NaoAvaliado{}}

def comPrazo(esp: Portao, pr: Portao) -> Portoes:
  P{esp, Passou{}, NaoAvaliado{}, NaoAvaliado{}, pr, NaoAvaliado{}}

# --- a cadeia (de baixo para cima: def só chama o que está acima) ----------

def fimPrazo(b: Bool, esp: Portao) -> Portoes:
  match b:
    case True{}:
      comPrazo(esp, Passou{})
    case False{}:
      comPrazo(esp, Falhou{})

def campoPrazo(v: Maybe<List<&2, Char>>, esp: Portao) -> Portoes:
  match v:
    case None{}:
      comPrazo(esp, Falhou{})
    case Some{+cs}:
      fimPrazo(Bool.and(prazoOk(String.from_list(cs)), faixaOk(String.from_list(cs))), esp)

def passoPrazo(decl: Bool, +ls: List<&2, List<&2, Char>>, esp: Portao) -> Portoes:
  match decl:
    case True{}:
      campoPrazo(T.campo("prazo", ls), esp)
    case False{}:
      comPrazo(esp, Passou{})

def depoisOrdem(b: Bool, tipo: String, +ls: List<&2, List<&2, Char>>, esp: Portao) -> Portoes:
  match b:
    case True{}:
      passoPrazo(String.eq(tipo, "declaracao"), ls, esp)
    case False{}:
      falhouForma(esp)

def comEsperados(vs: Maybe<List<&2, String>>, tipo: String,
                 +ls: List<&2, List<&2, Char>>, +texto: String,
                 esp: Portao) -> Portoes:
  match vs:
    case None{}:
      falhouEspecie()
    case Some{ks}:
      depoisOrdem(confereOrdem(ls, ks, texto), tipo, ls, esp)

def depoisTipo(v: Maybe<List<&2, Char>>, +ls: List<&2, List<&2, Char>>,
               +texto: String) -> Portoes:
  match v:
    case None{}:
      semTipo()
    case Some{+cs}:
      comEsperados(esperados(String.from_list(cs)), String.from_list(cs), ls, texto, Passou{})

def passoFinal(b: Bool, +texto: String) -> Portoes:
  match b:
    case True{}:
      depoisTipo(T.campo("tipo", T.linhas(texto)), T.linhas(texto), texto)
    case False{}:
      semTipo()

# O juiz: texto -> registro de portões.
def portoes(+texto: String) -> Portoes:
  passoFinal(String.ends_with(texto, "\n"), texto)

# --- leitura do registro ---------------------------------------------------

def passou(p: Portoes) -> Bool:
  match p:
    case P{especie, forma, conteudo, reuniao, prazo, licenca}:
      Bool.not(
        Bool.or(ehFalhou(especie),
          Bool.or(ehFalhou(forma),
            Bool.or(ehFalhou(conteudo),
              Bool.or(ehFalhou(reuniao),
                Bool.or(ehFalhou(prazo), ehFalhou(licenca)))))))

# O motivo é o PRIMEIRO que falha, na ordem da R22: forma, espécie, conteúdo,
# reunião, prazo, licença. Com curto-circuito só um pode estar `Falhou`, mas a
# ordem fica explícita para quando o registro for preenchido inteiro.
def mot6(l: Portao) -> Maybe<Motivo>:
  match l:
    case Falhou{}:
      Some{LicencaAusente{}}
    case _:
      None{}

def mot5(pr: Portao, l: Portao) -> Maybe<Motivo>:
  match pr:
    case Falhou{}:
      Some{PrazoInvalido{}}
    case _:
      mot6(l)

def mot4(r: Portao, pr: Portao, l: Portao) -> Maybe<Motivo>:
  match r:
    case Falhou{}:
      Some{ReuniaoQuebrada{}}
    case _:
      mot5(pr, l)

def mot3(c: Portao, r: Portao, pr: Portao, l: Portao) -> Maybe<Motivo>:
  match c:
    case Falhou{}:
      Some{ConteudoAusente{}}
    case _:
      mot4(r, pr, l)

def mot2(esp: Portao, c: Portao, r: Portao, pr: Portao, l: Portao) -> Maybe<Motivo>:
  match esp:
    case Falhou{}:
      Some{EspecieDesconhecida{}}
    case _:
      mot3(c, r, pr, l)

def mot1(f: Portao, esp: Portao, c: Portao, r: Portao, pr: Portao,
         l: Portao) -> Maybe<Motivo>:
  match f:
    case Falhou{}:
      Some{Forma{}}
    case _:
      mot2(esp, c, r, pr, l)

def motivo(p: Portoes) -> Maybe<Motivo>:
  match p:
    case P{especie, forma, conteudo, reuniao, prazo, licenca}:
      mot1(forma, especie, conteudo, reuniao, prazo, licenca)

# --- veredito derivado -----------------------------------------------------

def comMotivo(m: Maybe<Motivo>) -> Veredito:
  match m:
    case Some{x}:
      Erro{x}
    case None{}:
      Erro{Forma{}}

def decidir(ok: Bool, m: Maybe<Motivo>) -> Veredito:
  match ok:
    case True{}:
      Ok{}
    case False{}:
      comMotivo(m)

def vereditoDe(+p: Portoes) -> Veredito:
  decidir(passou(p), motivo(p))

# API pública: mantém o nome e o comportamento anteriores.
def conferirForma(+texto: String) -> Veredito:
  vereditoDe(portoes(texto))
