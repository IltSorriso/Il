<!-- doc: tipo=contrato autoridade=normativa estado=v3 -->

# agentes.md — como se programa Bend 2 no Il v3

> Este é o `AGENTS.md` do projeto. Vale para qualquer agente (Claude, DeepSeek,
> Codex, Cursor) e para qualquer pessoa. `CLAUDE.md` aponta para cá.
>
> Escrito seguindo a recomendação do site [bend-lang.com](https://bend-lang.com)
> e do próprio Victor Taelin, e o exemplo de
> [`../../bend2-dev/agentes.md`](../../bend2-dev/agentes.md).

---

## 0. O bloco canônico (o site manda colar exatamente isto)

```
When using Bend:
- run `bend guide` to learn it
- use `LAWS.bend` to keep important rules
- run `bend PROOF.bend` before committing
- parallelize the code whenever possible
```

Em português:

```
Ao usar Bend:
- rode `bend guide` para aprender a linguagem
- use `LAWS.bend` para guardar as regras importantes
- rode `bend PROOF.bend` antes de commitar
- paralelize o código sempre que possível
```

O resto deste arquivo **expande** essas quatro linhas para o Il v3. Nenhuma
delas é decorativa: cada uma já evitou um erro concreto neste projeto.

---

## 1. Antes da primeira linha de código

A linguagem é nova e não perdoa suposições. **Rode `bend guide`.** Depois leia,
nesta ordem:

| Arquivo | Por quê |
|---|---|
| [`ESPECIFICACAO.md`](ESPECIFICACAO.md) | as regras que o código tem de honrar |
| [`DECISOES.md`](DECISOES.md) | por que o desenho é assim, e o preço de cada escolha |
| [`docs/BEND-NA-PRATICA.md`](docs/BEND-NA-PRATICA.md) | os seis idiomas que o Bend exigiu — **economiza horas** |

O terceiro não é opcional. Sem ele, o agente reescreve os mesmos seis erros.

---

## 2. Lei antes de código

O fluxo é o de **desenvolvimento guiado por leis**, e os papéis são fixos:

| Arquivo | Quem escreve | Papel |
|---|---|---|
| `LAWS.bend` | **humano** | afirma as regras que não podem quebrar |
| `PROOF.bend` | **IA** | prova cada lei com `def Laws.<nome>` |
| `nucleo/` | **IA** | a implementação |
| `tests/` | **IA** | testes em Bend, um por comportamento |

Regras duras:

1. `PROOF.bend` **precisa** importar `LAWS.bend` — o compilador recusa se não.
2. `law foo` é provada por `def Laws.foo`. Sem isso, a lei fica aberta e o
   portão imprime `SOME PROOFS FAIL`.
3. **A IA não edita `LAWS.bend`.** Se uma lei parece errada, o agente diz por quê
   e espera decisão humana.
4. Lei que não pode falhar é comentário. Toda lei nova precisa de um **mutante**
   que a mate antes de contar como cobertura — e o mutante entra em
   `tools/mutantes.sh`, que o portão roda.

Hoje, em `LAWS.bend`:

| Lei | Afirma |
|---|---|
| `drop_zero` | tirar zero caracteres não muda a lista |
| `drop_tudo` | tirar o comprimento inteiro esvazia a lista |
| `vetor_valida` | (vetor) a bolha canônica mínima é aceita |
| `vetor_sem_tipo` | (vetor) sem `tipo` o veredito é `Erro{Forma}` |
| `junta_conserva` | a reunião não perde nem inventa parte (R13, R14) |

As duas últimas são **vetores de regressão**, não teoremas: fixam um caso
concreto, como `abc_vector` no `bend-sha256`. Nomeá-los `vetor_*` é o que
impede a contagem de leis de mentir.

---

## 3. Uma implementação só

**Não existe segunda implementação.** Nada de Python, nada de "referência
paralela para comparar". A versão anterior deste projeto manteve uma, e ela
divergiu — duas implementações não se conferem por existirem.

O que substitui a segunda opinião:

1. **a lei** — o que se afirma está provado, não traduzido;
2. **o teste em Bend** — roda no mesmo lugar onde o código roda;
3. **a especificação** — escrita antes, revisada contra o código.

Consequência prática: se você quiser validar `nucleo/`, escreva um caso em
`tests/` e uma lei em `LAWS.bend`. Não escreva um script noutra linguagem.

---

## 4. O portão

```bash
make testar      # testes em Bend: parser + juiz
make provar      # bend PROOF.bend            → ALL PROOFS CHECK
make verificar   # bend PROOF.bend --verdict  → kernel provado em Lean
make mutantes    # quebra o código de propósito: as leis têm de matar
make tudo        # os quatro
```

**Nada é commitado com `SOME PROOFS FAIL`.** Nada é commitado com teste
vermelho. `--verdict` é exigido antes de commit que toque em `LAWS.bend`,
`PROOF.bend` ou `nucleo/`.

O `--verdict` exige `lean` no `PATH`:

```bash
echo 'export PATH="$HOME/.elan/bin:$PATH"' >> ~/.bashrc
```

---

## 5. Versionamento

Não há remote. **Commite mesmo assim**, a cada bloco concluído:

- um commit por unidade coerente (parser, juiz, BLAKE3, leis);
- mensagem no imperativo, dizendo **o que mudou e por quê**;
- nada de `git add -A` cego: revise o que entra;
- artefatos gerados (`*.olean`) ficam no `.gitignore`.

O histórico é o diário do projeto. Sem remote, ele é a única memória.

---

## 6. Escrever código Bend neste projeto

### 6.1 Os seis idiomas (detalhe em `docs/BEND-NA-PRATICA.md`)

| Regra | Consequência prática |
|---|---|
| `match` não inspeciona valor computado | o valor vira **parâmetro** de um `passo` |
| recursão mútua é proibida | **máquina de estado**: passo puro devolve o próximo estado |
| laço com estado reconstruído não termina | **combustível**: `Nat` decrescente na 1ª posição |
| `+x` exige `Data` | `List<Char>` é afim; `List<&2, Char>` é `Data` |
| `+` vai no **pattern** | `case Con{+h, t}:` quando `h` é usado duas vezes |
| defs são checados em ordem | a folha da cadeia vem primeiro; a entrada, por último |

### 6.2 Paralelize

Esta é a recomendação que o Taelin mais repete. O caso natural no Il é o
**hash de mídia**: pedaços são independentes.

```python
a b = hash(pedaco1) hash(pedaco2)   # paralelo, sem threads
```

Duas condições: as chamadas têm de ser **independentes** (em Bend, sempre,
porque é puro) e **balanceadas** (isso é sua responsabilidade — o escalonador
é fork-join binário).

### 6.3 Anote tudo

Bend quase não infere. Operador sem anotação é erro desde 2.0.16:
`(a + b : Nat)`. Na dúvida, anote.

### 6.4 Não invente termo jurídico

O Il **aponta** para catálogos reais (Creative Commons, SPDX). Nunca redigir
licença, nunca parafrasear termo legal.

---

## 7. Fatos do projeto que o agente precisa saber

| Fato | Por quê |
|---|---|
| Endereço é **`blake3:<64 hex>`**, sempre com prefixo | R1; não existe forma legada |
| **Mídia é um objeto**, não manifesto de pedaços | R15–R16; a árvore do BLAKE3 é interna |
| A tabela de espécies é **fechada e compilada** | R7; crescer = versão nova do juiz |
| Todo veredito negativo nomeia um **`Motivo`** | R21; nada de string solta |
| O corpus é **fixture congelada** | não se mexe à mão: endereço é conteúdo |
| Testes são **em Bend** | não há framework; `veredito(b)` + uma linha por caso |

---

## 8. Contrato do agente (resumo executável)

Antes de dizer "pronto", o agente confirma:

1. rodei `bend guide` e li `docs/BEND-NA-PRATICA.md`;
2. não toquei em `LAWS.bend`;
3. toda lei nova tem prova em `PROOF.bend` e um mutante em `tools/mutantes.sh`;
4. `make tudo` está verde (testes + provas + kernel);
5. o commit tem mensagem dizendo o **porquê**, não só o quê;
6. se algo da especificação não pôde ser honrado, **eu disse** — não escondi.

---

## 9. Referências

- Site: <https://bend-lang.com>
- Guia: `bend guide` · [GUIDE.md](https://github.com/bendlang/bend/blob/main/guide/GUIDE.md)
- Repositório: <https://github.com/bendlang/bend>
- Hub de pacotes: <https://hub.bend-lang.com>
- Exemplo de leis de verdade: <https://github.com/Giulio2002/bend-sha256>
- Discord: <https://discord.bend-lang.com>
- Projeto anterior (Lições de migração): [`../../bend2-dev/agentes.md`](../../bend2-dev/agentes.md)

Bend é jovem: espere bugs e [reporte](https://github.com/bendlang/bend/issues).
