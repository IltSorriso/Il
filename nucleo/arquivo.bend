import Base

# ===========================================================================
# arquivo.bend — ler um arquivo do disco.
#
# O Base do Bend 2 NÃO tem leitura de arquivo: efeitos são escritos em C, e
# todo def estrangeiro exige os DOIS lados (`.c` e `.js`).
#
# A regra do registro, descoberta por tentativa (2026-12-01):
#   - `CID(...)` recebe o nome SIMPLES do def — `CID(ler)`, não o qualificado.
#   - o def é `def ler(...)` (simples) e a chamada é `Arquivo.ler(...)`, pelo
#     alias do import. `def Arquivo.ler` NÃO é chamável como `Arquivo.ler`.
#   - `CID(IO.ler)`, `CID(arquivo.ler)` e `CID(Arquivo.ler)` dão
#     "names no constructor or def".
#
# O lado C usa `io_list` (bytes → List<&2,U32>); o lado JS usa `io_list` do
# runtime JS. Sem o `.js`, o `bend arquivo.bend` (interpretado) falha com
# "a foreign def without a .js import".
# ===========================================================================

def ler(path: String) -> IO(Result<&1, &1, U32 & String, List<&2, U32>>):
  import "./effs/ler.c"
  import "./effs/ler.js"
