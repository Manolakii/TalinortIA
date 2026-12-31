"""Ropa de la Furia: chaleco roto con solapas, musculosa, cintos, pantalón rasgado, muñequeras y vendas."""
from base import *
from matplotlib_free import inside_distance

# Medio ancho del chaleco (de frente) y su adelante y atrás (de costado), por fila del dibujo.
HALF = [(120, 48), (140, 66), (160, 92), (178, 116), (195, 136), (215, 142), (245, 138), (290, 131), (330, 126), (365, 122), (390, 116), (415, 113), (440, 115), (465, 121),
        (490, 128), (515, 138), (540, 149), (575, 160), (640, 176)]
FRONT = [(120, 398), (140, 384), (160, 370), (178, 358), (195, 349), (215, 339), (245, 328), (275, 320), (300, 318), (330, 321), (365, 331), (390, 339), (415, 345), (440, 347), (465, 347),
         (490, 345), (515, 342), (540, 338), (575, 334), (640, 326)]
BACK = [(120, 424), (140, 448), (160, 474), (178, 494), (195, 509), (215, 522), (245, 534), (275, 541), (300, 543), (330, 542), (365, 536), (390, 531), (415, 527), (440, 528), (465, 534),
        (490, 540), (515, 546), (540, 552), (575, 560), (640, 574)]
# Borde de adelante del chaleco: X de adentro, de cada lado (casi espejado).
INNER = [(200, 57), (240, 55), (300, 51), (345, 50), (400, 54), (444, 56), (486, 69), (538, 111), (576, 152), (640, 190)]


def section(z):
    py = FLOOR - np.asarray(z, np.float32)
    return curve(HALF, py), curve(FRONT, py) - SIDE_CY, curve(BACK, py) - SIDE_CY


POW = .86


def folds(ang, py):
    k = np.clip((py - 440) / 150.0, 0, 1.1)
    return 6.5 * k * (.6 * np.cos(8 * ang + .6) + .35 * np.cos(13 * ang + 2.0)) + 1.4 * np.clip((py - 440) / 20, 0, 1) * np.cos(21 * ang) * (1 - .7 * k)


def ring_point(ang, z, off=0.0):
    w, yf, yb = section(z)
    yc, dep = (yf + yb) / 2, (yb - yf) / 2
    r = 1.0 + (folds(ang, FLOOR - np.asarray(z)) + off) / np.maximum((w + dep) / 2, 1)
    s, c = np.sin(ang), np.cos(ang)
    return np.stack(np.broadcast_arrays(w * r * np.sign(s) * np.abs(s) ** POW, yc + dep * r * np.sign(c) * np.abs(c) ** POW, z), -1).astype(float)


def back_angle(x, z):
    w = float(section(z)[0])
    return float(np.sign(x) * np.arcsin(min(abs(x) / w, .99) ** (1 / POW)))


def front_angle(x, z):
    w = section(z)[0]
    s = np.arcsin(np.clip(np.abs(x) / w, 0, .999) ** (1 / POW))
    return np.where(np.asarray(x) >= 0, np.pi - s, np.pi + s)


def hem(ang):
    """Ruedo rasgado: largo a los costados, con un arco atrás para la cola."""
    a = np.mod(ang, 2 * np.pi); side = np.minimum(a, 2 * np.pi - a)          # 0 = atrás, pi = adelante
    base = np.interp(side, [0, .16, .30, .42, .60, 1.0, 1.7, 2.3, np.pi], [462, 474, 500, 545, 574, 580, 596, 572, 560])
    rag = zigzag(a / (2 * np.pi), 5, 46) * np.interp(side, [0, .3, .5, np.pi], [5, 12, 30, 34])
    return base + rag - 8


def vest_field(p, step):
    x, y, z = p
    w, yf, yb = section(z[0, 0])
    yc, dep = (yf + yb) / 2, (yb - yf) / 2
    e = 1 / POW
    nx, ny = np.abs(x) / w, np.abs(y - yc) / dep
    rho = np.sqrt(nx ** (2 * e) + ny ** (2 * e)) ** POW
    ang = np.mod(np.arctan2(np.sign(x) * nx ** e, np.sign(y - yc) * ny ** e), 2 * np.pi)
    f = (rho - 1) * (w + dep) / 2 - folds(ang, FLOOR - z)
    body = np.clip((zz(250) - z) / 50, 0, 1) * np.clip((z - zz(425)) / 30, 0, 1)
    f = f - 1.8 * body * noise([x, y, z + .55 * np.abs(x)], (28, 28, 11), 5) - .5 * noise(p, 12, 9)
    return even(f, step), ang


def vest_dist(p, step):
    return vest_field(p, step)[0]


def pants_clean(p):
    """El pantalón sin arrugas: la pierna se queda siempre adentro."""
    m = [np.abs(p[0]), p[1], p[2]]
    hips = tube(p, fine([(0, *P(0, 437, 446)[1:], 99, 80), (0, *P(0, 436, 490)[1:], 102, 80), (0, *P(0, 434, 532)[1:], 94, 72)]))
    lg = tube(m, fine([(60, *P(0, 432, 535)[1:], 61, 70), (75, *P(0, 427, 590)[1:], 61, 65), (95, *P(0, 424, 640)[1:], 52, 62), (105, *P(0, 432, 690)[1:], 51, 62),
                       (107, *P(0, 449, 735)[1:], 49, 60), (107, *P(0, 464, 775)[1:], 47, 55), (107, *P(0, 470, 800)[1:], 46, 54)]))
    return smin(hips, lg, 9)


def shoulder_cap(p):
    """Hombrera rota: la tela sigue de largo sobre el hombro y termina en jirones."""
    ph, t = np.meshgrid(np.linspace(-1.42, 1.42, 120), np.linspace(0, 1, 60), indexing="ij")
    rag = zigzag(ph / 6.283 + .5, 17, 38)
    x = 96 + (30 + 52 * np.cos(ph) ** .9 - 15 * rag * (.45 + .55 * np.cos(ph))) * t
    row = np.interp(x, [90, 110, 130, 150, 180], [168, 176, 184.5, 190, 192]) - 5 * np.clip(t - .8, 0, 1) * 5 * np.cos(ph) * (1 - rag)
    y = P(0, 440, 0)[1] + np.sin(ph) * np.interp(x, [90, 130, 180], [60, 66, 63])
    z = FLOOR - row - (1 - np.cos(ph)) * 66
    q = np.stack([x, y, z], -1).reshape(-1, 3)
    return sheet(p, np.concatenate([q, q * [-1, 1, 1]]), 3.0, 14.0)


ARM_C = np.array(P(150, 440, 270))


def armhole(p, grow=0.0):
    q = [np.abs(p[0]), p[1], p[2]]
    a = np.arctan2(q[2] - ARM_C[2], q[1] - ARM_C[1])
    rag = 9 * zigzag(a / (2 * np.pi), 11, 26) - 4
    e = np.sqrt(((q[1] - ARM_C[1]) / 54) ** 2 + ((q[2] - ARM_C[2]) / 64) ** 2)
    return smax((e - 1) * 58 + rag * .8 - grow, 92 - q[0], 3)


def slab(p, poly, c, lo, hi, depth, r=1.8, sign=1):
    """Placa con forma de polígono (visto de frente) apoyada sobre el chaleco."""
    x, z = p[0][:, 0, :], p[2][:, 0, :]
    q = np.array([(sign * abs(a - FRONT_CX), FLOOR - b) for a, b in poly], float)
    d2 = inside_distance(x, z, q)[:, None, :]
    return smax(np.maximum(d2, p[1] - depth), np.maximum(lo - c, c - hi), r)


# Solapa (lado derecho del dibujo de frente, espejada): cuello ancho, muesca y punta, y sigue como vivo hasta el ruedo.
LAPEL = [(441, 150), (420, 150), (404, 172), (388, 200), (374, 222), (388, 226), (404, 225), (420, 232), (412, 243), (392, 252), (386, 268), (396, 276), (412, 283), (418, 296), (416, 306),
         (428, 322), (436, 345), (437, 372), (437, 400), (435, 440), (428, 474), (404, 516), (380, 550), (362, 570), (354, 578), (358, 564), (390, 530), (421, 484), (436, 444), (441, 402), (445, 345), (445, 300), (441, 240)]


def build_vest():
    x, y, z, info = grid((-196, -150, zz(622)), (196, 142, zz(100)), 1.7)
    p = [x, y, z]; st = info[1]
    c, ang = vest_field(p, st)
    out = {}
    hem_z = zz(hem(ang))
    row = FLOOR - z[0, 0]
    inner = curve(INNER, row)
    op = np.maximum(np.abs(x) - inner, y - 6)
    op = np.where(row < 205, np.maximum(np.hypot(x, y + 72) - 50, y + 16), op)
    # Cuello: un agujero redondo inclinado hacia adelante, por donde sale el cogote.
    n0, n1 = np.array(P(0, 338, 176)), np.array(P(0, 420, 232))
    neck = cone(p, n0 - (n1 - n0) * .9, n1, 54, 44)
    hole = armhole(p)
    shell = smax(np.abs(c + 2.6) - 2.6, hem_z - z, 1.2)
    shell = smax(shell, z - zz(128), 2)
    for cut in (op, hole, neck): shell = smax(shell, -cut, 1.4)
    shell = smin(shell, shoulder_cap(p), 5)
    out["vest"] = mesh(shell, info)
    # Forro gris que asoma en la sisa.
    trim = smax(np.abs(c + 1.0) - 4.4, smax(-hole, hole - 8 - 5 * noise(p, 11, 3), 1.2), 1.5)
    trim = smax(trim, hem_z + 60 - z, 1); trim = np.maximum(np.maximum(trim, -op), z - zz(232))
    out["trim"] = mesh(trim, info, 2)
    del trim
    lap = np.minimum(slab(p, LAPEL, c, -1.5, 6.2, -4, sign=1), slab(p, LAPEL, c, -1.5, 6.2, -4, sign=-1))
    lap = lap - .5 * noise(p, 7, 2)
    # La solapa se despega un poco en las puntas. Y el cuello, parado, rodea el cogote por atrás.
    u = np.linspace(0, 1, 90)
    A = np.array([(0.0, 0, 398, 121), (.30, 34, 392, 123), (.55, 51, 376, 131), (.78, 57, 356, 150), (1.0, 58, 342, 178)])
    B = np.array([(0.0, 0, 436, 154), (.30, 50, 431, 156), (.55, 82, 412, 165), (.78, 98, 384, 178), (1.0, 106, 360, 206)])
    a, b = PchipInterpolator(A[:, 0], A[:, 1:])(u), PchipInterpolator(B[:, 0], B[:, 1:])(u)
    t = np.linspace(0, 1, 34)[None, :, None]
    q = a[:, None] * (1 - t) + b[:, None] * t
    q[..., 2] -= 7 * np.sin(np.pi * t[..., 0]); q[..., 1] -= SIDE_CY; q[..., 2] = FLOOR - q[..., 2]
    q = q.reshape(-1, 3)
    col = sheet(p, np.concatenate([q, q * [-1, 1, 1]]), 3.8, 12.0) - .6 * noise(p, 8, 4)
    out["lapel"] = mesh(smin(lap, col, 5), info, 3)
    del lap, col
    mid = zz(421) + (y < 0) * 0 + np.clip(-(y) / 100, 0, 1) * -10
    belt = smax(np.abs(c - 3.4) - 3.4, np.abs(z - mid) - 12.5, 2)
    belt = smax(belt, -np.maximum(np.abs(x) - inner - 14, y), 2)
    loops = np.full(c.shape, 20.0, np.float32)
    for lx in (57, -57):
        loops = np.minimum(loops, smax(np.maximum(np.where(y > 10, np.abs(x - lx) - 7.5, 20), np.abs(z - mid) - 17), np.maximum(1 - c, c - 10), 2))
    for sg in (1, -1):
        loops = np.minimum(loops, smax(np.maximum(np.where(x * sg > 0, np.abs(y - 4) - 7.5, 20), np.abs(z - mid) - 17), np.maximum(1 - c, c - 10), 2))
    out["belt_vest"] = mesh(np.minimum(belt, loops), info, 0)
    return out


def build_under():
    x, y, z, info = grid((-172, -146, zz(806)), (172, 96, zz(258)), 1.6)
    p = [x, y, z]; ax = np.abs(x); m = [ax, y, z]
    out = {}
    # Musculosa gris: solo se ve adelante, por la abertura.
    torso = tube(p, fine([(0, *P(0, 420, 262)[1:], 108, 84), (0, *P(0, 424, 300)[1:], 116, 97), (0, *P(0, 428, 350)[1:], 110, 93), (0, *P(0, 434, 400)[1:], 101, 85), (0, *P(0, 438, 470)[1:], 102, 83)]))
    pec = smin(ell(m, P(48, 360, 312), (52, 33, 34)), ell(m, P(44, 370, 380), (40, 24, 60)), 14)
    torso = smin(torso, pec, 14)
    drape = 2.0 * np.sin((z + .5 * x + 8 * noise(p, 44, 1)) / 8.0) * np.clip((zz(316) - z) / 50, 0, 1)
    shirt = torso - drape * np.clip(1 - ax / 110, 0, 1) - 1.0 * noise(p, (14, 14, 22), 4)
    a = np.arctan2(x, -(y + 20))
    neckline = zz(296 - 26 * (ax / 60) ** 1.8 + 6 * zigzag(a / 6.283 + .5, 8, 34))
    shirt = smax(shirt, np.where(y < 0, z - neckline, z - zz(280)), 1.3)
    shirt = smax(shirt, vest_dist(p, info[1]) + 6, 2)
    shirt = smax(shirt, zz(458) - z, 1)
    out["shirt"] = mesh(shirt, info)
    # Pantalón
    clean = pants_clean(p)
    calf = np.clip((zz(690) - z) / 40, 0, 1)
    pants = clean - 2.4 * calf * np.sin((z + .6 * y * np.sign(x) + 7 * noise(p, 26, 3)) / 6.0) - 1.9 * (1 - calf) * noise([x, y, z + .7 * ax], (18, 18, 9), 6)
    pants = pants - 2.0 * np.clip(1 - np.abs(z - zz(716)) / 18, 0, 1) * np.sin((z + .8 * y) / 4.2)
    pants = pants - 2.4 * np.clip(1 - np.abs(z - zz(540)) / 34, 0, 1) * np.clip(1 - ax / 80, 0, 1) * np.sin((z - .9 * ax) / 6.5)
    la = np.arctan2(ax - 107, y - 2) * np.sign(x)
    low = zz(764 + 27 * zigzag(la / 6.283 + .5, 6, 15) + 5 * (y > 0))
    pants = smax(smax(pants, low - z, 1.5), z - zz(452), 2)
    # Agujeros de las rodillas y tajo del muslo: se ve la pierna de abajo.
    hole = np.array([(361, 657), (374, 662), (383, 672), (391, 649), (397, 667), (405, 665), (413, 684), (407, 696), (395, 704), (379, 708), (367, 698)])
    h2 = np.array([(362, 573), (385, 572), (407, 584), (391, 586), (372, 583)])
    xi, zi = x[:, 0, :], z[:, 0, :]
    for poly, front in ((hole, 0), (h2, 0)):
        q = np.stack([-(poly[:, 0] - FRONT_CX), FLOOR - poly[:, 1]], 1)
        d2 = inside_distance(np.abs(xi), zi, q)[:, None, :]
        pants = smax(pants, -np.maximum(np.maximum(d2, y + 40), -clean - 14), 1.5)
    inside = np.maximum(-(clean + 5.5), z - zz(735))           # hueco en la botamanga
    out["pants"] = mesh(smax(pants, -np.maximum(clean + 5.5, z - zz(745)), 1.2), info)
    waist = tube(p, [(0, *P(0, 437, 440)[1:], 102, 83.5), (0, *P(0, 437, 486)[1:], 104, 83.5)])
    belt = smax(np.abs(waist) - 3.4, np.abs(z - zz(462)) - 13.5, 2)
    keeper = smax(np.maximum(np.abs(np.abs(x) - 42) - 6, y), np.maximum(np.maximum(1 - waist, waist - 9), np.abs(z - zz(462)) - 16.5), 1.6)
    out["belt_pants"] = mesh(np.minimum(belt, keeper), info, 0)
    bx, bz = x - 0, z - zz(462.5)
    outer = np.sqrt(np.maximum(np.abs(bx) - 15, 0) ** 2 + np.maximum(np.abs(bz) - 11, 0) ** 2) - 6
    frame = smax(np.abs(outer + 2.8) - 3.0, np.maximum(np.maximum(1 - waist, waist - 9.5), y), 1.8)
    prong = smax(np.maximum(np.abs(bz) - 2.8, np.abs(bx + 4) - 14), np.maximum(np.maximum(3 - waist, waist - 10), y), 1.6)
    out["metal"] = mesh(np.minimum(frame, prong), info, 0)
    return out


CUFF_AX = unit(unit(WRIST - ELBOW) * .65 + DOWN * .35)
CUFF_C = WRIST - CUFF_AX * 6
CUFF_R = 32.0


def build_gear():
    x, y, z, info = grid((176, -160, zz(560)), (300, 0, zz(416)), 1.15)
    p = [x, y, z]
    q = [p[i] - CUFF_C[i] for i in range(3)]
    s = sum(q[i] * CUFF_AX[i] for i in range(3)).astype(np.float32)
    rad = np.sqrt(np.maximum(sum(v ** 2 for v in q) - s ** 2, 0)).astype(np.float32)
    band = lambda r, th, h, off, k=1.2: np.sqrt(np.maximum(np.abs(rad - r) - th + k, 0) ** 2 + np.maximum(np.abs(s - off) - h + k, 0) ** 2) + np.minimum(np.maximum(np.abs(rad - r) - th, np.abs(s - off) - h) + k, 0) - k
    cuff = np.minimum(band(CUFF_R - 2, 4, 15, 0), np.minimum(band(CUFF_R - 1.2, 4.8, 2.6, -13), band(CUFF_R - 1.2, 4.8, 2.6, 13)))
    cuff = np.minimum(cuff, band(CUFF_R - 5, 3.2, 5, -19))
    out = {"cuff.L": mesh(cuff, info)}
    # Venda: capas inclinadas de la muñeca al arranque de los dedos.
    import body
    base = body.arm(p, info[1])
    d = sum((p[i] - WRIST[i]) * DOWN[i] for i in range(3))
    f = sum((p[i] - WRIST[i]) * FWD[i] for i in range(3))
    tilt = d + .36 * f + 2.5 * noise(p, 26, 2)
    cross = ((d - .55 * f) / 24.0) % 1.0
    w = base - 1.8 - 2.2 * ((tilt / 12.5) % 1.0) - 1.2 * np.clip(cross * 3 - 2, 0, 1)
    edge = 1.8 * noise(p, 8, 5)
    thumb = chain(p, [(*a, r + 5) for a, r in body.fingers()[4][1:]])
    out["wrap.L"] = mesh(smax(np.maximum(w, np.maximum(-4 - d, d + .22 * f - 41 + edge)), -thumb, 2), info, 1)
    return {**out, "cuff.R": mirrored(out["cuff.L"]), "wrap.R": mirrored(out["wrap.L"])}


def build(which):
    return {"vest": build_vest, "under": build_under, "gear": build_gear}[which]()
