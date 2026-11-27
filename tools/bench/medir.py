#!/usr/bin/env python3
"""Benchmark do Il: wall time (mín. de 3) e pico de RSS. Sem dependências."""
import os, resource, subprocess, time

BEND = "/usr/bin/bend" if os.path.exists("/usr/bin/bend") else os.path.expanduser("~/.elan/bin/bend")
REPS = 3

def roda(caminho):
    t0 = time.perf_counter()
    p = subprocess.run([BEND, caminho], capture_output=True, text=True)
    dt = time.perf_counter() - t0
    ru = resource.getrusage(resource.RUSAGE_CHILDREN)
    return dt, ru.ru_maxrss, p.returncode

def mede(nome, caminho, corpo=None, reps=REPS):
    if corpo is not None:
        open(caminho, "w").write(corpo)
    tempos, rss = [], 0
    for _ in range(reps):
        dt, r, rc = roda(caminho)
        tempos.append(dt); rss = max(rss, r)
        if rc != 0:
            return dict(nome=nome, dt=None, rss=rss, erro=True)
    return dict(nome=nome, dt=min(tempos), rss=rss)

def hash_bend(n):
    return f'''import Base
import ../../nucleo/blake3.bend as B

def ciclo(n: Nat, +i: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n:
      B.reverseU(acc, Nil{{}})
    case 1n+p:
      ciclo(p, (Nat.add(i, 1n) : Nat), U32.from_nat(Nat.mod(i, 256n)) <> acc)

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print(B.enderecoDeBytes(ciclo({n}n, 0n, Nil{{}})))
'''

def main():
    base = "tools/bench"
    res = []
    res.append(mede("vazio (só Base)", f"{base}/vazio.bend"))
    res.append(mede("núcleo importado, sem hash", f"{base}/so-importa.bend", '''import Base
import ../../nucleo/blake3.bend as B

def main() -> IO(Unit):
  do IO<Unit>:
    IO.print("")
'''))
    t0 = res[0]["dt"]
    t1 = res[1]["dt"]

    for n in [1024, 4096, 16384, 65536, 262144]:
        r = mede(f"hash {n//1024} KiB", f"{base}/h.bend", hash_bend(n))
        if not r.get("erro"):
            r["cpu"] = max(r["dt"] - t1, 0.001)
            r["kbs"] = (n / 1024) / r["cpu"]
        res.append(r)

    r = mede("juiz: 14 bolhas do corpus", "tests/corpus-juiz.bend")
    r["cpu"] = max(r["dt"] - t1, 0.001)
    r["porBolha"] = r["cpu"] / 14
    res.append(r)

    print(f"{'caso':<30}{'total':>8}{'s/hash':>9}{'RSS':>9}{'KB/s':>9}")
    print("-" * 65)
    for r in res:
        if r.get("erro"):
            print(f"{r['nome']:<30}{'ERRO':>8}")
            continue
        kb = f"{r['kbs']:.0f}" if "kbs" in r else ""
        cpu = f"{r['cpu']:.2f}s" if "cpu" in r else ""
        print(f"{r['nome']:<30}{r['dt']:>7.2f}s{cpu:>9}{r['rss']/1024:>7.0f}MB{kb:>9}")
    print()
    print(f"base: só Base = {t0:.2f}s | com o núcleo importado = {t1:.2f}s")
    print(f"juiz: {res[-1]['porBolha']*1000:.0f} ms por bolha (uma invocação para as 14)")

main()
