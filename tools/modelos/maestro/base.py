"""Medidas del Maestro Uwey (en píxeles de sus dibujos ya alineados, ver medidas.py). En los dibujos está muy encorvado;
acá en reposo va un poco más derecho, y la joroba se la dan las animaciones."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "comun"))
from forma import *

# Lado izquierdo (el derecho es el espejo): hombro, codo, muñeca, cadera, rodilla, tobillo.
SHOULDER, ELBOW, WRIST = P(108, 522, 268), P(154, 541, 400), P(194, 506, 522)
HIP, KNEE, ANKLE = P(52, 512, 556), P(68, 510, 730), P(78, 526, 896)
BALL = (93.0, -46.0, 15.0)
FOOT_DIR = unit([.24, -1.0, 0]); FOOT_SIDE = np.array([-FOOT_DIR[1], FOOT_DIR[0], 0])      # costado = hacia afuera

# Mano izquierda, con el dorso hacia afuera: base, dos nudillos y punta (con su radio). La uña va aparte.
HAND = []
for col, r, ln in ((476, 8.5, 1.05), (492, 9.0, 1.16), (508, 8.8, 1.12), (523, 8.0, .95)):
    b = np.array(P(214, col, 574)); HAND.append([(b, r + 1.3), (b + np.array([1, -2, -24]) * ln, r + .5), (b + np.array([-6, -4, -42]) * ln, r - .5), (b + np.array([-16, -5, -57]) * ln, r - 2.0)])
THUMB = [(np.array(P(193, 476, 543)), 11.0), (np.array(P(182, 461, 564)), 10.0), (np.array(P(177, 453, 584)), 8.9), (np.array(P(178, 450, 604)), 6.6)]

# Torso con la túnica de adentro: medio ancho, frente y espalda por fila.
WIDE = [(224, 44), (242, 72), (262, 98), (290, 103), (340, 99), (400, 96), (460, 97), (520, 104), (580, 108)]
FRONT = [(224, 456), (242, 446), (262, 438), (290, 431), (340, 427), (400, 427), (460, 427), (520, 430), (580, 434)]
BACK = [(224, 566), (242, 580), (262, 590), (290, 597), (340, 598), (400, 593), (460, 590), (520, 592), (580, 592)]

# Faldón de la bata: medio ancho, frente y espalda de la tela de afuera.
CW = [(400, 112), (440, 114), (480, 116), (530, 126), (600, 142), (700, 160), (800, 174), (860, 180)]
CF = [(400, 412), (440, 407), (480, 403), (530, 399), (600, 392), (700, 384), (800, 378), (860, 376)]
CB = [(400, 606), (440, 604), (480, 604), (530, 616), (600, 636), (700, 658), (800, 676), (860, 682)]
EDGE = [(214, 40), (236, 36), (262, 38), (300, 43), (360, 51), (430, 60), (500, 67), (600, 80), (700, 93), (830, 107)]      # borde de adelante, abierto
CAP = [(214, 152), (262, 154), (280, 148), (300, 134), (326, 121), (346, 119), (360, 150), (372, 260)]             # sisa: hasta dónde llega el hombro
TRIM, ATRIM, SASH = 23.0, 19.0, (430.0, 500.0)
FLAP = np.radians(74)                                                             # hasta qué ángulo la bata pasa por afuera de la faja


def section(z, W=WIDE, F_=FRONT, B_=BACK):
    r = FLOOR - z; return curve(W, r), curve(F_, r) - CX, curve(B_, r) - CX


def shell(p, w, f, b, n): m, h = (f + b) / 2, (b - f) / 2; return ((np.abs(p[0] / w) ** n + np.abs((p[1] - m) / h) ** n) ** (1 / n) - 1) * np.minimum(w, h)


def torso_d(p, off=0.0, n=2.3): w, f, b = section(p[2]); return shell(p, w + off, f - off, b + off, n)


def around(x, y): return np.arctan2(x, -(y - 2.0))                                  # ángulo: 0 = adelante, + = su izquierda


SLEEVE = [(*P(98, 524, 276), 29, 40), (*P(118, 531, 306), 37, 45), (*P(138, 538, 346), 40, 48), (*P(155, 544, 396), 43, 53), (*P(171, 545, 440), 48, 63), (*P(184, 545, 484), 55, 78), (*P(195, 547, 528), 61, 92), (*P(202, 549, 576), 64, 101)]
SL_AX = spline([a[:3] for a in SLEEVE], 10); SL_S = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(SL_AX, axis=0), axis=1))])
CUFF, CTRIM = 288.0, 22.0                                                           # largo de la manga y ancho del puño dorado


def sleeve_d(p, off=0.0): return limb(p, [(*a[:3], a[3] + off, a[4] + off) for a in SLEEVE], 8)


def sleeve_st(pts):
    """Largo sobre la manga y ángulo alrededor (0 = adelante, 90° = afuera)."""
    i = cKDTree(SL_AX).query(pts, workers=4)[1]; i0, i1 = np.maximum(i - 1, 0), np.minimum(i + 1, len(SL_AX) - 1); T = SL_AX[i1] - SL_AX[i0]; T /= np.linalg.norm(T, axis=1, keepdims=True); r = pts - SL_AX[i]; a = (r * T).sum(1); r = r - T * a[:, None]; return (SL_S[i] + a).astype(np.float32), np.arctan2(r[:, 0], -r[:, 1]).astype(np.float32)


def upper_d(p, off=0.0):
    """Torso y hombros juntos: el volumen sobre el que va la bata."""
    a = (np.abs(p[0]), p[1], p[2]); d = smax(torso_d(p, off), p[2] - zz(230) - off, 16)
    return smin(d, limb(a, [(*P(34, 520, 248), 30 + off, 44 + off), (*P(100, 526, 274), 34 + off, 47 + off), (*P(122, 532, 304), 34 + off, 46 + off)], 6), 18)


def coat_d(p):
    """Tela de afuera de la bata: ceñida atrás por la faja, suelta adelante."""
    row = FLOOR - p[2]; an = np.abs(around(p[0], p[1])); fr = np.clip((FLAP + .10 - an) / .26, 0, 1); fr = fr * fr * (3 - 2 * fr)
    up = upper_d(p, 0) - (9.0 + 12.0 * fr * np.clip((row - 330) / 90, 0, 1)); w, f, b = section(p[2], CW, CF, CB); sk = shell(p, w, f, b, 2.15)
    t = np.clip((row - 410) / 70, 0, 1); t = t * t * (3 - 2 * t); d = up * (1 - t) + sk * t
    waist = np.exp(-((row - 465) / 30) ** 2); return d + (1 - fr) * (5.0 * waist - 4.0 * np.exp(-((row - 408) / 22) ** 2))


def coat_marks(x, y, z):
    """Distancias en la bata: borde de adelante, sisa, ruedo rasgado y agujeros (> 0 = tela)."""
    row, ax_ = FLOOR - z, np.abs(x); an = around(x, y); front = y < 14; e = np.where(front, (ax_ - curve(EDGE, np.clip(row, 214, 830))) * .95, 99.0)
    rag = 3.0 * noise((x, y, z), (9, 9, 9), 21) + 2.0 * noise((x, y, z), (4, 4, 4), 22); arm = np.where(row < 460, (curve(CAP, np.clip(row, 214, 460)) - ax_) * np.interp(row, [250, 290, 330], [1, .8, .9]) + rag * np.clip((300 - row) / 30, 0, 1), 99.0)
    u = (an + np.pi) / (2 * np.pi); f = np.abs(an); low = np.interp(f, [0, .7, 1.3, 2.2, np.pi], [792, 802, 826, 850, 856]); zg = zigzag(u, 12, 30); zf = zigzag(u, 5, 74); h = low - 78 * (1 - zg) ** 1.1 * np.interp(f, [.4, .8, 1.2], [.25, .5, 1]) - 13 * (1 - zf) + 3 * noise((x, y, z), (7, 7, 7), 23) - row
    for a_, r_, wa, wr in ((2.42, 744, .050, 17), (-2.05, 728, .042, 22), (-2.75, 702, .026, 13), (1.62, 716, .036, 15), (2.98, 772, .030, 14), (-1.35, 752, .030, 12), (-2.30, 372, .030, 11)): h = np.minimum(h, (np.hypot((an - a_ - .0012 * (row - r_)) / wa, (row - r_) / wr) - 1) * wa * 120)
    return e, arm, h


# Piernas: la tela del pantalón bombacho (centro y radios).
LEGS = [(*P(48, 511, 548), 58, 78), (*P(60, 511, 640), 62, 74), (*P(71, 509, 736), 67, 73), (*P(76, 512, 786), 65, 71), (*P(78, 518, 822), 50, 55), (*P(78, 523, 846), 34, 38), (*P(78, 525, 868), 31, 35)]


def foot_loc(p): return local(p, (78.0, 14.0, 0.0), FOOT_SIDE, FOOT_DIR, np.array([0, 0, 1.0]))


# ---------------------------------------------------------------- cabeza, barba y pelo
HC = np.array(P(0, 440, 126))                                                      # centro del cráneo
EYE = np.array([26.5, 392 - CX, float(zz(140))])
MOUTH = lambda x: 185.5 - 3.6 * np.clip(np.abs(x) / 27, 0, 1.2) ** 2                # sonrisa apenas marcada
BEARD = [(0, 398, 196, 44, 24), (0, 389, 220, 45, 25), (0, 387, 252, 38, 22), (0, 389, 290, 28, 18), (0, 394, 328, 16, 13), (0, 400, 362, 6, 6)]
MANE = [(0, 492, 128, 50, 30), (0, 524, 168, 57, 28), (0, 566, 210, 62, 24), (0, 603, 252, 61, 17), (0, 620, 300, 50, 13), (0, 624, 344, 32, 10), (0, 624, 380, 12, 6)]
BEARD, MANE = ([(*P(*a[:3]), a[3], a[4]) for a in t] for t in (BEARD, MANE))


def hair_line(x, c, r):
    """> 0 donde hay pelo: una corona de oreja a oreja que deja pelada la cabeza."""
    return np.minimum(r - np.interp(c, [420, 440, 470, 500, 520], [146, 128, 110, 100, 97]), c - np.interp(r, [96, 130, 160, 200], [470, 436, 428, 430]))
