"""El cuerpo del Maestro Uwey: cabeza con orejas largas, ojos, manos con uñas y pies vendados."""
from base import *


def ear_d(p):
    a = (np.abs(p[0]), p[1], p[2]); d = limb(a, [(*P(48, 446, 152), 8, 18), (*P(62, 456, 143), 7.5, 20), (*P(82, 469, 129), 6, 14), (*P(104, 484, 113), 3.0, 4)], 5)
    return smax(d, -limb(a, [(*P(56, 437, 150), 6.5, 11), (*P(69, 446, 140), 6.5, 12.5), (*P(88, 464, 126), 3.8, 7)], 4), 3)


def head_d(p):
    x, y, z = p; a = (np.abs(x), y, z)
    d = ell(p, HC, (50, 63, 57)); d = smin(d, ell(p, P(0, 428, 158), (45, 44, 42)), 12); d = smin(d, ell(p, P(0, 408, 176), (31, 27, 24)), 13)          # hocico
    d = smin(d, chain(a, [C(6, 388, 128, 6), C(20, 385, 125, 8), C(36, 394, 130, 7), C(46, 412, 140, 4)], 3), 7)                                     # arco de las cejas
    d = smin(d, chain(a, [C(20, 390, 156, 6.5), C(33, 392, 157, 7.5), C(42, 404, 152, 6)], 3), 6)                                                       # bolsas y pómulos
    d = smax(d, -ell(a, P(26, 378, 140), (14, 10, 8.5)), 5)
    d = smin(d, chain(p, [C(0, 389, 132, 5.5), C(0, 381, 146, 7), C(0, 374, 154, 7.6)], 2), 5); d = smin(d, ell(a, P(10, 382, 156), (7, 8, 6)), 3); d = smax(d, -ell(a, P(8, 375, 160.5), (3.8, 4.5, 2.6)), 1.2)          # nariz ancha
    d = smin(d, chain(a, [C(17, 384, 160, 4), C(27, 390, 172, 4), C(31, 398, 183, 3)], 2), 5)                                                             # surco de la mejilla
    d = smin(d, chain(a, [C(0, 380.5, 189.6, 4.2), C(12, 383, 188.6, 4), C(23, 390, 184, 2.4)], 1), 3)                                                    # labio de abajo
    d = smin(d, limb(p, [(*P(0, 470, 170), 34, 34), (*P(0, 512, 236), 37, 38), (*P(0, 516, 262), 42, 42)], 4), 10)                                        # cuello
    # Arrugas de la frente y patas de gallo.
    row = FLOOR - z; fr = np.clip((430 - CX - y) / 14, 0, 1)
    for r0, k in ((101, 30), (109, 34), (116.5, 26)): d = d + 1.7 * np.exp(-((row - r0 - 3.0 * np.cos(x / 11) * (np.abs(x) < 34) + .004 * x * x) / 1.6) ** 2) * fr * np.clip((k - np.abs(x)) / 6, 0, 1)
    d = d + 1.4 * np.exp(-((np.abs(x) - 5.5) / 1.5) ** 2) * fr * np.clip(1 - np.abs(row - 126) / 9, 0, 1)
    for k in (0, 1): d = d + 1.4 * np.exp(-((row - 151 - 5 * k - .010 * (np.abs(x) - 27) ** 2 * -1 - 2 * k) / 1.4) ** 2) * fr * np.clip(1 - np.abs(np.abs(x) - 29) / 13, 0, 1)
    lid = np.sqrt(sum((a[i] - EYE[i]) ** 2 for i in range(3))) - 11.6; u, w = a[0] - EYE[0], z - EYE[2]
    slit = np.maximum(np.abs(w - .3 + .10 * u) - 5.1 * np.sqrt(np.clip(1 - (u / 11.4) ** 2, 0, 1)), a[1] - EYE[1]); return smin(d, np.maximum(lid, -slit), 2.0)


def head():
    x, y, z, info = grid((-112, 360 - CX, zz(262)), (112, 560 - CX, zz(62)), 1.05); p = (x, y, z); row, col = FLOOR - z, y + CX
    d = smin(head_d(p), ear_d(p), 3); d = smax(d, -np.maximum(np.abs(row - MOUTH(x)) - .9, np.maximum(np.abs(x) - 25, col - 398)), .7); return mesh(np.maximum(d, zz(256) - z), info, 1)


def eyes(): return join([ball(EYE * [s, 1, 1], 10.4, 18, 12) for s in (1, -1)])


def nails(f):
    """Uña larga: sigue al dedo y se curva apenas hacia adentro."""
    tip, prev = np.array(f[-1][0]), np.array(f[-2][0]); t = unit(tip - prev); r = f[-1][1]; out = unit(np.cross(np.cross(t, [1.0, 0, 0]), t)); return spike([tip - t * 6 + out * r * .35, tip + t * 5 + out * r * .35, tip + t * 14 - out * r * .15], [r * .92, r * .80, .5], 8, .45, np.cross(t, out), 6)


def hand():
    x, y, z, info = grid((130, 440 - CX, zz(650)), (242, 574 - CX, zz(420)), 1.1); p = (x, y, z)
    d = limb(p, [(*P(160, 538, 424), 19, 21), (*P(176, 524, 462), 17, 20), (*P(190, 510, 508), 12, 15), (*P(197, 503, 530), 12, 19), (*P(207, 500, 552), 12.5, 25), (*P(213, 501, 572), 11, 25)], 7, 2.3); d = smin(d, limb(p, [(*P(193, 484, 536), 10, 11), (*P(200, 494, 550), 11, 13)], 4), 8); fs = None
    for pts in HAND:
        f = chain(p, [(*a, r) for a, r in pts], 1.6)
        for a, r in pts[:3]: f = smin(f, ell(p, a, (r * 1.10, r * 1.08, r * 1.02)), 2)                         # nudillos huesudos
        fs = f if fs is None else np.minimum(fs, f)
    d = smin(d, fs, 2.6); d = smin(d, chain(p, [(*a, r) for a, r in THUMB], 2), 4); row = FLOOR - z
    for col in (487, 501, 514): d = d + 1.4 * np.exp(-((y - (col - CX)) / 2.4) ** 2) * np.clip((x - 206) / 5, 0, 1) * np.clip((row - 534) / 18, 0, 1) * (row < 580)          # tendones
    d = d + 1.2 * np.exp(-((y - (512 + .28 * (480 - row)) + CX) / 2.2) ** 2) * np.clip((x - 180) / 8, 0, 1) * (row < 520); m = mesh(np.maximum(d, z - zz(424)), info, 1)
    return m


def nail_set(): return join([nails(f) for f in HAND + [THUMB]])


# ---------------------------------------------------------------- pies
TOES = [(-18, 62, 12.5, 108, 11.0), (-1, 66, 10.5, 106, 8.6), (13.5, 63, 9.8, 98, 8.0), (26, 57, 9.0, 86, 7.4)]              # costado, base, radio, punta, radio


def foot_core(p):
    u, v, w = foot_loc(p); d = limb(p, [(*P(78, 526, 846), 22, 25), (*P(78, 527, 884), 20, 23), (*P(78, 529, 912), 21, 26)], 5)
    b = limb((u, v, w), [(0, -34, 20, 20, 19), (0, 0, 29, 23, 28), (2, 36, 21, 30, 20), (3, 66, 13, 33, 12.5)], 6); return smin(d, b, 12), (u, v, w)


def foot_wrap(u, v, w, row):
    """Dónde hay vendas (> 0): del tobillo al empeine, con el talón y los dedos al aire."""
    return np.minimum(50 - v - .25 * np.abs(u + 4), np.maximum(np.minimum(v + 20 + .35 * (w - 14), 90), 24 - (row - 880)))


def foot():
    x, y, z, info = grid((30, 382 - CX, 0), (152, 588 - CX, zz(846)), 1.2); p = (x, y, z); row = FLOOR - z; d, (u, v, w) = foot_core(p); ts = None
    for s, v0, r0, v1, r1 in TOES:
        t = chain((u, v, w), [(s * .82, v0 - 6, r0 + 1, r0), (s, (v0 + v1) / 2, r0 + 2.5, r0), (s * 1.05, v1 - r1, r1 + .5, r1)], 2); t = smin(t, ell((u, v, w), (s, v0 + 17, r0 + 4), (r0 * 1.02, r0 * .95, r0 * .95)), 2); ts = t if ts is None else np.minimum(ts, t)
    d = smin(np.maximum(d, v - 72), ts, 3.5); k = foot_wrap(u, v, w, row) + 1.5 * noise(p, 12, 4); t = np.where(row < 905, row * 1.0, 905 + (v + 8) * .9) + .42 * u; s = t / 12.5 + .5 * noise(p, 40, 6); f = s - np.floor(s)
    d = d - np.clip(k / 1.6, 0, 1) * (1.6 + 2.6 * f ** .8 * np.clip((1 - f) * 10, 0, 1)); return mesh(np.maximum(d, .4 - z), info, 1)


def toenails():
    out = []; A = np.array([78.0, 14.0, 0])
    for s, v0, r0, v1, r1 in TOES: c = A + FOOT_SIDE * s * 1.05 + FOOT_DIR * (v1 - 5) + np.array([0, 0, r1 * 1.25]); X_ = FOOT_SIDE; Y_ = unit(FOOT_DIR - np.array([0, 0, .55])); w = r1 * .62; out.append(slab([(-w, -5), (w, -5), (w * .9, 5), (0, 7.5), (-w * .9, 5)], 4, (c, X_, Y_), 1.0))
    return join(out)


def pair(fn, sg): m = globals()[fn](); return m if sg > 0 else mirrored(m)


JOBS = {"head": ("head", ()), "eyes": ("eyes", ()), **{f"{n}.{s}": ("pair", (fn, k)) for n, fn in (("hand", "hand"), ("nails", "nail_set"), ("foot", "foot"), ("toenails", "toenails")) for s, k in (("L", 1), ("R", -1))}}
