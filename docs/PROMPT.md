<!-- doc: tipo=contrato autoridade=referencia estado=v3 -->

# PROMPT — como pedir este projeto

Um prompt que descreve **a arquitetura do Il v3** de forma suficiente para outra
pessoa — ou outro agente — começar do zero sem repetir os erros deste. Escrito
para ser copiado inteiro.

---

## O prompt

> Construa o **Il v3**, um sistema de acervo pessoal com endereçamento por
> conteúdo, em **Bend 2** (não em outra linguagem, e sem segunda implementação).
>
> **O produto.** Um acervo é um conjunto de objetos; o endereço de um objeto é
> `blake3:<64 hex>` do seu conteúdo. Alguns objetos são **bolhas**: textos
> canônicos de pares `chave: valor` que declaram campos. Toda bolha declara
> **licença** — `reservado` ou o endereço de uma bolha de espécie `licenca` que
> aponta para um catálogo real (CC, SPDX). O sistema nunca redige termo jurídico.
>
> **A arquitetura, em três pastas.**
> - `spec/` — transcrição independente das regras, escrita a partir da
>   especificação e **sem importar `nucleo/`**. Formulação diferente da do
>   núcleo, de propósito: duas cópias concordariam sempre.
> - `nucleo/` — a implementação: `texto.bend` (parser canônico),
>   `deposito.bend` (endereço + tipo + corpo), `blake3.bend` (hash),
>   `juiz.bend` (o veredito).
> - `tests/` — testes escritos em Bend, um por comportamento, comparando strings.
>
> **O juiz não devolve veredito direto: devolve um REGISTRO de portões.**
>
> ```bend
> type Portao is Data:
>   Passou{}
>   Falhou{motivo: Motivo}
>   NaoAvaliado{}
>
> type Portoes is Data:
>   P{especie: Portao, forma: Portao, conteudo: Portao,
>     reuniao: Portao, prazo: Portao, licenca: Portao}
> ```
>
> O juiz **para no primeiro portão que falha** (os seguintes ficam
> `NaoAvaliado`) e o resultado carrega o que foi avaliado. `passou` ignora
> `NaoAvaliado`; `motivo` devolve o primeiro `Falhou`, na ordem R22.
> `Ok` significa "nada falhou no que foi avaliado" — não "tudo foi verificado".
> Essa distinção fica no tipo, não no comentário.
>
> **Os seis portões, nesta ordem:** espécie (tipo conhecido) → forma (canônica)
> → conteúdo (recalcular o endereço do corpo e comparar) → reunião (o todo é a
> concatenação das contribuições das partes, na ordem) → prazo (AAAA-MM-DD) →
> licença (resolvida no depósito). Cada falha tem um `Motivo` próprio; nada de
> string solta.
>
> **Forma canônica por RECONSTRUÇÃO.** Não percorra linhas e chaves em
> paralelo: serialize os campos na ordem da espécie e compare com o texto
> original. Se faltar campo, o valor vira um marcador que nunca casa.
>
> **Tabela de espécies FECHADA e compilada**, com uma coluna dizendo qual campo
> carrega o conteúdo (`""` = nenhum). Crescer é versão nova do juiz.
>
> **`LAWS.bend` e `PROOF.bend` na raiz.** As leis são do humano; as provas, da
> IA. `bend PROOF.bend` é o portão; `--verdict` recheca com o kernel em Lean.
> Toda lei precisa de um mutante que a mate.
>
> **Bend 2 tem seis regras que decidem o desenho** — siga-as desde a primeira
> linha, ou vai reescrever:
> 1. `match` não inspeciona valor computado → o valor vira **parâmetro** de um
>    `passo` que casa nele.
> 2. Recursão mútua é proibida → **máquina de estado**: passo puro devolve o
>    próximo estado; só o laço recursa.
> 3. Laço com estado reconstruído não termina para o checador → **combustível**:
>    um `Nat` decrescente na primeira posição.
> 4. `+x` exige `Data`; `List<Char>` é afim → use `List<&2, Char>` quando
>    precisar reusar. `Maybe<T>` é `Type` e **não** pode entrar em tipo `Data`.
> 5. `+` vai no **pattern** (`case Con{+h, t}:`), não no parâmetro.
> 6. `def` só chama o que está **acima**: escreva as cadeias de baixo para cima.
>
> **Aceitação.** O hash reproduz endereços reais calculados por outra
> implementação (vetores em `tests/`); os testes passam; `bend PROOF.bend` e
> `--verdict` verdes; e um objeto inválido é recusado com o `Motivo` certo.
>
> **Não faça:** juiz em cadeia de continuações (CPS) — foi o erro da primeira
> versão, porque provar sobre ela é caro; segunda implementação para "comparar";
> pattern de 10 níveis (o parser não gosta); acumulador de máquina de estado
> **substituído** em vez de somado (foi um bug real, silencioso).

---

## Por que este prompt funciona

Ele carrega as decisões que custaram tempo, não só o objetivo:

| Trecho | Evita |
|---|---|
| "registro de portões" | o CPS, que torna as leis inexprimíveis |
| "reconstrução" | a comparação linha-a-linha, frágil em Bend |
| as seis regras | ~20 iterações de compilação por erro |
| "sem importar `nucleo/`" | o spec virar eco da implementação |
| "acumulador somado" | o bug que reprovava obra válida |
| "não faça: segunda implementação" | a divergência silenciosa |

O que ele **não** resolve: as provas difíceis (LEI 2 e LEI 3 continuam sendo
trabalho de pesquisa) e a escala (mídia real exige `Array<U32>`).
