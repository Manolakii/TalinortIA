"""La ropa del Maestro: túnica cruzada, bata rasgada con vivos dorados, cuello parado, mangas anchas y bombacho."""
from base import *


def folds(v, wide, sharp_=2.0): return np.clip(np.sin(v / wide * 2 * np.pi), 0, 1) ** sharp_


def tunic():
    """Túnica de adentro: vueltas de tela que se cruzan en el pecho."""
    x, y, z, info = grid((-114, 416 - CX, zz(520)), (114, 606 - CX, zz(222)), 1.7); p = (x, y, z); row = FLOOR - z; d = smax(torso_d(p, 0), z - zz(232), 12); d = smin(d, upper_d(p, -7), 6); fr = np.clip((-y - 18) / 20, 0, 1)
    t = np.where(row < 352, row * .80 - x * .62, row + .10 * x); k = (t + 5 * noise(p, (40, 40, 40), 3)) / 15.0; f = k - np.floor(k); d = d - fr * (3.2 * f ** .8 * np.clip((1 - f) * 9, 0, 1) - 1)
    e = (row - 236) * .80 + x * .62 - 26; d = d - 2.4 * fr * np.clip(e / 1.5, 0, 1) * np.clip((4 + 330 - row) / 60, 0, 1); d = np.maximum(d, -limb(p, [(*P(0, 508, 210), 40, 42), (*P(0, 512, 240), 40, 42)], 2)); return mesh(np.maximum(d, zz(512) - z), info, 1)


def coat():
    x, y, z, info = grid((-196, 362 - CX, zz(862)), (196, 700 - CX, zz(214)), 1.95); p = (x, y, z); row = FLOOR - z; an = around(x, y); f = np.abs(an); lo = np.clip((row - 492) / 150, 0, 1)
    e, arm, h = coat_marks(x, y, z); d = coat_d(p)
    # Tablas del faldón, que nacen en la faja; arrugas de la espalda que tiran hacia la cintura; tela gastada.
    ph = an * 9 + .9 * np.sin(an * 2 + .7) + .5 * np.sin(row / 80 + an * 3); fl = np.sin(ph) * 10.0 + 4.0 * np.sin(an * 16 + 1.1 + .8 * np.sin(an * 3)); d = d - fl * lo * np.interp(f, [.4, .8, 1.3], [.35, .6, 1.0])
    d = d + 3.4 * folds(f * 78 + (row - 470) * .35 + 6 * noise(p, 40, 5), 26, 1.6) * np.clip((row - 350) / 60, 0, 1) * np.clip((506 - row) / 30, 0, 1) * np.clip((f - .5) / .4, 0, 1)
    d = d + 2.8 * folds(row * .8 + x * .75 + 9 * noise(p, 60, 6), 40, 1.8) * np.clip((f - 1.9) / .3, 0, 1) * np.clip((row - 262) / 40, 0, 1) * np.clip((430 - row) / 30, 0, 1) + 1.8 * noise(p, (40, 40, 60), 7) + 2.6 * folds(row * .9 - np.abs(x) * .9 + 8 * noise(p, 60, 9), 46, 1.8) * np.clip((1.3 - f) / .3, 0, 1) * np.clip((row - 250) / 30, 0, 1) * np.clip((440 - row) / 60, 0, 1)
    tr = np.maximum(np.clip((TRIM - e) / 1.4 + .5, 0, 1), np.clip((ATRIM - arm) / 1.4 + .5, 0, 1) * (row < 452)); d = d - 2.8 * tr
    d = smax(d, -(d + 7.2), 1.0); d = smax(d, -e, 1.5); d = smax(d, -arm, 1.6); d = smax(d, -h, 1.4)
    d = np.maximum(d, -limb(p, [(*P(0, 512, 205), 47, 54), (*P(0, 513, 243), 52, 58)], 3)); return mesh(d, info, 1)


CLOW = [(0, 572, 238), (30, 567, 238), (52, 550, 240), (60, 518, 244), (56, 486, 250), (47, 464, 258), (39, 448, 270)]        # abajo del cuello
CTOP = [(0, 578, 208), (32, 573, 206), (60, 558, 192), (75, 518, 192), (73, 480, 206), (60, 456, 229), (43, 441, 260)]


def collar():
    """Cuello parado, abierto hacia afuera, con el vivo dorado."""
    n = 61; t = np.linspace(-1, 1, n); u = np.linspace(0, 1, len(CLOW)); g = []; B, T = (np.stack([PchipInterpolator(u, np.array(c, float)[:, k])(np.abs(t)) for k in range(3)], 1) for c in (CLOW, CTOP))
    for v in np.linspace(0, 1, 11):
        q = B + (T - B) * v; q[:, 0] *= np.sign(t); out = np.stack([q[:, 0] / 60, (q[:, 1] - 514) / 60, 0 * t], 1); out /= np.linalg.norm(out, axis=1, keepdims=True); k = 2.6 * (v > .62) - 5.0 * np.sin(v * np.pi) + 1.8 * np.sin(t * 13 + 1) * v; row = q[:, 2] + 3.0 * np.sin(t * 17) * (v == 1); g.append(np.stack([q[:, 0], q[:, 1] - CX, zz(row)], 1) + out * k[:, None])
    return surface(np.array(g), False, 6.0, None, np.array([0, 2.0, 700.0]))


def sleeve(sg):
    x, y, z, info = grid((58, 440 - CX, zz(586)), (272, 670 - CX, zz(222)), 1.7); p = (x, y, z); d = sleeve_d(p); s, an = (v.reshape(x.shape) for v in sleeve_st(np.stack([x.ravel(), y.ravel(), z.ravel()], 1))); lo = np.clip((s - 140) / 100, 0, 1)
    # Tironeo en el codo, tablas en el vuelo y arrugas de arriba.
    d = d + 3.4 * folds(s * .9 + 16 * np.cos(an - 2.6) + 8 * noise(p, 40, 3), 27, 1.5) * np.clip(1 - np.abs(s - 140) / 66, 0, 1) * np.clip(.35 + np.cos(an - .6), 0, 1) + 2.8 * folds(s + 20 * np.sin(an + .4) + 6 * noise(p, 40, 4), 31, 1.6) * np.clip((110 - s) / 40, 0, 1) - 5.5 * np.sin(an * 5 + 1.2 + s * .012) * lo + 1.6 * noise(p, (30, 30, 40), 5)
    end = CUFF + 13 * np.clip(-np.cos(an), 0, 1) - 6 * np.clip(np.cos(an), 0, 1) - s + 1.6 * noise(p, (8, 8, 8), 6); d = d - 2.8 * np.clip((CTRIM - end) / 1.4 + .5, 0, 1)
    core = d + 6.6; d = smax(d, -np.maximum(core, 150 - s), 1.0); d = smax(d, -end, 1.5); d = np.maximum(d, 60 - x); m = mesh(d, info, 1); return m if sg > 0 else mirrored(m)


def trousers():
    x, y, z, info = grid((-152, 428 - CX, zz(872)), (152, 598 - CX, zz(508)), 1.9); p = (x, y, z); ax, row = np.abs(x), FLOOR - z; a = (ax, y, z); hip = smax(torso_d(p, -6), zz(592) - z, 14); d = smin(hip, limb(a, LEGS, 9, 2.2), 12)
    an = np.arctan2(ax - 76, -(y - 2)); d = d + 3.6 * np.clip(np.sin(an * 7 + 2 * noise(p, 60, 4)), 0, 1) ** 1.4 * np.clip(1 - np.abs(row - 818) / 46, 0, 1) + 3.0 * folds(row + .4 * (ax - 70) + 10 * noise(p, 50, 6), 34, 1.6) * np.clip((row - 660) / 40, 0, 1) * np.clip((800 - row) / 30, 0, 1) + 2.0 * noise(p, (36, 36, 26), 7)
    d = d - 4.6 * np.clip(np.sin(np.clip((row - 844) / 24, 0, 1) * np.pi), 0, 1) ** .6; return mesh(np.maximum(d, zz(868) - z), info, 1)


JOBS = {"tunic": ("tunic", ()), "coat": ("coat", ()), "collar": ("collar", ()), "sleeve.L": ("sleeve", (1,)), "sleeve.R": ("sleeve", (-1,)), "trousers": ("trousers", ())}
