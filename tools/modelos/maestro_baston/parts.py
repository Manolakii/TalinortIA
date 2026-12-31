"""Piezas del bastón."""
from base import *


def field(step, lo, hi): return grid(lo, hi, step)


def wood():
    """Rama torcida: nudos, surcos de corteza y la punta de arriba quebrada y hueca."""
    x, y, z, info = grid((-46, AXIS[0, 1] - 26, ZH - 66), (46, AXIS[-1, 1] + 18, ZH + 76), 2.0); p = (x, y, z); d = chain(p, [(*c[:3], c[3]) for c in CURVE[::6]], 0)
    for c, r in KNOTS: d = smin(d, ell(p, c, (r * .95, r * 1.15, r * .95)), 9); 
    row, _, an, _ = around(x, y, z); an = an + row * .004
    d = d + 1.5 * np.abs(np.sin(an * 3.5 + 1.6 * noise(p, (30, 60, 30), 5))) - .9 + 1.6 * noise(p, (14, 46, 14), 6)
    for c, r in KNOTS:                                                                     # ojo del nudo
        o = unit(np.array([c[0], 0, c[2] - CURVE[TREE.query(c)[1]][2]])); e = c + o * r * .95; d = smax(d, -ell(p, e, (r * .42, r * .5, r * .42)), 2.5)
    top = y - (AXIS[0, 1] - 6 + 7 * noise(p, (9, 9, 9), 8)); d = smax(d, -top, 2); return mesh(smax(d, -ell(p, AXIS[0, :3] - [0, 12, 0], (15, 24, 15)), 3), info, 1)


def wrap(k):
    """Vendas encimadas en espiral."""
    a, b = WRAPS[k]; x, y, z, info = grid((-32, (a - HOLD) * K - 8, ZH - 40), (32, (b - HOLD) * K + 8, ZH + 44), 1.15); p = (x, y, z); row, r, an, g = around(x, y, z); u = (row + 11 * np.sin(an + k) + 4 * noise(p, (20, 20, 20), 3)) / 21.0; f = u - np.floor(u); d = r - g - 3.4 - 3.0 * (1 - f) - 1.2 * noise(p, (16, 16, 16), 4)
    v = (row - 26 * np.sin(an * 1.0 + 2.1 + k)) - (a + b) / 2; d = np.minimum(d, np.maximum(np.abs(v) - 13, r - g - 8.6)); wob = 5 * np.sin(an * 2 + k); return mesh(smax(d, np.maximum(a + wob - row, row - b - wob), 1.5), info, 1)


def strips():
    """Puntas sueltas de las vendas, caídas a lo largo del bastón."""
    out = []
    for pts, w, seed in (([(60, 470, -8), (44, 520, -10), (47, 590, -4), (38, 660, -8), (42, 742, -4)], 23, 3), ([(66, 604, 12), (58, 650, 16), (64, 712, 13), (60, 790, 16)], 22, 6), ([(100, 612, 4), (112, 650, 2), (113, 700, 6)], 15, 9)):
        c = spline([at(*q) for q in pts], 8, 40); s = np.linspace(0, 1, 40); T = np.gradient(c, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); tw = .5 * np.sin(s * 4 + seed); sd = np.stack([np.cos(tw), 0 * tw, np.sin(tw)], 1); sd -= T * (sd * T).sum(1)[:, None]; sd /= np.linalg.norm(sd, axis=1, keepdims=True); ln = np.linalg.norm(np.diff(c, axis=0), axis=1).sum(); wd = np.interp(s, [0, .15, .6, 1], [.6, .95, 1, .9]) * w / 2
        ip = lambda a, v, s=s: np.stack([np.interp(v, s, a[:, k]) for k in range(3)], -1)
        out.append(cloth(6, 26, lambda u, v, ln=ln, seed=seed: (1 - 46 / ln * (1 - zigzag(u * .98, seed, 5)) - .004 - v) * ln, lambda u, v, c=c, sd=sd, wd=wd, s=s, ip=ip: ip(c, v) + ip(sd, v) * ((u * 2 - 1) * np.interp(v, s, wd))[..., None], 2.4, lambda u, v: np.stack([v * .999, u], 1)))
    return join(out)


JOBS = {"wood": ("wood", ()), "wrap_a": ("wrap", (0,)), "wrap_b": ("wrap", (1,)), "strips": ("strips", ())}
