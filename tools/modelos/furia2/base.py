"""Medidas de la Furia, en píxeles de los dibujos del grupo (mismo criterio que el Tali nuevo):
X = hacia la izquierda de Tali, Y = hacia atrás, Z = hacia arriba (0 = el piso)."""
import os, sys
sys.path.append(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "tali2"))
import numpy as np
import sdf
from sdf import *
from scipy.interpolate import PchipInterpolator, CubicSpline

FRONT_CX, BACK_CX, SIDE_CY, FLOOR = 496.0, 505.5, 455.0, 917.0


def zz(py):
    return FLOOR - np.asarray(py, dtype=np.float32)


def P(x, sx, row):
    """Punto a partir de su X y de dónde cae en el dibujo de costado."""
    return (float(x), sx - SIDE_CY, float(FLOOR - row))


def C(x, sx, row, r):
    return (*P(x, sx, row), r)


def unit(v):
    v = np.asarray(v, float)
    return v / np.linalg.norm(v)


# Articulaciones (lado izquierdo de Tali)
SHOULDER, ELBOW, WRIST = np.array(P(158, 440, 268)), np.array(P(206, 450, 388)), np.array(P(240, 386, 480))
HIP, KNEE, ANKLE = np.array(P(62, 432, 520)), np.array(P(103, 418, 688)), np.array(P(107, 494, 800))
BALL = np.array([126.0, -28.0, 26.0])
# Mano: hacia dónde van los dedos, hacia dónde queda el índice y para dónde mira la palma.
DOWN = unit([0.10, -0.40, -1.0])
FWD = unit(np.array([-0.30, -1.0, 0.10]) - DOWN * np.dot([-0.30, -1.0, 0.10], DOWN))
PALM = unit(np.cross(DOWN, FWD))
if PALM[0] > 0:
    PALM = -PALM
# Cola: X, costado, fila, radio.
TAIL = [(0, 478, 470, 50), (0, 520, 497, 52), (0, 566, 536, 51), (0, 610, 592, 49), (0, 640, 655, 46), (-3, 660, 722, 42), (-10, 682, 784, 38),
        (-26, 716, 830, 34), (-52, 756, 856, 29), (-88, 794, 866, 24), (-126, 824, 862, 18.5), (-160, 846, 846, 13), (-184, 856, 820, 8), (-196, 854, 790, 2.5)]


def tail_curve(n=8):
    """Puntos (x, y, z, radio) parejos sobre la cola."""
    t = np.array([(*P(x, sx, row), r) for x, sx, row, r in TAIL], float)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(t[:, :3], axis=0), axis=1))])
    c = CubicSpline(s, t)
    u = np.linspace(0, s[-1], (len(t) - 1) * n + 1)
    q = c(u); q[:, 3] = PchipInterpolator(s, t[:, 3])(u)
    return q, u


def tail_frame(at):
    """Centro, dirección, costado y lomo de la cola a cierta distancia del arranque."""
    q, u = tail_curve(10)
    pos = np.array([np.interp(at, u, q[:, i]) for i in range(4)])
    e = 3.0
    d = unit(np.array([np.interp(at + e, u, q[:, i]) - np.interp(at - e, u, q[:, i]) for i in range(3)]))
    ref = np.array([0.0, 0.62, 0.78]) if at < u[-1] * .55 else np.array([0, .25, 1.0])
    k = np.clip((at / u[-1] - .2) / .45, 0, 1)
    ref = unit(np.array([0, .9, .45]) * (1 - k) + np.array([-.15, -.1, 1.0]) * k)
    up = unit(ref - d * (ref @ d))
    return pos[:3], d, unit(np.cross(d, up)), up, pos[3], u[-1]


def rnd(seed):
    return np.random.default_rng(seed)


def zigzag(t, seed, n):
    """Borde rasgado: picos de distinto largo. t de 0 a 1 (cíclico), devuelve 0 a 1."""
    g = rnd(seed)
    x = np.sort((np.arange(n) + g.uniform(-.3, .3, n)) / n) % 1.0
    x = np.sort(x)
    h = np.where(np.arange(n) % 2 == 0, g.uniform(.0, .35, n), g.uniform(.6, 1.0, n))
    return np.interp(np.mod(t, 1.0), np.concatenate([[x[-1] - 1], x, [x[0] + 1]]), np.concatenate([[h[-1]], h, [h[0]]])).astype(np.float32)


def mirrored(m):
    v, f, n = m
    k = np.array([-1, 1, 1], np.float32)
    return v * k, f[:, ::-1].copy(), n * k


def spindle(p, a, b, r, flat=1.0, side=(1, 0, 0)):
    """Músculo: huso de a hasta b, con su parte más gorda (r) en el medio."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    T = unit(b - a); S_ = unit(np.asarray(side, float) - T * np.dot(side, T)); N_ = np.cross(T, S_)
    c = (a + b) / 2
    q = [p[i] - c[i] for i in range(3)]
    loc = [sum(q[i] * float(v[i]) for i in range(3)).astype(np.float32) for v in (S_, N_, T)]
    return ell(loc, (0, 0, 0), (r * flat, r, np.linalg.norm(b - a) / 2))
