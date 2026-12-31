"""El jardín de la Floración de Champaka: el hongo gigante y siete plantitas. Cada cosa se arma en su lugar de la fila
(PLACE), y export.py la lleva al centro. Gigante: 1 unidad = 1 cm. Plantitas: 1 unidad = 0,3 cm (el juego las agranda)."""
import os, sys
sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "comun")); sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "champaka"))
from forma import *
from hard import shroom, shelf
PLACE = {"HongoGigante": 0, "FlorRosa": 400, "FlorBlanca": 560, "FlorAmarilla": 720, "Campanitas": 880, "HongosTurquesa": 1040, "HongosRosa": 1200, "Brote": 1360}
AQUA, PINK, CREAM, LEAF, STALK, HEART = 3, 4, 5, 200, 210, 220                # AQUA y PINK: colores de los hongos de Champaka; lo demás, códigos de pintura
put = lambda m, x: (m[0] + np.array([x, 0, 0], np.float32), *m[1:])


# ---------------------------------------------------------------- hongo gigante
def cap_shape(x, y):
    r, a = np.hypot(x, y), np.arctan2(x, -y); R = 158 * (1 + .035 * np.sin(3 * a + .5) + .022 * np.sin(7 * a + 2) + .010 * np.sin(17 * a)); u = r / R; droop = 7 * np.sin(5 * a + 1) + 4 * np.sin(11 * a); return r, a, R, u, droop


SPOTS = [(rnd(4).permutation(26)[k] * 0 + (k * 2.39996), .16 + .64 * ((k + .5) / 26) ** .62, 9 + 9 * ((k * 7) % 5) / 4) for k in range(26)]


def spots(x, y):
    """Distancia al lunar más cercano (< 0 = adentro)."""
    r, a, R, u, _ = cap_shape(x, y); d = np.full(np.shape(x), 99.0, np.float32)
    for sa, su, sr in SPOTS: d = np.minimum(d, np.hypot(x - 158 * su * np.sin(sa), (y + 158 * su * np.cos(sa))) - sr * (1 + .12 * np.sin(3 * a * 5 + sa)))
    return d


def giant_cap():
    x, y, z, info = grid((-176, -176, 176), (176, 176, 322), 2.2); r, a, R, u, dr = cap_shape(x, y); v = np.clip(u, 0, 1); top = 214 + dr * v ** 3 + 92 * (1 - v ** 2.3) ** .62; low = 206 + dr * v ** 3 + 40 * (1 - v ** 2.2)
    top = top + 3.2 * np.clip((4 - spots(x, y)) / 5, 0, 1) + 2.2 * noise((x, y, z), 34, 3) - 1.6 * np.clip(np.cos(a * 34), 0, 1) * np.clip((v - .72) / .28, 0, 1)
    gill = 3.2 * np.abs(((a / (2 * np.pi) * 76) % 1) - .5) * np.clip((v - .18) / .1, 0, 1) * np.clip((1.0 - v) / .06, 0, 1)
    d = smax((z - top) * .62, (low + gill - z) * .72, 5); d = smax(d, (r - R) * .9, 7); return mesh(even(d, info[1]), info, 1)


STEM = [(0, 0, -6, 46, 46), (5, -4, 34, 35, 35), (9, -5, 92, 28, 28), (2, 0, 160, 27, 27), (-3, 2, 214, 33, 33), (-2, 2, 250, 44, 44)]


def giant_stem():
    x, y, z, info = grid((-100, -100, 0), (100, 100, 244), 1.9); p = (x, y, z); a = np.arctan2(x, -y); d = limb(p, STEM, 14)
    for k in range(9):
        t = k * .698 + .25 * np.sin(k * 3.1); L = 66 + 20 * np.sin(k * 2.3); w = t + .35 * np.sin(k * 1.7); d = smin(d, chain(p, [(26 * np.sin(t), -26 * np.cos(t), 48, 11), (44 * np.sin(t), -44 * np.cos(t), 16, 10), (L * np.sin(w), -L * np.cos(w), 4, 6), ((L + 16) * np.sin(w + .15), -(L + 16) * np.cos(w + .15), -3, 2.5)], 5), 8)
    d = d + 1.8 * np.sin(a * 15 + z / 26 + 2.0 * noise(p, 40, 2)) + 2.4 * noise(p, (16, 16, 50), 5); return mesh(np.maximum(d, .5 - z), info, 1)


def stem_at(z, a, off=0.0):
    s = np.array(STEM, float); c = [np.interp(z, s[:, 2], s[:, k]) for k in (0, 1, 3)]; return np.array([c[0] + (c[2] + off) * np.sin(a), c[1] - (c[2] + off) * np.cos(a), z])


def leaf(at, out, L, w, droop=.35, code=LEAF, n=6):
    """Hoja doblada por el medio."""
    at, D = np.asarray(at, float), unit(out); S_ = unit(np.cross([0, 0, 1.0], D)); U = np.cross(D, S_); g, q = [], []
    for t in np.linspace(0, 1, n):
        c = at + D * L * t - np.array([0, 0, 1.0]) * droop * .62 * L * t ** 2; h = w * 1.35 * np.sin(np.pi * np.clip(t * .93 + .05, 0, 1)) ** .8 * (1 - .35 * t)
        g.append([c - S_ * h + U * h * .35, c, c + S_ * h + U * h * .35]); q += [(code + t * .9, -1), (code + t * .9, 0), (code + t * .9, 1)]
    return surface(np.array(g), False, .8, np.array(q), at - U * 40)


def flower(at, up, R, n, code, w=.42, cup=.25, heart=.26, ring=1, tip=.75):
    """Flor: pétalos alrededor de un botón."""
    at, A = np.asarray(at, float), unit(up); s = unit(np.cross(A, [.3, .9, .1])); v = np.cross(A, s); out = []
    for k in range(ring):
        for i in range(n):
            a = (i + .5 * k) * 2 * np.pi / n; D = np.cos(a) * s + np.sin(a) * v; S_ = np.cross(A, D); r = R * (1 - .28 * k); g, q = [], []
            for t in np.linspace(0, 1, 5):
                h = R * w * np.sin(np.pi * np.clip(.12 + tip * t, 0, 1)) ** .9; c = at + D * r * (.12 + .88 * t) + A * R * (cup * np.sin(t * 1.9) + .16 * k); g.append([c - S_ * h + A * h * .22, c, c + S_ * h + A * h * .22]); q += [(code + t * .9, -1), (code + t * .9, 0), (code + t * .9, 1)]
            out.append(surface(np.array(g), False, .9, np.array(q), at - A * 60))
    out.append(ball(at + A * R * .06, (R * heart, R * heart, R * heart * .75), 10, 7, (HEART, 0))); return join(out)


def giant_bits():
    out = []; g = rnd(7)
    # Pollera del tallo.
    a = np.linspace(0, 2 * np.pi, 49)[:-1]; gr, q = [], []
    for t in np.linspace(0, 1, 6): r = 27 + 27 * t ** 1.3; z = 176 - 26 * t - 5 * t * np.sin(a * 6 + 1) - 3 * t * np.sin(a * 13); c = stem_at(176, 0, -27.0); gr.append(np.stack([c[0] + r * np.sin(a), c[1] - r * np.cos(a), z + 0 * a], 1)); q.append(np.stack([np.full(48, 230 + t * .9), a * 12], 1))
    out.append(surface(np.array(gr), True, 2.0, np.concatenate(q), np.array([2.0, 0, 60])))
    # Enredadera que sube dando vueltas, con hojas y florcitas.
    for k, (a0, tn, r) in enumerate([(.4, 1.35, 3.6), (3.5, 1.1, 3.0)]):
        zs = np.linspace(4, 168 - 24 * k, 40); an = a0 + tn * 2 * np.pi * (zs / 170); path = np.array([stem_at(z, t, 2.2) for z, t in zip(zs, an)]); out.append(tube_mesh(path, np.linspace(r, 1.6, 40), 7, q=(STALK, 0)))
        for j in range(4, 38, 4 + k): d = path[j] - stem_at(zs[j], 0, -30); d[2] = 9 * (-1) ** j; out.append(leaf(path[j], d + g.uniform(-6, 6, 3), 15, 6.0, .3))
        for j in range(7, 38, 10): d = path[j] - stem_at(zs[j], 0, -30); out.append(flower(path[j] + unit(d) * 3, d + [0, 0, 8], 10, 5, 100 if (j + k) % 2 else 110, .5, .2, .3))
    # Hongos chicos al pie y repisas en el tallo.
    for i, (an, r, R, H, L, c) in enumerate([(.55, 74, 24, 22, 40, AQUA), (1.05, 92, 15, 14, 24, PINK), (-.75, 80, 20, 19, 32, PINK), (-1.3, 90, 14, 13, 22, AQUA), (2.6, 78, 22, 20, 36, AQUA), (3.7, 84, 16, 15, 26, PINK), (0.0, 88, 11, 10, 16, AQUA)]):
        b = np.array([r * np.sin(an), -r * np.cos(an), 0]); out.append(shroom(b, b + [6 * np.sin(an), -6 * np.cos(an), L], R, H, c, None, 60 + i, 14))
    for i, (z, an, w) in enumerate([(70, -.5, 44), (84, -.15, 34), (104, 1.9, 40), (120, 2.3, 30), (58, 3.6, 38)]): p = stem_at(z, an, -4); out.append(shelf(p, [np.sin(an), -np.cos(an), .1], w, w * .62, 7, 6, seed=90 + i, n=13))
    return join(out)


# ---------------------------------------------------------------- plantitas
def stalk(H, bend, r=2.6, at=(0, 0)):
    c = spline([(at[0], at[1], -3), (at[0] + bend[0] * .3, at[1] + bend[1] * .3, H * .5), (at[0] + bend[0], at[1] + bend[1], H)], 4); return tube_mesh(c, np.linspace(r * 1.3, r, len(c)), 6, q=(STALK, 0)), c


def daisy(H, bend, R, n, code, w, cup, ring, face, leaves, heart=.28, tip=.75):
    st_, c = stalk(H, bend); out = [st_, flower(c[-1], face, R, n, code, w, cup, heart, ring, tip)]
    for z, an, L in leaves: j = int(z * (len(c) - 1)); out.append(leaf(c[j], [np.sin(an), -np.cos(an), .75], L * 1.2, L * .27, .45))
    return join(out)


def rosa(): return daisy(98, (10, -8), 33, 9, 100, .23, .16, 1, (.25, -.45, 1), [(.12, .6, 38), (.12, 3.4, 34), (.45, 5.0, 24)])
def blanca(): return daisy(80, (-9, -6), 31, 7, 110, .34, .14, 1, (-.2, -.45, 1), [(.1, 1.4, 34), (.12, 4.4, 38), (.4, 2.8, 22)], .30)
def amarilla(): return daisy(66, (7, 5), 25, 6, 120, .46, .62, 2, (.15, -.35, 1), [(.08, .2, 40), (.08, 2.4, 36), (.08, 4.4, 38)], .24, .80)


def campanitas():
    c = spline([(0, 0, -3), (-7, 2, 45), (0, 0, 90), (22, -7, 106), (38, -10, 98)], 5); out = [tube_mesh(c, np.linspace(3.4, 1.6, len(c)), 6, q=(STALK, 0)), leaf((0, 0, 4), (-.7, -.6, 1), 50, 9, .5), leaf((0, 0, 4), (.7, .5, 1), 46, 9, .5), leaf((0, 0, 4), (.2, -.9, .9), 38, 8, .5)]
    for j, s in ((19, 1.0), (16, 1.12), (13, 1.05), (10, .82)):
        o = c[j]; e = o + np.array([4, -9, -8]) * (1 if j % 2 else -1) * [1, 1, 0] + [0, 0, -9]; out.append(tube_mesh(np.stack([o, (o + e) / 2 + [0, 0, 3], e]), 1.2, 5, q=(STALK, 0))); a = np.linspace(0, 2 * np.pi, 13)[:-1]; gr, q = [], []
        for h, r in ((0, 1.2), (2, 5.6), (8, 8.0), (15, 8.8), (21, 12.8)): t = h / 21; gr.append(e + np.stack([r * s * np.cos(a), r * s * np.sin(a), -h * s - 2.6 * (t > .9) * np.cos(a * 6)], 1)); q.append(np.stack([np.full(12, 130 + t * .9), a * 3], 1))
        out.append(surface(np.array(gr), True, .9, np.concatenate(q), e + [0, 0, -9.0])); out.append(ball(e + [0, 0, -17 * s], 2.2, 7, 5, (HEART, 0)))
    return join(out)


def hongos(code, seed):
    g = rnd(seed); out = []
    for i, (x, y, R, H, L) in enumerate([(0, 0, 24, 24, 48), (22, -14, 15, 15, 24), (-20, -10, 17, 16, 30), (8, 20, 12, 12, 18)]): x, y = (x, y) if code == AQUA else (-x, y); out.append(shroom((x * .7, y * .7, -2), (x * 1.15, y * 1.15, L), R, H, code, R * .24, seed + i, 13))
    return join(out + [leaf((0, 0, 1), (np.sin(a), -np.cos(a), .9), 20, 4, .6) for a in (.4, 2.2, 4.4)])


def brote():
    a = np.linspace(0, 1, 26); th = 3.6 * np.pi * np.clip((a - .5) / .5, 0, 1); r = 13 * (1 - np.clip((a - .5) / .5, 0, 1) * .82); c0 = np.array([5, 0, 66.0]); up_ = np.stack([5 * np.sin(a * 3), 0 * a, a * 132], 1); s = np.stack([c0[0] - 13 + 13 - r * np.cos(th), .0 * a - 3 * np.clip((a - .5) / .5, 0, 1), c0[2] + r * np.sin(th)], 1); c = np.where((a < .5)[:, None], up_, s + (up_[12] - s[12]) + 0 * s)
    c = nd.gaussian_filter1d(c, .8, axis=0, mode="nearest"); out = [tube_mesh(c, np.linspace(4.0, 1.8, 26), 7, q=(STALK, 0))]
    for an, L in ((.6, 46), (2.7, 42), (4.6, 44)): out.append(leaf((0, 0, 2), (np.sin(an), -np.cos(an), 1.0), L, 10, .65, n=7))
    return join(out)


def placed(name, fn, *args): return put(globals()[fn](*args), PLACE[name])


SMALL = {"FlorRosa": ("rosa",), "FlorBlanca": ("blanca",), "FlorAmarilla": ("amarilla",), "Campanitas": ("campanitas",), "HongosTurquesa": ("hongos", AQUA, 11), "HongosRosa": ("hongos", PINK, 21), "Brote": ("brote",)}
JOBS = {"giant_cap": ("giant_cap", ()), "giant_stem": ("giant_stem", ()), "giant_bits": ("giant_bits", ()), **{k: ("placed", (k, *v)) for k, v in SMALL.items()}}
