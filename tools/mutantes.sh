#!/bin/sh
# ---------------------------------------------------------------------------
# mutantes.sh — prova que as provas pegam.
#
# Uma lei que não pode falhar não é lei: é comentário. Este script quebra a
# IMPLEMENTAÇÃO de propósito (sem tocar em LAWS.bend nem PROOF.bend) e exige
# que o portão feche. Se um mutante sobreviver, há uma lei fraca — e o script
# falha.
#
# Mutantes:
#   M1  dropN(s, 0n) devolve `t` em vez de `h <> t`   → mata drop_zero
#   M2  valorDe tira 3 caracteres em vez de 2          → mata vetor_valida
#   M3  o campo `tipo` é lido como `tip`               → mata vetor_sem_tipo
#   M4  junta descarta a cabeça de a                   → mata junta_conserva
#   M5  passoLic1(True) devolve Falhou                 → mata licenca_reservado_aprova
#   M6  passoLic2(False) devolve Passou                → mata licenca_nao_endereco_falha
#   M7  ehFalhou(Falhou) devolve False                 → mata portao_falho_reprova
#   M8  passou() ignora o portão de forma              → mata forma_falhou_reprova
#   M9  valorDe pula um caractere a mais               → mata valor_de_campo
#   M10 passoBusca descarta o valor                     → mata campo_acha
#   M11 valorDe aceita qualquer prefixo                 → mata campo_pula_outra
# ---------------------------------------------------------------------------
set -eu
cd "$(dirname "$0")/.."
export PATH="$HOME/.elan/bin:$PATH"

S=$(mktemp -d)
trap 'rm -rf "$S"' EXIT
mkdir -p "$S/nucleo"
cp LAWS.bend PROOF.bend "$S/"
cp nucleo/*.bend "$S/nucleo/"
cp -r nucleo/blake "$S/nucleo/"

falhas=0

# Controle: sem mutação, o portão tem de passar.
if ! ( cd "$S" && bend PROOF.bend 2>&1 | grep -q "ALL PROOFS CHECK" ); then
  echo "CONTROLE FALHOU — o portão não passa antes de mutar." >&2
  exit 1
fi

gerar() {
  cat > "$S/mutar_$1.py"
}

gerar M1 <<'PY'
import pathlib
p = pathlib.Path("nucleo/texto.bend"); t = p.read_text()
antigo = """        case 0n:
          h <> t"""
novo = """        case 0n:
          t"""
assert antigo in t, "ancora do M1 nao encontrada"
p.write_text(t.replace(antigo, novo))
PY

gerar M2 <<'PY'
import pathlib
p = pathlib.Path("nucleo/texto.bend"); t = p.read_text()
antigo = "String.length(chave) + 2n"
novo = "String.length(chave) + 3n"
assert antigo in t, "ancora do M2 nao encontrada"
p.write_text(t.replace(antigo, novo))
PY

gerar M3 <<'PY'
import pathlib
p = pathlib.Path("nucleo/juiz.bend"); t = p.read_text()
antigo = 'T.campo("tipo", T.linhas(texto))'
novo = 'T.campo("tip", T.linhas(texto))'
assert antigo in t, "ancora do M3 nao encontrada"
p.write_text(t.replace(antigo, novo))
PY

gerar M4 <<'PY'
import pathlib
p = pathlib.Path("nucleo/reuniao.bend"); t = p.read_text()
antigo = """    case Con{h, t}:
      h <> junta(t, ys)"""
novo = """    case Con{h, t}:
      junta(t, ys)"""
assert antigo in t, "ancora do M4 nao encontrada"
p.write_text(t.replace(antigo, novo))
PY

gerar M5 <<'PY'
import pathlib
p = pathlib.Path("nucleo/juiz.bend"); t = p.read_text()
antigo = """def passoLic1(b: Bool, +v: String, +itens: List<&2, D.Item>) -> Portao:
  match b:
    case True{}:
      Passou{}"""
novo = """def passoLic1(b: Bool, +v: String, +itens: List<&2, D.Item>) -> Portao:
  match b:
    case True{}:
      Falhou{LicencaAusente{}}"""
assert antigo in t, "ancora do M5 nao encontrada"
p.write_text(t.replace(antigo, novo))
PY

gerar M6 <<'PY'
import pathlib
p = pathlib.Path("nucleo/juiz.bend"); t = p.read_text()
antigo = """    case False{}:
      Falhou{LicencaAusente{}}

def passoLic1"""
novo = """    case False{}:
      Passou{}

def passoLic1"""
assert antigo in t, "ancora do M6 nao encontrada"
p.write_text(t.replace(antigo, novo))
PY

gerar M7 <<'PY'
import pathlib
p = pathlib.Path("nucleo/juiz.bend"); t = p.read_text()
antigo = """def ehFalhou(p: Portao) -> Bool:
  match p:
    case Falhou{m}:
      True{}"""
novo = """def ehFalhou(p: Portao) -> Bool:
  match p:
    case Falhou{m}:
      False{}"""
assert antigo in t, "ancora do M7 nao encontrada"
p.write_text(t.replace(antigo, novo))
PY

gerar M8 <<'PY'
import pathlib
p = pathlib.Path("nucleo/juiz.bend"); t = p.read_text()
antigo = """          Bool.or(ehFalhou(forma),"""
novo = """          Bool.or(False{},"""
assert antigo in t, "ancora do M8 nao encontrada"
p.write_text(t.replace(antigo, novo))
PY

gerar M9 <<'PY'
import pathlib
p = pathlib.Path("nucleo/texto.bend"); t = p.read_text()
antigo = "Some{dropN(linha, (String.length(chave) + 2n : Nat))}"
novo = "Some{dropN(linha, (String.length(chave) + 3n : Nat))}"
assert antigo in t, "ancora do M9 nao encontrada"
p.write_text(t.replace(antigo, novo))
PY

gerar M10 <<'PY'
import pathlib
p = pathlib.Path("nucleo/texto.bend"); t = p.read_text()
antigo = """    case Some{v}:
      Achou{v}"""
novo = """    case Some{v}:
      Achou{Nil{}}"""
assert antigo in t, "ancora do M10 nao encontrada"
p.write_text(t.replace(antigo, novo))
PY

gerar M11 <<'PY'
import pathlib
p = pathlib.Path("nucleo/texto.bend"); t = p.read_text()
antigo = "passoValor(temPrefixo(String.to_list(chave ++ \": \"), linha), chave, linha)"
novo = "passoValor(True{}, chave, linha)"
assert antigo in t, "ancora do M11 nao encontrada"
p.write_text(t.replace(antigo, novo))
PY

for M in M1 M2 M3 M4 M5 M6 M7 M8 M9 M10 M11; do
  cp "$(pwd)/nucleo/texto.bend" "$S/nucleo/texto.bend"
  cp "$(pwd)/nucleo/juiz.bend" "$S/nucleo/juiz.bend"
  cp "$(pwd)/nucleo/reuniao.bend" "$S/nucleo/reuniao.bend"
  ( cd "$S" && python3 "mutar_$M.py" )
  if ( cd "$S" && bend PROOF.bend 2>&1 | grep -q "ALL PROOFS CHECK" ); then
    echo "  $M: SOBREVIVEU — lei fraca" >&2
    falhas=$((falhas + 1))
  else
    echo "  $M: morto"
  fi
done

if [ "$falhas" -ne 0 ]; then
  echo "MUTAÇÃO FALHOU — $falhas lei(s) não pegaram o erro." >&2
  exit 1
fi
echo "MUTAÇÃO OK — 11 de 11 mortos: as leis são falsificáveis."
