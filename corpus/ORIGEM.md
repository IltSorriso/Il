<!-- doc: tipo=apontador autoridade=gerado estado=corpus -->

# ORIGEM — de onde veio este corpus

Estes 22 objetos foram gerados **uma vez**, por um script Python que **não
existe mais** (decisão: o projeto não mantém segunda implementação — ver
`../DECISOES.md`).

Os nomes dos arquivos **são** os endereços `blake3:<hex>` do conteúdo. Eles não
podem ser recalculados até o núcleo em Bend implementar BLAKE3; até lá, este
diretório é **fixture congelada**.

| Tipo | Qtd. |
|---|---:|
| bolhas válidas | 10 |
| bolhas quebradas de propósito | 3 |
| folhas (texto/binário, não-bolhas) | 9 |

As quebradas cobrem três portões distintos: conteúdo ausente, tamanho
divergente e reunião quebrada.

**Regeneração:** quando `nucleo/blake3.bend` existir, o corpus passa a ser
gerado pelo próprio núcleo. Até então, não mexa à mão: endereço é conteúdo.
