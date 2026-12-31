"""La Sombra consumida de Agucci. Usa el cuerpo, la ropa y las correas del Agucci normal (carpeta agucci) y agrega lo que cambia:
el pelo en vez de la capucha, el brazo izquierdo entero de sombra, el antebrazo derecho, las piernas desde la rodilla, las púas y la capa en jirones."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "agucci"))
from base import *
import body, garb, hard
import importlib
Z_ = np.array([0, 0, 1.0])


def same(mod, fn, *a): return getattr(importlib.import_module(mod), fn)(*a)


def head():
    """La cara del Agucci normal con el ceño fruncido de bronca."""
    x, y, z, info = grid((-50, 436 - CX, zz(252)), (50, 558 - CX, zz(90)), 1.0); p = (x, y, z); a = (np.abs(x), y, z); d = smin(body.head_d(p), body.ear_d(p), 2.5)
    d = smin(d, chain(a, [C(5, 449, 157, 3.6), C(17, 449, 152, 4.2), C(31, 459, 147, 3.6)]), 4); d = d + 1.6 * np.clip(1 - np.abs(np.abs(x) - 3.4) / 1.5, 0, 1) * (np.abs(FLOOR - z - 148) < 9) * (y < -40); return mesh(np.maximum(d, zz(248) - z), info, 1)


def trousers():
    """El mismo pantalón, cortado donde lo tapan las piernas de sombra."""
    v, f, n = garb.trousers()[:3]; f = f[(v[f][:, :, 2] > zz(716)).any(1)]; k, i = np.unique(f, return_inverse=True); return v[k], i.reshape(-1, 3), n[k]


# ---------------------------------------------------------------- pelo
HC = np.array([0, -8.0, float(zz(143))]); HR = np.array([43.0, 52.0, 47.0]); CROWN = unit([.12, .42, .9])
def hairline(f): return np.interp(np.abs(f), [0, .35, .75, 1.05, 1.35, 1.7, 2.1, 2.6, np.pi], [116, 113, 112, 124, 158, 158, 186, 198, 200])


def hair_cap():
    x, y, z, info = grid((-62, 438 - CX, zz(212)), (62, 572 - CX, zz(74)), 1.4); p = (x, y, z); f = np.arctan2(x, -(y + 8)); row = FLOOR - z; d = body.head_d(p) - 5.5 - 1.6 * body.folds(f * 26 + noise(p, (16, 16, 40), 3) * 5, 8)
    return mesh(nd.gaussian_filter(smax(d, (row - hairline(f) - 3 * np.sin(f * 17)) * .8, 3), .6), info, 1)


def lock(b, d, n, L, w, lift, curl=0.0):
    """Mechón chato: nace pegado al cráneo, se despega y termina en punta."""
    d = unit(d); n = unit(n); s = np.cross(d, n); return spike([b - n * 5, b + n * (3 + lift * .25) + d * L * .42, b + n * (2 + lift) + d * L + s * curl], [w * .75, w, w * .72, .3], 7, .42, s, 7)


def hair_locks():
    g = rnd(11); out = []
    for ring_, (el, n, L, w, lift) in enumerate(((1.45, 7, 44, 9.5, 9), (1.22, 9, 50, 9.5, 10), (.95, 12, 56, 10, 10), (.62, 17, 54, 9.5, 9), (.28, 20, 48, 9, 9), (-.10, 16, 40, 8.5, 9), (-.50, 13, 34, 8, 8), (-.85, 10, 27, 7.5, 7))):
        for i in range(n):
            f = (i + .5 * (ring_ % 2) + g.uniform(-.45, .45)) / n * 2 * np.pi - np.pi; e = el + g.uniform(-.16, .16); u = np.array([np.sin(f) * np.cos(e), -np.cos(f) * np.cos(e), np.sin(e)]); b = HC + HR * u * 1.03
            if FLOOR - b[2] > hairline(f) - 4: continue
            nn = unit(u / HR); t = nn - CROWN * (nn @ CROWN) + g.uniform(-.55, .55, 3); t = t - nn * (t @ nn); fr = np.clip(np.cos(f), 0, 1); t = unit(t) + np.array([np.sign(b[0]) * .5 * fr, 0, .30 * fr * (e > .3)]) - Z_ * .25 * (1 - fr); k = g.uniform(.65, 1.3)
            out.append(lock(b, t, nn, L * k, w * g.uniform(.8, 1.2), lift * g.uniform(.3, 1.7), g.uniform(-12, 12)))
    # Flequillo: mechones que caen a los costados de la frente y patillas.
    for x, ex, r1, w in ((-6, -21, 142, 8.5), (-14, -34, 150, 9.5), (-24, -43, 160, 9), (4, 17, 134, 8), (13, 33, 147, 9.5), (24, 43, 158, 9), (-1, 5, 126, 6.5), (33, 45, 176, 8), (-33, -45, 178, 8)):
        yb = -47 + .018 * x * x; b = np.array([x, yb, float(zz(103))]); e_ = np.array([ex, -67 + .021 * ex * ex, float(zz(r1))]); m = (b + e_) / 2 + [np.sign(ex) * 3, -13, 8]; out.append(spike([b + [0, 8, -2], m, e_], [w * .7, w, w * .6, .3], 7, .42, (1, .3 * np.sign(ex), 0), 8))
    # Púas de la coronilla que se paran.
    for x, y, dx, dy, L in ((-14, -26, -.35, -.35, 26), (6, -22, .25, -.3, 30), (22, -10, .6, -.1, 26), (-26, -2, -.7, .1, 27), (2, 2, .1, .35, 26), (14, 16, .5, .6, 26), (-12, 18, -.4, .7, 27)):
        k = np.sqrt(max(1 - (x / 43) ** 2 - ((y + 0) / 52) ** 2, .1)); b = HC + [x, y, 47 * k]; out.append(lock(b, np.array([dx, dy, .75]), unit([dx, dy, .3]), L, 9.5, 4, g.uniform(-6, 6)))
    return join(out)


# ---------------------------------------------------------------- carne de sombra
def veins(p, seed, size=(11, 11, 40), deep=2.0):
    """Surcos largos, como corteza."""
    a = np.clip(1 - np.abs(noise(p, size, seed)) * 7, 0, 1) ** 1.5; b = np.clip(1 - np.abs(noise(p, tuple(v * .55 for v in size), seed + 9)) * 7, 0, 1) ** 1.5; return deep * a + deep * .45 * b


def arm(sg):
    """Izquierdo: sombra desde el hombro. Derecho: piel vendada hasta el codo y sombra abajo."""
    x, y, z, info = grid((58, 446 - CX, zz(616)), (250, 602 - CX, zz(236)), 1.3); p = (x, y, z); row = FLOOR - z; d = body.arm_d(p); t1, t2 = body.arm_axis(p); L1, L2 = t1 * 139.3, t2 * 123.1
    S_, E, W = np.array(SHOULDER), np.array(ELBOW), np.array(WRIST); A = lambda t: S_ + (E - S_) * t; M = lambda t: E + (W - E) * t
    if sg > 0:
        d = smin(d, limb(p, [(*A(.02), 35, 39), (*A(.22), 37, 41), (*A(.45), 31, 35), (*A(.72), 28, 32), (*E, 27, 31), (*M(.28), 31, 34), (*M(.65), 24, 28), (*M(.98), 17, 22)], 8), 5); d = d - 3 * np.exp(-((L1 - 62) / 20) ** 2) * np.clip(-(y - A(.45)[1]) / 20, 0, 1)
        k = np.ones_like(d)
    else:
        k = np.clip((L2 + 10 + 12 * np.sin(np.arctan2(y - E[1], x - E[0]) * 5)) / 4, 0, 1) * (t1 > .8); d = np.where(k > 0, d + (smin(d, limb(p, [(*M(.02), 25, 28.5), (*M(.30), 30, 33), (*M(.65), 24, 28), (*M(.98), 17, 22)], 8), 5) - d) * k, d)
        up = np.clip((L1 - 34) / 3, 0, 1) * np.clip((94 - L1 - 5 * noise(p, 14, 4)) / 2, 0, 1); d = d - up * body.wraps(p, L1, 12.5, 2)
    d = d + k * veins(p, 21) * np.interp(row, [500, 530], [1, .6]); d = np.maximum(d, -(L1 + (6 if sg > 0 else -12))); m = mesh(nd.gaussian_filter(d, .5), info, 1); return m if sg > 0 else mirrored(m)


def claw_hand(sg):
    """Garras: salen de la punta de cada dedo y se curvan hacia adentro."""
    out = []
    for pts in [[q for q, _ in f] for f in HAND["fingers"]] + [[q for q, _ in THUMB]]: a, b = np.array(pts[-2]), np.array(pts[-1]); d = unit(b - a); out.append(spike([a * .45 + b * .55, b + d * 13 + [-1, 0, -3], b + d * 24 + [-9, -2, -13]], [8.2, 6.6, .3], 8, .8, (0, 1, 0), 7))
    m = join(out); return m if sg > 0 else mirrored(m)


def thorn(b, d, L, w, curl=(0, 0, 0), flat=.6, side=None, leaf=False):
    """Púa como llama: arranca ancha, se curva y termina en punta. leaf: escama, angosta en las dos puntas."""
    b, d, c = np.asarray(b, float), unit(d), np.asarray(curl, float); s = unit(np.cross(d, [0, 0, 1.0])) if side is None else side; return spike([b - d * w * .8, b + d * L * .38 - c * .30, b + d * L * .72 - c * .05, b + d * L + c], [w * .15, w, w * .6, .25] if leaf else [w, w * .82, w * .42, .25], 8, flat, s, 9, keel=.25)


def arm_spikes(sg):
    S_, E, W = np.array(SHOULDER), np.array(ELBOW), np.array(WRIST); up = unit(S_ - E); u2 = unit(E - W); out = []; g = rnd(5 if sg > 0 else 6)
    def on(t, f, low):                                                    # punto sobre el brazo: t en el hueso, f = ángulo (0 = afuera, + = atrás)
        a, b, r = (E, W, np.interp(t, [0, .3, .65, 1], [27, 30, 25, 17])) if low else (S_, E, np.interp(t, [0, .25, .7, 1], [35, 36, 28, 27])); T = unit(b - a); U_ = unit(np.array([1.0, 0, 0]) - T * T[0]); V_ = np.cross(U_, T) * -1; V_ = V_ * np.sign(V_[1]); n = U_ * np.cos(f) + V_ * np.sin(f); return a + (b - a) * t + n * r * .82, n, -T
    if sg > 0:
        # Las llamas grandes del hombro y las del brazo.
        for b, d, L, w, c in (((96, 24, 706), (.75, .15, .9), 84, 15, (-22, 4, 26)), ((74, 34, 708), (.35, .35, 1), 60, 11, (-18, 6, 8)), ((112, 30, 694), (1, .2, .45), 62, 13, (-14, 4, 30)), ((60, 20, 712), (.4, .1, 1), 44, 9, (-12, 0, 8)), ((114, 4, 686), (1, -.2, .3), 44, 11, (-8, 0, 22)), ((108, 24, 712), (.35, 0, 1), 48, 10, (14, 0, 6))): out.append(thorn(b, d, L, w, c))
        for t, f, L, w in ((.34, .5, 34, 9), (.55, -.2, 26, 8), (.72, .9, 32, 9), (.95, .4, 40, 10)): b, n, a = on(t, f, False); out.append(thorn(b, n * .75 + a * .8, L, w, n * 2 + a * 9))
    for t, f, L, w in ((.02, .2, 48, 11), (.10, 1.1, 44, 11), (.16, -.9, 34, 10), (.30, .0, 42, 10), (.36, 1.4, 36, 10), (.46, .7, 38, 10), (.52, -.8, 28, 9), (.62, .1, 34, 9), (.70, 1.2, 30, 9), (.80, .6, 28, 8), (.90, -.2, 24, 7)):
        b, n, a = on(t, f + g.uniform(-.15, .15), True); k = g.uniform(.85, 1.15); out.append(thorn(b, n * .55 + a * .95, L * k, w, n * 6 + a * 8))
    # Escamas pegadas al antebrazo, encimadas hacia el codo.
    for i in range(14): t = .06 + .062 * i; f = i * 2.4 + g.uniform(-.3, .3); b, n, a = on(t, f, True); out.append(thorn(b, a + n * .16, 32 * g.uniform(.8, 1.2), 11, n * 3, .34, np.cross(a, n), True))
    m = join(out); return m if sg > 0 else mirrored(m)


def backspikes():
    """Púas que atraviesan la capa detrás del hombro izquierdo."""
    out = [thorn(b, d, L, w, c) for b, d, L, w, c in (((62, 78, 712), (.25, 1, .55), 96, 14, (4, 14, 20)), ((52, 82, 668), (.2, 1, .12), 78, 12, (2, 4, 14)), ((70, 78, 640), (.35, 1, -.15), 54, 10, (4, 4, 10)), ((36, 84, 690), (-.1, 1, .4), 52, 10, (-4, 6, 16)), ((78, 66, 690), (.8, .8, .5), 62, 11, (8, 4, 20)))]; return join(out)


# ---------------------------------------------------------------- piernas de sombra
def boot(sg):
    """De la rodilla para abajo, sombra: borde en llamas sobre el pantalón y pie descalzo con cuatro dedos."""
    A = np.array(ANKLE) * [1, 1, 0]; x, y, z, info = grid((22, 404 - CX, 0), (188, 612 - CX, zz(650)), 1.5); p = (x, y, z); row = FLOOR - z; u, v, w = local(p, A, FOOT_SIDE, FOOT_DIR, Z_)
    d = limb(p, [(*P(71, 514, 676), 44, 53), (*P(73, 517, 710), 44, 53), (*P(76, 529, 750), 38, 46), (*P(80, 538, 790), 35, 41), (*P(85, 539, 830), 30, 37), (*P(88, 537, 866), 26, 33), (*P(89, 538, 900), 25.5, 34), (*P(90, 540, 934), 25, 32)], 6)
    an = np.arctan2(x - 74, -(y - 4)); top = 706 - 34 * zigzag((an + np.pi) / (2 * np.pi) * .999, 7, 15) - 12 * np.clip(np.cos(an - .2), 0, 1); d = smax(d, (top - row) * .7, 2)
    foot = limb((u, v, w), [(0, -20, 25, 22, 22), (0, 12, 31, 27, 26), (1, 44, 20, 35, 19), (1, 66, 13, 36, 13)], 8); d = smin(d, foot, 12); toes = None
    for a, L, r in ((-27, 96, 11.5), (-8, 99, 10), (10, 95, 9.6), (27, 86, 9.2)): t = limb((u, v, w), [(a * .72, 48, 17, r, 12), (a * .95, 74, 15, r * .95, 11.5), (a * 1.05, L, 8.5, r * .8, 8)], 4); toes = t if toes is None else np.minimum(toes, t)
    d = smin(np.maximum(d, v - 72), toes, 4); d = d + veins(p, 33, (12, 12, 44), 2.4) * np.clip((w - 6) / 10, 0, 1); d = np.maximum(d, .5 - w); m = mesh(nd.gaussian_filter(d, .5), info, 1); return m if sg > 0 else mirrored(m)


def claw_foot(sg):
    A = np.array(ANKLE) * [1, 1, 0]; out = []
    for a, L, r in ((-27, 96, 9), (-8, 99, 8), (10, 95, 8), (27, 86, 7.5)): f = lambda u, v, w: A + FOOT_SIDE * u + FOOT_DIR * v + Z_ * w; out.append(spike([f(a * 1.04, L - 3, 9.5), f(a * 1.1, L + 12, 9), f(a * 1.16, L + 25, 1.5)], [r, r * .75, .3], 8, .85, FOOT_SIDE, 7))
    m = join(out); return m if sg > 0 else mirrored(m)


def leg_spikes(sg):
    """Placas de sombra en la canilla y púas que se abren a los costados."""
    out = []; g = rnd(8)
    def on(row, f):
        c = np.array([np.interp(row, [690, 750, 830, 900], [73, 76, 85, 89]), np.interp(row, [690, 750, 830, 900], [2, 17, 27, 26]), float(zz(row))]); rx, ry = np.interp(row, [690, 750, 790, 830, 866, 900], [42, 37, 35, 30, 26, 25]), np.interp(row, [690, 750, 790, 830, 866, 900], [51, 44, 41, 37, 33, 34]); n = unit([np.sin(f) / rx, -np.cos(f) / ry, 0]); return c + [np.sin(f) * rx * .86, -np.cos(f) * ry * .86, 0], n
    # Placas: (fila, ángulo desde adelante, largo, ancho)
    for r, f, L, w in ((735, .15, 62, 21), (726, -.75, 46, 16), (724, 1.05, 48, 16), (800, .1, 74, 20), (788, -.7, 58, 17), (786, .95, 60, 17), (858, .15, 66, 18), (846, -.85, 50, 14), (842, 1.1, 52, 14), (890, .3, 40, 14), (800, 1.9, 48, 15), (800, -1.7, 44, 14), (860, 2.0, 44, 13), (770, 2.7, 46, 15), (840, 2.8, 44, 14)):
        b, n = on(r, f); out.append(thorn(b + n * 6, Z_ + n * .10, L, w * .95, n * 7 + Z_ * 2, .40, np.cross(Z_, n), True))
    for r, f, L, w in ((716, 1.6, 34, 9), (752, 1.7, 42, 10), (742, -1.7, 32, 9), (792, 2.2, 36, 9), (822, 1.5, 36, 9), (816, -1.8, 34, 9), (858, 2.4, 30, 8), (866, 1.4, 26, 8), (778, -2.5, 32, 9), (874, -1.7, 24, 7)):
        b, n = on(r, f); k = g.uniform(.9, 1.15); out.append(thorn(b, n * .8 + Z_ * .75, L * k, w, -n * 1 + Z_ * 11))
    m = join(out); return m if sg > 0 else mirrored(m)


# ---------------------------------------------------------------- capa en jirones
RAGS = [(.03, 700, .06), (.10, 800, .075), (.17, 712, .045), (.25, 672, .05), (.33, 660, .05), (.385, 694, .045), (.44, 726, .045), (.517, 790, .045), (.58, 700, .05), (.655, 740, .045), (.74, 782, .05), (.81, 700, .045), (.89, 828, .08), (.97, 742, .06)]
HOLES = [(.13, 640, .013, 22), (.22, 628, .008, 14), (.41, 600, .010, 24), (.47, 655, .012, 16), (.62, 640, .012, 18), (.70, 655, .009, 26), (.79, 632, .014, 18), (.86, 690, .010, 20), (.55, 560, .006, 16)]


def cape(): return garb.cape_sheet(RAGS, HOLES, 644.0, 9)


JOBS = {"head": ("head", ()), "eyes": ("same", ("body", "eyes")), "mask": ("same", ("body", "mask")), "hair.cap": ("hair_cap", ()), "hair.locks": ("hair_locks", ()), "cape": ("cape", ()), "trousers": ("trousers", ()), "backspikes": ("backspikes", ())}
JOBS.update({n: ("same", (m, n)) for m, ns in (("garb", ("collar", "cowl", "tunic", "sash", "loin", "skirt")), ("hard", ("straps", "belts", "thigh", "buckles", "pouches", "kunai"))) for n in ns}); JOBS["pad.R"] = ("same", ("hard", "pad", -1))
JOBS.update({f"{n}.{s}": (n, (k,)) for n in ("arm", "claw_hand", "arm_spikes", "boot", "claw_foot", "leg_spikes") for s, k in (("L", 1), ("R", -1))})
