import Base
import ./nucleo/texto.bend as T
import ./nucleo/juiz.bend as J
import ./nucleo/reuniao.bend as R
import ./nucleo/deposito.bend as Dep

# ===========================================================================
# LAWS.bend — as leis do núcleo do Il v3.
#
# QUEM ESCREVE É O HUMANO. A IA não edita leis: ela as PROVA em PROOF.bend.
#
# Portão:  bend PROOF.bend            → ALL PROOFS CHECK
# Kernel:  bend PROOF.bend --verdict  → recheca com o kernel provado em Lean
#
# Regra de higiene: lei que não pode falhar é comentário. Toda lei nova passa
# pelo teste de mutação antes de contar como cobertura.
# ===========================================================================

# LEI 1 (parser) — tirar zero caracteres não muda nada.
law drop_zero:
  for +s: List<&2, Char>
  {T.dropN(s, 0n) == s : List<&2, Char>}

# LEI 2 (parser) — tirar o comprimento inteiro esvazia a lista.
# É a garantia de que `dropN` não para no meio nem passa do fim.
law drop_tudo:
  for +s: List<&2, Char>
  {T.dropN(s, T.tamChars(s)) == Nil{} : List<&2, Char>}

# VETOR 3 (juiz) — uma bolha canônica mínima é aceita.
# Vetores são REGRESSÃO, não teorema: fixam comportamento num caso concreto,
# como `abc_vector` no bend-sha256. Nomeados assim para não inflar a contagem
# de leis de verdade.
# Vetor concreto, como o `abc_vector` do bend-sha256: fixa o comportamento
# no caso mais simples e quebra se a cadeia de portões mudar de ordem.
law vetor_valida:
  {J.conferirForma("tipo: anotacao\nconteudo: blake3:abc\nlicenca: reservado\n") == J.Ok{} : J.Veredito}

# VETOR 4 (juiz) — sem `tipo` não é bolha, e o veredito diz isso.
law vetor_sem_tipo:
  {J.conferirForma("conteudo: blake3:abc\nlicenca: reservado\n") == J.Erro{J.Forma{}} : J.Veredito}

# LEI 5 (reunião) — reunir não perde nem inventa parte (R13, R14).
# RATIFICADA pelo humano em 2026-11-25. É a base do portão de reunião: sem ela,
# "o todo é a união das partes" seria frase.
law junta_conserva:
  for +a: List<&2, U32>
  for +b: List<&2, U32>
  {R.tam(R.junta(a, b)) == Nat.add(R.tam(a), R.tam(b)) : Nat}

# LEI 6 (licença) — "reservado" é sempre aceito, para QUALQUER depósito.
#
# Parametrizada pelo booleano e pelo depósito, não pelo texto: em Bend `match`
# não inspeciona valor computado, então `String.eq(v, "reservado")` não pode ser
# caso de prova. Passando o booleano como PARÂMETRO, a prova é análise de caso.
law licenca_reservado_aprova:
  for +itens: List<&2, Dep.Item>
  {J.ehPassou(J.passoLic1(True{}, "reservado", itens)) == True{} : Bool}

# LEI 7 (licença) — valor que NÃO é endereço é recusado, com motivo próprio.
# De novo parametrizada pelo booleano: `ehEndereco(v)` é valor computado.
law licenca_nao_endereco_falha:
  for +v: String
  for +itens: List<&2, Dep.Item>
  {J.ehPassou(J.passoLic2(False{}, v, itens)) == False{} : Bool}

# LEI 8 (veredito) — um portão que FALHOU derruba o veredito, sejam quais
# forem os outros cinco. Parametrizada pelos cinco portões restantes e pelo
# motivo: é a garantia de que `passou` não "esquece" uma falha.
law portao_falho_reprova:
  for t: J.Motivo
  for e: J.Portao
  for c: J.Portao
  for r: J.Portao
  for z: J.Portao
  for p: J.Portao
  for l: J.Portao
  {J.passou(J.P{J.Falhou{t}, e, c, r, z, p, l}) == False{} : Bool}

# LEI 9 (veredito) — um texto cuja FORMA falhou nunca é `Ok`, quaisquer que
# sejam os outros cinco portões e o motivo. É a metade da LEI 3 que não precisa
# do parser: a outra metade ("forma passou ⇒ texto canônico") exige provar
# `linhas`, `campo` e `confereOrdem` — ver docs/PROPOSTA-LEIS.md.
law forma_falhou_reprova:
  for t: J.Motivo
  for e: J.Portao
  for c: J.Portao
  for r: J.Portao
  for z: J.Portao
  for p: J.Portao
  for l: J.Portao
  {J.passou(J.P{e, J.Falhou{t}, c, r, z, p, l}) == False{} : Bool}

# LEI 10 (parser) — `valorDe` acha o valor que o prefixo anuncia.
# Enunciada sobre LISTA DE CHARS, não sobre String: `chave ++ ": "` com chave
# variável não reduz, mas um prefixo literal consado reduz caractere a caractere.
law valor_de_campo:
  for v: List<&2, Char>
  {T.valorDe("tipo", 't' <> ('i' <> ('p' <> ('o' <> (':' <> (' ' <> v)))))) == Some{v} : Maybe<List<&2, Char>>}

# A linha `tipo: <v>`, montada por um def: o literal gigante dentro da lei
# confundia o parser do Bend.
def linhaTipo(v: List<&2, Char>) -> List<&2, Char>:
  't' <> ('i' <> ('p' <> ('o' <> (':' <> (' ' <> v)))))

# LEI 11 (parser) — `campo` acha a linha certa e devolve o valor dela.
law campo_acha:
  for v: List<&2, Char>
  {T.campo("tipo", linhaTipo(v) <> Nil{}) == Some{v} : Maybe<List<&2, Char>>}

# A linha de OUTRA chave, para provar que a busca não a confunde com a certa.
def linhaOutra(v: List<&2, Char>) -> List<&2, Char>:
  'l' <> ('i' <> ('c' <> ('e' <> ('n' <> ('c' <> ('a' <> (':' <> (' ' <> v))))))))

# LEI 12 (parser) — `campo` PULA a linha de outra chave e acha a certa.
# Duas linhas: a primeira é "licenca: …", a segunda é "tipo: …".
law campo_pula_outra:
  for v: List<&2, Char>
  {T.campo("tipo", linhaOutra(v) <> (linhaTipo(v) <> Nil{})) == Some{v} : Maybe<List<&2, Char>>}
