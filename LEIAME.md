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
| **as regras de como programar aqui** | [`agentes.md`](agentes.md) — comece por ele |
| **o que** o sistema é, em regras verificáveis | [`ESPECIFICACAO.md`](ESPECIFICACAO.md) |
| **por que** cada escolha, e seu preço | [`DECISOES.md`](DECISOES.md) |
| ver a especificação **executando** | `nucleo/` + `tests/` — em **Bend** |
| ver o juiz decidindo | `nucleo/juiz.bend` + `tests/juiz.bend` |

Ordem: **agentes.md → LEIAME → ESPECIFICAÇÃO → DECISÕES → `nucleo/`**.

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
├── agentes.md         # AGENTS.md: como programar Bend 2 aqui
├── ESPECIFICACAO.md   # normativo: R1–R25, I1–I8
├── LAWS.bend          # as leis (escritas pelo humano)
├── PROOF.bend         # as provas (escritas pela IA)
├── DECISOES.md        # ADRs: o que se ganhou e o que se pagou
├── nucleo/            # núcleo em Bend 2 — o portão é aqui
├── spec/              # transcrição independente das regras (não importa nucleo/)
├── tests/             # testes escritos em Bend
├── corpus/            # 22 objetos congelados (fixture)
├── corpus/            # objetos de teste, gerados a partir da spec
└── tools/             # paridade, mutação, re-endereçamento
```

**Uma implementação só.** Não há segunda versão para divergir: o portão é
`make testar`, e roda em Bend. O que garante a correção é a lei (§11 da
especificação) e o teste — não uma tradução paralela.

---

## Rodar a referência

```bash
make testar       # testes do núcleo, em Bend
make verificar    # provas + kernel provado em Lean
make mutantes     # quebra o código de propósito: as leis devem matar
make tudo         # o portão completo — antes de commitar
```

Hoje: **9/9** no parser (`tests/texto.bend`) e **11/11** no juiz
(`tests/juiz.bend`). Os idiomas que o Bend exigiu — máquina de estado,
combustível, `+` no pattern — estão em
[`docs/BEND-NA-PRATICA.md`](docs/BEND-NA-PRATICA.md).

---

## Estado

- [x] Especificação v3 (R1–R25, I1–I8)
- [x] Registro de decisões com preço declarado
- [x] **Parser canônico em Bend** (`nucleo/texto.bend`) — 9/9 casos em Bend
- [x] **Juiz, camada de forma** (`nucleo/juiz.bend`) — tabela fechada de
      espécies, forma canônica por reconstrução, prazo, `Motivo` tipado — 11/11
- [x] Autoteste com **14/14** casos (um por portão, cada um disparando o `Motivo` certo)
- [x] Corpus de 22 objetos gerado, verificado: 10 bolhas `Ok`, 3 quebradas com
      `Motivo` distinto, 9 folhas recusadas como "não é bolha"
- [x] **Leis e provas** (`LAWS.bend` / `PROOF.bend`) — 5 leis + 2 vetores,
      `--verdict` verde e **8/8 mutantes mortos** (`make mutantes`)
- [x] **BLAKE3 em Bend, chunk** (`nucleo/blake3.bend`) — compressão, encadeamento
      de até 16 blocos, flags START/END/ROOT; **8/8 vetores** batem (0, 1, 63,
      64, 100, 1023, 1024 bytes e "abc")
- [x] **Hexadecimal e endereço** (`enderecoDe`) — **21/21 endereços do corpus**
      recalculados pelo BLAKE3 em Bend (`tests/corpus.bend`)
- [x] **Portão de conteúdo** — recalcula o endereço do corpo e recusa o que não
      bate (`ConteudoForjado`) ou não existe (`ConteudoAusente`)
- [ ] BLAKE3 em árvore (mensagem > 1024 B)
- [x] **Juiz com registro de portões** (`Portao` tri-estado, curto-circuito) —
      decisão D aprovada; 11/11 testes preservados
- [x] **Portão de licença com resolução** (decisão B) — `reservado`, ou endereço
      que resolve e é espécie `licenca`; três motivos distintos; 16/16 testes
- [x] **Módulo `spec/`** — transcrição independente de R10/R11, com formulação
      diferente (contagem × cadeia) e **diferencial 10/10** contra o núcleo
- [ ] A lei universal `impl == spec` (exige indução sobre a contagem)
- [x] **Portão de tamanho da mídia** (R15) — `tamanho` declarado vs bytes reais
- [x] **Portão de reunião** (R12–R14) — ligado; válido passa, inválido dá
      `reuniao-quebrada` (3 testes). O motivo vazava do portão de conteúdo
      porque `comparaEndereco` era reusado entre eles
- [x] **BLAKE3 vendorizado** (bend-collections, MIT; prova passa no verificador rápido, o kernel Lean **não a alcança**) — 6,7× mais rápido que a implementação própria, que foi **apagada**
- [x] ~~BLAKE3 em árvore~~ — 4 vetores (2, 3, 5 e 64 chunks), todos batendo
- [x] **Escala**: 64 KiB de bytes em **5 s**, digest correto. Eram dois `def`
      fundos (`bytesGo`, `tamU`); o caminho por `String` ainda não escala (a
      Base é recursiva), então mídia usa `enderecoDeBytes`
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
