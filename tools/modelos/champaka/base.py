"""Medidas del Capitán Champaka (en píxeles de sus dibujos ya alineados, ver medidas.py). No es simétrico: el brazo derecho
es de raíces, y cada pierna tiene las suyas. El esqueleto sí es parejo, con el promedio de los dos lados."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "comun"))
from forma import *

# Lado izquierdo (el derecho es el espejo): hombro, codo, muñeca, cadera, rodilla, tobillo.
SHOULDER, ELBOW, WRIST = P(116, 533, 285), P(155, 550, 416), P(198, 519, 527)
HIP, KNEE, ANKLE = P(62, 507, 562), P(84, 520, 716), P(97, 549, 892)
BALL = (131.0, -17.0, 16.0); TOE = (152.0, -54.0, 10.0)
FOOT_DIR = unit([54.0, -95.0, 0])

# Mano izquierda, con el dorso hacia afuera: base, dos nudillos y punta (con su radio).
HAND = {"fingers": []}
for col, r, ln in ((496, 9.0, .94), (511, 9.5, 1.02), (526, 9.2, 1.0), (540, 8.2, .86)):
    b = np.array(P(221, col, 584)); HAND["fingers"].append([(b, r + 1.4), (b + np.array([1, -2, -22]) * ln, r + .4), (b + np.array([-8, -4, -37]) * ln, r - .4), (b + np.array([-20, -5, -49]) * ln, r - 1.8)])
THUMB = [(np.array(P(196, 494, 547)), 12.0), (np.array(P(185, 482, 567)), 10.8), (np.array(P(181, 475, 584)), 9.6), (np.array(P(183, 472, 600)), 7.6)]

# Mano derecha, de raíces nudosas (en su lugar, sin espejar).
Q = lambda x, col, row: np.array([x, 512.0 - col, FLOOR - row])                  # columna del dibujo del lado derecho
HAND_R = [[(Q(-203, c0, 586), 10.5), (Q(-203, c1, 612), 8.6), (Q(-193, c2, 632), 8.2), (Q(-178, c3, r3), 5.6)] for c0, c1, c2, c3, r3 in ((483, 487, 493, 498, 640), (499, 505, 512, 518, 653), (520, 527, 534, 540, 662), (539, 546, 553, 558, 652))]
THUMB_R = [(Q(-178, 548, 553), 12.0), (Q(-166, 561, 572), 11.5), (Q(-159, 572, 592), 9.6), (Q(-160, 583, 616), 6.0)]

# Torso con el pulóver: medio ancho, frente y espalda por fila. El chaleco va por encima.
WIDE = [(222, 48), (240, 74), (262, 100), (290, 104), (340, 98), (400, 94), (460, 97), (500, 104), (560, 116), (610, 120)]
FRONT = [(222, 466), (240, 452), (262, 442), (290, 434), (330, 425), (380, 419), (420, 417), (460, 418), (500, 421), (560, 424), (610, 428)]
BACK = [(222, 560), (240, 572), (262, 582), (300, 594), (340, 597), (400, 595), (460, 594), (520, 595), (560, 594), (610, 588)]
VEST_OUT = [(222, 4), (260, 8), (330, 8), (420, 9), (500, 13), (548, 19)]        # cuánto se separa el chaleco
EDGE = [(236, 55), (262, 46), (290, 41), (350, 47), (420, 61), (470, 74), (500, 88), (520, 103), (548, 122)]        # borde del chaleco abierto


def section(z):
    r = FLOOR - z; return curve(WIDE, r), curve(FRONT, r) - CX, curve(BACK, r) - CX


def torso_d(p, off=0.0, n=2.35):
    w, f, b = section(p[2]); w, m, h = w + off, (f + b) / 2, (b - f) / 2 + off
    return ((np.abs(p[0] / w) ** n + np.abs((p[1] - m) / h) ** n) ** (1 / n) - 1) * np.minimum(w, h)


def upper_d(p, off=0.0):
    """Torso y hombros juntos: el volumen sobre el que va el chaleco."""
    a = (np.abs(p[0]), p[1], p[2]); d = smax(torso_d(p, off), p[2] - zz(228) - off, 16)
    return smin(d, limb(a, [(*P(36, 520, 246), 30 + off, 44 + off), (*P(100, 532, 278), 34 + off, 46 + off)], 6), 16)


def vest_d(p): return upper_d(p) - curve(VEST_OUT, FLOOR - p[2])


LEGS = [(*P(56, 509, 545), 62, 84), (*P(66, 509, 600), 66, 84), (*P(76, 508, 655), 64, 80), (*P(80, 510, 692), 54, 72), (*P(83, 511, 728), 53, 70)]


# ---------------------------------------------------------------- brazo derecho
ARM_R = [(-112, 14, 282, 36, 44), (-126, 12, 330, 32, 40), (-137, 14, 370, 32, 39), (-152, 26, 415, 31, 38), (-172, 23, 460, 33, 37), (-186, 10, 505, 27, 32), (-193, -5, 540, 24, 33), (-200, -10, 575, 18, 33)]
ARM_R = [(a[0], a[1], FLOOR - a[2], a[3], a[4]) for a in ARM_R]
_ax = spline([a[:3] for a in ARM_R], 10); _axs = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(_ax, axis=0), axis=1))]); _axt = cKDTree(_ax)


def arm_along(pts):
    """Largo sobre el eje del brazo de raíces y ángulo alrededor, por punto."""
    i = _axt.query(pts, workers=4)[1]; i0, i1 = np.maximum(i - 1, 0), np.minimum(i + 1, len(_ax) - 1); T = _ax[i1] - _ax[i0]; T /= np.linalg.norm(T, axis=1, keepdims=True); r = pts - _ax[i]; a = (r * T).sum(1); r = r - T * a[:, None]
    s = _axs[i] + a; return s.astype(np.float32), np.arctan2(-r[:, 1], -r[:, 0]).astype(np.float32)


def web(pts, size=17.0, seed=3):
    """Red de micelio: distancia al hilo más cercano (0 = en el medio del hilo). Celdas alargadas a lo largo del brazo."""
    s, an = arm_along(pts); o = 7.0 * np.stack([noise(pts.T, 34, k) for k in (1, 2, 3)], 1); q = np.stack([pts[:, 0], pts[:, 1], pts[:, 2] * .56 + pts[:, 0] * .15], 1) + o * [1, 1, .6]
    q = q / size; g0 = np.floor(q); D1, D2 = np.full(len(q), 9.0), np.full(len(q), 9.0); P1, P2 = np.zeros_like(q), np.zeros_like(q)
    for a in (-1, 0, 1):
        for b in (-1, 0, 1):
            for c in (-1, 0, 1):
                cc = g0 + [a, b, c]; h = np.sin(cc @ np.array([12.99, 78.23, 37.72]) + seed) * 43758.5453; h -= np.floor(h); t = cc + .12 + .76 * np.stack([h, (h * 17.3) % 1, (h * 91.7) % 1], 1); d = np.linalg.norm(q - t, axis=1)
                n1 = d < D1; n2 = ~n1 & (d < D2); P2 = np.where(n1[:, None], P1, np.where(n2[:, None], t, P2)); D2 = np.where(n1, D1, np.where(n2, d, D2)); P1 = np.where(n1[:, None], t, P1); D1 = np.where(n1, d, D1)
    return (np.abs(D2 ** 2 - D1 ** 2) / (2 * np.linalg.norm(P2 - P1, axis=1) + 1e-6) * size).astype(np.float32)


# ---------------------------------------------------------------- raíces
def helix(axis, phase, turns, ring, thick, t0=0.0, t1=1.0, wob=0.0, seed=0, n=26):
    """Raíz que da vueltas alrededor de un eje: axis = (x, y, z, radio del conjunto); ring y thick, en partes de ese radio."""
    a = spline(axis, 8); t = np.linspace(0, 1, len(a)); u = np.linspace(t0, t1, n); c = np.stack([np.interp(u, t, a[:, k]) for k in range(4)], 1); g = rnd(seed); ph = phase + turns * 2 * np.pi * u + wob * np.sin(u * 9 + g.uniform(0, 6)); R = c[:, 3]
    return np.stack([c[:, 0] + R * ring * np.sin(ph), c[:, 1] - R * ring * np.cos(ph), c[:, 2], R * np.interp(u, np.linspace(t0, t1, len(np.atleast_1d(thick))), np.atleast_1d(thick))], 1)


def through(*parts):
    """Une tramos en una sola raíz suave."""
    q = np.concatenate([np.asarray(p, float).reshape(-1, 4) for p in parts]); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q[:, :3], axis=0), axis=1))]); u = np.arange(0, s[-1], 1.3); return np.stack([nd.gaussian_filter1d(np.interp(u, s, q[:, k]), 6, mode="nearest") for k in range(4)], 1)


AXIS_L = [(*P(88, 541, 690), 42), (*P(89, 543, 740), 41), (*P(94, 549, 800), 34), (*P(98, 553, 850), 25), (*P(100, 553, 882), 20), (*P(100, 553, 902), 22)]
AXIS_R = [(-80, 20, zz(690), 50), (-81, 21, zz(745), 49), (-87, 23, zz(800), 42), (-91, 27, zz(850), 32), (-93, 28, zz(882), 30), (-93, 29, zz(902), 30)]


def _leg(axis, sg, toes, heel, turns, phases, thin):
    """Raíces de una pierna: las gordas bajan retorcidas y cada una termina en un dedo; las finas se quedan en el tobillo o el talón."""
    out = []; A = np.array(axis[-1][:3], float)
    for k, (ph, tip, r) in enumerate(zip(phases, toes, (.44, .47, .44, .40, .36))):
        h = helix(axis, ph, turns, .60, [r * .92, r * .82, r * .95], 0, .93, .25, 20 + k); tip = np.array(tip, float); tip3 = np.array([*tip[:2], 8.0]); mid = A * [1, 1, 0] + (tip3 - A * [1, 1, 0]) * .46 + [0, 0, 25.0 - 2 * k]; near = A * [1, 1, 0] + (tip3 - A * [1, 1, 0]) * .20 + [0, 0, 44.0]
        knob = tip3 * [1, 1, 0] * .82 + mid * [1, 1, 0] * .18 + [0, 0, 11.5]; w = tip[2]
        out.append(through(h, [(*near, w * 1.30)], [(*mid, w * 1.12)], [(*knob, w * 1.05)], [(*tip3, w * .55)]))
    for k, (ph, tn, th) in enumerate(thin): out.append(through(helix(axis, ph, tn, .88 if k < 2 else .94, [th, th * .9, th * 1.1], .0 if k < 2 else .22, 1.0, .35, 40 + k), [(*(np.array(heel) * [1, 1, 0] + [9 * np.cos(ph), 9 * np.sin(ph), 14]), 8.0)]))
    hl = np.array(heel, float); out.append(np.stack([np.linspace(A[0], hl[0], 24), np.linspace(A[1], hl[1], 24), np.linspace(66, 21, 24), np.linspace(17, 21, 24)], 1))
    out.append(np.stack([np.linspace(hl[0], A[0] + sg * 14, 24), np.linspace(hl[1], A[1] - 44, 24), np.linspace(19, 21, 24), np.linspace(19, 16, 24)], 1)); return out


ROOTS = {
    "L": _leg(AXIS_L, 1, [(126, -57, 11.5), (146, -52, 10.5), (159, -39, 9.5), (169, -20, 8.6)], (98, 58, 0), .72, (2.5, -.4, .9, 4.3), [(1.7, .5, .17), (3.4, .5, .20), (.2, -.62, .15), (2.4, -.55, .13), (4.6, -.6, .16), (5.4, .85, .12)]),
    "R": _leg(AXIS_R, -1, [(-136, -99, 13.5), (-163, -88, 13.0), (-184, -52, 12.0), (-118, -80, 9.0)], (-92, 48, 0), -.46, (.75, -.55, -1.9, 2.1), [(-1.2, -.5, .17), (-2.9, -.3, .24), (3.5, -.45, .22), (.1, .52, .13), (1.6, .6, .12), (-2.2, .5, .14), (4.9, -.8, .11)]),
}
# Antebrazo derecho: raíces que envuelven del codo a la muñeca y se abren en la mano.
_fa = [(-140, 14, zz(378), 36), (-152, 26, zz(415), 37), (-172, 23, zz(460), 37), (-186, 10, zz(505), 31), (-193, -4, zz(538), 28)]
ROOTS["A"] = [through(helix(_fa, ph, tn, .74, [r * .7, r, r * .85], t0, t1, .3, 60 + k)) for k, (ph, tn, r, t0, t1) in enumerate([(0.2, .30, .30, .0, 1.0), (1.1, .34, .26, .12, 1.0), (2.1, .30, .30, .05, 1.0), (3.1, .32, .28, .1, 1.0), (4.0, .30, .32, .0, 1.0), (5.1, .33, .28, .1, 1.0), (5.8, -.25, .16, .2, 1.0), (2.7, -.28, .15, .15, .95)])]


def root_info(pts, roots, reach_=30.0):
    """Por punto: distancia a cada raíz, y de la más cercana, largo y ángulo (para la veta)."""
    D = np.full((len(roots), len(pts)), reach_, np.float32); S_ = np.zeros_like(D); A_ = np.zeros_like(D)
    for k, r in enumerate(roots):
        t = np.gradient(r[:, :3], axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True) + 1e-9; u = np.cross(t, [.3, .2, .93]); u /= np.linalg.norm(u, axis=1, keepdims=True) + 1e-9; w = np.cross(t, u); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(r[:, :3], axis=0), axis=1))])
        d, i = cKDTree(r[:, :3]).query(pts, distance_upper_bound=reach_ + r[:, 3].max(), workers=4); ok = np.isfinite(d); j = i[ok]; q = pts[ok] - r[j, :3]
        D[k, ok] = d[ok] - r[j, 3]; S_[k, ok] = s[j]; A_[k, ok] = np.arctan2((q * w[j]).sum(1), (q * u[j]).sum(1))
    return D, S_, A_


def roots_d(p, roots, k=2.2):
    pts = np.stack([v.ravel() for v in p], 1); D, S_, A_ = root_info(pts, roots); d = D[0]
    for e in D[1:]: d = smin(d, e, k)
    # Veta a lo largo de cada raíz.
    i = D.argmin(0); c = np.arange(len(pts)); s, a = S_[i, c], A_[i, c]; near = np.abs(d) < 8
    g = np.zeros(len(pts), np.float32); g[near] = noise((a[near] * 7, s[near], i[near] * 13.0), (3.2, 46, 5), 4) * 1.7 + noise((a[near] * 7, s[near], i[near] * 13.0), (9, 26, 5), 6) * 1.3
    return (d + g).reshape(p[0].shape)


# ---------------------------------------------------------------- sombrero
HAT = (3.0, 508 - CX)                                                                   # centro
HAT_TOP = 92.0


def hat_polar(x, y): return np.hypot(x - HAT[0], y - HAT[1]), np.arctan2(x - HAT[0], -(y - HAT[1]))              # ángulo 0 = adelante


def hat_rim(an):
    """Borde del ala: qué tan lejos llega y a qué fila."""
    f = np.cos(an); R = np.where(f > 0, 107 + 17 * f ** 2, 107 - 9 * f ** 2) + 2.6 * np.sin(3 * an + .6) + 1.8 * np.sin(8 * an + 1) + 1.2 * np.sin(17 * an)
    row = 171 - 9.0 * f * (f > 0) + 9.0 * -f * (f < 0) + 3.0 * np.sin(4 * an + 1.9) + 1.8 * np.sin(9 * an) + 1.0 * np.sin(15 * an + 2); return R, row


def hat_top(x, y):
    """Fila de la superficie de arriba."""
    r, an = hat_polar(x, y); R, tip = hat_rim(an); u = np.clip(r / R, 0, 1.15); return HAT_TOP + (tip - HAT_TOP) * np.clip((u - .09) / .91, 0, 2) ** 1.0, u


# ---------------------------------------------------------------- chaleco: vivos (los usan la escultura y la pintura)
TRIM = 8.5


def vest_marks(x, y, z):
    """Distancias en el chaleco: al borde de adelante (> 0 = tela), al ruedo, y el dibujo de la espalda (< 0 = adentro del escudo)."""
    row, ax = FLOOR - z, np.abs(x); front = y < -6; e = np.where(front, (ax - curve(EDGE, np.clip(row, 236, 548))) * .93, 99.0); h = 543 + 3 * np.sin(ax / 40) - row
    bx = np.clip(ax, 0, 200); top = np.interp(bx, [0, 14, 28, 36, 44, 62], [271, 273, 284, 299, 304, 304]); low = np.interp(bx, [0, 10, 28, 44, 56, 62], [368, 361, 350, 340, 318, 306]); sh = np.maximum(np.maximum(top - row, row - low), (bx - 62)) * .8
    return e, h, np.where(front, 99.0, sh)


def web_amount(x, y, row):
    """Dónde hay red de micelio en el brazo derecho (0 a 1) y distancia al centro del disco del pecho (1 = su borde)."""
    disc = np.hypot((x + 68) / 27, (row - 319) / 31); disc = np.where(y < -25, disc, 9.0); return np.interp(row, [226, 395, 440, 520, 545, 600, 640], [1, 1, .35, .35, 1, .75, .3]) * np.clip((disc - 1.02) / .1, 0, 1), disc
