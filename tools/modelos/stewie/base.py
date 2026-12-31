"""Medidas de Stewie, la tortuga del Maestro Uwey. Usa el mismo lienzo que los demás, pero a otra escala: 615 puntos de alto."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "comun"))
from forma import *


def D(x, c, r):
    """Punto tomado del dibujo de costado: X, columna y fila del dibujo original."""
    return (float(x), (c - 755) * .68, (920 - r) * .68)


# Patas de la izquierda (la derecha es el espejo): hombro, codo, muñeca y apoyo; cadera, rodilla, tobillo y apoyo.
SHO, ELB, WRI, PAW = (142.0, -92.0, 305.0), (212.0, -58.0, 192.0), (212.0, -128.0, 84.0), (214.0, -182.0, 30.0)
HIP, KNEE, ANK, SOLE = (128.0, 262.0, 244.0), (178.0, 226.0, 150.0), (182.0, 284.0, 58.0), (184.0, 244.0, 28.0)

# ---------------------------------------------------------------- caparazón
APEX = (0.0, -10.0, 580.0)                                             # lo más alto de la cúpula
HALF_W, HALF_L, MID_Y = 232.0, 326.0, 92.0                             # borde visto de arriba
_a = np.linspace(-np.pi, np.pi, 1441); _v = np.stack([np.sin(_a), -np.cos(_a)], 1)          # 0 = adelante, + = su izquierda


def _reach(ang):
    t = np.linspace(20, 460, 6000)[:, None]; u, v = np.sin(ang) * t / HALF_W, (APEX[1] - np.cos(ang) * t - MID_Y) / HALF_L
    return np.linspace(20, 460, 6000)[np.argmin(np.abs(np.abs(u) ** 2.25 + np.abs(v) ** 2.25 - 1), 0)]


_R = np.concatenate([_reach(c) for c in np.array_split(_a, 24)]); _R = nd.gaussian_filter1d(_R, 5, mode="wrap")
_Y = APEX[1] - np.cos(_a) * _R
_Z = PchipInterpolator([-240, -210, -150, -78, -10, 71, 173, 300, 420], [488, 474, 440, 396, 346, 306, 278, 264, 252])(np.clip(_Y, -240, 420)); _Z = nd.gaussian_filter1d(_Z, 9, mode="wrap")
rim_r = lambda a: np.interp(a, _a, _R).astype(np.float32)
rim_z = lambda a: np.interp(a, _a, _Z).astype(np.float32)
power = lambda a: np.interp(np.abs(a), [0, .7, 1.4, 2.2, np.pi], [1.75, 1.9, 2.3, 2.5, 2.5]).astype(np.float32)


def polar(x, y): return np.arctan2(x, -(y - APEX[1])), np.hypot(x, y - APEX[1])


def dome(x, y):
    """Altura de la cúpula en (x, y) y qué tan cerca del borde está (1 = borde)."""
    a, r = polar(x, y); k = r / rim_r(a); zr = rim_z(a); return zr + (APEX[2] - zr) * (1 - np.clip(k, 0, 1.3) ** power(a)), k


def on_dome(x, y): return np.array([x, y, float(dome(np.float64(x), np.float64(y))[0])])


def dome_normal(x, y, e=6.0):
    f = lambda i, j: float(dome(np.float64(i), np.float64(j))[0]); return unit([-(f(x + e, y) - f(x - e, y)) / (2 * e), -(f(x, y + e) - f(x, y - e)) / (2 * e), 1.0])


# Placas grandes: una hilera por el lomo y una de cada lado, trabadas como panal.
SPINE_Y, SIDE_Y, SIDE_X = (-190, -72, 62, 202, 334), (-146, -6, 136, 272), (128, 164, 168, 142)
PLATES = np.array([on_dome(0, y) for y in SPINE_Y] + [on_dome(s * x, y) for x, y in zip(SIDE_X, SIDE_Y) for s in (1, -1)])
N_RIM = 24


def plate_edge(pts):
    """A qué placa pertenece cada punto y cuánto le falta para la junta."""
    d1 = np.full(len(pts), 1e9, np.float32); d2 = d1.copy(); who = np.zeros(len(pts), np.int16)
    for i, c in enumerate(PLATES):
        d = np.linalg.norm(pts - c.astype(np.float32), axis=1) * (.93 if i >= len(SPINE_Y) else 1.0); near = d < d1; d2 = np.where(near, d1, np.minimum(d2, d)); d1 = np.where(near, d, d1); who[near] = i
    return who, (d2 - d1) * .55, d1


def rim_frames():
    """Los bloques del borde: centro, ejes (a lo largo, hacia abajo y afuera, hacia arriba) y medio largo."""
    a = np.linspace(-np.pi, np.pi, 4001); pts = np.stack([np.sin(a) * rim_r(a), APEX[1] - np.cos(a) * rim_r(a), rim_z(a)], 1); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]); out = []; L = s[-1] / N_RIM
    for i in range(N_RIM):
        at = lambda t: np.array([np.interp(t % s[-1], s, pts[:, k]) for k in range(3)])
        c = at((i + .5) * L + s[-1] * 0); T = unit(at((i + .5) * L + 14) - at((i + .5) * L - 14)); an = np.arctan2(c[0], -(c[1] - APEX[1])); O = np.array([np.sin(an), -np.cos(an), 0.0]); O = unit(O - T * (O @ T))
        steep = np.interp(abs(an), [0, .8, 1.6, np.pi], [.62, .95, 1.02, .74]); B = unit(np.cross(T, O)); B = B * np.sign(B[2]); down = O * np.cos(steep) - B * np.sin(steep); out.append((c, T, unit(down), unit(O * np.sin(steep) + B * np.cos(steep)), L / 2))
    return out


def worley(p, size, seed, keep=1.0):
    """Verrugas: cuánto falta para el centro de la más cercana (0 = centro), con tamaños distintos. keep: qué parte queda."""
    pts = np.stack([np.ravel(np.broadcast_to(a, p[2].shape if np.ndim(p[2]) else np.shape(a))) for a in p], 1).astype(np.float32) / size; g0 = np.floor(pts); best = np.full(len(pts), 9.0, np.float32)
    for a in (-1, 0, 1):
        for b in (-1, 0, 1):
            for c in (-1, 0, 1):
                cc = g0 + [a, b, c]; h = np.sin(cc @ np.array([12.99, 78.23, 37.72]) + seed) * 43758.5453; h -= np.floor(h); o = cc + .2 + .6 * np.stack([h, (h * 17.3) % 1, (h * 91.7) % 1], 1); big = .26 + .30 * ((h * 53.1) % 1)
                best = np.minimum(best, np.where((h * 7.7) % 1 < keep, np.linalg.norm(pts - o, axis=1) / big, 9.0))
    return best.reshape(np.shape(p[2]) if np.ndim(p[2]) else np.shape(p[0])).astype(np.float32)


def warts(d, p, size, seed, high, keep=1.0, where=1.0):
    """Suma verrugas redondas a la piel (solo cerca de la superficie, que es donde importa)."""
    near = np.abs(d) < high * 2.5 + 4; q = [np.broadcast_to(a, d.shape)[near] for a in p]; w = worley(q, size, seed, keep); k = np.clip(1.15 - w, 0, 1) ; k = np.sqrt(np.clip(1 - (1 - k) ** 2, 0, 1)); out = d.copy(); out[near] -= high * k * (np.broadcast_to(where, d.shape)[near] if np.ndim(where) else where); return out


# ---------------------------------------------------------------- cabeza
EYE = np.array(D(45, 186, 260)); EYE_R = 15.0
HINGE = D(0, 292, 346)
LIP_UP = [(58, 384), (80, 372), (98, 338), (130, 326), (170, 322), (215, 322), (262, 338), (278, 352)]          # borde de la boca de arriba (columna y fila del dibujo)
LIP_LOW = [(98, 398), (108, 420), (140, 428), (180, 420), (220, 400), (262, 362), (280, 350)]                     # y de la mandíbula
def lip(table, y): c, r = np.array(table, float).T; return (920 - np.interp(y / .68 + 755, c, r)) * .68
TAIL = [(0, 372, 232), (0, 416, 190), (0, 456, 160), (0, 494, 150), (0, 532, 166)]
NECK = [D(0, 312, 306), D(0, 400, 322), D(0, 500, 356), D(0, 610, 392)]
