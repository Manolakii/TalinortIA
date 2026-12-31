"""Cueros y metales de Agucci: hombreras, brazales, correas, cintos, carteras, rodilleras y kunais."""
from base import *
import body, garb
from functools import lru_cache


@lru_cache(None)
def field(name):
    if name == "torso":
        x, y, z, info = grid((-130, 420 - CX, zz(560)), (130, 604 - CX, zz(230)), 2.6); return torso_d((x, y, z)), info
    if name == "leg":
        x, y, z, info = grid((-8, 440 - CX, zz(690)), (130, 600 - CX, zz(500)), 2.4); return leg_d((x, y, z)), info
    if name == "calf":
        x, y, z, info = grid((30, 470 - CX, zz(900)), (132, 592 - CX, zz(740)), 2.4); return calf_d((x, y, z)), info


def ring(name, origin, rows, n=64, off=0.0, smooth=1.2):
    """Vuelta alrededor de una pieza: rows(x) da la fila. Ángulo 0 = adelante."""
    a = np.linspace(0, 2 * np.pi, n, endpoint=False); d = np.stack([np.sin(a), -np.cos(a), 0 * a], 1); r = np.full(n, float(rows(np.zeros(1))[0])); f, info = field(name)
    for _ in range(6):
        q = reach(f, info, np.stack([np.full(n, float(origin[0])), np.full(n, float(origin[1])), zz(r)], 1), d, 170, off); r = r * .4 + rows(q[:, 0]) * .6
    q[:, 2] = zz(rows(q[:, 0])); q = nd.gaussian_filter1d(q, smooth, axis=0, mode="wrap"); t = np.roll(q, -1, 0) - np.roll(q, 1, 0); nn = np.stack([-t[:, 1], t[:, 0], 0 * t[:, 0]], 1); nn *= np.sign((nn * d).sum(1))[:, None]; nn /= np.linalg.norm(nn, axis=1, keepdims=True); return q, nn, a


def at_x(q, n, x, front=True):
    m = np.where((q[:, 1] < q[:, 1].mean()) == front)[0]; i = m[np.argmin(np.abs(q[m, 0] - x))]; return q[i], n[i]


def box_on(p, n, w, h, t, tilt=0.0, bevel=1.2, q=None, z_axis=(0, 0, 1.0), corner=0.0):
    """Placa rectangular apoyada en p, con n hacia afuera."""
    n = unit(n); X_ = unit(np.cross(z_axis, n)); Y_ = np.cross(n, X_); c, s = np.cos(tilt), np.sin(tilt); X2, Y2 = X_ * c + Y_ * s, -X_ * s + Y_ * c; o = [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)]
    if corner: o = [(sx * (w / 2 - (corner if k else 0)), sy * (h / 2 - (0 if k else corner))) for sx, sy, k in ((-1, -1, 1), (1, -1, 1), (1, -1, 0), (1, 1, 0), (1, 1, 1), (-1, 1, 1), (-1, 1, 0), (-1, -1, 0))]
    return slab(o, t, (np.asarray(p) + n * t / 2, X2, Y2), bevel, 30, q)


def frame(p, n, w, h, bar, t, tilt=0.0):
    """Hebilla: marco y pasador."""
    n = unit(n); X_ = unit(np.cross([0, 0, 1.0], n)); Y_ = np.cross(n, X_); c, s = np.cos(tilt), np.sin(tilt); X2, Y2 = X_ * c + Y_ * s, -X_ * s + Y_ * c; o = np.asarray(p)
    out = [slab([(-w / 2, -bar / 2), (w / 2, -bar / 2), (w / 2, bar / 2), (-w / 2, bar / 2)], t, (o + Y2 * k * (h - bar) / 2 + n * t / 2, X2, Y2), .9, 30) for k in (-1, 1)]
    out += [slab([(-bar / 2, -h / 2 + bar * .8), (bar / 2, -h / 2 + bar * .8), (bar / 2, h / 2 - bar * .8), (-bar / 2, h / 2 - bar * .8)], t, (o + X2 * k * (w - bar) / 2 + n * t / 2, X2, Y2), .9, 30) for k in (-1, 1)]
    out.append(tube_mesh([o - X2 * w * .46 + n * t, o + n * (t + .6), o + X2 * w * .42 + n * t], [1.5, 1.5, 1.1], 7)); return join(out)


# ---------------------------------------------------------------- hombreras
def pad(sg):
    """Tres capas de cuero que se abren en puntas, con un mechón de piel arriba."""
    S, E = np.array(SHOULDER), np.array(ELBOW); T = unit(E - S); O = S + np.array([-4, 2, 2]); out = []
    U = unit(np.array([1.0, 0, 0]) - T * T[0]); W = np.cross(T, U)                    # U: hacia afuera; W: hacia atrás o adelante
    # (arranque, largo, radio arriba, radio abajo, picos, cuánto se abren, semilla)
    for k, (h0, ln, r0, r1, n, fl, seed) in enumerate(((26, 50, 43, 48, 4, 8, 3), (6, 44, 42, 51, 5, 14, 5), (-10, 34, 34, 47, 7, 20, 8))):
        na = 41; ph = np.linspace(-1.95, 1.95, na); z_ = zigzag((ph + 2) / 4 * .99, seed, 2 * n); g = []
        for t in np.linspace(0, 1, 9):
            l = h0 + (ln * (.62 + .55 * z_)) * t; r = r0 + (r1 - r0) * np.sin(t * np.pi / 2) ** (.8 if k < 2 else .6) + fl * z_ * t ** 2.2; r = r - 6 * np.clip(np.abs(ph) - 1.3, 0, 1) * t
            g.append(O + T * l[:, None] + U * (np.cos(ph) * r)[:, None] + W * (np.sin(ph) * r * 1.06)[:, None])
        g = np.array(g); g[..., 2] += (k == 2) * 2 * z_ * np.linspace(0, 1, 9)[:, None] ** 2
        q = np.stack(np.broadcast_arrays(np.linspace(0, 1, 9)[:, None] * .98 + 0, (ph[None] + 2) / 4 + k), -1).copy(); out.append(surface(g, False, 3.4, q, O + T * np.linspace(h0, h0 + ln, 9)[:, None]))
    # Púas de piel sueltas.
    rg = rnd(4)
    for ph, up, L in ((-1.2, .35, 24), (-.7, .55, 32), (-.25, .62, 40), (.2, .45, 48), (.65, .6, 36), (1.15, .4, 28), (-.5, .1, 36), (0.0, .0, 42), (.45, .1, 40), (.95, .05, 30)):
        d = unit(U * np.cos(ph) + W * np.sin(ph) + T * (.62 - .55 * up) + rg.uniform(-.1, .1, 3)); b = O + T * (-2 + 14 * (1 - up)) + (U * np.cos(ph) + W * np.sin(ph) * 1.05) * 38
        v = spike([b - d * 8, b + d * L * .4, b + d * L * .9 + [0, 0, 2 * up]], [10.5, 8, .3], 7, .38, (0, 0, 1), 6); out.append((*v[:3], np.stack([v[3][:, 1], np.full(len(v[0]), 3.5)], 1).astype(np.float32)))
    m = join(out); return m if sg > 0 else mirrored(m)


# ---------------------------------------------------------------- brazales
def bracer(sg):
    """Placa de cuero del antebrazo, abierta del lado de adentro."""
    x, y, z, info = grid((120, 474 - CX, zz(520)), (240, 598 - CX, zz(386)), 1.25); p = (x, y, z); core = body.arm_d(p); _, t = body.arm_axis(p); E, W = np.array(ELBOW), np.array(WRIST); T = unit(W - E); L = t * 123.1
    U = unit(np.array([1.0, .10, 0]) - T * (T @ np.array([1.0, .10, 0]))); V_ = np.cross(T, U); r = [p[i] - (E[i] + (W - E)[i] * t) for i in range(3)]; an = np.arctan2(sum(r[i] * V_[i] for i in range(3)), sum(r[i] * U[i] for i in range(3))); aa = np.abs(an)
    ed = np.minimum(np.minimum(L - (-6 + 9 * np.clip(aa / 1.2, 0, 1) ** 2), 109 + 4 * np.cos(an) - L), (1.36 - aa) * 26)
    d = core - 6.6 - 2.2 * np.clip((6.0 - ed) / 1.4, 0, 1) + 1.0 * np.clip(1 - np.abs(ed - 7.2) / 1.2, 0, 1) - 1.8 * np.clip(1 - aa / .22, 0, 1) - .9 * noise(p, (20, 20, 30), 3)
    d = smax(d, -(core - 3.0), 1.0); d = smax(d, -ed, 1.6); m = mesh(d, info, 1); return m if sg > 0 else mirrored(m)


def backhand(sg):
    """Placa del dorso de la mano."""
    x, y, z, info = grid((192, 474 - CX, zz(552)), (246, 542 - CX, zz(500)), 1.0); p = (x, y, z); row = FLOOR - z; core = body.arm_d(p); c = np.interp(row, [505, 548], [517, 494]) - CX; w = np.interp(row, [505, 520, 548], [15, 17, 26])
    ed = np.minimum(np.minimum(row - 506, 545 + .10 * (y - c) - row), w - np.abs(y - c)); nx = x - np.interp(row, [505, 548], [200, 216]); d = core - 4.6 - 1.6 * np.clip((4.4 - ed) / 1.2, 0, 1); d = smax(d, -(core - 1.8), 1); d = smax(d, -np.minimum(ed, nx + 0), 1.3); m = mesh(d, info, 1); return m if sg > 0 else mirrored(m)


# ---------------------------------------------------------------- correas
MID = (0, 510 - CX)
CROSS_A = lambda x: 324 - .69 * np.clip(x, -86, 86)
CROSS_B = lambda x: 327 + .55 * np.clip(x, -86, 86)
BELT = lambda x: 441 + 0 * x
SLANT = lambda x: 466 + np.where(x < 26, (26 - x) * .40, (x - 26) * .80) + 3.0 * np.exp(-((x - 26) / 9) ** 2)


def straps():
    """Correas azules del pecho, con las que suben al hombro."""
    out = []
    for rows, off, w in ((CROSS_B, 1.2, 18), (CROSS_A, 5.0, 20)): q, n, _ = ring("torso", MID, rows, 64, off, 1.6); out.append(strap(q, w, 4.0, n))
    f, info = field("torso")
    for s in (1, -1):
        r = np.linspace(252, 372, 13); x = np.interp(r, [252, 300, 372], [68, 74, 80]); q = reach(f, info, np.stack([x, 0 * x + 10, zz(r)], 1), np.tile([0, -1.0, 0], (13, 1)), 160, .8) * [s, 1, 1]; n = np.stack([.35 * s + 0 * x, -np.ones(13), 0 * x + .1], 1); out.append(strap(nd.gaussian_filter1d(q, 1, axis=0, mode="nearest"), 14, 3.6, n, False))
    return join(out)


def belts():
    q, n, _ = ring("torso", MID, BELT, 60, 4.0); out = [strap(q, 25, 4.8, n)]
    p, m = at_x(q, n, 46); out.append(box_on(p + m * 3, m, 8, 30, 4, 0, 1.2))
    q, n, _ = ring("torso", MID, SLANT, 72, 7.5, .9); out.append(strap(q, 22, 4.4, n)); p, m = at_x(q, n, -74); out.append(box_on(p + m * 2.6, m, 7, 25, 4, -.35, 1.2)); p, m = at_x(q, n, 74); out.append(box_on(p + m * 2.6, m, 7, 25, 4, .6, 1.2))
    return join(out)


TH = [(568, 14), (612, 14)]                      # correas del muslo: fila en el medio, ancho


def thigh_rows(c): return lambda x: c - .13 * (x - 52)


def thigh():
    out = []
    for c, w in TH:
        q, n, _ = ring("leg", (52, 509 - CX), thigh_rows(c), 30, 1.0); m = strap(q, w, 4, n); out += [m, mirrored(m)]
    return join(out)


def buckles():
    out = []; q, n, _ = ring("torso", MID, BELT, 60, 8.8); p, m = at_x(q, n, 9); out.append(frame(p, m, 46, 32, 5.5, 4))
    q, n, _ = ring("torso", MID, CROSS_A, 64, 9.0, 1.6); p, m = at_x(q, n, -20); out.append(frame(p, m, 24, 30, 4.6, 3.6, .60))
    f, info = field("torso")
    for s in (1, -1): p = reach(f, info, np.array([[73.0, 10, float(zz(299))]]), np.array([[0, -1.0, 0]]), 160, 4.6)[0] * [s, 1, 1]; out.append(frame(p, (.35 * s, -1, .1), 20, 17, 3.4, 3, 0))
    for c, w in TH:
        q, n, _ = ring("leg", (52, 509 - CX), thigh_rows(c), 44, 5.0); p, m = at_x(q, n, 57); out.append(frame(p, m, 24, 23, 4, 3.2, .06)); p, m = at_x(q, n, 58); out.append(mirrored(frame(p, m, 15, 21, 3.4, 3.2, .06)))
    return join(out)


def pouch(p, n, w, h, t):
    """Cartera de cuero con su tapa y su botón."""
    n = unit(n); Z = np.array([0, 0, 1.0]); return [box_on(p, n, w, h, t, 0, 3, None, Z, 3), box_on(np.asarray(p) + n * (t - 1.6) + Z * h * .19, n, w + 3, h * .64, 4, 0, 1.8, None, Z, 4), lathe(np.asarray(p) + n * (t + 2.2) - Z * h * .04, n, [(0, 3.4), (1.6, 3.0), (2.2, .1)], 10, q=(1, 1))]


def pouches():
    out = []; q, n, _ = ring("torso", MID, BELT, 60, 7.5)
    for x, w in ((-55, 34), (68, 34)): p, m = at_x(q, n, x); out += pouch(p - [0, 0, 8], m, w, 54, 15)
    for x, w in ((-87, 30), (90, 30)): p, m = at_x(q, n, x); out += pouch(p - [0, 0, 12], unit(m * [1, .2, 0]), w, 58, 13)
    p = np.array(P(-99, 506, 588)); n = unit((-1, -.22, .05)); out += [box_on(p, n, 40, 92, 17, 0, 4, None, (0, 0, 1.0), 6), box_on(p + n * 15 + [0, 0, 20], n, 43, 54, 4.5, 0, 2, None, (0, 0, 1.0), 6), lathe(p + n * 19.4 + [0, 0, 2], n, [(0, 4), (1.8, 3.4), (2.4, .1)], 10, q=(1, 1))]
    return join(out)


def kunai():
    """Tres kunais enfundados en el muslo izquierdo: argolla, mango trenzado y funda."""
    out = []
    for i, (x, col, ln) in enumerate(((93, 474, 0), (101, 487, -5), (105, 501, 3))):
        b = np.array(P(x, col, 556 + ln)); A = unit((.05, .02, 1)); n = unit((1, -.55, 0)); c = b + A * 58; t = np.linspace(0, 2 * np.pi, 16, endpoint=False); X_ = unit(np.cross(A, n))
        out.append(tube_mesh(c + 6.2 * (np.cos(t)[:, None] * X_ + np.sin(t)[:, None] * A), 1.9, 7, True, (0, 0)))
        out.append(lathe(b, A, [(0, 3.4)] + [(4 + 5 * k + d, r) for k in range(9) for d, r in ((0, 3.4), (2.5, 4.2))] + [(50, 3.6), (52, .1)], 10, q=(1, 0)))
        out.append(lathe(b - A * 6, A, [(0, .1), (0, 5.4), (6, 5.8), (7, .1)], 10, .8, n, q=(0, 0)))
        out.append(slab([(-6.5, 0), (6.5, 0), (7, -30), (4.5, -58), (-4.5, -58), (-7, -30)], 7.5, (b - A * 5 + n * .5, X_, A), 1.6, 30, (2, 0)))
        out.append(slab([(-3.6, 0), (3.6, 0), (0, -26)], 2.6, (b - A * 62 + n * .5, X_, A), 1.0, 25, (0, 0)))
    b = np.array(P(100, 487, 590)); n = unit((1, -.45, 0)); out.append(box_on(b + n * 2, n, 46, 11, 11, .04, 2, (2, 0)))
    return join(out)


# ---------------------------------------------------------------- rodilleras y tobilleras
KNEE_N = unit((.20, -1, .02))


def shell(o, n, outline, dome, thick, rim, X_=None, nr=7, flat=.12):
    """Placa abombada con marco: el contorno se achica hacia el centro y se levanta. q = (0 marco / 1 placa, altura)."""
    n = unit(n); X_ = unit(np.cross([0, 0, 1.0], n)) if X_ is None else X_; Y_ = np.cross(n, X_); o = np.asarray(o); e = np.array(outline, float); c = e.mean(0); g, q = [], []
    prof = [(1.0, -thick, 0), (1.0, 0, 0), (1 - rim * .15, rim * 14, 0), (1 - rim * .85, rim * 14, 0), (1 - rim, rim * 3, 0), (1 - rim * 1.05, rim * 3, 1)] + [(k, dome * (1 - (k / (1 - rim)) ** 2) + rim * 3, 1) for k in np.linspace(1 - rim * 1.6, .02, nr)]
    for k, h, w in prof:
        pt = c + (e - c) * k; bend = -flat * (pt[:, 0] ** 2) / 14; g.append(o + pt[:, :1] * X_ + pt[:, 1:] * Y_ + n * (h + bend)[:, None]); q.append(np.stack([np.full(len(pt), w), np.full(len(pt), k)], 1))
    return surface(np.array(g), True, 0, np.array(q), o - n * 30)


def dense(o, n=4):
    p = np.array(o, float); return np.concatenate([p[i] + (p[(i + 1) % len(p)] - p[i]) * np.linspace(0, 1, n, endpoint=False)[:, None] for i in range(len(p))])


def kneepad(sg):
    m = shell(np.array(P(80, 467, 693)), KNEE_N, dense([(-21, 32), (18, 32), (28, 10), (26, -14), (12, -31), (-14, -31), (-27, -12), (-27, 12)]), 10, 6, .19); return m if sg > 0 else mirrored(m)


def anklet(sg):
    A = np.array(ANKLE) * [1, 1, 0]; o = A + FOOT_DIR * 38 + [0, 0, 57]; n = unit(FOOT_DIR * .72 + np.array([0, 0, .72])); m = shell(o, n, dense([(-20, 24), (20, 24), (25, 2), (14, -17), (0, -24), (-14, -17), (-25, 2)], 3), 5, 7, .2, FOOT_SIDE, 5, .22); return m if sg > 0 else mirrored(m)


def knee_straps():
    """Correas azules que atan la rodillera y la canillera."""
    out = []
    for c, sl in ((672, .10), (716, -.12)): q, n, _ = ring("leg", (70, 514 - CX), lambda x: c + sl * (x - 72), 26, 2.0); out.append(strap(q, 11, 4, n))
    q, n, _ = ring("calf", (82, 538 - CX), lambda x: 787 + .1 * (x - 80), 26, 4.2); out.append(strap(q, 24, 3.4, n)); q, n, _ = ring("calf", (87, 538 - CX), lambda x: 872 + 0 * x, 26, 4.4); out.append(strap(q, 13, 3.4, n)); m = join(out); return join([m, mirrored(m)])


JOBS = {"pad.L": ("pad", (1,)), "pad.R": ("pad", (-1,)), "bracer.L": ("bracer", (1,)), "bracer.R": ("bracer", (-1,)), "backhand.L": ("backhand", (1,)), "backhand.R": ("backhand", (-1,)), "straps": ("straps", ()), "belts": ("belts", ()), "thigh": ("thigh", ()),
        "buckles": ("buckles", ()), "pouches": ("pouches", ()), "kunai": ("kunai", ()), "kneepad.L": ("kneepad", (1,)), "kneepad.R": ("kneepad", (-1,)), "anklet.L": ("anklet", (1,)), "anklet.R": ("anklet", (-1,)), "knee_straps": ("knee_straps", ())}
