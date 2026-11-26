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
