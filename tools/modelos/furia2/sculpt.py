"""Esculpe un grupo de piezas y las guarda: python sculpt.py <carpeta> head|arms|legs|tail|vest|under|gear|hard"""
import sys, time
import numpy as np
out, what = sys.argv[1], sys.argv[2]
t = time.time()
if what in ("head", "arms", "legs", "tail"): import body as m
elif what == "hard": import hard as m
else: import garb as m
for k, (v, f, n, *q) in m.build(what).items():
    np.savez(f"{out}/{k}.npz", v=v, f=f, n=n, **({"q": q[0]} if q else {}))
    print(f"{k}: {len(f)} caras")
print(f"{what}: {time.time() - t:.0f} s")
