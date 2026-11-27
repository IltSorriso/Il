# Código de terceiros

## BLAKE3 — `nucleo/blake/`

- **Origem**: https://github.com/Giulio2002/bend-collections
- **Commit**: `4a2821dbcaeb8b57f6a6c61e18483750aedae07d`
- **Arquivos**: `src/crypto/blake/blake3/{blake3,compress,types}.bend`
- **Licença**: MIT (`LICENSE` do projeto de origem, Copyright (c) 2025 Giulio2002)
- **Uso no Il**: o endereço de conteúdo (`nucleo/blake3.bend` é só a fronteira:
  bytes do Il entram, `blake3:<64 hex>` sai)

MIT é compatível com a AGPL-3.0 deste projeto. O texto da licença original
acompanha os arquivos em `nucleo/blake/LICENSE`.

A implementação anterior, escrita neste projeto, foi apagada — era 6,7× mais
lenta e não tinha prova. Ver `docs/BLAKE3-COMPARACAO.md`.

## Sobre a PROVA do BLAKE3 vendorizado

O projeto de origem tem `proofs/crypto/blake/blake3/proof.bend`, e ele passa no
verificador rápido do Bend:

```
$ bend proofs/crypto/blake/blake3/proof.bend
ALL PROOFS CHECK
```

**Mas o kernel provado (Lean) NÃO valida essa prova**, verificado em 2026-11-27:

```
$ bend proofs/crypto/blake/blake3/proof.bend --verdict
SOME PROOFS FAIL
In compress_3a_round__correct:
out of fuel
Sorry - this is a mismatch between the TypeScript implementation, and the
formalized BendTT kernel. Your proofs may or may not be correct, and we cannot
validate them yet.
```

Ou seja: **não podemos dizer que o hash está provado.** O que se pode dizer é
que o fornecedor escreveu uma prova, que ela passa no verificador rápido do
Bend, e que o kernel formal não a alcança (falta combustível na formalização).
Os nossos 5 vetores e os 21 endereços do corpus continuam sendo a evidência
independente — e são evidência, não prova.

A nossa própria `PROOF.bend` passa nos dois verificadores; a diferença é o
tamanho: as provas do BLAKE3 são ordens de grandeza maiores.
