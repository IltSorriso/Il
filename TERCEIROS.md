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
