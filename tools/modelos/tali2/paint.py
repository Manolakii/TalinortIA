"""Pinta la textura: proyecta los dibujos del grupo, completa lo que no se ve en ninguno y le suma tinta.
python paint.py <modelo.npz> <carpeta con ref_front/side/back.png> <salida.png> [tamaño]"""
import sys, time
import numpy as np
from numba import njit
from PIL import Image
from scipy import ndimage as nd
from scipy.spatial import cKDTree
from skimage.color import rgb2hsv
import head
from sdf import FRONT_CX, SIDE_CY, FLOOR, noise, zz

MODEL, REFS, OUT = sys.argv[1:4]
SIZE = int(sys.argv[4]) if len(sys.argv) > 4 else 2048
BACK_CX = 514.0
INK = (24, 17, 14)
UP = 2  # los dibujos se agrandan antes de usarlos
t0 = time.time()
m = np.load(MODEL)
V, F, N, P, U, names = m["v"], m["f"], m["n"], m["part"], m["uv"], [str(s) for s in m["names"]]
fine = np.load(MODEL.replace(".npz", "_fine.npz"))


@njit(cache=True)
def raster(px, py, depth, faces, w, h, best, tri, bary):
    for t in range(faces.shape[0]):
        a, b, c = faces[t]
        x0, y0, x1, y1, x2, y2 = px[a], py[a], px[b], py[b], px[c], py[c]
        den = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2)
        if abs(den) < 1e-9:
            continue
        for y in range(max(int(min(y0, y1, y2)), 0), min(int(max(y0, y1, y2)) + 2, h)):
            for x in range(max(int(min(x0, x1, x2)), 0), min(int(max(x0, x1, x2)) + 2, w)):
                u = ((y1 - y2) * (x + .5 - x2) + (x2 - x1) * (y + .5 - y2)) / den
                v = ((y2 - y0) * (x + .5 - x2) + (x0 - x2) * (y + .5 - y2)) / den
                q = 1 - u - v
                if u < -1e-4 or v < -1e-4 or q < -1e-4:
                    continue
                d = u * depth[a] + v * depth[b] + q * depth[c]
                if d < best[y, x]:
                    best[y, x] = d; tri[y, x] = t; bary[y, x, 0] = u; bary[y, x, 1] = v


def draw(px, py, depth, w, h):
    best = np.full((h, w), 1e9, np.float32); tri = np.full((h, w), -1, np.int32); bary = np.zeros((h, w, 2), np.float32)
    raster(px.astype(np.float64), py.astype(np.float64), depth.astype(np.float64), F.astype(np.int64), w, h, best, tri, bary)
    return best, tri, bary


# Cada punto de la textura: dónde está en el cuerpo, para dónde mira y de qué pieza es.
_, tri, ba = draw(U[:, 0] * SIZE, (1 - U[:, 1]) * SIZE, np.zeros(len(V)), SIZE, SIZE)
ty, tx = np.where(tri >= 0)
f = F[tri[ty, tx]]
b = ba[ty, tx]
b3 = np.stack([b[:, 0], b[:, 1], 1 - b[:, 0] - b[:, 1]], 1)[..., None]
pos = (V[f] * b3).sum(1).astype(np.float32)
nor = (N[f] * b3).sum(1).astype(np.float32)
nor /= np.linalg.norm(nor, axis=1, keepdims=True) + 1e-9
part = P[f[:, 0]]
print(len(pos), "puntos", f"{time.time() - t0:.0f} s")

# Normales sin las arruguitas, para decidir qué dibujo le toca a cada zona.
big = np.zeros_like(N)
for i, nm in enumerate(names):
    k = np.where(P == i)[0]
    r = {"fur": 48, "coat": 24, "shirt": 16, "pants": 16}.get(nm, 6)
    _, j = cKDTree(V[k]).query(V[k], k=min(r, len(k)))
    same = np.clip((N[k][j] * N[k][:, None]).sum(2) - .1, 0, 1)[..., None]   # sin mezclar el revés de la tela
    big[k] = (N[k][j] * same).sum(1)
big /= np.linalg.norm(big, axis=1, keepdims=True) + 1e-9
soft = (big[f] * b3).sum(1)
soft /= np.linalg.norm(soft, axis=1, keepdims=True) + 1e-9

SKIN, FUR, COAT, GREEN, LEATHER, GRAY, METAL = range(7)
FAMILY = {"head": SKIN, "arm": SKIN, "foot": SKIN, "wrap": GRAY, "cuff": METAL, "spikes": METAL, "sole": COAT, "rope": COAT, "coat": COAT,
          "fur": FUR, "belt_coat": LEATHER, "strap_coat": LEATHER, "pocket": GRAY, "button": GRAY, "epaulet": COAT, "shirt": GREEN,
          "pants": GREEN, "strap_cuffs": LEATHER, "strap_leg": LEATHER, "pad": GREEN, "belt_pants": LEATHER, "metal": METAL}
BASE = {"head": (222, 168, 82), "arm": (222, 168, 82), "foot": (218, 163, 82), "wrap": (134, 124, 112), "cuff": (62, 62, 58), "spikes": (150, 150, 142),
        "sole": (82, 66, 56), "rope": (112, 92, 74), "coat": (76, 62, 50), "fur": (158, 144, 112), "belt_coat": (84, 66, 53), "strap_coat": (104, 74, 48),
        "pocket": (140, 130, 112), "button": (142, 132, 114), "epaulet": (84, 68, 54), "shirt": (44, 52, 36), "pants": (44, 54, 40),
        "strap_cuffs": (92, 72, 58), "strap_leg": (98, 74, 54), "pad": (58, 68, 42), "belt_pants": (88, 68, 54), "metal": (140, 138, 134),
        "lid": (206, 152, 76)}
# Piezas que se pintan a mano (los dibujos las muestran chiquitas o tapadas).
BY_HAND = {"cuff", "spikes", "sole", "rope", "metal", "button", "epaulet", "strap_cuffs", "foot", "belt_pants", "strap_leg", "belt_coat", "pocket", "wrap"}


def family_masks(rgb):
    s = nd.gaussian_filter(rgb, (1.0, 1.0, 0))
    hsv = rgb2hsv(s / 255.0)
    h, sa, va = hsv[..., 0] * 360, hsv[..., 1], hsv[..., 2]
    back = (np.abs(rgb - 204).max(2) < 14)
    out = {}
    out[SKIN] = (h > 18) & (h < 50) & (sa > .42) & (va > .5)
    out[FUR] = (h > 25) & (h < 60) & (sa > .14) & (sa < .42) & (va > .42)
    out[COAT] = (h > 12) & (h < 60) & (sa > .14) & (sa < .62) & (va > .17) & (va < .46)
    out[GREEN] = (h > 55) & (h < 170) & (sa > .1) & (va > .11) & (va < .5)
    out[LEATHER] = (h > 12) & (h < 45) & (sa > .3) & (va > .22) & (va < .6)
    out[GRAY] = (sa < .3) & (va > .3) & (va < .72)
    out[METAL] = (sa < .25) & (va > .2)
    grow = nd.generate_binary_structure(2, 1)
    for k in out:
        q = nd.binary_opening(out[k] & ~back, grow, 1)
        q = nd.binary_closing(np.pad(q, 12), grow, 11)[12:-12, 12:-12] & ~back
        out[k] = np.clip((nd.distance_transform_edt(q) - 2.5) / 9.0, 0, 1).astype(np.float32)   # borde suave
    return out


views = {}
for key, file in (("front", "ref_front.png"), ("side", "ref_side.png"), ("back", "ref_back.png")):
    im = Image.open(f"{REFS}/{file}").convert("RGB")
    im = im.resize((im.width * UP, im.height * UP), Image.LANCZOS)
    a = np.asarray(im, np.float32)
    a = np.clip(a + 0.9 * (a - nd.gaussian_filter(a, (1.6, 1.6, 0))), 0, 255)
    views[key] = (a, family_masks(a))
print("dibujos", f"{time.time() - t0:.0f} s")


def coords(q, view):
    z = FLOOR - q[:, 2]
    if view == "front": return q[:, 0] + FRONT_CX, z, q[:, 1]
    if view == "back": return BACK_CX - q[:, 0], z, -q[:, 1]
    if view == "left": return q[:, 1] + SIDE_CY, z, -q[:, 0]
    return q[:, 1] + SIDE_CY, z, q[:, 0]


AXIS = {"front": (0, -1, 0), "back": (0, 1, 0), "left": (1, 0, 0), "right": (-1, 0, 0)}
color = np.zeros((len(pos), 3), np.float32)
weight = np.zeros(len(pos), np.float32)
kind = np.array([n.split(".")[0] for n in names])
fam = np.array([FAMILY.get(k, -1) for k in kind])
hand_painted = np.array([k in BY_HAND or k in ("eye", "lid") for k in kind])
for view, axis in AXIS.items():
    img, masks = views["side" if view in ("left", "right") else view]
    H, W = img.shape[:2]
    px, py, dp = coords(V, view)
    best, tri2, _ = draw(px * UP, py * UP, dp, W, H)
    u, v, d = coords(pos, view)
    u, v = u * UP - .5, v * UP - .5
    iu, iv = np.clip(np.round(u).astype(int), 0, W - 1), np.clip(np.round(v).astype(int), 0, H - 1)
    seen = d < nd.maximum_filter(best, 3)[iv, iu] + 5.0
    # Cerca de donde otra pieza tapa a esta, el dibujo muestra a la otra: ahí no se copia.
    who = np.where(tri2 >= 0, P[F[np.maximum(tri2, 0), 0]], -1)
    clear = np.zeros(len(pos), np.float32)
    for i in np.unique(part):
        s = part == i
        if hand_painted[i] or not (who == i).any():
            continue
        r_, c_ = np.where((who == i).any(1))[0], np.where((who == i).any(0))[0]
        r0, c0 = r_[0] - 2, c_[0] - 2
        far = nd.distance_transform_edt(who[r0:r_[-1] + 3, c0:c_[-1] + 3] == i)
        far = far[np.clip(iv[s] - r0, 0, far.shape[0] - 1), np.clip(iu[s] - c0, 0, far.shape[1] - 1)]
        lo, hi = (12, 24) if kind[i] == "coat" else (1, 5)
        clear[s] = np.clip((far - lo) / (hi - lo), 0, 1)
    if view in ("left", "right"):            # brazo y correa del dibujo de costado
        for x0, x1, y0, y1 in ((484, 560, 440, 684), (432, 478, 450, 684)):
            box_ = np.maximum(np.maximum(x0 - u / UP, u / UP - x1), np.maximum(y0 - v / UP, v / UP - y1))
            c_ = kind[part] == "coat"
            clear[c_] *= np.clip(box_[c_] / 8, 0, 1)
    face = soft @ np.array(axis, np.float32)
    w = np.clip((face - 0.30) / 0.45, 0, 1) ** 2 * seen
    ok = np.zeros(len(pos), np.float32)
    for k in set(fam) - {-1}:
        s = fam[part] == k
        ok[s] = masks[k][iv[s], iu[s]]
    w *= ok * clear * ~hand_painted[part]
    nm = kind[part]
    if view == "right":                       # el dibujo de costado muestra el brazo izquierdo vendado
        w[(nm == "arm") & (pos[:, 2] < zz(478))] = 0
    if view in ("left", "right"):
        w[(nm == "head") & (pos[:, 1] < -62)] *= 0.02   # la cara sale del dibujo de frente
        w[(nm == "arm") & (pos[:, 2] < zz(545))] *= 0.4
    c = np.stack([nd.map_coordinates(img[..., i], [v, u], order=1, mode="nearest") for i in range(3)], 1)
    w = w ** 3
    color += c * w[:, None]
    weight += w
    print(view, f"{(w > .02).mean():.2f}", f"{time.time() - t0:.0f} s")
known = np.clip(np.cbrt(weight) / 0.42, 0, 1)
known = known * known * (3 - 2 * known)
color /= np.maximum(weight, 1e-6)[:, None]

# Alrededor de los ojos y en la boca manda el modelo: ahí se pinta y se entinta a mano, más abajo.
face = kind[part] == "head"
fx, fz = np.abs(pos[:, 0]), pos[:, 2]
near_eye = np.sqrt(((fx - head.EYE[0]) / 17.0) ** 2 + ((fz - head.EYE[2] - 0.5) / 13.5) ** 2)
in_front = face & (pos[:, 1] < -55)
known[in_front] *= np.clip((near_eye[in_front] - .92) / .22, 0, 1)

# Relleno: lo que ningún dibujo muestra toma el color (sin tinta) de lo que tiene más cerca.
rng = np.random.default_rng(1)
fill = np.zeros_like(color)
for i, nm in enumerate(names):
    s = np.where(part == i)[0]
    k = nm.split(".")[0]
    basec = np.array(BASE.get(k, (150, 150, 150)), np.float32)
    if hand_painted[i]:
        fill[s] = basec
        continue
    lum = color[s].max(1)
    good = s[(known[s] > .9) & (lum > (basec.max() * 0.62)) & (lum < basec.max() * 1.6)]
    if len(good) < 400:
        fill[s] = basec
        continue
    good = rng.choice(good, min(len(good), 9000), replace=False)
    d, j = cKDTree(pos[good]).query(pos[s], k=48, workers=4)
    wt = 1 / (d + 9.0) ** 2
    near = (color[good][j] * wt[..., None]).sum(1) / wt.sum(1)[:, None]
    trust = np.clip(1.25 - d[:, 0] / 90.0, 0.25, 1)[:, None]
    fill[s] = near * trust + basec * (1 - trust)
arms = np.isin(kind[part], ["arm"]); foot = kind[part] == "foot"
fill[foot] = np.median(fill[arms], 0)
print("relleno", f"{time.time() - t0:.0f} s")

q = [pos[:, 0], pos[:, 1], pos[:, 2]]
brush = noise(q, (26, 26, 60), 1) * .55 + noise(q, (9, 9, 26), 2) * .45
amount = np.array([{"coat": .17, "fur": .08, "head": .035, "arm": .04, "foot": .05, "shirt": .13, "pants": .15, "strap_coat": .16, "belt_coat": .16}.get(k, .09) for k in kind])[part]
fill *= (1 + brush * amount)[:, None]
is_coat = np.isin(kind[part], ["coat"])
moss = np.clip(noise(q, (34, 34, 60), 6) * 1.6 - .55, 0, 1) * is_coat * np.clip((zz(520) - pos[:, 2]) / 150, 0, 1)
fill = fill * (1 - .5 * moss[:, None]) + np.array([92, 78, 42], np.float32) * (.5 * moss[:, None])
rgb = fill * (1 - known[:, None]) + color * known[:, None]


def over(mask, c, alpha=1.0):
    a = np.clip(mask, 0, 1)[:, None] * alpha
    rgb[:] = rgb * (1 - a) + np.array(c, np.float32) * a


def sel(*ks):
    return np.isin(kind[part], ks)



# Adentro del saco: forro oscuro con trazos.
center = np.stack([pos[:, 0] * 0, np.full(len(pos), 5.0), pos[:, 2] * 0], 1)
away = pos - center; away[:, 2] = 0
inside = sel("coat") & ((soft * away).sum(1) < 0)
over(inside, (64, 50, 41)); known[inside] = 0
ang = np.arctan2(pos[:, 0], pos[:, 1])
over(inside * np.clip(np.sin(ang * 46 + 3 * noise(q, 30, 3)) * 2 - .9, 0, 1), (98, 77, 60), .8)
# Luz y sombra pintadas en las piezas hechas a mano y en el relleno: arriba claro, abajo oscuro.
up = np.clip(nor[:, 2] * .5 + .5, 0, 1)
hand = np.maximum(1 - known, hand_painted[part].astype(np.float32))
rgb *= (1 + (up - .5) * .34 * hand)[:, None]
# Muñequeras y pinchos.
rgb[sel("spikes")] *= (0.8 + 0.5 * np.clip(noise(q, 5, 4), -.4, 1))[sel("spikes")][:, None]
# Cuero: vetas a lo largo.
le = sel("strap_coat", "belt_coat", "strap_leg", "belt_pants", "strap_cuffs", "sole")
grain = np.where(sel("strap_coat"), noise(q, (4, 4, 60), 8), noise(q, (40, 40, 3.2), 8))
over(le * np.clip(grain * 3 - 1.75, 0, 1), INK, .75)
over(le * np.clip(-grain * 3 - 1.3, 0, 1), (150, 110, 74), .35)
# Pies: mugre abajo y rubor en los dedos.
over(sel("foot") * np.clip((26 - pos[:, 2]) / 12, 0, 1), (150, 98, 52), .55)
over(sel("foot") * np.clip((zz(852) - pos[:, 2]) * -.08, 0, 1), (150, 100, 52), .6)
import limbs
for sg, sd in ((1, "L"), (-1, "R")):
    mine = np.array([str(n) for n in names])[part] == f"foot.{sd}"
    ql = limbs.foot_local([pos[:, 0] * sg, pos[:, 1], pos[:, 2]])
    for toe_x, bb, rr in ((-17, -106, 9.4), (-3, -106, 6.8), (7.5, -101, 6.4), (16.5, -94, 6.0), (24, -85, 5.6)):
        e_ = np.sqrt(((ql[0] - toe_x * 1.02) / (rr * .62)) ** 2 + ((ql[1] - bb + rr * .12) / (rr * .6)) ** 2)
        top_ = mine * (nor[:, 2] > .25)
        over(top_ * np.clip((1.28 - e_) * 4, 0, 1), INK, .7); over(top_ * np.clip((1.0 - e_) * 5, 0, 1), (236, 196, 128), 1)
    mine = np.array([str(n) for n in names])[part] == f"arm.{sd}"
    qa = pos * [sg, 1, 1]
    for pts in limbs.fingers() + [limbs.thumb()]:
        a_, r_ = pts[-1]; b_ = pts[-2][0]; t_ = limbs.unit(a_ - b_)
        o_ = -limbs.PALM if pts[0][1] < 9 else limbs.FWD * .5 - limbs.PALM * .7
        o_ = limbs.unit(o_ - t_ * np.dot(o_, t_)); s_ = np.cross(t_, o_); r = qa - (a_ + t_ * r_ * .12)
        e_ = np.sqrt(((r @ s_) / (r_ * .62)) ** 2 + ((r @ t_) / (r_ * .74)) ** 2); up_ = mine * ((r @ o_) > r_ * .3) * (np.linalg.norm(r, axis=1) < r_ * 2)
        over(up_ * np.clip((1.28 - e_) * 4, 0, 1), INK, .7); over(up_ * np.clip((1.0 - e_) * 5, 0, 1), (240, 200, 134), 1)
# Vendas: trazos cruzados y mugre.
wr = sel("wrap")
over(wr * np.clip(noise(q, (12, 12, 12), 9) * 1.6 - .3, 0, 1), (96, 82, 66), .55)
st_ = np.abs(((pos[:, 2] * .8 + pos[:, 1] * .9) / 13.0 + .25 * noise(q, 20, 2)) % 1 - .5)
over(wr * np.clip((st_ - .455) * 40, 0, 1) * (noise(q, 14, 5) > -.15), INK, .75)
# Protuberancia: puntitos y la punta rojiza, como en el dibujo.
tail = sel("head") & (pos[:, 1] > 30)
over(tail * np.clip((zz(270) - pos[:, 2]) / 120, 0, 1) * (1 - known * .8), (196, 116, 74), .55)
cell = np.floor(pos / 9.0); h = np.sin(cell @ np.array([12.99, 78.23, 37.72])) * 43758.5453; h -= np.floor(h)
ctr = (cell + .3 + .4 * np.stack([h, (h * 7) % 1, (h * 13) % 1], 1)) * 9
over(tail * (h > .8) * np.clip(1.6 - np.linalg.norm(pos - ctr, axis=1), 0, 1) * (1 - known), INK, .8)

# Cuencas, línea de los párpados y sonrisa.
over(in_front * np.clip(1.25 - near_eye, 0, .55) * 1.5, (178, 124, 70), .75)
ex = fx - head.EYE[0]; ez = fz - head.EYE[2]; eu = ex / 12.5
edge_top = ez - (head.LID_TOP[0] + head.LID_TOP[1] * eu ** 2 + head.LID_TOP[2] * eu)
edge_low = (head.LID_LOW[0] + head.LID_LOW[1] * eu ** 2 + head.LID_LOW[2] * eu) - ez
inside_eye = in_front & (np.abs(eu) < 1.12) & (near_eye < 1.0)
over(inside_eye * np.clip((2.3 - np.abs(edge_top)) * 1.4, 0, 1), INK, .95)
over(inside_eye * np.clip((1.0 - np.abs(edge_low)) * 1.4, 0, 1), INK, .75)
over(in_front * (np.abs(eu) < 1.05) * np.clip((0.75 - np.abs(edge_top - 5.4 + .9 * eu ** 2)) * 1.6, 0, 1), INK, .75)     # pliegue del párpado
over(in_front * (np.abs(eu - .05) < .8) * np.clip((0.6 - np.abs(edge_low - 4.6 + 1.2 * eu ** 2)) * 1.6, 0, 1), INK, .55)  # ojeras
line = np.array(head.smile_line(40)); dl, jl = cKDTree(line).query(np.stack([fx, fz], 1))
over(in_front * np.clip((1.45 - .5 * line[jl, 0] / 32 - dl) * 1.5, 0, 1), INK, .92)

# Tinta en los pliegues: los surcos del modelo, como los entintaría un dibujante.
INKED = {"head": (.13, .24), "arm": (.085, .15), "foot": (.05, .10), "fur": (.13, .24), "wrap": (.13, .26), "coat": (.10, .17), "shirt": (.07, .13),
         "pants": (.075, .14), "rope": (.09, .17), "cuff": (.12, .22), "belt_coat": (.10, .2), "strap_coat": (.10, .2), "metal": (.14, .26),
         "strap_leg": (.10, .2), "belt_pants": (.10, .2), "pad": (.10, .2), "button": (.14, .26), "pocket": (.10, .2), "epaulet": (.10, .2)}
for i, nm in enumerate(names):
    k = nm.split(".")[0]
    if k not in INKED: continue
    s = np.where(part == i)[0]
    d, j = cKDTree(fine[nm + ":v"]).query(pos[s], k=4, workers=4)
    bend = fine[nm + ":k"][j].mean(1)
    lo, hi = INKED[k]
    a = np.clip((bend - lo) / (hi - lo), 0, 1)
    strength = {"fur": .62, "head": .85}.get(k, .85)
    a = a[:, None] * strength
    rgb[s] = rgb[s] * (1 - a) + np.array(INK, np.float32) * a
    # Y un filito de luz en los cantos.
    e = np.clip((-bend - lo * .9) / (hi * 1.4), 0, 1)[:, None] * {"head": .10, "arm": .12, "fur": .3, "metal": .5, "spikes": .5}.get(k, .22)
    rgb[s] = rgb[s] * (1 - e) + np.minimum(rgb[s] * 1.55 + 18, 255) * e
print("tinta", f"{time.time() - t0:.0f} s")

# Ojos: iris pardo, pupila, brillo y sombra del párpado.
for sg, nm in ((1, "eye.L"), (-1, "eye.R")):
    s = np.where(part == names.index(nm))[0]
    c = head.EYE * [sg, 1, 1]
    r = pos[s] - c
    gx, gz = r[:, 0] - sg * -0.8, r[:, 2] - 0.4
    front = r[:, 1] < 0
    dist = np.hypot(gx, gz)
    col = np.tile(np.array([232, 224, 206], np.float32), (len(s), 1))
    col *= (1 - .30 * np.clip((r[:, 2] - 1) / 7, 0, 1))[:, None]
    col *= (1 - .22 * np.clip((np.abs(r[:, 0]) - 6) / 6, 0, 1))[:, None]
    def put(mask, cc, al=1.0):
        a = np.clip(mask, 0, 1)[:, None] * al
        col[:] = col * (1 - a) + np.array(cc, np.float32) * a
    a = np.arctan2(gz, gx)
    put(front * np.clip((6.3 - dist) * 3, 0, 1), (38, 26, 18))
    put(front * np.clip((5.4 - dist) * 3, 0, 1), (112, 88, 58))
    put(front * np.clip((5.4 - dist) * 3, 0, 1) * (.5 + .5 * np.sin(a * 17)) * np.clip(dist / 5, 0, 1), (156, 126, 84), .6)
    put(front * np.clip((5.4 - dist) * 3, 0, 1) * np.clip((gz + 1) / 5, 0, 1), (52, 38, 26), .7)
    put(front * np.clip((2.7 - dist) * 3, 0, 1), (14, 9, 8))
    put(front * np.clip((1.5 - np.hypot(gx + 1.9, gz - 2.3)) * 3, 0, 1), (255, 252, 240))
    rgb[s] = col

# Ajuste final para el material del juego, que aclara y satura: tono más hondo, y en la ropa un color
# parejo (la saturación convertía el grano del dibujo en manchitas).
GRADE = {"coat": (.60, .75), "fur": (.80, .55), "head": (.87, .15), "arm": (.87, .15), "foot": (.87, .15), "shirt": (.80, .9),
         "pants": (.80, .8), "strap_coat": (.68, .5), "belt_coat": (.68, .5), "wrap": (.85, .5)}
for k, (tone, even) in GRADE.items():
    s = np.where(kind[part] == k)[0]
    if not len(s): continue
    lum = rgb[s] @ np.array([.2126, .7152, .0722], np.float32)
    tint = np.median(rgb[s] / np.maximum(lum, 1)[:, None], 0)
    if k == "coat":
        tint = tint * np.array([.97, 1.03, .80], np.float32)   # el del dibujo tira a oliva
    flat = lum[:, None] * tint
    rgb[s] = (rgb[s] * (1 - even) + flat * even) * tone

rgb = np.clip(rgb, 0, 255)
img = np.zeros((SIZE, SIZE, 3), np.float32)
img[ty, tx] = rgb
# Sangrado: el color sigue más allá del borde de cada isla, para que no se vean costuras.
hole = np.ones((SIZE, SIZE), bool); hole[ty, tx] = False
d, (iy, ix) = nd.distance_transform_edt(hole, return_indices=True)
img = img[iy, ix]
Image.fromarray(img.astype(np.uint8)).save(OUT)
print("textura", f"{time.time() - t0:.0f} s")
