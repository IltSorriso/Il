# ---------------------------------------------------------------------------
# Makefile — Il v3.
#
# Tudo roda em Bend. O portão é o núcleo: testes + leis + kernel.
# Ver agentes.md §4.
# ---------------------------------------------------------------------------

export PATH := $(HOME)/.elan/bin:$(PATH)

BEND ?= bend

.DEFAULT_GOAL := tudo
.PHONY: help testar provar verificar mutantes tudo limpar

help: ## mostra esta ajuda
	@echo "il-limpo — alvos:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) \
	  | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-12s\033[0m %s\n", $$1, $$2}'

testar: ## testes do núcleo, em Bend
	$(BEND) tests/texto.bend
	@echo
	$(BEND) tests/juiz.bend
	@echo
	$(BEND) tests/blake3.bend
	@echo
	$(BEND) tests/licenca.bend
	@echo
	$(BEND) tests/endereco.bend
	@echo
	$(BEND) tests/corpus.bend
	@echo
	$(BEND) tests/corpus-juiz.bend

provar: ## portão de provas (LAWS -> PROOF)
	$(BEND) PROOF.bend

verificar: provar ## provas + kernel provado em Lean
	$(BEND) PROOF.bend --verdict

mutantes: ## prova que as leis pegam erro (3 mutantes devem morrer)
	@tools/mutantes.sh

acervo: ## verifica o acervo do corpus com a CLI
	$(BEND) cli.bend corpus/*

bench:
	python3 tools/bench/medir.py

tudo: testar verificar mutantes ## o portão completo (use antes de commitar)

limpar: ## remove artefatos gerados
	rm -f *.olean nucleo/*.olean tests/*.olean
