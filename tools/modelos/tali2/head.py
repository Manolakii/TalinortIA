"""Cabeza de Tali: cara, cuello y la protuberancia que le cae por la espalda."""
import numpy as np
from sdf import *

EYE = np.array([27.5, -81.5, zz(159.0)])  # centro del ojo izquierdo
EYE_R = 13.5
LID_TOP, LID_LOW = (4.6, -4.2, -0.9), (-7.2, 5.0, -1.0)  # curva de cada párpado
TAIL = [  # fila, X, costado (px), radio en x, radio en el costado
    (133, 0, 494, 43, 41), (160, -5, 525, 43, 41), (188, -11, 549, 42, 40), (206, -15, 561, 39.5, 36.5),
    (222, -18.7, 573, 36.7, 31.5), (251, -22, 583, 32, 27), (279, -24, 592, 27, 23), (308, -25, 597, 23, 18.7),
    (336, -22, 597, 18.7, 15), (364, -15, 594.5, 13.4, 10.5), (384, -8, 592, 8, 6)]
WIDTH = [(91, 4), (94.7, 14.7), (104.4, 29), (116.7, 36.7), (129, 42.4), (141, 46.5), (153, 47.4), (165.6, 48),
         (178, 46.8), (190, 42.4), (202, 37.6), (214.5, 31), (226.7, 20.5), (232.8, 11), (236, 4)]
FRONT = [(91, 474), (96, 447), (105, 431), (115.5, 420), (126, 412.4), (137, 405), (151, 398.5), (165, 395), (176, 395.5),
         (186.7, 398), (197, 402.4), (203, 405), (210, 407), (217, 410), (226, 413.5), (233, 421), (236, 430)]
KEEL = [0, 3, 6.5, 7, 3, 1.5, 1]  # cuánto sobresale el medio de la cara
BACK = [(91, 478), (96, 491), (108, 511), (123, 522), (141, 520), (165, 505), (186, 490), (202, 480), (214, 469),
        (226, 456), (236, 441)]


def tail_points():
    return fine([(x, y - SIDE_CY, float(zz(py)), rx, ry) for py, x, y, rx, ry in TAIL])


def head(p, step):
    x, y, z = p
    py = FLOOR - z
    ax = np.abs(x)
    side = [ax, y, z]
    line = np.arange(80, 250, 0.5)
    pick = lambda t, extra=0.0: np.interp(py, line, curve(t, line) + extra)
    w, yf, yb = pick(WIDTH), pick(FRONT) - SIDE_CY, pick(BACK) - SIDE_CY
    # El frente de la cara es una quilla (frente, nariz y boca) sobre una cabeza más redonda.
    keel = np.interp(py, [95, 125, 150, 180, 200, 215, 236], KEEL)
    yf2 = yf + keel
    yc, dep = (yf2 * 0.46 + yb * 0.54), None
    dep = np.where(y < yc, yc - yf2, yb - yc)
    rho = ((ax / w) ** 2.15 + (np.abs(y - yc) / dep) ** 2.0) ** 0.5
    d = solid((rho < 1) & (py > 91) & (py < 236), step, 2.0)
    ridge = [(0, 427 - 510, 940 - 132, 15), (0, 418.5 - 510, 940 - 150, 16), (0, 413.5 - 510, 940 - 166, 16.5), (0, 411 - 510, 940 - 179, 15)]
    d = smin(d, chain(p, ridge), 16)
    d = smin(d, ell(side, (7.5, 407 - 510, 940 - 182), (7, 7.5, 6)), 7)          # aletas de la nariz
    d = smax(d, -ell(side, (9.6, 401 - 510, 940 - 185), (2.4, 3.6, 1.8)), 1.8)     # fosas
    d = smin(d, ell(side, (33, 437 - 510, 940 - 176), (12, 18, 13)), 14)            # pómulos
    d = smin(d, ell(side, (25, 424 - 510, 940 - 192), (12, 12, 13)), 13)             # cachetes de la sonrisa
    d = smin(d, ell(side, (0, 419 - 510, 940 - 226), (15, 9, 9)), 8)               # mentón
    d = smax(d, -ell(side, (28, 408 - 510, 940 - 155), (16, 9, 12)), 9)           # cuencas
    # Ojos: párpados como una cáscara alrededor del globo, con la abertura caída del dibujo.
    e = EYE
    ball = np.sqrt((ax - e[0]) ** 2 + (y - e[1]) ** 2 + (z - e[2]) ** 2)
    lid = ball - (EYE_R + 2.6)
    u = (ax - e[0]) / 12.5
    top = LID_TOP[0] + LID_TOP[1] * u ** 2 + LID_TOP[2] * u
    low = LID_LOW[0] + LID_LOW[1] * u ** 2 + LID_LOW[2] * u
    dz = z - e[2]
    gap = np.maximum(dz - top, low - dz)
    gap = np.maximum(gap, np.abs(u) * 12.5 - 12.4)
    d = smin(d, lid, 5)
    d = smax(d, -np.maximum(gap, y - e[1]), 1.3)
    d = np.maximum(d, -(ball - (EYE_R + 0.15)))
    crease = [(e[0] - 13, e[1] - 12.5, e[2] + 6, 1.0), (e[0] - 5, e[1] - 15.8, e[2] + 11, 1.1), (e[0] + 5, e[1] - 14.8, e[2] + 11, 1.1), (e[0] + 13, e[1] - 8, e[2] + 6, 1.0)]
    d = smax(d, -chain(side, crease), 2.0)
    bag = [(e[0] - 12, e[1] - 11, e[2] - 9, 1.6), (e[0] - 2, e[1] - 12.5, e[2] - 15, 2.6), (e[0] + 9, e[1] - 6.5, e[2] - 13, 2.0)]
    d = smin(d, chain(side, bag), 5)
    # Cejas: tiritas levantadas hacia el medio (cara de bueno).
    brow = [(17, 0, zz(131.5), 2.5), (25, 0, zz(133), 2.9), (33, 0, zz(136.5), 2.7), (41, 0, zz(143), 2.0)]
    brow = [(bx, surface_y(bx, bz) - 0.4, bz, r) for bx, _, bz, r in brow]
    d = smin(d, chain(side, brow), 1.6)
    # Boca: surco de la sonrisa, labio de abajo y hoyuelos.
    smile = [(mx, surface_y(mx, mz) + 0.4, mz, 1.5 - 0.6 * mx / 32) for mx, mz in smile_line(9)]
    d = smin(d, ell(side, (0, 412 - 510, 940 - 211.5), (15, 4.0, 4)), 9)
    d = smax(d, -chain(side, smile), 1.8)
    d = smax(d, -ell(side, (47.5, 465 - 510, 940 - 131), (5.5, 9.5, 13)), 6)       # hundido de la sien
    # Protuberancia, con una fila de bultitos.
    d = smin(d, nd.gaussian_filter(tube(p, tail_points()), 3.0 / step), 14)
    for i, (py0, bx, by) in enumerate([(128, -2, 541), (147, -6, 556), (166, -9, 573), (186, -12, 586), (208, -16, 598)]):
        d = smin(d, ell(p, (bx + 2, by - 510 - 3.5, 940 - py0), (11 - i, 6, 7 - 0.5 * i)), 5)
    # Cuello con los tendones, clavículas y el arranque del pecho (lo tapa la remera).
    neck = tube(p, fine([(0, 492 - 510, zz(190), 27, 25), (0, 494 - 510, zz(225), 28, 25), (0, 498 - 510, zz(252), 31, 26), (0, 502 - 510, zz(272), 44, 33), (0, 503 - 510, zz(296), 66, 44)]))
    neck = smin(neck, chain(side, [(26, 494 - 510, zz(198), 5), (19, 481 - 510, zz(228), 5), (7, 471 - 510, zz(266), 4)]), 11)
    neck = smin(neck, chain(side, [(7, 471 - 510, zz(270), 3.5), (28, 476 - 510, zz(273), 3.5), (44, 487 - 510, zz(278), 3)]), 10)
    neck = smin(neck, ell(p, (0, 471 - 510, zz(243)), (5, 5, 7)), 8)               # nuez
    return smin(d, smax(neck, zz(300) - z, 3), 7)


def smile_line(n):
    """La línea de la boca, del medio hacia la izquierda: (x, z)."""
    return [(32 * t, float(zz(206.2 - 12.8 * t ** 2.1))) for t in np.linspace(0, 1, n)]


def surface_y(x, z):
    """Dónde está la piel de la cara (de frente) antes de los detalles."""
    py = FLOOR - z
    w, yf, yb = (float(curve(t, py)) for t in (WIDTH, FRONT, BACK))
    keel = float(np.interp(py, [95, 125, 150, 180, 200, 215, 236], KEEL))
    yf2 = yf + keel
    yc = yf2 * 0.46 + yb * 0.54
    ys = yc - (yc - yf2) * np.sqrt(max(1 - (abs(x) / w) ** 2.15, 0.02))
    near = max(0.0, 1 - abs(x) / 20.0)
    return ys - SIDE_CY - keel * near ** 1.5


def build():
    st = 1.0
    x, y, z, info = grid((-72, -122, zz(396)), (72, 114, zz(84)), st)
    v, f, n = mesh(head([x, y, z], info[1]), info)
    return {"head": (v, f, n)}
