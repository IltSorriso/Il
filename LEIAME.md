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

## Uso

```bash
# verificar um acervo inteiro (o depósito é montado com TODOS os arquivos)
bend cli.bend corpus/*

# um objeto só
bend cli.bend corpus/blake3:80e9979a153677f0b5ca3e83772212c235eddac2a707d0a602476d1d65c28491

# o mesmo, pelo atalho
make verificar
```

Saída, para cada arquivo:

```
  arquivo   blake3:80e9979a…  (30 bytes)
  endereço  blake3:80e9979a…        ← recalculado dos bytes
  nome      ok                      ← o nome do arquivo BATE com o endereço
  veredito  (não é bolha — só o endereço)
```

O que cada linha diz:

| linha | o que verifica |
|---|---|
| `endereço` | o BLAKE3 dos bytes, calculado agora |
| `nome` | `ok` ou `DIVERGE` — se o nome do arquivo é o endereço dos bytes |
| `veredito` | `Ok`, `Erro: <motivo>`, ou "não é bolha" |

**Passe o acervo inteiro, não arquivo por arquivo.** O depósito é montado com
todos os arquivos de uma vez, então uma bolha que cita outra (um `conteudo`, uma
`licenca`, as `partes` de uma obra) só resolve se a citada também estiver na
lista. Verificar um arquivo isolado é o teste mais fraco possível.

Exemplo real, no corpus deste repositório:

```
bend cli.bend corpus/*      # 22 arquivos, 1,4 s

  22 nomes ok
  10 Ok · 9 não-bolha
   1 tamanho-divergente · 1 reuniao-quebrada · 1 prazo-invalido · 1 conteudo-ausente
```

Os quatro erros são **intencionais** no corpus: são os objetos quebrados de
propósito, cada um com um motivo diferente.

## Estado

Verificado por `make tudo` (97 testes, 11/11 mutantes, kernel verde) e por
`make bench`.

### Pronto e verificado contra dados reais

- [x] Especificação v3 (R1–R25, I1–I8) e registro de decisões com preço
- [x] **Parser canônico** (`nucleo/texto.bend`) — forma por reconstrução
- [x] **Juiz com seis portões** (`nucleo/juiz.bend`) — espécie, forma, conteúdo,
      reunião, prazo, licença; registro tri-estado com curto-circuito
- [x] **Acervo binário** — `Item.corpo` são bytes; mídia de 64 KiB julgada
- [x] **Leitura de disco** (`nucleo/arquivo.bend`, efeito C+JS) — os 22 objetos
      do corpus são abertos, hasheados e comparados com o nome do arquivo
- [x] **Juiz sobre o corpus real** (`tests/corpus-juiz.bend`) — 14 bolhas, com
      motivo certo para cada uma (inclusive `tamanho-divergente` e
      `reuniao-quebrada`, achados nos dados)
- [x] **BLAKE3** vendorizado do bend-collections (MIT, `nucleo/blake/`), com
      `TERCEIROS.md`; 22/22 endereços, inclusive a mídia
- [x] **Leis** 1, 6, 7, 8, 9, 10, 11, 12 + 2 vetores — `--verdict` verde
- [x] **11/11 mutantes** mortos (`make mutantes`)

### Aberto

| item | natureza | estado |
|---|---|---|
| **LEI 3, metade de completude** (`Ok ⇒ texto canônico`) | prova | **bloqueada**: o laço do parser ramifica em `Char.is_eq` de valor opaco, e não há caso sobre `Char` (~2²¹). Evidência em `docs/ESTRATEGIA-PROVA.md` |
| **R6 — NFC** | regra | texto com pontos que mudam sob normalização ganha endereço diferente com o mesmo significado |
| **R19/R20 — pacotes** | funcionalidade | a espécie existe na tabela; nada a julga |
| **R17/R18 — leitura parcial e recibo** | funcionalidade | o depósito não responde "tenho este pedaço" nem conta bytes lidos |
| **Interface** (CLI) | anel 3 | a única porta hoje é `bend tests/...`; falta um comando que verifique um diretório |
| **Lei universal `impl == spec` da licença** | prova | exige indução sobre a contagem (`spec/licenca.bend`) |
| **Desempenho** | engenharia | a conversão `List→Array` custa ~4× o hash em 256 KiB; medido em `docs/DESEMPENHO.md` |

Nenhum item acima é urgente para o uso do acervo. Os três primeiros são os que
mudam o que o projeto **é**: uma regra de interoperabilidade, uma funcionalidade
prometida, e uma porta de entrada.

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
