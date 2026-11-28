import Base

# ===========================================================================
# arquivo.bend — ler um arquivo do disco.  [INCOMPLETO]
#
# O Base do Bend 2 não tem leitura de arquivo; efeitos são escritos em C e
# exigem os dois lados (`.c` e `.js`). O efeito está em `effs/ler.c` e
# `effs/ler.js`, e a chamada RESOLVE:
#
#   import ../nucleo/arquivo.bend as Arquivo
#   bs <- IO.try(List<&2, U32>, Arquivo.ler(caminho))
#
# O que NÃO funciona ainda é o REGISTRO: `io_eff(CID(...))` não encontra o nome.
# Já se sabe o que não é:
#   - `CID(IO.ler)`     → Base não tem
#   - `CID(arquivo.ler)` → "names no constructor or def"
#   - `CID(Arquivo.ler)` → idem
# O nome qualificado que o runtime reporta num erro de importação absoluta é
# `../../../Projetos/il-limpo/nucleo/arquivo.ler`, isto é, o nome sai do
# CAMINHO do módulo, não do alias. O turboblake acerta porque declara
# `def B3IO.load` e importa como `B3IO` — a regra exata do `CID` para um def
# estrangeiro precisa ser lida no runtime (`term_pak`/`CID` em bend2).
#
# Enquanto isso o acervo continua com literais nos testes. Ver docs/DESEMPENHO.md.
# ===========================================================================

def Arquivo.ler(path: String) -> IO(Result<&1, &1, U32 & String, List<&2, U32>>):
  import "./effs/ler.c"
  import "./effs/ler.js"
