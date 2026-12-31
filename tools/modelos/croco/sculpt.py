"""Esculpe las piezas del Croco: python sculpt.py <carpeta> [piezas]"""
import sys, time, importlib
import numpy as np
from multiprocessing import Pool

MODS = ("body", "garb", "hard")


def jobs():
    out = {}
    for m in MODS:
        try: mod = importlib.import_module(m)
        except ModuleNotFoundError: continue
        out.update({k: (m, *a) for k, a in getattr(mod, "JOBS", {}).items()})
    return out


def run(j):
    name, (mod, fn, args), out = j; t = time.time()
    r = getattr(importlib.import_module(mod), fn)(*args); r = r if len(r) == 4 else (*r, np.zeros((len(r[0]), 2), np.float32))
    np.savez(f"{out}/{name}.npz", v=r[0], f=r[1], n=r[2], q=r[3]); return f"{name} {len(r[1])} ({time.time() - t:.0f} s)"


if __name__ == "__main__":
    J = jobs(); want = sys.argv[2].split(",") if len(sys.argv) > 2 else list(J)
    todo = [(n, J[n], sys.argv[1]) for n in J if n in want or n.split(".")[0] in want]
    with Pool(5) as pool:
        for r in pool.imap_unordered(run, todo): print(r, flush=True)
