import Base
import ./nucleo/texto.bend as T
import ./nucleo/juiz.bend as J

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
