"""El cuerpo de Pipo: cabeza de gorila con melena y barba, traje negro, cuero de las pantorrillas, guantes y botas."""
from base import *

EYE = np.array([32.0, 425 - CX, zz(151)])
MOUTH = lambda x: 195.5 + 8.5 * np.clip(np.abs(x) / 40, 0, 1.2) ** 2          # fila de la boca: comisuras caídas


def face_d(p):
    """Piel: ceño, nariz ancha y hocico."""
    x, y, z = p; a = (np.abs(x), y, z)
    d = ell(p, P(0, 470, 158), (54, 58, 50))
    d = smin(d, ell(p, P(0, 432, 190), (43, 32, 25)), 12)                                    # hocico
    d = smin(d, chain(a, [C(0, 417, 141, 8), C(12, 412, 139, 10), C(27, 413, 131, 10.5), C(44, 428, 131, 8.5), C(54, 448, 143, 6)], 5), 7)     # ceño
    d = smin(d, ell(a, P(42, 440, 171), (17, 21, 14)), 10)                                   # pómulo
    d = smin(d, chain(p, [C(0, 420, 146, 8), C(0, 412, 160, 11)], 3), 8)
    d = smin(d, ell(p, P(0, 410, 169), (15, 12, 12)), 6); d = smin(d, ell(a, P(17, 412, 173), (11.5, 11, 10)), 3.5)          # nariz
    return d


def hair_d(p):
    x, y, z = p; a = (np.abs(x), y, z)
    d = ell(p, P(0, 484, 116), (59, 76, 62))
    d = smin(d, ell(p, P(0, 516, 150), (56, 52, 56)), 20)
    d = smin(d, ell(a, P(36, 466, 178), (25, 40, 44)), 14)                                   # patillas
    d = smin(d, ell(p, P(0, 432, 217), (33, 23, 19)), 16); d = smin(d, chain(a, [C(46, 462, 196, 15), C(24, 438, 216, 14)], 6), 10)
    return d


def hair_line(x, c, r):
    """> 0 donde hay pelo: frente, sienes, patillas y barba dejan ver la cara."""
    ax_ = np.abs(x)
    f = np.hypot((ax_ - 0) / 50, (r - 160) / 40); f = np.where(r > 160, np.hypot(ax_ / 45, (r - 160) / 52), f)
    peak = 7 * np.clip(1 - ax_ / 18, 0, 1)                                                   # pico de la frente
    return np.maximum((f - 1) * 42 + peak * (r < 150), (c - 455 - np.clip((150 - r) * .1, 0, 5)) * .9)


def strands(p, d, near=9.0):
    """Mechones peinados hacia atrás y hacia abajo, alrededor de la cara."""
    out = np.zeros_like(d); m = np.abs(d) < near; x, y, z = (c[m] for c in p); c0, r0 = y - (448 - CX), z - zz(158)
    ra, an = np.hypot(c0, r0), np.arctan2(r0, c0); ln = an * np.maximum(ra, 30); wob = 5 * noise((x, ra, ln), (26, 26, 40), 8)
    n1 = noise((x + wob, ra + wob, ln), (6.5, 6.5, 70), 3); n2 = noise((x + wob, ra + wob, ln), (14, 14, 60), 5)
    out[m] = 5.6 * (np.abs(n1) ** .8 - .35) + 6.0 * (np.abs(n2) - .3); return out


def locks():
    """Puntas de pelo sueltas: el borde dentado de la melena, las patillas y la barba."""
    h, info = grid_hair(); g = rnd(11); out = []
    dirs, orig = [], []
    for _ in range(900):
        d = unit(g.normal(size=3)); o = np.array(P(0, 484 + 14 * g.uniform(-1, 1), g.uniform(110, 190))); dirs.append(d); orig.append(o)
    dirs, orig = np.array(dirs), np.array(orig); q = np.stack([reach(h, info, orig[i:i + 1], dirs[i:i + 1], 130, -1.0)[0] for i in range(len(dirs))]); taken = []
    for p, d in zip(q, dirs):
        r, c, x = FLOOR - p[2], p[1] + CX, p[0]
        if hair_line(x, c, r) < 5 or r > 236 or (r > 175 and c > 505) or (abs(x) > 48 and 478 < c < 524 and 122 < r < 176) or c > 556 or (c < 482 and r < 168) or (c < 470 and r < 196): continue
        if any(np.linalg.norm(p - t) < 11.5 for t in taken): continue
        taken.append(p); v = np.array([0, p[1] - (446 - CX), p[2] - zz(158)]); flow = unit(np.cross([1.0, 0, 0], unit(v))); flow = flow * (1 if flow @ np.array([0, 1, .001]) * (1 if r < 165 else -1) > 0 else -1)
        if c < 470 and r > 165: flow = unit([.25 * np.sign(x), .25, -1])
        n = unit(d + [0, 0, 0]); flow = unit(flow - n * (flow @ n)); L = g.uniform(24, 36) * (1.1 if c > 500 else .8); rad = g.uniform(5.5, 7.5)
        out.append(spike([p - flow * L * .6 - n * 7, p + flow * L * .1 - n * 1.8, p + flow * L * .7 + n * g.uniform(3.5, 6.5)], [rad * .7, rad, .3], 7, .5, np.cross(flow, n), 6))
    return join(out)


def grid_hair():
    x, y, z, info = grid((-90, 372 - CX, zz(262)), (90, 610 - CX, zz(30)), 2.5); return hair_d((x, y, z)) - 3, info


def head():
    x, y, z, info = grid((-82, 384 - CX, zz(262)), (82, 600 - CX, zz(38)), 1.2); p = (x, y, z); a = (np.abs(x), y, z); col, row = y + CX, FLOOR - z
    f, h = face_d(p), hair_d(p)
    e = [np.abs(x) - EYE[0], y - EYE[1], z - EYE[2]]
    f = smax(f, -ell(a, EYE + [0, -3, 0], (15, 11, 8.5)), 5)                                  # cuencas
    f = smin(f, ell(a, EYE + [1, .5, -7.6], (14, 9, 4.0)), 3.5); f = smin(f, chain(a, [(*(EYE + [-13, -1, 5.5]), 4.5), (*(EYE + [2, -2, 7.2]), 5), (*(EYE + [15, 5, 7.5]), 4)], 2), 3)           # párpados
    f = smax(f, -ell(a, P(12, 402.5, 173), (6.4, 8.5, 5.4)), 1.6)                               # fosas
    mr = zz(MOUTH(x)); lip = np.clip(1 - np.abs(z - mr) / 9, 0, 1) * (np.abs(x) < 44) * (col < 440)
    f = f - 3.2 * np.sin(np.clip(np.abs(z - mr) / 9, 0, 1) * np.pi) * (np.abs(x) < 42) * (col < 445)                                 # labios
    f = f + 2.0 * np.clip(1 - np.abs(np.abs(x) - (21 + (row - 168) * .72)) / 2.4, 0, 1) * (row > 170) * (row < 192) * (col < 440)       # surcos
    f = f + 1.6 * np.clip(1 - np.abs(np.abs(x) - 4.5) / 1.6, 0, 1) * (row > 124) * (row < 146) * (col < 425)                             # entrecejo
    f = f + 1.2 * np.clip(1 - np.abs(((row + .3 * np.abs(x)) / 6.5) % 1 - .5) * 6, 0, 1) * (row > 150) * (row < 163) * (np.abs(x) < 16) * (col < 425)
    hl = hair_line(x, col, row); hd = h - 4 + strands(p, h) + 7.5 * np.clip(-hl / 5, 0, 1) + 30 * np.clip(-hl / 8 - 1, 0, 1)
    d = smin(f, hd, 2.0)
    d = smin(d, ell(a, P(61, 501, 149), (8, 15, 20)), 3); d = smax(d, -ell(a, P(68, 498, 150), (6, 9, 13)), 2.5); d = smin(d, chain(a, [C(66, 503, 145, 2.6), C(66, 500, 158, 2.6)]), 1.5)       # orejas
    d = smin(d, limb(p, [(*P(0, 500, 190), 46, 46), (*P(0, 512, 258), 52, 54)], 4), 6)
    d = smax(d, -np.maximum(np.abs(z - mr) - 1.1, np.maximum(np.abs(x) - 41, col - 438)), .8)
    return mesh(d, info, 1)


def suit():
    """Traje negro: tronco y mangas, con pliegues en la axila y en el codo."""
    x, y, z, info = grid((-262, 372 - CX, zz(520)), (262, 640 - CX, zz(205)), 2.0); p = (x, y, z); a = (np.abs(x), y, z); row = FLOOR - z
    t = np.maximum(torso_d(p, -3), z - zz(214)); u = upper_d(a); d = smin(t, u, 16)
    S_ = np.array(SHOULDER); T = unit(_E_ - S_); s = sum((a[i] - S_[i]) * T[i] for i in range(3)); arm_ = np.clip((s - 5) / 25, 0, 1) * np.clip((a[0] - 118) / 14, 0, 1)
    pit = np.clip(1 - np.abs(a[0] - 116) / 34, 0, 1) * np.clip((row - 225) / 20, 0, 1) * np.clip((390 - row) / 40, 0, 1); fan = np.arctan2(row - 210, a[0] - 60)
    d = d + 2.6 * pit * np.clip(np.sin(fan * 46 + 2 * noise(p, 40, 2)) * 1.6 - .5, 0, 1)
    d = d + arm_ * (3.0 * noise((s + .35 * y + 10 * noise(p, 50, 7), a[0], y), (12, 60, 46), 3) + 2.6 * np.clip(1 - np.abs(((s + .5 * y) / 26 + .5 * noise(p, 44, 9)) % 1 - .5) * 5, 0, 1))
    d = np.maximum(d, zz(515) - z); d = np.maximum(d, np.where(a[0] > 135, sum((a[i] - _E_[i]) * unit(_W_ - _E_)[i] for i in range(3)) - 14, -9))
    return mesh(d, info, 1)


_E_, _W_ = np.array(ELBOW), np.array(WRIST)


def pants():
    """Pantalón corto y traje de las piernas: asoma por la entrepierna y detrás de la rodilla."""
    x, y, z, info = grid((-172, 400 - CX, zz(778)), (172, 606 - CX, zz(468)), 1.9); p = (x, y, z); a = (np.abs(x), y, z); row, col = FLOOR - z, y + CX
    t = smax(torso_d(p, -2), zz(588 + .0 * x) - z, 18); leg = smin(thigh_d(a, -4), limb(a, [(*P(98, 508, 700), 44, 58), (*P(104, 518, 775), 47, 57)], 6), 8); d = smin(t, leg, 12)
    d = smax(d, -ell(p, P(0, 500, 640), (9, 110, 34)), 10)
    d = d + 1.8 * np.clip(1 - np.abs(np.abs(x) - 44) / 1.8, 0, 1) * (row < 575) * (np.abs(d) < 6) + 1.6 * np.clip(1 - np.abs(x) / 1.6, 0, 1) * (row < 585) * (np.abs(d) < 6)                       # costuras
    d = d + 2.0 * noise(p, (34, 34, 15), 4) + 2.8 * np.clip((col - 520) / 20, 0, 1) * np.clip((row - 668) / 10, 0, 1) * np.clip(1 - np.abs(((row + .2 * x) / 13 + .4 * noise(p, 30, 6)) % 1 - .5) * 4, 0, 1)
    return mesh(d, info, 1)


def calf(sg):
    x, y, z, info = grid((40, 440 - CX, zz(916)), (186, 604 - CX, zz(722)), 1.7); p = (x, y, z); row = FLOOR - z
    d = shin_d(p, -3.5); d = d + 2.0 * noise(p, (30, 30, 13), 5) + 2.6 * np.clip(1 - np.abs(((row + .25 * x) / 17 + .5 * noise(p, 30, 8)) % 1 - .5) * 4.5, 0, 1); d = np.maximum(d, np.maximum(z - zz(728), zz(912) - z))
    m = mesh(d, info, 1); return m if sg > 0 else mirrored(m)


def boot_uvw(p): return local(p, FLAT_A, FOOT_SIDE, FOOT_DIR, np.array([0, 0, 1.0]))


SOLE = [(-60, 24), (-61, 40), (-52, 47), (20, 47), (60, 53), (100, 52), (122, 42), (134, 22)]            # largo y medio ancho


def sole_w(v): return np.where((v > -61) & (v < 137), curve([(-62, 0), (-58, 26), (-46, 42), (-10, 45), (50, 51), (92, 52), (116, 44), (130, 26), (137, 0)], np.clip(v, -62, 137)), 0)


def boot(sg):
    """Borcego de cuero con puntera redonda y la caña metida bajo la canillera."""
    x, y, z, info = grid((36, 368 - CX, 0), (232, 612 - CX, 108), 1.6); p = (x, y, z); u, v, w = boot_uvw(p)
    A = lambda a, b, c: tuple(FLAT_A + FOOT_SIDE * a + FOOT_DIR * b + [0, 0, c])
    d = ell((u, v, w), (0, 86, 22), (48, 46, 39)); d = smin(d, limb((u, v, w), [((0, -14, 26)[0], -14, 26, 44, 44), (0, 60, 22, 48, 40)], 5), 14)
    d = smin(d, limb(p, [(*A(0, -8, 20), 44, 50), (*A(0, -4, 62), 43, 48), (*A(0, -2, 100), 42, 46)], 6), 14)
    toe = np.clip((v - 62) / 6, 0, 1); d = d - 1.8 * toe + 1.8 * np.clip(1 - np.abs(v - 62) / 1.8, 0, 1) * (w > 12) + 1.4 * noise(p, (24, 24, 16), 3) * (1 - toe)
    d = d + 1.6 * np.clip(1 - np.abs(v + 26 - .3 * (w - 30)) / 1.8, 0, 1)
    side = (np.abs(u) - np.maximum(sole_w(v), .01)); d = np.where(w < 24, smax(d, side + 4, 3), d); d = np.maximum(d, 16 - w)
    m = mesh(d, info, 1); return m if sg > 0 else mirrored(m)


def fore(sg):
    """Cuero arrugado del antebrazo, entre los dos aros."""
    x, y, z, info = grid((140, 460 - CX, zz(562)), (300, 640 - CX, zz(398)), 1.7); p = (x, y, z); u, v, t = arm_uvt(p); d = fore_d(p, -2)
    d = d + 1.8 * noise(p, (22, 22, 16), 3) + 2.6 * np.clip(1 - np.abs(((t + .5 * u + .3 * v) / 19 + .6 * noise(p, 34, 8)) % 1 - .5) * 4.5, 0, 1); d = np.maximum(d, np.maximum(6 - t, t - ARM_L - 6))
    m = mesh(d, info, 1); return m if sg > 0 else mirrored(m)


def glove(sg):
    """Guante de cuero con los dedos grises, medio cerrados."""
    x, y, z, info = grid((186, 438 - CX, zz(668)), (314, 574 - CX, zz(520)), 1.15); p = (x, y, z); W = _W_; row = FLOOR - z
    d = limb(p, [(*(W + (0, 0, 8)), 27, 31), (*(W + (6, -6, -14)), 25, 34), (*P(262, 513, 578), 20, 41), (*P(270, 512, 600), 18, 41)], 8, 2.6)
    d = smin(d, limb(p, [(*THUMB[0][0], 16, 16), (*(THUMB[0][0] + (12, 14, 6)), 17, 20)], 4), 10)
    fs = None
    for pts in HAND["fingers"]:
        f = chain(p, [(*a, r) for a, r in pts], 1.5)
        for a, r in pts[1:3]: f = smin(f, ell(p, a, (r * 1.1, r * 1.05, r * 1.0)), 2)
        cuff = np.maximum(ell(p, pts[0][0] + np.array([.5, -1.5, -12]), (15.5, 11.6, 13.5)), 0 * x - 9); f = np.minimum(f, cuff)              # el cuero tapa la primera falange
        fs = f if fs is None else np.minimum(fs, f)
    d = smin(d, fs, 2.6); th = chain(p, [(*a, r) for a, r in THUMB], 1.5); th = np.minimum(th, chain(p, [(*THUMB[0][0], 17.0), (*THUMB[1][0], 15.0)])); d = smin(d, th, 3.5)
    d = d + 1.4 * noise(p, (16, 16, 10), 5) * (row < 595) + 1.6 * np.clip(1 - np.abs((row - 552 + .5 * (y - 5)) / 1.8), 0, 1) * (row < 590)
    m = mesh(d, info, 1); return m if sg > 0 else mirrored(m)


JOBS = {"head": ("head", ()), "locks": ("locks", ()), "suit": ("suit", ()), "pants": ("pants", ()), **{f"{n}.{s}": (n, (k,)) for n in ("calf", "boot", "fore", "glove") for s, k in (("L", 1), ("R", -1))}}
