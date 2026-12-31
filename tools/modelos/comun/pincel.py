"""Pintura común de los modelos: proyecta los dibujos del grupo sobre la malla, completa lo que no se ve y entinta.
Lo usa el paint.py de cada personaje: python paint.py <modelo.npz> <dibujos alineados> <salida.png> [tamaño]"""
import sys, time, os
from numba import njit
from PIL import Image
from scipy.spatial import cKDTree
from skimage.color import rgb2hsv
from forma import *

MODEL, REFS, OUT = sys.argv[1:4]
SIZE = int(sys.argv[4]) if len(sys.argv) > 4 else 2048
INK = (42, 23, 18)        # marrón y no negro: el material del juego aclara el negro a un gris azulado
LUM = np.array([.2126, .7152, .0722], np.float32)
t0 = time.time()
m = np.load(MODEL)
V, FC, N, PT, U, Q, names = m["v"], m["f"], m["n"], m["part"], m["uv"], m["q"], [str(s) for s in m["names"]]
fine_ = np.load(MODEL.replace(".npz", "_fine.npz"))
say = lambda *a: print(*a, f"{time.time() - t0:.0f} s", flush=True)


@njit(cache=True)
def raster(px, py, depth, faces, w, h, best, tri, bary):
    for t in range(faces.shape[0]):
        a, b, c = faces[t]
        x0, y0, x1, y1, x2, y2 = px[a], py[a], px[b], py[b], px[c], py[c]
        den = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2)
        if abs(den) < 1e-9: continue
        for y in range(max(int(min(y0, y1, y2)), 0), min(int(max(y0, y1, y2)) + 2, h)):
            for x in range(max(int(min(x0, x1, x2)), 0), min(int(max(x0, x1, x2)) + 2, w)):
                u = ((y1 - y2) * (x + .5 - x2) + (x2 - x1) * (y + .5 - y2)) / den
                v = ((y2 - y0) * (x + .5 - x2) + (x0 - x2) * (y + .5 - y2)) / den
                q = 1 - u - v
                if u < -1e-4 or v < -1e-4 or q < -1e-4: continue
                d = u * depth[a] + v * depth[b] + q * depth[c]
                if d < best[y, x]: best[y, x] = d; tri[y, x] = t; bary[y, x, 0] = u; bary[y, x, 1] = v


def draw(px, py, depth, w, h, faces=None):
    best = np.full((h, w), 1e9, np.float32); tri = np.full((h, w), -1, np.int32); bary = np.zeros((h, w, 2), np.float32)
    raster(px.astype(np.float64), py.astype(np.float64), depth.astype(np.float64), (FC if faces is None else faces).astype(np.int64), w, h, best, tri, bary)
    return best, tri, bary


_, tri, ba = draw(U[:, 0] * SIZE, (1 - U[:, 1]) * SIZE, np.zeros(len(V)), SIZE, SIZE)
ty, tx = np.where(tri >= 0)
f = FC[tri[ty, tx]]
b = ba[ty, tx]
b3 = np.stack([b[:, 0], b[:, 1], 1 - b[:, 0] - b[:, 1]], 1)[..., None]
mix = lambda A: (A[f] * b3).sum(1).astype(np.float32)
unit_rows = lambda a: a / (np.linalg.norm(a, axis=1, keepdims=True) + 1e-9)
pos, nor, quv = mix(V), unit_rows(mix(N)), mix(Q)
part = PT[f[:, 0]]
kind = np.array([n.split(".")[0] for n in names]); K = kind[part]
sidek = np.array([(n.split(".") + ["", ""])[1] for n in names])[part]
X, Y, Z = pos.T; row, col, ax = FLOOR - Z, Y + CX, np.abs(X)
q = [X, Y, Z]; m_ = [ax, Y, Z]
known = np.zeros(len(pos), np.float32); color = np.zeros((len(pos), 3), np.float32); rgb = np.zeros((len(pos), 3), np.float32)
sel = lambda *ks: np.isin(K, ks)
line = lambda d, w: np.clip((w - d) * 1.6, 0, 1)
say(len(pos), "puntos")


def over(mask, c, alpha=1.0):
    mask = np.asarray(mask); w = np.flatnonzero(mask > 0)
    if not len(w): return
    a = np.clip(mask[w], 0, 1).astype(np.float32)[:, None] * alpha; rgb[w] = rgb[w] * (1 - a) + np.array(c, np.float32) * a


def soft_normals(near={}):
    """Normales sin arruguitas, para decidir qué dibujo le toca a cada zona."""
    big = np.zeros_like(N)
    for i, nm in enumerate(names):
        k = np.where(PT == i)[0]; _, j = cKDTree(V[k]).query(V[k], k=min(near.get(kind[i], 6), len(k)), workers=4)
        same = np.clip((N[k][j] * N[k][:, None]).sum(2) - .1, 0, 1)[..., None]; big[k] = (N[k][j] * same).sum(1)
    return unit_rows(mix(unit_rows(big)))


def clean(mask, back, close=8, inset=2.5, fade=9.0):
    """Mancha de un color del dibujo: tapa las rayas de tinta, saca el fondo y deja un margen."""
    g = nd.generate_binary_structure(2, 1); a = nd.binary_opening(mask & ~back, g, 1); a = nd.binary_closing(np.pad(a, 14), g, close)[14:-14, 14:-14] & ~back
    return np.clip((nd.distance_transform_edt(a) - inset) / fade, 0, 1).astype(np.float32)


def coords(p, view):
    z = FLOOR - p[:, 2]
    if view == "front": return CX + p[:, 0], z, p[:, 1]
    if view == "back": return CX - p[:, 0], z, -p[:, 1]
    if view == "left": return CX + p[:, 1], z, -p[:, 0]
    return CX - p[:, 1], z, p[:, 0]


AXES = {"front": (0, -1, 0), "back": (0, 1, 0), "left": (1, 0, 0), "right": (-1, 0, 0)}


def project(family, masks, clear={}, tweak=None, soft=None, views=("front", "back", "left", "right"), background=None, lo=.30):
    """family: pieza -> familia de color; masks(rgb, hsv, fondo) -> {familia: máscara}; clear: familia -> margen contra el borde de la pieza."""
    global known, color
    soft = soft_normals() if soft is None else soft; fam = np.array([family.get(k, "") for k in kind]); fam_t = fam[part]; weight = np.zeros(len(pos), np.float32); acc = np.zeros((len(pos), 3), np.float32)
    for view in views:
        img = np.asarray(Image.open(f"{REFS}/al_{view}.png").convert("RGB"), np.float32); H_, W_ = img.shape[:2]; UP = W_ / 1024
        sm = nd.gaussian_filter(img, (1, 1, 0)); bg = np.median(np.concatenate([img[:40].reshape(-1, 3), img[:, :30].reshape(-1, 3)]), 0) if background is None else np.array(background); back = np.abs(img - bg).max(2) < 14
        ms = masks(sm, rgb2hsv(sm / 255), back)
        px, py, dp = coords(V, view); best, tri2, _ = draw(px * UP, py * UP, dp, W_, H_)
        u, v, d = coords(pos, view); u, v = u * UP - .5, v * UP - .5; iu, iv = np.clip(np.round(u).astype(int), 0, W_ - 1), np.clip(np.round(v).astype(int), 0, H_ - 1)
        seen = d < nd.maximum_filter(best, 3)[iv, iu] + 5.0; who = np.where(tri2 >= 0, PT[FC[np.maximum(tri2, 0), 0]], -1); cl = np.zeros(len(pos), np.float32); ok = cl.copy()
        for i in np.unique(part):
            if not fam[i] or not (who == i).any(): continue
            s = part == i; r_, c_ = np.where((who == i).any(1))[0], np.where((who == i).any(0))[0]; r0, c0 = max(r_[0] - 2, 0), max(c_[0] - 2, 0)
            far = nd.distance_transform_edt(who[r0:r_[-1] + 3, c0:c_[-1] + 3] == i); far = far[np.clip(iv[s] - r0, 0, far.shape[0] - 1), np.clip(iu[s] - c0, 0, far.shape[1] - 1)]
            a_, b_ = clear.get(fam[i], (3, 10)); cl[s] = np.clip((far - a_) / (b_ - a_), 0, 1); ok[s] = ms[fam[i]][iv[s], iu[s]]
        w = np.clip((soft @ np.array(AXES[view], np.float32) - lo) / .45, 0, 1) ** 2 * seen * ok * cl
        if tweak is not None: w = tweak(view, w)
        c = np.stack([nd.map_coordinates(img[..., i], [v, u], order=1, mode="nearest") for i in range(3)], 1); w = w ** 3; acc += c * w[:, None]; weight += w
        say(view, f"{(w > .02).mean():.2f}")
    k = np.clip(np.cbrt(weight) / .42, 0, 1); known[:] = k * k * (3 - 2 * k); say("cubierto", {n: round(float(known[K == n].mean()), 2) for n in family}); color[:] = acc / np.maximum(weight, 1e-6)[:, None]
    return fam_t


def fill(base, family, amount={}, seed=1, reach=90.0):
    """Lo que ningún dibujo muestra toma el color de lo que tiene cerca; el resto, su color base con pinceladas."""
    rng = np.random.default_rng(seed); out = np.zeros_like(color)
    for i in range(len(names)):
        s = np.where(part == i)[0]; bc = np.array(base[kind[i]], np.float32); lum = color[s].max(1)
        good = s[(known[s] > .9) & (lum > bc.max() * .66) & (lum < bc.max() * 1.45)] if family.get(kind[i]) else s[:0]
        if len(good) < 400: out[s] = bc; continue
        good = rng.choice(good, min(len(good), 9000), replace=False); d, j = cKDTree(pos[good]).query(pos[s], k=48, workers=4); wt = 1 / (d + 9.0) ** 2
        near = (color[good][j] * wt[..., None]).sum(1) / wt.sum(1)[:, None]; trust = np.clip(1.25 - d[:, 0] / reach, .25, 1)[:, None]; out[s] = near * trust + bc * (1 - trust)
    brush = noise(q, (26, 26, 60), 1) * .55 + noise(q, (9, 9, 26), 2) * .45
    out *= (1 + brush * np.array([amount.get(k, .10) for k in kind])[part])[:, None]
    rgb[:] = out * (1 - known[:, None]) + color * known[:, None]
    up = np.clip(nor[:, 2] * .5 + .5, 0, 1); rgb[:] *= (1 + (up - .5) * .34 * (1 - known))[:, None]; say("color")


def crease(inked, light={}, skip=None):
    """Tinta en los pliegues del modelo y filo claro en los cantos."""
    for i, nm in enumerate(names):
        k = kind[i]
        if k not in inked or nm + ":v" not in fine_: continue
        s = np.where((part == i) & (True if skip is None else ~skip))[0]; d, j = cKDTree(fine_[nm + ":v"]).query(pos[s], k=4, workers=4); bend = fine_[nm + ":k"][j].mean(1); lo, hi = inked[k]
        a = (np.clip((bend - lo) / (hi - lo), 0, 1) * .88)[:, None]; rgb[s] = rgb[s] * (1 - a) + np.array(INK, np.float32) * a
        e = np.clip((-bend - lo * .9) / (hi * 1.4), 0, 1)[:, None] * light.get(k, .22); rgb[s] = rgb[s] * (1 - e) + np.minimum(rgb[s] * 1.45 + 12, 255) * e
    say("tinta")


def grade(table, keep=None):
    """Tono final por pieza: (multiplicador, cuánto emparejar el color)."""
    for k, (tone, even_) in table.items():
        s = np.where((K == k) & (True if keep is None else ~keep))[0]
        if not len(s): continue
        lum = rgb[s] @ LUM; tint = np.median(rgb[s] / np.maximum(lum, 1)[:, None], 0); rgb[s] = (rgb[s] * (1 - even_) + lum[:, None] * tint * even_) * tone


def warm(skip, limit=38, ink=INK):
    """La tinta y las sombras hondas, siempre cálidas."""
    k = np.where(skip, 0, np.clip((limit - rgb @ LUM) / 14, 0, 1))[:, None]; rgb[:] = rgb * (1 - k) + np.array(ink, np.float32) * k


def cells(p, size, seed):
    """Escamas: distancia a la junta más cercana."""
    qq = p / size; g0 = np.floor(qq); d1 = np.full(len(p), 9., np.float32); d2 = d1.copy()
    for a in (-1, 0, 1):
        for b_ in (-1, 0, 1):
            for c in (-1, 0, 1):
                cc = g0 + [a, b_, c]; h = np.sin(cc @ np.array([12.99, 78.23, 37.72]) + seed) * 43758.5453; h -= np.floor(h)
                o = cc + .15 + .7 * np.stack([h, (h * 17.3) % 1, (h * 91.7) % 1], 1); d = np.linalg.norm(qq - o, axis=1); lo = np.minimum(d, d1); d2 = np.where(d < d1, d1, np.minimum(d2, d)); d1 = lo
    return (d2 - d1) * size


def bone(where, dark, light, tip=None):
    """Dientes, garras y cuernos: base oscura, punta clara."""
    t = quv[:, 1]; over(where, light); over(where * np.clip(1 - t * 2.2, 0, 1), dark, .8)
    if tip is not None: over(where * np.clip((t - .5) * 2, 0, 1), tip, .7)
    over(where * line(t * 30, 2.0), INK, .8)


def save():
    img = np.zeros((SIZE, SIZE, 3), np.float32); img[ty, tx] = np.clip(rgb, 0, 255); hole = np.ones((SIZE, SIZE), bool); hole[ty, tx] = False
    _, (iy, ix) = nd.distance_transform_edt(hole, return_indices=True); Image.fromarray(img[iy, ix].astype(np.uint8)).save(OUT); say("textura")


def edges(limit=28.0, step=1.6):
    """Para piezas armadas punto por punto: distancia al canto que sobresale y al rincón más cercanos de la misma pieza."""
    out, inn = np.full(len(pos), 99.0, np.float32), np.full(len(pos), 99.0, np.float32); lim = np.cos(np.radians(limit))
    for i in range(len(names)):
        fi = FC[PT[FC[:, 0]] == i]; s = np.flatnonzero(part == i)
        if not len(s) or not len(fi): continue
        vi, inv = np.unique(np.round(V[np.unique(fi)], 2), axis=0, return_inverse=True); m_id = np.zeros(len(V), int); m_id[np.unique(fi)] = inv.reshape(-1); w = m_id[fi]; a = vi[w]; n = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]); ln = np.linalg.norm(n, axis=1); ok = ln > 1e-6; w, a, n = w[ok], a[ok], n[ok] / ln[ok][:, None]; c = a.mean(1)
        e = np.concatenate([w[:, [0, 1]], w[:, [1, 2]], w[:, [2, 0]]]); t = np.tile(np.arange(len(w)), 3); key = np.sort(e, 1); o = np.lexsort((key[:, 1], key[:, 0])); key, t = key[o], t[o]; j = np.flatnonzero((key[1:] == key[:-1]).all(1)); t1, t2 = t[j], t[j + 1]; bend = (n[t1] * n[t2]).sum(1) < lim; j, t1, t2 = j[bend], t1[bend], t2[bend]
        if not len(j): continue
        conv = (n[t1] * (c[t2] - c[t1])).sum(1) < 0; p0, p1 = vi[key[j, 0]], vi[key[j, 1]]
        for pick, d in ((conv, out), (~conv, inn)):
            if not pick.any(): continue
            pts = []
            for q0, q1 in zip(p0[pick], p1[pick]): k = max(int(np.linalg.norm(q1 - q0) / step), 1); pts.append(q0 + (q1 - q0) * np.linspace(0, 1, k + 1)[:, None])
            d[s] = cKDTree(np.concatenate(pts)).query(pos[s], workers=4)[0]
    return out, inn


def shade_near(reach=26.0, power=.75, k=24):
    """Sombra pintada donde otra pieza queda cerca y por delante (rincones, apoyos, debajo de las chapas)."""
    g = np.random.default_rng(3); pick = g.choice(len(pos), min(len(pos), 160000), replace=False); tr = cKDTree(pos[pick]); d, j = tr.query(pos + nor * reach * .30, k=k, distance_upper_bound=reach, workers=4)
    miss = j == len(pick); j = np.where(miss, 0, j); v = pos[pick][j] - pos[:, None]; r = np.linalg.norm(v, axis=2) + 1e-6; front = np.clip((v * nor[:, None]).sum(2) / r - .25, 0, 1) * (part[pick][j] != part[:, None]) * ~miss; return np.clip(front.mean(1) * 2.4, 0, 1) * power
