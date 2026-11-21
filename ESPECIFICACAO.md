<!-- doc: tipo=contrato autoridade=normativa estado=v3 -->

# IL — ESPECIFICAÇÃO v3

> **Estatuto.** Este documento **substitui** a linhagem anterior (v1 em Lean, v2
> em migração) e não precisa ser compatível com ela. Foi escrito de zero,
> assumindo BLAKE3 e mídia em escala desde a primeira linha. Onde ele divergir
> de [`../il-reprojeto/`](../il-reprojeto/), **este vale** — e a divergência é
> intencional, não dívida.

Convenções: **R** = regra verificável · **I** = invariante · **F** = fora de escopo.

---

## 1. Por que do zero

Três heranças **não** valem a pena carregar:

| Herança | Por que sai |
|---|---|
| **Endereço nu + algoritmo por depósito** | Com mais de um algoritmo no mundo, `00de…` não diz o que é. A v2 precisou inventar "sem prefixo = sha256" e um mapa de aliases — remendo de compatibilidade, não desenho. |
| **Espécie como dado** | Criou o paradoxo do *leitor*: `campo`, `especie`, `caminho` e `vocabulario` não podiam ser bolhas, porque são o que lê bolhas. Uma exceção estrutural que ninguém consegue provar bonita. |
| **Erro como string** | `reprovado("o prazo não é…")` não se enumera, não se prova, não se traduz. Um sistema que promete verificação não pode devolver prosa. |

E duas heranças **valem**, e ficam: **endereço é conteúdo** e **licença é
estrutural**. São a razão de o projeto existir; o resto era implementação.

---

## 2. Primitivas

| Termo | Definição |
|---|---|
| **Bytes** | sequência de octetos. É a verdade do acervo. |
| **Endereço** | `blake3:` + 64 hex **minúsculos** — o digest de 256 bits dos bytes. |
| **Depósito** | mapa `endereço → bytes`. Não é diretório: é o conjunto. |
| **Bolha** | texto **canônico** que declara campos. É um objeto como qualquer outro: tem endereço. |
| **Veredito** | `Ok` ou `Erro{Motivo}` — sempre um dos dois, nunca os dois, nunca nenhum. |

**R1 — Endereçamento.** Todo endereço é `blake3:<hex>`, com 64 dígitos hex
minúsculos. **Não existe endereço sem algoritmo.** Não existe forma legada.
Maiúscula é erro de forma, não estilo.

**R2 — Endereço é conteúdo.** O endereço de um objeto é o digest dos seus bytes.
Dois depósitos com o mesmo objeto têm o mesmo endereço; dois objetos diferentes
têm endereços diferentes (colisão é a hipótese que o sistema assume improvável).

**R3 — Nada derivado é fonte.** Índices, listas de nomes, caches e catálogos são
**calculados a cada uso**. Só bytes no depósito são fonte.

---

## 3. Forma canônica

Uma bolha é texto de pares `chave: valor`, um por linha.

```text
tipo: anotacao
conteudo: blake3:52e787ef…
licenca: reservado
```

**R4 — Forma canônica.** Um texto é canônico quando, e só quando:

1. a primeira linha é `tipo: <espécie da tabela fechada>`;
2. aparecem **exatamente** os campos que a espécie declara — nem um a mais, nem
   um a menos;
3. os campos estão na **ordem declarada** pela espécie (não alfabética);
4. a sintaxe é `chave: valor` — um espaço após os dois-pontos, sem sobras;
5. termina com **um** `\n`; não há linha vazia no meio.

**R5 — Determinismo.** Dois textos canônicos com os mesmos campos são o mesmo
texto, logo o mesmo endereço. **Não há duas grafias da mesma bolha.**

**R6 — Texto canônico (Unicode).** O texto de uma bolha não contém pontos de
código que mudem sob NFC. A mão normaliza na entrada; o juiz **recusa** o que
escapou. O juiz não normaliza: ele decide.

> A bolha é texto porque **bolha se lê**. Um manifesto binário seria mais rápido
> e menos auditável; a troca não vale para o que existe para ser lido por gente.

---

## 4. Espécies — tabela fechada

**R7 — A tabela é código, não dado.** As espécies de uma versão do juiz são um
conjunto **fechado**, declarado no próprio juiz. Acrescentar espécie é publicar
uma **versão nova** do juiz — não editar um objeto do acervo.

> Isto resolve o paradoxo da v2: não há "espécies que não podem ser bolha",
> porque não há espécie que seja dado. O vocabulário é do programa; o conteúdo é
> do acervo.

### 4.1 Espécies de v3.0

| Espécie | Campos (nesta ordem) | Papel |
|---|---|---|
| `licenca` | `tipo, catalogo, nome, sigilo` | aponta para catálogo real (CC/SPDX) |
| `anotacao` | `tipo, conteudo, licenca` | texto curto ou referência |
| `midia` | `tipo, conteudo, mime, tamanho, licenca` | vídeo, áudio, imagem, PDF |
| `texto` | `tipo, conteudo, licenca` | obra textual longa |
| `secao` | `tipo, numero, papel, texto, licenca` | parte numerada de uma obra |
| `obra` | `tipo, titulo, autor, letra, partes, licenca` | texto composto de seções |
| `pacote` | `tipo, nome, partes, empacotado, licenca` | projeto, empacotado ou não |
| `declaracao` | `tipo, ramo, prazo, texto, licenca` | afirmação datada |
| `agente` | `tipo, nome, papel, contexto, licenca` | janela de contexto |

**R8 — Toda espécie é julgável.** Não há espécie de "leitor". Se está na tabela,
tem portão. (Na v2, `agente` — a janela de contexto — não era verificada; aqui é.)

**R9 — `licenca` é a base.** É a **única** espécie sem campo `licenca`: licenciar
a licença levaria a regressão infinita. Ela declara `catalogo` (CC, SPDX) e
`sigilo` (`publico`, `terceiro`, `privado`).

---

## 5. Licença

**R10 — Toda bolha declara licença.** O valor é `reservado` ou o endereço de uma
bolha `licenca`.

**R11 — Referência tem de resolver.** Se é endereço, então: existe no depósito;
os bytes batem; e o objeto apontado é de espécie `licenca`.

O sistema **nunca redige termos jurídicos**: aponta para catálogos reais. Não há
documento de prosa para divergir da verdade.

---

## 6. Composição — só para texto

**R12 — Reunião.** Uma espécie pode declarar `partes`: a lista ordenada de
endereços que compõem a obra. O campo `letra` (ou equivalente) é o endereço do
texto inteiro, que é a **concatenação, na ordem, das contribuições** das partes.

**R13 — Conservação.** Reunir não perde nem inventa parte: se uma parte faltar, a
reunião **falha**; não se verifica um prefixo.

**R14 — A reunião é de texto.** Mídia **não** passa por aqui (§7): um vídeo é um
objeto só, e a sua integridade não depende de lista de pedaços. Na v2 foi preciso
inventar uma "reunião por endereços" só porque o sha256 não dá árvore; o BLAKE3
torna isso desnecessário.

---

## 7. Mídia — folha grande com árvore própria

**R15 — Mídia é um objeto.** Um vídeo de 10 GB é **um** objeto: `blake3(bytes)`,
com `mime` e `tamanho` declarados na bolha `midia` que o referencia.

**R16 — A árvore é interna e não muda o endereço.** O BLAKE3 divide a entrada em
blocos e constrói uma árvore; o digest público é a **raiz**. O depósito pode
guardar a mídia em pedaços, mas o endereço continua sendo o do arquivo inteiro —
logo, "endereço é conteúdo" (R2) vale sem exceção.

> É a diferença decisiva em relação ao sha256: lá, para verificar um pedaço sem
> re-hashear tudo, era preciso **inventar um manifesto** — um objeto a mais, com
> endereço próprio, e uma segunda noção de identidade. Aqui a árvore já existe.

**R17 — Prova de pedaço é leitura, não identidade.** O depósito pode responder
"este pedaço pertence ao objeto X" com uma prova de caminho na árvore. Isso é uma
operação de **leitura**, não um portão do veredito: o veredito continua sendo
sobre a bolha.

**R18 — O recibo diz quantos bytes foram lidos.** Toda operação que verifica
mídia reporta o custo real. Verificar um segundo de vídeo **não pode** custar o
vídeo inteiro sem que o recibo diga isso.

---

## 8. Pacotes

**R19 — Projeto não empacotado é o padrão.** Um `pacote` lista pares
`caminho → endereço`. Cada arquivo é um objeto; deduplicação entre versões é
consequência, não recurso.

**R20 — Empacotado declara a perda.** Um `.tar`/`.zip` é **um** objeto grande:
perde dedup entre versões e leitura parcial. É permitido, mas `empacotado: sim`
é obrigatório e o recibo **diz** o que se perdeu.

---

## 9. Veredito e erros

**R21 — O veredito é total.** `verifica` devolve `Ok` ou `Erro{Motivo}`, para
qualquer entrada. Não há exceção, não há caminho parcial, não há string solta.

```python
type Motivo is Data:
  Forma{}                # fora da forma canônica
  EspecieDesconhecida{}  # tipo fora da tabela fechada
  ConteudoAusente{}      # o objeto citado não existe
  ConteudoForjado{}      # existe, mas os bytes não batem o endereço
  ReuniaoQuebrada{}      # as partes não compõem o todo
  PrazoInvalido{}        # data fora de AAAA-MM-DD ou mês/dia impossível
  LicencaAusente{}       # nem reservado, nem endereço
  LicencaNaoResolve{}    # endereço de licença inexistente ou forjado
  LicencaNaoECatalogo{}  # resolve, mas não é espécie licenca
```

**R22 — A ordem dos portões é normativa.** O motivo devolvido é o do primeiro
que falha: forma → espécie → conteúdo → reunião → prazo → licença.

**R23 — `Ok` é som.** Se o juiz diz `Ok`, então o texto está na forma canônica e
o manifesto satisfaz todos os portões. É o teorema que o projeto deve provar, não
apenas testar.

---

## 10. Invariantes

| # | Invariante |
|---|---|
| **I1** | Todo objeto do depósito é endereçado corretamente (recalcular sempre). |
| **I2** | `Ok` ⇒ forma canônica ∧ todos os portões (R23). |
| **I3** | Mesma informação canônica ⇒ mesmo endereço (R5). |
| **I4** | Nenhuma bolha existe sem licença, exceto `licenca` (R9, R10). |
| **I5** | Nada entra no depósito sem passar pelo verificar. |
| **I6** | Nenhuma interface (CLI, UI, servidor) decide: todas leem. |
| **I7** | Toda prova roda na máquina de quem clona, sem rede. |
| **I8** | Todo veredito negativo nomeia um `Motivo` da tabela (R21). |

---

## 11. Leis e provas

O núcleo é **Bend 2 puro**, sem IO e sem foreign. As leis ficam em `LAWS.bend`,
as provas em `PROOF.bend`, e o portão é `bend PROOF.bend --verdict`.

**As leis que valem a pena** (poucas, e cada uma capaz de falhar):

| Lei | O que afirma | Por que importa |
|---|---|---|
| `veredito_total` | todo `Motivo` é alcançável e nenhum veredito é ambíguo | R21 |
| `canonico_unico` | serializar o mesmo mapa dá o mesmo texto | R5 |
| `reuniao_conserva` | a reunião não perde nem inventa parte | R13 |
| `licenca_obrigatoria` | `Ok` ⇒ a bolha tem licença válida | I4 |
| `erro_nomeado` | nenhuma falha escapa da tabela | I8 |

> **Regra de higiene:** lei que não pode falhar é comentário. Toda lei nova passa
> pelo teste de mutação (`make mutantes`) antes de contar como cobertura.

---

## 12. Referência e paridade

**R24 — Há uma implementação de referência, e ela é legível.** `ref/` em Python,
poucas centenas de linhas, escrita a partir **desta especificação** e não do
núcleo. Ela é lenta de propósito: existe para ser lida e para responder "o que a
spec diz?".

**R25 — Paridade diferencial.** O núcleo em Bend e a referência devem dar o mesmo
veredito, com o mesmo `Motivo`, sobre o corpus inteiro. Divergência é bug — de um
dos dois.

> **Por que não Lean.** O Lean deu teoremas reais (e a v2 os usou bem), mas custa
> 3,2 s de inicialização, e a Base dele mudou por baixo das provas alheias (o
> bend-sha256 provou isso). Para um acervo de mídia, o que se quer é uma
> referência **pequena e auditável**, não uma torre de táticas. A força de prova
> que se perde é real; a fragilidade que se evita também.

---

## 13. Fora de escopo

- **F1** — Termos jurídicos: o Il referencia catálogos, não redige licenças.
- **F2** — Juízo sobre o conteúdo: o juiz prova a forma; a pessoa confirma a verdade.
- **F3** — Federação: um depósito é local nesta fase.
- **F4** — Compatibilidade com v1/v2: **não há**. Endereços antigos não são
  traduzíveis — teriam outro algoritmo. Quem quiser o acervo antigo usa o juiz
  antigo, que continua existindo.

---

## 14. Critérios de aceitação

1. Um objeto de 10 GB é **referenciado** por um endereço de 32 bytes e
   **verificado por pedaço** em < 5 ms, com o custo declarado no recibo.
2. Editar 1 byte de um vídeo re-guarda **≤ 1 pedaço**.
3. Um projeto não empacotado deduplica entre duas versões: só o que mudou entra.
4. `ref/` e `nucleo/` concordam em **100%** do corpus, incluindo o `Motivo`.
5. As 5 leis de §11 passam, e **todas** morrem sob mutação.
6. Um terceiro verifica o acervo em < 5 min seguindo só o `LEIAME.md`.
