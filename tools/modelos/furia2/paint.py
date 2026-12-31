"""Pinta la textura de la Furia: proyecta los dibujos del grupo (con la piel llevada a rojo ocre, como decidió
el grupo), completa lo que no se ve y entinta. python paint.py <modelo.npz> <carpeta de dibujos> <salida.png> [tamaño]"""
import sys, time
import numpy as np
from numba import njit
from PIL import Image
from scipy import ndimage as nd
from scipy.spatial import cKDTree
from skimage.color import rgb2hsv
from base import *
import body, garb

MODEL, REFS, OUT = sys.argv[1:4]
SIZE = int(sys.argv[4]) if len(sys.argv) > 4 else 2048
INK = (42, 23, 18)        # marrón y no negro: el material del juego aclara el negro a un gris azulado
UP = 2
t0 = time.time()
m = np.load(MODEL)
V, F, N, PT, U, Q, names = m["v"], m["f"], m["n"], m["part"], m["uv"], m["q"], [str(s) for s in m["names"]]
fine_ = np.load(MODEL.replace(".npz", "_fine.npz"))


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


def draw(px, py, depth, w, h):
    best = np.full((h, w), 1e9, np.float32); tri = np.full((h, w), -1, np.int32); bary = np.zeros((h, w, 2), np.float32)
    raster(px.astype(np.float64), py.astype(np.float64), depth.astype(np.float64), F.astype(np.int64), w, h, best, tri, bary)
    return best, tri, bary


_, tri, ba = draw(U[:, 0] * SIZE, (1 - U[:, 1]) * SIZE, np.zeros(len(V)), SIZE, SIZE)
ty, tx = np.where(tri >= 0)
f = F[tri[ty, tx]]
b = ba[ty, tx]
b3 = np.stack([b[:, 0], b[:, 1], 1 - b[:, 0] - b[:, 1]], 1)[..., None]
mix = lambda A: (A[f] * b3).sum(1).astype(np.float32)
unit_rows = lambda a: a / (np.linalg.norm(a, axis=1, keepdims=True) + 1e-9)
pos, nor, quv = mix(V), unit_rows(mix(N)), mix(Q)
part = PT[f[:, 0]]
kind = np.array([n.split(".")[0] for n in names]); K = kind[part]
sidek = np.array([(n.split(".") + ["", ""])[1] for n in names])[part]
sel = lambda *ks: np.isin(K, ks)
print(len(pos), "puntos", f"{time.time() - t0:.0f} s")

# Normales sin arruguitas, para decidir qué dibujo le toca a cada zona.
big = np.zeros_like(N)
for i, nm in enumerate(names):
    k = np.where(PT == i)[0]
    r = {"vest": 24, "shirt": 16, "pants": 16, "lapel": 12}.get(nm, 6)
    _, j = cKDTree(V[k]).query(V[k], k=min(r, len(k)))
    same = np.clip((N[k][j] * N[k][:, None]).sum(2) - .1, 0, 1)[..., None]
    big[k] = (N[k][j] * same).sum(1)
soft = unit_rows(mix(unit_rows(big)))

SKIN, VEST, GRAY, GREEN = range(4)
FAMILY = {"head": SKIN, "arm": SKIN, "leg": SKIN, "tail": SKIN, "vest": VEST, "lapel": GRAY, "trim": GRAY, "shirt": GRAY, "pants": GREEN}
BASE = {"head": (168, 62, 38), "arm": (168, 62, 38), "leg": (164, 60, 37), "tail": (160, 58, 36), "vest": (74, 58, 47), "lapel": (128, 114, 95), "trim": (112, 100, 84), "shirt": (106, 96, 81),
        "pants": (46, 48, 38), "belt_vest": (80, 57, 42), "belt_pants": (76, 53, 39), "metal": (128, 118, 102), "cuff": (84, 78, 70), "spikes": (172, 160, 140), "wrap": (146, 131, 110),
        "horn": (172, 140, 100), "tooth_up": (236, 224, 192), "tooth_low": (236, 224, 192), "claw_hand": (214, 192, 150), "claw_foot": (214, 192, 150), "plate": (206, 187, 145),
        "scute": (204, 184, 142), "crest": (208, 178, 128), "eye": (190, 20, 30)}


def skin(lum):
    """Lleva la luz del dibujo (piel dorada) a la paleta de la Furia: rojo ocre profundo."""
    at = [0, 45, 90, 130, 165, 192, 218, 255]
    c = np.array([(18, 9, 8), (58, 18, 14), (104, 32, 22), (140, 46, 29), (166, 60, 36), (184, 72, 42), (204, 92, 54), (226, 126, 82)], float)
    return np.stack([np.interp(lum, at, c[:, i]) for i in range(3)], -1).astype(np.float32)


def family_masks(rgb):
    hsv = rgb2hsv(nd.gaussian_filter(rgb, (1.0, 1.0, 0)) / 255.0)
    h, sa, va = hsv[..., 0] * 360, hsv[..., 1], hsv[..., 2]
    back = np.abs(rgb - 198).max(2) < 14
    out = {SKIN: (h > 18) & (h < 52) & (sa > .44) & (va > .42), VEST: (h > 8) & (h < 45) & (sa > .16) & (sa < .55) & (va > .12) & (va < .43),
           GRAY: (h > 18) & (h < 56) & (sa > .07) & (sa < .38) & (va > .30) & (va < .70), GREEN: (h > 32) & (h < 150) & (sa > .05) & (va > .08) & (va < .32)}
    g = nd.generate_binary_structure(2, 1)
    for k in out:
        q = nd.binary_opening(out[k] & ~back, g, 1)
        q = nd.binary_closing(np.pad(q, 12), g, 11 if k == SKIN else 8)[12:-12, 12:-12] & ~back
        out[k] = np.clip((nd.distance_transform_edt(q) - 2.5) / 9.0, 0, 1).astype(np.float32)
    return out


views = {}
for key in ("front", "side", "back"):
    im = Image.open(f"{REFS}/ref_{key}.png").convert("RGB")
    a = np.asarray(im.resize((im.width * UP, im.height * UP), Image.LANCZOS), np.float32)
    a = np.clip(a + 0.9 * (a - nd.gaussian_filter(a, (1.6, 1.6, 0))), 0, 255)
    views[key] = (a, family_masks(a))


def coords(q, view):
    z = FLOOR - q[:, 2]
    if view == "front": return q[:, 0] + FRONT_CX, z, q[:, 1]
    if view == "back": return BACK_CX - q[:, 0], z, -q[:, 1]
    if view == "left": return q[:, 1] + SIDE_CY, z, -q[:, 0]
    return q[:, 1] + SIDE_CY, z, q[:, 0]


color = np.zeros((len(pos), 3), np.float32); weight = np.zeros(len(pos), np.float32)
fam = np.array([FAMILY.get(k, -1) for k in kind]); fam_t = fam[part]
for view, axis in {"front": (0, -1, 0), "back": (0, 1, 0), "left": (1, 0, 0), "right": (-1, 0, 0)}.items():
    img, masks = views["side" if view in ("left", "right") else view]
    H_, W_ = img.shape[:2]
    px, py, dp = coords(V, view)
    best, tri2, _ = draw(px * UP, py * UP, dp, W_, H_)
    u, v, d = coords(pos, view); u, v = u * UP - .5, v * UP - .5
    iu, iv = np.clip(np.round(u).astype(int), 0, W_ - 1), np.clip(np.round(v).astype(int), 0, H_ - 1)
    seen = d < nd.maximum_filter(best, 3)[iv, iu] + 5.0
    who = np.where(tri2 >= 0, PT[F[np.maximum(tri2, 0), 0]], -1)
    clear = np.zeros(len(pos), np.float32)
    for i in np.unique(part):
        s = part == i
        if fam[i] < 0 or not (who == i).any(): continue
        r_, c_ = np.where((who == i).any(1))[0], np.where((who == i).any(0))[0]
        r0, c0 = r_[0] - 2, c_[0] - 2
        far = nd.distance_transform_edt(who[max(r0, 0):r_[-1] + 3, max(c0, 0):c_[-1] + 3] == i)
        far = far[np.clip(iv[s] - max(r0, 0), 0, far.shape[0] - 1), np.clip(iu[s] - max(c0, 0), 0, far.shape[1] - 1)]
        lo, hi = {VEST: (12, 24), GRAY: (5, 12), GREEN: (8, 18)}.get(fam[i], (1, 6))
        clear[s] = np.clip((far - lo) / (hi - lo), 0, 1)
    w = np.clip((soft @ np.array(axis, np.float32) - .30) / .45, 0, 1) ** 2 * seen
    ok = np.zeros(len(pos), np.float32)
    for k in (SKIN, VEST, GRAY, GREEN):
        s = fam_t == k; ok[s] = masks[k][iv[s], iu[s]]
    w *= ok * clear
    if view in ("left", "right"): w[sel("head") & (pos[:, 1] < P(0, 236, 0)[1])] *= .25
    if view != "front": w[sel("tail") & (nor @ np.array(axis) < .45)] *= .3
    w[sel("trim")] = 0
    c = np.stack([nd.map_coordinates(img[..., i], [v, u], order=1, mode="nearest") for i in range(3)], 1)
    w = w ** 3
    color += c * w[:, None]; weight += w
    print(view, f"{(w > .02).mean():.2f}", f"{time.time() - t0:.0f} s")
known = np.clip(np.cbrt(weight) / .42, 0, 1); known = known * known * (3 - 2 * known)
color /= np.maximum(weight, 1e-6)[:, None]
s = fam_t == SKIN
color[s] = skin(color[s] @ np.array([.2126, .7152, .0722], np.float32) * 1.06)

q = [pos[:, 0], pos[:, 1], pos[:, 2]]
fx, fz = np.abs(pos[:, 0]), pos[:, 2]
m_ = [fx, pos[:, 1], fz]
# Boca, ojos y fosas: ahí manda el modelo.
mouth = np.minimum(ell(m_, P(0, 262, 211), (33, 44, 14)), ell(m_, P(0, 258, 218), (31, 46, 15)))
mouth = np.where(sel("head"), mouth, 99)
eye_d = np.linalg.norm(np.stack([fx, pos[:, 1], fz], 1) - body.EYE, axis=1)
known[sel("head")] *= np.clip((eye_d[sel("head")] - 13) / 5, 0, 1) * np.clip((mouth[sel("head")] - 5) / 5, 0, 1)

# Relleno: lo que ningún dibujo muestra toma el color de lo que tiene cerca.
rng = np.random.default_rng(1)
fill = np.zeros_like(color)
for i, nm in enumerate(names):
    s = np.where(part == i)[0]; basec = np.array(BASE[kind[i]], np.float32)
    lum = color[s].max(1)
    good = s[(known[s] > .9) & (lum > basec.max() * .66) & (lum < basec.max() * 1.45)] if fam[i] >= 0 else s[:0]
    if len(good) < 400: fill[s] = basec; continue
    good = rng.choice(good, min(len(good), 9000), replace=False)
    d, j = cKDTree(pos[good]).query(pos[s], k=48, workers=4)
    wt = 1 / (d + 9.0) ** 2
    near = (color[good][j] * wt[..., None]).sum(1) / wt.sum(1)[:, None]
    trust = np.clip(1.25 - d[:, 0] / 90.0, .25, 1)[:, None]
    fill[s] = near * trust + basec * (1 - trust)
brush = noise(q, (26, 26, 60), 1) * .55 + noise(q, (9, 9, 26), 2) * .45
amount = np.array([{"vest": .17, "head": .06, "arm": .06, "leg": .07, "tail": .08, "shirt": .13, "pants": .15, "lapel": .10}.get(k, .08) for k in kind])[part]
fill *= (1 + brush * amount)[:, None]
rgb = fill * (1 - known[:, None]) + color * known[:, None]
print("color", f"{time.time() - t0:.0f} s")


def over(mask, c, alpha=1.0):
    a = np.clip(mask, 0, 1)[:, None] * alpha
    rgb[:] = rgb * (1 - a) + np.array(c, np.float32) * a


line = lambda d, w: np.clip((w - d) * 1.6, 0, 1)
free = 1 - known
up = np.clip(nor[:, 2] * .5 + .5, 0, 1)
rgb *= (1 + (up - .5) * .34 * free)[:, None]
body_skin = sel("head", "arm", "leg", "tail")

# Panza de la cola, garganta y palmas: rojo más anaranjado.
fr = [tail_frame(a) for a in np.linspace(0, tail_curve(10)[1][-1], 90)]
tc = np.array([a[0] for a in fr]); tu = np.array([a[3] for a in fr]); tr = np.array([a[4] for a in fr])
_, ti = cKDTree(tc).query(pos)
t_up = ((pos - tc[ti]) * tu[ti]).sum(1) / np.maximum(tr[ti], 2)
belly = sel("tail") * np.clip((-.22 - t_up) / .12, 0, 1)
over(belly, (178, 82, 48), .62)
throat = sel("head") * np.clip((-nor[:, 2] - .15) / .4, 0, 1) * np.clip((mouth - 4) / 4, 0, 1) * np.clip((zz(196) - fz) / 12, 0, 1)
over(throat, (178, 82, 48), .5)
palm = sel("arm") * np.clip((nor * (PALM * 1.0)[None] * np.where(pos[:, :1] > 0, 1, 1)).sum(1) * 0 + ((nor[:, 0] * np.sign(pos[:, 0]) * PALM[0] + nor[:, 1] * PALM[1] + nor[:, 2] * PALM[2]) - .35) / .3, 0, 1) * np.clip((zz(505) - fz) / 12, 0, 1)
over(palm, (182, 86, 52), .55)

# Escamas: contornos quebrados sobre hombros, lomo, frente y pies (como los del dibujo de costado).
cellp = pos / np.array([1.0, 1.0, 1.15])
def scales(size, seed):
    qq = cellp / size; g0 = np.floor(qq)
    d1 = np.full(len(pos), 9., np.float32); d2 = d1.copy()
    for a in (-1, 0, 1):
        for b_ in (-1, 0, 1):
            for c in (-1, 0, 1):
                cc = g0 + [a, b_, c]
                h = np.sin(cc @ np.array([12.99, 78.23, 37.72]) + seed) * 43758.5453; h -= np.floor(h)
                o = cc + .15 + .7 * np.stack([h, (h * 17.3) % 1, (h * 91.7) % 1], 1)
                d = np.linalg.norm(qq - o, axis=1); lo = np.minimum(d, d1); d2 = np.where(d < d1, d1, np.minimum(d2, d)); d1 = lo
    return (d2 - d1) * size
big_s = scales(17, 1.0); gate = np.clip(noise(q, (30, 30, 30), 11) * 2.2 + .15, 0, 1)
where = (sel("arm") * np.clip((fz - zz(340)) / 40, 0, 1) + sel("arm") * np.clip((zz(395) - fz) / 30, 0, 1) * .7 + sel("leg") * .8
         + sel("head") * np.clip((pos[:, 1] - P(0, 262, 0)[1]) / 30, 0, 1) * np.clip((nor[:, 2] + .5) * 2, 0, 1) + sel("tail") * np.clip((t_up + .1) * 4, 0, 1))
over(where * gate * line(big_s, 1.0), INK, .62)
small_s = scales(8.5, 4.0); gate2 = np.clip(noise(q, (22, 22, 22), 23) * 2.4 - .3, 0, 1)
over(where * gate2 * line(small_s, .7), INK, .40)
over(body_skin * np.clip(noise(q, (20, 20, 20), 31) * 1.6 - .35, 0, 1), (120, 36, 24), .28)                 # manchas
over(body_skin * free * np.clip(noise(q, (16, 16, 28), 37) * 1.6 - .5, 0, 1), (206, 96, 56), .25)

# Chaleco: forro, zona rota del lomo (se ve la piel entre las placas) y tajos.
cy = np.interp(FLOOR - fz, [r for r, _ in garb.FRONT], [(f_ + b_) / 2 - SIDE_CY for (_, f_), (_, b_) in zip(garb.FRONT, garb.BACK)])
away = np.stack([pos[:, 0], pos[:, 1] - cy, 0 * fz], 1)
inside = sel("vest") & ((soft * away).sum(1) < 0)
over(inside, (54, 42, 35)); known[inside] = 0
over(inside * np.clip(np.sin(np.arctan2(pos[:, 0], pos[:, 1] - cy) * 46 + 3 * noise(q, 30, 3)) * 2 - .9, 0, 1), (84, 66, 53), .7)
outer = sel("vest") & ~inside
row = FLOOR - fz
half = np.interp(row, [138, 160, 210, 260, 300, 330, 366], [20, 50, 53, 46, 37, 27, 2]) + 5 * (zigzag(row / 400, 3, 40) - .5) * 2
spine = outer & (pos[:, 1] > 0) & (row > 130) & (row < 372)
over(spine * np.clip(half - fx + 2.6, 0, 1), INK, .95)
over(spine * np.clip(half - fx, 0, 1), (150, 54, 34)); over(spine * np.clip((half - fx) / 8, 0, 1) * np.clip(1 - (half - fx) / 9, 0, 1), (92, 28, 20), .7)
TEARS = [("vest", 1, (118, 190), (113, 240), 8), ("vest", 1, (97, 254), (88, 282), 3.6), ("vest", 1, (92, 306), (73, 351), 5.5), ("vest", -1, (84, 385), (100, 432), 5),
         ("vest", -1, (112, 300), (104, 334), 4), ("shirt", -1, (-22, 326), (34, 309), 4.6, 1), ("shirt", -1, (-26, 396), (22, 379), 4.2, 1), ("shirt", -1, (-50, 410), (-12, 421), 3.4, 1)]
for k_, face, a, b_, wd, *one in TEARS:
    a, b_ = np.array(a, float), np.array(b_, float); X_ = pos[:, 0] if one else fx
    p2 = np.stack([X_, row], 1) + 1.6 * np.stack([noise(q, 9, 41), noise(q, 9, 43)], 1)
    t = np.clip(((p2 - a) @ (b_ - a)) / ((b_ - a) @ (b_ - a)), 0, 1)
    d = np.linalg.norm(p2 - a - t[:, None] * (b_ - a), axis=1) - wd * np.sin(np.pi * np.clip(t * .94 + .03, 0, 1)) ** .75
    here = sel(k_) * (nor[:, 1] * face > .1) * (outer | sel("shirt"))
    over(here * line(d, 2.4), INK, .95); over(here * line(d, 0), (164, 60, 36)); over(here * line(d, 0) * np.clip((d + 3.5) / 2.5, 0, 1), (96, 30, 21), .8)
for a in ((88, 528, 4, 11), (77, 520, 2.6, 8), (120, 552, 3.4, 9)):      # agujeritos quemados del ruedo
    e = np.hypot((fx - a[0] + .25 * (row - a[1])) / a[2], (row - a[1]) / a[3])
    over(outer * (pos[:, 1] > 0) * np.clip((1.1 - e) * 5, 0, 1), INK, .95)

# Trazos del dibujante en la tela y el cuero.
cloth = sel("vest", "pants", "shirt") * free
st = noise(q, (7, 7, 70), 8)
over(cloth * np.clip(st * 3 - 1.7, 0, 1), INK, .55); over(cloth * np.clip(-st * 3 - 1.7, 0, 1), (120, 104, 84), .22)
le = sel("belt_vest", "belt_pants", "cuff"); gr = noise(q, (40, 40, 3.2), 8)
over(le * np.clip(gr * 3 - 1.7, 0, 1), INK, .7); over(le * np.clip(-gr * 3 - 1.3, 0, 1), (138, 104, 76), .35)
wr = sel("wrap")
over(wr * np.clip(noise(q, (12, 12, 12), 9) * 1.6 - .3, 0, 1), (100, 84, 66), .55)
hem_dirt = sel("vest", "pants") * np.clip((np.where(sel("pants"), zz(700), zz(505)) - fz) / 60, 0, 1) * np.clip(noise(q, (24, 24, 30), 6) * 1.5 + .2, 0, 1)
over(hem_dirt, (96, 72, 46), .30)
print("detalle", f"{time.time() - t0:.0f} s")

# Boca, encías, lengua y fosas.
h = sel("head")
over(h * np.clip((3.0 - mouth) / 1.6, 0, 1), (62, 14, 20))
deep = np.clip((pos[:, 1] - P(0, 232, 0)[1]) / 50, 0, 1)
over(h * np.clip((3.0 - mouth) / 1.6, 0, 1) * deep, (26, 6, 10), .85)
tongue = np.minimum(ell(m_, P(0, 246, 232), (14, 28, 5.5)), ell(m_, P(0, 227, 230), (10, 11, 4)))
over(h * np.clip((1.6 - tongue) * 1.5, 0, 1) * (nor[:, 2] > -.2), (158, 54, 62)); over(h * np.clip((1.6 - tongue) * 1.5, 0, 1) * line(np.abs(pos[:, 0]), 1.0), (84, 20, 30), .9)
for path in (body.UPPER_LIP, body.LOWER_LIP):
    lp = np.array([P(*a) for a in np.array([np.interp(np.linspace(0, len(path) - 1, 60), range(len(path)), [c[i] for c in path]) for i in range(3)]).T])
    d, _ = cKDTree(lp).query(np.stack(m_, 1)); over(h * np.clip((6.5 - d) / 2, 0, 1) * np.clip((9 - mouth) / 3, 0, 1), (118, 34, 36), .8)
nostril = chain(m_, [C(7.5, 190, 189, 2.6), C(11, 191.5, 184, 3.8), C(14, 194, 178, 2.6)])
over(h * line(nostril, 1.4), INK, .95)
# Cuenca del ojo: tinta alrededor, así la mirada se lee de lejos.
over(h * np.clip((18 - eye_d) / 5, 0, 1) * (pos[:, 1] < body.EYE[1] + 3), (84, 24, 18), .8)
over(h * np.clip((body.EYE_R + 3.4 - eye_d) / 1.4, 0, 1), INK, .97)

# Hueso: base oscura, punta clara; anillos en los cuernos; vetas y rombo del medio en las placas.
t_ = quv[:, 1]; cone_ = quv[:, 0] > 8
bone = sel("horn", "claw_hand", "claw_foot", "plate", "scute", "crest", "tooth_up", "tooth_low")
over(bone * cone_ * np.clip(1 - t_ * 2.0, 0, 1), (128, 92, 62), .75)
over(sel("horn") * np.clip((t_ - .45) / .5, 0, 1), (222, 196, 150), .75)
over(sel("tooth_up", "tooth_low") * np.clip(1 - t_ * 2.4, 0, 1), (150, 98, 70), .7)
over(sel("horn") * line(np.minimum((t_ * 9.6) % 1, 1 - (t_ * 9.6) % 1) * 15, 1.5) * (t_ < .93) * (t_ > .02), INK, .85)
over(sel("claw_foot", "claw_hand") * line(t_ * 30, 2.2), INK, .8)
pl = sel("plate", "scute") & ~cone_ & (t_ < 1.5)
wide = np.interp(t_, [0, .16, .36, .56, .74, .88, 1], [.62, .86, .96, 1.16, .74, .44, .07])
u_ = quv[:, 0]
over(pl * np.clip(1 - t_ * 2.2, 0, 1), (128, 104, 74), .7)
over(pl * np.clip((np.abs(u_) - .55) * 2.2, 0, 1), (166, 142, 104), .5)
dia = np.abs(np.abs(u_) - .30 * np.clip(np.sin(np.pi * np.clip((t_ - .12) / .80, 0, 1)), 0, 1) ** .8)
over(pl * line(dia * 26, 1.5) * (t_ > .14) * (t_ < .92), INK, .8)
over(pl * np.clip(.24 * np.sin(np.pi * np.clip((t_ - .12) / .80, 0, 1)) - np.abs(u_), 0, .1) * 10, (232, 214, 172), .7)
over(pl * line(np.abs(((u_ * 6.5 + .35 * noise(q, 12, 3)) % 1) - .5) * 9, .75) * (np.abs(u_) > .36) * (np.abs(t_ - .55 - .2 * noise(q, 10, 7)) < .16), INK, .7)
rim = np.minimum((1 - np.abs(u_)) * 26, np.minimum(t_, 1 - t_) * 42)
over((sel("plate", "scute") & ~cone_) * np.where(t_ > 1.5, 1.0, line(rim, 2.0)), INK, .85)
over(sel("plate") * cone_ * line(t_ * 34, 2.4), INK, .9)
over(sel("spikes", "crest") * line(t_ * 16, 1.6), INK, .8)
over(sel("spikes") * np.clip((t_ - .35) * 1.6, 0, 1), (214, 204, 186), .8)
over(bone * np.clip(noise(q, (5, 5, 26), 12) * 2.4 - 1.1, 0, 1), (122, 94, 64), .45)

# Tinta en los pliegues del modelo.
INKED = {"head": (.10, .20), "arm": (.055, .115), "leg": (.075, .15), "tail": (.05, .11), "wrap": (.12, .24), "vest": (.10, .18), "lapel": (.09, .17), "shirt": (.07, .13), "trim": (.12, .24),
         "pants": (.075, .14), "cuff": (.12, .22), "belt_vest": (.10, .2), "belt_pants": (.10, .2), "metal": (.14, .26)}
for i, nm in enumerate(names):
    k = kind[i]
    if k not in INKED: continue
    s = np.where((part == i) & ~((mouth < 2) & h))[0]
    d, j = cKDTree(fine_[nm + ":v"]).query(pos[s], k=4, workers=4)
    bend = fine_[nm + ":k"][j].mean(1); lo, hi = INKED[k]
    a = (np.clip((bend - lo) / (hi - lo), 0, 1) * .88)[:, None]
    rgb[s] = rgb[s] * (1 - a) + np.array(INK, np.float32) * a
    e = np.clip((-bend - lo * .9) / (hi * 1.4), 0, 1)[:, None] * {"head": .16, "arm": .14, "leg": .16, "tail": .2, "metal": .5}.get(k, .22)
    rgb[s] = rgb[s] * (1 - e) + np.minimum(rgb[s] * 1.45 + 12, 255) * e

# Ojos: rojos, con pupila de reptil.
for sg, nm in ((1, "eye.L"), (-1, "eye.R")):
    s = np.where(part == names.index(nm))[0]
    r = pos[s] - body.EYE * [sg, 1, 1]
    gx, gz = r[:, 0] - sg * .6, r[:, 2] + 1.2
    col = np.tile(np.array([176, 10, 26], np.float32), (len(s), 1))
    def put(mask, cc, al=1.0):
        a = np.clip(mask, 0, 1)[:, None] * al
        col[:] = col * (1 - a) + np.array(cc, np.float32) * a
    put(np.clip((7.0 - np.hypot(gx, gz)) / 4, 0, 1), (246, 44, 40)); put(np.clip((4.6 - np.hypot(gx, gz)) / 3, 0, 1), (255, 128, 70), .75)
    put(np.clip((1.15 * np.clip(1 - (gz / 7.5) ** 2, 0, 1) - np.abs(gx)) * 2.5 + .3, 0, 1) * (np.abs(gz) < 7), (14, 4, 6))
    put(np.clip((1.3 - np.hypot(gx + 2.4 , gz - 2.4)) * 3, 0, 1), (255, 236, 220))
    rgb[s] = col
print("tinta", f"{time.time() - t0:.0f} s")

# Ajuste final para el material del juego, que aclara y satura.
GRADE = {"head": (.90, .2), "arm": (.90, .2), "leg": (.90, .2), "tail": (.90, .2), "vest": (.70, .7), "lapel": (.78, .6), "trim": (.7, .5), "shirt": (.76, .8), "pants": (.92, .8), "wrap": (.85, .5),
         "belt_vest": (.75, .5), "belt_pants": (.75, .5), "plate": (.86, 0), "scute": (.86, 0), "horn": (.88, 0), "claw_foot": (.88, 0), "claw_hand": (.88, 0)}
for k, (tone, even) in GRADE.items():
    s = np.where(K == k)[0]
    if k == "vest": s = s[~((np.clip(half - fx + 3, 0, 1) > 0) & spine)[s]]
    lum = rgb[s] @ np.array([.2126, .7152, .0722], np.float32)
    tint = np.median(rgb[s] / np.maximum(lum, 1)[:, None], 0)
    special = np.clip((rgb[s][:, 0] / np.maximum(rgb[s][:, 1], 1) - 1.9) * 3, 0, 1)[:, None] if fam_t[s[0]] in (VEST, GRAY) else 0     # la piel de los tajos no se apaga
    ev = even * (1 - special)
    rgb[s] = (rgb[s] * (1 - ev) + lum[:, None] * tint * ev) * tone

lum = rgb @ np.array([.2126, .7152, .0722], np.float32)
k_ = np.where(sel("eye") | ((mouth < 3) & sel("head")), 0, np.clip((38 - lum) / 14, 0, 1))[:, None]
rgb = rgb * (1 - k_) + np.array(INK, np.float32) * k_              # la tinta, siempre cálida
tajo = sel("vest", "shirt", "lapel") & (rgb[:, 0] > rgb[:, 1] * 2.1)
rgb[tajo] *= 1.3                                                    # la piel que asoma no se apaga con la tela
for ks, dark in ((("vest", "shirt", "belt_vest", "belt_pants", "cuff"), (56, 39, 30)), (("pants",), (46, 45, 34))):
    k_ = (sel(*ks) & ~tajo) * np.clip((45 - rgb @ np.array([.2126, .7152, .0722], np.float32)) / 12, 0, 1)
    rgb = rgb * (1 - k_[:, None]) + np.array(dark, np.float32) * k_[:, None]
# La piel, más honda y más ocre: el material la llevaba a un rojo salmón.
skin_like = body_skin | ((rgb[:, 0] > rgb[:, 1] * 2.1) & ~sel("eye"))
rgb[skin_like] *= np.array([.80, .91, .84], np.float32)

img = np.zeros((SIZE, SIZE, 3), np.float32); img[ty, tx] = np.clip(rgb, 0, 255)
hole = np.ones((SIZE, SIZE), bool); hole[ty, tx] = False
_, (iy, ix) = nd.distance_transform_edt(hole, return_indices=True)
Image.fromarray(img[iy, ix].astype(np.uint8)).save(OUT)
print("textura", f"{time.time() - t0:.0f} s")
