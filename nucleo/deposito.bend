import Base

# ===========================================================================
# deposito.bend — a visão MÍNIMA do depósito que o juiz precisa.
#
# Um objeto é (endereço, tipo declarado). O corpo não interessa ao juiz na
# maioria dos portões: para saber se uma licença resolve, basta saber se o
# endereço existe e se o objeto é de espécie `licenca`. Quando o portão de
# conteúdo chegar, ele traz o corpo — e essa decisão será explícita.
# ===========================================================================

type Item is Data:
  I{endereco: String, tipo: String}

type Deposito is Data:
  D{itens: List<&2, Item>}

def vazio() -> Deposito:
  D{Nil{}}

def tamItens(itens: List<&2, Item>) -> Nat:
  match itens:
    case Nil{}:
      0n
    case Con{h, t}:
      1n+tamItens(t)

def tamDep(d: Deposito) -> Nat:
  match d:
    case D{itens}:
      tamItens(itens)

# --- busca por endereço (máquina de estado + combustível) ------------------

type Busca is Data:
  B{alvo: String, itens: List<&2, Item>}
  Achou{tipo: String}

def passoBusca(b: Bool, tipo: String, alvo: String, resto: List<&2, Item>) -> Busca:
  match b:
    case True{}:
      Achou{tipo}
    case False{}:
      B{alvo, resto}

def lacoBusca(n: Nat, x: Busca) -> Maybe<String>:
  match n:
    case 0n:
      None{}
    case 1n+p:
      match x:
        case Achou{tipo}:
          Some{tipo}
        case B{+alvo, itens}:
          match itens:
            case Nil{}:
              None{}
            case Con{it, t}:
              match it:
                case I{endereco, tipo}:
                  lacoBusca(p, passoBusca(String.eq(endereco, alvo), tipo, alvo, t))

# O tipo declarado do objeto com esse endereço, se existir.
def tipoDe(alvo: String, +itens: List<&2, Item>) -> Maybe<String>:
  lacoBusca((1n+tamItens(itens) : Nat), B{alvo, itens})
