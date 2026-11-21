<!-- doc: tipo=contrato autoridade=historico estado=v3 -->

# DECISÕES — por que o v3 é assim

Registro das escolhas que moldaram a especificação. Cada uma tem a alternativa
que foi considerada e o preço que se paga. Decisão sem preço declarado é
propaganda.

---

## D1 — Recomeçar do zero, sem compatibilidade

**Contexto.** A v2 era uma migração: manter endereços sha256, aceitar legado,
publicar mapa de aliases, conviver com dois verificadores.

**Decisão.** A v3 **não é compatível**. Endereços antigos não são traduzíveis —
teriam outro algoritmo.

**Alternativa descartada.** Migrar com alias (v2). Funciona, mas carrega para
sempre: regra "sem prefixo = sha256", mapa de aliases, dois verificadores vivos,
e a pergunta "qual algoritmo é este endereço?" em cada leitura.

**Preço.** O acervo antigo não é herdado. Ele continua verificável **pelo juiz
antigo**, que continua existindo em `../il-reprojeto/`. Nada se perde; só não se
mistura.

---

## D2 — BLAKE3-256, endereço sempre com algoritmo

**Contexto.** sha256 era o único algoritmo; endereço nu funcionava.

**Decisão.** `blake3:<64 hex>`, sempre. Sem forma legada, sem prefixo opcional.

**Por quê.** (a) 2–3× mais rápido que sha256 em Bend escalar, 6,8× em C com AVX2
(medido); (b) **a árvore é interna ao algoritmo** — é isso que permite verificar
um pedaço sem re-hashear o arquivo (D3); (c) 256 bits de saída.

**Alternativas descartadas.** BLAKE2b (2,2×, sem árvore); sha256 + manifesto
(obriga um objeto a mais para cada arquivo grande); xxHash (não é resistente a
colisão — serve para índice, não para identidade).

**Preço.** Endereço 7 caracteres maior; e a v3 depende de um algoritmo mais jovem
que o sha256 (BLAKE3 é de 2020, mas já passou por criptoanálise extensa).

---

## D3 — Mídia é folha com árvore interna, não manifesto

**Contexto.** Com sha256, verificar 1 segundo de um vídeo de 10 GB custava 10 GB.
A v2 resolveu com um **manifesto** de pedaços: um objeto extra por arquivo, com
endereço próprio, e uma segunda noção de identidade ("o endereço do arquivo é o
endereço do manifesto").

**Decisão.** Na v3, mídia é **um objeto**: `blake3(bytes)` do arquivo inteiro. O
depósito guarda em pedaços; a árvore é interna; a prova de pedaço é operação de
**leitura**, não de identidade (R16, R17).

**Por quê.** Mantém a frase fundadora intacta — **endereço é conteúdo** — sem
exceção. Com manifesto, o endereço de um vídeo passaria a ser o hash de uma
*lista*, e "o arquivo" deixaria de ter endereço. É exatamente o tipo de limitação
herdada que se queria evitar.

**Preço.** Implementar BLAKE3 com árvore em Bend é mais trabalho que um manifesto
ingênuo. E a prova de pedaço exige protocolo (caminho na árvore), não só uma
consulta a uma lista.

---

## D4 — Espécies são código, não dado

**Contexto.** A v1/v2 fizeram espécie ser **dado** no depósito, para crescer sem
tocar em prova. O resultado foi o paradoxo do leitor: `campo`, `especie`,
`caminho` e `vocabulario` não podiam ser bolhas julgáveis, porque são o que lê
bolhas. Uma exceção que ninguém prova.

**Decisão.** A tabela de espécies é **fechada e compilada** (R7). Crescer é
publicar uma versão nova do juiz.

**Preço.** Perde-se o "acrescentar uma linha de dado e pronto". Ganha-se: toda
espécie é julgável (R8), não há exceção estrutural, e o vocabulário pode ser
provado em vez de interpretado.

**Alternativa futura.** Uma v3.1 pode reintroduzir vocabulário como dado — mas
com o leitor definido **fora** do acervo, num bootstrap explícito, e não como
quatro espécies de segunda classe.

---

## D5 — Erro é tipo, não string

**Contexto.** A v1 devolvia `reprovado: String` com a mensagem em português.

**Decisão.** `Erro{Motivo}`, com `Motivo` sendo um enum fechado (R21).

**Por quê.** String não se enumera, não se prova, não se traduz sem quebrar
testes. Com enum: o verificador sabe **todas** as falhas possíveis (I8), a UI
traduz sem tocar no núcleo, e a lei `erro_nomeado` passa a ser demonstrável.

**Preço.** Menos poesia nas mensagens. A prosa vai para a camada de apresentação,
onde pertence.

---

## D6 — Referência em Python, não oráculo Lean

**Contexto.** A v2 usou o juiz Lean como oráculo de paridade. Deu teoremas reais,
mas: 3,2 s de inicialização, e a Base do Lean mudou por baixo (o `bend-sha256`
teve as provas quebradas por `Nat.mod.fin`).

**Decisão.** `ref/` em Python, poucas centenas de linhas, escrita a partir da
especificação, lenta de propósito (R24). Paridade diferencial contra o núcleo
Bend (R25). As provas ficam nas **leis** do núcleo, não numa torre externa.

**Preço.** A força de prova cai: não há `verifica_sound` demonstrado em Lean.
Ganha-se auditabilidade (uma referência que se lê numa sentada) e independência
de toolchain (Python roda em qualquer lugar; o Lean não).

**Honestidade.** Isto é uma troca consciente de **garantia** por **simplicidade**.
Quem quiser a garantia forte pode portar a lei para Lean depois — a especificação
não muda.

---

## D7 — Manifesto continua texto

**Contexto.** BLAKE3 e mídia empurram para formatos binários. O manifesto poderia
ser CBOR/Protobuf: menor, mais rápido de parsear.

**Decisão.** Manifesto é **texto canônico** `chave: valor`.

**Por quê.** Bolha se lê. Um acervo cuja estrutura só um programa entende é
exatamente o tipo de dependência de porteiro que o projeto combate. O custo é
0,007% do tamanho de uma mídia típica.

**Preço.** Parsear texto em Bend é lento (strings são listas ligadas) — por isso
o parser do núcleo opera sobre `Array<U32>` e é o ponto mais quente a otimizar.

---

## D8 — Reunião só para texto

**Contexto.** A v2 precisou de duas reuniões: por bytes (texto) e por endereços
(mídia), porque o sha256 não dava árvore.

**Decisão.** Reunião (R12–R14) vale **só** para composições de texto. Mídia não
passa por ela: é um objeto só.

**Por quê.** Uma regra, um caso. A segunda reunião da v2 era remendo de algoritmo
— some com D3.

**Preço.** Se um dia houver mídia *composta* (um vídeo montado de clipes), ela
precisará de uma regra própria. Fica registrado como o primeiro candidato a
extensão da v3.1.

---

## Resumo do que se ganha e do que se paga

| Ganha | Paga |
|---|---|
| Endereço auto-descritivo, sem legado | Quebra total com v1/v2 |
| Mídia verificável por pedaço, sem objeto extra | Implementar árvore BLAKE3 em Bend |
| Toda espécie julgável, sem exceção | Crescer exige versão nova do juiz |
| Erros enumeráveis e prováveis | Menos prosa nas mensagens |
| Referência legível, sem toolchain pesado | Menos força de prova que Lean |
| Duas reuniões viram uma | Composição de mídia fica para depois |
