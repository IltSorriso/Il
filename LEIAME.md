<!-- doc: tipo=capa autoridade=pitch estado=v3 -->

# il-limpo — Il v3, escrito de zero para BLAKE3

**Il** existe para que nenhum império, plataforma ou porteiro detenha as chaves
da cultura, da memória ou das ferramentas de alguém. Seu primeiro fruto é
**Bolha**: um formato determinístico que agrupa e referencia mídia carregando a
**licença de uso de cada componente**.

Este repositório é a **v3**: uma reescrita limpa, que assume **BLAKE3** e **mídia
em escala** desde a primeira linha. Ela **não é compatível** com a v1 nem com a
v2 — e isso é decisão, não acidente.

---

## Relação com os outros dois repositórios

| Repositório | O que é |
|---|---|
| `IltSorriso/Il` (original) | o juiz em Lean 4, com `verifica_sound` provado |
| [`../il-reprojeto/`](../il-reprojeto/) | a **análise de migração** (v2): números, fases, trade-offs |
| **`il-limpo/` (este)** | a **v3**: especificação limpa, sem herança |

O `il-reprojeto` respondeu "como migrar". Este responde "como seria se
começássemos hoje". A análise de migração continua válida como registro — e como
aviso do que **não** fazer.

---

## Por onde começar

| Se você quer… | Leia |
|---|---|
| **o que** o sistema é, em regras verificáveis | [`ESPECIFICACAO.md`](ESPECIFICACAO.md) |
| **por que** cada escolha, e seu preço | [`DECISOES.md`](DECISOES.md) |
| ver a especificação **executando** | `nucleo/` + `tests/` — em **Bend** |
| conferir contra uma segunda opinião | `ref/` — referência em Python (opcional) |

Ordem: **LEIAME → ESPECIFICAÇÃO → DECISÕES → `ref/il.py`**.

---

## Três coisas que mudam em relação à v2

**1. O endereço carrega o algoritmo.** `blake3:<64 hex>`, sempre. Sem forma
legada, sem mapa de aliases, sem conviver com dois verificadores.

**2. Mídia é um objeto, não um manifesto.** Um vídeo de 10 GB tem **um**
endereço — o BLAKE3 do arquivo. A árvore que permite verificar um pedaço sem
re-hashear tudo é **interna ao algoritmo**. Na v2 foi preciso inventar um
manifesto (e uma segunda noção de identidade) só porque o sha256 não dá árvore.

**3. Toda espécie é julgável.** A v2 tinha quatro espécies que não podiam ser
bolhas (`campo`, `especie`, `caminho`, `vocabulario`) porque são o que lê bolhas —
e por isso `agente`, a janela de contexto, nunca era verificada. Aqui o
vocabulário é **código**, não dado: não há exceção estrutural.

---

## Estrutura

```
il-limpo/
├── ESPECIFICACAO.md   # normativo: R1–R25, I1–I8
├── DECISOES.md        # ADRs: o que se ganhou e o que se pagou
├── nucleo/            # núcleo em Bend 2 — o portão é aqui
├── ref/               # referência em Python (segunda opinião, opcional)
├── tests/             # testes escritos em Bend
├── corpus/            # objetos de teste, gerados a partir da spec
└── tools/             # paridade, mutação, re-endereçamento
```

**A regra dos dois**: `nucleo/` é a implementação de produção e o **portão é
nela** (`make testar`). `ref/` é escrita a partir da **especificação** e serve
como segunda opinião: quando as duas divergem, uma está errada — e descobrir
qual é o trabalho.

---

## Rodar a referência

```bash
make testar       # os testes do núcleo, EM BEND — é o portão
make autoteste    # oráculo opcional: 14 casos da referência em Python
make corpus       # gera o acervo de exemplo (22 objetos)
make verificar    # verifica todos pela referência
make tudo         # todos
```

O parser do texto canônico já está em Bend (`nucleo/texto.bend`) e passa 9/9
casos. Os idiomas que ele exigiu — máquina de estado, combustível, `+` no
pattern — estão em [`docs/BEND-NA-PRATICA.md`](docs/BEND-NA-PRATICA.md).

---

## Estado

- [x] Especificação v3 (R1–R25, I1–I8)
- [x] Registro de decisões com preço declarado
- [x] Referência em Python: forma canônica, endereço, portões, `Motivo` tipado
- [x] **Parser canônico em Bend** (`nucleo/texto.bend`) — 9/9 casos em Bend
- [x] Autoteste com **14/14** casos (um por portão, cada um disparando o `Motivo` certo)
- [x] Corpus de 22 objetos gerado, verificado: 10 bolhas `Ok`, 3 quebradas com
      `Motivo` distinto, 9 folhas recusadas como "não é bolha"
- [ ] Núcleo em Bend 2 + leis
- [ ] BLAKE3 em Bend (árvore + prova de pedaço)
- [ ] Paridade diferencial e mutação
- [ ] Interface e janela de contexto

---

## O que este projeto **não** promete

- **Não** é compatível com o acervo anterior.
- **Não** tem provas em Lean. As garantias vêm de leis em Bend + referência
  legível + paridade — e isso é mais fraco que um `verifica_sound` demonstrado.
  O preço está declarado em [`DECISOES.md`](DECISOES.md) (D6).
- **Não** inventa termos jurídicos: aponta para catálogos reais (CC, SPDX).

---

## Licença

AGPL-3.0, como o projeto original.
