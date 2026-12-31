"""Piezas del arma del Croco."""
from base import *

O_ = lambda c, r: at(c, r)
FWD_ = np.array([0, -1.0, 0])


def flat2(poly, step=3.0, pad=10):
    q = np.array(poly, float); lo, hi = q.min(0) - pad, q.max(0) + pad; return lo, hi


def volume(poly, w, step=2.4, pad=9):
    """Grilla que cubre un contorno (columna, fila) y w de medio ancho. Devuelve puntos, columna, fila e info."""
    lo, hi = flat2(poly, pad=pad); a, b = at(hi[0], hi[1]), at(lo[0], lo[1])
    x, y, z, info = grid((-w - pad, a[1], a[2]), (w + pad, b[1], b[2]), step)
    return (x, y, z), GX - y, GY - (z - ZH), info


def outline(p, poly):
    q = np.array([(GX - a, GY - b + ZH) for a, b in poly], float); return inside_distance(p[1][0], p[2][0], q)[None]


def rounded(d, side, w, r):
    """Extruido con los cantos redondeados."""
    e1, e2 = d + r, np.abs(side) - w + r
    return np.sqrt(np.maximum(e1, 0) ** 2 + np.maximum(e2, 0) ** 2) + np.minimum(np.maximum(e1, e2), 0) - r


def done(d, info, keep=1): return mesh(nd.gaussian_filter(d, .6), info, keep)


def plate(name):
    from base import PLATES
    poly, sec = PLATES[name]; w = 112 if name in ("can_up", "can_low", "esc_up2", "esc_low2") else 72; p, c, r, info = volume(poly, w); d = outline(p, poly)
    if sec[0] == "flat":
        _, hw, rd = sec; hw = hw if name != "rec_up" else hw * np.interp(c, [285, 330, 380], [.62, .85, 1.0])
        if name == "rec_low": hw = hw * np.interp(c, [285, 340, 400], [.62, .88, 1.0])
        return done(rounded(d + .0, p[0], hw, rd), info)
    kind, c0, ry, _ = sec; rz = flare(name, c); up = (c0 - r) if kind == "up" else (r - c0)
    body = (np.sqrt((np.maximum(up, 0) / ry) ** 2 + (p[0] / rz) ** 2) - 1) * np.minimum(ry, rz)
    e = smax(body, d, 5.0)
    if name.startswith("esc_"):                                         # boca abierta: se ve el hueco en D
        hole = (np.sqrt((np.maximum(up - 4, 0) / (ry * .70)) ** 2 + (p[0] / (rz * .72)) ** 2) - 1) * ry * .7; hole = np.maximum(hole, 9 - up); front = 900 if name.endswith("2") else 9999
        e = np.maximum(e, -np.maximum(hole, front - c))
    if name in ("can_up", "can_low"):                                   # pétalo: cáscara, abierta hacia el rayo
        edge = np.interp(c, [600, 760, 900, 1080], [30, 40, 60, 84]); hole = (np.sqrt((np.maximum(up, 0) / (ry * .80)) ** 2 + (p[0] / edge) ** 2) - 1) * 60; e = smax(e, -np.maximum(hole, 860 - c), 3)
    return done(e, info)


def side_petals():
    poly = SIDE; p, c, r, info = volume(poly, 60); up = 372 - r; e = smax((np.sqrt((np.maximum(up, 0) / 74) ** 2 + (p[0] / 44) ** 2) - 1) * 44, outline(p, poly), 5); v, f, n = done(e, info)
    o = at(0, AXIS); out = []
    for s in (1, -1):
        g = v - [0, 0, o[2]]; k = n; R = lambda a: np.stack([s * a[:, 2], a[:, 1], -s * a[:, 0]], 1); out.append((R(g) + [0, 0, o[2]], f, R(k), np.zeros((len(v), 2), np.float32)))
    a, b, c_, d = join(out); return a.astype(np.float32), b.astype(np.int32), c_.astype(np.float32), d


def solid_(name):
    poly, w, rd = {**SOLIDS, **CHEEK}[name]; p, c, r, info = volume(poly, w); d = outline(p, poly)
    if "grip" in name:
        # Ovalada, más ancha abajo.
        lo, hi = min(b for _, b in poly), max(b for _, b in poly); w = w * np.interp(r, [lo, lo + 40, hi - 45, hi], [1.0, .88, .94, 1.12]); e = np.sqrt(np.clip((d + 30) / 30, 0, None) ** 2 + (p[0] / w) ** 2) - 1; d = e * 26
        return done(d, info)
    return done(rounded(d, p[0], w, rd), info)


def guard():
    p, c, r, info = volume(GUARD, 26, 2.0); d = np.maximum(outline(p, GUARD), -outline(p, GUARD_HOLE)); return done(rounded(d, p[0], np.interp(r, [545, 565], [22, 13]), 5), info)


def turned(c, r, profile, seg=26, axis=(0, -1.0, 0), q=None, crease=32, squash=1.0): return lathe(at(c, r), axis, profile, seg, squash, None, crease, q)


def drum():
    """Tambor: seis caras apenas marcadas."""
    v, f, n, q = turned(0, AXIS, [(438, 0.05), (438, 36), (444, 42), (450, 43.5), (548, 43.5), (554, 42), (560, 37), (560, 24), (552, 23), (552, .05)], 36)
    return v, f, n, q


def knob():
    a = unit([0, .69, .72]); o = at(333, 414); return join([lathe(o - a * 10, a, [(0, 27), (16, 25), (22, 20), (24, .05)], 26, crease=40), ])


def knob_top():
    a = unit([0, .69, .72]); o = at(333, 414); return lathe(o + a * 12, a, [(0, 19), (0, 25), (3, 28), (13, 28), (17, 25), (17, 18), (14, 16), (14, .05)], 28)


def dark():
    """Mecanismo oscuro: se ve entre las chapas."""
    poly = [(296, 452), (358, 440), (392, 386), (440, 380), (452, 398), (430, 424), (424, 460), (430, 496), (452, 518), (440, 528), (400, 506), (350, 488), (296, 484)]
    p, c, r, info = volume(poly, 36); v = done(rounded(outline(p, poly), p[0], 34, 5), info); s = lambda a: (*a, np.zeros((len(a[0]), 2), np.float32)) if len(a) == 3 else a
    return join([s(v), turned(0, AXIS, [(400, 30), (426, 30), (430, 26), (442, 26)], 20), turned(0, 385, [(540, 17), (640, 17)], 16), turned(0, 536, [(540, 17), (640, 17)], 16),
                 turned(0, AXIS, [(424, 34), (424, 38), (436, 38), (436, 30)], 20)])


def slab_(poly, w, bevel=1.5, q=None, x=0.0):
    return slab([(-(a - GX), GY - b + ZH) for a, b in poly], w, ((x, 0, 0), (0, 1, 0), (0, 0, 1)), bevel, 30, q)


def gold_bits(): return join([slab_([(395, 350), (412, 348), (462, 363), (400, 375)], 20, 3), slab_([(410, 543), (434, 543), (425, 560), (430, 586), (416, 573), (408, 556)], 13, 3)])


def bore(c0, c1, r, rad, hole=.62): return turned(0, r, [(c0, rad), (c1 - 3, rad), (c1, rad - 3), (c1, rad * hole), (c1 - 5, rad * hole), (c1 - 5, .05)], 22)


def rev_dark(): return join([bore(600, 852, 412, 30), bore(600, 852, 515, 30)])
def esc_dark(): return join([turned(0, 398, [(640, 27), (872, 27), (872, .05)], 20), turned(0, 520, [(640, 27), (872, 27), (872, .05)], 20)])
def rif_dark(): return join([bore(600, 1163, 398, 24), bore(600, 1150, 496, 20)])
def fra_dark(): return join([bore(600, 1339, 420, 21), bore(600, 1330, 516, 21)])
def can_dark(): return join([turned(0, AXIS, [(556, 20), (580, 30), (640, 24), (690, 34), (700, 34), (704, 26), (704, 14), (690, 12), (690, .05)], 24), turned(505, 330, [(0, 11), (50, 11)], 12, (0, -.2, -.98)), turned(470, 330, [(0, 9), (50, 9)], 12, (0, .2, -.98)),
                                    turned(0, 372, [(640, 15), (740, 15)], 14), turned(0, 548, [(640, 15), (740, 15)], 14)])
def neck(c0, c1, r=492, rad=25): return turned(0, r, [(c0, rad), (c0 + 6, rad + 2), (c1 - 6, rad + 2), (c1, rad)], 20, squash=1.0)
def esc_sight(): return slab_([(857, 346), (910, 331), (928, 318), (952, 318), (953, 344)], 20, 3)
def rif_sight(): return slab_(rif([(1545, 502), (1610, 488), (1635, 465), (1670, 465), (1674, 502)]), 17, 3)
def fra_sight(): return slab_(fra([(1865, 488), (1940, 473), (1955, 456), (1986, 456), (1993, 490)]), 15, 3)
def rev_sight(): return slab_(rev([(822, 270), (890, 256), (908, 240), (938, 240), (940, 272)]), 17, 3)


def scope(gold):
    """Mira del francotirador: cuerpo torneado, torretas y soportes."""
    k = lambda px: px * .769 - 211; r = 363 * .769 + 29
    if gold:
        a = [turned(0, r, [(k(683), 24), (k(683), 36.5), (k(712), 37.5), (k(716), 35)], 26), turned(0, r, [(k(800), 35), (k(805), 35), (k(828), 29), (k(832), 20)], 26), turned(0, r, [(k(845), 21), (k(845), 27), (k(878), 27), (k(878), 21)], 24),
             turned(0, r, [(k(1010), 21), (k(1010), 27), (k(1045), 27), (k(1045), 21)], 24), turned(0, r, [(k(1262), 40), (k(1262), 42), (k(1300), 43), (k(1312), 41), (k(1312), 34), (k(1290), 32), (k(1290), .05)], 26)]
        o = at(k(947), r); a += [lathe(o + [0, 0, 24], (0, 0, 1), [(0, 15), (18, 15), (20, 21), (33, 21), (35, 17), (35, .05)], 20)] + [lathe(o, (s, 0, 0), [(24, 21), (32, 21), (34, 17), (34, 10), (31, 9), (31, .05)], 20) for s in (1, -1)]
        a += [slab_(fra([(845, 385), (880, 385), (872, 440), (840, 440)]), 20, 2), slab_(fra([(1010, 385), (1045, 385), (1040, 440), (1000, 440)]), 20, 2), slab_(fra([(806, 452), (818, 435), (1055, 435), (1066, 452)]), 30, 3)]
        return join(a)
    return join([turned(0, r, [(k(712), 34), (k(790), 35), (k(806), 31)], 26), turned(0, r, [(k(826), 21), (k(905), 21), (k(918), 30), (k(976), 30), (k(990), 21), (k(1048), 21), (k(1145), 40), (k(1265), 41)], 26, crease=28), turned(0, r, [(k(694), 25), (k(694), .05)], 22, (0, -1, 0))])


def rings():
    out = []
    for c, rad in ((1062, 150), (1156, 140)):
        a = np.linspace(0, 2 * np.pi, 56, endpoint=False); o = at(c, AXIS); path = o + np.stack([np.cos(a) * rad, 0 * a, np.sin(a) * rad], 1); out.append(tube_mesh(path, 8.5, 10, True))
    return join(out)


def can_tip(): return slab_(can([(595, 312), (620, 300), (700, 300), (775, 335), (712, 398), (655, 392)]), 46, 9)


JOBS = {n: ("plate", (n,)) for n in PLATES}
JOBS.update({n: ("solid_", (n,)) for n in {**SOLIDS, **CHEEK}})
JOBS.update({"guard": ("guard", ()), "drum": ("drum", ()), "knob": ("knob", ()), "knob_top": ("knob_top", ()), "dark": ("dark", ()), "bits": ("gold_bits", ()), "rev_dark": ("rev_dark", ()), "esc_dark": ("esc_dark", ()), "rif_dark": ("rif_dark", ()), "fra_dark": ("fra_dark", ()),
             "can_dark": ("can_dark", ()), "esc_neck": ("neck", (258, 306)), "can_neck": ("neck", (262, 306, 480, 30)), "esc_sight": ("esc_sight", ()), "rif_sight": ("rif_sight", ()), "fra_sight": ("fra_sight", ()), "rev_sight": ("rev_sight", ()),
             "scope_gold": ("scope", (True,)), "scope": ("scope", (False,)), "can_side": ("side_petals", ()), "rings": ("rings", ()), "can_tip": ("can_tip", ())})
