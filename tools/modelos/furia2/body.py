"""Piel de la Furia: cabeza con las fauces abiertas y cuello, brazos, piernas y cola."""
from base import *
import garb

EYE = np.array(P(29.5, 243, 163))
EYE_R = 10.5
# Perfil de la cabeza por columna del dibujo de costado: fila de arriba, de abajo y medio ancho.
SKULL = [(189, 197, 199, 3), (192, 187, 206, 13), (198, 180, 211, 20.5), (210, 175.5, 211, 24.5), (225, 169, 207.5, 26.5), (240, 153, 202, 34), (256, 139, 195, 45),
         (278, 127.5, 190, 51), (305, 121, 196, 50), (335, 119, 205, 46), (362, 126, 208, 42), (376, 145, 200, 30), (382, 165, 175, 5)]
# Mandíbula, igual: fila del labio, fila de abajo y medio ancho.
JAW = [(203, 240, 243, 4), (206, 235, 249, 12), (213, 233, 253, 18), (222, 232, 253.5, 23), (232, 228, 250, 28), (246, 219, 245, 35.5), (260, 210, 240, 42), (276, 199, 234, 47.5),
       (292, 186, 222, 50), (306, 180, 207, 47), (316, 188, 198, 30)]
UPPER_LIP = [(3, 193, 210), (12, 195, 211), (19, 201, 211), (23.5, 213, 210), (26, 227, 206.5), (31.5, 241, 201), (38, 254, 195.5)]
LOWER_LIP = [(3, 207, 233), (11, 209.5, 233), (17.5, 217, 231), (24, 231, 227), (31, 245, 219), (37.5, 258, 211)]


def head(p, step):
    x, y, z = p
    ax = np.abs(x)
    m = [ax, y, z]
    sx, row = y + SIDE_CY, FLOOR - z
    line = np.arange(186, 386, .5)

    def wedge(table, taper, blur):
        t = np.array(table)
        pick = lambda i: np.interp(sx, line, PchipInterpolator(t[:, 0], t[:, i])(np.clip(line, t[0, 0], t[-1, 0])))
        top, bot, w = pick(1), pick(2), pick(3)
        c, h = (top + bot) / 2, np.maximum((bot - top) / 2, 1)
        v = (row - c) / h
        w = w * (1 - taper * np.clip(v if taper > 0 else v, 0, 1)) if taper > 0 else w * (1 + taper * np.clip(-v, 0, 1))
        return solid(((ax / w) ** 2.3 + np.abs(v) ** 2.5 < 1) & (sx > t[0, 0]) & (sx < t[-1, 0]), step, blur)

    d = wedge(SKULL, -.16, 1.7)
    d = smin(d, chain(m, [C(9.5, 199, 180, 7), C(11, 210, 177.5, 7)]), 7)                              # aletas de la nariz
    d = smin(d, chain(m, [C(0, 203, 179, 4), C(0, 218, 173, 5), C(0, 232, 164, 6)]), 10)               # lomo del hocico
    # Ceño: una visera que baja hacia el medio, con el filo justo arriba del ojo.
    d = smin(d, chain(m, [C(7, 229, 167, 5), C(17, 233, 159, 7.5), C(30, 242, 149, 8.5), C(42, 257, 143, 7.5), C(47, 272, 145, 6)]), 9)
    d = smin(d, chain(m, [C(34, 236, 175, 3.5), C(43, 252, 175, 6), C(47, 272, 176, 7.5), C(46, 294, 180, 8)], 6), 14)   # pómulo
    d = smin(d, chain(m, [C(16, 203, 206, 4), C(22, 214, 205, 4.5), C(25, 230, 201, 4.5), C(33, 246, 193.5, 4.5), C(42, 262, 187, 5)], 4), 7)            # labio de arriba
    d = smin(d, ell(m, P(39, 285, 143), (15, 19, 16)), 10)                                             # base del cuerno
    for a, b, r in ((254, 136, 5), (276, 127.5, 6), (298, 122, 6.5), (322, 119, 6.5)):
        d = smin(d, ell(m, P(0, a, b), (r, r * 1.7, 4)), 7)
    jaw = wedge(JAW, .30, 1.7)
    jaw = smin(jaw, chain(m, [C(13, 207, 237, 4), C(22, 221, 235, 4.5), C(31, 238, 227, 4.5), C(39, 254, 217, 5)], 4), 6)   # labio de abajo
    jaw = smin(jaw, ell(m, P(41, 292, 200), (13, 24, 20)), 10)                                        # músculo de morder
    jaw = smin(jaw, ell(m, P(0, 211, 247), (12, 8, 6.5)), 7)                                          # mentón
    jaw = smax(jaw, -ell(m, P(0, 258, 218), (31, 46, 15)), 4)                                         # hueco de la boca
    tongue = smin(ell(m, P(0, 246, 232), (14, 28, 5.5)), ell(m, P(0, 227, 230), (10, 11, 4)), 6)
    tongue = smax(tongue, -chain(m, [C(0, 222, 225.5, 1.3), C(0, 262, 225.5, 1.6)]), 2)
    jaw = np.minimum(jaw, tongue)
    # Garganta: fondo de la boca, bien adentro.
    throat = ell(m, P(0, 318, 200), (44, 46, 44))
    cavity = ell(m, P(0, 262, 211), (33, 44, 14))
    d = smin(d, jaw, 4.5)
    d = smin(d, throat, 6)
    d = smax(d, -cavity, 4)
    cheek = chain(m, [C(43, 278, 183, 6), C(43, 283, 195, 5), C(43, 276, 207, 5)])
    d = smin(d, cheek, 7)
    # Fosas, ojos y arrugas.
    d = smax(d, -chain(m, [C(7.5, 190, 189, 2.6), C(11, 191.5, 184, 3.8), C(14, 194, 178, 2.6)]), 2.5)
    e = EYE
    ball = np.sqrt((ax - e[0]) ** 2 + (y - e[1]) ** 2 + (z - e[2]) ** 2)
    d = smax(d, -ell(m, (e[0] + 1, e[1] - 11, e[2] - 1), (14, 8, 8)), 5)
    d = smin(d, ball - (EYE_R + 2.2), 3)
    u = (ax - e[0]) / 11.0
    dz = z - e[2]
    gap = np.maximum(dz - (1.2 + 5.6 * u - 1.8 * u ** 2), (-5.4 + 2.2 * u + 3.4 * u ** 2) - dz)          # mirada de bronca
    gap = np.maximum(gap, np.abs(u) * 11 - 11)
    d = smax(d, -np.maximum(gap, y - e[1] - 2), 1.1)
    d = np.maximum(d, -(ball - (EYE_R + .15)))
    for pts, r in (([(20, 228, 176), (30, 233, 179), (41, 243, 177)], 1.2), ([(17, 222, 172), (26, 227, 183), (38, 238, 184)], 1.1), ([(7, 206, 172), (14, 214, 170), (18, 222, 173)], 1.0),
                   ([(24, 216, 193), (28, 228, 189), (36, 241, 185)], 1.0), ([(4, 224, 163), (6, 231, 155), (5, 240, 148)], 1.1), ([(13, 228, 150), (22, 236, 141), (30, 247, 136)], 1.1)):
        on = [(px, *snap(px, q, r0)) for px, q, r0 in pts]
        d = smax(d, -chain(m, [(*o, r) for o in on]), 1.8)
    # Cuello grueso con tendones, clavículas y arranque del pecho.
    neck = tube(p, fine([(0, *P(0, 322, 172)[1:], 43, 42), (0, *P(0, 352, 184)[1:], 51, 57), (0, *P(0, 384, 210)[1:], 66, 71), (0, *P(0, 402, 262)[1:], 96, 74), (0, *P(0, 416, 316)[1:], 118, 88)]))
    neck = smin(neck, chain(m, [C(38, 316, 196, 13), C(40, 332, 228, 12), C(20, 338, 268, 10)]), 10)
    neck = smin(neck, chain(m, [C(20, 296, 222, 7), C(24, 316, 246, 7), C(16, 330, 270, 6)]), 8)
    neck = smin(neck, chain(m, [C(9, 332, 281, 7), C(50, 342, 270, 6.5), C(92, 378, 258, 5)]), 10)
    neck = smin(neck, chain(m, [C(26, 362, 160, 24), C(74, 396, 192, 24), C(120, 432, 226, 20)], 8), 14)
    pec = ell(m, P(50, 366, 312), (56, 34, 38))
    neck = smin(neck, pec, 12)
    neck = neck + .9 * np.clip(np.sin((row + .35 * (sx - 300)) / 3.4) - .35, 0, 1) * np.clip((58 - ax) / 14, 0, 1) * np.clip((row - 215) / 14, 0, 1) * np.clip((286 - row) / 14, 0, 1) * (sx < 352)
    neck = smax(neck, garb.vest_dist(p, step) + 7 - 30 * np.clip((222 - row) / 22, 0, 1), 3)   # nada asoma a través del chaleco
    d = smin(d, smax(neck, zz(312) - z, 3), 9)
    return d - .35 * noise(p, 5, 3) * (sx > 255)


def snap(x, sx, row):
    """Lleva un punto de la cara a la superficie (aprox.): devuelve (y, z)."""
    t = np.array(SKULL)
    cols = np.linspace(190, 380, 300)
    f = lambda i: PchipInterpolator(t[:, 0], t[:, i])(cols)
    top, bot, w = f(1), f(2), f(3)
    c, h = (top + bot) / 2, np.maximum((bot - top) / 2, 1)
    v = (row - c) / h
    ww = w * (1 - .16 * np.clip(-v, 0, 1))
    ins = (abs(x) / ww) ** 2.3 + np.abs(v) ** 2.5 < 1
    y = cols[np.argmax(ins)] if ins.any() else sx
    return float(max(min(y, sx + 6), sx - 9) - SIDE_CY), float(FLOOR - row)


def hand_point(f, d, p):
    return WRIST + FWD * f + DOWN * d + PALM * p


def fingers():
    """Cuatro dedos y el pulgar: lista de (punto, radio), listos para clavarles la garra."""
    out = []
    for i, (f, base, lens, r) in enumerate([(23, 62, (27, 19, 13), 10.2), (8, 67, (30, 21, 14), 10.6), (-8, 65, (28, 20, 13), 10.2), (-22.5, 58, (22, 16, 11), 9.2)]):
        a = hand_point(f, base, 0)
        pts = [(a, r + 1.2)]
        for ln, an, k in zip(lens, (.10, .46, .86), (1.0, .95, .86)):
            a = a + unit(DOWN * np.cos(an + i * .06) + PALM * np.sin(an + i * .06) + FWD * (.17 - .11 * i)) * ln
            pts.append((a, r * k))
        out.append(pts)
    out.append([(hand_point(20, 16, 6), 14), (hand_point(38, 36, 14), 11.5), (hand_point(46, 56, 20), 10), (hand_point(46, 70, 25), 8.6)])
    return out


def arm(p, step):
    s, e, w = SHOULDER, ELBOW, WRIST
    at = lambda a, b, t, o=(0, 0, 0): tuple(np.array(a + (b - a) * t + np.array(o), float))
    ax_ = unit(e - s); fo = unit(w - e)
    d = ell(p, P(158, 441, 258), (45, 59, 57))                                                      # hombro, en tres haces
    low = at(s, e, .66)
    d = smin(d, spindle(p, P(160, 392, 232), at(s, e, .62, (6, -12, 0)), 31), 6)
    d = smin(d, spindle(p, P(168, 440, 214), at(s, e, .70, (18, 0, 0)), 36), 6)
    d = smin(d, spindle(p, P(160, 492, 232), at(s, e, .60, (8, 14, 0)), 31), 6)
    up = chain(p, [(*at(s, e, .15), 36), (*at(s, e, .6), 33), (*e, 30)])
    up = smin(up, spindle(p, at(s, e, .12, (-8, -26, 0)), at(s, e, 1.10, (-4, -20, 0)), 37), 7)           # bíceps
    up = smin(up, spindle(p, at(s, e, .10, (8, 30, 0)), at(s, e, 1.02, (8, 24, 0)), 33), 7)             # tríceps
    up = smin(up, spindle(p, at(s, e, .30, (26, 14, 0)), at(s, e, 1.0, (16, 12, 0)), 22), 6)
    d = smin(d, up, 4)
    f = chain(p, [(*e, 29), (*at(e, w, .3), 30), (*at(e, w, .65), 26), (*w, 22.5)])
    f = smin(f, spindle(p, at(s, e, .72, (20, -12, 0)), at(e, w, .92, (8, -4, 0)), 31), 7)                # antebrazo de afuera
    f = smin(f, spindle(p, at(e, w, -.14, (-18, -2, 0)), at(e, w, .86, (-8, 4, 0)), 29), 7)
    f = smin(f, spindle(p, at(e, w, -.05, (6, 24, -6)), at(e, w, .95, (4, 10, 0)), 24), 6)
    f = smin(f, ell(p, at(e, e, 0, (4, 29, 2)), (12, 10, 16)), 9)                                       # codo
    f = smin(f, chain(p, [(*at(e, w, .55, (-4, -21, 0)), 5), (*at(e, w, 1.0, (-3, -14, 0)), 4.5)]), 6)
    d = smin(d, f, 5)
    # Hebras del músculo, a lo largo.
    l1 = np.arctan2(p[0] - 170, p[1] + 10)
    d = d + 1.0 * np.clip(np.cos(l1 * 11 + 2.5 * noise(p, 40, 2)) - .55, 0, 1) * np.clip(1 - np.abs(p[2] - zz(296)) / 34, 0, 1)
    # Venas y escamas gruesas del hombro.
    crack = np.abs(noise(p, 15, 4)) + .35 * np.abs(noise(p, 8, 5))
    sh = np.clip(1.15 - np.sqrt(((p[1] + 14) / 62) ** 2 + ((p[2] - zz(262)) / 56) ** 2), 0, .35) / .35
    d = d + 1.5 * sh * np.clip(1 - crack / .10, 0, 1)
    # Mano
    rot = np.stack([FWD, PALM, DOWN], 1)
    d = smin(d, box(p, hand_point(0, 36, 1), (30, 14, 30), rot, 13.5), 12)
    d = smin(d, ell(p, hand_point(20, 32, 9), (17, 17, 22)), 8)
    d = smin(d, ell(p, hand_point(-18, 36, 7), (14, 14, 22)), 8)
    fs = None
    for i, pts in enumerate(fingers()):
        c = chain(p, [(*a, r) for a, r in pts], 2.0)
        for a, r in pts[1:3]:
            c = smin(c, ell(p, a - PALM * 2, (r * 1.04,) * 3), 2.5)                                  # nudillos
            c = smax(c, -(np.sqrt((np.sqrt(sum((p[k] - a[k]) ** 2 for k in range(3))) - r * 1.1) ** 2 + (sum((p[k] - a[k]) * DOWN[k] for k in range(3)) + 1) ** 2) - .9), 1.5)
        if i < 4:
            d = smin(d, chain(p, [(*(pts[0][0] - PALM * 7), 6.0), (*hand_point(14 - 9.5 * i, 14, -9), 3.5)]), 5)  # tendones
            d = smin(d, ell(p, pts[0][0] - PALM * 6, (9.5, 9.5, 10.5)), 5)
        fs = c if fs is None else np.minimum(fs, c)
    return smin(d, fs, 5)


YAW = np.radians(16.0)


def foot_local(p):
    q = [p[0] - ANKLE[0], p[1] - ANKLE[1], p[2]]
    c, s = np.cos(YAW), np.sin(YAW)
    return [q[0] * c + q[1] * s, -q[0] * s + q[1] * c, q[2]]


def foot_world(u, v, z):
    c, s = np.cos(YAW), np.sin(YAW)
    return np.array([ANKLE[0] + u * c - v * s, ANKLE[1] + u * s + v * c, z], float)


# Dedos del pie: (arranque, nudillo, punta, radio), en coordenadas del pie.
TOES = [((-10, -28, 36), (-22, -88, 33), (-26, -112, 20), 17.5), ((2, -30, 38), (6, -98, 35), (8, -124, 21), 18.5), ((14, -26, 35), (33, -84, 32), (42, -106, 19), 17.0)]
DEW = ((-20, 4, 46), (-33, -4, 38), (-38, -10, 31), 9.5)


def leg(p, step):
    d = chain(p, [C(78, 424, 590, 50), C(98, 424, 650, 46), (*KNEE, 45), C(106, 446, 738, 38), C(107, 470, 768, 30), (*ANKLE, 27.5)], 6)
    d = smin(d, ell(p, P(105, 402, 684), (30, 26, 32)), 9)                                              # rótula
    d = smin(d, chain(p, [C(106, 470, 726, 25), C(107, 498, 768, 14), C(107, 512, 792, 11)]), 8)          # tendón de atrás
    q = foot_local(p)
    f = chain(q, [(0, 0, 117, 27.5), (0, -2, 84, 28), (0, -8, 56, 29), (1, -22, 40, 27)], 5)
    f = smin(f, ell(q, (0, 21, 124), (17, 16, 19)), 9)                                                  # talón alto
    f = smin(f, chain(q, [(0, 2, 34, 27), (0, -4, 27, 27)]), 9)
    f = smin(f, ell(q, (3, -36, 28), (35, 34, 26)), 10)
    for a, b, c, r in TOES:
        t = chain(q, [(*a, r * .9), (*((np.array(a) + b) / 2 + [0, 0, 5]), r * .92), (*b, r), (*c, r * .82)], 3)
        s = np.clip(((q[0] - a[0]) * (b[0] - a[0]) + (q[1] - a[1]) * (b[1] - a[1])) / ((b[0] - a[0]) ** 2 + (b[1] - a[1]) ** 2), 0, 1.3)
        t = t + 1.7 * np.clip(np.sin(s * 30) - .3, 0, 1) * np.clip((q[2] - 34) / 8, 0, 1) * np.clip((s - .3) * 6, 0, 1)  # anillos de los dedos
        f = smin(f, t, 4)
        f = smin(f, chain(q, [((a[0] * .5), -8, 82, 6), (a[0] * .85, -34, 58, 6.5), (*(np.array(a) + [0, -22, 16]), 5)]), 7)  # tendones
    a, b, c, r = DEW
    f = smin(f, chain(q, [(*a, r * 1.2), (*b, r), (*c, r * .8)], 3), 4)
    d = smin(d, f, 8)
    row = FLOOR - p[2]
    d = d + 1.3 * np.clip(np.sin((row + .5 * p[1]) / 2.9) - .3, 0, 1) * np.clip(1 - np.abs(row - 792) / 22, 0, 1) * (p[1] < 40)
    d = smax(d, garb.pants_clean(p) + 7 - 400 * np.clip((row - 752) / 60, 0, 1), 3)                     # ni a través del pantalón
    d = smax(d, p[2] - zz(566), 2)
    return smax(d, 3.0 - p[2], 2.5)


def tail(p, step):
    q, u = tail_curve(5)
    best, si, rad = np.full(p[0].shape, 1e9, np.float32), np.zeros(p[0].shape, np.float32), np.zeros(p[0].shape, np.float32)
    off = [np.zeros(p[0].shape, np.float32) for _ in range(3)]
    for i in range(len(q) - 1):
        a, b = q[i, :3].astype(np.float32), q[i + 1, :3].astype(np.float32)
        ba = b - a
        r = [p[k] - a[k] for k in range(3)]
        t = np.clip((r[0] * ba[0] + r[1] * ba[1] + r[2] * ba[2]) / float(ba @ ba), 0, 1)
        o = [r[k] - t * ba[k] for k in range(3)]
        dist = np.sqrt(o[0] ** 2 + o[1] ** 2 + o[2] ** 2)
        R = q[i, 3] + (q[i + 1, 3] - q[i, 3]) * t
        k = dist - R < best
        best[k] = (dist - R)[k]; si[k] = (u[i] + t * (u[i + 1] - u[i]))[k]; rad[k] = R[k]
        for c in range(3): off[c][k] = o[c][k]
    # Panza con placas anchas: un surco cada tanto; a los costados, otra hilera corrida.
    fr = [tail_frame(s) for s in np.linspace(0, u[-1], 60)]
    grid_s = np.linspace(0, u[-1], 60)
    comp = lambda j: sum(np.interp(si, grid_s, np.array([f[j][k] for f in fr])).astype(np.float32) * off[k] for k in range(3)) / np.maximum(rad, 2)
    up, sd = comp(3), comp(2)
    band = lambda phase, L: np.exp(-(((si / L + phase) % 1 - .5) * L / 1.7) ** 2)
    L = np.interp(si, [0, u[-1] * .6, u[-1]], [44, 34, 16])
    belly = np.clip((-up - .30) / .12, 0, 1)
    flank = np.clip((-up + .28) / .12, 0, 1) * (1 - belly)
    d = best + 1.7 * belly * band(0, L) + 1.4 * flank * band(.37, L) + 1.6 * np.exp(-((up + .30) / .035) ** 2) * (rad > 9)
    return smax(d, -(p[1] - P(0, 470, 0)[1]), 3)


def build(which):
    if which == "head":
        x, y, z, info = grid((-150, -272, zz(334)), (150, 24, zz(108)), 1.15)
        p = [x, y, z]
        return {"head": mesh(head(p, info[1]), info)}
    if which == "arms":
        x, y, z, info = grid((92, -196, zz(640)), (312, 66, zz(194)), 1.35)
        a = mesh(arm([x, y, z], info[1]), info)
        return {"arm.L": a, "arm.R": mirrored(a)}
    if which == "legs":
        x, y, z, info = grid((38, -112, -2), (196, 88, zz(562)), 1.25)
        a = mesh(leg([x, y, z], info[1]), info)
        return {"leg.L": a, "leg.R": mirrored(a)}
    x, y, z, info = grid((-216, 10, 24), (60, 422, zz(412)), 1.7)
    return {"tail": mesh(tail([x, y, z], info[1]), info)}
