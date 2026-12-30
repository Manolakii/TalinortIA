"""Brazos con manos, pies con ojotas, vendas y muñequeras. Se arma el lado izquierdo y se espeja."""
import numpy as np
from sdf import *

SHOULDER = np.array([97.0, 22.0, zz(312)])
ELBOW = np.array([149.0, 30.0, zz(428)])
WRIST = np.array([189.0, 8.0, zz(520)])


def unit(v):
    v = np.asarray(v, float)
    return v / np.linalg.norm(v)


# Mano: hacia dónde van los dedos, hacia dónde queda el índice y para dónde mira la palma.
DOWN = unit([0.27, -0.10, -1.0])
FWD = unit(np.array([-0.18, -1.0, 0.05]) - DOWN * np.dot([-0.18, -1.0, 0.05], DOWN))
PALM = unit(np.cross(DOWN, FWD))
if PALM[0] > 0:
    PALM = -PALM
PALM_C = WRIST + DOWN * 32


def hand_point(f, d, p):
    return WRIST + FWD * f + DOWN * d + PALM * p


def fingers():
    """Cada dedo: lista de (punto, radio)."""
    out = []
    spec = [(15.5, 53, (22, 17, 14), 6.7), (5.0, 57, (25, 19, 15), 7.0), (-5.5, 55, (23, 18, 14), 6.7), (-15.0, 49, (18, 14, 12), 5.9)]
    for i, (f, base, lens, r) in enumerate(spec):
        a = hand_point(f, base, 0)
        ang = [0.16, 0.62, 1.0] if i < 3 else [0.24, 0.72, 1.1]
        pts = [(a, r + 0.6)]
        spread = FWD * (0.10 - 0.065 * i)
        for ln, an, k in zip(lens, ang, (1.0, 0.94, 0.84)):
            a = a + unit(DOWN * np.cos(an + i * 0.05) + PALM * np.sin(an + i * 0.05) + spread) * ln
            pts.append((a, r * k))
        out.append(pts)
    return out


def thumb():
    a = hand_point(12, 15, 4)
    b = hand_point(25, 33, 11)
    c = hand_point(29, 51, 16)
    e = hand_point(27, 65, 19)
    return [(a, 10), (b, 8.2), (c, 7.0), (e, 5.8)]


def arm(p):
    x, y, z = p
    s, e, w = SHOULDER, ELBOW, WRIST
    up, fo = e - s, w - e
    at = lambda a, b, t, off=(0, 0, 0): np.array(a + (b - a) * t + np.array(off), float)
    d = chain(p, [(*s, 27), (*at(s, e, 0.35), 24.5), (*at(s, e, 0.75), 20), (*e, 17.5)])
    d = smin(d, chain(p, [(*e, 17.5), (*at(e, w, 0.28), 20.5), (*at(e, w, 0.65), 16.5), (*w, 12.6)]), 5)
    d = smin(d, cone(p, at(s, e, 0.3, (-1, -7, 0)), at(s, e, 0.68, (0, -6, 0)), 19, 16), 5)     # bíceps
    d = smin(d, cone(p, at(s, e, 0.25, (4, 8, 0)), at(s, e, 0.7, (2, 7, 0)), 18, 13), 5)       # tríceps
    d = smin(d, cone(p, at(s, e, 0.86, (6, -7, 0)), at(e, w, 0.34, (7, -7, 0)), 10, 12), 5)      # antebrazo
    d = smin(d, cone(p, at(e, w, 0.06, (-6, 6, 0)), at(e, w, 0.45, (-4, 4, 0)), 10, 8), 5)
    d = smin(d, ell(p, at(e, e, 0, (1, 15, 2)), (8, 6, 10)), 9)                                 # codo
    d = smin(d, chain(p, [(*at(e, w, 0.5, (-1, -9, 0)), 4.5), (*at(e, w, 0.97, (0, -6, 0)), 3.6)]), 4)  # tendón
    d = smin(d, ell(p, at(w, w, 0, (7, 6, 3)), (6, 6, 7)), 4)                                   # huesito de la muñeca
    # Palma
    rot = np.stack([FWD, PALM, DOWN], 1)
    palm = box(p, hand_point(0, 32, 0.5), (21, 9.5, 24), rot, 9.4)
    d = smin(d, palm, 9)
    d = smin(d, ell(p, hand_point(13, 26, 7), (11, 11, 16)), 6)                                 # base del pulgar
    d = smin(d, ell(p, hand_point(-13, 30, 5), (9, 9, 16)), 6)
    global _bare
    _bare = d
    fs = None
    for pts in fingers():
        c = chain(p, [(*a, r) for a, r in pts])
        for a, r in pts[1:3]:
            c = smin(c, ell(p, a - PALM * 1.5, (r * 1.02,) * 3), 2)                             # nudillos
        fs = c if fs is None else smin(fs, c, 1.2)
        d = smin(d, ell(p, pts[0][0] - PALM * 4, (6.5, 6.5, 7.5)), 4)
    d = smin(d, fs, 4)
    d = smin(d, chain(p, [(*a, r) for a, r in thumb()]), 4.5)
    # Uñas: una plaquita apenas hundida del lado de afuera.
    for pts in fingers() + [thumb()]:
        a, r = pts[-1]
        b = pts[-2][0]
        t = unit(a - b)
        out = unit(-PALM - t * np.dot(-PALM, t)) if pts[0][1] < 9 else unit(FWD * 0.5 - PALM * 0.7 - t * np.dot(FWD * 0.5 - PALM * 0.7, t))
        c = a + out * (r * 0.86) + t * (r * 0.12)
        side = np.cross(t, out)
        nail = box(p, c, (r * 0.6, 1.2, r * 0.66), np.stack([side, out, t], 1), 1.1)
        d = smin(d, nail, 0.9)
    return d


def wrap(p, base, t0, t1, thick, seed):
    """Venda: capas inclinadas que se pisan, entre dos puntos del largo del brazo."""
    ax = unit(WRIST - ELBOW)
    s = (p[0] - WRIST[0]) * ax[0] + (p[1] - WRIST[1]) * ax[1] + (p[2] - WRIST[2]) * ax[2]
    tilt = s + 0.34 * (p[1] - WRIST[1]) + 0.16 * (p[0] - WRIST[0]) + 2.5 * noise(p, 22, seed)
    saw = (tilt / 11.5) % 1.0
    cross = ((s - 0.42 * (p[1] - WRIST[1])) / 19.0) % 1.0
    d = base - thick - 1.9 * saw - 1.0 * np.clip(cross * 3 - 2, 0, 1)
    edge = 1.6 * noise(p, 7, seed + 3)
    return np.maximum(d, np.maximum(t0 - s + edge, s - t1 + edge))


def cuff(p, s0, half, radius, thick, spikes):
    """Muñequera de cuero con pinchos: spikes = (ángulo, corrimiento, largo, radio)."""
    ax = unit(WRIST - ELBOW) * 0.6 + DOWN * 0.4
    ax = unit(ax)
    c = WRIST + ax * s0
    q = [p[i] - c[i] for i in range(3)]
    s = sum(q[i] * ax[i] for i in range(3))
    u = unit(np.cross(ax, [0, 1, 0.0]))
    v = np.cross(ax, u)
    a, b = sum(q[i] * u[i] for i in range(3)), sum(q[i] * v[i] for i in range(3))
    rad = np.sqrt((a / 0.96) ** 2 + (b / 1.06) ** 2)
    e0, e1 = np.abs(rad - radius) - thick, np.abs(s) - half
    band = np.sqrt(np.maximum(e0 + 1.2, 0) ** 2 + np.maximum(e1 + 1.2, 0) ** 2) + np.minimum(np.maximum(e0, e1) + 1.2, 0) - 1.2
    band = np.minimum(band, np.maximum(np.abs(rad - radius) - thick - 0.9, np.abs(np.abs(s) - half + 1.6) - 1.0))
    metal = np.full(band.shape, 20.0, np.float32)
    for ang, off, ln, r in spikes:
        dirv = u * np.cos(ang) + v * np.sin(ang)
        root = c + dirv * (radius + thick - 1.5) + ax * off
        metal = np.minimum(metal, cone(p, root, root + dirv * ln, r, 0.35))
        metal = np.minimum(metal, ell(p, root, (r * 1.35,) * 3))
    return band, metal


ANKLE = np.array([84.0, 22.0, zz(868)])
YAW = np.radians(13.0)


def foot_local(p):
    """Coordenadas del pie derecho: adelante = -Y, afuera = +X."""
    q = [p[0] - ANKLE[0], p[1] - ANKLE[1], p[2]]
    c, s = np.cos(YAW), np.sin(YAW)
    # adelante del pie: (sin(yaw), -cos(yaw)) en el mundo
    return [q[0] * c + q[1] * s, -q[0] * s + q[1] * c, q[2]]


SOLE = [(26, 17), (12, 21.5), (-25, 22), (-60, 29), (-88, 31), (-108, 25), (-119, 12)]


def sole_shape(p, grow=0.0):
    u, v = p[0], p[1]
    half = curve(SOLE, np.linspace(-119, 26, 60))
    w = np.interp(v, np.linspace(-119, 26, 60), half) + grow
    mid = np.interp(v, [-119, -80, -30, 26], [-3, 1.5, 1, 0])
    e = np.abs(u - mid) - w
    return smax(e * 0.93, smax(v - 33 - grow, -124 - grow - v, 1), 8)


def foot(p):
    q = foot_local(p)
    d = chain(q, [(0, 1, 106, 18), (0, 1, 92, 19), (0, 0, 68, 20.5), (0, -4, 48, 22)])
    d = smin(d, chain(q, [(0, 14, 34, 18), (0, -10, 32, 21), (1, -45, 27, 20), (1, -72, 23, 17)]), 10)
    d = smin(d, ell(q, (0, 18, 31), (17, 16, 18)), 7)
    d = smin(d, ell(q, (-17, 0, 66), (6, 9, 9)), 8)
    d = smin(d, ell(q, (17, 4, 61), (6, 9, 9)), 8)
    d = smin(d, chain(q, [(0, 15, 96, 5), (0, 18, 60, 5)]), 9)
    d = smin(d, chain(q, [(-14, -60, 22, 14), (12, -58, 21, 13)]), 8)
    toes = [(-17, -78, -106, 9.4), (-3, -82, -106, 6.8), (7.5, -79, -101, 6.4), (16.5, -74, -94, 6.0), (24, -68, -85, 5.6)]
    for tx, a, b, r in toes:
        t = chain(q, [(tx * 0.8, a + 12, 24, r), (tx, a - 6, 23.5, r * 0.94), (tx * 1.02, b, 21, r * 1.04)])
        d = smin(d, t, 2.4)
        d = smin(d, box(q, (tx * 1.02, b - r * 0.12, 21 + r * 0.93), (r * 0.58, r * 0.55, 1.0), None, 0.9), 0.9)
    return smax(d, 14.0 - p[2], 1.5)


def sandal(p):
    q = foot_local(p)
    s = sole_shape(q)
    z = p[2]
    top = 14.5 + 1.8 * np.clip((-q[1] - 85) / 35, 0, 1)
    sole = smax(s, np.maximum(-z, z - top), 2.5)
    sole = np.minimum(sole, smax(sole_shape(q, 1.4), np.abs(z - 5) - 2.2, 1.5))
    return sole


def ropes(p, foot_d):
    """Sogas de la ojota: salen de entre los dedos y abrazan el talón."""
    q = foot_local(p)
    paths = [[(-9.5, -96, 26), (-9, -84, 37), (-19, -62, 41), (-25, -34, 33), (-23, -8, 21)],
             [(-9.5, -96, 26), (-7, -83, 37), (11, -66, 40), (26, -40, 33), (26, -8, 21)],
             [(-23, -14, 21), (-21, 8, 42), (-11, 25, 58), (0, 30, 62), (11, 26, 58), (22, 8, 42), (26, -14, 21)]]
    d = np.full(p[0].shape, 30.0, np.float32)
    for pts in paths:
        pts = np.array(pts, float)
        t = np.linspace(0, 1, len(pts))
        from scipy.interpolate import CubicSpline
        c = CubicSpline(t, pts)(np.linspace(0, 1, 34))
        # Pegada a la piel: cada punto se corre hasta la superficie del pie.
        ln = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))])
        for i in range(len(c) - 1):
            a, b = c[i], c[i + 1]
            ba = b - a
            r = [q[0] - a[0], q[1] - a[1], q[2] - a[2]]
            tt = np.clip((r[0] * ba[0] + r[1] * ba[1] + r[2] * ba[2]) / (ba @ ba), 0, 1)
            o = [r[k] - tt * ba[k] for k in range(3)]
            dist = np.sqrt(o[0] ** 2 + o[1] ** 2 + o[2] ** 2)
            u = np.cross(unit(ba), [0, 0, 1.0]); u = unit(u); w = np.cross(unit(ba), u)
            ang = np.arctan2(o[0] * w[0] + o[1] * w[1] + o[2] * w[2], o[0] * u[0] + o[1] * u[1] + o[2] * u[2])
            twist = 0.75 * np.cos(2 * ang - (ln[i] + tt * (ln[i + 1] - ln[i])) * 0.55)
            d = np.minimum(d, dist - 4.0 - twist)
    # La soga sigue el empeine: nunca queda enterrada.
    snug = np.abs(foot_d - 2.6) - 3.2
    band = np.minimum(d, smax(d - 4.5, snug, 1.5))
    return band


def mirrored(m):
    v, f, n = m
    k = np.array([-1, 1, 1], np.float32)
    return v * k, f[:, ::-1].copy(), n * k


def build(which):
    if which == "arms":
        x, y, z, info = grid((62, -40, zz(664)), (256, 66, zz(276)), 1.0)
        p = [x, y, z]
        base = arm(p)
        a = mesh(base, info)
        out = {"arm.L": a, "arm.R": mirrored(a)}
        sub = np.s_[:, :, : int((664 - 440) / info[1])]
        q = [c[sub] for c in p]
        out["wrap.L"] = mesh(wrap(q, _bare[sub], -47, 37, 1.6, 2), info, 2)
        # Derecha: una sola muñequera. Izquierda: dos encimadas, llenas de pinchos.
        ring = [(a0, 0.0, 12.5, 3.9) for a0 in np.arange(0, 6.28, 6.2832 / 9)]
        band, metal = cuff(q, 0, 9, 17.0, 2.6, ring)
        out["cuff.R"] = mirrored(mesh(band, info))
        out["spikes.R"] = mirrored(mesh(metal, info, 0))
        rng = np.random.default_rng(3)
        r1 = [(a0 + rng.uniform(-.12, .12), rng.uniform(-1.5, 1.5), rng.uniform(12, 19), 3.7) for a0 in np.arange(0, 6.28, 6.2832 / 10)]
        r2 = [(a0 + .3 + rng.uniform(-.12, .12), rng.uniform(-1.5, 1.5), rng.uniform(11, 17), 3.6) for a0 in np.arange(0, 6.28, 6.2832 / 9)]
        b1, m1 = cuff(q, -8, 6, 20.5, 2.5, r1)
        b2, m2 = cuff(q, 6, 6.5, 20.0, 2.5, r2)
        out["cuff.L"] = mesh(np.minimum(b1, b2), info, 0)
        out["spikes.L"] = mesh(np.minimum(m1, m2), info, 0)
        return out
    x, y, z, info = grid((36, -116, -2), (146, 82, zz(806)), 1.0)
    p = [x, y, z]
    fd = foot(p)
    a, b, c = mesh(fd, info), mesh(sandal(p), info), mesh(ropes(p, fd), info)
    return {"foot.L": a, "foot.R": mirrored(a), "sole.L": b, "sole.R": mirrored(b), "rope.L": c, "rope.R": mirrored(c)}
