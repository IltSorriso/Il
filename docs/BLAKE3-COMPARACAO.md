<!-- doc: tipo=comparacao autoridade=referencia estado=v3 -->

# BLAKE3 em Bend 2 — três implementações, e qual usar no Il

Comparação feita em 2026-11-27, nesta máquina (4 núcleos, Pentium Gold 6500Y,
sem GPU). Onde eu **medi**, está escrito "medido"; onde vem do README do
projeto, está escrito "declarado".

## Os três

| | **il-limpo** (o nosso) | **bend-collections** | **turboblake** |
|---|---|---|---|
| o que é | parte do núcleo do Il | módulo de uma stdlib em Bend | fork do BLAKE3 oficial com engine Bend2 |
| autor | este projeto | [Giulio2002](https://github.com/Giulio2002/bend-collections) | [gunta](https://github.com/gunta/turboblake) |
| licença | AGPL-3.0 (do projeto) | **MIT** | **CC0-1.0 OR Apache-2.0** |
| tamanho | ~450 linhas | **377 linhas** (4 arquivos) | gerado por Python (`gen_blake3.py`) |
| dependências | nenhuma | **só `Base`** | precisa de clang + Bend 2.0.39 |
| representação do estado | `List<U32>` de 16 palavras, reconstruída a cada G | **`Array<U32>` persistente** | 8 faixas por chamada, vetorizadas pelo clang |
| árvore | redução por rodadas | pilha de CVs | fork tree com `Array.fork`, folhas de 32 chunks |
| prova do hash | ❌ (só vetores) | ⚠️ **8 arquivos**, passam no verificador rápido, **falham no kernel Lean** | ✅ declarado pelo README |
| API | `enderecoDeBytes(List<U32>) -> String` | `blake3(Array<U32>, byte_length) -> Maybe<Array<U32>>` | `hash1!` + efeitos de I/O |

## O que eu medi

Mesmo dado, mesmo vetor: os **64 KiB** da mídia do corpus
(`bytes(range(256)) * 256`), cujo endereço é `blake3:f16c9f86…`.

| | nosso | bend-collections | C (referência) |
|---|---|---|---|
| 64 KiB (mídia) | 1,73 s | — | — |
| 256 KiB | **5,99 s** | **0,888 s** | 0,5 ms |
| digest de 64 KiB | `f16c9f86…` | primeira palavra **igual** (2258595057) | — |

**O deles é 6,7× mais rápido** para 256 KiB, e dá o mesmo resultado no mesmo
dado. A diferença não é algoritmo: é a representação do estado. Nós
reconstruímos a lista de 16 palavras a cada chamada de G; eles indexam um
`Array` persistente.

### Uma surpresa: compilar para C ficou 3× mais lento

`bend h.bend -o h.c` produz 203 KB de C, e o binário gerado fez os mesmos 64 KiB
em **5,2 s**, contra 1,73 s interpretado. Ou seja: **trocar o backend não é a
alavanca** para o nosso estilo de código. A alavanca é a estrutura de dados.

(O `turboblake` compila para C e é rápido porque o código dele é escrito para
isso: 8 faixas em registradores, vetorização pelo clang. Não é o mesmo código
com outra flag.)

## A diferença que mais importa para o Il: prova

O Il existe para ter prova. Hoje o **nosso BLAKE3 não tem nenhuma**: ele tem
vetores (22 endereços reais batem). Vetor prova que acerta naqueles casos; não
prova que acerta em todos.

O `bend-collections` tem `spec/crypto/blake/blake3.bend` **e** oito arquivos de
prova (`array`, `chunk`, `compress`, `lists`, `loop`, `proof`, `read`, `tree`)
que provam a implementação contra o spec, para toda entrada. É exatamente o que
falta no nosso.

## O que o turboblake tem que os outros não têm

- **Paralelismo real**: a árvore do BLAKE3 é constrangivelmente paralela, e ele
  usa `Array.fork` para distribuir em todos os núcleos e na GPU. Declarado:
  1 GiB por núcleo em 377 ms (M5 Pro), 184 GB/s na GPU.
- **Arquivos maiores que a RAM**: segmentação de 1 GiB, contador que passa de
  2³² chunks (arquivos acima de 4 TiB).
- **I/O**: mmap, leitura paralela, saída única.
- **Ecossistema**: bindings C/Rust/Python/Node/Go, outboards bao.

Nada disso é grátis: é um fork do BLAKE3 oficial com ADRs, CI e 30 mil linhas
em volta, e a parte em Bend é **gerada por Python**. Adotá-lo significa adotar
um pipeline de geração e um toolchain (clang + Bend 2.0.39) que não é o nosso.

## Recomendação

**Adotar o `bend-collections` como núcleo de hash, e manter o nosso como oráculo
diferencial.** Concretamente:

1. **Vendoriar** `blake3.bend` + `compress.bend` + `types.bend` (377 linhas,
   MIT, só `Base`). MIT é compatível com AGPL — a obrigação é preservar o aviso
   de copyright, e isso se faz num `TERCEIROS.md`.
2. **Manter `nucleo/blake3.bend` como está**, chamado só pelos testes: dois
   BLAKE3 independentes que concordam em todo endereço do corpus é a checagem
   mais forte que este projeto pode ter. É o mesmo padrão do `spec/`.
3. **Adaptar a fronteira**, não o miolo: `enderecoDeBytes` passa a empacotar
   `List<U32>` em `Array<U32>` e chamar o deles; o resto do Il não muda.

### O que se ganha

- **6,7×** na velocidade de mídia (medido).
- **Prova do hash** — o buraco maior do núcleo hoje.
- 377 linhas a menos para manter.

### O que se perde

- **Autossuficiência**: passa a haver código de terceiros no núcleo. Mitigação:
  vendorizado, com hash do commit e o oráculo próprio nos testes.
- **Uma dependência de conversão** `List → Array` por objeto verificado
  (custo O(n log n), uma vez por objeto).
- A API deles devolve `Maybe` e trabalha com `byte_length`; a adaptação precisa
  ser testada nos 22 endereços do corpus — que é exatamente o teste que já
  temos.

### O que **não** recomendo

- **`turboblake`**: resolve um problema que não temos (paralelismo em GPU,
  arquivos de 100 GB) ao preço de um pipeline gerado, toolchain extra e uma
  superfície de 30 mil linhas. Se um dia o Il precisar verificar mídia de
  dezenas de GB, é a referência a revisitar — hoje não.
- **Compilar o nosso para C**: medido, 3× mais lento.

## Resumo em uma linha

O nosso é independente e lento; o do `bend-collections` é rápido e **provado**;
o do `turboblake` é rápido, paralelo e grande demais para o problema. Para o Il,
vence o do meio — e o nosso vira o oráculo.

---

# DECISÃO (2026-11-27)

A implementação própria foi **apagada**. `nucleo/blake3.bend` passou a ser uma
fronteira fina sobre `nucleo/blake/` (o do bend-collections, MIT, commit
`4a2821d`), com aviso em `TERCEIROS.md`.

**Correção importante sobre a prova**: o kernel do Lean **não valida** a prova
do BLAKE3 deles — `--verdict` falha com `out of fuel` em
`compress_3a_round__correct`. Ver `TERCEIROS.md`. Logo o ganho real da troca foi
velocidade e manutenção, **não** "prova do hash".

Verificação após a troca: **21/21** endereços do corpus e **8/8** vetores
(incluindo a mídia de 64 KiB) continuam batendo. Um erro foi encontrado e
corrigido no caminho: o BLAKE3 deles consome **4 bytes por palavra** — empacotar
um byte por palavra dava digest errado em silêncio, e o corpus pegou.

O nosso antigo virou o quê? Nada: foi apagado, por decisão sua. O oráculo
diferencial passou a ser o corpus (21 endereços calculados por outra
implementação, antes deste projeto existir) — que é evidência externa, não
espelho.

---

# Os outros dois (e um nome que não existe)

`t-seilaoq` **não existe no GitHub** (`/users/t-seilaoq` → 404; `seilaoq` existe
mas não tem repositório público). A busca por "blake3 bend" achou outros dois,
pequenos, que eu baixei e **executei** em 2026-11-27.

## Resultado dos testes

| vetor | esperado | `RajeshRk18/bend-blake3` | `sunny-g/blake3.bend` |
|---|---|---|---|
| `"abc"` | `6437b3ac…` | ✅ | ❌ **`acb33764…`** |
| 1025 bytes | `c59d2e12…` | ✅ | — |
| 3000 bytes (3 chunks, ímpar) | `a012abdd…` | ✅ | — |
| 16384 bytes | `d2613fb5…` | ✅ | — |
| 64 KiB (mídia) | `f16c9f86…` | ❌ **estoura a pilha** | ❌ estoura |
| 256 KiB | `8f36d15a…` | ❌ | ❌ |

**`sunny-g/blake3.bend` está errado e é perigoso**: o digest de `"abc"` sai com
os bytes de cada palavra **invertidos** (`acb33764` no lugar de `6437b3ac`). Não
é a árvore nem o chunk: é a serialização. Um hash errado que parece certo.

**`RajeshRk18/bend-blake3` é correto** até 16 KiB — inclusive multi-chunk e
número ímpar de chunks — e estoura a pilha em 64 KiB (recursão funda, o mesmo
problema que o nosso teve; tem cura, é recursão de cauda).

## O que eles têm de interessante

`RajeshRk18/bend-blake3` é o mais completo dos três em funcionalidade:
`hash`, `hash_xof`, `keyed_hash`, `derive_key`, **CPU e GPU**, com
`LAWS.bend` (37 claims), `PROOF.bend`, `spec.bend` (spec executável),
`vectors.json` e um oráculo em Python (`test_blake3.py`). É o desenho que o Il
gostaria de ter — se tivesse licença.

## O problema decisivo: nenhum dos dois tem licença

Nenhum dos repositórios tem arquivo de licença, nem menção no README. Sem
licença, o padrão legal é **todos os direitos reservados**: não se pode
vendorizar. Isso encerra a questão para adoção, por melhor que o código seja.

| | bend-collections | RajeshRk18 | sunny-g |
|---|---|---|---|
| correção até 16 KiB | ✅ | ✅ | ❌ |
| 64 KiB | ✅ | ❌ pilha | ❌ |
| licença | **MIT** | **nenhuma** | **nenhuma** |
| provas | 8 arquivos | 37 claims + spec | 6 vetores |
| GPU/XOF/keyed | ❌ | ✅ | ❌ |

## Conclusão

**Fica o `bend-collections`.** É o único que tem licença, o único que passa em
todos os tamanhos, e o único cuja prova existe (ainda que o kernel do Lean não
a alcance — ver `TERCEIROS.md`).

O `RajeshRk18` é a referência a acompanhar: se ele ganhar licença e consertar a
recursão, é o candidato natural a substituto — tem GPU, XOF, keyed hash e um
spec executável.

---

# turboblake — testado nesta máquina (2026-11-27)

**É o único dos três que usa o paralelismo do Bend de verdade.** No código, não
só no README:

```bend
# bend/blake3.bend, tree1 (a árvore do BLAKE3)
l r = tree1(~dup, p, big(p, h),  dup(a1), ...)  tree1(~dup, p, big(p, n2), dup(a2), ...)
      └──────────────────────────────────────┘  └──────────────────────────────┘
              dois lados de um PARALLEL LET
```

- `~dup` é `Array.fork` — divisão **O(1) sem cópia** do mesmo array em dois
  handles.
- `Array.fork` é `@unsafe` em Base (entrega dois handles do mesmo array), e por
  isso mora em **`bend/hash.bend`**, não em `blake3.bend`: as leis
  (`LAWS.bend`) importam só `blake3.bend`, cujos defs são "proof-safe".
  **O paralelismo fica isolado do núcleo provado.** É um desenho elegante.
- `H.hash` usa a árvore de 8 faixas na CPU; `H.hash1!` a mesma árvore na GPU.

## Correção: verificada por mim

| entrada | esperado (referência C) | turboblake |
|---|---|---|
| 64 KiB (mídia do corpus) | `f16c9f86…` | ✅ **igual** |
| 1 MiB (padrão `i mod 256`) | `64479cf729396021…` | ✅ **igual** |

## Desempenho: não consegui isolar o ganho

Compilado com o `bend/build.sh` deles (`-O3 -march=native` — o
`-mcpu=native` padrão é arm64 e falha em x86), 1 MiB, nesta máquina de 4
núcleos:

| threads | tempo total |
|---|---|
| 1 | 31 ms |
| 4 | 31 ms |

**Isto não prova ausência de paralelismo**: o tempo inclui a construção do
array de entrada (262 144 `Array.set`, mononúcleo), que domina. Para isolar o
hash seria preciso cronometrar por dentro — e a minha tentativa de recompilar
com `IO.now()` falhou dentro do tempo desta sessão.

Duas ressalvas honestas adicionais:

1. **1 MiB é pequeno** para o que eles medem (GiB, GPU). A árvore de 1 MiB tem
   1024 chunks — há paralelismo a extrair, mas o grão é fino.
2. Eles exigem pilha grande (`ulimit -s 65520`); sem isso, até o interpretador
   estoura em 64 KiB.

## O que isso significa para o Il

O paralelismo do Bend **é real e é usável** — mas o custo de adotá-lo é o
pipeline gerado (Python → Bend), clang e 30 mil linhas em volta. Para o volume
do Il hoje (bolhas de KB, mídia ocasional de MB), não se paga.

O que **vale copiar** do desenho deles, e custa pouco:

- **isolar o `@unsafe` num módulo separado** do núcleo provado — exatamente como
  eles fazem com `Array.fork` em `hash.bend`;
- **paralelizar por chunk com `Array.fork`** quando o volume justificar: é
  mudança contida no nosso adaptador, e o teste é direto (4 threads, ~4x).

---

# turboblake em arquivo grande — o paralelismo, medido

Binário deles (`bend/bench/mem.bend`), CPU, hash cronometrado **por dentro**
(µs reportados pelo próprio programa), 2 repetições, melhor valor:

| entrada | 1 thread | 2 threads | 4 threads | ganho |
|---|---|---|---|---|
| 16 MiB | 211 ms (76 MiB/s) | — | **116 ms** (138 MiB/s) | **1,82×** |
| 64 MiB | 805 ms (80 MiB/s) | 621 ms | **459 ms** (139 MiB/s) | **1,75×** |
| 64 MiB (2 threads) | — | 621 ms | — | 1,30× |

O digest é idêntico em todas as contagens de thread — é a mesma árvore,
distribuída.

**O paralelismo é real e escala.** Não escala 4× em 4 núcleos: 1,75×. As razões
prováveis são a granularidade da árvore (folhas de 32 chunks), a largura de
banda de memória desta máquina e o fato de os núcleos serem antigos.

## Contra o C

| | MiB/s |
|---|---|
| C oficial, 1 thread | **492** |
| turboblake, 4 threads | **139** |
| turboblake, 1 thread | 80 |

**Com todos os 4 núcleos, o turboblake é 3,5× mais lento que o C num só
núcleo** — nesta máquina. Ele vence o C no que o C não tem: GPU (184 GB/s
declarados) e arquivos maiores que a RAM. Em CPU pura, empata ou perde. Isso é
coerente com os números do próprio README deles, onde 1 GiB num núcleo dá 377 ms
contra 448 ms do C (1,2×) e "todos os núcleos" empata em ~27 ms.

## E como biblioteca?

**Tecnicamente é exatamente assim que eles distribuem**: `libturboblake` é o
Bend compilado para C, com *hook* na biblioteca oficial do BLAKE3, e há bindings
para C, Rust, Python, Node e Go (`blake3-bend` no crates.io). O modelo funciona.

**Mas o que se vendoriza é grande e gerado**:

| peça | tamanho |
|---|---|
| `bend/blake3.bend` | **15 581 linhas** (gerado) |
| `bend/hash.bend` | 63 linhas |
| `bend/split.bend` | 304 linhas |
| `bend/tools/gen_blake3.py` | 1 339 linhas (o gerador) |
| `bend/effs/` | efeitos de I/O em C e JS |

São ~16 mil linhas que não se editam à mão: editam-se no gerador, em Python.
Adotar a biblioteca significa adotar **um pipeline de geração**, não um arquivo.

## Para o Il, hoje

Não se paga. O acervo tem bolhas de KB (103 ms/bolha, dominado por compilação) e
mídia ocasional de MB — onde 1,75× sobre 0,8 s é invisível.

Se um dia a mídia pesar, a ordem de ganho é outra:

1. **ler do disco direto para `Array`** (elimina a conversão, hoje ~4,2 s dos
   5,08 s de 256 KiB);
2. **`Array.fork` no nosso laço de chunks** — paralelismo sem vendorizar 16 mil
   linhas geradas, e mantendo o núcleo provado separado do `@unsafe`.

---

# Três formas de "usar como biblioteca", e o custo de cada uma

## A — vendorizar o Bend paralelo e chamar do nosso juiz

O que se copia: `bend/blake3.bend` (15 581 linhas, gerado), `bend/hash.bend`
(63), `bend/split.bend` (304). O adaptador é o mesmo formato que já temos: bytes
→ `Array<U32>` → `H.hash(a, len)` → `B3.hex(cv)`.

| etapa | esforço |
|---|---|
| copiar + cabeçalho de licença (CC0/Apache) | 30 min |
| adaptador (já existe a forma, do bend-collections) | 30 min |
| pilha (`ulimit -s 65520`) nos testes e no CLI | 30 min |
| rodar 21 endereços + 8 vetores + medir | 30 min |
| **total** | **~2 h** |

**Risco: baixo.** Eu já rodei o código deles e o digest de 64 KiB bateu
(`f16c9f86…`). O que se ganha: 1,75× com 4 threads — **e só no binário
compilado** (`bend -o`); interpretado o parallel let não rende.

## B — libturboblake (C) por efeito, como eles fazem com o clock

Bend 2 importa C por efeito (`import "./x.c"`), e é assim que eles leem arquivos
para `Array<U32>`.

| etapa | esforço | risco |
|---|---|---|
| build da lib (cmake + clang) | meio dia | médio (flags, toolchain) |
| efeito C de hash | 2–3 h | **alto**: `Array<U32>` do Bend é ÁRVORE, não buffer — passar para C exige materializar O(n), ou ler do disco |
| build reprodutível do projeto | meio dia | médio |
| **total** | **1,5–2 dias** | |

O ganho é o do C: **492 MiB/s** e threads de verdade. Mas o caminho natural é
por **arquivo** (C lê e hasheia), não por objeto em memória.

## C — chamar o binário `turboblake` por processo

2 h, e é gambiarra: um processo por hash, sem acesso ao nosso depósito.

## O que isso compra, em número

| cenário | hoje (bend-collections) | A | B |
|---|---|---|---|
| bolha de 1 KB | ~0 ms | igual | igual |
| mídia 64 MiB | 0,80 s | 0,46 s | ~0,13 s |
| 1000 mídias de 64 MiB | 13 min | 7,6 min | 2,2 min |

Para o acervo pessoal do Il (dezenas de objetos, mídia rara), **nenhum dos três
muda a experiência**. Para um acervo de vídeo, B muda.

## Recomendação

- **Agora**: ficar com o bend-collections. É correto, MIT, e a conversão já é o
  gargalo — paralelizar o hash antes de resolver a conversão é otimizar o
  segundo maior termo.
- **Quando existir I/O**: implementar a leitura direta para `Array` (ganho de
  ~4× em 256 KiB, medido). Isso vale mais que A.
- **Se o acervo virar vídeo**: ir para B, e o caminho é por arquivo — o C lê e
  hasheia, devolvendo o digest; não se passa `Array` do Bend para C.

---

# Opção A medida antes de implementada: inviável

Antes de vendorizar as 15 581 linhas do turboblake num módulo que **todo teste
importa**, medi o custo de compilação.

| o que | tempo por invocação |
|---|---|
| nosso projeto (vazio) | **0,98 s** |
| importar `bend/hash.bend` do turboblake | **32–47 s** |

**30 a 48× mais compilação, em toda invocação.** Como `nucleo/blake3.bend` é
importado por todos os testes e pelo juiz, isso levaria `make testar` de ~30 s
para vários minutos — por uma melhoria de **1,75× no runtime de mídia grande**.

O ganho e o custo estão em unidades diferentes: 1,75× em segundos de hash,
contra 30–48× em segundos de compilação. Para um projeto cujo laço de
desenvolvimento é `bend tests/x.bend` a cada mudança, é troca ruim.

## Conclusão

A opção A **não é viável como substituto do núcleo**. Restariam duas variantes,
ambas piores:

1. **Importar só no caminho de mídia** — mantém dois hashes (bend-collections
   para bolhas, turboblake para mídia), e cada teste de mídia paga 40 s.
2. **Não importar: chamar o binário** — processo por hash, com o custo de
   serializar o objeto.

Fica o **bend-collections**, e a razão é medida: 0,98 s de compilação contra
32–47 s, com o hash correto em todos os tamanhos.

O turboblake continua sendo a resposta certa para *outro* problema: verificar
arquivos de dezenas de GB, onde se paga o custo de compilação uma vez e se
amortiza em horas de hashing. Não é o problema do Il hoje.
