import Base
import ../nucleo/texto.bend as T

# ===========================================================================
# testes do parser — escritos em Bend, rodados por Bend.
#
#   bend tests/texto.bend
#
# Não há framework de teste no Bend (o guia diz isso explicitamente). O que há
# é o suficiente: um `veredito` que transforma Bool em String, e uma linha por
# caso. O programa sai com falha do checador se algum caso estiver errado — e
# imprime FALHA no caso exato.
# ===========================================================================

def veredito(b: Bool) -> String:
  match b:
    case True{}:
      "ok   "
    case False{}:
      "FALHA"

def confere(nome: String, +obtido: String, esperado: String) -> IO(Unit):
  do IO<Unit>:
    IO.print(veredito(String.eq(obtido, esperado)) ++ " " ++ nome ++ " = " ++ obtido)

# --- textos de teste (definições de topo: livres para reusar) --------------

def SEM_FIM() -> String:
  "tipo: anotacao\nlicenca: reservado"

def DOIS_PONTOS_NO_VALOR() -> String:
  "tipo: anotacao\nconteudo: a: b\nlicenca: reservado\n"

def PREFIXO_PARECIDO() -> String:
  "tipox: anotacao\ntipo: anotacao\nlicenca: reservado\n"

def VAZIO() -> String:
  ""

def VALOR_VAZIO() -> String:
  "tipo: anotacao\nconteudo: \nlicenca: reservado\n"

def DUAS_LINHAS() -> String:
  "tipo: primeira\nsegunda: x\n"

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print("— parser de texto canônico —")

    confere("linhas",
      Nat.show(T.nLinhas(T.linhas(T.TEXTO()))), "3")

    confere("tipo",
      T.mostra(T.campo("tipo", T.linhas(T.TEXTO()))), "anotacao")

    confere("conteudo",
      T.mostra(T.campo("conteudo", T.linhas(T.TEXTO()))), "blake3:abc")

    confere("ausente",
      T.mostra(T.campo("nao-existe", T.linhas(T.TEXTO()))), "(ausente)")

    # sem `\n` no fim: a última linha ainda é uma linha
    confere("sem newline final",
      T.mostra(T.campo("licenca", T.linhas(SEM_FIM()))), "reservado")

    # o valor pode conter ": " — só o PRIMEIRO separa
    confere("dois pontos no valor",
      T.mostra(T.campo("conteudo", T.linhas(DOIS_PONTOS_NO_VALOR()))), "a: b")

    # `tipox` não pode casar com a chave `tipo`
    confere("prefixo parecido",
      T.mostra(T.campo("tipo", T.linhas(PREFIXO_PARECIDO()))), "anotacao")

    confere("texto vazio",
      Nat.show(T.nLinhas(T.linhas(VAZIO()))), "0")

    # ORDEM das linhas: `revLinhas` invertia só cada linha, não a lista, e
    # `linhas` devolvia tudo ao contrário — passou despercebido porque nada
    # dependia da ordem. Agora este teste existe.
    confere("primeira linha",
      T.mostra(T.campo("tipo", T.linhas(DUAS_LINHAS()))), "primeira")
    confere("segunda linha existe",
      T.mostra(T.campo("segunda", T.linhas(DUAS_LINHAS()))), "x")

    # separador por vírgula (usado pelas listas de endereços)
    confere("separa: duas partes",
      T.mostra2(T.separa("a,b")), "[a][b]")
    confere("separa: uma parte", T.mostra2(T.separa("a")), "[a]")
    confere("separa: vazio", T.mostra2(T.separa("")), "")
    confere("separa: vírgula no fim", T.mostra2(T.separa("a,")), "[a]")

    confere("valor vazio",
      T.mostra(T.campo("conteudo", T.linhas(VALOR_VAZIO()))), "")
