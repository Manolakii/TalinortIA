"""Piezas de las armas de Agucci."""
from base import *

put = lambda k, m: (m[0] + np.array([AT[k], 0, ZH], np.float32), *m[1:])
Z_ = np.array([0, 0, 1.0])


def rows_mesh(g, q, crease=22, caps=True):
    """Malla cerrada de secciones [filas, puntos, xyz], con los cantos vivos."""
    a, b = g.shape[:2]; i = np.arange((a - 1) * b).reshape(-1, b); j = np.roll(i, -1, 1); v = g.reshape(-1, 3); f = [np.stack([i, j, j + b], -1).reshape(-1, 3), np.stack([i, j + b, i + b], -1).reshape(-1, 3)]
    if caps: f += [np.array([[0, k, k + 1] for k in range(1, b - 1)]), (a - 1) * b + np.array([[0, k + 1, k] for k in range(1, b - 1)])]
    f = np.concatenate(f); mid = np.repeat(g.mean(1), b, 0)[f].mean(1); return sharp(v, outward(v, f, mid), crease, q.reshape(-1, 2))


# ---------------------------------------------------------------- katana
def blade():
    """Hoja con lomo, nervio y filo, y la punta cortada en diagonal."""
    t = np.concatenate([np.linspace(0, .90, 26), np.linspace(.915, 1, 9)]); g, q = [], []
    for u in t:
        z = B0 + u * BLADE; w = 18.5 * (1 - .22 * u); th = 6.4 * (1 - .28 * u); k = np.clip((u - .915) / .085, 0, 1); lo = -w + (2 * w - 1.0) * k ** 1.7; hi = w; th *= 1 - .86 * k ** 1.5; sh = max(-w * .02, lo + (hi - lo) * .52); y0 = bend(z)
        sec = [(0, lo), (th, sh), (th * .72, hi - 2.2 * (1 - k)), (0, hi), (-th * .72, hi - 2.2 * (1 - k)), (-th, sh)]; g.append([(x, y + y0, z) for x, y in sec]); q.append([(u, 0), (u, .55), (u, .9), (u, 1), (u, .9), (u, .55)])
    return put("k", rows_mesh(np.array(g), np.array(q)))


def iron():
    """Guarda redonda con relieves en espiral, cuello de la hoja, virolas y pomo."""
    a = [lathe((0, 0, 0), Z_, [(134, 19), (134, 43), (136, 47), (143, 47), (145, 43), (145, 38.5), (142.6, 36.5), (142.6, 20), (142.6, .05)], 40, .94, crease=30), lathe((0, 0, 0), Z_, [(134.2, 43), (134.2, 38.5), (136.4, 36.5), (136.4, 19)][::-1], 40, .94, crease=30)]
    for z, up in ((143.0, 1), (136.0, -1)):
        for k in range(6):
            b = k / 6 * 2 * np.pi + (.3 if up < 0 else 0); c = np.array([np.cos(b) * 28, np.sin(b) * 26.5]); th = np.linspace(.4, 2.6 * np.pi, 22); r = 1.4 + 6.4 * (1 - th / (2.6 * np.pi)); s = 1 if k % 2 else -1
            pts = np.stack([c[0] + r * np.cos(s * th + b), c[1] + r * np.sin(s * th + b), np.full(22, z)], 1); a.append(tube_mesh(pts, np.linspace(1.6, 1.0, 22), 4))
    a.append(slab([(-9, -20.5), (9, -20.5), (9, 19.5), (-9, 19.5)], 26, ((0, 0, 156), (1, 0, 0), (0, 1, 0)), 1.6))
    a.append(lathe((0, 0, 0), Z_, [(145, 22), (148, 22), (148, 12)], 26, 1.0)); a.append(lathe((0, 0, 0), Z_, [(120, 17), (120, 20.5), (122, 21.5), (132, 21.5), (134, 20)], 26, 1.12, side=(1, 0, 0)))
    a.append(lathe((0, 0, 0), Z_, [(-150, .05), (-150, 13), (-146, 18.5), (-141, 20.6), (-128, 20.4), (-126, 18), (-126, 14)], 26, 1.14, side=(1, 0, 0))); return put("k", join(a))


def handle(z, a, off=0.0):
    r = 1 - .07 * np.cos((z + 5) / 130 * 1.25); return np.stack([np.cos(a) * (14.6 * r + off), np.sin(a) * (18.6 * r + off), z], -1)


def tang():
    z, a = np.meshgrid(np.linspace(-128, 122, 22), np.linspace(0, 2 * np.pi, 26, endpoint=False), indexing="ij"); return put("k", surface(handle(z, a), True, 0, None, np.stack([0 * z[:, 0], 0 * z[:, 0], z[:, 0]], 1)))


def braid():
    """Trenzado: dos pares de tiras cruzadas que dejan rombos a la vista en cada costado."""
    out = []; P_ = 80.0
    for s in (1, -1):
        for ph in (0, np.pi):
            z = np.linspace(-129, 122, 84); a = ph + s * (z - 5) / P_ * 2 * np.pi; over = .9 * np.cos(a * 1 + (0 if s > 0 else np.pi)) * 1.0; c = handle(z, a, .6 + over); n = np.stack([np.cos(a) / 14.6, np.sin(a) / 18.6, 0 * a], 1); out.append(strap(c, 12.5, 3.0, n, False, None, 50))
    for z0 in (-122, 116): a = np.linspace(0, 2 * np.pi, 30, endpoint=False); out.append(strap(handle(np.full(30, z0), a, 1.2), 10, 3.2, np.stack([np.cos(a) / 14.6, np.sin(a) / 18.6, 0 * a], 1), True, None, 50))
    return put("k", join(out))


# ---------------------------------------------------------------- vaina (+Z = la boca)
def sheath(t, a, off=0.0):
    """t: de 0 (boca) a 1 (punta)."""
    k = 1 - .16 * t - .0 * t; end = np.sqrt(np.clip(1 - np.clip((t - .965) / .035, 0, 1) ** 2, .02, 1)); return np.stack([np.cos(a) * (15.5 * k * end + off), np.sin(a) * (24.5 * k * end + off) + SAG * t ** 2, 390 - 780 * t], -1)


def tube_on(t0, t1, off, seg=28, rows=6):
    t, a = np.meshgrid(np.linspace(t0, t1, rows), np.linspace(0, 2 * np.pi, seg, endpoint=False), indexing="ij"); return sheath(t, a, off), t, a


def case():
    t, a = np.meshgrid(np.concatenate([np.linspace(.05, .955, 30), np.linspace(.965, 1, 6)]), np.linspace(0, 2 * np.pi, 28, endpoint=False), indexing="ij"); g = sheath(t, a); return put("v", surface(g, True, 0, np.stack([t, a / 6.2832], -1), g.mean(1)))


def fittings():
    """Boca reforzada, punta de hierro y la oreja del cordón."""
    a = []
    for t0, t1, off in ((.0, .055, 3.2), (.938, .998, 2.6)):
        t = np.array([t0 + .001, t0 + .001, t0 + .005, t1 - .005, t1, t1]); o = np.array([-3, off - 1.6, off, off, off - 1.6, -1.5]); g = np.stack([sheath(np.full(28, u), np.linspace(0, 2 * np.pi, 28, endpoint=False), k) for u, k in zip(t, o)]); a.append(rows_mesh(g, np.zeros((*g.shape[:2], 2)), 30, False))
    m = sheath(np.full(28, .002), np.linspace(0, 2 * np.pi, 28, endpoint=False), -3); g = np.stack([m, m * [.96, .96, 1] - [0, 0, 26]]); a.append(rows_mesh(g, np.tile([5.0, 5.0], (2, 28, 1)), 30))
    a.append(slab([(-12, -4), (12, -4), (10, 8), (4, 12), (-4, 12), (-10, 8)], 13, ((0, -21, 268), (0, 0, 1), (0, -1, 0)), 2)); return put("v", join(a))


def cords():
    """Cordón ancho enrollado, con dos puntas que cuelgan."""
    out = []; a = np.linspace(0, 2 * np.pi, 40, endpoint=False); n = np.stack([np.cos(a) / 15.5, np.sin(a) / 24.5, 0 * a], 1)
    for t0, tilt, off in ((.085, .012, .6), (.118, -.016, 1.2), (.148, .020, .6), (.178, -.010, 1.6), (.128, .042, 2.4)): out.append(strap(sheath(t0 + tilt * np.sin(a), a, off), 15, 3.0, n, True, None, 50))
    out.append(ball((15.5, -14, 254), (8, 10, 11), 14, 9))
    for pts in ([(18, -14, 252), (22, -26, 226), (22, -34, 190), (20, -30, 150), (20, -36, 118)], [(18, -12, 252), (24, -8, 222), (25, -14, 188), (22, -10, 160), (23, -18, 138)]):
        c = spline(pts, 6); nr = np.tile([1.0, -.15, 0], (len(c), 1)); out.append(strap(c, np.linspace(11, 14, len(c)), 3.0, nr, False, None, 50))
    return put("v", join(out))


# ---------------------------------------------------------------- subfusil
at = lambda c, r, x=0.0: np.array([x, (c - KX) * KS, (KY - r) * KS])
def S(poly, w, bevel=2.0, x=0.0, crease=32): return slab([((c - KX) * KS, (KY - r) * KS) for c, r in poly], w, ((x, 0, 0), (0, 1, 0), (0, 0, 1)), bevel, crease)
def turn(r, prof, seg=20, x=0.0): return lathe(at(KX, r, x), (0, 1, 0), [((c - KX) * KS, k) for c, k in prof], seg)
def screw(c, r, x, rad=4.0): s = np.sign(x); return lathe(at(c, r, x), (s, 0, 0), [(-1, rad), (1.0, rad), (1.6, rad - .8), (1.6, .05)], 12)


def receiver():
    """Cuerpo de chapa, tapa, miras y culata plegada."""
    a = [S([(166, 92), (240, 92), (252, 100), (836, 100), (842, 108), (842, 212), (834, 220), (166, 220)], 46, 3.2), S([(236, 74), (285, 70), (578, 70), (578, 104), (246, 104)], 38, 4), S([(584, 72), (690, 72), (698, 84), (698, 104), (584, 104)], 38, 4),
         S([(334, 52), (342, 44), (390, 44), (397, 52), (397, 74), (334, 74)], 17, 2.5)]
    for s in (1, -1):
        a += [S([(170, 104), (172, 42), (182, 28), (216, 30), (224, 46), (246, 76), (246, 104)], 8, 2.0, 15 * s), S([(722, 104), (726, 50), (744, 28), (800, 26), (828, 52), (832, 104)], 9, 2.4, 15 * s), screw(776, 60, 19.5 * s, 4.6)]
    a += [S([(196, 58), (210, 58), (214, 104), (190, 104)], 6, 1.5), S([(766, 62), (782, 62), (786, 104), (760, 104)], 8, 1.5)]
    a += [S([(838, 108), (858, 110), (862, 146), (838, 146)], 26, 2.5), S([(846, 150), (880, 148), (914, 188), (914, 218), (906, 366), (896, 372), (866, 370), (858, 300), (856, 256), (800, 250), (700, 248), (700, 224), (846, 222)], 24, 4.0), S([(800, 246), (862, 240), (862, 318), (842, 304), (832, 274)], 12, 2.0)]
    return put("s", join(a))


def lower():
    """Caja del gatillo, guardamanos con ranuras, guardamonte y gatillo."""
    a = [S([(366, 230), (392, 202), (692, 202), (694, 266), (684, 274), (366, 272)], 53, 3.4), S([(164, 168), (354, 168), (358, 176), (358, 268), (350, 274), (190, 274), (166, 252)], 57, 5.0)]
    for k in range(6): a.append(S([(222 + k * 17, 180), (231 + k * 17, 180), (231 + k * 17, 270), (222 + k * 17, 270)], 60.5, 1.4))
    c = spline([at(372, 268), at(384, 330), at(396, 354), at(420, 362), at(490, 362), at(512, 352), at(530, 336)], 5); t = np.gradient(c, axis=0); n = np.stack([0 * t[:, 0], t[:, 2], -t[:, 1]], 1); a.append(strap(c, 15, 4.6, n, False, None, 40))
    a.append(S([(478, 270), (502, 270), (500, 300), (484, 330), (462, 338), (458, 330), (472, 318), (480, 298)], 7, 1.6))
    for s in (1, -1): a += [screw(388, 238, 26.5 * s, 4.8), screw(662, 238, 26.5 * s, 5.0), screw(198, 120, 23 * s, 4.6), screw(862, 184, 12 * s, 4.0), screw(206, 238, 28.5 * s, 3.6)]
    return put("s", join(a))


def ribs():
    """Nervaduras estampadas y ventana de los casquillos (del lado derecho)."""
    a = []; bar = lambda c0, c1, r, x, h=11: S([(c0, r - h / 2), (c0 + 5, r - h), (c1 - 5, r - h), (c1, r - h / 2), (c1, r + h / 2), (c1 - 5, r + h), (c0 + 5, r + h), (c0, r + h / 2)], 4.0, 1.3, x)
    for c0, c1, r in ((428, 648, 137), (428, 648, 171), (688, 792, 138), (688, 792, 173)): a.append(bar(c0, c1, r, 23.4))
    for c0, c1, r in ((398, 452, 140), (398, 452, 165), (598, 628, 146), (598, 628, 170), (668, 746, 148), (668, 746, 178)): a.append(bar(c0, c1, r, -23.4, 9))
    for s in (1, -1): a.append(bar(434, 602, 234, 26.8 * s, 15))
    a.append(S([(468, 106), (596, 106), (596, 172), (468, 172)], 6, 1.6, -23.4)); return put("s", join(a))


def barrel(): return put("s", join([turn(176, [(172, 21), (150, 21), (148, 19), (148, 14)][::-1], 22), turn(176, [(170, 17.5), (118, 17.5), (113, 15.5), (113, 9)][::-1], 22), turn(176, [(120, 11), (34, 11), (29, 9.4), (29, 6.4), (60, 6.0), (60, .05)][::-1], 20)]))


def grip():
    a = [S([(508, 270), (672, 270), (662, 306), (672, 350), (690, 420), (700, 486), (698, 530), (690, 536), (550, 536), (542, 528), (544, 506), (552, 498), (540, 420), (524, 340)], 36, 7.0), S([(562, 528), (672, 528), (670, 656), (562, 656)], 26, 3.0), S([(550, 652), (678, 652), (678, 672), (550, 672)], 31, 2.5)]
    a += [S([(592, 545), (606, 545), (606, 580), (599, 586), (592, 580)], 28.6, .8), S([(646, 545), (656, 545), (656, 640), (646, 640)], 28.6, .8)]; return put("s", join(a))


def around(r, tilt, off, twist=0.0, n=32):
    """Vuelta alrededor del agarre a la altura de la fila r, inclinada."""
    a = np.linspace(0, 2 * np.pi, n, endpoint=False); ca, sa = np.cos(a), np.sin(a); p = 4.5; k = (np.abs(ca) ** p + np.abs(sa) ** p) ** (-1 / p); x, y = ca * k, sa * k; rr = r + tilt * y + twist * x
    f, b = np.interp(rr, [300, 340, 420, 498, 530], [518, 524, 540, 551, 545]), np.interp(rr, [306, 350, 420, 486, 530], [662, 672, 690, 700, 698]); c = (f + b) / 2; h = (b - f) / 2
    pts = np.stack([x * (18.2 + off), (c + y * h - KX) * KS + y * off, (KY - rr) * KS], 1); nr = np.stack([np.sign(ca) * np.abs(ca) ** (p - 1), np.sign(sa) * np.abs(sa) ** (p - 1), 0 * a], 1); return pts, nr


def tape():
    """Vendas de tela gastada cruzadas en el agarre, con flecos sueltos."""
    out = []
    for r, tl, tw, o in ((362, 6, 4, .5), (388, 16, -6, 1.4), (398, -18, 5, .8), (424, 14, 6, 1.7), (438, -14, -5, 1.0), (462, 18, 4, 1.9), (474, -20, 6, .7)): c, n = around(r, tl, o, tw); out.append(strap(c, 13.5, 1.8, n, True, None, 50))
    for pts, w in (([at(690, 440, 17), at(708, 470, 19), at(712, 510, 20), at(722, 548, 19), at(716, 580, 21)], 8), ([at(694, 452, 12), at(716, 470, 13), at(728, 500, 12), at(724, 530, 14)], 7), ([at(548, 470, -18), at(530, 500, -20), at(534, 540, -21), at(522, 566, -20)], 7)):
        c = spline(pts, 5); out.append(strap(c, np.linspace(w, 2, len(c)), 1.8, np.tile([1.0, .2, 0], (len(c), 1)), False, None, 50))
    return put("s", join(out))


JOBS = {n: (n, ()) for n in ("blade", "iron", "tang", "braid", "case", "fittings", "cords", "receiver", "lower", "ribs", "barrel", "grip", "tape")}
