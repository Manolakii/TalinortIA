"""El cuerpo del Croco: cabeza (con la mandíbula separada), cogote, panza, brazos, pies y cola."""
from base import *

TOP = [(325, 199), (328, 189), (334, 180), (343, 175.5), (354, 175), (366, 178), (382, 174), (400, 166), (414, 157), (424, 147), (440, 139), (470, 131), (500, 132), (528, 142), (546, 163), (558, 190), (562, 200)]
BOT = [(325, 201), (330, 211), (338, 217.5), (350, 220), (400, 219.5), (440, 221), (468, 222), (488, 219), (505, 214), (530, 212), (562, 206)]
HALF = [(325, 13), (329, 20), (336, 27), (346, 31.5), (358, 32), (374, 29), (394, 31), (414, 37.5), (434, 49), (455, 59), (478, 63), (502, 64), (528, 60), (548, 50), (562, 36)]
LIP = [(318, 201), (330, 203.5), (344, 206), (360, 203.5), (374, 199.5), (394, 199.5), (404, 194), (415, 189.5), (438, 188.5), (452, 181), (466, 173), (482, 169.5), (496, 173)]
EYE = np.array([36.0, 434 - CX, zz(151)]); EYE_N = unit((.66, -.75, .05))
SCARS = [((344, 180), (352, 196), (361, 214)), ((377, 168), (389, 189), (401, 213)), ((416, 163), (431, 184), (446, 208))]      # tres zarpazos paralelos (lado izquierdo)


def half_at(col): return curve(HALF, col)


def loft_y(p, top, bot, half, n=2.35, pinch=.16):
    """Volumen con secciones a lo largo de la profundidad."""
    c = p[1] + CX; lo, hi = half[0][0], half[-1][0]; cc = np.clip(c, lo, hi)
    zt, zb, w = zz(curve(top, cc)), zz(curve(bot, cc)), curve(half, cc)
    h = np.maximum((zt - zb) / 2, 1.0); u = (p[2] - (zt + zb) / 2) / h
    w = w * (1 - pinch * np.clip(u, -.2, 1.2))
    d = ((np.abs(p[0] / w) ** n + np.abs(u) ** n) ** (1 / n) - 1) * np.minimum(w, h)
    return np.sqrt(np.maximum(d, 0) ** 2 + (c - cc) ** 2) + np.minimum(d, 0)


def scales(p, size, depth, seed=0, sharp_=.16):
    """Escamas en relieve: devuelve cuánto hundir la piel en las juntas (0 en el centro de la escama)."""
    s = np.broadcast_to(np.asarray(size, float), 3); g = np.random.default_rng(seed)
    q = np.stack([p[i].ravel() / s[i] for i in range(3)], 1); lo, hi = np.floor(q.min(0)) - 1, np.ceil(q.max(0)) + 1
    cells = np.stack(np.meshgrid(*[np.arange(a, b) for a, b in zip(lo, hi)], indexing="ij"), -1).reshape(-1, 3)
    from scipy.spatial import cKDTree
    f, _ = cKDTree(cells + .5 + g.uniform(-.34, .34, cells.shape)).query(q, k=2, workers=4)
    return (depth * (1 - np.clip((f[:, 1] - f[:, 0]) / (2 * sharp_), 0, 1) ** .6)).reshape(np.shape(p[0])).astype(np.float32)


def relief(p, d, size, depth, seed=0, reach=7.0, sharp_=.16):
    out = np.zeros_like(d); m = np.abs(d) < reach
    out[m] = scales([c[m] for c in p], size, depth, seed, sharp_)
    return out


def head():
    x, y, z, info = grid((-84, 318 - CX, zz(292)), (84, 590 - CX, zz(122)), 1.25)
    p = (x, y, z); a = (np.abs(x), y, z); col, row = y + CX, FLOOR - z
    d = even(loft_y(p, TOP, BOT, HALF), info[1])
    d = smin(d, chain(a, [C(17, 341, 181, 8.5), C(15, 352, 181, 9)]), 7)                                      # lomo de las fosas
    d = smin(d, chain(a, [C(6, 372, 185, 9), C(9, 398, 176, 11), C(20, 420, 163, 13)]), 8)                    # canto del hocico
    d = smin(d, chain(a, [C(18, 414, 158, 5.5), C(35, 427, 145, 7), C(49, 446, 143, 8), C(56, 476, 149, 7)]), 10)     # ceja
    d = smin(d, spindle(a, P(46, 440, 180), P(61, 510, 168), 9), 16)                                         # músculo de la mandíbula
    d = smin(d, spindle(a, P(40, 430, 212), P(62, 506, 206), 11), 16)
    neck = limb(p, [(*P(0, 500, 180), 58, 50), (*P(0, 508, 225), 64, 56), (*P(0, 512, 262), 70, 60), (*P(0, 512, 292), 76, 64)], 6, 2.2)
    d = smin(d, neck, 11)
    # Ojos: cuenca honda, así el aro de metal y el monóculo apoyan bien.
    e = [np.abs(x) - EYE[0], y - EYE[1], z - EYE[2]]
    ds = np.sqrt(sum(v * v for v in e)); d = smax(d, -(ds - 13), 4)
    d = smax(d, -ell(a, P(17, 342, 177.5), (3.4, 5.2, 3.6)), 2.5)                                             # fosas
    d = smax(d, -ell(a, P(72, 512, 160), (4, 9, 2.2)), 2)                                                     # oído
    # Boca: corte entero entre el hocico y la mandíbula; labio con reborde.
    lipz = zz(curve(LIP, np.clip(col, 318, 496)))
    side = np.clip(1.6 - np.abs(z - lipz) / 4, 0, 1) * (col < 494); d = d - 1.6 * side * np.clip(1 - np.abs(np.abs(z - lipz) - 4) / 4, 0, 1)
    cut = np.maximum(np.abs(z - lipz) - .9, (col - 487) * .5)
    # Escamas: grandes en el cogote y los cachetes de atrás, chicas en el hocico, placas en la garganta.
    bk = np.clip((col - 470 + (row - 170) * .15) / 30, 0, 1) * np.clip((row - 126) / 10, 0, 1); throat = np.clip((470 - col) / 20, 0, 1) * np.clip((row - 214) / 8, 0, 1)
    d = d + relief(p, d, (13, 13, 15), 2.5, 3) * bk * (1 - throat)
    sn = np.clip((458 - col) / 30, 0, 1) * np.clip((lipz + 3 - z) * -.4, 0, 1); d = d + relief(p, d, (9, 11, 8), 1.0, 5, sharp_=.12) * sn
    d = d + np.where((throat > 0) & (np.abs(d) < 7), 1.6 * np.clip(1 - np.abs(((row - .12 * col) / 10) % 1 - .5) * 7, 0, 1) * throat, 0)
    d = d + 1.1 * np.clip(1 - np.abs(((col - .2 * np.abs(x)) / 9.5) % 1 - .5) * 8, 0, 1) * np.clip((lipz - 6 - z) / 5, 0, 1) * np.clip((452 - col) / 20, 0, 1) * (np.abs(d) < 7) * .6
    # Cicatrices del lado izquierdo.
    for s in SCARS:
        q = spline([(0, c - CX, zz(r)) for c, r in s], 6); g = np.full(d.shape, 99., np.float32); m = (np.abs(d) < 6) & (x > 4)
        from scipy.spatial import cKDTree
        g[m] = cKDTree(q[:, 1:]).query(np.stack([y[m], z[m]], 1))[0]; d = d + 2.6 * np.clip(1 - g / 2.6, 0, 1) - .9 * np.clip(1 - np.abs(g - 4) / 1.8, 0, 1)
    d = smax(d, -cut, 1.0)
    d = np.maximum(d, zz(286) - z)
    return mesh(d, info, 1)


def gum():
    """Interior de la boca: cierra el corte entre los labios y se estira cuando abre."""
    c = np.linspace(330, 484, 34); w = half_at(c) * .86; l = curve(LIP, c); g = []
    for u, k in ((-9, .8), (-4, 1.0), (4, 1.0), (9, .8)):
        a = np.stack([w * k, c - CX, zz(l + u)], 1); g.append(np.concatenate([a, a[::-1] * [-1, 1, 1]]))
    return surface(np.array(g), True)


def section(z):
    """Torso: medio ancho, frente y espalda por altura (valen también para la campera y los cintos)."""
    r = FLOOR - z
    w = curve([(222, 60), (240, 84), (262, 108), (290, 114), (330, 108), (390, 101), (440, 102), (475, 96), (505, 94), (540, 100), (580, 106)], r)
    f = curve([(222, 452), (250, 446), (290, 435), (330, 428), (390, 425), (440, 425), (475, 428), (505, 427), (540, 428), (580, 436)], r)
    b = curve([(222, 568), (240, 586), (270, 600), (310, 606), (360, 602), (420, 592), (470, 584), (505, 580), (540, 583), (580, 586)], r)
    return w, f - CX, b - CX


def torso_d(p, off=0.0, n=2.35):
    w, f, b = section(p[2]); w, m, h = w + off, (f + b) / 2, (b - f) / 2 + off
    d = ((np.abs(p[0] / w) ** n + np.abs((p[1] - m) / h) ** n) ** (1 / n) - 1) * np.minimum(w, h)
    return d


def belly():
    x, y, z, info = grid((-112, 418 - CX, zz(520)), (112, 596 - CX, zz(300)), 1.6)
    p = (x, y, z); row = FLOOR - z; d = even(torso_d(p, -2.0), info[1])
    d = np.maximum(d, np.maximum(zz(514) - z, z - zz(306)))
    front = np.clip((-y - 30) / 20, 0, 1) * np.clip((58 + (row - 400) * .06 - np.abs(x)) / 4, 0, 1)
    wave = row + 5 * np.cos(x / 22)                       # placas de la panza
    plates = np.clip(1 - np.abs((wave / 25.5) % 1 - .5) * 14, 0, 1)
    d = d - 2.2 * front + 2.6 * front * plates * (np.abs(d) < 8) + 1.0 * front * np.clip(1 - np.abs(x) / 1.6, 0, 1)
    d = d + relief(p, d, (13, 13, 13), 2.0, 9) * (1 - np.clip(front * 2, 0, 1))
    return mesh(d, info, 1)


def arm(sg):
    """Antebrazo y dedos con garras: lo que asoma de la manga y del guante."""
    x, y, z, info = grid((150, 440 - CX, zz(650)), (262, 596 - CX, zz(385)), 1.25)
    p = (x, y, z); S, E, W = np.array(SHOULDER), np.array(ELBOW), np.array(WRIST)
    d = limb(p, [(*(E + (S - E) * .12), 27, 29), (*E, 29, 31), (*(E + (W - E) * .33), 27.5, 31), (*(E + (W - E) * .72), 22, 25.5), (*W, 18, 22), (*(W + (8, -4, -22)), 15, 22)], 6)
    d = smin(d, limb(p, [(*P(226, 505, 545), 11, 27), (*P(233, 500, 580), 11, 27)], 6, 2.5), 10)
    fs = None
    for pts in HAND["fingers"]:
        f = chain(p, [(*a, r) for a, r in pts], 2.0)
        for a, r in pts[1:3]: f = smin(f, ell(p, a, (r * 1.12, r * 1.12, r * 1.0)), 2)
        fs = f if fs is None else np.minimum(fs, f)
    d = smin(d, fs, 3.0); d = smin(d, chain(p, [(*a, r) for a, r in THUMB], 2), 4)
    ax_ = unit(W - E); t = sum((p[i] - E[i]) * ax_[i] for i in range(3)) / np.linalg.norm(W - E)
    inner = np.clip((-(x - (E[0] + (W[0] - E[0]) * t)) * .8 - (y - (E[1] + (W[1] - E[1]) * t)) * .6 - 10) / 8, 0, 1)
    d = d + relief(p, d, (14, 14, 16), 2.5, 21) * (1 - inner) * np.clip((1.04 - t) * 10, 0, 1)
    d = d + relief(p, d, (8, 8, 7), 1.1, 22) * np.clip((t - 1.4) * 5, 0, 1)
    d = np.maximum(d, -(t + .10) * np.linalg.norm(W - E))
    m = mesh(d, info, 1)
    return m if sg > 0 else mirrored(m)


def foot(sg):
    """Pie descalzo que sale de la bota abierta: tres dedos con garras."""
    A = np.array(ANKLE) * [1, 1, 0]
    x, y, z, info = grid((86, 384 - CX, 0), (212, 524 - CX, 74), 1.25)
    p = (x, y, z); u, v, w = local(p, A, FOOT_SIDE, FOOT_DIR, np.array([0, 0, 1.0]))
    L = lambda a, b, c, r: (*(A + FOOT_SIDE * a + FOOT_DIR * b + [0, 0, c]), r)
    d = ell((u, v, w), (0, 26, 26), (30, 44, 24))
    for a0, a1, ln, r in ((-17, -26, 92, 14.5), (1, 1, 102, 15.5), (19, 29, 90, 14)):
        t = chain(p, [L(a0, 34, 25, r), L((a0 + a1) / 2, 62, 21, r - .5), L(a1, ln - 12, 12.5, r - 2.5), L(a1 * 1.05, ln, 9.5, r - 4.5)], 3)
        t = smin(t, ell((u, v, w), ((a0 + a1) / 2, 64, 27), (9, 11, 8)), 5); d = smin(d, t, 4.5)
    d = d + relief(p, d, (13, 13, 12), 1.6, 31) * np.clip((w - 9) / 6, 0, 1)
    d = np.maximum(d, 1.0 - z)
    m = mesh(d, info, 1)
    return m if sg > 0 else mirrored(m)


def tail():
    x, y, z, info = grid((-268, -18, zz(948)), (58, 290, zz(498)), 2.0)
    p = (x, y, z); q = np.stack([c.ravel() for c in p], 1)
    d = chain(p, [tuple(a) for a in TAIL_C[::4]], 0); shp = d.shape
    m = np.abs(d) < 10; i, up, sd, t = tail_at(np.stack([c[m] for c in p], 1))
    c = TAIL_C[i, :3]; r = TAIL_C[i, 3]; rel = np.stack([a[m] for a in p], 1) - c
    h, s = (rel * up[i]).sum(1) / np.maximum(r, 2), (rel * sd[i]).sum(1) / np.maximum(r, 2)
    al = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(TAIL_C[:, :3], axis=0), axis=1))]); ln = al[i] + (rel * t[i]).sum(1)
    ang = np.arctan2(s, h)                                     # 0 = lomo
    size = np.interp(al[i], [0, 200, 380, 520], [27, 25, 20, 13]); k = np.interp(ln, *(lambda u_: (u_, np.concatenate([[0], np.cumsum(np.diff(u_) / np.interp(u_[1:], [0, 200, 380, 520], [27, 25, 20, 13]))])))(np.linspace(0, 560, 400)))
    ringd = np.abs(k % 1 - .5) * 2                              # 1 en la junta de cada anillo
    belly_ = np.clip((np.abs(ang) - 2.0) / .15, 0, 1); f = np.zeros(m.sum())
    f += 3.2 * np.clip((ringd - .80) / .2, 0, 1) * (1 - .4 * belly_)
    for a0 in (.42, 1.12, 1.72): f += 2.2 * np.clip(1 - np.abs(np.abs(ang) - a0) * np.maximum(r, 8) / 3.0, 0, 1) * (1 - belly_)
    # Dos hileras de escudos ovalados sobre el lomo.
    ov = np.hypot((np.abs(ang) - .42) / .36, (k % 1 - .5) / .42); f -= 3.2 * np.clip(1 - ov, 0, 1) ** .7
    f += .9 * belly_
    d[m] += (f * np.clip(r / 16, .15, 1)).astype(np.float32)
    d = np.maximum(d, 2 - z)
    return mesh(d, info, 1)


JOBS = {"head": ("head", ()), "gum": ("gum", ()), "belly": ("belly", ()), "arm.L": ("arm", (1,)), "arm.R": ("arm", (-1,)), "foot.L": ("foot", (1,)), "foot.R": ("foot", (-1,)), "tail": ("tail", ())}
