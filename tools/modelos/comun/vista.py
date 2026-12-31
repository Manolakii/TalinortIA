"""Vista rápida del modelo ya pintado, con una luz parecida a la del juego:
python vista.py <modelo.npz> <textura.png> <salida.png> <vistas> [zoom x0 y0 x1 y1]"""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from ver import raster, CX, FLOOR
z = np.load(sys.argv[1]); T = np.asarray(Image.open(sys.argv[2]).convert("RGB"), np.float32); V, F, U, N = z["v"], z["f"].astype(np.int64), z["uv"], z["lit"]
r = sys.argv[5:]; zo = float(r[0]) if r else 1.0; x0, y0, x1, y1 = [int(v) for v in r[1:5]] if len(r) > 4 else (200, 20, 824, 980)
ims = []
for how in sys.argv[4].split(","):
    if ":" in how: yaw, pit = [float(v) for v in how.split(":")]
    else: yaw, pit = {"front": (0, 0), "left": (90, 0), "right": (-90, 0), "back": (180, 0), "3q": (35, 15), "3qr": (-35, 15), "3qb": (145, 15), "3qbr": (-145, 15), "top": (0, 55), "abajo": (25, -30)}[how]
    s = 2; w, h = int((x1 - x0) * zo * s), int((y1 - y0) * zo * s); a, b = np.radians(yaw), np.radians(pit); c = 480.0
    rot = lambda P_, o=0.0: (P_[:, 0] * np.cos(a) + P_[:, 1] * np.sin(a), *(lambda y, u: (u * np.cos(b) + y * np.sin(b), y * np.cos(b) - u * np.sin(b)))(-P_[:, 0] * np.sin(a) + P_[:, 1] * np.cos(a), P_[:, 2] - o))
    X, H, D = rot(V, c); px, py = (CX + X - x0) * zo * s, (FLOOR - c - H - y0) * zo * s
    best = np.full((h, w), 1e9); tri = np.full((h, w), -1, np.int64); raster(px.astype(float), py.astype(float), D.astype(float), F, w, h, best, tri)
    iy, ix = np.where(tri >= 0); f = F[tri[iy, ix]]; A = np.stack([px[f], py[f]], -1); q = np.stack([ix + .5, iy + .5], 1); d1, d2, d0 = A[:, 1] - A[:, 0], A[:, 2] - A[:, 0], q - A[:, 0]
    den = d1[:, 0] * d2[:, 1] - d1[:, 1] * d2[:, 0]; den = np.where(np.abs(den) < 1e-9, 1e-9, den); v1, v2 = (d0[:, 0] * d2[:, 1] - d0[:, 1] * d2[:, 0]) / den, (d1[:, 0] * d0[:, 1] - d1[:, 1] * d0[:, 0]) / den
    bc = np.stack([1 - v1 - v2, v1, v2], 1)[..., None]; uv = (U[f] * bc).sum(1); n = (N[f] * bc).sum(1); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    col = np.stack([nd.map_coordinates(T[..., i], [(1 - uv[:, 1]) * T.shape[0] - .5, uv[:, 0] * T.shape[1] - .5], order=1, mode="nearest") for i in range(3)], 1)
    li = n @ np.array([-.45, -.45, .77]); k = np.clip((li + .05) / .12, 0, 1) * .5 + np.clip((li - .45) / .12, 0, 1) * .15; lit = col * (np.array([.62, .66, .80]) * (1 - k)[:, None] + np.array([1.42, 1.36, 1.26]) * k[:, None])
    im = np.full((h, w, 3), 150.0); im[iy, ix] = np.clip(lit, 0, 255); e = nd.binary_dilation(tri < 0, iterations=2) & (tri >= 0); im[e] = (24, 18, 22)
    ims.append(im.reshape(h // s, s, w // s, s, 3).mean((1, 3)) if h % s == 0 and w % s == 0 else im[:h // s * s, :w // s * s].reshape(h // s, s, w // s, s, 3).mean((1, 3)))
Image.fromarray(np.concatenate(ims, 1).astype(np.uint8)).save(sys.argv[3])
