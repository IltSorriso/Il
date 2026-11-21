# ---------------------------------------------------------------------------
# Makefile — Il v3.
#
# Tudo roda em Bend. Não há segunda implementação: o portão é o núcleo.
# ---------------------------------------------------------------------------

BEND ?= bend

.DEFAULT_GOAL := testar
.PHONY: help testar tudo limpar

help: ## mostra esta ajuda
	@echo "il-limpo — alvos:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) \
	  | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-12s\033[0m %s\n", $$1, $$2}'

testar: ## os testes do núcleo, em Bend — é o portão
	$(BEND) tests/texto.bend
	@echo
	$(BEND) tests/juiz.bend

tudo: testar ## hoje é o mesmo; cresce quando houver corpus e leis

limpar: ## remove artefatos
	rm -f *.olean nucleo/*.olean tests/*.olean
