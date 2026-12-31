"""Lo duro de Stewie: caparazón de placas, borde de bloques, púas, dientes y garras."""
from base import *
import body


def shell():
    x, y, z, info = grid((-250, -285, 215), (250, 445, 606), 3.0); xx, yy = np.broadcast_arrays(x, y); X2, Y2 = xx[:, :, 0], yy[:, :, 0]; h, k = dome(X2, Y2)
    gx, gy = np.gradient(np.where(k < 1.12, h, np.nan), float(X2[1, 0] - X2[0, 0]), float(Y2[0, 1] - Y2[0, 0])); slope = np.sqrt(1 + np.nan_to_num(gx, nan=2.0) ** 2 + np.nan_to_num(gy, nan=2.0) ** 2); pts = np.stack([X2, Y2, h], -1).reshape(-1, 3).astype(np.float32)
    who, e, d1 = plate_edge(pts); e = e.reshape(h.shape); d1 = d1.reshape(h.shape); e = np.minimum(e, (1.02 - k) * 150)
    sm = lambda t: t * t * (3 - 2 * t); up = 15 * sm(np.clip(e / 13, 0, 1)) - 3.4 * np.exp(-((e - 25) / 2.6) ** 2) + 10 * np.clip(1 - d1 / 100, 0, 1)            # canto biselado, línea grabada y panza
    up = up + 1.6 * noise((X2, Y2, h), (26, 26, 26), 3) + .9 * noise((X2, Y2, h), (9, 9, 9), 4)
    top = (z - (h + up - 6)[:, :, None]) / slope[:, :, None]; a, r = polar(X2, Y2); side = (r - rim_r(a) * 1.02)[:, :, None]; zr = rim_z(a); low = (zr * np.clip(k, 0, 1) ** 2 + 300 * (1 - np.clip(k, 0, 1) ** 2) - 26)[:, :, None] - z
    return mesh(smax(smax(top, side, 6), low, 5), info, 1)


def rim():
    """Bloques del borde: cada uno una losa biselada, con un marco grabado."""
    x, y, z, info = grid((-285, -320, 175), (285, 482, 530), 2.7); shape = np.broadcast_shapes(x.shape, y.shape, z.shape); d = np.full(shape, 40.0, np.float32); g = rnd(4)
    ax_ = [np.broadcast_to(a, shape) for a in (x, y, z)]; lo, step = info
    for i, (c, T, Dn, U, half) in enumerate(rim_frames()):
        R = half + 52; s = tuple(slice(max(int((c[j] - R - lo[j]) / step), 0), int((c[j] + R - lo[j]) / step) + 2) for j in range(3)); q = [a[s] - c[j] for j, a in enumerate(ax_)]
        t, w, u = (sum(q[j] * v[j] for j in range(3)) for v in (T, Dn, U)); grow = 1 + g.uniform(-.04, .06); wide = 35 * grow; w = w - 5
        n1 = noise(q, (22, 22, 22), 30 + i); th = 17 + 2.4 * n1; ex, ey = half - 2.2 - np.abs(t) - .05 * (w - 0) * 0, wide - np.abs(w); e = np.minimum(ex, ey); b = 7.0
        top = u - th + 9 * np.clip(1 - e / 10, 0, 1) ** 1.4 + 2.6 * np.exp(-((e - 16) / 2.2) ** 2); bx = np.maximum(np.maximum(-ex, -ey), np.maximum(top, -u - 15)); d[s] = np.minimum(d[s], bx)
    return mesh(d, info, 0)


# ---------------------------------------------------------------- púas
def cone(at, n, size, lean=(0, .55, 0), wide=.44, seg=9):
    """Púa ancha de piedra, con cantos, que se inclina hacia atrás."""
    v = unit(np.array(n) + np.array(lean)); b = np.array(at) - np.array(n) * size * .16; m = b + unit(np.array(n) + np.array(lean) * .45) * size * .55; return spike([b, m, b + v * size * 1.12], [size * wide * 1.12, size * wide * .56, .8], seg, .84, (1, 0, 0) if abs(n[0]) < .8 else (0, 1, 0), 8, 0, 0, 8, .16)


def skin_at(fn, o, n):
    """Punto de la piel saliendo desde o hacia n."""
    t = np.arange(0, 150, .8); q = np.array(o)[:, None] + unit(n)[:, None] * t; d = fn([a.astype(np.float32) for a in q]); return q[:, np.flatnonzero(d < 0)[-1]]


def spines():
    g = rnd(9); out = []; tilt = lambda y: (0, .55, float(np.interp(y, [60, 340], [0, .75])))
    for y, s in zip(SPINE_Y, (62, 88, 100, 90, 68)): out.append(cone(on_dome(0, y + 6), dome_normal(0, y + 6), s, tilt(y), .47))
    for x, y, s in zip(SIDE_X, SIDE_Y, (70, 86, 88, 72)):
        for k in (1, -1): n = dome_normal(k * x * .84, y); out.append(cone(on_dome(k * x * .84, y + 8), n, s * g.uniform(.95, 1.05), (0, .5, .12 + tilt(y)[2] * .6), .47))
    # Púas chicas del borde de atrás.
    for i, (c, T, Dn, U, half) in enumerate(rim_frames()):
        if c[1] > 235: out.append(cone(c + U * 12 + Dn * 8, unit(U * .7 + Dn * .75), 34, (0, .2, .1), .42, 7))
    return join(out)


def crest():
    """Puntas de la cabeza, el cuello, los codos y la cola."""
    out = []
    for c, r, x, s in ((150, 216, 0, 15), (196, 200, 13, 18), (196, 200, -13, 18), (240, 190, 0, 24), (268, 198, 24, 25), (268, 198, -24, 25), (300, 208, 0, 24), (318, 236, 44, 24), (318, 236, -44, 24), (300, 262, 66, 22), (300, 262, -66, 22), (348, 226, 14, 20), (348, 226, -14, 20), (392, 238, 0, 20)):
        n = unit([x / 55, .25, 1.0 - abs(x) / 90]); out.append(cone(np.array(D(x, c, r)) - n * 2, n, s * 1.35, (0, .8, 0), .46, 7))
    for k in (1, -1):
        for x, y, z, s in ((268, -40, 206, 34), (262, -52, 236, 26), (262, -66, 160, 26)): 
            if k < 0: at = skin_at(lambda q: body.fore_d(q, False)[0], (205, -70, z - 20), (.75, .62, .1)); out.append(cone(at * [k, 1, 1], (k * .75, .62, .15), s, (0, .3, .35), .44, 7))
        for x, y, z, s in ((246, 318, 150, 24), (240, 332, 112, 22), (248, 304, 186, 22)): at = skin_at(body.hind_d, (182, 262, z), (.62, .78, .05)); out.append(cone(at * [k, 1, 1], (k * .62, .78, .1), s, (0, .2, .35), .44, 7))
    c = spline([(*a, r) for a, r in zip(TAIL, (50, 38, 27, 16, 4))], 8); t = np.gradient(c[:, :3], axis=0)
    for i in range(6, 31, 4):
        T = unit(t[i]); N_ = unit(np.array([0, -T[2], T[1]])); N_ = N_ * np.sign(N_[2])
        for s in ((0,) if i > 22 else (.55, -.55)): n = unit(N_ + np.array([s, 0, 0])); out.append(cone(c[i, :3] + n * c[i, 3] * .96, n, 22 - i * .3, tuple(T * .6), .42, 7))
    return join(out)


def ember_spikes():
    """Púas de la garra de brasa."""
    L = [((262, -84, 206), (.75, .25, .6), 66), ((282, -104, 158), (.95, .05, .25), 56), ((236, -128, 172), (.35, -.45, .85), 46), ((280, -148, 112), (.9, -.2, .35), 42), ((232, -40, 176), (.35, .85, .35), 40), ((262, -52, 128), (.7, .7, .1), 40), ((222, -166, 128), (.05, -.6, .8), 32)]
    return join([cone(skin_at(lambda q: body.fore_d(q, True)[0], np.array([214, -90 - (190 - a[2]) * .5, a[2]]), n), unit(n), s, (.1, .15, .35), .44) for a, n, s in L])


# ---------------------------------------------------------------- dientes y garras
def teeth(upper):
    """Dientitos por el borde del labio y los colmillos."""
    out = []; tab = LIP_UP if upper else LIP_LOW; g = rnd(3 if upper else 5); cs = np.linspace(100, 238, 10) if upper else np.linspace(118, 240, 10)
    for i, c in enumerate(cs):
        y = D(0, c, 0)[1]; zl = float(lip(tab, y)); w = np.interp(c, [58, 100, 128, 176, 232, 262], [2, 21, 33, 46, 55, 56]) if upper else np.interp(c, [98, 118, 140, 180, 232, 270], [4, 15, 27, 40, 50, 54]); big = 2.0 if (upper and i == 1) else (1.4 if i % 3 == 0 else 1.0) * g.uniform(.85, 1.15)
        for s in (1, -1): b = np.array([s * w, y, zl + (5 if upper else -5)]); dn = -1 if upper else 1; out.append(spike([b, b + [0, 0, dn * 9 * big], b + [-s * 1.0, -1, dn * 17 * big]], [5.2 * big ** .6, 3.8 * big ** .5, .4], 7, 1, None, 5))
    if not upper:
        for s in (1, -1): b = np.array(D(s * 52, 232, 392)); out.append(spike([b + [0, 6, -10], b + [s * 7, 0, 14], b + [s * 7, 8, 44]], [12.5, 9, .6], 10, 1, None, 8)); b = np.array(D(s * 17, 116, 418)); out.append(spike([b + [0, 2, -8], b + [s * 3, -5, 10], b + [s * 3, -3, 27]], [7.5, 5.5, .5], 9, 1, None, 7))
    return join(out)


def claws(which):
    if which == "ember": return join(body.claws_of(np.array(PAW) + np.array([6, -8, 8]), body.FORE_TOES, 1.28, 1.35))
    if which == "arm": return mirrored(join(body.claws_of(np.array(PAW), body.FORE_TOES)))
    m = join(body.claws_of(np.array(SOLE), body.HIND_TOES, 1.0, .9)); return m if which == "L" else mirrored(m)


JOBS = {"shell": ("shell", ()), "rim": ("rim", ()), "spines": ("spines", ()), "crest": ("crest", ()), "thorns": ("ember_spikes", ()), "teeth_up": ("teeth", (True,)), "teeth_low": ("teeth", (False,)),
        "claws_ember": ("claws", ("ember",)), "claws_arm": ("claws", ("arm",)), "claws_leg.L": ("claws", ("L",)), "claws_leg.R": ("claws", ("R",))}
