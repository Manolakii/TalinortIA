"""Medidas del bastón de caminante del Maestro Uwey. Está acostado: la cabeza apunta a -Y y el origen (0, 0, 480) es
donde lo agarra. Mismas unidades que el cuerpo (píxeles de sus dibujos)."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "comun"))
from forma import *

ZH, K, HOLD = 480.0, .835, 505.0
at = lambda c, r, x=0.0: np.array([x, (r - HOLD) * K, (81 - c) * K + ZH], float)       # (costado, fila) del dibujo enderezado
# Recorrido de la rama: costado, fila, grosor y corrimiento.
PATH = [(62, 20, 33, 0), (58, 62, 25, 2), (56, 104, 24, 5), (40, 146, 25, 6), (34, 178, 24, 3), (54, 214, 25, -2), (82, 246, 24, -5), (82, 290, 22, -3), (76, 340, 20, 0), (77, 420, 18.5, 1), (81, 505, 18, 0), (86, 600, 17, 1), (97, 690, 16, 3), (113, 780, 17.5, 2), (110, 850, 15.5, -2), (104, 920, 14.5, -4), (117, 985, 15, -2), (124, 1060, 12.5, 1), (132, 1165, 11.5, 0)]
AXIS = np.array([(*at(c, r, x), g * K) for c, r, g, x in PATH])
CURVE = spline(AXIS, 24); TREE = cKDTree(CURVE[:, :3])
KNOTS = [(at(22, 158, 14), 17), (at(98, 238, -14), 18), (at(66, 108, -17), 13), (at(124, 782, 6), 11), (at(95, 922, -7), 9), (at(70, 330, 13), 10)]
WRAPS = [(372, 484), (500, 616)]                                                          # filas que cubren las vendas


def around(x, y, z):
    """Fila sobre el bastón, distancia al eje, ángulo y grosor de la rama ahí."""
    q = np.stack([np.ravel(x), np.ravel(y), np.ravel(z)], 1); i = TREE.query(q, workers=4)[1]; c = CURVE[i]; r = q - c[:, :3]; s = np.shape(x)
    return (q[:, 1] / K + HOLD).reshape(s), np.hypot(r[:, 0], r[:, 2]).reshape(s), np.arctan2(r[:, 0], r[:, 2]).reshape(s), c[:, 3].reshape(s)
