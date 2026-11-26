import Base
import ./nucleo/juiz.bend as J
import ./nucleo/deposito.bend as Dep

# ===========================================================================
# testar-manual.bend — teste uma bolha sua, à mão.
#
#   1. edite BOLHA() abaixo com o texto da bolha (mantenha o `\n` no fim)
#   2. edite DEPOSITO() com os objetos que ela referencia, se houver
#   3. rode:  bend testar-manual.bend
#
# A saída mostra o VEREDITO e, portão por portão, o que passou, o que falhou e
# o que nem foi avaliado (curto-circuito). É o registro de portões tornando o
# juiz legível por fora.
# ===========================================================================

# ---------------------------------------------------------------------------
# EDITE AQUI
# ---------------------------------------------------------------------------

def BOLHA() -> String:
  "tipo: anotacao\nconteudo: blake3:abc\nlicenca: reservado\n"

# Endereços que a bolha cita. Exemplo:
#   [ Dep.I{"blake3:aaa…", "licenca"} ]
def DEPOSITO() -> List<&2, Dep.Item>:
  Nil{}

# ---------------------------------------------------------------------------

def nomeMotivo(m: J.Motivo) -> String:
  match m:
    case J.Forma{}:
      "forma"
    case J.EspecieDesconhecida{}:
      "espécie desconhecida"
    case J.ConteudoAusente{}:
      "conteúdo ausente"
    case J.ConteudoForjado{}:
      "conteúdo forjado"
    case J.TamanhoDivergente{}:
      "tamanho divergente"
    case J.ReuniaoQuebrada{}:
      "reunião quebrada"
    case J.PrazoInvalido{}:
      "prazo inválido"
    case J.LicencaAusente{}:
      "licença ausente"
    case J.LicencaNaoResolve{}:
      "licença não resolve"
    case J.LicencaNaoECatalogo{}:
      "licença não é catálogo"

def mostraPortao(p: J.Portao) -> String:
  match p:
    case J.Passou{}:
      "passou"
    case J.Falhou{m}:
      "FALHOU — " ++ nomeMotivo(m)
    case J.NaoAvaliado{}:
      "não avaliado"

def mostraVeredito(v: J.Veredito) -> String:
  match v:
    case J.Ok{}:
      "Ok"
    case J.Erro{m}:
      "Erro — " ++ nomeMotivo(m)

def linhas(p: J.Portoes) -> IO(Unit):
  match p:
    case J.P{especie, forma, conteudo, reuniao, prazo, licenca}:
      do IO<Unit>:
        IO.print("  espécie   " ++ mostraPortao(especie))
        IO.print("  forma     " ++ mostraPortao(forma))
        IO.print("  conteúdo  " ++ mostraPortao(conteudo))
        IO.print("  reunião   " ++ mostraPortao(reuniao))
        IO.print("  prazo     " ++ mostraPortao(prazo))
        IO.print("  licença   " ++ mostraPortao(licenca))

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print("bolha:")
    IO.print(BOLHA())
    IO.print("veredito: " ++ mostraVeredito(J.conferir(BOLHA(), DEPOSITO())))
    IO.print("portões:")
    linhas(J.portoes(BOLHA(), DEPOSITO()))
