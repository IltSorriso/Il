import Base
import ./LAWS.bend as Laws
import ./nucleo/reuniao.bend as R
import ./nucleo/deposito.bend as Dep
import ./nucleo/juiz.bend as J

# ===========================================================================
# PROOF.bend — as provas das leis de LAWS.bend.
#
# QUEM ESCREVE É A IA, junto com o código. `law foo` é provada por `def Laws.foo`.
#
# Bend não tem táticas: proposição é tipo, prova é `def`.
#   {==}    reflexividade (os dois lados computam ao mesmo termo)
#   %e : P  reescreve com e : {a == b : T}; `_` marca o lado substituído
#
# Duas formas que funcionaram aqui, e que valem registrar:
#   - caso base: `{==}`
#   - passo indutivo: a chamada recursiva É a hipótese de indução, e pode ser
#     devolvida como termo (`Laws.drop_tudo(t)`) quando a meta já é exatamente
#     a conclusão dela.
# ===========================================================================

# PROVA da LEI 1 — análise de casos sobre s.
#   Nil: dropN(Nil, 0n) = Nil.
#   Con: dropN(h<>t, 0n) = h<>t.
def Laws.drop_zero(s):
  match s:
    case Nil{}:
      {==}
    case Con{h, t}:
      {==}

# PROVA da LEI 2 — indução em s.
#   Nil: 0 caracteres; nada a tirar.
#   Con: tamChars(h<>t) = 1 + tamChars(t), então dropN devolve
#        dropN(t, tamChars(t)) — que é exatamente a hipótese de indução.
def Laws.drop_tudo(s):
  match s:
    case Nil{}:
      {==}
    case Con{h, t}:
      Laws.drop_tudo(t)

# PROVA da LEI 3 — o veredito computa.
def Laws.vetor_valida():
  {==}

# PROVA da LEI 4 — o veredito computa.
def Laws.vetor_sem_tipo():
  {==}

# PROVA da LEI 5 — indução em a.
#   Nil: tam(junta(Nil,b)) = tam(b) = 0 + tam(b).
#   Con: junta(h<>t, b) = h <> junta(t,b); tam dá 1 + tam(junta(t,b)), e a
#        hipótese de indução reescreve para 1 + tam(t) + tam(b).
def Laws.junta_conserva(a, b):
  match a:
    case Nil{}:
      {==}
    case Con{h, t}:
      %Laws.junta_conserva(t, b) : {1n+R.tam(R.junta(t, b)) == 1n+_ : Nat}
      {==}

# PROVA da LEI 6 — `passoLic1(True, …)` casa no primeiro ramo e devolve `Passou`;
# `ehPassou(Passou)` é `True` por definição. Fecha com `{==}`.
def Laws.licenca_reservado_aprova(itens):
  {==}

# PROVA da LEI 7 — `passoLic2(False, …)` devolve `Falhou{LicencaAusente}`.
def Laws.licenca_nao_endereco_falha(v, itens):
  {==}

# PROVA da LEI 8 — `ehFalhou(Falhou{…})` é `True`, e `Bool.or(True, _)` é `True`,
# então a cadeia inteira fecha em `False` sem precisar olhar os outros portões.
def Laws.portao_falho_reprova(t, e, c, r, z, p, l):
  {==}

# PROVA da LEI 9 — `ehFalhou(Falhou{…})` é `True`; `Bool.or(True, _)` é `True`
# qualquer que seja o outro lado, e a cadeia sobe até o `not`, que dá `False`.
# O `or` casa no PRIMEIRO argumento; com o portão de espécie como variável, a
# redução para. É preciso analisar `e` — três casos, cada um fecha com `{==}`.
def Laws.forma_falhou_reprova(t, e, c, r, z, p, l):
  match e:
    case J.Passou{}:
      {==}
    case J.NaoAvaliado{}:
      {==}
    case J.Falhou{m}:
      {==}

# PROVA da LEI 10 — o prefixo literal casa caractere a caractere; `dropN`
# consome os 6, e o que sobra é `v`.
def Laws.valor_de_campo(v):
  match v:
    case Nil{}:
      {==}
    case Con{h, t}:
      {==}

# PROVA da LEI 11 — uma linha só: a busca casa na primeira e devolve o valor.
# O `match` em `v` libera o `dropN`, como na LEI 10.
def Laws.campo_acha(v):
  match v:
    case Nil{}:
      {==}
    case Con{h, t}:
      {==}

# PROVA da LEI 12 — "licenca: " e "tipo: " divergem no primeiro caractere, então
# `temPrefixo` dá `False` na primeira linha; a busca segue para a segunda.
def Laws.campo_pula_outra(v):
  match v:
    case Nil{}:
      {==}
    case Con{h, t}:
      {==}
