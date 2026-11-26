import Base

# ===========================================================================
# spec/licenca.bend — TRANSCRIÇÃO INDEPENDENTE de R10 e R11.
#
# Regras, copiadas do texto (ESPECIFICACAO.md §5):
#
#   R10 — toda bolha declara licença, e o valor é `reservado` ou o endereço de
#         uma bolha de espécie `licenca`.
#   R11 — se é endereço, então: existe no depósito; e o objeto apontado é de
#         espécie `licenca`.
#
# ESTE MÓDULO NÃO IMPORTA `nucleo/`. É a especificação; o núcleo é a
# implementação. A lei compara os dois.
#
# FORMULAÇÃO DIFERENTE, DE PROPÓSITO. O núcleo decide por uma cadeia
# (reservado? endereço? procura o primeiro? é licenca?) com parada no primeiro
# achado. Aqui a decisão é por CONTAGEM: quantos objetos do depósito têm aquele
# endereço E são de espécie licenca. Se a contagem é zero, não resolve.
#
# Duas formulações diferentes sobre a mesma regra é o que faz a comparação ter
# conteúdo — duas cópias da mesma cabeça concordariam sempre.
# ===========================================================================

type Item is Data:
  I{endereco: String, tipo: String}

# --- R10: o valor é `reservado` ou um endereço -----------------------------

def reservado(v: String) -> Bool:
  String.eq(v, "reservado")

def endereco(+v: String) -> Bool:
  Bool.and(String.starts_with(v, "blake3:"), Nat.is_eq(String.length(v), 71n))

# --- R11: o endereço tem de resolver para uma bolha de espécie licenca -----

def umSe(b: Bool) -> Nat:
  match b:
    case True{}:
      1n
    case False{}:
      0n

# Quantos objetos do depósito têm este endereço E são de espécie licenca.
def conta(+alvo: String, +itens: List<&2, Item>) -> Nat:
  match itens:
    case Nil{}:
      0n
    case Con{it, t}:
      match it:
        case I{end, tipo}:
          Nat.add(
            umSe(Bool.and(String.eq(end, alvo), String.eq(tipo, "licenca"))),
            conta(alvo, t))

def resolve(+v: String, +itens: List<&2, Item>) -> Bool:
  Nat.is_gt(conta(v, itens), 0n)

# --- a regra inteira -------------------------------------------------------

def aceita(+v: String, +itens: List<&2, Item>) -> Bool:
  Bool.or(reservado(v), Bool.and(endereco(v), resolve(v, itens)))
