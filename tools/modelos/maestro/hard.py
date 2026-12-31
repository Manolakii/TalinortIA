"""Piezas punto por punto del Maestro: pelo, barba, cejas, faja con nudo y tiras, y el paño rasgado de adelante."""
from base import *


# ---------------------------------------------------------------- mechones. q = (tono, largo de 0 a 1)
def tress(pts, r, tone=0.0, flat=.42, side=(1, 0, 0), rows=10, seg=8, blunt=.3):
    m = spike(pts, [r * .22, r, r * .86, r * .45, blunt], seg, flat, side, rows); m[3][:, 0] = tone; return m


def along_(tab, t, u, out=1.0, sg=1):
    """Punto sobre un volumen de pelo: t = de arriba a abajo (0 a 1), u = ángulo (0 = afuera del todo)."""
    a = np.array(tab, float); s = np.linspace(0, 1, len(a)); c = np.array([PchipInterpolator(s, a[:, k])(t) for k in range(5)]); d = np.array([PchipInterpolator(s, a[:, k])(min(t + .02, 1)) - PchipInterpolator(s, a[:, k])(max(t - .02, 0)) for k in range(3)]); T = unit(d); N_ = unit(np.cross(T, [1.0, 0, 0])) * sg; return c[:3] + np.array([1.0, 0, 0]) * np.sin(u) * c[3] * out + N_ * np.cos(u) * c[4] * out, N_


def beard():
    """Barba: un volumen con surcos y, encima, mechones largos que terminan en punta."""
    x, y, z, info = grid((-60, 352 - CX, zz(368)), (60, 440 - CX, zz(172)), 1.3); p = (x, y, z); row = FLOOR - z; d = limb(p, [(*a[:3], a[3] * k, a[4] * k) for a, k in zip(BEARD[:5], (.95, .93, .88, .78, .45))], 6); a = np.abs(x); d = smin(d, limb((a, y, z), [(*P(49, 436, 118), 3.5, 9), (*P(49, 430, 150), 5, 12), (*P(44, 418, 184), 8, 17), (*P(36, 404, 214), 11, 19)], 5), 8)
    d = d + 2.6 * np.abs(np.sin((x + 3 * noise(p, (30, 30, 60), 3)) / 5.2 * (1 + np.clip(row - 230, 0, 140) / 160))) - 1.2; lip = np.maximum(np.abs(x) - 24 + np.clip(row - 192, 0, 20) * .8, row - 199); d = smax(d, -lip, 3); return mesh(d, info, 1)


def beard_locks():
    g = rnd(4); out = []
    for k in range(44):
        u = np.linspace(-2.5, 2.5, 44)[k] + g.uniform(-.05, .05); t0 = g.uniform(.02, .30) if abs(u) < .9 else g.uniform(.0, .16); L = g.uniform(.40, .62); pts = [along_(BEARD, min(t0 + L * f, 1), u * (1 - .15 * f), o)[0] for f, o in ((0, .86), (.35, 1.02), (.7, 1.04), (1.0, .95 + g.uniform(0, .22)))]; pts = [q * [1, 1, 1] for q in pts]
        if 1.1 < abs(u) < 2: pts[-1] = pts[-1] + [np.sign(u) * g.uniform(3, 9), 0, 0]
        out.append(tress(pts, g.uniform(5.5, 8.0), g.uniform(-1, 1), .42, (np.cos(u), 0, 0)))
    for x0, r0, L in ((0, 300, 72), (-6, 288, 66), (7, 292, 62), (-13, 268, 60), (14, 270, 62)): out.append(tress([P(x0, 378, r0), P(x0 * 1.1, 378, r0 + L * .4), P(x0 * .9, 385, r0 + L * .75), P(x0 * .6, 393, r0 + L)], 6.5, g.uniform(-1, 1)))
    for s in (1, -1):                                    # bigotes, caídos a los costados de la boca
        for dx, dr, r, e in ((0, 0, 6.4, 0), (3, -3, 5.0, -14), (-2, 4, 5.4, 12)): out.append(tress([P(s * (9 + dx), 377, 170 + dr), P(s * (20 + dx), 379, 176 + dr), P(s * (31 + dx), 383, 196 + dr), P(s * (36 + dx), 379, 226 + dr), P(s * (32 + dx), 378, 256 + dr + e)], r, .6 + .2 * dx, .55, (0, -1, .3), 12))
        for dx, dc, L, r in ((0, 0, 118, 7.0), (2, 8, 138, 6.4), (-3, -9, 96, 6.6), (1, 16, 104, 6.0), (-6, -16, 84, 6.0)): out.append(tress([P(s * 38, 434 + .7 * dc, 98 + .15 * dc + g.uniform(-3, 3)), P(s * (49.5 + dx * .5), 430 + dc, 122), P(s * (53 + dx), 425 + dc, 152), P(s * (52 + dx), 416 + dc, 192), P(s * (52 + dx * 2), 410 + dc, 128 + L)], r, g.uniform(-1, 1), .5, (0, 1, 0), 11))                # patillas largas
    return join(out)


def brows():
    out = []
    for s in (1, -1):
        for k, (x0, x1, r0, r1, r) in enumerate(((8, 27, 124, 119, 4.2), (15, 38, 122, 119, 4.6), (23, 43, 119, 125, 4.2), (30, 49, 120, 133, 3.4))): fw = lambda x: 380 + .019 * max(x - 14, 0) ** 2; out.append(tress([P(s * x0, fw(x0), r0), P(s * (x0 + x1) / 2, fw((x0 + x1) / 2) - 2.5, min(r0, r1) - 2.5), P(s * x1, fw(x1) - .5, r1)], r, .5 - .3 * k, .62, (0, 0, 1), 7))
    return join(out)


def mane():
    """Pelo: un casquete fino desde la coronilla de atrás y una melena que cae sobre la espalda."""
    x, y, z, info = grid((-74, 420 - CX, zz(388)), (74, 650 - CX, zz(82)), 1.7); p = (x, y, z); row, col = FLOOR - z, y + CX; cap = smax(ell(p, HC, (53.5, 67, 60)), -(hair_line(np.abs(x), col, row)), 2); cap = np.maximum(cap, row - 176); d = smin(cap, limb(p, MANE, 8), 8)
    d = d + 2.0 * np.abs(np.sin((x + 9 * noise(p, (30, 50, 50), 3)) / 6.6)) * np.clip((row - 96) / 20, .25, 1) - 1.2; d = np.maximum(d, -(col - np.interp(row, [90, 130, 176, 230], [440, 430, 452, 520]))); return mesh(d, info, 1)


def hair_locks():
    g = rnd(8); out = []
    for k in range(64):
        u = np.linspace(-1.55, 1.55, 32)[k % 32] + g.uniform(-.06, .06); t0 = g.uniform(.0, .12) if k < 32 else g.uniform(.25, .48); L = g.uniform(.36, .56) * (1.15 if abs(u) < .8 else .9); pts = [along_(MANE, min(t0 + L * f, 1), u, o, -1)[0] for f, o in ((0, .88), (.35, 1.04), (.7, 1.06), (1.0, 1.0 + g.uniform(0, .30)))]
        pts[-1] = pts[-1] + [np.sign(u) * g.uniform(0, 12) * min(abs(u), 1), g.uniform(-1, 5), -g.uniform(0, 10)]; out.append(tress(pts, g.uniform(6.0, 9.0), g.uniform(-1, 1), .40, (np.cos(u) + .1, 0, 0), 10))
    for x0, L in ((0, 60), (-9, 74), (10, 66), (-20, 58), (21, 62), (-30, 46), (31, 50)): q = [along_(MANE, t, x0 / 40, 1.05, -1)[0] for t in (.62, .80, .95)]; q.append(q[-1] + [x0 * .25, 2, -L * .55]); out.append(tress(q, 7.5, g.uniform(-1, 1), .42))
    for a in np.radians(np.linspace(-78, 78, 19)):        # los que nacen en la corona y tapan la nuca
        on = lambda f, k: HC + np.array([52 * np.sin(a) * np.cos(f), 66 * np.cos(a) * np.cos(f), 59 * np.sin(f)]) * k
        out.append(tress([on(.62 + g.uniform(-.06, .06), .93), on(.36, 1.05), on(.02, 1.10) + [0, 4, 0], along_(MANE, g.uniform(.24, .34), a * 1.0, 1.10, -1)[0]], g.uniform(7.5, 9.5), g.uniform(-.8, 1), .40, (np.cos(a) + .1, -np.sin(a), 0), 10))
    for s in (1, -1):                                    # mechones de la sien que pasan por atrás de la oreja
        for dc, L, r in ((0, 86, 6.5), (12, 112, 6.5), (24, 96, 6)): out.append(tress([P(s * 36, 452 + .6 * dc, 100 + .5 * dc), P(s * 53, 466 + dc, 138), P(s * 62, 500 + dc, 180), P(s * 66, 528 + dc, 112 + L)], r, g.uniform(-1, 1), .5, (0, 1, 0)))
    return join(out)


# ---------------------------------------------------------------- faja
def sash():
    """Vueltas de tela encimadas. Adelante va sobre la túnica; atrás, sobre la bata."""
    x, y, z, info = grid((-136, 400 - CX, zz(508)), (136, 626 - CX, zz(422)), 1.4); p = (x, y, z); row = FLOOR - z; an = np.abs(around(x, y)); bk = np.clip((an - FLAP + .10) / .30, 0, 1); d = torso_d(p, 4.5 + 9.0 * bk)
    r2 = row + 3 * np.sin(x / 24 + .6) * (y < 0) + 2.4 * noise(p, (34, 34, 34), 4); k = (r2 - 431) / 17.2; f = k - np.floor(k); d = d - 3.8 * np.sin(np.clip(f, 0, 1) * np.pi) ** .55 - 1.2 * np.sin(np.floor(k) * 2.4); d = d + .9 * np.clip(np.sin(r2 * 1.1 + 2 * noise(p, 30, 5)), 0, 1)
    return mesh(np.maximum(d, np.maximum(z - zz(431), zz(499) - z)), info, 1)


KNOT = np.array(P(-12, 415, 464))


def knot():
    x, y, z, info = grid(KNOT - [34, 20, 30], KNOT + [34, 20, 30], .9); p = (x, y, z); d = ell(p, KNOT, (17, 13, 19)); d = d - 2.4 * np.abs(np.sin(((x - KNOT[0]) * .8 + (z - KNOT[2]) * .45) / 5.0)) + 1.5; d = smin(d, limb(p, [(*(KNOT + [-26, 5, 5]), 7, 5), (*KNOT, 11, 8), (*(KNOT + [26, 6, 3]), 7, 5)], 3), 3); return mesh(d, info, 1)


def ribbon(path, width, seed, twist=None, length=None, ragged=26, thick=3.0, n=34, tag=0.0):
    """Tira de tela con la punta rasgada: path = curva; twist = ángulo por punto (0 = plana mirando adelante o atrás)."""
    c = spline(path, 8, 60); s = np.linspace(0, 1, 60); tw = np.interp(s, np.linspace(0, 1, len(twist)), twist) if twist is not None else 0 * s; T = np.gradient(c, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); ln = np.linalg.norm(np.diff(c, axis=0), axis=1).sum()
    side = np.stack([np.cos(tw), np.sin(tw), 0 * tw], 1); side -= T * (side * T).sum(1)[:, None]; side /= np.linalg.norm(side, axis=1, keepdims=True); nrm_ = np.cross(side, T); wd = np.interp(s, [0, .10, .5, 1], [.62, .86, 1.0, 1.16]) * width / 2

    def place(u, v):
        ip = lambda a: np.stack([np.interp(v, s, a[:, k]) for k in range(3)], -1); w = np.interp(v, s, wd); q = u * 2 - 1; return ip(c) + ip(side) * (q * w)[..., None] + ip(nrm_) * (1.8 * np.sin(q * 4.2 + 1 + v * 5) * np.clip(v * 6, 0, 1))[..., None]
    return cloth(9, n, lambda u, v: (1 - ragged / ln * (1 - zigzag(u * .98, seed, 6)) - .004 - v) * ln, place, thick, lambda u, v: np.stack([tag + v * .999, u], 1))


def tails():
    """Las dos puntas del nudo y la lazada."""
    k = KNOT; out = [ribbon([k + [-6, -3, -10], k + [-14, -10, -60], k + [-10, -13, -118], k + [-14, -14, -176]], 23, 3, (.1, .3, -.1, .15), ragged=30), ribbon([k + [8, -2, -10], k + [17, -8, -50], k + [22, -11, -106], k + [18, -13, -236]], 25, 5, (-.1, -.3, .1, -.1), ragged=40, tag=1.0)]
    lp = spline([k + [-8, -4, -4], k + [-26, -12, -34], k + [-34, -12, -74], k + [-24, -14, -88], k + [-14, -15, -66], k + [-6, -8, -14]], 6); a = np.zeros((len(lp), 7, 3)); w = np.interp(np.linspace(0, 1, len(lp)), [0, .3, .6, 1], [6, 10.5, 10.5, 6])
    for i in range(len(lp)): a[i] = lp[i] + np.linspace(-1, 1, 7)[:, None] * w[i] * np.array([.35, -.94, .1])
    m = surface(a, False, 2.8, None, k + np.array([-20, -12, -50])); m[3][:, 0] = 2 + m[3][:, 0] * .99; return join(out + [m])


RIB = {"L": [(24, 610, 452), (40, 626, 500), (44, 644, 570), (52, 660, 640), (58, 676, 742)], "R": [(-28, 610, 452), (-46, 626, 500), (-50, 646, 580), (-62, 664, 660), (-70, 682, 780)]}


def back_ribbon(s): return ribbon([P(*a) for a in RIB[s]], 31, 11 if s == "L" else 14, (.0, .12, -.15, .1, -.1), ragged=46, n=44)


# ---------------------------------------------------------------- paño de la túnica, debajo de la faja
PANEL = 1.95                                                                      # hasta qué ángulo llega


def panel_low(an):
    q = np.full(np.shape(an), 640.0)
    for c, t, w in ((-.26, 792, .17), (-.05, 722, .10), (.20, 742, .14), (.05, 768, .08), (.52, 696, .16), (-.55, 676, .15), (.85, 674, .16), (-.90, 660, .17), (1.25, 690, .2), (-1.30, 676, .2), (1.65, 670, .2), (-1.65, 684, .2)): q = np.maximum(q, 612 + (t - 612) * np.clip(1 - np.abs(an - c) / (w * 1.5), 0, 1) ** .8)
    return q + 6 * (zigzag((an + 3.2) / 6.4, 6, 90) - .5)


def panel():
    def place(u, v):
        an = (u * 2 - 1) * PANEL; row = 488 + v * 310; w, f, b = section(np.asarray(zz(np.minimum(row, 520.0)))); s, c = np.sin(an), np.cos(an); k = 3 + 20 * v + (3.4 + 3 * v) * np.sin(an * 11 + 1 + .6 * np.sin(row / 70)) * np.clip(v * 4, 0, 1); m, h = (f + b) / 2, (b - f) / 2; r = (np.abs(s) ** 2.3 + np.abs(c) ** 2.3) ** (-1 / 2.3); return np.stack([(w + k * .7) * s * r, m - (h + k) * c * r, zz(row)], -1)
    return cloth(72, 30, lambda u, v: np.minimum(panel_low((u * 2 - 1) * PANEL) - (488 + v * 310), (np.hypot(((u * 2 - 1) * PANEL + .30) / .035, (488 + v * 310 - 716) / 12) - 1) * 6), place, 2.8, lambda u, v: np.stack([(u * 2 - 1) * PANEL, v * .999], 1), (0, 0, float(zz(560))))


JOBS = {**{n: (n, ()) for n in ("beard", "beard_locks", "brows", "mane", "hair_locks", "sash", "knot", "tails", "panel")}, "ribbon.L": ("back_ribbon", ("L",)), "ribbon.R": ("back_ribbon", ("R",))}
