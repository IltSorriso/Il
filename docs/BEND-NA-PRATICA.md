<!-- doc: tipo=contrato autoridade=referencia estado=v3 -->

# BEND NA PRÁTICA — os idiomas que o núcleo exigiu

Registro dos obstáculos reais encontrados ao escrever `nucleo/texto.bend` e
`tests/texto.bend` no Bend 2.0.40, com a mensagem do compilador e o idioma que
resolve. Sem isto, cada fase redescobre os mesmos seis erros.

---

## 1. `match` não inspeciona valor computado

```python
match Char.is_eq(h, '\n'):     # ERRO
```

```
- message : a parameter or field scrutinee (a match cannot scrutinize a
            computed value: give it its own def)
```

**Idioma:** o valor calculado vira **parâmetro** de um `passo` que casa nele.

```python
def passoLinha(b: Bool, ...) -> Linhas:
  match b:
    case True{}: ...
```

---

## 2. Bend proíbe recursão mútua

`laco` chamando `passo`, e `passo` chamando `laco` de volta: recusado.

**Idioma:** **máquina de estado**. O `passo` é puro e devolve o **próximo
estado**; só o laço se chama a si mesmo.

```python
type Linhas is Data:
  L{cs: List<&2, Char>, atual: List<&2, Char>, acc: List<&2, List<&2, Char>>}

def passoLinha(...) -> Linhas: ...        # não chama lacoLinhas
def lacoLinhas(n: Nat, x: Linhas) -> ...: # casa no parâmetro, chama passo
```

---

## 3. Laço com estado reconstruído não termina para o checador

```
- expected : a call smaller than lacoLinhas(L{...})
- observed : lacoLinhas(passoLinha(...))
```

**Idioma:** **combustível**. Um `Nat` na primeira posição, decrescente.

```python
def lacoLinhas(n: Nat, x: Linhas) -> ...:
  match n:
    case 0n: ...        # fallback: combustível esgotado
    case 1n+p:
      match x:
        ...
        case Con{h, t}:
          lacoLinhas(p, passoLinha(...))   # `p` é menor: termina
```

O combustível é derivado da entrada (`String.length(s) + 1`), não um número
mágico. Combustível curto devolve resultado **errado em silêncio** — é o ponto
mais delicado deste idioma.

---

## 4. `+x` exige `Data`, e a forma curta de lista **não** é Data

```python
def f(+xs: List<Char>)      # ERRO
```

```
- expected : Data
- observed : Type
Note: +xs can be used many times, so its type must be Data.
```

`List<Char>` é `List<&1, Char>` — **afim**. A forma explícita `List<&2, Char>`
é `Data` e aceita `+`. Vale para `String` também (é `Data`).

**Regra prática:** marque `+` só onde o valor é usado duas vezes, e use
`List<&2, T>` nesses casos.

---

## 5. O `+` vai no **pattern**, não no parâmetro

```python
case Con{h, t}:
  passoLinha(Char.is_eq(h, '\n'), h, t, ...)   # ERRO: h usado 2x
```

```
- expected : h
- observed : h (consumed more than once)
```

**Idioma:** `case Con{+h, t}:`.

---

## 6. Ordem dos binders e ordem dos defs

- Num `match`, os scrutinees seguem a ordem dos **parâmetros**. Se `s` vem
  antes de `n`, é `s` que se casa primeiro — e o valor original se reconstrói
  com `h <> t`.
- Um `def` só chama o que está **acima** dele. Laços exigem os `passo`
  declarados antes.

---

## 7. `do`-block e afinidade

```python
do IO<Unit>:
  texto = "..."          # ERRO: let em do exige tipo
  IO.print(texto ++ texto)   # e string é afim: não pode reusar
```

**Idioma:** `texto : String = ...` para o tipo; e, para reutilizar, use uma
**definição de topo** (livre para reusar) em vez de `let`.

---

## 8. O que não existe (e não vale a pena contornar)

| Ausência | Contorno usado |
|---|---|
| `if`/`else` | máquina de estado (§1) |
| framework de teste | `veredito(b)` + uma linha por caso |
| `splitOn` em String | varredura de `List<Char>` |
| igualdade de valores com `==` | `String.eq`, `Char.is_eq` (operador é só de tipo) |
| operador sem anotação | `(a + b : Nat)` — obrigatório desde 2.0.16 |

---

## 9. Como testar em Bend

Não há framework. O que funciona:

```python
def veredito(b: Bool) -> String:
  match b:
    case True{}:  "ok   "
    case False{}: "FALHA"

def confere(nome: String, +obtido: String, esperado: String) -> IO(Unit):
  do IO<Unit>:
    IO.print(veredito(String.eq(obtido, esperado)) ++ " " ++ nome ++ " = " ++ obtido)
```

Cada caso vira uma linha; erro aparece com nome e valor. É primitivo, mas é o
que a linguagem oferece — e obriga o teste a ser **legível**, que é o ponto.

```bash
bend tests/texto.bend
```
