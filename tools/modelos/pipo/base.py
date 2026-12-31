"""Medidas del General Pipo (en píxeles de sus dibujos ya alineados, ver medidas.py)."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "comun"))
from forma import *

# Lado izquierdo (el derecho es el espejo): hombro, codo, muñeca, cadera, rodilla, tobillo.
SHOULDER, ELBOW, WRIST = P(130, 548, 272), P(202, 576, 412), P(242, 526, 541)
HIP, KNEE, ANKLE = P(62, 497, 560), P(98, 500, 716), P(122, 532, 888)
YAW = np.radians(19)                               # los pies apuntan hacia afuera
FOOT_DIR = np.array([np.sin(YAW), -np.cos(YAW), 0.0]); FOOT_SIDE = np.array([np.cos(YAW), np.sin(YAW), 0.0])
BALL = tuple(np.array(ANKLE) * [1, 1, 0] + FOOT_DIR * 78 + [0, 0, 20.0])
FLAT_A = np.array(ANKLE) * [1, 1, 0]

# Mano: sale de la muñeca con la palma hacia el muslo. Dedos: base, dos nudillos y punta (con su radio).
HAND = {"fingers": []}
for col, r, ln in ((482, 10.6, .95), (503, 11.4, 1.0), (524, 11.0, .97), (543, 9.8, .88)):
    b = np.array(P(272, col, 598)); HAND["fingers"].append([(b, r + 1.6), (b + np.array([1, -3, -25]) * ln, r + .6), (b + np.array([-17, -5, -43]) * ln, r), (b + np.array([-38, -6, -48]) * ln, r - 1.6)])
THUMB = [(np.array(P(236, 498, 562)), 14.5), (np.array(P(219, 482, 578)), 12.5), (np.array(P(212, 474, 600)), 11.0), (np.array(P(211, 470, 616)), 8.8)]

# Torso: medio ancho, frente y espalda por fila (el cuerpo; las placas van por encima).
WIDE = [(205, 62), (225, 82), (250, 100), (290, 112), (340, 117), (380, 112), (430, 105), (475, 107), (510, 113), (545, 117), (585, 116), (620, 112)]
FRONT = [(205, 452), (225, 432), (250, 410), (290, 394), (340, 389), (380, 390), (430, 393), (475, 393), (510, 394), (545, 404), (585, 418), (620, 430)]
BACK = [(205, 586), (225, 600), (250, 606), (290, 608), (340, 604), (380, 598), (430, 588), (475, 584), (510, 586), (545, 592), (585, 592), (620, 582)]


def section(z):
    r = FLOOR - z; return curve(WIDE, r), curve(FRONT, r) - CX, curve(BACK, r) - CX


def torso_d(p, off=0.0, n=2.3):
    w, f, b = section(p[2]); w, m, h = w + off, (f + b) / 2, (b - f) / 2 + off
    return ((np.abs(p[0] / w) ** n + np.abs((p[1] - m) / h) ** n) ** (1 / n) - 1) * np.minimum(w, h)


def turn_of(x, y, z):
    """Ángulo alrededor del torso: 0 adelante, pi / 2 el costado, pi atrás (igual de los dos lados)."""
    w, f, b = section(z); return np.arctan2(np.abs(x) / w, -(y - (f + b) / 2) / ((b - f) / 2))


THIGH = [(*P(60, 497, 525), 57, 74), (*P(68, 494, 570), 62, 75), (*P(80, 493, 625), 60, 71), (*P(91, 496, 680), 51, 62), (*P(98, 502, 716), 45, 55)]
SHIN = [(*P(98, 505, 700), 46, 54), (*P(106, 518, 750), 54, 66), (*P(113, 522, 800), 53, 60), (*P(119, 526, 850), 47, 53), (*P(122, 530, 890), 44, 52)]


def thigh_d(p, off=0.0): return limb(p, [(*a[:3], a[3] + off, a[4] + off) for a in THIGH], 8, 2.2)
def shin_d(p, off=0.0): return limb(p, [(*a[:3], a[3] + off, a[4] + off) for a in SHIN], 8, 2.2)


# Antebrazo: marco propio (u hacia afuera, v hacia adelante, t a lo largo).
_E, _W = np.array(ELBOW), np.array(WRIST); ARM_T = unit(_W - _E); ARM_L = float(np.linalg.norm(_W - _E))
ARM_U = unit(np.array([1.0, -.12, 0]) - ARM_T * (ARM_T @ np.array([1.0, -.12, 0]))); ARM_V = -np.cross(ARM_T, ARM_U); ARM_V = ARM_V * -np.sign(ARM_V[1])


def fore_d(p, off=0.0):
    L = lambda t: _E + (_W - _E) * t; return limb(p, [(*L(-.06), 43 + off, 46 + off), (*L(.12), 46 + off, 48 + off), (*L(.5), 41 + off, 45 + off), (*L(.95), 33 + off, 37 + off), (*L(1.06), 32 + off, 36 + off)], 6, 2.2)


def arm_uvt(p):
    q = [p[i] - _E[i] for i in range(3)]; return [sum(q[i] * a[i] for i in range(3)) for a in (ARM_U, ARM_V, ARM_T)]


def upper_d(p, off=0.0):
    S_, E = np.array(SHOULDER), _E; L = lambda t: S_ + (E - S_) * t
    return limb(p, [(*(L(0) + [-22, -4, 2]), 44 + off, 56 + off), (*(L(.25)), 47 + off, 55 + off), (*L(.65), 50 + off, 54 + off), (*L(1.0), 45 + off, 49 + off)], 10, 2.1)


def shell(core, ed, off, thick, rim=6.0, high=2.0, soft=1.4):
    """Placa: cáscara sobre un volumen, recortada donde ed > 0 (distancia al borde), con un marco en relieve."""
    d = core - off - high * np.clip((rim - ed) / 1.4, 0, 1) if high else core - off
    return smax(smax(d, -(core - off + thick), 1.0), -ed, soft)
