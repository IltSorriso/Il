import Base

# ===========================================================================
# reuniao.bend — a reunião das partes (R12–R14).
#
# A coisa inteira é a concatenação, NA ORDEM, das contribuições das partes.
# Aqui estão as duas operações sobre as quais a lei `junta_conserva` fala:
# `tam` e `junta`. O resto do portão (buscar a contribuição de cada parte no
# depósito) entra quando houver BLAKE3 completo.
# ===========================================================================

def tam(xs: List<&2, U32>) -> Nat:
  match xs:
    case Nil{}:
      0n
    case Con{h, t}:
      1n+tam(t)

# Concatena preservando a ordem. `<>` é cons, não concatenação: por isso a
# função existe, e é ela que a lei descreve.
def junta(xs: List<&2, U32>, ys: List<&2, U32>) -> List<&2, U32>:
  match xs:
    case Nil{}:
      ys
    case Con{h, t}:
      h <> junta(t, ys)
