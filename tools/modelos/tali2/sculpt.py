"""Esculpe un grupo de piezas y las guarda: python sculpt.py <carpeta> head|arms|feet|coat|under"""
import sys, time
import numpy as np
out, what = sys.argv[1], sys.argv[2]
t = time.time()
if what == "head":
    import head as m
    parts = m.build()
elif what in ("arms", "feet"):
    import limbs as m
    parts = m.build(what)
else:
    import clothes as m
    parts = m.build(what)
for k, (v, f, n) in parts.items():
    np.savez(f"{out}/{k}.npz", v=v, f=f, n=n)
    print(f"{k}: {len(f)} caras")
print(f"{what}: {time.time() - t:.0f} s")
