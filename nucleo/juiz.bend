import Base
import ./texto.bend as T
import ./deposito.bend as D
import ./blake3.bend as B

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
  ConteudoForjado{}
  TamanhoDivergente{}
  ReuniaoQuebrada{}
  PrazoInvalido{}
  LicencaAusente{}
  LicencaNaoResolve{}
  LicencaNaoECatalogo{}
  EmpacotadoInvalido{}
  PacoteNaoResolve{}

type Veredito is Data:
  Ok{}
  Erro{motivo: Motivo}

# --- a tabela FECHADA de espécies (R7) -------------------------------------

type Especie is Data:
  E{nome: String, campos: List<&2, String>, conteudo: String}

def tabela() -> List<&2, Especie>:
  [ E{"licenca",    ["tipo", "catalogo", "nome", "sigilo"], ""},
    E{"anotacao",   ["tipo", "conteudo", "licenca"], "conteudo"},
    E{"midia",      ["tipo", "conteudo", "mime", "tamanho", "licenca"], "conteudo"},
    E{"texto",      ["tipo", "conteudo", "licenca"], "conteudo"},
    E{"secao",      ["tipo", "numero", "papel", "texto", "licenca"], "texto"},
    E{"obra",       ["tipo", "titulo", "autor", "letra", "partes", "licenca"], "letra"},
    E{"pacote",     ["tipo", "nome", "partes", "empacotado", "licenca"], ""},
    E{"declaracao", ["tipo", "ramo", "prazo", "texto", "licenca"], "texto"},
    E{"agente",     ["tipo", "nome", "papel", "contexto", "licenca"], "contexto"} ]

# --- busca na tabela (máquina de estado + combustível) ---------------------

type Busca is Data:
  B{tipo: String, tab: List<&2, Especie>}
  Achou{e: Especie}

def passoBusca(b: Bool, e: Especie, tipo: String,
               resto: List<&2, Especie>) -> Busca:
  match b:
    case True{}:
      Achou{e}
    case False{}:
      B{tipo, resto}

def lacoBusca(n: Nat, x: Busca) -> Maybe<Especie>:
  match n:
    case 0n:
      None{}
    case 1n+p:
      match x:
        case Achou{e}:
          Some{e}
        case B{+tipo, tab}:
          match tab:
            case Nil{}:
              None{}
            case Con{e, t}:
              match e:
                case E{+nome, campos, conteudo}:
                  lacoBusca(p, passoBusca(String.eq(tipo, nome),
                                          E{nome, campos, conteudo}, tipo, t))

def tamTab(tab: List<&2, Especie>) -> Nat:
  match tab:
    case Nil{}:
      0n
    case Con{h, t}:
      1n+tamTab(t)

def camposDeE(it: Especie) -> Maybe<List<&2, String>>:
  match it:
    case E{nome, campos, conteudo}:
      Some{campos}

def conteudoDeE(it: Especie) -> Maybe<String>:
  match it:
    case E{nome, campos, conteudo}:
      Some{conteudo}

def passoCampos(m: Maybe<Especie>) -> Maybe<List<&2, String>>:
  match m:
    case None{}:
      None{}
    case Some{it}:
      camposDeE(it)

def passoConteudo(m: Maybe<Especie>) -> Maybe<String>:
  match m:
    case None{}:
      None{}
    case Some{it}:
      conteudoDeE(it)

def esperados(tipo: String) -> Maybe<List<&2, String>>:
  passoCampos(lacoBusca((tamTab(tabela()) + 1n : Nat), B{tipo, tabela()}))

# Qual campo carrega o conteúdo desta espécie ("" = nenhum).
def campoDeConteudo(tipo: String) -> Maybe<String>:
  passoConteudo(lacoBusca((tamTab(tabela()) + 1n : Nat), B{tipo, tabela()}))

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
# Cada portão é `Passou`, `Falhou{motivo}` ou `NaoAvaliado`. O juiz para no
# primeiro que falha; os seguintes ficam `NaoAvaliado`. O resultado CARREGA o
# que foi avaliado — é o que torna a lei `ok ⇒ canônico` enunciável.
#
# `Falhou` carrega o motivo: com curto-circuito só um falha, mas guardar o
# motivo no registro evita reconstruí-lo e mantém os três motivos de licença
# distintos (ausente / não resolve / não é catálogo).

type Portao is Data:
  Passou{}
  Falhou{motivo: Motivo}
  NaoAvaliado{}

type Portoes is Data:
  P{especie: Portao, forma: Portao, conteudo: Portao,
    reuniao: Portao, pacote: Portao, prazo: Portao, licenca: Portao}

def ehFalhou(p: Portao) -> Bool:
  match p:
    case Falhou{m}:
      True{}
    case _:
      False{}

def semItens() -> List<&2, D.Item>:
  Nil{}

# --- saídas da cadeia ------------------------------------------------------

def soSemTipo() -> Portoes:
  P{NaoAvaliado{}, Falhou{Forma{}}, NaoAvaliado{}, NaoAvaliado{}, NaoAvaliado{}, NaoAvaliado{}, NaoAvaliado{}}

def soEspecie() -> Portoes:
  P{Falhou{EspecieDesconhecida{}}, NaoAvaliado{}, NaoAvaliado{}, NaoAvaliado{}, NaoAvaliado{}, NaoAvaliado{}, NaoAvaliado{}}

def soForma() -> Portoes:
  P{Passou{}, Falhou{Forma{}}, NaoAvaliado{}, NaoAvaliado{}, NaoAvaliado{}, NaoAvaliado{}, NaoAvaliado{}}

def soPrazo(cp: Portao, rp: Portao, pp: Portao, pr: Portao) -> Portoes:
  P{Passou{}, Passou{}, cp, rp, pp, pr, NaoAvaliado{}}

def soLicenca(cp: Portao, rp: Portao, pp: Portao, pr: Portao, l: Portao) -> Portoes:
  P{Passou{}, Passou{}, cp, rp, pp, pr, l}

# --- o portão da LICENÇA (R10, R11) ----------------------------------------

def ehPassou(p: Portao) -> Bool:
  match p:
    case Passou{}:
      True{}
    case _:
      False{}

def ehReservado(+v: String) -> Bool:
  String.eq(v, "reservado")

def ehEndereco(+v: String) -> Bool:
  Bool.and(String.starts_with(v, "blake3:"), Nat.is_eq(String.length(v), 71n))

def passoLic4(b: Bool) -> Portao:
  match b:
    case True{}:
      Passou{}
    case False{}:
      Falhou{LicencaNaoECatalogo{}}

def passoLic3(m: Maybe<String>) -> Portao:
  match m:
    case None{}:
      Falhou{LicencaNaoResolve{}}
    case Some{t}:
      passoLic4(String.eq(t, "licenca"))

def passoLic2(b: Bool, +v: String, +itens: List<&2, D.Item>) -> Portao:
  match b:
    case True{}:
      passoLic3(D.tipoDe(v, itens))
    case False{}:
      Falhou{LicencaAusente{}}

def passoLic1(b: Bool, +v: String, +itens: List<&2, D.Item>) -> Portao:
  match b:
    case True{}:
      Passou{}
    case False{}:
      passoLic2(ehEndereco(v), v, itens)

def passoLic0(v: Maybe<List<&2, Char>>, +itens: List<&2, D.Item>) -> Portao:
  match v:
    case None{}:
      Falhou{LicencaAusente{}}
    case Some{+cs}:
      passoLic1(ehReservado(String.from_list(cs)), String.from_list(cs), itens)

def avaliaLicencaTexto(+v: String, +itens: List<&2, D.Item>) -> Portao:
  passoLic1(ehReservado(v), v, itens)

def avaliaLicenca(v: Maybe<List<&2, Char>>, +itens: List<&2, D.Item>) -> Portao:
  passoLic0(v, itens)

# --- o portão do CONTEÚDO (R2, R15) ----------------------------------------

def limiteDaArvore() -> Nat:
  1024n

def comparaEndereco(b: Bool) -> Portao:
  match b:
    case True{}:
      Passou{}
    case False{}:
      Falhou{ConteudoForjado{}}

def confereCorpo(+v: String, corpo: List<&2, U32>) -> Portao:
  comparaEndereco(String.eq(B.enderecoDeBytes(corpo), v))

def passoCorpoM(m: Maybe<List<&2, U32>>, +v: String) -> Portao:
  match m:
    case None{}:
      Falhou{ConteudoAusente{}}
    case Some{corpo}:
      confereCorpo(v, corpo)

def passoCorpo(b: Bool, +v: String, +itens: List<&2, D.Item>) -> Portao:
  match b:
    case True{}:
      passoCorpoM(D.corpoDe(v, itens), v)
    case False{}:
      Falhou{ConteudoAusente{}}

def passoValorM(m: Maybe<List<&2, Char>>, +itens: List<&2, D.Item>) -> Portao:
  match m:
    case None{}:
      Falhou{ConteudoAusente{}}
    case Some{+cs}:
      passoCorpo(ehEndereco(String.from_list(cs)), String.from_list(cs), itens)

def avaliaConteudoCampo(campo: String, +ls: List<&2, List<&2, Char>>,
                        +itens: List<&2, D.Item>) -> Portao:
  passoValorM(T.campo(campo, ls), itens)

def casoVazio(b: Bool, campo: String, +ls: List<&2, List<&2, Char>>,
              +itens: List<&2, D.Item>) -> Portao:
  match b:
    case True{}:
      NaoAvaliado{}
    case False{}:
      avaliaConteudoCampo(campo, ls, itens)

def passoConteudo0(m: Maybe<String>, +ls: List<&2, List<&2, Char>>,
                   +itens: List<&2, D.Item>) -> Portao:
  match m:
    case None{}:
      NaoAvaliado{}
    case Some{+campo}:
      casoVazio(String.eq(campo, ""), campo, ls, itens)

def avaliaConteudo(tipo: String, +ls: List<&2, List<&2, Char>>,
                   +itens: List<&2, D.Item>) -> Portao:
  passoConteudo0(campoDeConteudo(tipo), ls, itens)

# --- o portão da REUNIÃO (R12–R14) -----------------------------------------
#
# A coisa inteira é a concatenação, NA ORDEM, das contribuições das partes.
# Contribuição de uma parte = o conteúdo apontado pelo campo de conteúdo da
# bolha que aquele endereço nomeia. Parte faltando: a reunião FALHA.

def passoContribCorpo(m: Maybe<List<&2, U32>>) -> Maybe<List<&2, U32>>:
  match m:
    case None{}:
      None{}
    case Some{corpo}:
      Some{corpo}

def passoContribAddr(a: Maybe<List<&2, Char>>, +itens: List<&2, D.Item>) -> Maybe<List<&2, U32>>:
  match a:
    case None{}:
      None{}
    case Some{+cs}:
      passoContribCorpo(D.corpoDe(String.from_list(cs), itens))

def passoContribCampo(c: Maybe<String>, +corpo: String,
                      +itens: List<&2, D.Item>) -> Maybe<List<&2, U32>>:
  match c:
    case None{}:
      None{}
    case Some{campo}:
      passoContribAddr(T.campo(campo, T.linhas(corpo)), itens)

def passoContribTipo(t: Maybe<List<&2, Char>>, +corpo: String,
                     +itens: List<&2, D.Item>) -> Maybe<List<&2, U32>>:
  match t:
    case None{}:
      None{}
    case Some{+cs}:
      passoContribCampo(campoDeConteudo(String.from_list(cs)), corpo, itens)

def analisaParte(+corpo: String, +itens: List<&2, D.Item>) -> Maybe<List<&2, U32>>:
  passoContribTipo(T.campo("tipo", T.linhas(corpo)), corpo, itens)

def passoContribM(m: Maybe<List<&2, U32>>, +itens: List<&2, D.Item>) -> Maybe<List<&2, U32>>:
  match m:
    case None{}:
      None{}
    case Some{corpo}:
      analisaParte(D.textoDe(corpo), itens)

def contribuicao(p: String, +itens: List<&2, D.Item>) -> Maybe<List<&2, U32>>:
  passoContribM(D.corpoDe(p, itens), itens)

type Junta is Data:
  J{bs: List<&2, U32>, ps: List<&2, String>}
  Fim{ok: Bool, bs: List<&2, U32>}

# O acumulador é SOMADO, não substituído: a versão anterior fazia J{bs, resto}
# e a reunião ficava só com a contribuição da ÚLTIMA parte — 11 bytes em vez de
# 20 no caso de duas seções. Era o bug que reprovava obra válida.
def passoJunta(+bs: List<&2, U32>, m: Maybe<List<&2, U32>>,
               resto: List<&2, String>) -> Junta:
  match m:
    case None{}:
      Fim{False{}, Nil{}}
    case Some{bs2}:
      J{B.appendU(bs, bs2), resto}

def lacoJunta(n: Nat, x: Junta, +itens: List<&2, D.Item>) -> Junta:
  match n:
    case 0n:
      Fim{False{}, Nil{}}
    case 1n+p:
      match x:
        case Fim{ok, bs}:
          Fim{ok, bs}
        case J{bs, ps}:
          match ps:
            case Nil{}:
              Fim{True{}, bs}
            case Con{h, t}:
              lacoJunta(p, passoJunta(bs, contribuicao(h, itens), t), itens)

def juntaTodas(+ps: List<&2, String>, +itens: List<&2, D.Item>) -> Junta:
  lacoJunta((tamStrs(ps) + 1n : Nat), J{Nil{}, ps}, itens)

def paraStrings(cs: List<&2, List<&2, Char>>) -> List<&2, String>:
  match cs:
    case Nil{}:
      Nil{}
    case Con{h, t}:
      String.from_list(h) <> paraStrings(t)

# NÃO reusar `comparaEndereco` aqui: ele devolve `ConteudoForjado`, que é o
# motivo do portão de CONTEÚDO. Reusá-lo fazia a reunião quebrada ser reportada
# como conteúdo forjado — o motivo vazava de um portão para outro.
def decideIgual(b: Bool) -> Portao:
  match b:
    case True{}:
      Passou{}
    case False{}:
      Falhou{ReuniaoQuebrada{}}

def comparaReuniao2(a: Maybe<String>, +letra: String) -> Portao:
  match a:
    case None{}:
      Falhou{ReuniaoQuebrada{}}
    case Some{addr}:
      decideIgual(String.eq(addr, letra))

def decideJunta(b: Bool, bs: List<&2, U32>, letra: String) -> Portao:
  match b:
    case False{}:
      Falhou{ReuniaoQuebrada{}}
    case True{}:
      comparaReuniao2(B.enderecoHV(bs), letra)

def passoReuniao3(m: Junta, +letra: String) -> Portao:
  match m:
    case Fim{ok, bs}:
      decideJunta(ok, bs, letra)
    case J{bs, ps}:
      Falhou{ReuniaoQuebrada{}}

def comparaReuniao(l: Maybe<List<&2, Char>>, partes: List<&2, List<&2, Char>>,
                   +itens: List<&2, D.Item>) -> Portao:
  match l:
    case None{}:
      Falhou{ReuniaoQuebrada{}}
    case Some{+ls2}:
      passoReuniao3(juntaTodas(paraStrings(partes), itens), String.from_list(ls2))

def passoReuniao(p: Maybe<List<&2, Char>>, l: Maybe<List<&2, Char>>,
                 +itens: List<&2, D.Item>) -> Portao:
  match p:
    case None{}:
      Falhou{ReuniaoQuebrada{}}
    case Some{+ps}:
      comparaReuniao(l, T.separa(String.from_list(ps)), itens)

def ehObra(b: Bool, +ls: List<&2, List<&2, Char>>,
           +itens: List<&2, D.Item>) -> Portao:
  match b:
    case False{}:
      NaoAvaliado{}
    case True{}:
      passoReuniao(T.campo("partes", ls), T.campo("letra", ls), itens)

def avaliaReuniao(tipo: String, +ls: List<&2, List<&2, Char>>,
                  +itens: List<&2, D.Item>) -> Portao:
  ehObra(String.eq(tipo, "obra"), ls, itens)

# --- o portão do TAMANHO da mídia (R15) ------------------------------------

def comparaTam(b: Bool) -> Portao:
  match b:
    case True{}:
      Passou{}
    case False{}:
      Falhou{TamanhoDivergente{}}

def passaCorpo(m: Maybe<List<&2, U32>>, +ts: String) -> Portao:
  match m:
    case None{}:
      NaoAvaliado{}
    case Some{corpo}:
      comparaTam(String.eq(Nat.show(B.tamU(corpo)), ts))

def comparaTamanho(addr: String, +ts: String, +itens: List<&2, D.Item>) -> Portao:
  passaCorpo(D.corpoDe(addr, itens), ts)

def passoCont(cont: Maybe<List<&2, Char>>, +ts: String,
              +itens: List<&2, D.Item>) -> Portao:
  match cont:
    case None{}:
      NaoAvaliado{}
    case Some{+cs}:
      comparaTamanho(String.from_list(cs), ts, itens)

def confereTamanho(tam: Maybe<List<&2, Char>>,
                   cont: Maybe<List<&2, Char>>,
                   +itens: List<&2, D.Item>) -> Portao:
  match tam:
    case None{}:
      Falhou{TamanhoDivergente{}}
    case Some{+ts}:
      passoCont(cont, String.from_list(ts), itens)

def tamanhoOk(cp: Portao, +ls: List<&2, List<&2, Char>>,
              +itens: List<&2, D.Item>) -> Portao:
  confereTamanho(T.campo("tamanho", ls), T.campo("conteudo", ls), itens)

def passoMidia(b: Bool, +cp: Portao, +ls: List<&2, List<&2, Char>>,
               +itens: List<&2, D.Item>) -> Portao:
  match b:
    case False{}:
      cp
    case True{}:
      tamanhoOk(cp, ls, itens)

def ehMidia(b: Bool, +cp: Portao, +ls: List<&2, List<&2, Char>>,
            +itens: List<&2, D.Item>) -> Portao:
  match b:
    case False{}:
      cp
    case True{}:
      passoMidia(ehPassou(cp), cp, ls, itens)

def avaliaMidia(tipo: String, cp: Portao, +ls: List<&2, List<&2, Char>>,
                +itens: List<&2, D.Item>) -> Portao:
  ehMidia(String.eq(tipo, "midia"), cp, ls, itens)

# --- o portão dos PACOTES (R19, R20) ---------------------------------------
#
# R19: projeto não empacotado lista as partes, e cada uma tem de RESOLVER no
# depósito (é o que a dedup entre versões exige).
# R20: empacotado é permitido, mas `empacotado: sim` é obrigatório — e um
# objeto empacotado é UM objeto, então ele não lista partes.

def ehResolve(m: Maybe<String>) -> Bool:
  match m:
    case None{}:
      False{}
    case Some{_t}:
      True{}

def casoUm(b: Bool, +v: String, +itens: List<&2, D.Item>) -> Bool:
  match b:
    case False{}:
      False{}
    case True{}:
      ehResolve(D.tipoDe(v, itens))

def eE(b: Bool, +v: String, +itens: List<&2, D.Item>) -> Bool:
  match b:
    case False{}:
      False{}
    case True{}:
      casoUm(ehEndereco(v), v, itens)

# Todas as partes resolvem? Percorre a lista com um acumulador booleano — sem
# laço de estado, para a ordem de `def` não virar recursão mútua.
def todas(ps: List<&2, List<&2, Char>>, +itens: List<&2, D.Item>) -> Bool:
  match ps:
    case Nil{}:
      True{}
    case Con{h, t}:
      eE(todas(t, itens), String.from_list(h), itens)

def decidePartes(b: Bool) -> Portao:
  match b:
    case True{}:
      Passou{}
    case False{}:
      Falhou{PacoteNaoResolve{}}

def pacoteAberto(p: Maybe<List<&2, Char>>, +itens: List<&2, D.Item>) -> Portao:
  match p:
    case None{}:
      Falhou{PacoteNaoResolve{}}
    case Some{+ps}:
      decidePartes(todas(T.separa(String.from_list(ps)), itens))

def decideVazio(ps: List<&2, List<&2, Char>>) -> Portao:
  match ps:
    case Nil{}:
      Passou{}
    case Con{h, t}:
      Falhou{EmpacotadoInvalido{}}

def pacoteFechado(p: Maybe<List<&2, Char>>) -> Portao:
  match p:
    case None{}:
      Passou{}
    case Some{+ps}:
      decideVazio(T.separa(String.from_list(ps)))

def casoSim(sim: Bool, p: Maybe<List<&2, Char>>,
            +itens: List<&2, D.Item>) -> Portao:
  match sim:
    case False{}:
      Falhou{EmpacotadoInvalido{}}
    case True{}:
      pacoteFechado(p)

def casoBool(nao: Bool, +v: String, p: Maybe<List<&2, Char>>,
             +itens: List<&2, D.Item>) -> Portao:
  match nao:
    case True{}:
      pacoteAberto(p, itens)
    case False{}:
      casoSim(String.eq(v, "sim"), p, itens)

def decideEmp(+v: String, p: Maybe<List<&2, Char>>,
              +itens: List<&2, D.Item>) -> Portao:
  casoBool(String.eq(v, "nao"), v, p, itens)

def passoPacote(e: Maybe<List<&2, Char>>, p: Maybe<List<&2, Char>>,
                +itens: List<&2, D.Item>) -> Portao:
  match e:
    case None{}:
      Falhou{EmpacotadoInvalido{}}
    case Some{+es}:
      decideEmp(String.from_list(es), p, itens)

def ehPacote(b: Bool, +ls: List<&2, List<&2, Char>>,
             +itens: List<&2, D.Item>) -> Portao:
  match b:
    case False{}:
      NaoAvaliado{}
    case True{}:
      passoPacote(T.campo("empacotado", ls), T.campo("partes", ls), itens)

def avaliaPacote(tipo: String, +ls: List<&2, List<&2, Char>>,
                 +itens: List<&2, D.Item>) -> Portao:
  ehPacote(String.eq(tipo, "pacote"), ls, itens)

# --- a cadeia (de baixo para cima) -----------------------------------------

def isentaLicenca(b: Bool, cp: Portao, rp: Portao, pp: Portao, pr: Portao,
                  +ls: List<&2, List<&2, Char>>,
                  +itens: List<&2, D.Item>) -> Portoes:
  match b:
    case True{}:
      soLicenca(cp, rp, pp, pr, Passou{})
    case False{}:
      soLicenca(cp, rp, pp, pr, avaliaLicenca(T.campo("licenca", ls), itens))

def aposPrazo(cp: Portao, rp: Portao, pp: Portao, pr: Portao, tipo: String,
              +ls: List<&2, List<&2, Char>>,
              +itens: List<&2, D.Item>) -> Portoes:
  match pr:
    case Falhou{m}:
      soPrazo(cp, rp, pp, pr)
    case _:
      isentaLicenca(String.eq(tipo, "licenca"), cp, rp, pp, pr, ls, itens)

def portaoDe(b: Bool) -> Portao:
  match b:
    case True{}:
      Passou{}
    case False{}:
      Falhou{PrazoInvalido{}}

def fimPrazo(cp: Portao, rp: Portao, pp: Portao, b: Bool, tipo: String,
             +ls: List<&2, List<&2, Char>>,
             +itens: List<&2, D.Item>) -> Portoes:
  aposPrazo(cp, rp, pp, portaoDe(b), tipo, ls, itens)

def campoPrazo(cp: Portao, rp: Portao, pp: Portao, v: Maybe<List<&2, Char>>, tipo: String,
               +ls: List<&2, List<&2, Char>>,
               +itens: List<&2, D.Item>) -> Portoes:
  match v:
    case None{}:
      aposPrazo(cp, rp, pp, Falhou{PrazoInvalido{}}, tipo, ls, itens)
    case Some{+cs}:
      fimPrazo(cp, rp, pp, Bool.and(prazoOk(String.from_list(cs)), faixaOk(String.from_list(cs))), tipo, ls, itens)

def passoPrazo(cp: Portao, rp: Portao, pp: Portao, decl: Bool, tipo: String,
               +ls: List<&2, List<&2, Char>>,
               +itens: List<&2, D.Item>) -> Portoes:
  match decl:
    case True{}:
      campoPrazo(cp, rp, pp, T.campo("prazo", ls), tipo, ls, itens)
    case False{}:
      aposPrazo(cp, rp, pp, Passou{}, tipo, ls, itens)

def depoisOrdem(b: Bool, +tipo: String, +ls: List<&2, List<&2, Char>>,
                +itens: List<&2, D.Item>) -> Portoes:
  match b:
    case True{}:
      passoPrazo(avaliaMidia(tipo, avaliaConteudo(tipo, ls, itens), ls, itens),
                 avaliaReuniao(tipo, ls, itens),
                 avaliaPacote(tipo, ls, itens),
                 String.eq(tipo, "declaracao"), tipo, ls, itens)
    case False{}:
      soForma()

def comEsperados(vs: Maybe<List<&2, String>>, +tipo: String,
                 +ls: List<&2, List<&2, Char>>, +texto: String,
                 +itens: List<&2, D.Item>) -> Portoes:
  match vs:
    case None{}:
      soEspecie()
    case Some{ks}:
      depoisOrdem(confereOrdem(ls, ks, texto), tipo, ls, itens)

def depoisTipo(v: Maybe<List<&2, Char>>, +ls: List<&2, List<&2, Char>>,
               +texto: String, +itens: List<&2, D.Item>) -> Portoes:
  match v:
    case None{}:
      soSemTipo()
    case Some{+cs}:
      comEsperados(esperados(String.from_list(cs)), String.from_list(cs), ls, texto, itens)

def passoFinal(b: Bool, +texto: String, +itens: List<&2, D.Item>) -> Portoes:
  match b:
    case True{}:
      depoisTipo(T.campo("tipo", T.linhas(texto)), T.linhas(texto), texto, itens)
    case False{}:
      soSemTipo()

def portoes(+texto: String, +itens: List<&2, D.Item>) -> Portoes:
  passoFinal(String.ends_with(texto, "\n"), texto, itens)

# --- leitura do registro ---------------------------------------------------

def passou(p: Portoes) -> Bool:
  match p:
    case P{especie, forma, conteudo, reuniao, pacote, prazo, licenca}:
      Bool.not(
        Bool.or(ehFalhou(especie),
          Bool.or(ehFalhou(forma),
            Bool.or(ehFalhou(conteudo),
              Bool.or(ehFalhou(reuniao),
                Bool.or(ehFalhou(pacote),
                  Bool.or(ehFalhou(prazo), ehFalhou(licenca))))))))

def mot6(l: Portao) -> Maybe<Motivo>:
  match l:
    case Falhou{m}:
      Some{m}
    case _:
      None{}

def mot5(pr: Portao, l: Portao) -> Maybe<Motivo>:
  match pr:
    case Falhou{m}:
      Some{m}
    case _:
      mot6(l)

def mot4(r: Portao, pr: Portao, l: Portao) -> Maybe<Motivo>:
  match r:
    case Falhou{m}:
      Some{m}
    case _:
      mot5(pr, l)

def mot3(c: Portao, r: Portao, pr: Portao, l: Portao) -> Maybe<Motivo>:
  match c:
    case Falhou{m}:
      Some{m}
    case _:
      mot4(r, pr, l)

def mot2(esp: Portao, c: Portao, r: Portao, pr: Portao, l: Portao) -> Maybe<Motivo>:
  match esp:
    case Falhou{m}:
      Some{m}
    case _:
      mot3(c, r, pr, l)

def mot1(f: Portao, esp: Portao, c: Portao, r: Portao, pr: Portao,
         l: Portao) -> Maybe<Motivo>:
  match f:
    case Falhou{m}:
      Some{m}
    case _:
      mot2(esp, c, r, pr, l)

def motivo(p: Portoes) -> Maybe<Motivo>:
  match p:
    case P{especie, forma, conteudo, reuniao, pacote, prazo, licenca}:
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

# --- juiz SÓ DE FORMA ------------------------------------------------------
#
# `conferirForma` responde só "é uma bolha canônica de espécie conhecida?".
# Os portões que dependem do depósito ficam `NaoAvaliado` — e por isso não
# contam como falha. Sem isso, toda bolha com conteúdo reprovaria num juiz sem
# depósito, o que seria confundir "não sei" com "está errado".

def fimPrazoSoForma(b: Bool) -> Portoes:
  match b:
    case True{}:
      P{Passou{}, Passou{}, NaoAvaliado{}, NaoAvaliado{}, NaoAvaliado{}, Passou{}, NaoAvaliado{}}
    case False{}:
      P{Passou{}, Passou{}, NaoAvaliado{}, NaoAvaliado{}, NaoAvaliado{}, Falhou{PrazoInvalido{}}, NaoAvaliado{}}

def campoPrazoSoForma(v: Maybe<List<&2, Char>>) -> Portoes:
  match v:
    case None{}:
      P{Passou{}, Passou{}, NaoAvaliado{}, NaoAvaliado{}, NaoAvaliado{}, Falhou{PrazoInvalido{}}, NaoAvaliado{}}
    case Some{+cs}:
      fimPrazoSoForma(Bool.and(prazoOk(String.from_list(cs)), faixaOk(String.from_list(cs))))

def passoPrazoSoForma(decl: Bool, +ls: List<&2, List<&2, Char>>) -> Portoes:
  match decl:
    case True{}:
      campoPrazoSoForma(T.campo("prazo", ls))
    case False{}:
      P{Passou{}, Passou{}, NaoAvaliado{}, NaoAvaliado{}, NaoAvaliado{}, Passou{}, NaoAvaliado{}}

def depoisOrdemSoForma(b: Bool, tipo: String,
                       +ls: List<&2, List<&2, Char>>) -> Portoes:
  match b:
    case True{}:
      passoPrazoSoForma(String.eq(tipo, "declaracao"), ls)
    case False{}:
      soForma()

def comEsperadosSoForma(vs: Maybe<List<&2, String>>, tipo: String,
                        +texto: String,
                        +ls: List<&2, List<&2, Char>>) -> Portoes:
  match vs:
    case None{}:
      soEspecie()
    case Some{ks}:
      depoisOrdemSoForma(confereOrdem(ls, ks, texto), tipo, ls)

def depoisTipoSoForma(v: Maybe<List<&2, Char>>, +ls: List<&2, List<&2, Char>>,
                      +texto: String) -> Portoes:
  match v:
    case None{}:
      soSemTipo()
    case Some{+cs}:
      comEsperadosSoForma(esperados(String.from_list(cs)), String.from_list(cs), texto, ls)

def passoFinalSoForma(b: Bool, +texto: String) -> Portoes:
  match b:
    case True{}:
      depoisTipoSoForma(T.campo("tipo", T.linhas(texto)), T.linhas(texto), texto)
    case False{}:
      soSemTipo()

def portoesForma(+texto: String) -> Portoes:
  passoFinalSoForma(String.ends_with(texto, "\n"), texto)

# API pública sem depósito: só forma.
def conferirForma(+texto: String) -> Veredito:
  vereditoDe(portoesForma(texto))

# API com depósito: o juiz inteiro.
def conferir(+texto: String, +itens: List<&2, D.Item>) -> Veredito:
  vereditoDe(portoes(texto, itens))
