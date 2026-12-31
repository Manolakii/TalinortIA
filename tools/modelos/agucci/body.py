"""El cuerpo de Agucci: cabeza (la usan sus dos formas), máscara, ojos y brazos con las manos."""
from base import *


def folds(v, wide, sharp_=2.0): return np.clip(np.sin(v / wide * 2 * np.pi), 0, 1) ** sharp_


def head_d(p):
    x, y, z = p; a = (np.abs(x), y, z)
    d = ell(p, P(0, 502, 142), (41, 50, 46)); d = smin(d, limb(p, [(*P(0, 484, 158), 35.5, 33), (*P(0, 476, 184), 31, 27), (*P(0, 470, 205), 22, 20)], 8, 2.3), 10)
    d = smin(d, ell(a, P(24, 464, 175), (11, 12, 10)), 7)                                            # pómulos
    d = smin(d, chain(a, [C(33, 500, 190, 8), C(20, 474, 210, 9), C(6, 460, 214, 9)]), 8)           # mandíbula
    d = smin(d, chain(a, [C(4, 453, 153, 5), C(18, 453, 150.5, 5.2), C(31, 462, 155, 5)]), 6)       # cejas
    d = smin(d, ell(p, P(0, 472, 130), (32, 19, 27)), 18)                                            # frente
    d = smax(d, -ell(a, P(17.5, 448, 163.5), (10.5, 8.5, 6.2)), 4)
    d = smin(d, cone(p, P(0, 455, 156), P(0, 443.5, 181), 4.2, 5.6), 5); d = smin(d, ell(a, P(5.5, 449, 184), (4.6, 5.5, 4)), 3)
    d = smin(d, chain(a, [C(0, 450, 199.5, 4.2), C(10, 455, 200, 3)]), 4)
    d = smin(d, limb(p, [(*P(0, 506, 195), 27, 29), (*P(0, 518, 252), 31, 33)], 4), 9)
    # Párpados: una bola apenas más grande que el ojo, con el tajo de la mirada.
    lid = np.sqrt(sum((a[i] - EYE[i]) ** 2 for i in range(3))) - 9.6; u, w = a[0] - EYE[0], z - EYE[2]
    slit = np.maximum(np.abs(w + .5 - .10 * u) - 3.5 * np.sqrt(np.clip(1 - (u / 9.2) ** 2, 0, 1)), a[1] - EYE[1])
    return smin(d, np.maximum(lid, -slit), 2)


def ear_d(p):
    a = (np.abs(p[0]), p[1], p[2]); d = ell(a, P(39, 505, 168), (6, 9, 15)); d = smin(d, ell(a, P(38, 501, 179), (4, 5, 6)), 3)
    return smax(d, -ell(a, P(45, 502, 167), (4, 5, 9)), 2)


def head(hooded=True):
    x, y, z, info = grid((-50, 436 - CX, zz(252)), (50, 558 - CX, zz(90)), 1.0); p = (x, y, z)
    import garb
    d = smin(head_d(p), ear_d(p), 2.5)
    if hooded: d = smax(d, garb.hood_vol(p, -9), 2)                         # que no asome por la capucha
    return mesh(np.maximum(d, zz(248) - z), info, 1)


def eyes(): return join([ball(EYE * [s, 1, 1], 8.4, 18, 12) for s in (1, -1)])


def mask_d(p):
    x, y, z = p; row = FLOOR - z; a = (np.abs(x), y, z)
    d = limb(p, [(*P(0, 482, 166), 38, 34), (*P(0, 477, 186), 34, 31.5), (*P(0, 473, 208), 26, 23.5), (*P(0, 486, 232), 28, 27), (*P(0, 494, 262), 34, 34)], 9, 2.2)
    d = smin(d, cone(p, P(0, 458, 164), P(0, 446, 181), 6, 7.2), 8); return smin(d, head_d(p) - 2.4, 5)


def mask():
    """Tela negra desde la nariz hasta adentro del pañuelo."""
    x, y, z, info = grid((-46, 434 - CX, zz(262)), (46, 526 - CX, zz(156)), 1.1); p = (x, y, z); ax, row = np.abs(x), FLOOR - z; d = mask_d(p)
    top = np.interp(ax, [0, 4, 9, 16, 26, 36, 46], [166, 167.5, 172.5, 176, 174, 168, 164]); front = np.clip((505 - CX - y) / 10, 0, 1)
    # Tironea desde la nariz hacia las orejas; un dobladillo arriba.
    an = np.arctan2(row - 178, ax + 3); r = np.hypot(row - 178, ax)
    d = d - 1.5 * folds(an * 26 + .8 * noise(p, 18, 3), 7.4) * np.clip((r - 10) / 10, 0, 1) * front - 1.2 * np.clip(1 - np.abs(row - top - 3) / 3.0, 0, 1) - 1.0 * folds(row + .2 * ax, 9) * np.clip((row - 212) / 8, 0, 1)
    d = smax(d, zz(top) - z if False else z - zz(top), 1.2); d = np.maximum(d, zz(256) - z); return mesh(d, info, 1)


def arm_d(p):
    """Brazo entero (sin venda): hombro, codo, antebrazo y mano."""
    S, E, W = np.array(SHOULDER), np.array(ELBOW), np.array(WRIST); L = lambda t: S + (E - S) * t; M = lambda t: E + (W - E) * t
    d = limb(p, [(*L(.12), 27, 32), (*L(.45), 25, 31), (*L(.8), 22, 27), (*E, 23.5, 26), (*M(.25), 24, 26.5), (*M(.6), 19.5, 22), (*M(.92), 14.5, 18), (*(W + (3, -1, -10)), 13.5, 19)], 6)
    d = smin(d, limb(p, [(*P(206, 512, 520), 11, 20), (*P(215, 496, 548), 9.5, 25)], 6, 2.5), 9); fs = None
    for pts in HAND["fingers"]:
        f = chain(p, [(*a, r) for a, r in pts], 2.0)
        for a, r in pts[1:3]: f = smin(f, ell(p, a, (r * 1.12, r * 1.1, r)), 2)
        fs = f if fs is None else np.minimum(fs, f)
    d = smin(d, fs, 2.6); return smin(d, chain(p, [(*a, r) for a, r in THUMB], 2), 4)


def arm_axis(p):
    S, E, W = np.array(SHOULDER), np.array(ELBOW), np.array(WRIST); a1, a2 = unit(E - S), unit(W - E)
    return sum((p[i] - S[i]) * a1[i] for i in range(3)) / np.linalg.norm(E - S), sum((p[i] - E[i]) * a2[i] for i in range(3)) / np.linalg.norm(W - E)


def wraps(p, t, size, seed, slant=.25):
    """Vendas: vueltas encimadas, cada una con su canto. Devuelve cuánto sobresalen."""
    k = (t + slant * (p[0] * .6 + p[1] * .8) + 2.2 * noise(p, (26, 26, 26), seed)) / size; f = k - np.floor(k); i = np.floor(k)
    return 1.0 + 2.2 * f ** .8 * np.clip((1 - f) * 12, 0, 1) + .8 * (np.sin(i * 12.9) * .5 + .5)


def arm(sg):
    x, y, z, info = grid((66, 456 - CX, zz(612)), (244, 590 - CX, zz(250)), 1.25); p = (x, y, z); row = FLOOR - z; d = arm_d(p); t1, t2 = arm_axis(p); LS, LE = 139.3, 123.1
    up = np.clip((t1 * LS - 34) / 3, 0, 1) * np.clip((94 - t1 * LS - 5 * noise(p, 14, 4)) / 2, 0, 1); d = d - up * wraps(p, t1 * LS, 12.5, 2)
    lo = np.clip((t2 * LE + 4) / 2, 0, 1) * np.clip((118 - t2 * LE) / 3, 0, 1) * np.clip(((z - zz(WRIST[2] * 0 + 512)) + 2) / 3, 0, 1); d = d - lo * wraps(p, t2 * LE, 11.5, 6, -.3)
    # Guante sin dedos: vendas en la palma y la base de los dedos y el pulgar.
    hd = np.clip((row - 508) / 2, 0, 1) * np.clip((556 - row - 2 * noise(p, 9, 8)) / 1.5, 0, 1); d = d - hd * (.6 + .7 * wraps(p, row, 10.5, 9, .5))
    d = d + 1.0 * np.clip(1 - np.abs(t1 * LS - 118) / 12, 0, 1) * np.clip(np.sin(t1 * LS * .9), 0, 1)                     # pliegues del codo
    d = np.maximum(d, -(t1 * LS - 12)); m = mesh(d, info, 1); return m if sg > 0 else mirrored(m)


JOBS = {"head": ("head", ()), "eyes": ("eyes", ()), "mask": ("mask", ()), "arm.L": ("arm", (1,)), "arm.R": ("arm", (-1,))}
