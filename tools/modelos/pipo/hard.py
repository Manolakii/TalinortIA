"""Piezas duras de Pipo: ojo mecánico, cigarro, rejilla, cintos, carteras, cañones de los brazos, botas y mochila."""
from base import *
import body, garb
from functools import lru_cache

Z = np.array([0, 0, 1.0])
A2 = lambda s, *ms: join(ms) if s > 0 else mirrored(join(ms))


@lru_cache(None)
def field(name):
    if name == "torso": x, y, z, info = grid((-140, 372 - CX, zz(560)), (140, 624 - CX, zz(380)), 2.6); return torso_d((x, y, z)), info
    if name == "arm": x, y, z, info = grid((70, 470 - CX, zz(420)), (270, 660 - CX, zz(250)), 2.6); return upper_d((x, y, z)), info
    if name == "boot":
        x, y, z, info = grid((30, 360 - CX, -6), (240, 620 - CX, 112), 2.2); p = (x, y, z); u, v, w = body.boot_uvw(p); A = lambda a, b, c: tuple(FLAT_A + FOOT_SIDE * a + FOOT_DIR * b + [0, 0, c])
        d = smin(ell((u, v, w), (0, 86, 22), (48, 46, 39)), limb((u, v, w), [(0, -14, 26, 44, 44), (0, 60, 22, 48, 40)], 5), 14); return smin(d, limb(p, [(*A(0, -8, 20), 44, 50), (*A(0, -4, 62), 43, 48), (*A(0, -2, 100), 42, 46)], 6), 14), info


def ring(name, o, rows, n=64, off=0.0, smooth=1.2, a0=0.0, a1=2 * np.pi, closed=True):
    """Vuelta alrededor de una pieza; ángulo 0 = adelante. rows: fila fija o función de x."""
    a = np.linspace(a0, a1, n, endpoint=not closed); d = np.stack([np.sin(a), -np.cos(a), 0 * a], 1); f, info = field(name); rows = rows if callable(rows) else (lambda x, r0=rows: r0 + 0 * x); r = rows(np.zeros(n))
    for _ in range(5): q = reach(f, info, np.stack([np.full(n, float(o[0])), np.full(n, float(o[1])), zz(r)], 1), d, 170, off); r = r * .4 + rows(q[:, 0]) * .6
    q[:, 2] = zz(rows(q[:, 0])); q = nd.gaussian_filter1d(q, smooth, axis=0, mode="wrap" if closed else "nearest"); t = (np.roll(q, -1, 0) - np.roll(q, 1, 0)) if closed else np.gradient(q, axis=0); nn = np.stack([-t[:, 1], t[:, 0], 0 * t[:, 0]], 1); nn *= np.sign((nn * d).sum(1))[:, None]; return q, nn / np.linalg.norm(nn, axis=1, keepdims=True), a


def at_x(q, n, x, front=True): m = np.where((q[:, 1] < q[:, 1].mean()) == front)[0]; i = m[np.argmin(np.abs(q[m, 0] - x))]; return q[i], n[i]


def box_on(p, n, w, h, t, tilt=0.0, bevel=1.2, q=None, z_axis=(0, 0, 1.0), corner=0.0):
    n = unit(n); X_ = unit(np.cross(z_axis, n)); Y_ = np.cross(n, X_); c, s = np.cos(tilt), np.sin(tilt); X2, Y2 = X_ * c + Y_ * s, -X_ * s + Y_ * c; o = [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)]
    if corner: o = [(sx * (w / 2 - (corner if k else 0)), sy * (h / 2 - (0 if k else corner))) for sx, sy, k in ((-1, -1, 1), (1, -1, 1), (1, -1, 0), (1, 1, 0), (1, 1, 1), (-1, 1, 1), (-1, 1, 0), (-1, -1, 0))]
    return slab(o, t, (np.asarray(p) + n * t / 2, X2, Y2), bevel, 30, q)


def rivet(p, n, r=3.0, q=(0, 0)): return lathe(p, n, [(-1, r), (r * .45, r * .85), (r * .75, r * .45), (r * .8, .05)], 8, q=q, crease=60)
def pipe(pts, r, seg=8, n=6, q=None): return tube_mesh(spline(pts, n), r, seg, False, q)


# ---------------------------------------------------------------- cabeza
def eyes():
    """Ojo izquierdo, casi ciego, y el fondo del derecho."""
    return join([ball(body.EYE + [0, 4.0, 0], (12, 10.5, 9), 20, 14, (1, 0)), ball(body.EYE * [-1, 1, 1] + [0, 2.5, 0], 9, 12, 8, (0, 0))])


EYE_N = unit((-.42, -.90, .06)); EYE_O = body.EYE * [-1, 1, 1] + np.array([0, -7.0, 0])


def cyber():
    """Placa mecánica del ojo derecho: aro almendrado, chapa del cachete y pieza que sube a la frente."""
    X_ = unit(np.cross(Z, EYE_N)); Y_ = np.cross(EYE_N, X_); X_ = -X_; Y_ = Y_ * 1.0                                    # X_ hacia la nariz
    fr = lambda o: (np.asarray(o), X_, Y_); ol = np.array([(-17, 7), (-6, 12), (6, 9), (19, -3), (17, -8), (4, -9), (-9, -6), (-17, 0)], float); g = []
    for k, h in ((1.24, -7), (1.24, 1.5), (1.10, 4.5), (.88, 4.5), (.80, 1.5), (.80, -3)): g.append(EYE_O + (ol * k)[:, :1] * X_ + (ol * k)[:, 1:] * Y_ + EYE_N * h)
    g = np.array(g); g = np.stack([spline(np.concatenate([r, r[:1]]), each=33)[:-1] for r in g]); v, f, n, q = surface(g, True, 0, None, EYE_O - EYE_N * 30); parts = [sharp(v, f, 40)]
    def bent(pts, th, d0): return slab(pts, th, (EYE_O + EYE_N * d0, X_, Y_), 1.5, 30)
    n = unit((-.66, -.75, 0)); parts += [box_on(P(-49, 432, 161), n, 27, 38, 8, .20, 2.4, None, Z, 9), box_on(np.array(P(-50, 432, 166)) + n * 7, n, 13, 18, 3, .20, 1.2, None, Z, 3), box_on(P(-40, 416, 129), (-.38, -.88, .28), 14, 31, 8, .24, 2.6, None, Z, 4),
              box_on(P(-51, 430, 141), (-.75, -.6, .1), 17, 16, 9, .3, 2), rivet(np.array(P(-52, 430, 139)) + n * 9, n, 2.6), rivet(np.array(P(-42, 414, 120)) + unit((-.38, -.88, .28)) * 8, (-.38, -.88, .28), 2.4)]
    return join(parts)


def lens():
    X_ = -unit(np.cross(Z, EYE_N)); Y_ = np.cross(X_, EYE_N) * -1; Y_ = unit(np.cross(EYE_N, -X_)); ol = np.array([(-17, 7), (-6, 12), (6, 9), (19, -3), (17, -8), (4, -9), (-9, -6), (-17, 0)], float); g, q = [], []
    for k, h in ((.86, 1), (.6, 3.4), (.3, 4.6), (.02, 5)): r = spline(np.concatenate([ol, ol[:1]]) @ np.eye(2, 3), each=25)[:-1, :2] * k; g.append(EYE_O + r[:, :1] * X_ + r[:, 1:] * Y_ + EYE_N * h); q.append(np.stack([r[:, 0] / 18, r[:, 1] / 10], 1))
    return surface(np.array(g), True, 0, np.array(q), EYE_O - EYE_N * 30)


CIG_A, CIG_B = np.array(P(-14, 412, 196)), np.array(P(-46, 372, 211))


def cigar():
    d = unit(CIG_B - CIG_A); L = np.linalg.norm(CIG_B - CIG_A); a = lathe(CIG_A, d, [(-6, 4.4), (0, 5.2), (L * .55, 6.4), (L - 3, 6.6), (L, 6.0)], 14, q=(0, 0)); b = lathe(CIG_A, d, [(L * .42, 6.0), (L * .42, 7.0), (L * .56, 7.1), (L * .56, 6.0)], 14, q=(1, 0)); return join([a, b, lathe(CIG_A, d, [(L - .5, 6.0), (L + 1.5, 5.0), (L + 2, .05)], 14, q=(2, 0))])


# ---------------------------------------------------------------- cuello
def cup():
    """Boca de la gorguera: borde dorado y rejilla. q: (0 borde / 1 rejilla, altura)."""
    a = np.linspace(-1.75, 1.75, 49); g, q = [], []
    for r, w, f, m in ((231, 73, 390, 0), (231, 79, 384, 0), (246, 78, 385, 0), (246, 74, 389, 0), (246.5, 73, 390, 1), (290, 64, 398, 1)): c = 478.0; g.append(np.stack([w * np.sin(a), c - CX - (c - f) * np.cos(a), np.full(49, float(zz(r)))], 1)); q.append(np.stack([np.full(49, m), a], 1))
    v, f_, n, q_ = surface(np.array(g), False, 0, np.array(q), np.array(P(0, 478, 260))); return sharp(v, f_, 40, q_)


def bars():
    out = []
    for t in np.radians([-46, -28, -10, 10, 28, 46]): k = np.array([np.sin(t), -np.cos(t) * 88 / 77, 0]); p = lambda r, w, f: np.array([w * np.sin(t), 478 - CX - (478 - f) * np.cos(t), float(zz(r))]); a, b = p(244, 75, 386), p(290, 67, 393); out.append(slab([(-2.6, 0), (2.6, 0), (2.6, 46), (-2.6, 46)], 5, (b, unit(np.cross(a - b, k) * -1), unit(a - b)), 1.0, 30))
    return join(out)


def neckguard():
    """Aro de acero de la nuca."""
    a = np.linspace(-1.30, 1.30, 33); g = []
    for r, w, b in ((186, 88, 606), (186, 95, 614), (160, 90, 612), (155, 86, 607), (156, 80, 600), (180, 80, 600)): g.append(np.stack([w * np.sin(a), 515 - CX + (b - 515) * np.cos(a), zz(r) - 9 * (1 - np.cos(a))], 1))
    v, f, n, q = surface(np.array(g), False, 0, None, np.array(P(0, 515, 170))); return sharp(v, f, 40)


# ---------------------------------------------------------------- cinto y colgados
MID = (0, 490 - CX)


def belt():
    """Cinto violeta adelante; atrás, el de lona verde. q[0] > 900: lona."""
    q, n, a = ring("torso", MID, 496, 41, 6.0, 1, -1.75, 1.75, False); out = [strap(q, 42, 5.5, n, False)]
    for x in (-83, 83): p, m = at_x(q, n, x); out.append(box_on(p + m * 1, m, 12, 47, 7.5, 0, 1.6, (500, 0)))
    p, m = at_x(q, n, 13); out.append(box_on(p + m * 1, m, 9, 48, 8, 0, 1.6, (500, 0))); p, m = at_x(q, n, 26); out.append(box_on(p + m * 4, m, 28, 34, 3.5, 0, 1.4, None, Z, 9))
    q, n, a = ring("torso", MID, lambda x: 467 + .04 * x, 41, 5.0, 1, 1.45, 2 * np.pi - 1.45, False); s = strap(q, 36, 5, n, False); out.append((s[0], s[1], s[2], s[3] + np.array([1000, 0], np.float32))); p, m = at_x(q, n, 57, False); out.append(box_on(p + m * 2, m, 18, 40, 6, 0, 1.6, (2000, 0)))
    return join(out)


def buckle():
    q, n, _ = ring("torso", MID, 496, 41, 11.5, 1, -1.75, 1.75, False); p, m = at_x(q, n, -21); m = unit(m * [1, 1, 0]); X_ = unit(np.cross(Z, m)); w, h, b = 46, 45, 7.5; o = p + m * 2; out = []
    for k in (-1, 1): out += [slab([(-w / 2, -b / 2), (w / 2, -b / 2), (w / 2, b / 2), (-w / 2, b / 2)], 5, (o + Z * k * (h - b) / 2, X_, Z), 1.3, 30), slab([(-b / 2, -h / 2 + b * .8), (b / 2, -h / 2 + b * .8), (b / 2, h / 2 - b * .8), (-b / 2, h / 2 - b * .8)], 5, (o + X_ * k * (w - b) / 2, X_, Z), 1.3, 30)]
    out.append(tube_mesh([o - X_ * w * .44 + m * 2.5 - Z * 0, o - X_ * 4 + m * 3.4], [2.9, 2.5], 8)); return join(out)


def pouch(p, n, w, h, t):
    n = unit(n); p = np.asarray(p, float); return [box_on(p, n, w, h, t, 0, 3, None, Z, 4), box_on(p + n * (t - 2) + Z * h * .20, n, w + 4, h * .62, 5, 0, 2, None, Z, 5), lathe(p + n * (t + 2.8) - Z * h * .02, n, [(0, 3.4), (1.6, 3.0), (2.2, .1)], 10, q=(1, 1))]


def pouches():
    """Carteras de lona a los dos lados y la pistolera grande del muslo derecho."""
    out = pouch(P(107, 472, 482), (.82, -.57, 0), 30, 50, 15) + pouch(P(116, 500, 512), (.97, -.18, 0), 34, 54, 14) + pouch(P(112, 545, 478), (.93, .36, 0), 32, 56, 15) + pouch(P(-107, 472, 482), (-.82, -.57, 0), 30, 50, 15)
    out += pouch(P(-114, 536, 470), (-.95, .3, 0), 40, 56, 18); n = unit((-.97, .22, 0)); X_ = unit(np.cross(Z, n)); o = np.array(P(-128, 528, 530))                               # pistolera: afinada hacia abajo
    out += [slab([(-32, 34), (30, 34), (33, 8), (25, -72), (14, -80), (-16, -78), (-24, -66), (-34, 6)], 24, (o + n * 8, X_, Z), 4, 30), slab([(-34, 36), (32, 36), (32, 18), (12, 4), (-14, 2), (-35, 14)], 7, (o + n * 21, X_, Z), 2, 30), box_on(o + n * 18 - Z * 30, n, 58, 10, 6, -.06, 1.5, (0, 5))]
    return join(out)


def sling():
    """Correa de lona que baja en diagonal desde la mochila, con su traba de acero."""
    q = spline([P(-26, 606, 396), P(-34, 601, 420), P(-46, 599, 446), P(-64, 594, 472), P(-88, 582, 492), P(-110, 566, 498)], 5); n = np.stack([q[:, 0] * .010, np.ones(len(q)), 0 * q[:, 0]], 1); s = strap(q, 25, 5, n, False); return s


def clasp(): return join([box_on(P(-86, 588, 462), (-.42, .9, 0), 36, 26, 11, -.35, 2.2, None, Z, 4), box_on(P(-86, 592, 462), (-.42, .9, 0), 24, 14, 10, -.35, 1.5)])


def sash():
    """Paño violeta de la cintura, atrás."""
    c, r = np.meshgrid(np.linspace(-1, 1, 25), np.linspace(388, 530, 17)); f, info = field("torso"); w = np.interp(r, [388, 440, 500, 520, 530], [74, 60, 58, 50, 32]); x = c * w; o = np.stack([x.ravel(), np.full(x.size, MID[1]), zz(r.ravel())], 1); q = reach(f, info, o, np.tile([0, 1.0, 0], (x.size, 1)), 170, 3.0).reshape(17, 25, 3)
    q[..., 1] += 1.6 * np.sin(q[..., 0] * .16 + .05 * r) * np.clip((r - 480) / 20, .3, 1); q = nd.gaussian_filter(q, (0, .8, 0)); return surface(q, False, 3, None, np.array(P(0, 490, 460)))


# ---------------------------------------------------------------- pecho
def gadget():
    """Parche de cuero con dos cartuchos y cables, sobre el pecho derecho."""
    n = unit((-.40, -.91, .08)); o = np.array(P(-57, 389, 336)); X_ = unit(np.cross(Z, n)); Y_ = np.cross(n, X_); c, s = np.cos(.36), np.sin(.36); U, W = X_ * c + Y_ * s, -X_ * s + Y_ * c; at = lambda a, b, h: o + U * a + W * b + n * h
    out = [slab([(-18, -15), (17, -16), (18, 15), (-17, 16)], 8, (o + n * 5, U, W), 2, 30, (0, 0))]
    for a, h, r, k in ((-10, 25, 3.0, 4.6), (6, 38, 3.4, 5.4)): out += [tube_mesh([at(a, 8, 3), at(a, h, 4)], r, 8, q=(1, 0)), lathe(at(a, h - 2, 4), W, [(0, r), (1, k), (9, k), (12, k * .5), (12.5, .1)], 10, q=(1, 0))]
    e = np.array(P(-38, 379, 398))
    for i, (a, q_) in enumerate(((-11, 2), (-4, 1), (3, 1), (10, 2))): b = at(a, -14, 4); t = e + np.array([(i - 1.5) * 8.5, 0, 0]); out.append(pipe([b, (b + t) / 2 + n * 7 + np.array([(i - 1.5) * 2, 0, 0]), t + n * 1], 2.5, 7, 6, (q_, 0)))
    out.append(slab([(-22, -7), (22, -7), (22, 7), (-22, 7)], 6, (e + [0, 0, -5], unit((-.95, .28, -.25) * np.array([-1, 1, 1]) * [1, -1, 1]), unit((.25, 0, .97))), 1.4, 30, (1, 1)))
    return join(out + [rivet(at(a, b, 9), n, 2.0, (1, 0)) for a, b in ((-13, 11), (13, 11), (-13, -11), (13, -11))])


# ---------------------------------------------------------------- hombros
def arm_strap():
    """Correa de cuero del brazo, debajo de cada hombrera."""
    S_, E = np.array(SHOULDER), np.array(ELBOW); q, n, _ = ring("arm", (160, 556 - CX), lambda x: 340 - .10 * (x - 160), 40, .5); s = strap(q, 19, 4.5, n); return join([s, mirrored(s)])


def studs():
    """Remaches de las hombreras, brazos y placas (acero)."""
    f, info = _cap(); out = []
    def on(x, c, r, off, rad, sg):
        o = np.array(P(128, 552, r)); d = unit(np.array([x - 128, c - 552, 0.0])); p = reach(f, info, o[None], d[None], 200, off)[0]; out.append(rivet(p * [sg, 1, 1], d * [sg, 1, 1], rad))
    for x, c, r, o, k in ((200, 512, 214, 8, 4), (200, 552, 210, 8, 4), (195, 590, 216, 8, 4), (190, 500, 262, 8, 3.6), (200, 516, 252, 8, 3.2), (150, 640, 226, 8, 3.8), (170, 640, 262, 8, 3.8), (205, 580, 246, 12.5, 3.8), (205, 606, 276, 12.5, 3.8), (200, 534, 296, 12.5, 3.8), (190, 512, 316, 5, 3.4), (190, 520, 336, 5, 3.4)): on(x, c, r, o, k, -1)
    for x, c, r, o, k in ((190, 530, 206, 8, 3.8), (190, 580, 206, 8, 3.8), (200, 510, 300, 9, 3.4), (198, 516, 318, 11, 3.4), (190, 600, 300, 9, 3.4), (180, 620, 322, 11, 3.4)): on(x, c, r, o, k, 1)
    return join(out)


def _cap(): x, y, z, info = grid((0, 420 - CX, zz(362)), (250, 690 - CX, zz(170)), 2.6); return garb.cap_d((x, y, z)), info


def wires():
    """Cables del hombro derecho a la mochila y la argolla. q: 0 rojo, 1 verde, 2 acero."""
    out = [pipe([P(-186, 548, 304), P(-226, 556, 326), P(-222, 584, 336), P(-196, 604, 312)], 4.6, 8, 8, (0, 0)), pipe([P(-192, 566, 300), P(-224, 580, 324), P(-212, 596, 356), P(-196, 588, 368)], 4.4, 8, 8, (1, 0)),
           pipe([P(-196, 596, 292), P(-224, 612, 306), P(-206, 616, 330), P(-186, 612, 318)], 5.4, 8, 8, (2, 0)), pipe([P(-188, 616, 280), P(-160, 648, 294), P(-120, 658, 288), P(-86, 652, 262)], 4.4, 8, 8, (0, 0)), pipe([P(-184, 610, 290), P(-156, 642, 306), P(-118, 654, 300), P(-86, 652, 274)], 4.0, 8, 8, (1, 0))]
    return join(out)


# ---------------------------------------------------------------- brazos
def arm_at(u, v, t): return np.array(ELBOW) + ARM_U * u + ARM_V * v + ARM_T * t


def cannon(sg):
    """Cañón del antebrazo con su bloque dorado. q[0]: 0 acero, 1 dorado."""
    a, b = arm_at(76, -4, 6), arm_at(62, 0, 154); d = unit(b - a); L = np.linalg.norm(b - a); T = lambda pr, q: lathe(a, d, pr, 14, q=(q, 0))
    out = [T([(-6, .05), (-6, 8), (0, 13.5), (26, 14.5), (30, 12)], 1), T([(26, 9.6), (62, 9.6), (62, 11.5), (70, 11.5), (70, 9), (92, 9)], 0), T([(88, 12.4), (90, 13.4), (100, 13.4)], 0), T([(100, 13), (122, 13), (124, 11)], 1), T([(122, 11.5), (134, 11.8), (136, 12.8), (L - 2, 12.8), (L, 11), (L, 7), (L - 9, 6.6), (L - 9, .05)], 0)]
    out.append(slab([(-20, 14), (-12, 36), (14, 42), (24, 30), (22, -26), (10, -34), (-14, -30)], 24, (arm_at(60, -10, -4), ARM_V, -ARM_T), 5, 30, (1, 0)))                       # bloque del codo
    out += [box_on(arm_at(50, 2, t_), ARM_U, 24, 13, 18, 0, 2, (0, 0), -ARM_T) for t_ in (44, 116)] + [box_on(arm_at(44, 27, 104), unit(ARM_U * .7 + ARM_V * .7), 15, 34, 6, 0, 2, (1, 0), -ARM_T, 3), box_on(arm_at(44, -27, 78), unit(ARM_U * .75 - ARM_V * .66), 14, 40, 6, 0, 2, (1, 0), -ARM_T, 3)]
    out += [rivet(arm_at(u, v, t), unit(ARM_U * u + ARM_V * v), 3, (0, 0)) for u, v, t in ((47, 36, 8), (44, 36, 24), (45, 30, 50), (45, -36, 18), (43, -32, 52), (39, 26, 92))]
    return A2(sg, *out)


def knuckles(sg):
    """Nudilleras, remaches y placa del pulgar. q[0]: 0 acero, 1 bronce."""
    out = [ball(np.array(f[0][0]) + np.array([10.0, -1, -4]), (7.6, 7.6, 7.6), 12, 8, (1 if i < 2 else 0, 0)) for i, f in enumerate(HAND["fingers"])]
    out += [rivet(P(x, c, r), (1, 0, .1), 2.8, (0, 0)) for x, c, r in ((290, 498, 582), (290, 536, 584), (284, 542, 554), (284, 500, 550))]; a, b = np.asarray(THUMB[0][0], float), np.asarray(THUMB[1][0], float); T = unit(a - b); n = unit(np.array([-.35, -.94, 0]) - T * (np.array([-.35, -.94, 0]) @ T)); out.append(box_on((a + b) / 2 + n * 13, n, 19, 23, 5, 0, 2, (1, 0), T, 3))
    return A2(sg, *out)


# ---------------------------------------------------------------- piernas
def joints(sg):
    """Discos de la rodilla y luces de la pantorrilla."""
    disc = lambda p, n, r, q=(0, 0): lathe(p, n, [(-6, r), (3, r), (5, r - 2), (5, r - 5.5), (3, r - 6.5), (3.4, r - 7.5), (5, .05)], 18, q=q); out = [disc(P(146, 520, 690), (1, .08, 0), 16), disc(P(52, 520, 692), (-1, .08, 0), 15)]
    for x, c, r, n in ((168, 556, 738, (.9, .42, 0)), (169, 562, 761, (.9, .42, 0))): out.append(lathe(P(x - 5, c, r), n, [(-4, 7), (2.4, 7), (3.4, 5.6), (2.4, 4.8), (2.4, .05)], 14, 1.35, Z, q=(0, 0)))
    out.append(lathe(P(162, 501, 735), (.93, -.3, 0), [(-6, 8), (3, 8), (4, 6.6), (3, 5.8), (3, .05)], 14, 1.3, Z, q=(0, 0))); return A2(sg, *out)


def sole(sg):
    """Suela con tacos."""
    v = np.linspace(-61, 136, 44); w = body.sole_w(v); out = []
    o = np.concatenate([np.stack([w, v], 1), np.stack([-w, v], 1)[::-1]]); o = o[np.concatenate([[True], np.linalg.norm(np.diff(o, axis=0), axis=1) > .5])]; fr = lambda z_: (FLAT_A + [0, 0, z_], FOOT_SIDE, FOOT_DIR)
    out.append(slab(o * 1.035, 9, fr(22), 1.6, 30, (1, 0))); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(o, axis=0), axis=1))]); u = np.arange(0, s[-1], 3.0); k = np.stack([np.interp(u, s, o[:, i]) for i in (0, 1)], 1); lug = (u / 21 % 1) < .72; c = k.mean(0); inn = np.where(lug, 1.0, .93)[:, None]; inn = np.where((k[:, 1:] > -20) & (k[:, 1:] < 16), .90, inn)
    out.append(slab(c + (k - c) * inn, 18, fr(9), 1.0, 30, (0, 0))); return A2(sg, *out)


def boot_straps(sg):
    """Correas doradas del empeine."""
    f, info = field("boot"); out = []
    for v0, r0, w, sp in ((62, 20, 18, 1.45), (37, 34, 19, 1.45), (14, 52, 15, 1.2)):
        a = np.linspace(-sp, sp, 21); lean = np.array([0, 0, .0]); d = np.sin(a)[:, None] * FOOT_SIDE + np.cos(a)[:, None] * unit(Z * .90 + FOOT_DIR * .44); o = np.tile(FLAT_A + FOOT_DIR * v0 + Z * 18, (21, 1)); q = reach(f, info, o, d, 140, .6); q = nd.gaussian_filter1d(q, 1, axis=0, mode="nearest"); out.append(strap(q, w, 6.5, d, False, (0, 0)))
    return A2(sg, *out)


# ---------------------------------------------------------------- mochila
B_ = lambda col, row, y: np.array([CX - col, y - CX, FLOOR - row], float)                         # posición en el dibujo de atrás
BX = np.array([-1.0, 0, 0]); BN = np.array([0, 1.0, 0])


def bbox(c0, r0, c1, r1, y0, y1, bevel=2.5, q=(0, 0), corner=0):
    w, h = c1 - c0, r1 - r0; o = [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)]
    if corner: k = corner; o = [(-w / 2 + k, -h / 2), (w / 2 - k, -h / 2), (w / 2, -h / 2 + k), (w / 2, h / 2 - k), (w / 2 - k, h / 2), (-w / 2 + k, h / 2), (-w / 2, h / 2 - k), (-w / 2, -h / 2 + k)]
    return slab(o, y1 - y0, (B_((c0 + c1) / 2, (r0 + r1) / 2, (y0 + y1) / 2), BX, Z), bevel, 30, q)


def pack():
    """Cuerpo de la mochila. q[0]: 0 acero, 1 acero claro, 2 oscuro, 3 cuero, 4 dorado."""
    out = [bbox(432, 200, 584, 300, 608, 654, 4, (0, 0), 10), bbox(444, 296, 574, 392, 606, 648, 4, (2, 0), 12), bbox(424, 208, 466, 291, 612, 674, 3.5, (1, 0), 3), bbox(553, 200, 597, 292, 612, 676, 3.5, (1, 0), 3), bbox(431, 216, 459, 284, 672, 677, 1.2, (0, 0), 2)]
    out += [lathe(B_(425, 191, 634), (-1, 0, 0), [(0, .05), (0, 9), (4, 13), (156, 13), (160, 9), (160, .05)], 16, q=(0, 0)), *[lathe(B_(c, 191, 634), (-1, 0, 0), [(0, 13), (0, 15), (w, 15), (w, 13)], 16, q=(3, 0)) for c, w in ((440, 14), (526, 17))]]
    out += [bbox(485, 200, 530, 214, 646, 668, 2, (0, 0)), bbox(481, 198, 488, 220, 650, 676, 1.6, (1, 0)), bbox(520, 198, 528, 220, 650, 676, 1.6, (1, 0))]
    for s, x in ((-1, 508), (1, 508)): d = unit(np.array([s * .74, 0, .67])); o = np.array(B_(508, 262, 662)); out.append(slab([(-7, 34), (7, 34), (8, 54), (-8, 54)], 18, (o, unit(np.cross(d, BN)), d), 2, 30, (1, 0)))
    pl = [(443, 308), (470, 308), (478, 326), (494, 338), (522, 338), (536, 326), (540, 308), (572, 308), (572, 355), (443, 355)]; out.append(slab([(-(CX - c), FLOOR - r) for c, r in pl], 8, (np.array([0, 652 - CX, 0.0]), BX, Z), 1.6, 30, (3, 0)))
    out += [bbox(490, 300, 526, 334, 642, 660, 3, (0, 0), 8), bbox(496, 318, 520, 332, 656, 666, 2, (2, 0))]
    out += [lathe(B_(462, 381, 652), (-1, 0, 0), [(0, .05), (0, 16), (3, 18), (89, 18), (92, 16), (92, .05)], 18, q=(1, 0)), *[lathe(B_(c, 381, 652), (-1, 0, 0), [(0, 18), (0, 20.5), (15, 20.5), (15, 18)], 18, q=(4, 0)) for c in (464, 538)], bbox(440, 362, 458, 396, 612, 656, 3, (2, 0)), bbox(558, 362, 576, 396, 612, 656, 3, (2, 0))]
    out += [bbox(560, 215 + 11 * i, 590, 219 + 11 * i, 674, 678.5, .8, (2, 0)) for i in range(2)] + [rivet(B_(c, r, 656), BN, 3.0, (1, 0)) for c, r in ((449, 314), (464, 314), (566, 314), (549, 314), (449, 349), (566, 349))]
    for s in (1, -1): out += [lathe(np.array([s * 84.0, 642 - CX, float(zz(236))]), (s, 0, 0), [(-6, 20), (6, 20), (8, 18), (8, 15), (6, 14), (7, 13), (8, .05)], 20, q=(0, 0)), slab([(-13, -2), (13, -2), (13, 2), (-13, 2)], 4, (np.array([s * 92.0, 642 - CX, float(zz(236))]), unit((0, .5, .86)), unit((0, -.86, .5))), .6, 30, (2, 0))]
    return join(out)


def fan():
    """Ventilador: aro, paletas y centro. q[0]: 0 acero, 2 oscuro."""
    o = B_(508, 262, 656); out = [lathe(o, BN, [(0, 46), (10, 46), (22, 43), (27, 40), (28, 36), (26, 32.5), (8, 31), (6, .05)], 32, q=None), lathe(o, BN, [(8, 13), (20, 13), (25, 11), (28, 7), (29, .05)], 18, q=(0, 0))]; v = out[0]; rad = np.linalg.norm((v[0] - o) - np.outer((v[0] - o) @ BN, BN), axis=1); out[0] = (*v[:3], np.stack([np.where(rad < 32, 2, 0), 0 * rad], 1).astype(np.float32))
    for a in np.linspace(0, 2 * np.pi, 12, endpoint=False): d = np.array([np.cos(a), 0, np.sin(a)]); out.append(slab([(-1.5, 11), (1.5, 11), (3.8, 31), (-3.8, 31)], 4, (o + BN * 15, unit(np.cross(d, BN) + BN * .5), d), .6, 30, (0, 0)))
    return join(out)


def hoses():
    """Mangueras de la mochila. q[0]: 0 marrón, 1 gris, 2 roja; q[1]: largo, para los anillos."""
    out = []
    for pts, r, k in (([B_(438, 306, 640), B_(420, 322, 642), B_(417, 350, 642), B_(432, 374, 640), B_(446, 380, 640)], 8.5, 0), ([B_(572, 302, 640), B_(594, 318, 642), B_(596, 348, 642), B_(580, 372, 640), B_(568, 380, 640)], 8.5, 1), ([B_(455, 288, 662), B_(466, 306, 666), B_(484, 316, 664), B_(494, 324, 660)], 4.6, 2), ([B_(449, 206, 648), B_(446, 184, 652), B_(456, 176, 644), B_(466, 186, 652), B_(468, 206, 650)], 4.6, 2), ([B_(530, 206, 652), B_(534, 222, 660), B_(528, 236, 660)], 4.4, 2)):
        c = spline(pts, 8); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]); rr = r * (1 + (.12 * (np.sin(L * .75) > 0) if k < 2 else 0)); m = tube_mesh(c, rr, 9); q = m[3].copy(); q[:, 1] = q[:, 0]; q[:, 0] = k; out.append((*m[:3], q))
    return join(out)


def lamps():
    """Luces que brillan. q[0]: 0 roja, 1 verde, 2 ámbar."""
    out = [ball(B_(446, 230, 677), (7.5, 5, 7.5), 14, 8, (0, 0)), ball(B_(446, 250, 677), (4.8, 3.6, 4.8), 12, 8, (1, 0))]
    out += [lathe(B_(560, 256 + 11.5 * i, 677), (-1, 0, 0), [(0, .05), (0, 3), (2, 4.6), (28, 4.6), (30, 3), (30, .05)], 10, q=(2, 0)) for i in range(3)]; return join(out)


J = lambda n: {f"{n}.L": (n, (1,)), f"{n}.R": (n, (-1,))}
JOBS = {n: (n, ()) for n in ("eyes", "cyber", "lens", "cigar", "cup", "bars", "neckguard", "belt", "buckle", "pouches", "sling", "clasp", "sash", "gadget", "arm_strap", "studs", "wires", "pack", "fan", "hoses", "lamps")}
for n in ("cannon", "knuckles", "joints", "sole", "boot_straps"): JOBS.update(J(n))
