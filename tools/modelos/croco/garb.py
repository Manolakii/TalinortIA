"""La ropa del Croco: sombrero, pañuelo, poncho, campera, pantalón con chaparreras, botas abiertas y guantes sin dedos."""
from base import *
import body


# ---------------------------------------------------------------- sombrero
def crown_ring(a, row):
    """Punto de la copa. Ángulo 0 = adelante, crece hacia la izquierda del Croco."""
    f = curve([(62, 452), (66, 442), (72, 436), (82, 432.5), (100, 427), (112, 422.5), (126, 419)], row); b = curve([(62, 486), (66, 506), (72, 518), (82, 525), (100, 531), (112, 534), (126, 537)], row)
    w = curve([(62, 22), (66, 33), (72, 39), (82, 42.5), (100, 47.5), (112, 51), (126, 54)], row); m, h = (f + b) / 2 - CX, (b - f) / 2; n = 2.2
    c, s = np.cos(a), np.sin(a); k = (np.abs(c) ** n + np.abs(s) ** n) ** (-1 / n)
    return np.stack(np.broadcast_arrays(w * k * s, m - h * k * c, zz(row)), -1)


def crown():
    x, y, z, info = grid((-62, 412 - CX, zz(134)), (62, 544 - CX, zz(52)), 1.3)
    p = (x, y, z); row = np.clip(FLOOR - z, 62, 126); rng_ = crown_ring(np.array([0.0, np.pi, np.pi / 2]), 62)
    f = curve([(62, 452), (66, 442), (72, 436), (82, 432.5), (100, 427), (112, 422.5), (126, 419)], row) - CX; b = curve([(62, 486), (66, 506), (72, 518), (82, 525), (100, 531), (112, 534), (126, 537)], row) - CX
    w = curve([(62, 22), (66, 33), (72, 39), (82, 42.5), (100, 47.5), (112, 51), (126, 54)], row)
    m, h = (f + b) / 2, (b - f) / 2; d = ((np.abs(x / w) ** 2.2 + np.abs((y - m) / h) ** 2.2) ** (1 / 2.2) - 1) * np.minimum(w, h)
    d = even(np.maximum(d, z - zz(61.5)), info[1])
    d = smax(d, -ell(p, P(0, 474, 57), (17, 50, 13.5)), 7)                                              # hendidura de arriba
    d = smax(d, -ell((np.abs(x), y, z), P(49, 452, 78), (12, 20, 13)), 8)                             # pellizcos de adelante
    d = smax(d, -ell((np.abs(x), y, z), P(53, 500, 82), (9, 17, 10)), 7)
    d = d + 1.3 * noise(p, (26, 26, 20), 5)
    d = np.maximum(d, zz(130) - z)
    return mesh(nd.gaussian_filter(d, .8), info, 1)


def brim():
    """Ala: sube a los costados y cae adelante y atrás."""
    a = np.linspace(0, 2 * np.pi, 72, endpoint=False); g = []; mids = []
    c, s = np.cos(a), np.sin(a)
    r0 = crown_ring(a, 120.0) * [1, 1, 0] * .97; r0[:, 2] = zz(119 + 1.5 * np.maximum(c, 0) + 7 * np.maximum(-c, 0) - 1.0 * s ** 2)
    fy, by = 366 - CX, 588 - CX
    edge = np.stack([105 * s * (1 + .03 * np.sin(3 * a)), (fy + by) / 2 - (by - fy) / 2 * c, zz(103 + np.where(c > 0, 36, 47) * np.abs(c) ** 1.55 + 1.2 * np.sin(5 * a + 1))], 1)
    for u in np.linspace(0, 1, 9):
        q = r0 * (1 - u) + edge * u
        sag = np.sin(np.pi * u) * (9 + 9 * s ** 2) + 3 * np.sin(np.pi * u) * np.abs(c) ** 4          # se curva como un plato antes de levantarse
        q[:, 2] -= sag; g.append(q)
    top = np.array(g); v, f, n, q = surface(top, True, 4.6, None, None)
    # Afuera es arriba: se corrige mirando el promedio.
    if n[:72, 2].mean() < 0: v, f, n, q = surface(top[::-1], True, 4.6, None, None)
    return v, f, n, q


def band():
    a = np.linspace(0, 2 * np.pi, 56, endpoint=False); row = 112.5 + 1.5 * np.cos(a) - 7.5 * np.minimum(np.cos(a), 0) * 1.0
    p = np.array([crown_ring(np.array(t), float(r)) for t, r in zip(a, row)]); c = p.mean(0); nr = (p - c) * [1, 1, 0]
    return strap(p + unit_rows(nr) * .4, 13.5, 2.6, nr)


def unit_rows(a): return a / (np.linalg.norm(a, axis=1, keepdims=True) + 1e-9)


# ---------------------------------------------------------------- pañuelo
def kerchief():
    """Bandana enrollada al cuello, con el pico adelante."""
    t_ = np.linspace(0, 2 * np.pi, 84, endpoint=False); a = t_ - .62 * np.sin(t_); c, s = np.cos(a), np.sin(a); fr = np.clip(c, 0, 1)
    front = np.abs((a + np.pi) % (2 * np.pi) - np.pi)                    # ángulo desde adelante
    top_r = np.interp(front, [0, .6, 1.1, 1.7, 2.4, np.pi], [250, 243, 229, 212, 198, 193]); bot_r = np.interp(front, [0, .2, .55, .93, 1.2, 1.6, 2.4, np.pi], [327, 314, 296, 274, 257, 238, 222, 217])
    g = []
    for u in np.linspace(0, 1, 15):
        row = top_r + (bot_r - top_r) * u; w = np.interp(row, [193, 215, 240, 270, 326], [65, 76, 84, 88, 84]); y0 = np.interp(front, [0, .6, 1.2, 2, np.pi], [441, 446, 468, 520, 572]); 
        fy = np.interp(row, [193, 225, 250, 275, 300, 326], [452, 447, 435, 416, 402, 399]) - CX; by = np.interp(row, [193, 217, 240], [570, 580, 586]) - CX
        m, h = (fy + by) / 2, (by - fy) / 2
        fold = 6.5 * np.sin(np.pi * u) ** .7 + 3.2 * np.sin(u * 4.0 * 2 * np.pi + .5 * np.sin(3 * a)) * (.4 + .6 * fr) * np.clip(4 * u, 0, 1) * np.clip(4 * (1 - u), 0, 1)
        g.append(np.stack([(w + fold) * s, m - (h + fold) * c, zz(row)], 1))
    g = np.array(g); inn = np.stack([np.zeros(15), np.full(15, 505 - CX), g[:, :, 2].mean(1)], 1)
    return surface(g, True, 4.0, None, inn)


def knot():
    K = np.array(P(58, 566, 207)); parts = [ball(K, (9, 8, 9), 14, 9)]
    for tip, wd in ((P(104, 606, 189), 12.5), (P(110, 614, 224), 11.5), (P(86, 600, 212), 6)):
        t = np.array(tip); mid = (K + t) / 2 + [2, 2, 5 if tip[2] > K[2] - 5 else -2]
        parts.append(spike([K, K * .7 + mid * .3 + [0, 0, 1], mid, t], [3.5, wd * .75, wd, wd * .72, .4], 8, .26, (0, .25, 1), 10, ridge=.12))
    return join(parts)


def kerchief_tip():
    """El otro pico del pañuelo, que asoma debajo del poncho."""
    u = np.linspace(-1, 1, 13); g = []
    for t in np.linspace(0, 1, 10):
        row = 322 + 84 * t; w = np.interp(t, [0, .3, .55, .8, 1], [42, 37, 26, 11, .6]) * (1 + .10 * np.sin(t * 19)); x = 6 + u * w
        wd, f, b = section_at(row); y = f - 5.0 - 2.4 * np.cos(u * 5 + t * 3) * (1 - t) + 9 * (np.abs(x) / 60) ** 2
        g.append(np.stack([x, y, np.full(13, float(zz(row)))], 1))
    return surface(np.array(g), False, 2.2, None, np.stack([np.zeros(10), np.full(10, 0.0), np.array(g)[:, 0, 2]], 1))


def section_at(row): return tuple(float(v) for v in body.section(np.array(zz(row))))


# ---------------------------------------------------------------- campera
def sleeve_d(p, sg_all=True, off=0.0):
    a = (np.abs(p[0]), p[1], p[2]) if sg_all else p
    S, E = np.array(SHOULDER), np.array(ELBOW); L = lambda t: S + (E - S) * t
    return limb(a, [(*(L(0) + [-16, 0, 6]), 33 + off, 45 + off), (*(L(.2) + [2, 0, 0]), 36 + off, 46 + off), (*L(.6), 34 + off, 40 + off), (*(L(1.0)), 34 + off, 38 + off)], 9, 2.2)


def jacket_d(p, off=0.0):
    x, y, z = p; d = torso(p, 7 + off)
    d = smax(d, z - (zz(232) - .42 * np.maximum(np.abs(x) - 55, 0) + off), 10)
    return smin(d, sleeve_d(p, True, off), 14)


def torso(p, off): return body.torso_d(p, off, 2.5)


def jacket():
    x, y, z, info = grid((-214, 404 - CX, zz(474)), (214, 624 - CX, zz(222)), 1.7)
    p = (x, y, z); row = FLOOR - z; ax = np.abs(x)
    d = jacket_d(p)
    S, E = np.array(SHOULDER), np.array(ELBOW); ar = unit(E - S); t = (ax - S[0]) * ar[0] + (y - S[1]) * ar[1] + (z - S[2]) * ar[2]
    arm_side = np.clip((ax - 112 - .22 * (row - 300)) / 10, 0, 1)
    # Arrugas: a lo largo del codo y en la espalda; costura del hombro.
    # Lo que queda bien tapado por el poncho no hace falta: así nunca lo atraviesa.
    wb = np.clip(.5 + (y - 16) / 40, 0, 1); hid = np.interp(x, *np.array(HEM_F).T) * (1 - wb) + np.interp(x, *np.array(HEM_B).T) * wb - 42; d = smax(d, z - zz(hid), 2)
    d = d + 2.6 * noise(p, (30, 34, 15), 3) * arm_side + 1.6 * noise(p, (34, 34, 26), 8) * (1 - arm_side)
    d = d + 2.4 * np.clip(1 - np.abs(np.abs(t - 6 + .1 * (y - 30)) ) / 2.2, 0, 1) * (ax > 90) * (z < zz(262))
    # Ruedo con pretina, solapas y bolsillos.
    d = d - 1.8 * np.clip((row - 443) / 2, 0, 1) * (1 - arm_side) + 1.6 * np.clip(1 - np.abs(row - 442) / 1.8, 0, 1) * (1 - arm_side)
    el, er = -(512 - np.interp(row, [300, 340, 460], [490, 476, 462])), np.interp(row, [300, 350, 465], [545, 553, 568]) - CX
    fr = y < -20
    edge = np.where(x < 0, el - x, x - er)                               # cuánto adentro de cada delantera
    d = d - 1.5 * np.clip((13 - edge) / 2, 0, 1) * fr * (edge > 0) + 1.5 * np.clip(1 - np.abs(edge - 14) / 1.6, 0, 1) * fr
    for sx in (-1, 1):
        q = [x * sx, row]; d = d - 1.8 * fr * (np.abs((q[0] - 76) * .74 + (q[1] - 412) * .67) < 4.2) * (np.abs(-(q[0] - 76) * .67 + (q[1] - 412) * .74) < 19) * (z < zz(385))
    pk = fr * (np.abs(ax - 66) < 27) * (np.abs(row - 341 - .008 * (ax - 66) ** 2 * -1 - 4) < 5); d = d - 1.6 * pk
    inner = torso(p, 1.5); d = smax(d, -np.where(row > 300, inner, 99), 1.0)
    d = smax(d, np.where(fr, -np.minimum(edge, 60), -60.0), 1.5)
    hem = zz(np.interp(y + CX, [420, 445, 520, 600], [469, 467, 456, 462])); d = smax(d, hem - z, 1.2) if True else d
    d = smax(d, np.where(ax > 118, t - 1.02 * np.linalg.norm(E - S), -99), 2)
    return mesh(d, info, 1)


def cuff(sg):
    """Manga arremangada: dos vueltas."""
    S, E, W = np.array(SHOULDER), np.array(ELBOW), np.array(WRIST)
    x, y, z, info = grid((104, 486 - CX, zz(470)), (226, 616 - CX, zz(372)), 1.4)
    p = (x, y, z); T = unit(unit(E - S) + unit(W - E)); X_ = unit(np.cross(T, [0, 1.0, 0])); Y_ = np.cross(T, X_); O = E + T * 10
    u, v, w = local(p, O, X_, Y_, T); r = np.hypot(u / 1.0, v / 1.12); an = np.arctan2(v, u)
    tilt = w + 4 * np.cos(an + .6)
    prof = np.interp(tilt, [-28, -22, -8, -4, 0, 14, 22, 26], [36, 39.5, 40.5, 38.5, 40.5, 41.5, 39, 36])
    d = np.maximum(r - prof - 1.5 * noise(p, (20, 20, 9), 7), np.abs(tilt + 1) - 25)
    d = smax(d, -np.maximum(r - 32, -(tilt - 6)), 2)
    d = d + 1.3 * np.clip(1 - np.abs(tilt + 3 + 3 * np.sin(an * 2 + 1)) / 1.8, 0, 1)
    m = mesh(nd.gaussian_filter(d, .6), info, 1)
    return m if sg > 0 else mirrored(m)


# ---------------------------------------------------------------- poncho
HEM_F = [(-150, 268), (-137, 274), (-112, 283), (-82, 299), (-52, 320), (-22, 334), (8, 345), (48, 360), (88, 370), (128, 378), (168, 387), (200, 396), (212, 402)]     # X -> fila, de frente
HEM_B = [(-150, 268), (-138, 276), (-108, 297), (-68, 320), (-28, 352), (12, 371), (52, 391), (92, 400), (132, 402), (172, 400), (212, 404)]                          # X -> fila, de espalda
AXIS = (10.0, 528 - CX)


def poncho_field():
    x, y, z, info = grid((-232, 390 - CX, zz(420)), (250, 668 - CX, zz(200)), 3.0)
    p = (x, y, z); d = jacket_d(p, 6.0)
    d = smin(d, limb(p, [(*P(0, 515, 200), 62, 56), (*P(0, 520, 232), 82, 74), (*P(0, 522, 262), 104, 82)], 8), 10)
    d = smin(d, ell(p, P(0, 448, 296), (62, 23, 40)), 14)
    E = np.array(ELBOW); d = smin(d, limb(p, [(*(E + [-8, 0, 34]), 38, 42), (*(E + [2, 0, 0]), 44, 48), (*(E + [8, 0, -20]), 44, 48)], 6), 8)
    return d, info


def poncho_grid(na=112, nt=30):
    d, info = poncho_field(); a = np.linspace(0, 2 * np.pi, na, endpoint=False); dirs = np.stack([np.sin(a), -np.cos(a), 0 * a], 1)
    rows = np.arange(212, 416, 2.0); R = np.zeros((len(rows), na))
    for i, r in enumerate(rows):
        o = np.array([*AXIS, float(zz(r))]); q = reach(d, info, o, dirs, 230); R[i] = np.linalg.norm(q - o, axis=1)
    R = np.maximum.accumulate(R, 0)                                     # la tela cuelga de lo más ancho
    R = nd.maximum_filter1d(R, 7, axis=1, mode="wrap"); R = nd.gaussian_filter(R, (2.0, 2.4), mode=("nearest", "wrap"))
    # Por ángulo: dónde termina (el ruedo se lee de los dibujos de frente y de espalda) y dónde empieza.
    front = np.abs((a + np.pi) % (2 * np.pi) - np.pi); start = np.interp(front, [0, .7, 1.4, 2.2, np.pi], [284, 262, 243, 226, 218]); hem = np.zeros(na)
    for j in range(na):
        X = AXIS[0] + R[:, j] * dirs[j, 0]; w = np.clip(.5 - dirs[j, 1] * 1.6, 0, 1); w = w * w * (3 - 2 * w)
        h = np.interp(X, *np.array(HEM_F).T) * w + np.interp(X, *np.array(HEM_B).T) * (1 - w); k = np.argmax(rows >= h); hem[j] = np.interp(0, [(rows - h)[max(k - 1, 0)], (rows - h)[k]], [rows[max(k - 1, 0)], rows[k]])
    hem = nd.gaussian_filter1d(hem, 1.4, mode="wrap"); g = np.zeros((nt, na, 3)); dist = np.zeros((nt, na))
    for j in range(na):
        rr = np.linspace(start[j], hem[j], 80); r = np.interp(rr, rows, R[:, j]); z = zz(rr); s = np.concatenate([[0], np.cumsum(np.hypot(np.diff(r), np.diff(z)))])
        t = np.linspace(0, s[-1], nt); r, z = np.interp(t, s, r), np.interp(t, s, z); dist[:, j] = s[-1] - t
        g[:, j] = np.array([*AXIS, 0]) + dirs[j] * r[:, None]; g[:, j, 2] = z
    g = nd.gaussian_filter1d(g, 1.3, axis=1, mode="wrap"); dist = np.linspace(1, 0, nt)[:, None] * nd.gaussian_filter1d(dist[0], 3, mode="wrap")[None]
    # Pliegues: arrancan del hombro izquierdo y se abren; vueltas en el cuello.
    n = np.stack([np.sin(a), -np.cos(a), 0 * a], 1)[None]; al = (a - 1.9 + np.pi) % (2 * np.pi) - np.pi; u = np.linspace(0, 1, nt)[:, None]
    fold = 9.0 * u ** 1.1 * (np.clip(.5 + .5 * np.sin(al * 9.5 + 1.1 * np.sin(al * 3) + 1.2 * u), 0, 1) ** 1.5 + .45 * np.clip(np.sin(al * 17 + 2.0 - u), 0, 1)) - 2 * u
    neck_ = 4.2 * np.sin(np.clip((1 - u) * 1.0, 0, 1) * 0 + u * 4.2 * 2 * np.pi - .8 * np.cos(a[None] * 2)) * np.clip(1 - u / .5, 0, 1)
    g += n * (fold + neck_)[..., None]; g[..., 2] += neck_ * .5
    return a, g, dist


def poncho():
    a, g, dist = poncho_grid(); nt, na = g.shape[:2]
    q = np.stack([np.broadcast_to(a[None], dist.shape), dist], -1)
    outer = surface(g, True, 0, q, np.stack([np.full(nt, AXIS[0]), np.full(nt, AXIS[1]), g[..., 2].mean(1)], 1))
    k = nt - 9; inn = np.stack([np.full(9, AXIS[0]), np.full(9, AXIS[1]), g[k:, :, 2].mean(1)], 1); low = surface(g[k:], True, 3.4, q[k:], inn)
    m = (nt - k) * na; tri = low[1]; keep = (tri >= m).all(1) ; used = np.unique(tri[keep]); re_ = np.full(len(low[0]), -1); re_[used] = np.arange(len(used))
    lining = (low[0][used], re_[tri[keep]].astype(np.int32), low[2][used], low[3][used])
    return join([outer, lining])


def fringe():
    a, g, _ = poncho_grid(); rg = rnd(5); hem = np.concatenate([g[-1], g[-1][:1]]); up = np.concatenate([g[-4], g[-4][:1]]); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(hem, axis=0), axis=1))]); parts = []
    t = np.arange(2, s[-1] - 2, 9.4); t = t + rg.uniform(-1.6, 1.6, len(t))
    at = lambda arr, x: np.array([np.interp(x, s, arr[:, i]) for i in range(3)])
    for x in t:
        b, u = at(hem, x), at(up, x); d = unit(unit(b - u) * .75 + [0, 0, -.7]); e = unit(at(hem, min(x + 2, s[-1])) - at(hem, max(x - 2, 0))); L = rg.uniform(11, 20)
        tip = b + d * L + e * rg.uniform(-4, 4); parts.append(spike([b - d * 4, b + d * L * .5 + e * rg.uniform(-2, 2), tip], [3.3, 3.0, 1.9, .3], 5, .45, e, 4))
    return join(parts)


def strip():
    """El paño que cuelga atrás, del lado izquierdo."""
    nu, nv = 26, 16; u = np.linspace(0, 1, nu); g = []; uv = []
    top = spline([P(88, 594, 366), P(128, 596, 362), P(166, 584, 360), P(188, 562, 364)], each=nu)[:, :3]; bot = spline([P(116, 652, 520), P(134, 658, 548), P(150, 654, 560), P(172, 640, 530)], each=nu)[:, :3]
    rag = 40 * zigzag(u, 11, 9) - 16
    for t in np.linspace(0, 1, nv):
        q = top * (1 - t) + bot * t; q[:, 1] += 8 * np.sin(np.pi * t) + 4.5 * np.sin(u * 4.4 * np.pi + 1) * (.35 + .65 * t); q[:, 0] += 3 * np.cos(u * 4.4 * np.pi) * t; q[:, 2] -= rag * t ** 2
        g.append(q); uv.append(np.stack([u * 60, np.linalg.norm(bot + np.stack([0 * u, 0 * u, -rag], 1) - q, axis=1)], 1))
    g = np.array(g); inn = np.stack([np.full(nv, 60.0), np.full(nv, 40.0), g[:, :, 2].mean(1)], 1)
    return surface(g, False, 2.6, np.array(uv), inn)


# ---------------------------------------------------------------- pantalón y chaparreras
LEG = [(*P(56, 505, 560), 56, 80), (*P(63, 499, 620), 49, 64), (*P(70, 498, 670), 43.5, 52), (*P(79, 500, 715), 40.5, 47), (*P(85, 510, 744), 38, 42), (*P(89, 518, 768), 32, 35), (*P(93, 520, 800), 24, 27)]


def leg_d(p):
    x, y, z = p; row = FLOOR - z; a = (np.abs(x), y, z)
    hip = torso(p, np.interp(row, [500, 540, 590], [-1, 2, 3])); hip = np.maximum(hip, z - zz(497)); hip = smax(hip, (zz(596) - z) * .9, 8)
    lg = limb(a, LEG, 9, 2.15)
    return smin(hip, lg, 8)


def chap_edge(ax, row, back):
    """Positivo donde hay chaparrera (cuero); 0 en el borde."""
    f = np.interp(row, [500, 545, 562, 580, 600, 615, 626, 634, 640], [40, 50, 63, 67, 64, 56, 42, 14, -8]); b = np.interp(row, [500, 540, 590, 625, 650, 690, 712, 745, 790], [74, 82, 84, 66, 30, 6, -10, -10, -10])
    return ax - np.where(back, b, f)


def pants():
    x, y, z, info = grid((-128, 424 - CX, zz(806)), (128, 600 - CX, zz(488)), 1.8)
    p = (x, y, z); ax, row = np.abs(x), FLOOR - z; d = leg_d(p)
    back = y > np.interp(row, [500, 700, 800], [505, 505, 520]) - CX
    # La parte de atrás de la rodilla queda sin cuero (se ve el pantalón oscuro).
    e = np.where(back, np.minimum(chap_edge(ax, row, back), (np.hypot((ax - 82) / 27, (row - 756) / 58) - 1) * 14), chap_edge(ax, row, back))
    e = np.minimum(e, (row - 524) * .8)
    d = d - 4.2 * np.clip(e / 2.2 + .5, 0, 1) - 1.4 * np.clip(1 - np.abs(e - 5) / 2.2, 0, 1)
    seam = np.clip(1 - np.abs(y - (np.interp(row, [500, 700, 800], [508, 506, 522]) - CX)) / 1.7, 0, 1) * (ax > np.interp(row, [500, 800], [56, 90])); d = d + 1.7 * seam
    # Arrugas en la rodilla y al entrar en la bota; tironeo en la entrepierna.
    kn = np.clip((row - 690) / 30, 0, 1); w = row + .30 * (ax - 80) * np.where(back, -1, 1) + 11 * noise(p, (44, 44, 44), 6)
    d = d - 2.6 * kn * np.clip(np.sin(w / 23 * 2 * np.pi) - .1, 0, 1) * np.clip(.65 + noise(p, (30, 30, 30), 14), 0, 1) - 2.2 * noise(p, (34, 34, 20), 4)
    d = d - 1.8 * (1 - np.clip(e / 3 + .5, 0, 1)) * np.sin(np.arctan2(row - 596, ax + 6) * 13) * np.clip((70 - ax) / 20, 0, 1) * ~back * np.clip((ax - 4) / 12, 0, 1)
    # Parche cosido de la rodilla.
    pt = np.maximum(np.abs(ax - 88 + .1 * (row - 715)) - 21, np.abs(row - 716) - 25); pt = np.where(y < 500 - CX, pt, 99); d = d - 1.8 * np.clip(-pt / 1.2, 0, 1)
    d = np.maximum(d, zz(800) - z)
    return mesh(nd.gaussian_filter(d, .5), info, 1)


# ---------------------------------------------------------------- botas
def boot_core(p, loc):
    u, v, w = loc
    shaft = limb(p, [(*P(88, 520, 750), 46, 46), (*P(90, 520, 785), 43, 43), (*P(95, 522, 830), 35, 37), (*P(98, 522, 866), 31.5, 35), (*P(99, 524, 900), 33, 38)], 5)
    vamp = limb((u, v, w), [(0, -26, 34, 30, 30), (0, 6, 40, 33, 33), (0, 34, 30, 37, 27), (0, 58, 24, 40, 24)], 6)
    return smin(shaft, vamp, 12), shaft


def boot(sg):
    A = np.array(ANKLE) * [1, 1, 0]; x, y, z, info = grid((42, 424 - CX, 0), (186, 588 - CX, zz(754)), 1.5)
    p = (x, y, z); row = FLOOR - z; u, v, w = local(p, A, FOOT_SIDE, FOOT_DIR, np.array([0, 0, 1.0]))      # v: hacia la punta
    d, shaft = boot_core(p, (u, v, w))
    an = np.arctan2(u, v)
    # Fuelle del tobillo y costura del costado.
    d = d - 2.6 * np.clip(np.sin((row + .28 * v + 4 * noise(p, (30, 30, 30), 5)) / 12.5 * 2 * np.pi), 0, 1) * np.clip(1 - np.abs(row - 868) / 22, 0, 1)
    d = d + 1.4 * np.clip(1 - np.abs(v + 2) / 1.5, 0, 1) * (row < 850) + 1.1 * noise(p, (26, 26, 34), 9)
    # Boca en V, con ribete, y lengüetas a los costados.
    top = 800 - 32 * np.abs(np.sin(an)) ** .8; cut = z - zz(top)
    d = d - 1.7 * np.clip(1 - np.abs(cut + 4) / 4, 0, 1)
    d = smax(d, cut, 1.5)
    inside = limb(p, [(*P(88, 520, 740), 40.5, 40.5), (*P(90, 520, 785), 38, 38), (*P(94, 522, 822), 29, 31)], 5); d = smax(d, -np.where(row < 822, inside, 99), 1.2)
    tab = np.maximum(np.abs(v + 1) - 9 + .5 * np.clip(row - 792, 0, 9), np.maximum(z - zz(764), zz(803) - z)); d = np.minimum(d, np.maximum(tab, np.maximum(shaft - 3.6, -shaft - 3)))
    # Se abre adelante: boca despareja sobre los dedos, con el borde gastado.
    edge = v - (50 + 5 * noise((u, 0 * v, w), (9, 9, 9), 3) - .10 * np.abs(u) - .25 * (w - 24)) - 200 * (w > 62)
    d = d - 1.8 * np.clip(1 - np.abs(edge + 3) / 3, 0, 1) * (w > 8); d = np.maximum(d, np.where(w > 7, edge, -99))
    hollow = ell((u, v, w), (0, 52, 26), (31, 40, 19)); d = smax(d, -hollow, 1.5)
    # Suela y taco.
    d = d - 2.0 * np.clip((10.5 - w) / 1.5, 0, 1) * np.clip((v + 14) / 4, 0, 1); d = np.maximum(d, np.where(v > -12, 2.0, 24.0) - w)
    heel = np.maximum(np.maximum((np.hypot(u / 28, (v + 22) / 30) - 1) * 28 + .05 * w, v + 8 - .10 * w), np.maximum(w - 29, 0 - w)); d = np.minimum(d, heel)
    d = d + 1.4 * np.clip(1 - np.abs(w - 27) / 1.5, 0, 1) * (v < -10) + 1.2 * np.clip(1 - np.abs(w - 18) / 1.2, 0, 1) * (v < -10)
    m = mesh(d, info, 1)
    return m if sg > 0 else mirrored(m)


# ---------------------------------------------------------------- guantes
def glove(sg):
    x, y, z, info = grid((168, 444 - CX, zz(618)), (262, 578 - CX, zz(494)), 1.2)
    p = (x, y, z); W = np.array(WRIST); row = FLOOR - z
    d = limb(p, [(*(W + (-3, 2, 6)), 27, 30), (*(W + (1, 0, -8)), 26, 29.5), (*(W + (4, -2, -20)), 19.5, 25.5), (*P(224, 506, 545), 15.5, 31), (*P(233, 500, 582), 15.5, 32)], 4, 2.4)
    fs = None
    for pts in HAND["fingers"]:
        b, k = pts[0], pts[1]; e = b[0] + (k[0] - b[0]) * .78; f = cone(p, b[0], e, b[1] + 2.4, k[1] + 2.6); f = np.maximum(f, -((p[0] - e[0]) * 0 + (p[2] - e[2])) - 1); fs = f if fs is None else np.minimum(fs, f)
    d = smin(d, fs, 3.5); T = THUMB; d = smin(d, chain(p, [(*T[0][0], T[0][1] + 2.6), (*T[1][0], T[1][1] + 2.4), (*((T[1][0] + T[2][0]) / 2), T[2][1] + 2.6)], 3), 5)
    cut = unit(T[2][0] - T[1][0]); m_ = (T[1][0] + T[2][0]) / 2 + cut * 2; near_t = np.linalg.norm(np.stack([p[i] - m_[i] for i in range(3)]), axis=0) < 17
    d = np.where(near_t, np.maximum(d, sum((p[i] - m_[i]) * cut[i] for i in range(3))), d)
    d = d - 1.6 * np.clip((512 - row) / 2, 0, 1) - 1.5 * np.clip(1 - np.abs(row - 527) / 2.4, 0, 1) + 1.6 * np.clip(1 - np.abs(row - 531) / 1.8, 0, 1)
    # Ventana cuadrada en el dorso: se ve la piel.
    win = np.maximum(np.abs(y - (503 - CX) + .10 * (row - 552)) - 14, np.abs(row - 553) - 11); out_ = x > W[0] + 12
    d = d - 1.6 * out_ * np.clip(1 - np.abs(win - 1.5) / 1.8, 0, 1) + 3.4 * out_ * np.clip(-win / 1.4, 0, 1)
    d = d + 1.1 * noise(p, (16, 16, 10), 4)
    hole = limb(p, [(*(W + (-6, 2, 26)), 23, 26), (*(W + (1, 0, -4)), 22, 25.5)], 4); d = smax(d, -hole, 1.2)
    m = mesh(d, info, 1)
    return m if sg > 0 else mirrored(m)


JOBS = {"crown": ("crown", ()), "brim": ("brim", ()), "band": ("band", ()), "kerchief": ("kerchief", ()), "knot": ("knot", ()), "ktip": ("kerchief_tip", ()), "jacket": ("jacket", ()),
        "cuff.L": ("cuff", (1,)), "cuff.R": ("cuff", (-1,)), "poncho": ("poncho", ()), "fringe": ("fringe", ()), "strip": ("strip", ()), "pants": ("pants", ()),
        "boot.L": ("boot", (1,)), "boot.R": ("boot", (-1,)), "glove.L": ("glove", (1,)), "glove.R": ("glove", (-1,))}
