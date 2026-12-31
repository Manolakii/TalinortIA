"""Alinea los dibujos de un personaje al lienzo común: python alinear.py <personaje> <carpeta de dibujos> <salida>
El personaje (su medidas.py) dice, por vista: (centro, escala, [(fila del dibujo, fila común), ...])."""
import sys, os, importlib
import numpy as np
from PIL import Image
from scipy import ndimage as nd
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", sys.argv[1]))
import medidas as M

for name, (file, cx, sc, rows) in M.VIEWS.items():
    a = np.asarray(Image.open(os.path.join(sys.argv[2], file)).convert("RGB"), np.float32)
    bg = np.median(np.concatenate([a[:30].reshape(-1, 3), a[:, :20].reshape(-1, 3)]), 0)
    r = np.array(rows, float); at = np.arange(2048) / 2.0
    src = np.interp(at, r[:, 1], r[:, 0]); k0, k1 = (r[1, 0] - r[0, 0]) / (r[1, 1] - r[0, 1]), (r[-1, 0] - r[-2, 0]) / (r[-1, 1] - r[-2, 1])
    src = np.where(at < r[0, 1], r[0, 0] + (at - r[0, 1]) * k0, np.where(at > r[-1, 1], r[-1, 0] + (at - r[-1, 1]) * k1, src))
    col = cx + (at - 512.0) / sc
    yy, xx = np.meshgrid(src, col, indexing="ij")
    out = np.stack([nd.map_coordinates(a[..., i], [yy, xx], order=3, mode="constant", cval=float(bg[i])) for i in range(3)], -1)
    # Un toque de definición: los dibujos vienen algo blandos.
    out = np.clip(out + .9 * (out - nd.gaussian_filter(out, (1.7, 1.7, 0))), 0, 255)
    Image.fromarray(out.astype(np.uint8)).save(os.path.join(sys.argv[3], f"al_{name}.png"))
    print(name, "fondo", bg)
