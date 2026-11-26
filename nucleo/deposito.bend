import Base

# ===========================================================================
# deposito.bend — a visão do depósito que o juiz precisa.
#
# Um objeto é (endereço, tipo declarado, corpo). O tipo serve ao portão de
# licença; o corpo serve ao portão de conteúdo, que RECALCULA o endereço a
# partir dos bytes. Sem o corpo não há como saber se o objeto é o que diz ser.
# ===========================================================================

type Item is Data:
  I{endereco: String, tipo: String, corpo: String}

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

# --- busca por endereço (máquina de estado + combustível) ------------------

type Busca is Data:
  B{alvo: String, itens: List<&2, Item>}
  Achou{item: Item}

def passoBusca(b: Bool, it: Item, alvo: String, resto: List<&2, Item>) -> Busca:
  match b:
    case True{}:
      Achou{it}
    case False{}:
      B{alvo, resto}

def lacoBusca(n: Nat, x: Busca) -> Maybe<Item>:
  match n:
    case 0n:
      None{}
    case 1n+p:
      match x:
        case Achou{it}:
          Some{it}
        case B{+alvo, itens}:
          match itens:
            case Nil{}:
              None{}
            case Con{it, t}:
              match it:
                case I{+endereco, tipo, corpo}:
                  lacoBusca(p, passoBusca(String.eq(endereco, alvo),
                                          I{endereco, tipo, corpo}, alvo, t))

def achaItem(alvo: String, +itens: List<&2, Item>) -> Maybe<Item>:
  lacoBusca((1n+tamItens(itens) : Nat), B{alvo, itens})

# --- leituras do item ------------------------------------------------------

def tipoDeItem(it: Item) -> Maybe<String>:
  match it:
    case I{endereco, tipo, corpo}:
      Some{tipo}

def corpoDeItem(it: Item) -> Maybe<String>:
  match it:
    case I{endereco, tipo, corpo}:
      Some{corpo}

def passoItem(m: Maybe<Item>) -> Maybe<String>:
  match m:
    case None{}:
      None{}
    case Some{it}:
      tipoDeItem(it)

def passoCorpo(m: Maybe<Item>) -> Maybe<String>:
  match m:
    case None{}:
      None{}
    case Some{it}:
      corpoDeItem(it)

# O tipo declarado do objeto com esse endereço, se existir.
def tipoDe(alvo: String, +itens: List<&2, Item>) -> Maybe<String>:
  passoItem(achaItem(alvo, itens))

# O corpo do objeto com esse endereço, se existir.
def corpoDe(alvo: String, +itens: List<&2, Item>) -> Maybe<String>:
  passoCorpo(achaItem(alvo, itens))
