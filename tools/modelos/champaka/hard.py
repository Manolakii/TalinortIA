"""Piezas punto por punto de Champaka: cinto, correa, collar, vivos de las mangas, hongos y los hilos de micelio."""
from base import *
import body


def field(fn, lo, hi, step=2.4):
    x, y, z, info = grid(lo, hi, step); return fn((x, y, z)), info


def ring(d, info, axis, row_at, off, n=64, tilt=None):
    """Vuelta alrededor de un volumen: un punto por ángulo (0 = adelante) y su normal."""
    a = np.linspace(0, 2 * np.pi, n, endpoint=False); dirs = np.stack([np.sin(a), -np.cos(a), 0 * a], 1); o = np.stack([np.full(n, axis[0]), np.full(n, axis[1]), zz(row_at(a))], 1); return reach(d, info, o, dirs, 220, off), dirs, a


def smooth(c, k=1.5): return nd.gaussian_filter1d(c, k, axis=0, mode="wrap")


def waist():
    import garb
    return field(lambda p: np.minimum(garb.shorts_d(p), torso_d(p, 0)), (-126, 404 - CX, zz(520)), (126, 612 - CX, zz(440)))


def belt():
    d, info = waist(); c, n, a = ring(d, info, (0, -5), lambda a: 481 + 0 * a, 1.0); return strap(smooth(c, 2), 33, 5.0, n)


def loops():
    d, info = waist(); out = []
    for t in (-.52, .50):
        dr = np.array([[np.sin(t), -np.cos(t), 0]]); p = reach(d, info, np.array([[0, -5, zz(481)]]), dr, 220, 7.0)[0]; s = np.array([np.cos(t), np.sin(t), 0]); out.append(slab([(-6.5, -21), (6.5, -21), (6.5, 21), (-6.5, 21)], 5, (p, s, [0, 0, 1.0]), 1.4))
    return join(out)


def buckle():
    y = curve(FRONT, 481) - CX - 9; o = np.array([-1, y, zz(481.5)]); X_, Z_ = [1, 0, 0], [0, 0, 1.0]; R_ = lambda w, h, c: [(-w, -h + c), (-w + c, -h), (w - c, -h), (w, -h + c), (w, h - c), (w - c, h), (-w + c, h), (-w, h - c)]
    return join([slab(R_(26, 20, 4), 7, (o, X_, Z_), 1.8, q=(1, 0)), slab(R_(21, 15, 3), 3, (o + [0, -3.6, 0], X_, Z_), 1.2, q=(1, 1)), slab([(-5, 0), (0, -7), (5, 0), (0, 3)], 2, (o + [0, -5.4, 15], X_, Z_), .5, q=(2, 0)), slab([(-5, 0), (0, 7), (5, 0), (0, -3)], 2, (o + [0, -5.4, -15], X_, Z_), .5, q=(2, 0))])


def chest_line(pts, off, n):
    """Camino sobre el pecho: (x, fila) -> puntos sobre el pulóver, mirando adelante."""
    q = spline([(a, b, 0) for a, b in pts], 8, n); w = curve(WIDE, q[:, 1]) - 2; f, b = curve(FRONT, q[:, 1]) - CX, curve(BACK, q[:, 1]) - CX; m, h = (f + b) / 2, (b - f) / 2 - 2; y = m - h * (1 - np.clip(np.abs(q[:, 0]) / w, 0, .995) ** 2.35) ** (1 / 2.35)
    gx = np.sign(q[:, 0]) * (np.abs(q[:, 0]) / w) ** 1.35 / w; gy = -(np.abs(y - m) / h) ** 1.35 / h; nr = np.stack([gx, gy, 0 * gx], 1); nr /= np.linalg.norm(nr, axis=1, keepdims=True); return np.stack([q[:, 0], y, zz(q[:, 1])], 1) + nr * off, nr


def sling():
    c, n = chest_line([(-84, 300), (-50, 326), (0, 368), (50, 398), (88, 414)], .8, 34); m = strap(c, 17, 4.5, n, closed=False); i = 19; t = unit(c[i + 1] - c[i - 1]); w = np.cross(n[i], t)
    k = slab([(-9, -10), (9, -10), (9, 10), (-9, 10)], 4, (c[i] + n[i] * 5, t, w), 1.0, q=(7, 0)); return join([m, k])


def necklace():
    c, n = chest_line([(-46, 262), (-36, 281), (-20, 295), (0, 300), (20, 295), (36, 281), (46, 262)], 1.6, 40); out = [tube_mesh(c, 1.7, 6, q=(0, 0))]
    for x, r, L, w in ((-18, 296, 18, 6.0), (0, 300, 26, 7.5), (18, 296, 18, 6.0)):
        q, m = chest_line([(x - 1, r), (x, r), (x + 1, r)], 5.0, 3); o = q[1]; out.append(lathe(o, (-.1 * np.sign(x), -.12, -1), [(-3, 1.6), (0, 3.2), (L * .30, w), (L * .55, w * .92), (L * .85, w * .42), (L, .3)], 9, .72, crease=26, q=(1, 0)))
    return join(out)


def sleeve_ring(s, off, tilt=0.0, n=40):
    i = np.searchsorted(body.SL_S, s); o = body.SL_AX[i]; T = unit(body.SL_AX[i + 1] - body.SL_AX[i - 1]); T = unit(T + np.array([0, tilt, 0])); u = unit(np.cross(T, [0, 0, 1.0])); w = np.cross(T, u); a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    dirs = np.cos(a)[:, None] * u + np.sin(a)[:, None] * w; d, info = field(lambda p: body.sleeve_d(p, 5), (60, 460 - CX, zz(540)), (236, 620 - CX, zz(210))); return smooth(reach(d, info, o, dirs, 120, off)), dirs


def band():
    """Vivo marrón de la manga corta."""
    c, n = sleeve_ring(body.CUFF - 3, .6); return strap(c, 18, 5.0, n)


def armhole(sg):
    """Vivo de la sisa: un aro alrededor del hombro."""
    d, info = field(vest_d, (0, 396 - CX, zz(450)), (150, 628 - CX, zz(222))); a = np.linspace(0, 2 * np.pi, 48, endpoint=False); row = 322 - 74 * np.cos(a) ; y = 26 + 56 * np.sin(a) * np.interp(row, [248, 300, 396], [.95, 1.0, .80]); x = np.interp(row, [248, 262, 300, 350, 400], [121, 122, 112, 104, 101])
    o = np.stack([x, 0 * y + 26, 0 * y + zz(326)], 1); t = np.stack([x, y, zz(row)], 1) - o; t /= np.linalg.norm(t, axis=1, keepdims=True); c = reach(d, info, np.stack([0 * x + 2, y, zz(row)], 1), np.tile([1.0, 0, 0], (48, 1)), 150, 2.0); c[:, 0] = np.minimum(c[:, 0], x + 3); c = smooth(c); n = np.array([.8, 0, 0]) + t * .6; m = strap(c, 10, 4.0, n / np.linalg.norm(n, axis=1, keepdims=True)); return m if sg > 0 else mirrored(m)


# ---------------------------------------------------------------- hongos. q = (color * 10 + parte, ángulo): 0 a 1 abajo, 1 a 2 arriba (2 = el centro), 3 a 4 tronco
GOLD, MAUVE, BLUE, TEAL, RED, TAN, SHELF, RUST, BROWN = range(9)


def seam(m, rows, cols):
    """Cierra la luz donde se juntan la primera y la última columna."""
    n = m[2].copy(); i = np.arange(rows * cols).reshape(rows, cols); s = n[i[:, 0]] + n[i[:, -1]]; s /= np.linalg.norm(s, axis=1, keepdims=True) + 1e-9; n[i[:, 0]] = n[i[:, -1]] = s; return m[0], m[1], n, m[3]


def shroom(base, top, R, H, code, stem=None, seed=0, seg=14, bend=None, lean=None):
    """Hongo con tronco: base en el cuerpo, top = abajo del sombrero."""
    base, top = np.asarray(base, float), np.asarray(top, float); g = rnd(seed + 100); A = unit(top - base) if lean is None else unit(lean); stem = stem or R * .30; s = unit(np.cross(A, [.2, .9, .1])); w = np.cross(A, s); a = np.linspace(0, 2 * np.pi, seg + 1); wob = 1 + .07 * np.sin(2 * a + g.uniform(0, 6)) + .05 * np.sin(3 * a + g.uniform(0, 6)); dip = .10 * H * np.sin(2 * a + g.uniform(0, 6))
    prof = [(.16, .22, .0), (.04, .62, .5), (-.12, .95, .92), (-.05, 1.02, 1.0), (.14, .98, 1.12), (.42, .80, 1.35), (.70, .54, 1.6), (.90, .27, 1.82), (.97, .02, 2.0)]; gr = []; q = []
    for h, r, c in prof: gr.append(top + A * (h * H) + (r * R * wob)[:, None] * (np.cos(a)[:, None] * s + np.sin(a)[:, None] * w) + A * (dip * r)[:, None]); q.append(np.stack([np.full(len(a), code * 10 + c), a * R], 1))
    cap = seam(surface(np.array(gr), False, 0, np.concatenate(q), top + A * H * .3), len(prof), seg + 1); mid = (base + top) / 2 + (0 if bend is None else np.asarray(bend, float)); k = 7; path = spline([base, mid, top + A * H * .12], 4, k); rr = np.interp(np.linspace(0, 1, k), [0, .3, .8, 1], [stem * 1.55, stem, stem * .85, stem * 1.25])
    st = tube_mesh(path, rr, 7); st = (st[0], st[1], st[2], np.stack([np.full(len(st[0]), code * 10 + 3.5), st[3][:, 0]], 1)); return join([cap, st])


def shelf(at, out, width, depth, thick, code, up=(0, 0, 1), seed=0, n=17, scal=1.0):
    """Hongo de repisa: medio plato con el canto ondulado, agarrado de un costado."""
    at, D_ = np.asarray(at, float), unit(out); U = np.asarray(up, float); U = unit(U - D_ * (U @ D_)); X_ = np.cross(D_, U); g = rnd(seed + 300); a = np.linspace(-1.75, 1.75, n); w = 1 + scal * (.06 * np.sin(5 * a + g.uniform(0, 6)) + .04 * np.sin(9 * a + g.uniform(0, 6))); lift = scal * .22 * thick * np.sin(4 * a + g.uniform(0, 6))
    thick = thick * 1.45; prof = [(.0, .95, 2.0), (.30, 1.08, 1.75), (.58, .92, 1.5), (.82, .58, 1.25), (.96, .22, 1.06), (1.0, -.12, 1.0), (.90, -.36, .9), (.55, -.45, .5), (.0, -.95, .0)]; gr, q = [], []
    for r, h, c in prof: gr.append(at + X_ * (np.sin(a) * width / 2 * r * w)[:, None] + D_ * (np.cos(a) * depth * r * w)[:, None] + U * (h * thick + lift * r)[:, None]); q.append(np.stack([np.full(n, code * 10 + c), a * width * .5], 1))
    return surface(np.array(gr), False, 0, np.concatenate(q), at + D_ * depth * .4)


def on_hat(x, y, sink=3.0): r, _ = hat_top(np.array([x], float), np.array([y], float)); return np.array([x, y, float(zz(r[0])) - sink])


def hat_caps():
    out = [shroom((3, -4, zz(100)), (3, -4, zz(88)), 24, 21, GOLD, 9, 1, 18)]
    L = [(-32, -32, 14, 13, TAN, 14), (38, 24, 16, 16, MAUVE, 13), (26, -47, 12, 12, BLUE, 5), (74, -8, 14, 15, BLUE, 11), (55, -52, 11, 12, GOLD, 5), (-82, -22, 8, 8, RED, 9), (-14, -40, 7, 6, RED, 4), (22, -74, 9, 8, TAN, 8), (4, -96, 6, 6, TAN, 7), (62, 4, 12, 12, MAUVE, 5), (84, 20, 11, 11, GOLD, 4), (50, 50, 11, 10, TAN, 9), (28, 72, 8, 8, RED, 8),
         (-38, 36, 15, 14, BLUE, 13), (-60, 44, 10, 10, TAN, 9), (-34, 58, 8, 7, TAN, 8), (-30, 76, 7, 7, RED, 7), (-46, -10, 11, 12, GOLD, 4), (-52, -34, 8, 7, BLUE, 4), (-36, -62, 10, 9, TEAL, 7), (-50, -76, 8, 8, GOLD, 5), (-80, 20, 10, 10, RED, 5), (8, 44, 13, 12, TEAL, 8), (-88, 0, 7, 6, RED, 4), (94, 40, 7, 6, TAN, 6), (100, -24, 6, 6, TAN, 7), (-10, 62, 9, 8, GOLD, 6)]
    for i, (x, y, R, H, c, st) in enumerate(L):
        if R < 8: continue                                # de lejos, los chiquitos son ruido
        R, H = R * 1.28, H * 1.22; b = on_hat(x, y); v = unit([x - HAT[0], y - HAT[1], 0]); lean = unit(v * .38 + [0, 0, 1.0]); out.append(shroom(b, b + lean * (st + 3), R, H, c, None, i, 12))
    for i, (x, y, w, dp, c) in enumerate([(66, -40, 36, 17, SHELF), (78, -38, 42, 17, SHELF), (54, 58, 36, 18, RUST), (-24, -84, 26, 12, SHELF), (-70, -56, 24, 12, RUST), (-66, 60, 26, 13, RUST), (92, 8, 22, 11, SHELF)]):
        b = on_hat(x, y, 1.0 - 5 * (i == 1)); out.append(shelf(b, [x - HAT[0], y - HAT[1], 4], w, dp, 5.5, c, seed=i, n=11))
    return join(out)


def hat_vines():
    """Raicitas claras que bajan por el sombrero y se ramifican."""
    g = rnd(5); out = []
    for k in range(16):
        an = k / 16 * 2 * np.pi + g.uniform(-.1, .1); u0, u1 = (.14, 1.0) if k % 2 == 0 else (g.uniform(.3, .5), 1.0); n = 13; u = np.linspace(u0, u1, n); th = an + .30 * np.sin(u * 7 + g.uniform(0, 6)) * u + .16 * np.sin(u * 15 + g.uniform(0, 6)); R, _ = hat_rim(th); r = R * np.minimum(u, .985); x, y = HAT[0] + r * np.sin(th), HAT[1] - r * np.cos(th)
        row, _ = hat_top(x, y); c = np.stack([x, y, zz(row) + 1.6], 1); c[-1, 2] -= 4; rad = np.linspace(4.4 if k % 2 == 0 else 3.2, 2.0, n) * (1 + .15 * np.sin(u * 20 + k)); out.append(tube_mesh(c, rad, 6, q=(0, 0)))
        if k % 3 != 0:                                   # puente hasta la vecina
            m = 7; v = np.linspace(0, 1, m); um = g.uniform(.5, .85); th = an + v * (2 * np.pi / 16 * g.uniform(1.2, 2.2)); u_ = um + .10 * np.sin(v * np.pi) * g.choice([-1, 1]) + v * g.uniform(-.12, .12); R, _ = hat_rim(th); x, y = HAT[0] + R * u_ * np.sin(th), HAT[1] - R * u_ * np.cos(th); row, _ = hat_top(x, y); out.append(tube_mesh(np.stack([x, y, zz(row) + .8], 1), np.linspace(2.4, 1.6, m), 5, q=(0, 0)))
    for k in range(9):                                   # puntitas que asoman
        an, u = g.uniform(0, 6.28), g.uniform(.3, .9); R, _ = hat_rim(an); b = on_hat(HAT[0] + R * u * np.sin(an), HAT[1] - R * u * np.cos(an)); v = unit([np.sin(an), -np.cos(an), 2.2]); out.append(tube_mesh(np.stack([b, b + v * 6, b + v * 11 + [2, 0, 1]]), [2.8, 2.0, .8], 6, q=(0, 0)))
    return join(out)


def arm_field(): return field(body.arm_core, (-244, -100, zz(620)), (-34, 90, zz(224)), 3.0)


def on_arm(d, info, s, an, off=0.0):
    """Punto de la superficie del brazo de raíces: largo sobre el eje y ángulo (0 adelante, 90° afuera)."""
    s, an = np.atleast_1d(np.asarray(s, float)), np.radians(np.atleast_1d(np.asarray(an, float))); o = np.stack([np.interp(s, body._axs, body._ax[:, k]) for k in range(3)], 1); T = np.stack([np.interp(s + 3, body._axs, body._ax[:, k]) - np.interp(s - 3, body._axs, body._ax[:, k]) for k in range(3)], 1); T /= np.linalg.norm(T, axis=1, keepdims=True)
    f = np.array([0, -1.0, 0]) - T * (T @ np.array([0, -1.0, 0]))[:, None]; f /= np.linalg.norm(f, axis=1, keepdims=True); w = np.cross(T, f); w *= np.sign(-w[:, :1] + 1e-9); n = f * np.cos(an)[:, None] + w * np.sin(an)[:, None]; return reach(d, info, o, n, 90, off), n


body._ax, body._axs = _ax, _axs = __import__("base")._ax, __import__("base")._axs


def threads():
    """Hilos largos de micelio: del hombro al codo y del puño a los nudillos."""
    d, info = arm_field(); g = rnd(9); out = []
    for k in range(13):
        a0 = -70 + k * 27.7; n = 15; s = np.linspace(g.uniform(2, 26), g.uniform(120, 165), n); an = a0 + np.linspace(0, g.uniform(-40, 40), n) + 16 * np.sin(s / 17 + g.uniform(0, 6)); c, _ = on_arm(d, info, s, an, .6); c = nd.gaussian_filter1d(c, .8, axis=0, mode="nearest"); out.append(tube_mesh(c, np.linspace(4.4, 2.4, n), 6, q=(0, 0)))
    for k, f in enumerate(HAND_R):
        s0 = 255; n = 9; c, _ = on_arm(d, info, np.linspace(s0 - 40, s0 + 14, 5), [80 - 5 * k] * 5, .4); e = f[0][0] + np.array([-9.5, 0, 6]); c = np.concatenate([c, [e]]); c = spline(c, 3, n); out.append(tube_mesh(c, np.linspace(2.8, 2.2, n), 6, q=(0, 0)))
    return join(out)


def caps_up():
    """Hongos del hombro derecho."""
    S1 = [shelf((-116, 30, zz(318)), (-1, .02, .20), 90, 76, 12, SHELF, seed=1, n=19), shelf((-112, 22, zz(292)), (-1, .0, .34), 82, 68, 11, SHELF, seed=2, n=19), shelf((-108, 18, zz(270)), (-1, .0, .42), 66, 56, 9, SHELF, seed=3)]
    S1 += [shroom((-100, -12, zz(262)), (-123, 6, zz(219)), 31, 21, RED, 9, 4, 18, (6, -6, 0), (-.16, .08, 1)), shroom((-128, 36, zz(268)), (-154, 46, zz(248)), 22, 11, SHELF, 7, 5, 14, None, (-.12, .1, 1)), shroom((-90, -16, zz(266)), (-94, -12, zz(236)), 13, 12, BROWN, 5.5, 6), shroom((-116, 58, zz(282)), (-130, 74, zz(270)), 14, 8, SHELF, 5, 7, 12, None, (-.1, .2, 1))]
    S1 += [tube_mesh(spline([(-80, -26, zz(278)), (-77, -28, zz(255)), (-79, -24, zz(236))], 3), [6.5, 6, 5.5, 5, 4.5, 4, 2.6], 7, q=(BROWN * 10 + 3.5, 0))]
    d, info = arm_field()
    for i, (s, an, w, dp) in enumerate([(58, 120, 34, 22), (70, 100, 36, 24), (81, 128, 34, 22), (92, 106, 36, 22), (103, 124, 30, 18), (64, 72, 26, 16)]): p, n = on_arm(d, info, s, an, -4); out = n[0] * [1, 1, 0] + [0, 0, .10]; S1.append(shelf(p[0], out, w, dp + 4, 6, RUST if i % 2 else SHELF, seed=10 + i, n=11))
    return join(S1)


def caps_chest():
    return join([shelf((-73, -73, zz(r)), (-.15, -1, .12), w, dp, 5, RUST if i == 1 else SHELF, seed=30 + i, n=11) for i, (r, w, dp) in enumerate([(306, 25, 12), (317, 36, 15), (330, 17, 9)])])


def caps_fore():
    """Hongos del antebrazo derecho: campanitas de tallo largo atrás y repisas alrededor."""
    d, info = arm_field(); out = [shroom((-176, 44, zz(444)), (-226, 74, zz(396)), 17, 27, GOLD, 5.5, 40, 14, (4, 10, -10), (-.12, .05, 1)), shroom((-168, 48, zz(424)), (-211, 90, zz(357)), 9.5, 17, GOLD, 4, 41, 12, (-8, 12, -6), (.05, .1, 1)), shroom((-182, 42, zz(470)), (-240, 88, zz(434)), 11, 23, TEAL, 4.5, 42, 12, (0, 14, -10), (-.15, .1, 1)), shroom((-176, 48, zz(462)), (-206, 92, zz(452)), 9, 8, BROWN, 4, 43)]
    out.append(tube_mesh(spline([(-170, 50, zz(430)), (-196, 66, zz(396)), (-196, 62, zz(362))], 4), np.linspace(6, 2.2, 9), 7, q=(BROWN * 10 + 3.5, 0)))
    L = [(196, 100, 36, 28, 8, BLUE), (212, 112, 26, 18, 6, BLUE), (190, 142, 42, 26, 9, RED), (208, 158, 26, 16, 6, RUST), (222, 135, 26, 18, 5, BLUE), (198, 38, 28, 13, 5, TEAL), (210, 22, 14, 8, 4, TEAL), (236, 96, 44, 40, 9, SHELF), (262, 112, 36, 34, 9, RUST), (258, 8, 22, 14, 6, RED), (148, 40, 30, 14, 5, TAN), (158, 58, 26, 12, 5, SHELF), (166, 34, 32, 14, 5, TAN), (175, 52, 30, 14, 5, SHELF), (150, 76, 26, 13, 5, SHELF), (186, -30, 22, 12, 5, SHELF), (240, -20, 20, 10, 4, SHELF), (154, -160, 32, 16, 5, SHELF), (170, 178, 34, 16, 5, TAN), (188, -170, 26, 12, 4, TAN), (200, -145, 26, 12, 4, TEAL)]
    for i, (s, an, w, dp, th, c) in enumerate(L): p, n = on_arm(d, info, s, an, -3); out.append(shelf(p[0], n[0] * [1, 1, .2] + [0, 0, .12], w, dp + 3, th, c, seed=50 + i, n=11))
    return join(out)


def caps_sleeve():
    out = []
    for i, (row, w, dp) in enumerate([(296, 52, 24), (316, 56, 25), (338, 44, 22)]):
        x = np.interp(row, [280, 320, 362], [153, 176, 186]); out.append(shelf((x - 5, 27, zz(row)), (1, 0, .18), w, dp + 4, 7, SHELF, seed=80 + i, n=13))
    return join(out)


def leg_at(axis, row, an, k=.92):
    a = np.array(axis, float); r = FLOOR - a[:, 2]; c = np.array([np.interp(row, r, a[:, j]) for j in range(4)]); t = np.radians(an); n = np.array([np.sin(t), -np.cos(t), 0]); return c[:3] + n * c[3] * k, n


def caps_leg(s):
    ax_, L = (AXIS_R, [(748, -82, 88, 52, 11, SHELF), (772, 62, 40, 30, 8, RUST), (794, -58, 44, 26, 8, RUST), (796, -140, 46, 28, 8, SHELF), (822, 48, 34, 24, 7, SHELF), (846, -66, 48, 30, 9, SHELF), (862, 14, 30, 24, 7, SHELF), (888, -112, 54, 28, 8, RUST), (892, 70, 32, 22, 7, RUST), (806, 176, 40, 24, 8, RUST)]) if s == "R" else (AXIS_L, [(906, 150, 24, 20, 7, RUST), (749, 176, 20, 12, 5, SHELF), (842, 100, 24, 15, 6, SHELF), (786, -70, 24, 15, 6, RUST)])
    out = []
    for i, (row, an, w, dp, th, c) in enumerate(L):
        p, n = leg_at(ax_, row, an, .75); out.append(shelf(p, n + [0, 0, .10], w, dp + 9, th, c, seed=100 + i, n=13)); q, _ = leg_at(ax_, row + 24, an, .8)        # el tronquito de abajo
        out.append(tube_mesh(np.stack([q, (q + p) / 2 + n * dp * .28, p + n * (dp * .52) - [0, 0, 2]]), [w * .07, w * .10, w * .17], 7, q=(c * 10 + 3.5, 0)))
    return join(out)


JOBS = {**{n: (n, ()) for n in ("belt", "loops", "buckle", "sling", "necklace", "hat_caps", "hat_vines")}, "band.L": ("band", ()), "armhole.L": ("armhole", (1,)), "armhole.R": ("armhole", (-1,)), "threads.R": ("threads", ()), "caps_up.R": ("caps_up", ()), "caps_chest": ("caps_chest", ()), "caps_fore.R": ("caps_fore", ()), "caps_sleeve.L": ("caps_sleeve", ()), "caps_leg.L": ("caps_leg", ("L",)), "caps_leg.R": ("caps_leg", ("R",))}
