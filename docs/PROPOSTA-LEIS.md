<!-- doc: tipo=contrato autoridade=proposta estado=proposta -->

# PROPOSTA DE LEIS — o que o Il deve garantir, escrito antes do código

> **Estatuto.** Isto é uma **proposta para ratificação**, não lei. Enquanto você
> não aceitar (ou reescrever), nada aqui entra em `LAWS.bend`. Pelo método do
> Bend, a lei é do humano; se eu escrevesse e provasse sozinho, voltaria a
> escrever a lei que já sei provar — que é exatamente o erro que esta proposta
> tenta corrigir.

---

## 1. O que muda na prática

O ciclo passa a ser:

```
lei (você aceita) → código + prova (eu) → portão verde → commit
```

Consequência imediata: **a lei pode forçar redesenho.** Hoje o juiz devolve o
veredito numa cadeia de continuações (CPS), porque foi assim que contornei o
`match` em valor computado. Provar qualquer coisa sobre essa cadeia é caro — e é
por isso que as quatro leis atuais não cobrem o juiz. Se a lei vem primeiro, o
juiz nasce com a forma que se deixa provar.

---

## 2. O redesenho que as leis exigem

**Proposta:** o juiz deixa de encadear continuações e passa a **calcular um
registro de portões**, que depois vira veredito.

```python
type Portoes is Data:
  P{ forma: Bool, especie: Bool, conteudo: Bool,
     reuniao: Bool, prazo: Bool, licenca: Bool }

def passou(p: Portoes) -> Bool            # e lógico dos seis
def motivo(p: Portoes) -> Maybe<Motivo>   # o PRIMEIRO que falha (ordem R22)

def portoes(texto: String, dep: Depósito) -> Portoes
def veredito(texto: String, dep: Depósito) -> Veredito
```

Por que isto é mais provável:

| CPS (hoje) | Registro (proposto) |
|---|---|
| para saber por que deu `Ok` é preciso inverter a cadeia | `p.forma` está **no valor** |
| indução não tem onde ancorar | análise de casos sobre 6 `Bool` |
| um `Motivo` por caminho, espalhado | `motivo` é uma função só, ordenada |

**Custo:** reescrever `nucleo/juiz.bend` (~150 linhas) e os 11 testes. É o preço
de ter a lei primeiro; descobrir isso depois de 600 linhas seria pior.

---

## 3. LEI 1 — a reunião não perde nem inventa parte

**Estado: RATIFICADA pelo humano em 2026-11-25 e já em `LAWS.bend`.**
Prova em `PROOF.bend`, kernel verde, e o mutante M4 (`junta` descarta a cabeça)
confirma que a lei pega erro.

```python
law junta_conserva:
  for +a: List<&2, U32>
  for +b: List<&2, U32>
  {tam(junta(a, b)) == Nat.add(tam(a), tam(b)) : Nat}
```

O que garante: a coisa inteira tem exatamente as partes — nem uma some, nem uma
é inventada (R13, R14). É a base do portão de reunião: sem ela, "o todo é a
união das partes" seria uma frase.

Prova: indução em `a`. Caso `Nil`: `tam(b) = 0 + tam(b)`. Caso `Con`: a chamada
recursiva é a hipótese de indução e a reescrita fecha.

Mutante que a mata: `junta` descartar a cabeça de `a` (como o M1 de hoje) ou
parar antes do fim da segunda lista.

Custo: **baixo** — já está feito.

---

## 4. LEI 2 — não se aprova bolha sem licença

**Estado: enunciado. Exige o redesenho (§2) e um predicado independente.**
*Este bloco ainda NÃO compila: `passou`, `portoes`, `implica` e `T.temLicenca`
não existem. É texto de lei, não código — e é assim que deve ser lido.*

```python
law ok_implica_licenca:
  for +texto: String
  {implica(passou(portoes(texto, depositoVazio())),
           T.temLicenca(texto)) == True{} : Bool}
```

O que garante: se o juiz aprovou, a bolha **declara licença** — e a declaração
foi encontrada por um caminho independente do portão.

Por que a versão fácil não serve: `passou ⇒ p.licenca` é tautologia (é o
próprio `e` lógico). A lei só vale algo se `temLicenca` for escrito **à parte**,
varrendo as linhas por conta própria. É a diferença entre "o juiz concorda
consigo mesmo" e "o juiz concorda com a especificação".

Mutante que a mata: o portão de licença devolver `True` quando o campo está
ausente.

Custo: **médio** — `temLicenca` é simples (procurar a chave), mas provar que o
portão e ela concordam exige indução sobre as linhas.

---

## 5. LEI 3 — aprovar implica forma canônica

**Estado: enunciado. É a lei grande, e a que justifica o projeto.**
*Também não compila ainda: depende do redesenho e de `T.canonico`.*

```python
law ok_implica_canonico:
  for +texto: String
  {implica(passou(portoes(texto, depositoVazio())),
           T.canonico(texto)) == True{} : Bool}
```

O que garante: `Ok` só existe para texto na forma canônica — a mesma palavra em
duas grafias não pode gerar dois endereços (R4, R5, R23).

**Esta é a lei que o mutante de ontem deveria ter matado e não matou.** Quando eu
desliguei a checagem de ordem, as quatro leis atuais ficaram verdes; uma lei com
este enunciado teria ficado vermelha.

Mutante que a mata: `confereOrdem` sempre `True`; ou aceitar campo a mais.

Custo: **alto**. Provar exige provar o parser: que `linhas` divide sem perder
caractere, que `campo` acha o que existe, que `serial` reconstrói exatamente o
texto quando a ordem confere. É o mesmo tipo de trabalho que o `bend-sha256` fez
para provar `sha256 == FIPS` — possível, mas é o corpo do projeto, não um item
de lista.

---

## 6. O que fica de fora (de propósito)

- **Provar o BLAKE3.** O certo não é provar a implementação, é provar
  `hash(bytes) == referência(bytes)` contra uma transcrição independente — o
  padrão do `bend-sha256`. Fica para quando houver árvore e hex; hoje a garantia
  vem de 8 vetores.
- **Provar que o hash é livre de colisão.** Não é demonstrável e não se finge:
  é hipótese, declarada como tal.

---

## 7. O que eu preciso de você

1. **Ratificar a LEI 1** como está (é a única que já tem prova).
2. **Escolher a forma da LEI 2**: aceita o predicado independente
   `temLicenca(texto)`, ou prefere outra redação — por exemplo, exigir que a
   licença resolva no depósito (mais forte, mais caro)?
3. **Aprovar o redesenho do juiz** (§2). Sem ele, a LEI 3 é inalcançável; com
   ele, o juiz é reescrito e os 11 testes o acompanham.

Uma observação que vale a decisão: se você recusar o redesenho, a LEI 3 continua
valendo como **teste** (o caso "ordem trocada" já a cobre) — mas o projeto perde
a única coisa que o distingue de uma suíte de testes bem-feita.

---

## 8. Ordem de execução, se aprovado

| # | Passo | Portão |
|---|---|---|
| 1 | LEI 1 entra em `LAWS.bend` + prova | verde |
| 2 | Redesenho do juiz (registro), testes migrados | verde (testes) |
| 3 | LEI 2 entra **aberta** | vermelho |
| 4 | Portão de licença implementado + prova | verde |
| 5 | LEI 3 entra **aberta** | vermelho |
| 6 | Parser provado (o corpo do trabalho) | verde |

Os passos 3 e 5 deixam o portão vermelho de propósito: é a lei existindo antes
da prova, com o "a fazer" travando o commit.


---

## 9. Opções para as decisões 2 e 3 (comparação)

### 9.1 Decisão 2 — o que a LEI 2 deve exigir

| | **A. Presença** | **B. Resolução** | **C. Fundida na LEI 3** | **D. Adiar** |
|---|---|---|---|---|
| **Enunciado** | o campo `licenca` existe e não é vazio | `reservado`, ou endereço que **resolve** no depósito e cujo objeto é espécie `licenca` | uma só lei: `passou ⇒ spec` (forma ∧ licença ∧ reunião) | só LEI 3; licença fica como teste |
| **Garante** | o portão não esqueceu de olhar | R10 e R11 de verdade | tudo, de uma vez | nada novo |
| **Não garante** | que a licença resolva | que os bytes do objeto batem o endereço (é o portão de conteúdo) | diagnóstico fino quando falha | a tese do projeto |
| **Exige** | nada além do texto | **depósito** na assinatura do juiz | tudo pronto | nada |
| **Custo de prova** | baixo-médio | médio-alto | alto | zero |
| **Mutante que mata** | portão devolve `True` sem campo | portão aceita endereço inexistente | qualquer um dos dois | — |

**Recomendação: B.** A licença é a tese do Il ("licença estrutural"); provar só
a presença deixa de fora justamente o que a torna estrutural. B obriga o juiz a
receber o depósito — que o redesenho já vai exigir.

### 9.2 Decisão 3 — como o juiz se deixa provar

| | **A. Registro pleno** | **B. Aditivo** | **C. Não redesenhar** | **D. Registro tri-estado** |
|---|---|---|---|---|
| **Desenho** | avalia **todos** os portões, um registro de `Bool` | mantém `conferirForma` e cria `portoes` ao lado | mantém CPS como está | registra `Ok`/`Falhou`/`NãoAvaliado`, com curto-circuito |
| **Reescreve** | ~150 linhas + 11 testes | nada (some depois) | nada | ~40 linhas (o terminal da cadeia) |
| **A LEI 3 ganha** | `passou ⇒ p.forma`, trivial | igual a A | nada — a lei precisa inverter a cadeia | `passou ⇒ p.forma`, trivial |
| **Decompõe o problema** | sim: separa "veredito respeita registro" de "registro é calculado certo" | sim, mas com duas verdades | **não** | **sim** |
| **Risco** | regressão nos portões; custo por chamada maior | duas implementações divergindo (viola R6 do `agentes.md`) | projeto vira suíte de testes | baixo |
| **Resolve a prova grande?** | não — o parser continua sendo o corpo do trabalho | não | não | não |

**Recomendação: D.** O redesenho não torna a prova grande pequena; ele a
**isola**. Hoje, "o veredito está certo" e "o parser está certo" estão
emaranhados na cadeia; com registro, a primeira parte vira uma dobra de `Bool`
(trivial) e sobra uma única afirmação a provar:

    forma(texto) == Ok  ⇒  canonico(texto)

que é uma afirmação sobre **uma** função, não sobre uma cadeia inteira.

### 9.3 O que nenhuma opção resolve

Provar o parser — que `linhas` divide sem perder caractere, que `campo` acha o
que existe, que `serial` reconstrói o texto quando a ordem confere. É o corpo do
trabalho, e continua sendo, escolha qualquer que for.


---

## 10. Decisões tomadas

**2026-11-26 — o humano aprovou:**

- **Decisão 2 → B (resolução).** A LEI 2 exigirá que a licença **resolva**: ou
  `reservado`, ou endereço presente no depósito cujo objeto é de espécie
  `licenca`. Consequência: o juiz passa a receber o depósito.
- **Decisão 3 → D (tri-estado com curto-circuito).** O juiz para no primeiro
  portão que falha e marca o resto como `NaoAvaliado`. Custo igual ao de antes;
  a lei ganha `p.forma` visível no valor.

**Feito:** o redesenho de D está implementado em `nucleo/juiz.bend`
(`Portao`/`Portoes`), com `passou`, `motivo` e `conferirForma` derivado do
registro. Os 11 testes seguem verdes — o comportamento não mudou.

**Feito também:** o portão de licença com resolução (`nucleo/deposito.bend` +
`avaliaLicenca` em `juiz.bend`). A licença fantasma, que antes era `Ok`, agora é
`Erro{LicencaNaoResolve}`; apontar para objeto que não é `licenca` dá
`Erro{LicencaNaoECatalogo}`.

**Módulo `spec/` — feito.** `spec/licenca.bend` transcreve R10/R11 sem importar
`nucleo/`, e com formulação **diferente**: conta quantos objetos casam endereço e
tipo, em vez de parar no primeiro achado. A ponte (`spec/ponte.bend`) converte e
compara; o diferencial roda 10 casos, incluindo depósito com endereço duplicado.

**Falta:** a lei universal `licenca_concorda`. O obstáculo é o mesmo de sempre —
provar exige caso sobre `String.eq(...)`, que é valor computado, e indução sobre
a contagem. O caminho é provar uma **lei parametrizada pelos booleanos** e
instanciá-la; está registrado como o próximo trabalho, não como feito.

---

# LEI 3 (`Ok` ⇒ canônico) — estado e obstáculo

## A formulação, exata

```
Ok(conferir(texto, itens))  ⇒  canônico(texto)
```

onde `canônico(texto)` significa: `serial(campos(texto), texto)` — a
reconstrução pela tabela de espécies devolve o texto original. É o que
`confereOrdem` verifica em tempo de execução; a lei diz que o juiz **não pode
dizer Ok** sobre um texto que não é canônico.

## Por que ainda não está provada

A lei exige provar o **parser**, e três peças dele não são hoje demonstráveis em
Bend sem trabalho de base:

1. **`linhas`** — máquina de estado com combustível. Provar que ela decompõe
   qualquer texto em linhas exige indução sobre o combustível *e* sobre a lista
   de caracteres simultaneamente; não há lema pronto para isso.
2. **`campo`** — casa prefixo e devolve `Maybe`. Provar que acha o campo certo
   e **só ele** exige provar que dois prefixos distintos nunca casam a mesma
   linha — verdadeiro, mas não demonstrável sem uma teoria de `String.eq`.
3. **`confereOrdem`** — compara a reconstrução com o original. Provar que
   `True` implica unicidade de decomposição é o coração da lei.

## Metade da LEI 3 está provada (LEI 9)

| lei | o que garante |
|---|---|
| **9** | **se o portão de FORMA falhou, o veredito nunca é `Ok`** — quaisquer que sejam os outros cinco e o motivo |

LEI 9 é a contrapositiva útil: o juiz não pode dizer `Ok` sobre um texto que
reprovou na forma. Ela fecha por análise de caso no portão de espécie (o `or`
casa no primeiro argumento; com variável, a redução para).

A **outra metade** — "a forma passou ⇒ o texto é canônico" — é que exige provar
`linhas`, `campo` e `confereOrdem`, e continua aberta. É a diferença entre
**o juiz não ignora uma falha** (provado) e **o juiz reconhece todo texto
canônico** (não provado).

## O que já está provado, e é o que dá para provar

| Lei | O que garante |
|---|---|
| 8 | um portão que falhou derruba o veredito, quaisquer que sejam os outros |
| 6, 7 | o portão de licença aceita `reservado` e recusa não-endereço |
| 1 | a reunião conserva o comprimento |

Juntas, elas dizem: **o veredito não ignora falhas** e **as comparações de
licença se comportam**. Não dizem: **o que passou é canônico** — que é
exatamente a Lei 3.

## O caminho — e por que ele parou

O caminho era: lemas atômicos (`valorDe`, `campo`), depois `linhas`, depois
`serial`. Os três primeiros **foram provados** (LEIS 10, 11, 12).

O quarto **não é demonstrável** no Bend 2 atual, e a evidência está em
`docs/ESTRATEGIA-PROVA.md`: com um caractere variável, a redução fica presa em
`Char.is_eq(h, '\n')`, e não há como analisar `Char` em casos (~2²¹ valores).
Qualquer função que ramifique sobre uma comparação de valor opaco escapa do
provador.

**Conclusão**: a LEI 3, como enunciada, fica **aberta por limitação da
linguagem**, não por falta de trabalho. O parser é **confiável, não provado** —
e isso passa a estar escrito, com a evidência, em vez de prometido.

### O caminho antigo, para registro

A Lei 3 não é um lema esquecido; é a prova de que o juiz é *sound*. Fechá-la
exige, em ordem:

1. um lema de decomposição única para `linhas` (indução dupla);
2. um lema de casamento de prefixo para `campo` (contrapositiva sobre `String.eq`);
3. a composição em `confereOrdem`.

É o único item do projeto que continua sendo **trabalho de prova**, não de
engenharia — e a razão de o projeto existir.
