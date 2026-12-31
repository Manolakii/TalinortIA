"""La ropa de Champaka: chaleco abierto con cuello parado, bermudas con dobladillo, rodillera y el sombrero de musgo."""
from base import *


def wrinkles(p, size, seed, k=1.0): return np.clip(np.sin(p / size + 2.2 * noise((p, p * 0, p * 0), 60, seed)), 0, 1) * k


def vest():
    x, y, z, info = grid((-160, 396 - CX, zz(554)), (160, 628 - CX, zz(222)), 1.7); p = (x, y, z); ax, row = np.abs(x), FLOOR - z
    d = vest_d(p); e, h, sh = vest_marks(x, y, z)
    d = d + 2.6 * noise(p, (46, 46, 60), 4) + 2.2 * np.clip(np.sin((row * .7 + ax * .8) / 7.5 + 3 * noise(p, 70, 6)), 0, 1) * np.clip((ax - 60) / 30, 0, 1) * np.clip((row - 380) / 40, 0, 1) * np.clip((520 - row) / 20, 0, 1)      # arrugas
    d = d - 2.6 * np.clip((TRIM - e) / 1.2 + .5, 0, 1) - 2.6 * np.clip((13 - h) / 1.2 + .5, 0, 1)                                  # vivos
    d = d - 1.8 * np.clip((2.5 - np.abs(sh)) / 1.2 + .5, 0, 1) - 2.0 * np.clip((3.6 - ax) / 1.2, 0, 1) * (y > 0) * (row > 366)     # escudo y costura de la espalda
    inner = d + 7.5; d = smax(d, -inner, 1.0); d = smax(d, -e, 1.5); d = smax(d, -h, 1.5)
    cut = np.interp(row, [236, 262, 300, 350, 400, 430], [126, 124, 114, 106, 103, 200]); d = smax(d, ax - cut, 2)                 # sisa
    d = np.maximum(d, -limb(p, [(*P(0, 511, 205), 50, 54), (*P(0, 512, 240), 56, 58)], 3)); import body; q = [v[:85] for v in p]; d[:85] = smax(d[:85], -(body.arm_core(q) - 1.0), 1.5); return mesh(d, info, 1)


CB = [(0, 570, 240), (32, 564, 241), (54, 543, 243), (62, 512, 246), (59, 478, 254), (53, 454, 268), (46, 441, 282)]      # abajo del cuello
CT = [(0, 562, 203), (29, 556, 204), (51, 533, 208), (60, 501, 217), (60, 472, 233), (54, 451, 253), (45, 436, 274)]


def collar():
    n = 57; t = np.linspace(-1, 1, n); u = np.linspace(0, 1, len(CB)); g = []
    B, T = (np.stack([PchipInterpolator(u, np.array(c, float)[:, k])(np.abs(t)) for k in range(3)], 1) for c in (CB, CT))
    for v in np.linspace(0, 1, 11):
        q = B + (T - B) * v; q[:, 0] *= np.sign(t); out = np.stack([q[:, 0] / 60, (q[:, 1] - 508) / 60, 0 * t], 1); out /= np.linalg.norm(out, axis=1, keepdims=True); k = 2.4 * (v > .80) + 3.0 * np.sin(v * np.pi)
        g.append(np.stack([q[:, 0], q[:, 1] - CX, zz(q[:, 2])], 1) + out * k)
    g = np.array(g); return surface(g, False, 5.5, None, np.array([0, -4.0, 710.0]))


def shorts_d(p):
    a = (np.abs(p[0]), p[1], p[2]); row = FLOOR - p[2]
    hip = smax(torso_d(p, np.interp(row, [470, 520, 580], [1, 3, 4])), zz(600) - p[2], 14); return smin(hip, limb(a, LEGS, 10, 2.2), 12)


def pocket(x, y, z):
    """Bolsillo de la pierna izquierda: distancia a su borde (< 0 adentro) y sus coordenadas."""
    an = np.arctan2(x - 74, -(y + 3)); u = (an - np.radians(50)) * 76; v = (FLOOR - z) - 652 + u * .12; return np.maximum(np.abs(u) - 36, np.abs(v) - 22), u, v


def shorts():
    x, y, z, info = grid((-152, 408 - CX, zz(712)), (152, 606 - CX, zz(466)), 1.8); p = (x, y, z); ax, row = np.abs(x), FLOOR - z
    d = shorts_d(p); d = smax(d, -ell(p, (0, -4, zz(664)), (11, 120, 46)), 12)
    d = d + 2.6 * noise(p, (40, 40, 22), 4) + 3.2 * np.clip(np.sin((row + .55 * ax) / 7.5 + 3 * noise(p, 60, 7)), 0, 1) * np.clip(1 - np.abs(row - 610) / 46, 0, 1) * np.clip(1 - ax / 100, 0, 1) + 2.8 * np.clip(np.sin((row - .3 * ax) / 6.4 + 2.5 * noise(p, 50, 9)), 0, 1) * np.clip((row - 655) / 22, 0, 1)
    k, u, v = pocket(x, y, z); d = d - 2.8 * np.clip(.5 - k / 2, 0, 1) * (x > 0); d = d + 1.6 * np.clip(1.6 - np.abs(x), 0, 1) * (row < 600) + 1.5 * np.clip(1.5 - np.abs(x - 16 - np.clip(row - 560, 0, 40) * -.3), 0, 1) * (row < 595) * (y < 0)       # costuras
    return mesh(np.maximum(np.maximum(d, z - zz(472)), zz(706) - z), info, 1)


def hem(sg):
    """Dobladillo ancho, con dos vueltas."""
    x, y, z, info = grid((14, 418 - CX, zz(748)), (152, 604 - CX, zz(676)), 1.6); p = (x, y, z); row = FLOOR - z + .05 * (x - 80); d = limb(p, [(a[0], a[1], a[2], a[3] + 2, a[4] + 2) for a in LEGS[2:]], 8, 2.2)
    d = d - 3.4 * np.clip(np.sin(np.clip((row - 686) / 24, 0, 1) * np.pi), 0, 1) ** .6 - 4.6 * np.clip(np.sin(np.clip((row - 709) / 26, 0, 1) * np.pi), 0, 1) ** .6 + 1.4 * noise(p, (30, 30, 9), 5)
    m = mesh(np.maximum(d, np.maximum(row - 733, 684 - row)), info, 1); return m if sg > 0 else mirrored(m)


def pad_uv(x, y, z):
    an = np.arctan2(-(x + 80), -(y + 2)); return (np.degrees(an) - 14) , (FLOOR - z) - 706 - .13 * (x + 80)


def pad():
    """Rodillera de chapa de la pierna derecha."""
    x, y, z, info = grid((-160, 410 - CX, zz(752)), (-20, 560 - CX, zz(664)), 1.4); p = (-x, y, z); d = limb(p, [(a[0], a[1], a[2], a[3] + 9, a[4] + 9) for a in LEGS[2:]] , 8, 2.2); an, v = pad_uv(x, y, z)
    e = np.maximum(np.abs(an) * 1.12 - 58, np.abs(v) - 33); corner = np.hypot(np.maximum(np.abs(an) * 1.12 - 47, 0), np.maximum(np.abs(v) - 22, 0)) - 11; e = np.maximum(e, corner)
    d = d - 2.4 * np.clip((e + 6) / 1.4 + .5, 0, 1) + .8 * noise(p, 22, 3); d = smax(d, -(d + 7), .8); return mesh(smax(d, e, 1.4), info, 1)


def hat():
    x, y, z, info = grid((-126, -132, zz(196)), (134, 108, zz(82)), 1.6); p = (x, y, z); row, u = hat_top(x, y); r, an = hat_polar(x, y); R, tip = hat_rim(an); top = zz(row)
    bump = 2.4 * noise(p, 9, 3) + 2.6 * noise(p, 20, 5) + 2.0 * np.clip(np.sin(an * 13 + 3 * noise(p, 40, 8)), 0, 1) * np.clip(u * 1.4 - .1, 0, 1); d1 = (z - top - bump * (u < .97)) * .72
    d2 = (top - (24 - 14 * np.clip(u, 0, 1)) - z) * .72; d = smax(d1, d2, 3); d = smax(d, (r - R) * .9, 4)
    d = smin(d, chain(p, [(HAT[0], HAT[1], zz(110), 15), (HAT[0], HAT[1], zz(88), 9)]), 8); d = d - 1.8 * np.exp(-((u - .97) / .03) ** 2)
    return mesh(even(d, info[1]), info, 1)


JOBS = {"vest": ("vest", ()), "collar": ("collar", ()), "shorts": ("shorts", ()), "hem.L": ("hem", (1,)), "hem.R": ("hem", (-1,)), "pad.R": ("pad", ()), "hat": ("hat", ())}
