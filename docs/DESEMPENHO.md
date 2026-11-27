<!-- doc: tipo=medicao autoridade=referencia estado=v3 -->

# DESEMPENHO — onde o Il gasta tempo, RAM e (por ora) nada de disco

Medição de 2026-11-27, máquina de 4 núcleos / 3,7 GiB (Pentium Gold 6500Y,
sem SHA-NI). Reproduza com `make bench`.

## Método

Cada caso roda **3 vezes** e vale o **mínimo** (o ruído desta máquina é grande).
Duas bases separam o custo que não é do programa:

- `vazio.bend` (só `Base`) → **1,43 s**, 107 MB: é o preço de **uma invocação**
  do `bend` (compilar + subir), não do Il.
- `so-importa.bend` (importa o núcleo, não faz nada) → **1,50 s**, 109 MB.

O "líquido" da tabela é `total − 1,50 s`.

## Números

| caso | total | líquido | pico RSS | KB/s |
|---|---|---|---|---|
| vazio (só Base) | 1,43 s | — | 107 MB | — |
| núcleo importado, sem hash | 1,50 s | — | 109 MB | — |
| hash 1 KiB | 1,93 s | 0,43 s | 118 MB | (2) |
| hash 4 KiB | 1,82 s | 0,33 s | 120 MB | (12) |
| hash 16 KiB | 2,20 s | 0,70 s | 138 MB | 23 |
| hash 64 KiB | 3,23 s | 1,73 s | 139 MB | 37 |
| hash 256 KiB | 7,49 s | 5,99 s | 166 MB | 43 |
| juiz: 14 bolhas do corpus | 2,95 s | 1,46 s | 166 MB | — |

Abaixo de 16 KiB a medida é dominada pelo ruído e pelo custo fixo: 1 KiB saiu
*mais lento* que 4 KiB. Só a partir de 16 KiB a curva é confiável.

Referência externa: o BLAKE3 em C faz os mesmos 256 KiB em **0,5 ms**
(492 MB/s). O nosso faz em 5,99 s. Razão: **≈ 11 000×**.

## Onde está o gargalo

### 1. CPU no hash — o muro dos dados grandes

Ajuste linear de 16 KiB a 256 KiB: **≈ 45 KB/s**. Extrapolando:

| tamanho | tempo |
|---|---|
| 1 MiB | ≈ 23 s |
| 100 MB | ≈ 37 min |
| 1 GB | ≈ 6 h |
| 10 GB | ≈ 2,6 dias |

O custo está todo na **camada de compressão**: 16 blocos × 7 rodadas × 8 G por
chunk. Cada G faz ~8 `setNth` (reconstrói a lista de 16 palavras) e ~12 `nthK`
(percorre a lista). São ~300 operações de lista por G, ~230 mil G para 256 KiB.
Não é o BLAKE3 que é caro: é a **representação do estado em lista**.

### 2. RAM no hash — pior que a CPU

O pico sobe de 109 MB (núcleo importado) para **166 MB** com 256 KiB de entrada:
**+57 MB para 256 KiB de dados**, ≈ 230× o tamanho da entrada. Se for linear,
10 GB pediriam ~2,3 TB — o que estoura muito antes da CPU.

Suspeita: cada chunk gera cópias (`takeU`/`dropU`/`pedacos`/`cvsDe`) e o estado
de 16 palavras é reconstruído a cada `setNth`, sem reuso. A medir com `Array`.

### 3. Custo fixo por invocação — o muro dos objetos pequenos

**1,5 s e ~107 MB por invocação**, faça o programa o que fizer. Para um acervo
de bolhas pequenas, isso dominaria tudo: 22 objetos × 1,5 s = 33 s só de
compilação.

Já resolvido na prática: o juiz roda as **14 bolhas em uma invocação** e gasta
**104 ms por bolha**. Para objetos pequenos, **lote, não processo por objeto**.

### 4. Disco — hoje não existe

Não há leitura de arquivo em lugar nenhum: o depósito é montado com literais no
teste. Quando existir, será o **menos** relevante dos quatro: ler 10 GB a
500 MB/s custa 20 s, contra 2,6 dias de hash.

## Ranking dos gargalos

| # | Gargalo | Dói em | Situação |
|---|---|---|---|
| 1 | CPU do hash (45 KB/s) | mídia > 1 MB | estrutural: estado em lista |
| 2 | RAM do hash (~230×) | mídia > 100 MB | estrutural: cópias por chunk |
| 3 | Custo fixo 1,5 s / 107 MB | objetos pequenos | **mitigado por lote** |
| 4 | Disco | nada hoje | inexistente |

## O que fazer com isso

- **Acervo de bolhas**: já está bom. Lote de 104 ms/bolha é aceitável.
- **Mídia**: a árvore é *constrangivelmente paralela* — cada chunk é
  independente. Dividir os chunks entre os 4 núcleos dá 4× sem tocar no código
  do hash. É o ganho mais barato disponível.
- **Antes de paralelizar**: trocar a lista de 16 palavras por `Array<U32>` com
  escrita no lugar. Se o `Array` do Bend for O(1), é aí que está a ordem de
  grandeza — e corta CPU e RAM juntos.

## O que re-medir a cada mudança

1. `make bench` — a tabela acima.
2. Se o número de 16 KiB **subir**, houve regressão de constante.
3. Se o pico de RSS crescer mais que ~230× a entrada, houve regressão de cópia.
