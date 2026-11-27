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
