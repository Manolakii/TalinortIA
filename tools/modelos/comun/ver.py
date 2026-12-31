"""Vista rápida de las piezas contra los dibujos, sin abrir Blender:
python ver.py <raw> <alineados> <salida.png> <piezas|*> <vistas: front,left,right,back,3q,3qb,cara...> [zoom x0 y0 x1 y1]"""
import sys, glob, os
import numpy as np
from numba import njit
from PIL import Image
CX, FLOOR = 512.0, 960.0


@njit(cache=True)
def raster(px, py, dp, f, w, h, best, tri):
    for t in range(f.shape[0]):
        a, b, c = f[t]; x0, y0, x1, y1, x2, y2 = px[a], py[a], px[b], py[b], px[c], py[c]
        den = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2)
        if abs(den) < 1e-9: continue
        for y in range(max(int(min(y0, y1, y2)), 0), min(int(max(y0, y1, y2)) + 2, h)):
            for x in range(max(int(min(x0, x1, x2)), 0), min(int(max(x0, x1, x2)) + 2, w)):
                u = ((y1 - y2) * (x + .5 - x2) + (x2 - x1) * (y + .5 - y2)) / den; v = ((y2 - y0) * (x + .5 - x2) + (x0 - x2) * (y + .5 - y2)) / den; q = 1 - u - v
                if u < 0 or v < 0 or q < 0: continue
                d = u * dp[a] + v * dp[b] + q * dp[c]
                if d < best[y, x]: best[y, x] = d; tri[y, x] = t


def view(V, N, F, col, how, box, z):
    x0, y0, x1, y1 = box; w, h = int((x1 - x0) * z), int((y1 - y0) * z)
    yaw, pit = {"front": (0, 0), "left": (90, 0), "right": (-90, 0), "back": (180, 0), "3q": (35, 15), "3qr": (-35, 15), "3qb": (145, 15), "3qbr": (-145, 15), "top": (0, 55), "abajo": (25, -30)}[how]
    a, b = np.radians(yaw), np.radians(pit)
    X = V[:, 0] * np.cos(a) + V[:, 1] * np.sin(a); Y = -V[:, 0] * np.sin(a) + V[:, 1] * np.cos(a)
    c = 480.0; Z = V[:, 2] - c; U, D = Z * np.cos(b) + Y * np.sin(b), Y * np.cos(b) - Z * np.sin(b)
    px, py = (CX + X - x0) * z, (FLOOR - c - U - y0) * z
    best = np.full((h, w), 1e9); tri = np.full((h, w), -1, np.int64); raster(px.astype(float), py.astype(float), D.astype(float), F.astype(np.int64), w, h, best, tri)
    n = N[F].mean(1); n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    nx = n[:, 0] * np.cos(a) + n[:, 1] * np.sin(a); ny = -n[:, 0] * np.sin(a) + n[:, 1] * np.cos(a); nu, nd_ = n[:, 2] * np.cos(b) + ny * np.sin(b), ny * np.cos(b) - n[:, 2] * np.sin(b)
    li = .32 + .68 * np.clip(-nx * .45 + nu * .55 - nd_ * .7, 0, 1); im = np.full((h, w, 3), 205.0); m = tri >= 0
    im[m] = col[tri[m]] * li[tri[m]][:, None]
    e = np.zeros((h, w), bool); jump = lambda a_, b_: np.abs(np.where(a_ > 1e8, 1e4, a_) - np.where(b_ > 1e8, 1e4, b_)) > 7
    e[1:] |= jump(best[1:], best[:-1]); e[:, 1:] |= jump(best[:, 1:], best[:, :-1]); im[e] = 25
    return im.astype(np.uint8)


if __name__ == "__main__":
    raw, al, out, what, views = sys.argv[1:6]; rest = sys.argv[6:]
    z = float(rest[0]) if rest else 1.0; box = tuple(int(v) for v in rest[1:5]) if len(rest) > 4 else (200, 20, 824, 980)
    files = sorted(glob.glob(f"{raw}/*.npz")); names = [os.path.basename(f)[:-4] for f in files]
    pick = [n for n in names if what == "*" or any(n == w or n.split(".")[0] == w for w in what.split(","))]
    pal = np.array([(196, 150, 120), (150, 170, 110), (130, 150, 190), (190, 170, 90), (170, 120, 170), (110, 170, 170), (200, 120, 110), (150, 150, 150), (210, 190, 150), (120, 130, 90)], float)
    vs, ns, fs, cs, at = [], [], [], [], 0
    for n in pick:
        d = np.load(f"{raw}/{n}.npz"); vs.append(d["v"]); ns.append(d["n"]); fs.append(d["f"] + at); at += len(d["v"]); cs.append(np.tile(pal[sum(map(ord, n.split(".")[0])) * 7 % 10] * 1.15, (len(d["f"]), 1)))
    V, N, Fc, col = np.concatenate(vs), np.concatenate(ns), np.concatenate(fs), np.concatenate(cs); ims = []
    for h in views.split(","):
        im = view(V, N, Fc, col, h, box, z); p = f"{al}/al_{h}.png"
        if os.path.exists(p):
            r = Image.open(p).convert("RGB").resize((int(1024 * z), int(1024 * z)), Image.LANCZOS).crop([int(v * z) for v in box]); r = np.asarray(r)
            ims.append(r); edge = (np.abs(im.astype(int) - 25).max(2) == 0); ov = r.copy(); ov[edge] = (255, 0, 60); ims.append(ov) if "o" in rest[5:] else None
        ims.append(im)
    hh = max(i.shape[0] for i in ims); Image.fromarray(np.concatenate([np.pad(i, ((0, hh - i.shape[0]), (0, 0), (0, 0))) for i in ims], 1)).save(out)
