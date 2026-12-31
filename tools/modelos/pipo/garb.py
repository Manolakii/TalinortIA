"""Las placas de la armadura de Pipo. Cada una es una cáscara sobre el cuerpo, recortada con el contorno de los dibujos
(de frente y de costado). Las funciones ed_* dicen a qué distancia del borde está cada punto: también las usa la pintura."""
from base import *

seg = lambda t, a, b: np.interp(t, a, b)


def ed_poly(u, r, poly):
    """Distancia al borde de un contorno (u, fila), positiva adentro. Sirve para cualquier lista de puntos."""
    u, r = np.asarray(u, np.float32), np.asarray(r, np.float32); q = np.array(poly, np.float32); d = np.full(u.shape, 1e9, np.float32); ins = np.zeros(u.shape, bool)
    for (x0, y0), (x1, y1) in zip(q, np.roll(q, -1, 0)):
        ex, ey = x1 - x0, y1 - y0; t = np.clip(((u - x0) * ex + (r - y0) * ey) / (ex * ex + ey * ey + 1e-9), 0, 1); d = np.minimum(d, np.hypot(u - x0 - t * ex, r - y0 - t * ey))
        c = (y0 > r) != (y1 > r); ins ^= c & (u < (x1 - x0) * (r - y0) / (y1 - y0 + 1e-9) + x0)
    return np.where(ins, d, -d)


sym = lambda half: half + [(-a, b) for a, b in half[::-1]]
xyz = lambda p: (p[0], p[1] + CX, FLOOR - p[2])
rows_ed = lambda r, top, bot: np.minimum(r - top, bot - r)


# ---------------------------------------------------------------- pechera
def bust_d(p, off=0.0):
    """Volumen de la pechera: se abre abajo, más ancho que el cuerpo."""
    r = FLOOR - p[2]; w = curve([(250, 104), (300, 108), (330, 118), (365, 131), (412, 117)], r) + off; f = curve([(250, 392), (300, 383), (345, 380), (370, 384), (412, 392)], r) - CX; b = curve([(250, 606), (330, 602), (412, 594)], r) - CX
    m, h = (f + b) / 2, (b - f) / 2 + off; return ((np.abs(p[0] / w) ** 2.2 + np.abs((p[1] - m) / h) ** 2.2) ** (1 / 2.2) - 1) * np.minimum(w, h)


def ed_chest(p):
    r = FLOOR - p[2]; a = turn_of(*p); top = seg(a, [0, .98, 1.12, 1.36, 1.55, 2.6], [262, 262, 314, 354, 363, 366]); bot = seg(a, [0, .35, .7, 1.0, 1.4, 2.6], [366, 372, 386, 397, 409, 411])
    return np.minimum(np.minimum(r - top, bot - r), (2.05 - a) * 100)


CHEST_CUTS = (.93, 1.27)                                                                    # juntas de las placas del costado


def chest():
    x, y, z, info = grid((-150, 366 - CX, zz(424)), (150, 600 - CX, zz(258)), 1.7); p = (x, y, z); ed = ed_chest(p); a = turn_of(*p); row = FLOOR - z
    cut = np.min([np.abs(a - c - .0022 * (row - 370)) for c in CHEST_CUTS], 0) * 110; d = shell(bust_d(p), ed, 6.5, 8, 6.5, 2.4); d = d + 2.6 * np.clip(1.6 - cut / 1.6, 0, 1) * (ed > 6) - 1.4 * np.clip((a - CHEST_CUTS[0]) * 40, 0, 1) * (ed > 6)
    return mesh(d, info, 1)


BELLY = sym([(0, 352), (60, 366), (80, 380), (77, 398), (50, 478), (0, 478)])


def ed_belly(p): x, c, r = xyz(p); return np.where(c < 500, ed_poly(x, r, BELLY), -99)


def belly():
    x, y, z, info = grid((-96, 372 - CX, zz(484)), (96, 480 - CX, zz(346)), 1.5); p = (x, y, z); ed = ed_belly(p); d = shell(torso_d(p), ed, 9, 8, 5.5, 2.2)
    for bx, br, rr in HOLES: h = np.hypot(x - bx, z - zz(br)); d = np.where(y < -40, smax(d, -(h - rr), 1.2) - 1.5 * np.clip(1 - np.abs(h - rr - 2.2) / 1.6, 0, 1), d)
    return mesh(d, info, 1)


HOLES = [(35, 407, 5.2), (51.5, 399, 4.2), (27, 434, 4.6), (17, 450, 3.4)]                      # balazos
BAND_E = (397, 421, 445, 472)


def band_row(p):
    """Fila corregida: las bandas bajan un poco hacia los costados."""
    a = turn_of(*p); return FLOOR - p[2] - 6 * np.clip(a - .7, 0, 1)


def bands():
    """Costillas doradas de la cintura."""
    x, y, z, info = grid((-124, 378 - CX, zz(486)), (124, 606 - CX, zz(388)), 1.7); p = (x, y, z); r = band_row(p); a = turn_of(*p); cut = np.min([np.abs(r - e) for e in BAND_E], 0)
    ed = np.minimum(np.minimum(a - .36, 2.75 - a) * 100, rows_ed(r, 392, 480)); d = shell(torso_d(p), ed, 6 - 2.8 * np.clip(1 - cut / 4.5, 0, 1) ** .7, 6, 0, 0); return mesh(d, info, 0)


def back():
    """Placa de la espalda, donde va la mochila."""
    x, y, z, info = grid((-134, 520 - CX, zz(398)), (134, 628 - CX, zz(196)), 1.9); p = (x, y, z); row, ax_ = FLOOR - z, np.abs(x); a = turn_of(*p)
    ed = np.minimum(rows_ed(row, 206 + .25 * np.maximum(ax_ - 60, 0), 382 - .2 * np.maximum(ax_ - 90, 0)), (a - 1.92 - .35 * np.clip((300 - row) / 90, 0, 1)) * 100); d = shell(torso_d(p), ed, 7, 8, 6, 2.0); return mesh(d, info, 1)


GORGET = sym([(0, 281), (36, 278), (62, 260), (77, 232), (89, 236), (89, 281), (72, 299), (46, 317), (22, 321), (0, 321)])


def gorget_d(p, off=0.0):
    r = FLOOR - p[2]; f = curve([(225, 392), (250, 372), (275, 362), (300, 366), (325, 377)], r) - CX; w = 104.0 + off; m = 505 - CX; h = m - f + off
    return ((np.abs(p[0] / w) ** 2.1 + np.abs((p[1] - m) / h) ** 2.1) ** (1 / 2.1) - 1) * np.minimum(w, h)


def ed_gorget(p): x, c, r = xyz(p); return np.where(c < 478, ed_poly(x, r, GORGET), -99)


def gorget():
    """Gorguera: la banda blanca que cruza de hombro a hombro."""
    x, y, z, info = grid((-100, 354 - CX, zz(330)), (100, 484 - CX, zz(224)), 1.5); p = (x, y, z); ed = ed_gorget(p); top = ed_poly(x, FLOOR - z, sym([(0, 281), (36, 278), (62, 260), (77, 232), (120, 232), (120, 400), (0, 400)]))
    d = shell(gorget_d(p), ed, 3, 13, 0, 0, 2.2); d = d - 2.4 * np.clip((7 - top) / 1.4, 0, 1); return mesh(d, info, 1)


# ---------------------------------------------------------------- cuello
def collar():
    """Cuello negro acolchado, en dos vueltas, abierto adelante."""
    x, y, z, info = grid((-108, 404 - CX, zz(262)), (108, 624 - CX, zz(140)), 1.8); p = (x, y, z); an = np.linspace(-2.72, 2.72, 60); out = None
    for rx, ry, r0, dr, th in ((74, 74, 172, 60, 15), (85, 82, 196, 46, 13)):
        fr = np.clip(1 - (np.pi - np.abs(an)) / 1.5, 0, 1); k = np.array([(rx * np.sin(t) * (1 - .30 * f_), 515 - CX + ry * np.cos(t), float(zz(r0 + dr * f_ ** 1.3)), th * (1 - .25 * f_)) for t, f_ in zip(an, fr)]); d = chain(p, k, 0)
        wall = sheet(p, np.concatenate([k[:, :3] - [0, 0, h] for h in range(0, 46, 4)]), 7.0); d = smin(d, wall, 6); out = d if out is None else smin(out, d, 2.0)
    out = out + 1.6 * noise(p, (16, 16, 30), 4); return mesh(np.maximum(out, zz(258) - z), info, 1)


# ---------------------------------------------------------------- piernas
def ed_thigh(p):
    r = FLOOR - p[2]; x = np.abs(p[0]); c = p[1] + CX; return np.minimum(r - (528 + .66 * (138 - x) + 8), 684 + 6 * np.clip((c - 490) / 60, -1, 1) - r)


def thigh(sg):
    x, y, z, info = grid((2, 400 - CX, zz(700)), (156, 596 - CX, zz(524)), 1.7); p = (x, y, z); ed = ed_thigh(p); d = shell(thigh_d(p), ed, 6, 8, 0, 0, 2); g = gold_thigh(p)
    d = d - 1.8 * np.clip((3.4 - g) / 1.2, 0, 1); d = np.maximum(d, 4 - x); m = mesh(d, info, 1); return m if sg > 0 else mirrored(m)


def leg_turn(p, table):
    """Ángulo alrededor de la pierna: 0 adelante, pi / 2 afuera, -pi / 2 adentro."""
    r = np.asarray(FLOOR - p[2]); t = np.array([(960 - a[2], a[0], a[1]) for a in table]); t = t[np.argsort(t[:, 0])]; cx, cy = np.interp(r, t[:, 0], t[:, 1]), np.interp(r, t[:, 0], t[:, 2]); return np.arctan2(np.abs(p[0]) - cx, -(p[1] - cy))


def gold_thigh(p):
    """Línea dorada quebrada del muslo: una del lado de adentro y otra afuera."""
    r = FLOOR - p[2]; x = np.abs(p[0]); c = p[1] + CX; inn = np.abs(x - seg(r, [600, 640, 656, 690], [38, 52, 46, 60])) * .8 + 99 * (c > 500); out = np.abs(c - seg(r, [600, 616, 636, 684], [532, 532, 517, 517])) + 99 * (x < 90); return np.minimum(inn, out)


STRAP_T = lambda x: 529 + .66 * (138 - np.abs(x))


def hem():
    """Vuelta de cuero en el borde de arriba del muslo."""
    x, y, z, info = grid((2, 396 - CX, zz(634)), (160, 600 - CX, zz(512)), 1.6); p = (x, y, z); r = FLOOR - z; ed = 9.5 - np.abs(r - STRAP_T(x)) * .84; d = shell(thigh_d(p), ed, 8.5, 6, 2.6, -1.2); d = np.maximum(d, 3 - x); m = mesh(d, info, 1); return join([(*a, np.zeros((len(a[0]), 2), np.float32)) for a in (m, mirrored(m))])


KNEE_F = [(146, 664), (104, 672), (94, 708), (54, 724), (44, 734), (62, 756), (90, 778), (114, 785), (146, 780), (170, 760), (175, 728), (166, 692)]
KNEE_S = [(418, 662), (404, 720), (418, 756), (440, 783), (504, 761), (523, 724), (497, 708), (456, 700), (434, 663)]


def ed_knee(p): x, c, r = xyz(p); return np.minimum(ed_poly(np.abs(x), r, KNEE_F), ed_poly(c, r, KNEE_S))


def knee(sg):
    x, y, z, info = grid((34, 394 - CX, zz(794)), (186, 532 - CX, zz(652)), 1.5); p = (x, y, z); row = FLOOR - z; ed = ed_knee(p)
    o = ell(p, P(110, 482, 726), (66, 80, 82)); d = smax(o, -(o + 12), 1); d = smax(d, -ed, 4.0)
    d = smin(d, smax(o - 2.4, -ed_poly(x, row, [(125, 694), (156, 694), (153, 752), (121, 752)]), 1.2), .6); d = d + 1.6 * np.clip(1 - np.abs(row - 742 - .06 * (x - 110)) / 2.2, 0, 1)
    d = d - 5 * np.clip(1 - np.abs(x - 118 - (row - 700) * .02) / 40, 0, 1) * (y < 0) * .5
    m = mesh(d, info, 1); return m if sg > 0 else mirrored(m)


SHIN_F = [(170, 700), (172, 780), (152, 830), (150, 860), (172, 868), (176, 880), (160, 872), (116, 860), (100, 868), (84, 894), (74, 860), (54, 820), (32, 780), (28, 728), (40, 708), (70, 716), (100, 724)]
SHIN_S = [(424, 770), (444, 796), (460, 836), (458, 866), (522, 896), (534, 862), (540, 832), (566, 806), (593, 797), (601, 756), (580, 712), (540, 702), (520, 724), (500, 762)]


def shin(sg):
    """Canillera: adelante baja hasta el pie; atrás es la placa de la pantorrilla."""
    x, y, z, info = grid((22, 428 - CX, zz(904)), (186, 612 - CX, zz(694)), 1.7); p = (x, y, z); col, row = y + CX, FLOOR - z; ed = ed_shin(p); d = shell(shin_d(p), ed, 5, 8, 0, 0, 2.4)
    d = d - 1.6 * np.clip(1 - np.abs(x - 122) / 30, 0, 1) * (col < 500) + 1.2 * np.clip(1 - np.abs(x - 122 + .10 * (row - 800)) / 1.6, 0, 1) * (col < 500)
    d = d - 2.0 * np.clip((shin_trim(p) - 0) / 1.2, 0, 1) - 1.8 * np.clip((5 - ed_calf(p)) / 1.2, 0, 1) * (col > 536)
    m = mesh(d, info, 1); return m if sg > 0 else mirrored(m)


def ed_calf(p): c, r = p[1] + CX, FLOOR - p[2]; return seg(np.abs(np.abs(p[0]) - 112), [0, 30, 60], [800, 806, 846]) - r


def ed_shin(p):
    x, c, r = xyz(p); x = np.abs(x); front = np.minimum(np.minimum(r - seg(x, [30, 60, 112, 170], [752, 768, 792, 768]), seg(x, [60, 84, 100, 118, 150, 176], [866, 893, 872, 858, 862, 882]) - r), 99)
    rear = np.minimum(r - (704 + 26 * np.clip(1 - np.abs(x - 108) / 34, 0, 1) ** .6), ed_calf(p)); s = ed_poly(c, r, SHIN_S); k = np.clip((c - 490) / 40, 0, 1); return np.minimum(s + 0, np.where(c < 470, front, np.where(c > 552, rear, s)))


def shin_trim(p):
    """Filo dorado de arriba: positivo adentro del filo."""
    x, c, r = xyz(p); x = np.abs(x); f = seg(x, [30, 60, 112, 170], [752, 768, 792, 768]) + 10 - r; b = 704 + 26 * np.clip(1 - np.abs(x - 108) / 34, 0, 1) ** .6 + 9 - r; return np.where(c < 478, f, np.where(c > 540, b, seg(c, [478, 540], [762, 712]) - r))


ANK = [(546, 868), (562, 852), (612, 846), (616, 912), (562, 914), (546, 900)]


def ed_ankle(p): x, c, r = xyz(p); return np.minimum(ed_poly(c, r, ANK), 14)


def ankle(sg):
    x, y, z, info = grid((52, 532 - CX, zz(922)), (192, 622 - CX, zz(842)), 1.5); p = (x, y, z); ed = ed_ankle(p); core = limb(p, [(*P(121, 533, 835), 50, 58), (*P(123, 535, 920), 50, 58)], 0, 2.4); d = shell(core, ed, 4, 8, 4.5, 1.6); m = mesh(d, info, 1); return m if sg > 0 else mirrored(m)


# ---------------------------------------------------------------- brazos
def cuffs(sg):
    """Dos aros de acero del antebrazo."""
    x, y, z, info = grid((132, 440 - CX, zz(574)), (306, 648 - CX, zz(384)), 1.6); p = (x, y, z); u, v, t = arm_uvt(p); out = None
    for a, b, o in ((3, 34, 6), (ARM_L - 30, ARM_L - 5, 6)):
        ed = np.minimum(t - a, b - t); d = shell(fore_d(p), ed, o, 9, 0, 0, .8); d = d + (1.6 * np.clip(1 - np.abs(t - a - 11) / 1.6, 0, 1) if a < 10 else 0); out = d if out is None else np.minimum(out, d)
    m = mesh(out, info, 0); return m if sg > 0 else mirrored(m)


GUARD = [(-34, -10), (26, -10), (36, 4), (34, 44), (22, 58), (18, 74), (24, 112), (16, 128), (-22, 128), (-28, 84), (-38, 60), (-40, 8)]


def ed_guard(p): u, v, t = arm_uvt(p); w = np.arctan2(v, u) * 44; return np.where(u > -12, ed_poly(w, t, GUARD), -99)


def guard(sg):
    """Placa dorada del antebrazo."""
    q = lambda c: c; x, y, z, info = grid((150, 436 - CX, zz(566)), (320, 640 - CX, zz(380)), 1.5); p = (x, y, z); ed = ed_guard(p); u, v, t = arm_uvt(p); d = shell(fore_d(p), ed, 12, 9, 5, 2.0); d = d + 1.8 * np.clip(1 - np.abs(t - 34 - .12 * v) / 1.8, 0, 1) * (ed > 5)
    m = mesh(d, info, 1); return m if sg > 0 else mirrored(m)


def backhand(sg):
    """Placa del dorso de la mano."""
    x, y, z, info = grid((240, 456 - CX, zz(602)), (318, 566 - CX, zz(528)), 1.2); p = (x, y, z); row, col = FLOOR - z, y + CX
    core = limb(p, [(*P(252, 518, 536), 28, 42), (*P(266, 512, 592), 22, 46)], 0, 3.0); ed = ed_poly(col, row, [(492, 537), (548, 546), (552, 562), (543, 594), (484, 580), (478, 566)]); ed = np.minimum(ed, x - 254); d = shell(core, ed, 6, 9, 3.6, 1.6, 1.8); m = mesh(d, info, 1); return m if sg > 0 else mirrored(m)


# ---------------------------------------------------------------- hombreras
def cap_d(p, off=0.0):
    """Volumen del hombro (los dos lados)."""
    a = (np.abs(p[0]), p[1], p[2]); return smin(ell(a, P(128, 559, 256), (64 + off, 66 + off, 72 + off)), limb(a, [(*P(136, 558, 262), 58 + off, 64 + off), (*P(168, 562, 338), 62 + off, 62 + off)], 0, 2.1), 14)


def ed_cap_r(p): x, c, r = xyz(p); x = np.abs(x); return np.minimum(np.minimum(r - 180, (x - 92) + .0 * r), 298 + 12 * np.sin(c / 11) * np.clip((c - 540) / 20, 0, 1) - .30 * np.abs(c - 520) * (c < 520) - 26 * np.clip((c - 575) / 30, 0, 1) - r)


def shoulder_r():
    """Hombro derecho: cuero grueso remachado, con chapas de acero emparchadas."""
    x, y, z, info = grid((-212, 456 - CX, zz(362)), (-78, 646 - CX, zz(172)), 1.7); p = (x, y, z); row = FLOOR - z; d1 = shell(cap_d(p), ed_cap_r(p), 7, 7, 4, 1.4, 2)
    ed2 = np.minimum(rows_ed(row, 296, 344 + 3 * np.sin(y / 9)), -x - 112); d2 = shell(cap_d(p), ed2, 3.5, 6, 3.5, 1.2); d = np.minimum(d1, d2) + 1.4 * noise(p, (24, 24, 24), 5); return mesh(d, info, 0)


PATCH_A = [(560, 246), (580, 230), (604, 234), (622, 262), (626, 292), (596, 288), (588, 306), (560, 310), (548, 300), (546, 272)]
PATCH_B = [(520, 288), (532, 278), (552, 280), (553, 306), (536, 322), (522, 322)]


def ed_patch(p): x, c, r = xyz(p); return np.where(np.abs(x) > 125, np.maximum(ed_poly(c, r, PATCH_A), ed_poly(c, r, PATCH_B)), -99)


def patch():
    x, y, z, info = grid((-222, 506 - CX, zz(334)), (-112, 646 - CX, zz(220)), 1.4); p = (x, y, z); d = shell(cap_d(p), ed_patch(p), 11.5, 6, 0, 0, 1.4); return mesh(d, info, 0)


def shoulder_l():
    """Hombro izquierdo: chapa blanca, banda dorada y cuero rasgado."""
    x, y, z, info = grid((78, 456 - CX, zz(366)), (246, 646 - CX, zz(172)), 1.7); p = (x, y, z); row, col = FLOOR - z, y + CX
    top = shell(cap_d(p), np.minimum(rows_ed(row, 181, 232), x - 94), 7, 8, 5, 1.8)
    lea = shell(cap_d(p), np.minimum(rows_ed(row, 262, 340 + 10 * np.sin(y / 8) * np.clip((x - 170) / 20, 0, 1) - .18 * np.abs(col - 550)), x - 120), 6 + 5 * np.clip((row - 290) / 50, 0, 1), 6, 4, 1.2)
    return mesh(np.minimum(top, lea) + 1.0 * noise(p, (24, 24, 24), 6) * (row > 262), info, 0)


def ed_gold_l(p): return rows_ed(FLOOR - p[2] - .10 * (p[0] - 170), 250, 284)


def brim_l():
    """Banda dorada con marcas, volcada hacia afuera."""
    x, y, z, info = grid((96, 446 - CX, zz(306)), (258, 658 - CX, zz(236)), 1.6); p = (x, y, z); ed = np.minimum(ed_gold_l(p), x - 112); row = FLOOR - z; d = shell(cap_d(p), ed, 13 + .32 * (row - 250), 8, 0, 0, 2.2); an = np.arctan2(y - (550 - CX), x - 128); m_ = np.abs((an * 5.2) % 1 - .5) * 70 / 5.2
    d = d + 2.2 * np.clip(2.6 - m_, 0, 1) * (ed > 8) - 1.5 * np.clip((5 - ed) / 1.2, 0, 1); return mesh(d, info, 1)


def drape():
    """Tela violeta enroscada sobre el hombro izquierdo."""
    x, y, z, info = grid((92, 440 - CX, zz(272)), (256, 660 - CX, zz(200)), 1.6); p = (x, y, z); f, inf2 = _cap_field(); out = None; g = rnd(5)
    for r0, off, th, sl in ((219, 8, 9.5, 6), (233, 13, 10.5, 9), (246, 16, 9.0, 7)):
        a = np.linspace(-1.75, 1.75, 34); dirs = np.stack([np.cos(a), np.sin(a), 0 * a], 1); o = np.tile(np.array(P(128, 550, r0)), (34, 1)); o[:, 2] += -sl * np.cos(a) + 3 * np.sin(a * 2.3 + r0); q = reach(f, inf2, o, dirs, 200, off - 4); k = np.concatenate([q, (th * (1 + .12 * np.sin(a * 7 + r0)))[:, None]], 1); d = chain(p, k, 0); out = d if out is None else smin(out, d, 3)
    out = out + 1.2 * noise(p, (40, 40, 9), 5); return mesh(out, info, 1)


def _cap_field(): x, y, z, info = grid((0, 420 - CX, zz(360)), (250, 680 - CX, zz(170)), 2.6); return cap_d((x, y, z)), info


FRONT_O = np.array([80.0, 437 - CX, 0]); FRONT_X = unit([.77, .64, 0]); FRONT_N = np.array([FRONT_X[1], -FRONT_X[0], 0])
FRONT_P = [(12, 208), (30, 199), (72, 201), (88, 223), (76, 252), (54, 260), (52, 276), (10, 274), (4, 240)]


def ed_front(p): x = np.abs(p[0]) - FRONT_O[0]; y = p[1] - FRONT_O[1]; return ed_poly(x * FRONT_X[0] + y * FRONT_X[1], FLOOR - p[2], FRONT_P)


def front_plate(sg):
    """Placa del frente del hombro, en diagonal."""
    x, y, z, info = grid((66, 412 - CX, zz(286)), (172, 528 - CX, zz(190)), 1.3); p = (x, y, z); ed = ed_front(p); n = (x - FRONT_O[0]) * FRONT_N[0] + (y - FRONT_O[1]) * FRONT_N[1] + .10 * (z - zz(240)); s = (x - 80) * FRONT_X[0] + (y + 75) * FRONT_X[1]
    n = n + .0035 * (s - 44) ** 2; core = n - 8 + 2.0 * np.clip((6 - ed) / 1.3, 0, 1) * 0; d = core - 2.0 * np.clip((ed - 6) / 1.3, 0, 1) * 0 + 1.8 * np.clip((ed - 5.5) / 1.2, 0, 1); d = smax(smax(d, -(n + 6), 1), -ed, 2.0); m = mesh(d, info, 1); return m if sg > 0 else mirrored(m)


def ed_fin(p): x, c, r = xyz(p); return 1 - np.hypot((c - 553) / 70, np.where(r < 212, (r - 212) / 78, (r - 212) / 30))


def fin(sg):
    """Aleta dorada que protege el cuello."""
    x, y, z, info = grid((72, 474 - CX, zz(244)), (146, 632 - CX, zz(126)), 1.4); p = (x, y, z); row, col = FLOOR - z, y + CX; ed = ed_fin(p) * 62; mid = 111 - .0052 * (col - 553) ** 2 - 5 * np.clip((205 - row) / 70, 0, 1) ** 2
    d = np.abs(x - mid) - (3.2 + 6.5 * np.clip((row - 134) / 80, 0, 1)); d = d - 1.6 * np.clip((6 - ed) / 1.4, 0, 1); d = smax(d, -ed, 2.4); m = mesh(d, info, 1); return m if sg > 0 else mirrored(m)


JOBS = {n: (n, ()) for n in ("chest", "belly", "bands", "back", "gorget", "collar", "hem", "shoulder_r", "patch", "shoulder_l", "brim_l", "drape")}
JOBS.update({f"{n}.{s}": (n, (k,)) for n in ("thigh", "knee", "shin", "ankle", "cuffs", "guard", "backhand", "front_plate", "fin") for s, k in (("L", 1), ("R", -1))})
