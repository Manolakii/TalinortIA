"""Esculpe las piezas de un personaje: python sculpt.py <personaje> <carpeta> [piezas]. Cada módulo trae sus JOBS: pieza -> (función, datos)."""
import sys, os, time, importlib
import numpy as np
from multiprocessing import Pool
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, "..", sys.argv[1]))
MODS = ("parts", "body", "garb", "hard")


def jobs():
    out = {}
    for m in MODS:
        if os.path.exists(os.path.join(HERE, "..", sys.argv[1], m + ".py")): out.update({k: (m, *a) for k, a in getattr(importlib.import_module(m), "JOBS", {}).items()})
    return out


def run(j):
    name, (mod, fn, args), out = j; t = time.time()
    try: r = getattr(importlib.import_module(mod), fn)(*args)
    except Exception as e: import traceback; return f"ERROR {name}: {traceback.format_exc()[-900:]}"
    r = r if len(r) == 4 else (*r, np.zeros((len(r[0]), 2), np.float32)); np.savez(f"{out}/{name}.npz", v=r[0], f=r[1], n=r[2], q=r[3]); return f"{name} {len(r[1])} ({time.time() - t:.0f} s)"


if __name__ == "__main__":
    J = jobs(); want = sys.argv[3].split(",") if len(sys.argv) > 3 else list(J); os.makedirs(sys.argv[2], exist_ok=True)
    todo = [(n, J[n], sys.argv[2]) for n in J if n in want or n.split(".")[0] in want]
    with Pool(5) as pool:
        for r in pool.imap_unordered(run, todo): print(r, flush=True)
