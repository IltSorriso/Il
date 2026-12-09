<!-- doc: tipo=estrategia autoridade=referencia estado=v3 -->

# O que falta, o que fazer, e de onde copiar

## Três relógios que não se comparam

"Não se compara" foi o erro da minha estimativa de "15 min". São três:

| relógio | valor medido | quem paga |
|---|---|---|
| **trabalho** (tempo de quem escreve) | 15 min a algumas horas | uma vez |
| **compilação** do projeto | **0,98 s** por invocação | a cada `bend x.bend` |
| **execução** | 103 ms por bolha; 139 MiB/s de hash | a cada objeto |

Nenhum dos três é gargalo crítico hoje. O gargalo real do projeto não é de
tempo: é **uma proposição que ainda não tem prova**.

## O estado, sem enfeite

| | |
|---|---|
| engenharia | **completa e verificada contra dados reais** |
| 22 objetos do corpus | lidos do disco, endereço recalculado |
| juiz | 6 portões, 14 bolhas do corpus julgadas com motivo |
| mídia binária | 64 KiB endereçada e julgada |
| leis provadas | 1, 6, 7, 8, **9** (forma falhou ⇒ não é Ok) |
| mutantes | 8/8 mortos |
| **aberto** | **LEI 3, metade da completude**: `forma == Passou ⇒ texto canônico` |

## Primeiro passo de A: feito

**LEI 10** — `valorDe` acha o valor que o prefixo anuncia, para qualquer valor:

```bend
law valor_de_campo:
  for v: List<&2, Char>
  {T.valorDe("tipo", 't' <> ('i' <> ('p' <> ('o' <> (':' <> (' ' <> v))))))
     == Some{v} : Maybe<List<&2, Char>>}
```

Duas lições de forma, que valem para os próximos lemas:

1. **Enunciar sobre `List<Char>`, não sobre `String`.** `chave ++ ": "` com `chave`
   variável não reduz; um prefixo literal consado reduz caractere a caractere.
2. **O valor pode ser variável, mas a lista precisa ser casada.** `dropN(v, 0n)`
   fica preso com `v` opaco; um `match v` (Nil / Con) libera a redução.

M9 mata a lei (pular um caractere a mais). **9/9 mutantes.**

**LEI 11** — `campo` acha a linha certa e devolve o valor dela:

```bend
def linhaTipo(v) : 't' <> ('i' <> ('p' <> ('o' <> (':' <> (' ' <> v)))))
law campo_acha:
  for v: List<&2, Char>
  {T.campo("tipo", linhaTipo(v) <> Nil{}) == Some{v} : Maybe<List<&2, Char>>}
```

Nota de sintaxe: o literal gigante **dentro** da lei confundia o parser do Bend
(`expected a term, observed '='`); a linha virou um `def` auxiliar.

M10 (descartar o valor) mata a lei. **10/10 mutantes.**

**LEI 12** — `campo` PULA a linha de outra chave e acha a certa:

```bend
law campo_pula_outra:
  for v: List<&2, Char>
  {T.campo("tipo", linhaOutra(v) <> (linhaTipo(v) <> Nil{})) == Some{v} : ...}
```

"licenca: " e "tipo: " divergem no primeiro caractere, então `temPrefixo` dá
`False` na primeira linha e a busca segue. M11 (aceitar qualquer prefixo) mata a
lei. **11/11 mutantes.**

## A PAREDE, com evidência (2026-12-09)

O laço do parser foi posto à prova com um caractere **variável**. O erro mostra
onde a redução para:

```
expected : [['a']]
observed : T.lacoLinhas(8n, T.passoLinha(Char.is_eq(h, '\n'), h, [], [], []))
```

O lado esquerdo (caractere **literal** `'a'`) reduz até `[['a']]`. O direito
(caractere **variável** `h`) **fica preso em `Char.is_eq(h, '\n')`**.

### Por que isso bloqueia, e não é "só difícil"

1. `Char.is_eq` sobre variável é um `Bool` **opaco**: não reduz.
2. Para avançar seria preciso **analisar `h` em casos** — e `Char` tem ~2²¹
   valores. Impossível enumerar.
3. Passar o `Bool` como parâmetro (o truque das LEIS 6, 7 e 9) não ajuda aqui:
   dentro do laço o `Bool` é **computado** a partir de `h`, e a prova não pode
   casar um valor computado.

Ou seja: **qualquer função que ramifique sobre uma comparação de valor opaco não
é demonstrável neste provador.** Não é falta de lema, é falta de regra de
inferência.

### O que isso significa para a LEI 3

A metade atômica está provada (LEIS 10, 11, 12). A metade do **laço sobre
caracteres** está **fora de alcance** com o Bend 2 atual. Lei 3, como enunciada
(`Ok ⇒ canônico`), não fecha — e não é por esforço.

## Quanto falta, com o que se sabe hoje

| lema | dificuldade | por quê |
|---|---|---|
| `valorDe` acha o valor | ✅ feito | atômico, caso em `v` |
| `campo` acha a linha certa | ✅ feito | idem |
| `campo` pula a chave errada | ✅ feito | prefixos literais divergem |
| `linhas` decompõe sem perder | ⚠️ **o duro** | máquina de estado com combustível: exige indução simultânea sobre a lista de chars e o `Nat` |
| `serial` recompõe o texto | ⚠️ médio | composição de `campo` sobre a lista de chaves |
| `confereOrdem ⇔ serial == texto` | ✅ definicional | é a própria definição |
| **`Ok ⇒ canônico`** | ⬜ fecho | composição das peças |

**Três peças feitas e uma bloqueada.** `linhas` não é "difícil": é
**impossível** com as regras atuais, pelo motivo acima. As peças seguintes
(`serial`, o fecho) dependem dela, então param junto.

O caminho real passa a ser o **recuo B**: declarar o parser confiável, com a
evidência acima, e manter provado tudo o que se apoia nele.

## As três saídas honestas

### A — continuar, com a biblioteca de provas do bend-collections

O `bend-collections` não tem só as provas do BLAKE3: tem uma **biblioteca de
lemas** em `proofs/lib/`, MIT, feita exatamente para isto:

| arquivo | o que tem |
|---|---|
| `list.bend` | **46 lemas**: `append_assoc`, `length_append`, `snoc_append`, `nth_append_left/right`, `cons_cong`… |
| `logic.bend` | `and_intro`, `and_left/right`, `not_true`, `not_false`, `truth` |
| `nat.bend`, `nat_list.bend`, `sequence.bend`, `u32seq.bend` | aritmética e sequências |

E o **modelo de prova** deles para uma função com spec é o do SHA-512:

```
proofs/crypto/sha512/{conformance,fast,laws,stream,words,proof}.bend
```

`conformance.bend` é a peça que nos falta: prova que a implementação **é** a
spec, para toda entrada. É o mesmo desenho do nosso `spec/licenca.bend`, mas
levado até o fim.

**Primeiro passo concreto**: vendorizar `proofs/lib/{logic,list,nat}`, escrever
`spec/texto.bend` (parser executável, independente) e provar a ponte
`confereOrdem(ls, ks, t) == True ⇔ serial(ks, ls) == t` — que é definicional — e
depois a volta `serial(ks, linhas(serial(ks, vs))) == serial(ks, vs)`.

### B — estreitar a afirmação

Declarar o parser como **confiável** e provar só o que se apoia nele (já feito:
LEI 9). É honesto, e o `LEIAME` passaria a dizer "o parser é confiável, não
provado" em vez de deixar a LEI 3 aberta.

### C — desistir da prova

Manter o sistema como está, sem prometer prova. Contradiz a premissa do projeto,
mas é uma escolha legítima se o objetivo for o acervo, não o formalismo.

## Recomendação

**A**, porque o obstáculo mudou de tamanho: eu tratei a prova do parser como
"trabalho de pesquisa sem base", e existe uma base — MIT, pronta, com os lemas
que faltavam. O que era fronteira virou engenharia de alguns dias.

Se A falhar no primeiro lema, B é o recuo natural, e não custa nada: é escrever
uma linha no `LEIAME`.
