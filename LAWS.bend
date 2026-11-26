import Base
import ./nucleo/texto.bend as T
import ./nucleo/juiz.bend as J
import ./nucleo/reuniao.bend as R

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
