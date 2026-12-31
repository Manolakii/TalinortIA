"""Medidas de Agucci (en píxeles de sus dibujos ya alineados, ver medidas.py). Las comparte con su Sombra consumida."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "comun"))
from forma import *

# Lado izquierdo (el derecho es el espejo): hombro, codo, muñeca, cadera, rodilla, tobillo.
SHOULDER, ELBOW, WRIST = P(94, 532, 268), P(142, 546, 398), P(196, 522, 506)
HIP, KNEE, ANKLE = P(52, 508, 530), P(73, 512, 695), P(88, 538, 885)
YAW = np.radians(28)                               # los pies apuntan hacia afuera
FOOT_DIR = np.array([np.sin(YAW), -np.cos(YAW), 0.0]); FOOT_SIDE = np.array([np.cos(YAW), np.sin(YAW), 0.0])
BALL = tuple(np.array(ANKLE) * [1, 1, 0] + FOOT_DIR * 66 + [0, 0, 13.0])

# Mano: sale de la muñeca con el dorso hacia afuera; dedos apenas cerrados.
HAND = {"fingers": []}
for col, r, ln in ((474, 7.4, .95), (488, 7.8, 1.02), (502, 7.5, .98), (514, 6.6, .86)):
    b = np.array(P(217, col, 549)); HAND["fingers"].append([(b, r + 1.0), (b + np.array([2.0, -4, -20]) * ln, r + .2), (b + np.array([-7, -6, -38]) * ln, r - .7), (b + np.array([-17, -7, -50]) * ln, r - 1.9)])
THUMB = [(np.array(P(203, 488, 516)), 9.6), (np.array(P(190, 474, 536)), 8.6), (np.array(P(185, 465, 555)), 7.4), (np.array(P(185, 460, 569)), 5.8)]

LEG = [(*P(48, 508, 512), 50, 63), (*P(53, 509, 580), 43.5, 51), (*P(60, 512, 640), 39, 50), (*P(71, 515, 692), 36, 45), (*P(74, 527, 740), 36.5, 45), (*P(78, 535, 768), 33, 43), (*P(81, 538, 795), 27, 34)]
CALF = [(*P(76, 530, 735), 31, 37), (*P(80, 538, 790), 31, 37.5), (*P(85, 539, 830), 27, 34), (*P(88, 537, 865), 23.5, 31), (*P(89, 538, 895), 24, 33)]
EYE = np.array([17.5, 459.5 - CX, zz(163)])


def section(z):
    """Torso con la túnica: medio ancho, frente y espalda por altura."""
    r = FLOOR - z
    w = curve([(222, 40), (238, 68), (255, 84), (275, 88), (310, 85), (350, 77), (385, 69), (410, 68), (440, 74), (475, 85), (510, 92), (545, 95)], r)
    f = curve([(222, 470), (238, 452), (255, 442), (280, 438), (330, 438), (380, 443), (410, 444), (440, 443), (480, 443), (545, 450)], r)
    b = curve([(222, 565), (238, 576), (262, 583), (300, 582), (350, 573), (400, 562), (440, 564), (490, 572), (545, 574)], r)
    return w, f - CX, b - CX


def torso_d(p, off=0.0, n=2.3):
    w, f, b = section(p[2]); w, m, h = w + off, (f + b) / 2, (b - f) / 2 + off
    return ((np.abs(p[0] / w) ** n + np.abs((p[1] - m) / h) ** n) ** (1 / n) - 1) * np.minimum(w, h)


def leg_d(p):
    row = FLOOR - p[2]; a = (np.abs(p[0]), p[1], p[2])
    hip = torso_d(p, np.interp(row, [470, 520, 560], [-1, 1, 1])); hip = np.maximum(hip, p[2] - zz(470)); hip = smax(hip, (zz(552) - p[2]) * .9, 8)
    return smin(hip, limb(a, LEG, 9, 2.15), 8)


def calf_d(p): return limb((np.abs(p[0]), p[1], p[2]), CALF, 6)


def upper_d(p, off=0.0):
    """Hombros y torso juntos: sobre esto caen la capucha, el pañuelo y la capa."""
    a = (np.abs(p[0]), p[1], p[2]); d = smax(torso_d(p, off), p[2] - zz(236) - off, 14)
    return smin(d, limb(a, [(*P(40, 524, 244), 30 + off, 44 + off), (*P(92, 532, 266), 31 + off, 40 + off)], 6), 16)
