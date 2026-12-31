"""Piezas duras del Croco: dientes, ojos, monóculo, garras, crestas, cintos, funda, boleadoras, rastreador y espuelas."""
from base import *
import body, garb
from functools import lru_cache


@lru_cache(None)
def field(name):
    if name == "waist":
        x, y, z, info = grid((-150, 400 - CX, zz(600)), (150, 620 - CX, zz(470)), 3); return garb.leg_d((x, y, z)), info
    if name == "leg":
        x, y, z, info = grid((8, 400 - CX, zz(690)), (150, 600 - CX, zz(600)), 2.5); return garb.leg_d((x, y, z)) - 3.5, info
    if name == "boot":
        A = np.array(ANKLE) * [1, 1, 0]; x, y, z, info = grid((36, 410 - CX, 20), (190, 600 - CX, 110), 2.5); p = (x, y, z)
        return garb.boot_core(p, local(p, A, FOOT_SIDE, FOOT_DIR, np.array([0, 0, 1.0])))[0], info
    if name == "coat":
        x, y, z, info = grid((-130, 400 - CX, zz(480)), (130, 620 - CX, zz(420)), 3); return garb.torso((x, y, z), 8.5), info


def ring(name, origin, rows, n=64, off=0.0, a0=0.0, a1=2 * np.pi, closed=True):
    """Vuelta alrededor de una pieza. Ángulo 0 = adelante, crece hacia la izquierda. rows(punto x) -> fila."""
    a = np.linspace(a0, a1, n, endpoint=not closed); d = np.stack([np.sin(a), -np.cos(a), 0 * a], 1); o = np.array(origin, float); r = np.full(n, rows(np.zeros(1))[0] if callable(rows) else rows, float); f, info = field(name)
    for _ in range(4):
        q = reach(f, info, np.stack([np.full(n, o[0]), np.full(n, o[1]), zz(r)], 1), d, 170, off)
        r = rows(q[:, 0]) if callable(rows) else r
    q[:, 2] = zz(r); nr = nd.gaussian_filter1d(q, 1.2, axis=0, mode="wrap" if closed else "nearest"); t = np.gradient(nr, axis=0) if not closed else np.roll(nr, -1, 0) - np.roll(nr, 1, 0)
    nn = np.stack([-t[:, 1], t[:, 0], 0 * t[:, 0]], 1); nn *= np.sign((nn * d).sum(1))[:, None]; nn /= np.linalg.norm(nn, axis=1, keepdims=True)
    return nr, nn, a


def at_x(q, n, x, front=True):
    """Punto de una vuelta donde X vale x, adelante o atrás."""
    m = np.where((q[:, 1] < q[:, 1].mean()) == front)[0]; i = m[np.argmin(np.abs(q[m, 0] - x))]; return q[i], n[i]


def box_on(p, n, w, h, t, tilt=0.0, bevel=1.2, q=None, z_axis=(0, 0, 1.0), corner=0.0):
    """Placa rectangular apoyada en p, con n hacia afuera."""
    n = unit(n); X_ = unit(np.cross(z_axis, n)); Y_ = np.cross(n, X_); c, s = np.cos(tilt), np.sin(tilt); X2, Y2 = X_ * c + Y_ * s, -X_ * s + Y_ * c
    o = [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)]
    if corner: o = [(sx * (w / 2 - (corner if k else 0)), sy * (h / 2 - (0 if k else corner))) for sx, sy, k in ((-1, -1, 1), (1, -1, 1), (1, -1, 0), (1, 1, 0), (1, 1, 1), (-1, 1, 1), (-1, 1, 0), (-1, -1, 0))]
    return slab(o, t, (np.asarray(p) + n * t / 2, X2, Y2), bevel, 30, q)


# ---------------------------------------------------------------- cabeza
def teeth(up):
    out = []; L = ([(332, 6, 2.2), (341, 8, 2.8), (351, 12, 3.6), (367, 8, 2.8), (385, 13, 3.8), (399, 8, 2.8), (421, 12, 3.6), (433, 9, 3.0), (446, 6.5, 2.4)] if up else [(337, 7, 2.4), (360, 10, 3.0), (375, 7, 2.5), (393, 7, 2.5), (408, 11, 3.2), (427, 7, 2.4), (440, 6, 2.2)])
    for col, ln, r in L:
        row = float(curve(body.LIP, col)); w = float(body.half_at(col)) * (1.0 if up else .97)
        for s in (1, -1):
            b = np.array(P(s * (w - 1.6), col, row - 2 if up else row + 2)); e = np.array([s * 1.8, 0, -ln if up else ln]); e = e * 1.2; out.append(spike([b - e * .3, b + e * .5 + [s * .9, 0, 0], b + e], [r * 1.25, r * 1.05, .25], 7, .85, None, 5))
    for x, ln, r in (((15, 12, 3.4), (5.5, 6, 2.2)) if up else ((10.5, 7, 2.4),)):       # los de la punta
        for s in (1, -1):
            b = np.array(P(s * x, 327.5 + .012 * x * x, 201 if up else 205)); e = np.array([0, -1.5, -ln if up else ln]); out.append(spike([b - e * .3, b + e * .5, b + e], [r, r * .85, .25], 7, .85, None, 5))
    return join(out)


def eye(sg):
    return ball(body.EYE * [sg, 1, 1], 10.5, 20, 14)


def cyber():
    """Aro de metal oscuro del ojo izquierdo, con un párpado inclinado que le da la mirada."""
    E, n = body.EYE, body.EYE_N
    ring_ = lathe(E + n * 1, n, [(2, 19.5), (7, 19), (9.5, 16.5), (9.8, 13.5), (6.5, 9.5), (2, 8.5)], 26)
    lid = box_on(E + n * 9 + [0, 0, 9.5], n, 35, 8.5, 3.4, -.36, 1.4)
    parts = [ring_, lid]
    X_ = unit(np.cross([0, 0, 1.0], n)); Y_ = np.cross(n, X_)
    for a in (.4, 2.75, 3.9, 5.5): parts.append(lathe(E + n * 8.6 + (X_ * np.cos(a) + Y_ * np.sin(a)) * 16.8, n, [(0, 2.0), (1.8, 1.8), (2.1, .1)], 8))
    parts += [box_on(P(60, 466, 148), (1, -.12, .1), 26, 9, 4, .12, 1.2), lathe(P(61, 482, 150), (1, 0, .1), [(0, 5.5), (4.5, 5), (5, .1)], 12)]
    return join(parts)


def cyber_eye(): return ball(body.EYE + body.EYE_N * 2.0, 9.6, 20, 14)


def monocle():
    n = body.EYE_N * [-1, 1, 1]; E = body.EYE * [-1, 1, 1] + n * 8
    ring_ = lathe(E, n, [(-2, 13.6), (-2, 16.6), (.5, 17.8), (4, 17.4), (5.2, 15.6), (5.2, 13.6), (2, 13.2)], 30)
    T = np.array(P(-59, 459, 149)); parts = [ring_, box_on(T + [2, 0, 0], (-1, -.1, .05), 13, 14, 6, 0, 1.4), lathe(T - [3, 0, 0], (-1, 0, 0), [(0, 5.6), (5, 5.2), (6, .1)], 14)]
    parts.append(tube_mesh([T + [-3, 0, 2], P(-65, 474, 145), P(-68, 492, 145)], 1.9, 8)); parts.append(ball(P(-68, 493, 145), 2.8, 8, 6))
    parts.append(tube_mesh([T + [-4, 0, -5], P(-64, 459, 168), P(-65, 458, 184)], [2.2, 1.9, 1.2], 8))
    parts.append(tube_mesh([T + [-2, -4, 0], P(-54, 449, 150), E + n * 1 + unit(np.cross([0, 0, 1.0], n)) * -16], 2.4, 8))
    return join(parts)


def lens():
    n = body.EYE_N * [-1, 1, 1]; E = body.EYE * [-1, 1, 1] + n * 8
    v, f, nn, q = lathe(E, n, [(3.0, 13.6), (4.4, 10), (5.4, 5), (5.7, .05)], 30, crease=80)
    X_ = unit(np.cross([0, 0, 1.0], n)); Y_ = np.cross(n, X_); return v, f, nn, np.stack([(v - E) @ X_ / 13.6, (v - E) @ Y_ / 13.6], 1).astype(np.float32)


def crest():
    """Crestas del cogote y de la cola."""
    out = []
    for x, k in ((-25, .8), (0, 1.0), (25, .8)):
        for col, row in ((541, 152), (552, 168), (558, 184)):
            b = np.array(P(x, col - abs(x) * .28, row)); out.append(spike([b - [0, 6, 0], b + [0, 6, 4], b + [0, 11 * k, 7 * k]], [7.5 * k, 5.5 * k, .4], 8, .55, (0, .5, -1), 5))
    c = TAIL_C[:, :3]; s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]); at = 40.0
    while at < s[-1] - 14:
        i = int(np.searchsorted(s, at)); _, up, sd, t = tail_at(c[i:i + 1]); r = TAIL_C[i, 3]; up, sd, t = up[0], sd[0], t[0]; two = np.interp(at, [0, 230, 300], [.40, .30, 0]); h = np.interp(r, [3, 12, 30, 47], [7, 14, 19, 20])
        for a in ((two, -two) if two > .05 else (0,)):
            o = up * np.cos(a) + sd * np.sin(a); b = c[i] + o * (r - 2); out.append(spike([b - o * 5, b + o * h * .55 + t * h * .30, b + o * h + t * h * .85], [h * .62, h * .46, .3], 8, .42, t, 6))
        at += np.interp(r, [3, 12, 47], [11, 17, 26])
    return join(out)


def claws():
    out = []
    for pts in HAND["fingers"] + [THUMB]:
        a, b, r = np.asarray(pts[-2][0], float), np.asarray(pts[-1][0], float), pts[-1][1]; d = unit(b - a); inn = np.array([-.5, 0, -.35])
        out.append(spike([b - d * 3 + [.8, 0, 0], b + d * 7, b + d * 15 + inn * 5], [r * .92, r * .74, .3], 9, .8, None, 6))
    m = join(out); return join([m, mirrored(m)])


def toe_claws():
    A = np.array(ANKLE) * [1, 1, 0]; out = []
    for a1, ln in ((-27.3, 92), (1.05, 102), (30.4, 90)):
        b = A + FOOT_SIDE * a1 + FOOT_DIR * (ln + 3) + [0, 0, 11.5]; d = unit(FOOT_DIR + FOOT_SIDE * a1 / 170)
        out.append(spike([b - d * 5 + [0, 0, 1], b + d * 9 + [0, 0, -1.5], b + d * 20 + [0, 0, -9.5]], [8.4, 6.6, .4], 10, .9, None, 6))
    m = join(out); return join([m, mirrored(m)])


# ---------------------------------------------------------------- cintos
MID = (0, 505 - CX)
UPPER = lambda x: 498 + 0 * x
LOWER = lambda x: 521 - .165 * x


def belt_up():
    q, n, _ = ring("waist", MID, UPPER, 60, .5); parts = [strap(q, 22, 5, n)]
    for x, fr in ((-84, True), (-50, True), (-70, False), (40, False), (76, False)):
        p, m = at_x(q, n, x, fr); parts.append(box_on(p + m * 1, m, 9, 29, 6, 0, 1.4))
    return join(parts)


def belt_low():
    q, n, _ = ring("waist", MID, LOWER, 60, 4.5); parts = [strap(q, 29, 5, n)]
    p, m = at_x(q, n, 62); parts.append(box_on(p + m * 3, m, 11, 31, 4.5, .16, 1.2))
    p, m = at_x(q, n, 94); parts += [box_on(P(100, 446, 500), (.62, -.78, 0), 26, 40, 13, .06, 3), box_on(np.array(P(100, 446, 489)) + np.array([.62, -.78, 0]) * 12.4, (.62, -.78, 0), 29, 18, 3.4, .06, 1.4)]     # carterita
    p, m = at_x(q, n, -99, True); parts.append(box_on(p + m * 2, m, 20, 40, 5, .16, 1.5))              # de acá cuelga la funda
    # Tira de la funda que cruza el muslo.
    r, k, _ = ring("leg", (HIP[0] + 8, 500 - CX), lambda x: 636 + .19 * (110 - x), 44, .5); parts.append(mirrored(strap(r, 14, 4, k)))
    return join(parts)


def shells():
    """Cartuchos."""
    q, n, _ = ring("waist", MID, LOWER, 60, 9.0); out = []
    for x in (-87, -76, -65):
        p, m = at_x(q, n, x); ax_ = unit([-.16, 0, 1]); out.append(lathe(p + m * 2 - ax_ * 12, ax_, [(0, .1), (0, 5), (3, 5), (3.4, 4.4), (19, 4.4), (22, 4.2), (23.5, 2.5), (24, .1)], 10))
    q, n, _ = ring("waist", MID, UPPER, 60, 5.0)
    for x in (88, 82, 74):
        p, m = at_x(q, n, x, False); out.append(lathe(p + m * 2 - [0, 0, 12], (0, 0, 1), [(0, .1), (0, 4.6), (3, 4.6), (3.4, 4.2), (19, 4.2), (22, 2.8), (23, .1)], 10))
    return join(out)


def frame(p, n, w, h, bar, t, tilt):
    """Marco de hebilla."""
    n = unit(n); X_ = unit(np.cross([0, 0, 1.0], n)); Y_ = np.cross(n, X_); c, s = np.cos(tilt), np.sin(tilt); X2, Y2 = X_ * c + Y_ * s, -X_ * s + Y_ * c; o = np.asarray(p)
    out = [slab([(-w / 2, -bar / 2), (w / 2, -bar / 2), (w / 2, bar / 2), (-w / 2, bar / 2)], t, (o + Y2 * k * (h - bar) / 2 + n * t / 2, X2, Y2), 1.4, 30) for k in (-1, 1)]
    out += [slab([(-bar / 2, -h / 2 + bar * .8), (bar / 2, -h / 2 + bar * .8), (bar / 2, h / 2 - bar * .8), (-bar / 2, h / 2 - bar * .8)], t, (o + X2 * k * (w - bar) / 2 + n * t / 2, X2, Y2), 1.4, 30) for k in (-1, 1)]
    out.append(tube_mesh([o - X2 * w * .46 + n * t, o - X2 * w * .1 + n * (t + 1.2), o + X2 * w * .14 + n * t], [2.4, 2.4, 1.6], 8)); return join(out)


def metal():
    out = []; q, n, _ = ring("waist", MID, LOWER, 60, 10); p, m = at_x(q, n, 11); out.append(frame(p, m, 48, 42, 6.5, 5, .16))
    r, k, _ = ring("leg", (HIP[0] + 8, 500 - CX), lambda x: 636 + .19 * (110 - x), 44, 4.5); p, m = at_x(r, k, 74); out.append(mirrored(frame(p, m, 14, 18, 3, 3, 0)))
    for a, rd in ((0, 9.2), (.56, 7), (-.56, 7), (1.02, 6.6), (-1.02, 6.6)):                           # conchos del sombrero
        c = garb.crown_ring(np.array(a), 112.5); d = unit([np.sin(a), -np.cos(a), .10]); out.append(lathe(c + d * 2.4, d, [(0, rd), (1.6, rd), (2.2, rd * .84), (1.7, rd * .72), (2.8, rd * .45), (3.4, .1)], 16))
    for sg in (1, -1):                                                                              # tachas de los nudillos
        o = [ball(np.array(P(249, pts[0][0][1] + CX, 583)) , (2.2, 3.4, 4.0), 10, 7) for pts in HAND["fingers"]]; m_ = join(o); out.append(m_ if sg > 0 else mirrored(m_))
    f, info = field("coat")
    for x in (72, -72): out.append(lathe(reach(f, info, np.array([[x, 0, float(zz(455))]]), np.array([[0, -1.0, 0]]), 150, 0)[0], (0, -1, 0), [(0, 3.6), (1.6, 3.2), (2, .1)], 10))
    return join(out)


def spur(sg):
    A = np.array(ANKLE) * [1, 1, 0]; o = (A[0], A[1]); y0 = YAW; turn = lambda a: a + YAW            # ángulo desde la punta del pie
    out = []
    q, n, a = ring("boot", o, 892.0, 30, .6, turn(1.62), turn(2 * np.pi - 1.62), False); up = np.sin(np.linspace(0, np.pi, 30)); q[:, 2] = zz(906 - 9 * up); out.append(strap(q, 9, 3.6, n, False))
    tip = q[15] + n[15] * 3; back = -FOOT_DIR
    out.append(tube_mesh([tip, tip + back * 9 + [0, 0, 2], tip + back * 17 + [0, 0, 3]], [4, 3.4, 3], 8))
    t = np.linspace(0, 2 * np.pi, 16, endpoint=False); R = np.where(np.arange(16) % 2 == 0, 14.5, 7.2); out.append(slab(np.stack([R * np.cos(t), R * np.sin(t)], 1), 3.2, (tip + back * 20 + [0, 0, 3], back, np.array([0, 0, 1.0])), .8, 25))
    for k in (0, -1): out.append(lathe(q[k] - n[k] * 1, n[k], [(0, 8.2), (4.5, 7.8), (5.5, 6), (5.0, 4.6), (6.5, 3), (7, .1)], 14))
    m = join(out); return m if sg > 0 else mirrored(m)


def ankle_strap(sg):
    A = np.array(ANKLE) * [1, 1, 0]; q, n, _ = ring("boot", (A[0], A[1]), 896.0, 30, .6, YAW - 1.62, YAW + 1.62, False); u = np.sin(np.linspace(0, np.pi, 30)); q[:, 2] = zz(908 - 24 * u); f, info = field("boot")
    d = np.stack([np.sin(np.linspace(YAW - 1.62, YAW + 1.62, 30)), -np.cos(np.linspace(YAW - 1.62, YAW + 1.62, 30)), np.zeros(30)], 1); q = nd.gaussian_filter1d(reach(f, info, np.stack([np.full(30, A[0]), np.full(30, A[1]), q[:, 2]], 1), d, 120, .8), 1, axis=0)
    m = strap(q, 12, 3.6, n + [0, 0, .35], False); return m if sg > 0 else mirrored(m)


def holster():
    o = np.array(P(-127, 496, 668)); ax_ = unit([-.02, -.03, 1]); pr = [(0, .1), (1, 13), (4, 16), (40, 18), (78, 20), (108, 22.5), (118, 23.5), (120, 21.5), (117, 19.5), (86, 17), (84, .1)]
    body_ = lathe(o, ax_, pr, 22, 1.22, (1, 0, 0), 40)
    b = lathe(o + ax_ * 53, ax_, [(0, 19), (0, 21.5), (1, 22.5), (13, 23), (14, 22), (14, 19.5)], 22, 1.2, (1, 0, 0), 30)
    return join([body_, b, box_on(P(-112, 494, 560), (-1, 0, 0), 22, 60, 5, 0, 1.4)])


def cords():
    K = np.array(P(97, 443, 527)); k = np.array(P(106, 445, 527)); out = [ball(K + [4, -4, 0], (9, 7, 8), 10, 8)]
    B1, B2 = np.array(P(97, 432, 622)), np.array(P(130, 444, 612))
    out.append(tube_mesh(spline([K + [-2, -6, 0], P(93, 431, 570), B1 + [0, 0, 0]], 6), 2.3, 7)); out.append(tube_mesh(spline([K + [3, -7, 0], P(100, 429, 572), B1 + [1, -1, 0]], 6), 2.3, 7))
    out.append(tube_mesh(spline([k + [2, -5, 0], P(126, 441, 556), P(134, 441, 590), B2 + [1, 0, 0]], 6), 2.3, 7))
    out.append(tube_mesh(spline([k + [0, -7, 0], P(112, 434, 560), P(121, 436, 594), P(132, 442, 598), P(137, 446, 572), P(118, 446, 535)], 6), 2.3, 7))
    for b in (B1, B2): out.append(lathe(b - [0, 0, 6], (0, 0, 1), [(-4, 6.5), (0, 7.5), (4, 7), (6, 4.6), (12, 3.6), (13, .1)], 12))
    return join(out)


def bolas():
    out = []
    for c in (P(97, 432, 643), P(130, 444, 633)): out.append(ball(c, 16.5, 22, 15))
    return join(out)


def tracker():
    """Rastreador de recompensas: pantalla con marco de metal en el antebrazo izquierdo."""
    E, W = np.array(ELBOW), np.array(WRIST); T = unit(W - E); c = E + (W - E) * .79; n = unit(np.array([1, -.10, 0]) - T * (T @ np.array([1, -.10, 0]))); p = c + n * 23
    out = [box_on(p, n, 37, 66, 11, 0, 2.6, None, -T, 7)]
    o = box_on(p + n * 9.6, n, 27, 46, 2.6, 0, .6, (1, 1), -T, 3); out.append(o)
    out += [box_on(p + n * 10.4 - T * 28, n, 15, 3.4, 2, 0, .5, None, -T), box_on(p + n * 10.4 + T * 28, n, 12, 3.4, 2, 0, .5, None, -T), lathe(p + n * 4 + np.cross(T, n) * 18 - T * 12, np.cross(T, n), [(0, 4), (3.5, 3.6), (4, .1)], 10)]
    return join(out)


def tracker_straps():
    E, W = np.array(ELBOW), np.array(WRIST); T = unit(W - E); X_ = unit(np.cross(T, [0, 1.0, 0])); Y_ = np.cross(T, X_); out = []; a = np.linspace(0, 2 * np.pi, 28, endpoint=False)
    for t, r in ((.62, 26.5), (.95, 22.5)):
        n = np.cos(a)[:, None] * X_ + np.sin(a)[:, None] * Y_; q = E + (W - E) * t + r * np.cos(a)[:, None] * X_ + (r + 3.8) * np.sin(a)[:, None] * Y_; out.append(strap(q, 10, 4, n))
    return join(out)


JOBS = {"tooth_up": ("teeth", (True,)), "tooth_low": ("teeth", (False,)), "eye.R": ("eye", (-1,)), "cyber": ("cyber", ()), "cybereye": ("cyber_eye", ()), "monocle": ("monocle", ()), "lens": ("lens", ()), "crest": ("crest", ()),
        "claw_hand": ("claws", ()), "claw_foot": ("toe_claws", ()), "belt_up": ("belt_up", ()), "belt_low": ("belt_low", ()), "shells": ("shells", ()), "metal": ("metal", ()), "spur.L": ("spur", (1,)), "spur.R": ("spur", (-1,)),
        "astrap.L": ("ankle_strap", (1,)), "astrap.R": ("ankle_strap", (-1,)), "holster": ("holster", ()), "cords": ("cords", ()), "bolas": ("bolas", ()), "tracker": ("tracker", ()), "tstraps": ("tracker_straps", ())}
