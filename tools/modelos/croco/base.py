"""Medidas del Mercenario Croco (en píxeles de sus dibujos ya alineados, ver medidas.py)."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "comun"))
from forma import *

# Lado izquierdo (el derecho es el espejo): hombro, codo, muñeca, cadera, rodilla, tobillo.
SHOULDER, ELBOW, WRIST = P(112, 545, 290), P(165, 553, 408), P(212, 528, 507)
HIP, KNEE, ANKLE = P(58, 505, 560), P(80, 500, 712), P(98, 522, 885)
YAW = np.radians(26)                               # los pies apuntan hacia afuera
FOOT_DIR = np.array([np.sin(YAW), -np.cos(YAW), 0.0]); FOOT_SIDE = np.array([np.cos(YAW), np.sin(YAW), 0.0])
BALL = tuple(np.array(ANKLE) * [1, 1, 0] + FOOT_DIR * 62 + [0, 0, 14.0])

# Cola: centro (x, columna del dibujo izquierdo, fila) y radio.
TAIL = np.array([(0, 506, 512, 38), (0, 548, 552, 47), (0, 580, 600, 48), (0, 601, 648, 46), (-4, 624, 704, 42), (-32, 655, 764, 36.5), (-88, 692, 808, 29),
                 (-155, 730, 838, 20.5), (-205, 757, 864, 12.5), (-238, 774, 890, 6), (-250, 781, 904, 1.5)], float)
TAIL_C = spline([(*P(a, b, c), r) for a, b, c, r in TAIL], each=121)


def tail_at(q):
    """Para cada punto: índice sobre la curva, marco (hacia arriba y al costado) y radio."""
    from scipy.spatial import cKDTree
    c = TAIL_C[:, :3]; t = np.gradient(c, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True)
    up = np.array([0, .75, .66]) - t * (t @ np.array([0, .75, .66]))[:, None]; up /= np.linalg.norm(up, axis=1, keepdims=True)
    sd = np.cross(up, t)
    _, i = cKDTree(c).query(q)
    return i, up, sd, t


# Mano: sale de la muñeca; la palma mira hacia el muslo.
HAND = {"knuckle_row": 588, "fingers": []}
for col, r, ln in ((473, 8.2, .94), (489, 8.8, 1.0), (505, 8.4, .97), (519, 7.4, .86)):
    b = np.array(P(233, col + 4, 583)); HAND["fingers"].append([(b, r + 1.4), (b + np.array([2.5, -4, -20]) * ln, r + .4), (b + np.array([-3, -6, -37]) * ln, r - .8), (b + np.array([-10, -7, -47]) * ln, r - 2.4)])
THUMB = [(np.array(P(222, 490, 545)), 11.0), (np.array(P(208, 474, 566)), 9.6), (np.array(P(200, 465, 584)), 8.4), (np.array(P(197, 460, 596)), 6.2)]
