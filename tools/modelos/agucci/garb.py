"""La ropa de Agucci: capucha, pañuelo, capa rasgada, túnica, faja, taparrabos, pantalón, canilleras y botas."""
from base import *
from body import folds, wraps, arm_d, arm_axis


# ---------------------------------------------------------------- capucha
HOOD_F = [(88, 492), (92, 480), (98, 468), (106, 455), (115, 443), (124, 433), (131, 429), (145, 430), (165, 434), (190, 440), (215, 446)]
HOOD_B = [(88, 522), (92, 535), (98, 552), (105, 565), (118, 563), (131, 561), (150, 568), (168, 575), (182, 580), (198, 577), (215, 574)]
HOOD_W = [(88, 9), (92, 17), (98, 26), (106, 35), (120, 44.5), (140, 50.5), (160, 56), (180, 63), (196, 67.5), (215, 70)]


def hood_vol(p, off=0.0):
    r = np.clip(FLOOR - p[2], 88.5, 215); f, b, w = curve(HOOD_F, r) - CX - off, curve(HOOD_B, r) - CX + off, curve(HOOD_W, r) + off
    m = f + (b - f) * .56; u, v = np.abs(p[0]) / w, p[1] - m; h = np.where(v < 0, m - f, b - m); n = np.where(v < 0, 1.75, 2.25)
    d = ((u ** n + np.abs(v / h) ** n) ** (1 / n) - 1) * np.minimum(w, h); return d


def hood_edge(row): return curve([(88, 380), (124, 420), (131, 431), (138, 439), (150, 451), (165, 464), (182, 480), (196, 494), (210, 505), (225, 512)], row) - CX


def hood():
    x, y, z, info = grid((-78, 420 - CX, zz(226)), (78, 592 - CX, zz(82)), 1.35); p = (x, y, z); row = FLOOR - z; ax = np.abs(x)
    d = even(np.maximum(hood_vol(p), z - zz(88.7)), info[1]); inner = even(np.maximum(hood_vol(p, -6.5), z - zz(96)), info[1])
    e = y - hood_edge(row)                                                    # positivo = tela
    # Pliegues que salen de la nuca y del borde; la costura del medio y el pico caído de atrás.
    d = d + 1.4 * np.clip(1 - ax / 1.6, 0, 1) * (row < 132) + 2.6 * folds(row * .8 + (y + 10) * .75 + 9 * noise(p, (40, 40, 40), 2), 34, 1.5) * np.clip((e - 14) / 14, 0, 1) * np.clip((ax - 16) / 20, 0, 1)
    d = d + 2.0 * np.clip(1 - np.abs(row - 128 + .75 * ax) / 4, 0, 1) * (y > 20) * np.clip((26 - ax) / 6, 0, 1) + 1.8 * folds(row + .12 * y, 17) * np.clip((row - 186) / 10, 0, 1) - 1.5 * noise(p, (36, 36, 30), 5)
    d = d - 2.6 * np.clip((11 - e) / 1.5, 0, 1) + 1.2 * np.clip(1 - np.abs(e - 12.5) / 1.5, 0, 1)           # ribete
    d = smax(d, -inner, 1.0); d = smax(d, -e, 1.2); d = np.maximum(d, zz(222) - z); return mesh(d, info, 1)


# ---------------------------------------------------------------- pañuelo (dos vueltas y el pico)
def drape_field():
    x, y, z, info = grid((-150, 400 - CX, zz(360)), (150, 640 - CX, zz(192)), 2.6); p = (x, y, z)
    d = upper_d(p, 3.0); d = smin(d, limb(p, [(*P(0, 510, 192), 50, 56), (*P(0, 512, 222), 56, 60), (*P(0, 514, 242), 64, 62)], 6), 12); return d, info


def drape(start, hem, axis, na=108, nt=22, lift=3.0, rows=(196, 356), smooth=1.6):
    """Tela que cae desde un eje: start y hem dan la fila por ángulo (0 = adelante)."""
    d, info = drape_field(); a = np.linspace(0, 2 * np.pi, na, endpoint=False); dirs = np.stack([np.sin(a), -np.cos(a), 0 * a], 1); rr = np.arange(rows[0], rows[1], 2.0); R = np.zeros((len(rr), na))
    for i, r in enumerate(rr):
        o = np.array([axis[0], axis[1], float(zz(r))]); R[i] = np.linalg.norm(reach(d, info, o, dirs, 200) - o, axis=1)
    R = np.maximum.accumulate(R, 0); R = nd.gaussian_filter(R, (1.6, 2.0), mode=("nearest", "wrap")) + lift; g = np.zeros((nt, na, 3)); fr = np.abs((a + np.pi) % (2 * np.pi) - np.pi); s0, h0 = start(fr, a), hem(fr, a)
    for j in range(na):
        q = np.linspace(s0[j], h0[j], 60); r = np.interp(q, rr, R[:, j]); s = np.concatenate([[0], np.cumsum(np.hypot(np.diff(r), np.diff(q)))]); t = np.linspace(0, s[-1], nt); r, z = np.interp(t, s, r), zz(np.interp(t, s, q)); g[:, j] = np.array([*axis, 0]) + dirs[j] * r[:, None]; g[:, j, 2] = z
    return a, fr, nd.gaussian_filter1d(g, smooth, axis=1, mode="wrap"), dirs


def cowl():
    """El pañuelo azul: cae en U sobre el pecho, con el borde rasgado."""
    ax_ = (0.0, 512 - CX)
    a, fr, g, dirs = drape(lambda f, a: np.interp(f, [0, .5, 1.1, 1.8, 2.5, np.pi], [236, 230, 219, 214, 214, 215]), lambda f, a: np.interp(f, [0, .25, .7, 1.2, 1.57, 2.1, 2.6, 2.9, np.pi], [312, 306, 284, 259, 251, 262, 292, 318, 330]) - 16 * zigzag(a / 6.2832, 8, 34) * np.clip((np.abs(f - 1.57) - .5) / .3, 0, 1), ax_, 88, 24, 5.0)
    u = np.linspace(0, 1, len(g))[:, None]; f_ = np.clip(np.cos(a), 0, 1)[None]
    w = np.sin((u * (2.5 + .4 * f_) + .05 * np.sin(a[None] * 3)) * 2 * np.pi - .6); g = nd.gaussian_filter1d(g, 1.3, axis=0, mode='nearest'); g += dirs[None] * (5.0 * np.sin(np.clip(w, -.6, 1) * 1.3) * np.clip(5 * u, 0, 1) * np.clip((1 - u) * 5, .15, 1))[..., None]; g[..., 2] += 1.6 * w * f_
    return surface(g, True, 3.2, None, np.stack([np.zeros(len(g)), np.zeros(len(g)), g[..., 2].mean(1) - 10], 1))


def collar():
    """La vuelta gruesa del cuello, que tapa donde termina la capucha."""
    t = np.linspace(0, 2 * np.pi, 68, endpoint=False); c, s = np.cos(t), np.sin(t); fr = np.clip(c, 0, 1); g = []
    top = np.interp(np.abs((t + np.pi) % (2 * np.pi) - np.pi), [0, .5, 1.0, 1.6, 2.4, np.pi], [224, 217, 206, 200, 198, 198]); bot = np.interp(np.abs((t + np.pi) % (2 * np.pi) - np.pi), [0, .5, 1.0, 1.6, 2.4, np.pi], [264, 257, 244, 233, 231, 232])
    for u in np.linspace(0, 1, 17):
        row = top + (bot - top) * u; w = 63 + 14 * u; f, b = 447 - CX - 8 * u, 577 - CX + 9 * u; m, h = (f + b) / 2, (b - f) / 2
        k = 7 * np.sin(np.pi * u) ** .6 + 3.4 * np.sin(u * 2.6 * 2 * np.pi + .7 * np.sin(2 * t + .6)) * np.clip(5 * u, 0, 1) * np.clip(5 * (1 - u), 0, 1)
        g.append(np.stack([(w + k) * s, m - (h + k) * c, zz(row)], 1))
    g = np.array(g); return surface(g, True, 4.0, None, np.stack([np.zeros(17), np.zeros(17), g[..., 2].mean(1)], 1))


# ---------------------------------------------------------------- capa
CAPE_HW = [(236, 84), (262, 98), (300, 103), (350, 113), (415, 133), (515, 160), (615, 182), (700, 193), (780, 190), (860, 180)]
CAPE_B = [(236, 584), (262, 599), (300, 606), (350, 613), (400, 623), (450, 637), (500, 655), (550, 672), (620, 684), (700, 690), (860, 690)]
CAPE_E = [(236, 526), (262, 536), (300, 556), (350, 572), (420, 584), (520, 588), (640, 590), (860, 594)]


def cape_at(u, row, amp=1.0):
    """u de 0 (borde derecho de Agucci) a 1 (izquierdo), por la espalda."""
    s = u * 2 - 1; w, b, e = curve(CAPE_HW, row), curve(CAPE_B, row) - CX, curve(CAPE_E, row) - CX; th = s * np.pi / 2
    k = np.clip((row - 270) / 300, 0, 1); x = w * np.sin(th) ; y = e + (b - e) * np.cos(th) ** .85
    ph = u * 6.0 * 2 * np.pi + 1.5 * np.sin(u * 9 + .6) + .55 * np.sin(row / 95 + u * 5); f = amp * (np.sin(ph) * 7.5 + 2.6 * np.sin(ph * 1.62 + 1.4 + .3 * np.sin(row / 60))) * (.18 + .82 * k)
    nx, ny = np.sin(th) / np.maximum(w, 1), np.cos(th) / np.maximum(b - e, 20); n = np.hypot(nx, ny) + 1e-9
    return np.stack([x + f * nx / n, y + f * ny / n, zz(row) + 9 * np.cos(th) * 0], -1)


CAPE_TOP = 238.0
# Jirones: (posición de 0 a 1 vista de atrás hacia la izquierda, fila de la punta, ancho).
CAPE_RAGS = [(.02, 655, .05), (.055, 745, .05), (.150, 838, .055), (.20, 700, .04), (.22, 742, .05), (.28, 700, .045), (.33, 730, .05), (.40, 705, .05), (.455, 770, .035), (.52, 715, .05), (.57, 762, .045), (.63, 712, .05), (.69, 742, .05), (.75, 705, .045), (.80, 735, .045), (.845, 852, .06), (.93, 757, .05), (.98, 660, .05)]
CAPE_HOLES = [(.44, 598, .012, 32), (.265, 652, .011, 16), (.485, 690, .008, 13), (.76, 612, .013, 15), (.80, 685, .010, 16), (.14, 650, .010, 20), (.60, 622, .006, 20)]


def cape_mask(rags, holes, base, ln=640.0, seed=4):
    def sd(u, v):
        row = CAPE_TOP + v * ln; low = np.full(np.shape(u), float(base)) if np.isscalar(base) else base(u); low = low + 9 * noise((u * 900, u * 0, u * 0), 23, seed)
        for c, tip, w in rags:                                             # triángulos curvos, más angostos abajo
            t = np.clip(1 - np.abs(u - c) / w, 0, 1); low = np.maximum(low, base_at(base, u) - 22 + (tip - base_at(base, u) + 22) * t ** 1.25)
        d = low - row
        for c, r, a, b in holes: d = np.minimum(d, (np.hypot((u - c - .0004 * (row - r)) / a, (row - r) / b) - 1) * a * 380)
        return d
    return sd


def base_at(base, u): return base if np.isscalar(base) else base(u)


def cape_sheet(rags, holes, base, seed=4, ln=640.0, nu=84, nv=36):
    return cloth(nu, nv, cape_mask(rags, holes, base, ln, seed), lambda u, v: cape_at(u, CAPE_TOP + v * ln), 2.6, lambda u, v: np.stack([u, v], 1), (0, -40, 300))


def cape(): return cape_sheet(CAPE_RAGS, CAPE_HOLES, 676.0)


# ---------------------------------------------------------------- túnica y faja
def tunic():
    x, y, z, info = grid((-140, 424 - CX, zz(480)), (140, 596 - CX, zz(228)), 1.6); p = (x, y, z); row = FLOOR - z; ax = np.abs(x); a = (ax, y, z)
    d = smax(torso_d(p), z - zz(236), 12); S, E = np.array(SHOULDER), np.array(ELBOW)
    d = smin(d, limb(a, [(*P(46, 526, 250), 30, 42), (*P(92, 532, 268), 30, 38), (*(S + (E - S) * .24), 29.5, 35)], 6), 14); fr = np.clip((-y - 20) / 20, 0, 1)
    # Solapas cruzadas y arrugas que bajan hacia la faja.
    for sg, k in ((1, 1.0), (-1, .7)):
        e = (row - 262) * .62 - (x * sg + 44); d = d + 1.9 * k * np.clip(1 - np.abs(e) / 2.0, 0, 1) * fr * (row < 382) - 1.3 * k * np.clip(1 - np.abs(e - 5) / 4, 0, 1) * fr * (row < 382)
    d = d + 2.2 * folds(ax * .9 - (row - 300) * .35 + 7 * noise(p, 34, 3), 21) * np.clip((row - 330) / 40, 0, 1) - 1.8 * noise(p, (30, 34, 24), 7)
    d = np.maximum(d, zz(474) - z); return mesh(nd.gaussian_filter(d, .5), info, 1)


def sash():
    """Faja clara: vueltas de tela y una tira que la cruza."""
    x, y, z, info = grid((-88, 426 - CX, zz(432)), (88, 582 - CX, zz(376)), 1.2); p = (x, y, z); row = FLOOR - z
    r2 = row + .06 * x + 2.5 * np.sin(x / 19 + 1) + 2 * noise(p, (26, 26, 26), 4); d = torso_d(p, 2.8)
    d = d - 2.4 * np.abs(np.sin((r2 - 383) / 11.0 * np.pi)) ** .7
    b = np.maximum(np.abs(x - 28 - .10 * (row - 400)) - 9.5, y + 20); d = np.minimum(d, smax(torso_d(p, 6.6), b, 2.0))
    d = np.maximum(d, np.maximum(z - zz(382 + 1.5 * np.sin(x / 13)), zz(427) - z)); return mesh(nd.gaussian_filter(d, .5), info, 1)


# ---------------------------------------------------------------- pantalón y taparrabos
def trousers():
    x, y, z, info = grid((-116, 440 - CX, zz(786)), (116, 596 - CX, zz(462)), 1.75); p = (x, y, z); ax, row = np.abs(x), FLOOR - z; d = leg_d(p)
    lg = np.interp(row, [512, 640, 740, 780], [48, 60, 74, 80]); side = ax - lg; w = row + .35 * side * np.sign(y) + 9 * noise(p, (40, 40, 40), 6)
    # Bolsas de tela sobre la rodilla y encima de la canillera; tironeo en la entrepierna.
    d = d - 2.8 * folds(w, 24, 1.2) * np.clip((row - 640) / 30, 0, 1) - 1.6 * folds(w + 8, 33, 1.5) * np.clip((row - 520) / 40, 0, 1) * np.clip((650 - row) / 30, 0, 1) - 2.0 * noise(p, (34, 34, 20), 4)
    d = d - 1.8 * folds(np.arctan2(row - 552, ax + 6) * 50, 24) * np.clip((66 - ax) / 20, 0, 1) * np.clip((ax - 4) / 12, 0, 1) * (row > 540) * (row < 640)
    d = d + 1.5 * np.clip(1 - np.abs(y - (512 - CX) - .12 * (row - 520)) / 1.6, 0, 1) * (ax > lg)                  # costura
    fr = np.clip(((512 + .10 * (row - 700)) - CX - y) / 14, 0, 1); d = smax(d, zz(775 - 41 * fr) - z, 5); return mesh(nd.gaussian_filter(d, .5), info, 1)


def pelvis_at(x, row, off):
    """Frente de la cadera (la tela cuelga recta desde la panza)."""
    w, f, b = section(np.asarray(zz(np.minimum(row, 500.0)))); w = w + 6; n = 2.3; u = np.clip(np.abs(x) / w, 0, .985); m, h = (f + b) / 2, (b - f) / 2; return m - h * (1 - u ** n) ** (1 / n) - off - np.clip(row - 500, 0, 99) * .02


def loin():
    """Taparrabos claro, partido al medio, con las puntas rasgadas."""
    W = 74.0
    def low(x):
        q = np.full(np.shape(x), 498.0)
        for c, t, w in ((-34, 566, 26), (-58, 520, 20), (-14, 541, 14), (37, 584, 24), (58, 545, 18), (18, 545, 13), (74, 512, 14), (-74, 505, 12)): q = np.maximum(q, 492 + (t - 492) * np.clip(1 - np.abs(x - c) / w, 0, 1) ** .75)
        return q
    def place(u, v): x = (u * 2 - 1) * W; row = 452 + v * 140; return np.stack([x, pelvis_at(x, row, 5.0 + 3.2 * np.sin(x / 6.5 + row / 60) * np.clip(v * 2, 0, 1)), zz(row)], -1)
    return cloth(44, 26, lambda u, v: low((u * 2 - 1) * W) - (452 + v * 140), place, 2.4, lambda u, v: np.stack([(u * 2 - 1) * W, 452 + v * 140], 1), (0, 0, float(zz(500))))


def skirt():
    """El ruedo de la túnica debajo de los cintos, atrás y a los costados."""
    na = 56
    def place(u, v):
        t = .42 + u * (2 * np.pi - .84); row = 462 + v * 96; w, f, b = section(np.asarray(zz(np.minimum(row, 520.0)))); s, c = np.sin(t), np.cos(t); k = 4.5 + 9 * v + 3.4 * np.sin(t * 13 + 1) * v; m, h = (f + b) / 2, (b - f) / 2; r = (np.abs(s) ** 2.3 + np.abs(c) ** 2.3) ** (-1 / 2.3); return np.stack([(w + k) * s * r, m - (h + k) * c * r, zz(row)], -1)
    return cloth(na, 10, lambda u, v: 520 + 22 * zigzag(u * .99, 9, 22) - (462 + v * 96), place, 2.4, lambda u, v: np.stack([u, v], 1), (0, 0, float(zz(500))))


# ---------------------------------------------------------------- piernas
def calf(sg):
    x, y, z, info = grid((36, 476 - CX, zz(905)), (126, 594 - CX, zz(748)), 1.4); p = (x, y, z); row = FLOOR - z; d = calf_d(p)
    d = d - wraps(p, row, 13.0, 11, .35) * np.clip((row - 775) / 3, 0, 1) - 1.0; d = np.maximum(d, np.maximum(z - zz(752), zz(900) - z)); m = mesh(d, info, 1); return m if sg > 0 else mirrored(m)


def leg_frame(p):
    """Ángulo alrededor de la canilla: 0 = hacia la punta del pie a medias."""
    row = FLOOR - p[2]; cx = np.interp(row, [735, 790, 830, 865, 895], [76, 80, 85, 88, 89]); cy = np.interp(row, [735, 790, 830, 865, 895], [530, 538, 539, 537, 538]) - CX
    an = np.arctan2(p[0] - cx, -(p[1] - cy)); return (an - .18 + np.pi) % (2 * np.pi) - np.pi, row


def greave(sg):
    x, y, z, info = grid((30, 470 - CX, zz(890)), (132, 592 - CX, zz(728)), 1.3); p = (x, y, z); an, row = leg_frame(p); core = calf_d(p); aa = np.abs(an)
    top = 741 + 10 * np.clip(aa / .9, 0, 1) ** 2 + 8 * np.clip((aa - 1.0) / .5, 0, 1); bot = 875 - 15 * np.clip(1 - np.abs(aa - .62) / .62, 0, 1) - 4 * (aa > 1.2)
    ed = np.minimum(np.minimum(row - top, bot - row), (1.62 - aa) * 30)                                   # distancia al borde
    d = core - 7.0 - 2.6 * np.clip(1 - aa / .20, 0, 1) - 2.4 * np.clip((8.5 - ed) / 1.6, 0, 1) + 1.1 * np.clip(1 - np.abs(ed - 9.8) / 1.4, 0, 1) - .8 * noise(p, (26, 26, 40), 5)
    d = smax(d, -(core - 2.6), 1.0); d = smax(d, -ed, 1.6); m = mesh(d, info, 1); return m if sg > 0 else mirrored(m)


def boot_core(p, loc):
    u, v, w = loc; shaft = limb(p, [(*P(88, 537, 866), 26.5, 34), (*P(89, 538, 900), 26, 35), (*P(90, 540, 936), 25, 33)], 5)
    v0 = limb((u, v, w), [(0, -20, 29, 24.5, 23), (0, 14, 32, 28, 27), (0, 48, 22, 35, 20), (0, 74, 15, 34, 15)], 7); return smin(shaft, v0, 12), shaft


def boot(sg):
    A = np.array(ANKLE) * [1, 1, 0]; x, y, z, info = grid((34, 408 - CX, 0), (182, 604 - CX, zz(868)), 1.45); p = (x, y, z); row = FLOOR - z; u, v, w = local(p, A, FOOT_SIDE, FOOT_DIR, np.array([0, 0, 1.0]))
    d, shaft = boot_core(p, (u, v, w))
    # Dos dedos: el gordo del lado de adentro.
    t1 = limb((u, v, w), [(-17, 40, 20, 17, 18), (-18, 72, 15, 17, 14), (-17, 94, 11, 13, 10)], 5); t2 = limb((u, v, w), [(14, 40, 20, 24, 18), (15, 68, 15, 22, 14), (11, 90, 11, 15, 10)], 5); toes = np.minimum(t1, t2)
    d = smin(np.maximum(d, v - 58), toes, 4); d = smax(d, -(np.hypot(u + 1.5 - .02 * v, np.maximum(56 - v, 0) * .5) - 1.5), 2.5)
    # Vendas que cruzan el empeine y el tobillo.
    band = v + .55 * u + 1.0 * (w - 20); b1 = np.clip(1.6 - np.abs(band - 30) / 6.5, 0, 1); band2 = v - .7 * u + 1.1 * (w - 20); b2 = np.clip(1.6 - np.abs(band2 - 14) / 6.5, 0, 1); d = d - 1.8 * np.maximum(b1, b2) * (w > 9)
    d = d - 1.3 * folds(row + .3 * v + 3 * noise(p, 26, 3), 12) * np.clip((902 - row) / 10, 0, 1) - .8 * noise(p, (22, 22, 22), 9)
    d = d - 2.2 * np.clip((8.0 - w) / 1.4, 0, 1); d = np.maximum(d, 0.5 - w); d = np.maximum(d, z - zz(874))
    m = mesh(d, info, 1); return m if sg > 0 else mirrored(m)


JOBS = {"hood": ("hood", ()), "cowl": ("cowl", ()), "collar": ("collar", ()), "cape": ("cape", ()), "tunic": ("tunic", ()), "sash": ("sash", ()), "trousers": ("trousers", ()), "loin": ("loin", ()), "skirt": ("skirt", ()),
        "calf.L": ("calf", (1,)), "calf.R": ("calf", (-1,)), "greave.L": ("greave", (1,)), "greave.R": ("greave", (-1,)), "boot.L": ("boot", (1,)), "boot.R": ("boot", (-1,))}
