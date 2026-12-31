"""Lo blando de Stewie: cabeza con pico, mandíbula, lengua, cuerpo, panza de placas, patas y cola."""
from base import *

SKIN = 27.0


def head_d(p):
    x, y, z = p; a = (np.abs(x), y, z)
    d = limb(p, [(*NECK[0], 66, 66), (*NECK[1], 80, 80), (*NECK[2], 98, 96), (*NECK[3], 120, 106)], 16)
    d = smin(d, ell(p, D(0, 246, 262), (66, 78, 50)), 18); d = smin(d, limb(p, [(*D(0, 200, 272), 54, 42), (*D(0, 128, 290), 40, 36), (*D(0, 84, 304), 27, 30)], 10, 2.4), 14)
    d = smin(d, chain(p, [(*D(0, 72, 288), 19), (*D(0, 58, 322), 15), (*D(0, 60, 352), 10), (*D(0, 74, 384), 2.5)], 6), 9)                          # pico ganchudo
    d = smin(d, chain(a, [(*D(14, 112, 258), 10), (*D(33, 146, 244), 14), (*D(54, 192, 229), 15.5), (*D(68, 240, 232), 13), (*D(74, 278, 252), 7)], 5), 5)      # cejas bravas
    d = smin(d, ell(a, D(48, 264, 316), (24, 44, 28)), 12); d = smin(d, chain(a, [(*D(38, 118, 312), 10), (*D(52, 176, 306), 12), (*D(60, 232, 312), 12)], 6), 8)      # pómulo y labio
    d = smin(d, chain(a, [(*D(20, 92, 270), 9), (*D(16, 76, 280), 9)], 3), 6); d = smax(d, -ell(a, D(17, 66, 284), (6.5, 8, 6)), 2.5)                   # nariz
    d = smax(d, -ell(a, tuple(EYE + [13, -4, 0]), (17, 23, 13)), 5); lid = np.sqrt(sum((a[i] - EYE[i]) ** 2 for i in range(3))) - EYE_R - 3.2; slit = np.abs(z - EYE[2] + 1 - .28 * (y - EYE[1])) - 10.4 * np.sqrt(np.clip(1 - ((y - EYE[1]) / 19) ** 2, 0, 1)); d = smin(d, np.maximum(lid, -np.maximum(slit, EYE[0] - a[0])), 3)
    for i, (c, r, w) in enumerate(((112, 246, 13), (150, 214, 14), (196, 196, 16), (246, 190, 17))): d = smin(d, ell(a, D(12 + 2 * i, c, r + 6), (w, 15, 6)), 2)      # escamas grandes de la frente
    return d


def head():
    x, y, z, info = grid((-134, -500, 225), (134, -96, 515), 2.0); p = (x, y, z); a = (np.abs(x), y, z); d = head_d(p)
    neck = np.clip((y + 330) / 40, 0, 1); under = np.clip((lip([(300, 400), (420, 440), (560, 500)], y) - z) / 20, 0, 1)
    d = warts(d, p, 25, 3.0, 5.0, .8, neck * (1 - under)); d = warts(d, p, 15, 8.0, 2.6, .55, (1 - neck) * np.clip((z - 415) / 15, 0, 1) * np.clip((np.abs(x) - 26) / 10, 0, 1) * np.clip((y + 420) / 30, 0, 1))
    k = (y * .9 - z * .55) / 27; f = np.abs(k - np.round(k)) * 27; d = d + 4.5 * np.exp(-(f / 2.8) ** 2) * under * neck                                 # placas del cogote
    for i in range(4): d = d + 3.2 * np.exp(-((y + 318 - 15 * i - 10 * np.sin((z - 380) / 40)) / 2.8) ** 2) * neck * (1 - under) * np.clip((410 - z) / 30, 0, 1)
    # Boca: lo que queda debajo del labio de arriba se saca, con el paladar hundido.
    front = y < D(0, 282, 0)[1]; cut = np.where(front, z - lip(LIP_UP, y), 60.0); d = smax(d, np.where(front, -cut, d), 3.0)
    pal = smax(smax(limb(p, [(*D(0, 276, 330), 48, 34), (*D(0, 180, 322), 40, 24), (*D(0, 104, 336), 20, 18)], 8), y - D(0, 300, 0)[1], 2), z - 420, 2); d = smax(d, -pal, 2.5)
    return mesh(np.maximum(d, y + 104), info, 1)


def jaw():
    x, y, z, info = grid((-88, -490, 270), (88, -262, 410), 1.7); p = (x, y, z); a = (np.abs(x), y, z)
    d = limb(p, [(*D(0, 300, 372), 64, 36), (*D(0, 230, 418), 57, 34), (*D(0, 165, 448), 40, 29), (*D(0, 124, 446), 24, 24)], 10, 2.3)
    d = smin(d, ell(a, D(54, 288, 366), (18, 36, 34)), 8); d = smin(d, chain(p, [(*D(0, 122, 452), 13), (*D(0, 108, 432), 9), (*D(0, 97, 402), 3)], 3), 7); d = smin(d, chain(a, [(*D(10, 128, 474), 9), (*D(0, 150, 486), 9)], 3), 8)
    d = warts(d, p, 19, 5.0, 2.8, .5, np.clip((np.abs(x) - 24) / 10, 0, 1)); d = smax(d, z - lip(LIP_LOW, y), 3.0)
    inn = limb(p, [(*D(0, 300, 350), 46, 26), (*D(0, 225, 396), 41, 25), (*D(0, 160, 424), 26, 17), (*D(0, 132, 426), 13, 11)], 6); d = smax(d, -inn, 2.5)
    return mesh(d, info, 1)


def throat():
    """Fondo de la boca: así no se ve para el otro lado."""
    x, y, z, info = grid((-62, -372, 318), (62, -270, 420), 2.2); p = (x, y, z); return mesh(ell(p, D(0, 292, 344), (54, 32, 34)) + 2.0 * np.sin(np.hypot(x, z - 390) / 2.6) * (y < -325), info, 1)


def tongue():
    x, y, z, info = grid((-46, -470, 300), (46, -290, 400), 1.7); p = (x, y, z)
    d = limb(p, [(*D(0, 300, 362), 30, 15), (*D(0, 236, 388), 30, 14), (*D(0, 188, 398), 25, 12), (*D(0, 160, 392), 15, 7)], 8); return mesh(d + 3.2 * np.exp(-(x / 3.4) ** 2) * (z > lip([(150, 392), (236, 392), (300, 366)], y)), info, 1)


def eyes(): return join([ball(EYE * [s, 1, 1] - [s * 1.0, 0, 0], EYE_R, 20, 14) for s in (1, -1)])


# ---------------------------------------------------------------- cuerpo y panza
def body():
    x, y, z, info = grid((-215, -225, 120), (215, 420, 450), 3.4); p = (x, y, z); a = (np.abs(x), y, z)
    d = ell(p, (0, 76, 300), (176, 280, 128)); d = smin(d, ell(a, (96, -92, 300), (58, 72, 70)), 26); d = smin(d, ell(a, (104, 262, 262), (78, 88, 78)), 26)
    d = d + 3.4 * np.sin((y * .8 + z * .5 + 12 * np.sin(z / 30)) / 8.0) * np.clip((np.abs(x) - 120) / 30, 0, 1) * .5; d = warts(d, p, 30, 17.0, 4.5, .5, np.clip((40 - y) / 40, 0, 1)); return mesh(d, info, 1)


BELLY = lambda p, off=0.0: ell(p, (0, 74, 298), (172 + off, 288 + off, 156 + off))
ROWS_Y = (-168, -96, -14, 72, 156, 236, 300)


def belly_edge(x, y):
    """Distancia a la junta más cercana de las placas de la panza."""
    c = np.min([np.abs(y - r - 10 * np.cos(x / 60)) for r in ROWS_Y], 0); return np.minimum(c, np.abs(np.abs(x) + 6 * np.sin(y / 30)) if False else np.where(np.abs(x) < 60, np.abs(x), 99))


def belly():
    x, y, z, info = grid((-176, -236, 125), (176, 345, 330), 2.6); p = (x, y, z); d = BELLY(p); e = np.broadcast_to(belly_edge(x, y), d.shape)
    top = 226 + 74 * np.clip((-60 - y) / 130, 0, 1); d = d + 7.0 * np.clip(1 - e / 9.0, 0, 1) ** 1.5 + 2.2 * np.exp(-((e - 17) / 2.4) ** 2); return mesh(smax(d, z - top - 14 * np.cos(y / 28) ** 2 * .6, 8), info, 1)


def tail():
    x, y, z, info = grid((-62, 330, 100), (62, 545, 290), 2.2); p = (x, y, z); d = limb(p, [(*a, r, r * 1.06) for a, r in zip(TAIL, (50, 38, 27, 16, 4))], 14); d = warts(d, p, 21, 6.0, 4.0, .7, np.clip((520 - y) / 40, 0, 1))
    k = (y + .35 * z) / 17; f = np.abs(k - np.round(k)) * 17; return mesh(d + 2.2 * np.exp(-(f / 2.2) ** 2) * np.clip((190 - z) / 20, 0, 1), info, 1)


# ---------------------------------------------------------------- patas
def folds(d, t, at, deep=3.4, wide=2.8, where=1.0):
    """Pliegues de la piel en las articulaciones."""
    for a in at: d = d + deep * np.exp(-((t - a) / wide) ** 2) * where
    return d


FORE_TOES = [(-52, 34, 17, .30), (-18, 50, 19, .06), (20, 50, 19, -.10), (56, 30, 17, -.42)]                  # costado, cuánto se adelanta, radio, giro
HIND_TOES = [(-32, 30, 17, .16), (4, 40, 18, 0), (40, 28, 17, -.24)]


def toes_of(paw, table, k=1.0):
    """Dedos de una pata: (base, nudillo, punta, radio, dirección)."""
    out = []
    for s, fwd, r, yaw in table:
        v = np.array([-np.sin(yaw), -np.cos(yaw), 0.0]); b = np.array(paw) + np.array([s * .72, -8, 6]) * k; m = np.array(paw) + np.array([s, -fwd * .72, 8]) * k; out.append((b, m, m + v * r * 1.25 * k + np.array([0, 0, -13 * k]), r * k, v))
    return out


def claws_of(paw, table, k=1.0, big=1.0):
    parts = []
    for b, m, t, r, v in toes_of(paw, table, k):
        z0 = t[2]; L = 46 * k * big; parts.append(spike([t - v * r * .3 + [0, 0, 4 * k], t + v * L * .42 + [0, 0, 6 * k], t + v * L * .80 + [0, 0, -5 * k], [*(t + v * L)[:2], 2.0]], [r * .86, r * .80, r * .50, .8], 12, .86, (1, 0, 0), 9, .12))
    return parts


def fore_d(p, ember):
    k = 1.28 if ember else 1.0; paw = np.array(PAW) + (np.array([6, -8, 8]) if ember else 0)
    d = limb(p, [(96, -104, 312, 70, 80), (*SHO, 74, 82), (178, -72, 250, 66, 72), (*ELB, 54, 60)], 18); d = smin(d, ell(p, (166, -98, 296), (62, 76, 66)), 16)
    if ember: d = smin(d, limb(p, [(*ELB, 54, 60), (214, -88, 146, 64, 66), (*WRI, 66, 60), (*paw, 74, 46)], 16), 12)
    else: d = smin(d, limb(p, [(*ELB, 52, 56), (212, -86, 146, 52, 55), (*WRI, 49, 47), (*paw, 56, 34)], 14), 12)
    for b, m, t, r, v in toes_of(paw, FORE_TOES, k): d = smin(d, chain(p, [(*b, r * 1.05), (*m, r * 1.06), (*t, r * .86)], 5), 7); d = smin(d, ell(p, tuple(m + [0, 0, r * .35]), (r * .95, r * .8, r * .85)), 4)
    return d, paw, k


def fore(ember):
    x, y, z, info = grid((40, -330, 0), (330, 30, 392), 2.1); p = (x, y, z); d, paw, k = fore_d(p, ember)
    up = np.clip((z - 150) / 40, 0, 1); d = warts(d, p, 30 if not ember else 32, 11.0, 5.5, .62, up if ember else np.clip((z - 60) / 30, 0, 1))
    t = z - .45 * (y - ELB[1]); d = folds(d, t + 3 * noise((x, y, z), (30, 30, 30), 4), (176, 164, 152) if not ember else (206, 192), 3.6, 3.0, np.clip((40 - y + ELB[1]) / 40, 0, 1))
    low = z + .30 * (y - WRI[1]); d = folds(d, low + 3 * noise((x, y, z), (24, 24, 24), 5), (56, 66, 78) if not ember else (70, 84, 98, 114, 130), 3.8 if ember else 3.0, 2.8)
    if ember:                                                            # brasa: costras grandes con grietas
        lowr = np.clip((178 - z) / 26, 0, 1); near = np.abs(d) < 14; q = [np.broadcast_to(a, d.shape)[near] for a in p]; w = worley(q, 40, 21.0, 1.0); e = d.copy(); e[near] += (np.clip(w - 1.35, 0, 1) * 5.0 - 1.5) * np.broadcast_to(lowr, d.shape)[near]; d = e
    for b, m, tp, r, v in toes_of(paw, FORE_TOES, k):                     # rollitos de cada dedo
        u = (x - m[0]) * v[0] + (y - m[1]) * v[1]; w = np.abs((x - m[0]) * -v[1] + (y - m[1]) * v[0]); d = folds(d, u, (-12 * k, -2 * k, 8 * k), 2.6, 2.4, np.clip((r * 1.1 - w) / 6, 0, 1) * np.clip((z - 14) / 10, 0, 1))
    return mesh(np.maximum(d, 1.5 - z), info, 1)


def hind_d(p):
    d = limb(p, [(*HIP, 62, 78), (156, 248, 198, 66, 76), (*KNEE, 58, 64), (182, 262, 104, 55, 58), (*ANK, 54, 54), (184, 270, 26, 58, 58)], 16); d = smin(d, ell(p, (186, 262, 22), (58, 66, 26)), 12); d = smin(d, ell(p, (200, 186, 160), (32, 22, 26)), 8)          # rodilla
    for b, m, t, r, v in toes_of(SOLE, HIND_TOES): d = smin(d, chain(p, [(*b, r), (*m, r * 1.04), (*t, r * .86)], 5), 7)
    return d


def hind():
    x, y, z, info = grid((60, 140, 0), (278, 392, 352), 2.1); p = (x, y, z); d = hind_d(p)
    d = warts(d, p, 30, 14.0, 5.0, .6, np.clip((z - 62) / 30, 0, 1)); low = z + .18 * (y - ANK[1]); d = folds(d, low + 3 * noise((x, y, z), (26, 26, 26), 7), (74, 88, 102), 3.6, 3.0); d = folds(d, z - .3 * (y - KNEE[1]) + 4 * noise((x, y, z), (30, 30, 30), 9), (128, 138), 3.0, 2.8)
    return mesh(np.maximum(d, 1.5 - z), info, 1)


JOBS = {"head": ("head", ()), "jaw": ("jaw", ()), "tongue": ("tongue", ()), "throat": ("throat", ()), "eyes": ("eyes", ()), "body": ("body", ()), "belly": ("belly", ()), "tail": ("tail", ()),
        "ember.L": ("fore", (True,)), "arm.R": ("right", ("fore", False)), "leg.L": ("hind", ()), "leg.R": ("right", ("hind",))}


def right(fn, *a): return mirrored(globals()[fn](*a))
