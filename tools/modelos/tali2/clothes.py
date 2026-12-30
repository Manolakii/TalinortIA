"""Ropa de Tali: saco con piel, remera, pantalón, cinturones, correas y rodillera."""
import numpy as np
from sdf import *

# Medio ancho del saco (de frente) y su adelante y atrás (de costado), por fila del dibujo.
HALF = [(244, 52), (252, 74), (260, 100), (268, 118), (276, 122), (300, 113), (330, 103), (356, 96), (395, 92), (420, 91),
        (445, 93), (470, 97), (495, 104), (520, 118), (545, 134), (570, 147), (595, 157), (620, 168), (645, 178),
        (670, 189), (695, 200), (720, 211), (745, 220), (775, 228), (830, 240)]
FRONT = [(244, 462), (256, 450), (270, 440), (295, 430), (345, 421), (395, 424), (420, 424), (445, 423), (470, 421), (495, 416),
         (520, 410), (545, 405), (570, 400), (595, 394), (620, 386), (645, 382), (670, 378), (695, 373), (720, 367),
         (745, 363), (775, 359), (830, 354)]
BACK = [(244, 545), (256, 560), (270, 568), (295, 573), (345, 573), (395, 571), (420, 569), (445, 566), (470, 567), (495, 574),
        (520, 583), (545, 592), (570, 599), (595, 606), (620, 613), (645, 620), (670, 630), (695, 640), (720, 650),
        (745, 658), (775, 664), (830, 672)]
# Borde del frente del saco: X de adentro y de afuera de la franja de piel, a cada lado.
R_IN = [(262, -41), (275, -41), (350, -42), (410, -41), (461, -49), (500, -56.5), (524, -64), (608, -81), (684, -102), (742, -118), (830, -141)]
R_OUT = [(262, -52), (273, -62), (299, -91), (320, -84), (341, -77), (392, -62), (415, -54), (461, -59), (500, -69), (524, -77), (608, -107), (684, -128), (742, -145), (830, -168)]
L_IN = [(262, 34), (275, 33), (350, 30), (410, 29), (461, 25), (500, 25), (524, 26.5), (608, 33), (684, 45), (742, 58), (830, 82)]
L_OUT = [(262, 45), (273, 58), (303, 90), (320, 84), (344, 75), (392, 60), (422, 42), (461, 34), (500, 35), (524, 37), (608, 54), (684, 75), (742, 90), (830, 114)]
HEM_FRONT, HEM_SIDE, HEM_BACK = 812.0, 782.0, 772.0


def section(z):
    py = FLOOR - np.asarray(z, np.float32)
    return curve(HALF, py), curve(FRONT, py) - SIDE_CY, curve(BACK, py) - SIDE_CY


def folds(ang, py):
    """Pliegues de la pollera del saco: nacen en el cinto y crecen hacia el ruedo."""
    k = np.clip((py - 485) / 300.0, 0, 1.1)
    wave = 0.55 * np.cos(9 * ang + 0.7) + 0.3 * np.cos(14 * ang + 2.1) + 0.3 * np.cos(5 * ang - 1.0)
    return 9.0 * k * wave + 1.6 * np.clip((py - 485) / 25.0, 0, 1) * np.cos(23 * ang + 1.0) * (1 - k * 0.7)


def ring_point(ang, z, off=0.0):
    """Punto de la superficie del saco. ang: 0 = atrás, crece hacia la izquierda de Tali; pi = adelante."""
    w, yf, yb = section(z)
    yc = (yf + yb) / 2
    dep = (yb - yf) / 2
    r = 1.0 + (folds(ang, FLOOR - np.asarray(z)) + off) / np.maximum((w + dep) / 2, 1)
    s, c = np.sin(ang), np.cos(ang)
    p = 0.9  # un poco más cuadrado que un óvalo
    return np.stack(np.broadcast_arrays(w * r * np.sign(s) * np.abs(s) ** p, yc + dep * r * np.sign(c) * np.abs(c) ** p, z), -1)


def front_y(x, z):
    """La Y del frente del saco para una X."""
    w, yf, yb = section(z)
    yc, dep = (yf + yb) / 2, (yb - yf) / 2
    s = np.clip(np.abs(x) / w, 0, 0.999) ** (1 / 0.9)
    return yc - dep * np.sqrt(1 - s ** 2) ** 0.9


def angle_at(x, z):
    """Ángulo de la superficie (del lado de adelante) que cae en esa X."""
    w, _, _ = section(z)
    s = np.arcsin(np.clip(np.abs(x) / w, 0, 0.999) ** (1 / 0.9))
    return np.where(np.asarray(x) >= 0, np.pi - s, np.pi + s)


def hem(ang):
    """Fila del ruedo según el ángulo, con el tajo de atrás a la derecha y bordes gastados."""
    a = np.mod(ang, 2 * np.pi)
    front = np.abs(np.pi - a)
    base = np.interp(front, [0.0, 0.6, 1.4, 2.2, np.pi], [HEM_FRONT + 3, HEM_FRONT - 3, HEM_SIDE, HEM_BACK + 2, HEM_BACK])
    base = base + 3.0 * np.cos(7 * a + 0.5) + 1.8 * np.cos(17 * a)
    cut = np.abs(a - (2 * np.pi - 0.72)) / 0.055
    return base - 40 * np.clip(1 - cut, 0, 1)


def coat_field(p, step):
    x, y, z = p
    w, yf, yb = section(z[0, 0])
    yc, dep = (yf + yb) / 2, (yb - yf) / 2
    e = 1 / 0.9
    nx, ny = np.abs(x) / w, np.abs(y - yc) / dep
    rho = np.sqrt(nx ** (2 * e) + ny ** (2 * e)) ** 0.9
    ang = np.arctan2(np.sign(x) * nx ** e, np.sign(y - yc) * ny ** e)
    mean = (w + dep) / 2
    f = (rho - 1) * mean - folds(np.mod(ang, 2 * np.pi), FLOOR - z)
    # Arrugas de la tela en el torso, tirando hacia el cinto.
    body = np.clip((zz(300) - z) / 40, 0, 1) * np.clip((z - zz(450)) / 40, 0, 1)
    f = f - 1.6 * body * noise([x, y, z + 0.5 * np.abs(x)], (26, 26, 11), 5) - 0.5 * noise(p, 13, 9)
    return even(f, step), np.mod(ang, 2 * np.pi)


ARM_C = (100.0, 18.0, float(zz(316)))


def armhole(p, grow=0.0):
    q = [np.abs(p[0]), p[1], p[2]]
    tilt = (q[0] - 100) * 0.42
    e = np.sqrt(((q[1] - ARM_C[1]) / (35 + grow)) ** 2 + ((q[2] - ARM_C[2] + 0 + tilt) / (47 + grow)) ** 2)
    return smax((e - 1) * 40, 62 - q[0], 3)


def opening(p):
    """Negativo adentro de la abertura de adelante."""
    x, y, z = p
    py = FLOOR - z[0, 0]
    a, b = curve(R_IN, py) + 3, curve(L_IN, py) - 3
    d = np.maximum(a - x, x - b)
    return np.maximum(d, y - 10)


def strip(rows, inner, outer, n=26):
    """Franja sobre el frente del saco, entre dos curvas. Devuelve (filas, columnas, X, Z)."""
    z = zz(rows)
    a, b = curve(inner, rows), curve(outer, rows)
    t = np.linspace(0, 1, n)
    x = a[:, None] + (b - a)[:, None] * t
    return x, np.repeat(z[:, None], n, 1), t


def on_front(x, z, lift):
    ang = angle_at(x, z)
    q = ring_point(ang, z, lift)
    return q.reshape(-1, 3)


def fur(p, pts, thick, seed, size=7.5, height=5.0):
    """Piel en mechones grandes que caen, con otros más finos encima."""
    d = sheet(p, pts, thick, 16.0)
    q = [p[0], p[1], p[2] + 3.0 * noise(p, 18, seed + 5)]
    big = tufts(q, d, size * 1.15, height * 1.15, seed, 14.0, (1, 1, 2.5))
    small = tufts(q, d, size * 0.6, height * 0.4, seed + 11, 14.0, (1, 1, 3.0))
    d = d - big - small - 0.4 * noise(p, 4.5, seed)
    return d


COLLAR_IN = [(0.0, 0, 527, 207), (0.35, 34, 519, 206), (0.65, 41, 492, 213), (0.85, 42, 470, 232), (1.0, 42, 456, 262)]
COLLAR_OUT = [(0.0, 0, 549, 242), (0.35, 70, 545, 246), (0.65, 93, 505, 262), (0.85, 96, 474, 272), (1.0, 92, 450, 270)]


def collar_points():
    from scipy.interpolate import PchipInterpolator
    u = np.linspace(0, 1, 90)
    a = PchipInterpolator(np.array(COLLAR_IN)[:, 0], np.array(COLLAR_IN)[:, 1:])(u)
    b = PchipInterpolator(np.array(COLLAR_OUT)[:, 0], np.array(COLLAR_OUT)[:, 1:])(u)
    t = np.linspace(0, 1, 40)[None, :, None]
    q = a[:, None] * (1 - t) + b[:, None] * t
    q[..., 2] += -9 * np.sin(np.pi * t[..., 0]) * 1.0          # el cuello se dobla hacia afuera
    q[..., 1] -= SIDE_CY
    q[..., 2] = FLOOR - q[..., 2]
    q = q.reshape(-1, 3)
    return np.concatenate([q, q * [-1, 1, 1]])


def polygon_slab(p, poly, d_coat, lo, hi, r=2.0, depth=-10):
    """Placa con forma de polígono (en X y Z, visto de frente) apoyada sobre la tela."""
    x, z = p[0][:, 0, :], p[2][:, 0, :]
    poly = np.asarray(poly, float)
    from matplotlib_free import inside_distance
    d2 = inside_distance(x, z, poly)[:, None, :]
    return smax(np.maximum(d2, p[1] - depth), np.maximum(lo - d_coat, d_coat - hi), r)


def px_poly(pts):
    return [(a - FRONT_CX, FLOOR - b) for a, b in pts]


def build_coat():
    x, y, z, info = grid((-262, -166, zz(842)), (262, 172, zz(196)), 1.75)
    p = [x, y, z]
    st = info[1]
    c, ang = coat_field(p, st)
    out = {}
    hem_z = zz(hem(ang))
    open_d = opening(p)
    arm_d = armhole(p)
    neck = np.sqrt(x ** 2 + ((y + 4) * 1.05) ** 2) - 47
    neck = np.maximum(neck, zz(262) - z)
    shell = smax(np.abs(c + 2.4) - 2.4, hem_z - z, 1.5)
    shell = smax(shell, z - zz(246), 2)
    shell = smax(shell, -open_d, 1.5)
    shell = smax(shell, -arm_d, 1.5)
    shell = smax(shell, -neck, 1.5)
    out["coat"] = mesh(shell, info)
    del shell
    # Piel: solapas y franja del frente, cuello, ruedo y sisas.
    rows = np.arange(268, 818, 1.6)
    pieces = []
    for inner, outer in ((R_IN, R_OUT), (L_IN, L_OUT)):
        xs, zs, t = strip(rows, inner, outer)
        pieces.append(on_front(xs, zs, 4.5))
    fur_d = fur(p, np.concatenate(pieces), 3.6, 1)
    a = np.linspace(0, 2 * np.pi, 900)
    lo_z = zz(hem(a))
    hp = []
    for v in np.linspace(-6, 15, 13):
        q = ring_point(a, lo_z + v, 0.5)
        hp.append(q)
    hp = np.concatenate(hp)
    fx = hp[:, 0]
    py = FLOOR - hp[:, 2]
    keep = ~((hp[:, 1] < 0) & (fx > curve(R_IN, py) + 4) & (fx < curve(L_IN, py) - 4))
    fur_d = np.minimum(fur_d, fur(p, hp[keep], 5.6, 2, 8.5, 6.0))
    fur_d = np.minimum(fur_d, fur(p, collar_points(), 4.6, 3, 8.0, 5.0))
    th = np.linspace(0, 2 * np.pi, 260)
    rim = []
    for sgn in (1, -1):
        for t in np.linspace(-1, 1, 5):
            yy, zc = ARM_C[1] + 36 * np.cos(th), ARM_C[2] + 48 * np.sin(th)
            w, yf, yb = section(zc)
            yc, dep = (yf + yb) / 2, (yb - yf) / 2
            s = np.clip(np.abs(yy - yc) / dep, 0, 0.98) ** (1 / 0.9)
            xx = np.clip(w * np.sqrt(1 - s ** 2) ** 0.9, 78, 126) + 1.5
            rim.append(np.stack([sgn * (xx + 2 * t), ARM_C[1] + (36 - 3 * t) * np.cos(th), ARM_C[2] - (xx - 100) * 0.42 + (48 - 3 * t) * np.sin(th)], -1))
    fur_d = np.minimum(fur_d, fur(p, np.concatenate(rim), 3.4, 4, 7.5, 6.5))
    out["fur"] = mesh(fur_d, info, 6)
    del fur_d
    # Cinto del saco con presillas y las dos puntas que cuelgan.
    mid = zz(481) + 1.2 * noise(p, 40, 2)
    belt = smax(np.abs(c - 4.2) - 3.4, np.abs(z - mid) - 12.5, 2.2)
    belt = smax(belt, -np.maximum(np.maximum(-88 - x, x - 84), y), 2)
    loops = np.full(c.shape, 20.0, np.float32)
    for lx, front in ((46, 0), (-54, 0), (82, 1), (-88, 1), (100, 2), (-100, 2)):
        side = (y > 20) if front == 0 else ((y < 0) if front == 1 else np.abs(y - 25) < 60)
        if front == 2:
            band = np.abs(y - 18) - 6.5
            band = np.where(np.sign(x) == np.sign(lx), band, 20)
        else:
            band = np.where(side, np.abs(x - lx) - 6.5, 20)
        loops = np.minimum(loops, smax(np.maximum(band, np.abs(z - zz(480)) - 18), np.maximum(2 - c, c - 10.5), 2.0))
    out["belt_coat"] = mesh(np.minimum(belt, loops), info, 0)
    straps = polygon_slab(p, px_poly([(409, 458), (424, 462), (421, 490), (399, 545), (370, 612), (359, 652), (350, 657), (332, 647), (331, 636), (352, 590), (385, 520), (404, 484)]), c, 3.5, 9.0)
    straps = np.minimum(straps, polygon_slab(p, px_poly([(556, 462), (573, 458), (583, 490), (600, 545), (620, 600), (647, 645), (646, 655), (628, 665), (618, 660), (596, 612), (574, 545), (560, 490)]), c, 3.5, 9.0))
    knots = np.minimum(ell(p, (-92, float(front_y(-92.0, zz(474))) - 7, zz(474)), (11, 9, 14)), ell(p, (62, float(front_y(62.0, zz(474))) - 7, zz(474)), (11, 9, 14)))
    out["strap_coat"] = mesh(np.minimum(straps, knots), info, 0)
    from matplotlib_free import inside_distance
    flap = np.array([(a - SIDE_CY, FLOOR - b) for a, b in [(461, 499), (480, 503), (520, 527), (545, 552), (548, 590), (532, 588), (518, 566), (478, 542), (462, 533)]])
    side = inside_distance(y[0], z[0], flap)[None]
    pocket = smax(np.maximum(side, 40 - x), np.maximum(0.5 - c, c - 6.0), 2.0)
    out["pocket"] = mesh(pocket, info)
    but = np.full(c.shape, 20.0, np.float32)
    for bx, by in ((555, 513), (567, 572), (584, 636), (600.5, 702), (621, 766)):
        X, Z = bx - FRONT_CX, float(zz(by))
        q = ring_point(angle_at(X, Z), Z, 3.0)
        but = np.minimum(but, ell(p, q, (8.2, 5.5, 8.2)))
    for sg in (1, -1):
        but = np.minimum(but, ell(p, (sg * 92, 12, zz(255)), (5.5, 5.5, 3.6)))
    out["button"] = mesh(but, info, 0)
    ep = np.full(c.shape, 20.0, np.float32)
    for sg in (1, -1):
        ep = np.minimum(ep, smax(np.maximum(np.abs(y - 12) - 11, np.abs(x * sg - 98) - 19), np.maximum(1 - c, c - 6), 1.5))
    ep = np.maximum(ep, zz(280) - z)
    out["epaulet"] = mesh(ep, info, 0)
    return out


def build_under():
    x, y, z, info = grid((-172, -96, zz(850)), (172, 72, zz(262)), 1.6)
    p = [x, y, z]
    out = {}
    ax = np.abs(x)
    m = [ax, y, z]
    # Remera
    body = tube(p, fine([(0, -8, zz(268), 46, 36), (0, -6, zz(285), 78, 46), (0, -4, zz(315), 86, 54), (0, -6, zz(360), 78, 55), (0, -10, zz(420), 70, 53), (0, -10, zz(490), 70, 54)]))
    slv = tube([y, ax, z], fine([(20, 74, zz(296), 34, 30), (22, 100, zz(318), 33, 31), (24, 118, zz(350), 33, 32), (25, 134, zz(388), 34, 33)]))
    out_s = smin(body, slv, 10)
    drape = 2.2 * np.sin((z * 0.9 + 0.55 * x + 7 * noise(p, 40, 1)) / 8.5) * np.clip((zz(330) - z) / 60, 0, 1)
    out_s = out_s - drape * np.clip(1 - ax / 80, 0, 1) - 1.4 * noise(p, (12, 12, 20), 4)
    cutz = (z - zz(386) - 0.58 * (ax - 95)) * 0.87
    shirt = smax(out_s, -np.where((ax > 80) & (z < zz(320)), cutz, 50.0) + 0.9 * noise(p, 7, 8), 1.2)
    armcut = tube([y, ax, z], fine([(22, 100, zz(330), 28, 26), (25, 128, zz(372), 29, 28), (25, 146, zz(420), 30, 29)]))
    shirt = smax(shirt, -armcut, 1.2)
    # Escote redondo, con ribete
    neckline = np.sqrt((x / 39) ** 2 + ((y + 16) / 36) ** 2) - 1
    hole = np.maximum(neckline * 36, zz(289) - z - 0.004 * x ** 2 * 1.0 + 0 * y)
    shirt = smax(shirt, -hole, 1.5)
    out["shirt"] = mesh(shirt, info)
    # Pantalón
    leg = tube([ax, y, z], fine([(33, 2, zz(520), 41, 48), (38, 0, zz(575), 37, 43), (47, -2, zz(640), 32, 37), (56, -4, zz(690), 31, 33), (64, 5, zz(745), 31, 32), (75, 15, zz(795), 27, 28), (81, 20, zz(826), 23, 25)]))
    hips = tube(p, fine([(0, -8, zz(478), 69, 52), (0, -4, zz(515), 74, 52), (0, 0, zz(545), 66, 48)]))
    pants = smin(hips, leg, 9)
    calf = np.clip((zz(700) - z) / 50, 0, 1)
    wr = np.sin((z + 0.5 * y * np.sign(x) + 6 * noise(p, 24, 3)) / 5.2)
    pants = pants - 2.6 * calf * wr - 1.6 * (1 - calf) * noise([x, y, z + 0.6 * ax], (16, 16, 9), 6)
    knee = np.clip(1 - np.abs(z - zz(712)) / 16, 0, 1)
    pants = pants - 1.8 * knee * np.sin((z + 0.8 * y) / 3.6)
    clean = smin(hips, leg, 9)
    out["pants"] = mesh(smax(pants, np.maximum(zz(832) - z, z - zz(478)), 2), info)
    hem_leg = tube([ax, y, z], [(80, 19, zz(815), 25.5, 27.5), (83, 22, zz(846), 24, 26)])
    out["strap_cuffs"] = mesh(smax(smax(hem_leg, np.maximum(zz(844) - z, z - zz(823)), 3), -(hem_leg + 6), 1), info, 2)
    # Correas del muslo derecho y las que cruzan desde el cinto
    lift = np.maximum(-clean - 0.5, clean - 4.8)
    right = x < 3
    s1 = np.where(right, np.abs(z - zz(617) - 0.10 * (x + 40)) - 8.5, 20)
    s2 = np.where(right, np.abs(z - zz(691) - 0.12 * (x + 60)) - 5.5, 20)
    a = np.abs((z - zz(556)) + 0.62 * (-ax + 38)) * 0.85 - 6.5
    s3 = np.where(y < 8, a, 20)
    s4 = np.where((x > 0), np.abs(z - zz(625)) - 7.5, 20)
    out["strap_leg"] = mesh(smax(np.minimum(np.minimum(s1, s2), np.minimum(s3, s4)), lift, 1.8), info, 0)
    # Rodillera
    hexa = px_poly([(415, 646), (424, 640), (450, 643), (466, 672), (462, 700), (447, 717), (424, 714), (414, 703)])
    from matplotlib_free import inside_distance
    h = inside_distance(x[:, 0, :], z[:, 0, :], np.array(hexa))[:, None, :]
    front = y + 4
    pad = smax(np.maximum(h + 4, front), np.maximum(-clean, clean - 6.5), 2)
    rim_ = smax(np.maximum(np.abs(h + 2.2) - 3.4, front), np.maximum(-clean, clean - 8.5), 2)
    out["pad"] = mesh(pad, info)
    # Cinturón con hebilla
    waist = tube(p, [(0, -8, zz(462), 73, 56.5), (0, -8, zz(500), 75, 57.5)])
    belt = smax(np.abs(waist) - 3.0, np.abs(z - zz(478.5)) - 12, 2)
    out["belt_pants"] = mesh(belt, info)
    bx, bz = x - (490 - FRONT_CX), z - zz(478)
    outer = np.sqrt(np.maximum(np.abs(bx) - 13, 0) ** 2 + np.maximum(np.abs(bz) - 13, 0) ** 2) - 5.5
    frame = smax(np.abs(outer + 2.5) - 2.7, np.maximum(np.maximum(1 - waist, waist - 8), y), 1.8)
    prong = smax(np.maximum(np.abs(bz) - 2.8, np.abs(bx + 3) - 13), np.maximum(np.maximum(3 - waist, waist - 9), y), 1.8)
    out["metal"] = mesh(np.minimum(np.minimum(frame, prong), rim_), info, 0)
    return out


def build(which):
    return build_coat() if which == "coat" else build_under()
