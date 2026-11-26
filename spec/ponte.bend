import Base
import ./licenca.bend as S
import ../nucleo/deposito.bend as D
import ../nucleo/juiz.bend as J

# ===========================================================================
# spec/ponte.bend — liga a especificação à implementação, sem que uma importe
# a outra. É aqui que os dois vocabulários (o do spec e o do depósito) se
# encontram, e só aqui.
#
# A ponte não decide nada: converte e compara.
# ===========================================================================

def paraSpec(itens: List<&2, D.Item>) -> List<&2, S.Item>:
  match itens:
    case Nil{}:
      Nil{}
    case Con{it, t}:
      match it:
        case D.I{end, tipo, corpo}:
          S.I{end, tipo} <> paraSpec(t)

def eqBool(a: Bool, b: Bool) -> Bool:
  match a:
    case True{}:
      match b:
        case True{}:
          True{}
        case False{}:
          False{}
    case False{}:
      match b:
        case True{}:
          False{}
        case False{}:
          True{}

# A especificação e o núcleo concordam sobre esta licença neste depósito?
def concordam(+v: String, +itens: List<&2, D.Item>) -> Bool:
  eqBool(S.aceita(v, paraSpec(itens)), J.ehPassou(J.avaliaLicencaTexto(v, itens)))
