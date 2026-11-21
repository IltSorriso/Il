# ---------------------------------------------------------------------------
# Makefile — Il v3.
#
# A referência roda com `uv`, que cria o ambiente com BLAKE3 sem instalar nada
# globalmente. Nada aqui precisa de rede depois da primeira vez.
# ---------------------------------------------------------------------------

BEND := bend
PY  := uv run --quiet --with blake3 python3
REF := $(PY) ref/il.py

.DEFAULT_GOAL := tudo
.PHONY: help testar autoteste corpus verificar tudo limpar

help: ## mostra esta ajuda
	@echo "il-limpo — alvos:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) \
	  | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-12s\033[0m %s\n", $$1, $$2}'

testar: ## roda os testes do núcleo em Bend (o portão de verdade)
	$(BEND) tests/texto.bend

autoteste: ## oráculo opcional: 14 casos da referência em Python
	$(REF) autoteste

corpus: ## gera o acervo de exemplo em corpus/
	$(PY) tools/gerar-corpus.py

verificar: ## verifica todos os objetos do corpus
	$(REF) verificar-tudo corpus

tudo: testar autoteste corpus verificar ## o portão completo

limpar: ## remove o corpus gerado
	rm -rf corpus/*.md.tmp
