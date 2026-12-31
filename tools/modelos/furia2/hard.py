"""Piezas duras de la Furia, punto por punto: cuernos, dientes, garras, placas del lomo y la cola, pinchos y ojos."""
from base import *
import body
import garb as clothes


def normals(v, f):
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    n = np.stack([sum(np.bincount(f[:, k], fn[:, j], len(v)) for k in range(3)) for j in range(3)], 1)
    return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9)


def pack(v, f, n=None, q=None):
    """q: dos números por punto para la pintura. Cuerno, diente o garra: (9, largo); placa: (ancho, largo)."""
    v, f = np.asarray(v, float), np.asarray(f, int)
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    f = f[np.linalg.norm(fn, axis=1) > 1e-7]
    return v.astype(np.float32), f.astype(np.int32), (normals(v, f) if n is None else n).astype(np.float32), (np.zeros((len(v), 2)) if q is None else q).astype(np.float32)


def join(parts):
    v, f, n, q, base = [], [], [], [], 0
    for a, b, c, d in parts:
        v.append(a); f.append(b + base); n.append(c); q.append(d); base += len(a)
    return np.concatenate(v), np.concatenate(f), np.concatenate(n), np.concatenate(q)


def spike(pts, radii, seg=10, flat=1.0, side=None, rows=9, ridge=0.0, rings=0.0, n_rings=8, sides=0):
    """Cuerno, garra o diente: un cono que sigue una curva. rings: escalones; sides: caras planas (0 = redondo)."""
    pts = np.asarray(pts, float); t = np.linspace(0, 1, len(pts)); u = np.linspace(0, 1, rows)
    c = CubicSpline(t, pts)(u) if len(pts) > 2 else pts[0] + (pts[-1] - pts[0]) * u[:, None]
    r = PchipInterpolator(np.linspace(0, 1, len(radii)), radii)(u)
    if rings:
        k = u * n_rings
        r = r * (1 + rings * ((k % 1.0) - .35) * (u < .93))
    d = np.gradient(c, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True)
    ref = np.array(side if side is not None else (1, 0, 0), float)
    a = np.linspace(0, 2 * np.pi, seg, endpoint=False)
    shape = 1 + ridge * np.clip(np.cos(a), 0, 1) ** 6
    v = []
    for i in range(rows):
        s = unit(ref - d[i] * (ref @ d[i])); w = np.cross(d[i], s)
        v.append(c[i] + r[i] * shape[:, None] * (np.cos(a)[:, None] * s + flat * np.sin(a)[:, None] * w))
    v = np.concatenate(v)
    i = np.arange((rows - 1) * seg).reshape(rows - 1, seg); j = np.roll(i, -1, 1)
    f = np.concatenate([np.stack([i, j, j + seg], -1).reshape(-1, 3), np.stack([i, j + seg, i + seg], -1).reshape(-1, 3)])
    # Que las caras miren hacia afuera.
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); mid = v[f].mean(1) - c[np.repeat(np.arange(rows - 1), seg * 1).tolist() * 2]
    if (fn * mid).sum() < 0: f = f[:, ::-1]
    return pack(v, f, None, np.stack([np.full(rows * seg, 9.0), np.repeat(u, seg)], 1))


def flip(m):
    return (*mirrored(m[:3]), m[3])


def horns():
    pts = [P(30, 276, 146), P(47, 292, 139), P(62, 315, 128), P(73, 338, 112), P(74, 353, 90), P(62, 358, 66)]
    a = spike(pts, [15.5, 14.5, 13, 10.5, 7, .6], seg=16, flat=.88, side=(0, .3, 1), rows=46, rings=.13, n_rings=9.6)
    return {"horn.L": a, "horn.R": flip(a)}


def along(path, n, lo=0.0, hi=1.0):
    p = np.array(path, float); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]); s /= s[-1]
    return PchipInterpolator(s, p)(np.linspace(lo, hi, n))


def teeth():
    out, g = {}, rnd(4)
    for nm, path, n, sgn in (("tooth_up", body.UPPER_LIP, 11, -1), ("tooth_low", body.LOWER_LIP, 10, 1)):
        parts = []
        q = along(path, n, .02, .97)
        for i, (x, sx, row) in enumerate(q):
            ln = (np.interp(i, [0, 2, 3, 4, 7, n - 1], [8.5, 9, 17, 11, 10.5, 6]) if sgn < 0 else np.interp(i, [0, 2, 3, 4, 6, n - 1], [8, 9, 15, 10, 11, 7])) * g.uniform(.88, 1.1)
            r = ln * np.interp(ln, [6, 17], [.33, .25])
            tan = q[min(i + 1, n - 1)] - q[max(i - 1, 0)]
            t = unit([tan[0], tan[1], -tan[2]])
            inw = np.array([-.55 * min(x / 25, 1), .42 if i < 3 else .12, 0])      # metidos hacia adentro del labio
            root = np.array(P(x, sx, row)) + inw * 6 + np.array([0, 0, -sgn * 4.5])
            tip = root + np.array([0, 0, sgn * (ln + 4.5)]) + inw * 2.5 + t * g.uniform(-1, 1)
            bow = (root + tip) / 2 - inw * 2.4
            parts.append(spike([root, bow, tip], [r, r * .86, .25], seg=7, flat=.72, side=t, rows=5))
        m = join(parts); out[nm] = join([m, flip(m)])
    return out


def claws():
    out = {}
    parts = []
    for i, pts in enumerate(body.fingers()):
        (b, _), (a, r) = pts[-2], pts[-1]
        t = unit(a - b); back = -PALM if i < 4 else unit(FWD * .6 - PALM * .5); back = unit(back - t * (t @ back))
        ln = 24 if i < 4 else 23
        parts.append(spike([a - t * 3 + back * 2, a + t * ln * .45 + back * 3.2, a + t * ln * .9 - back * 2.5, a + t * ln * 1.18 - back * 9], [r * .84, r * .74, r * .42, .3], seg=9, flat=.78, side=back, rows=8))
    out["claw_hand.L"] = join(parts); out["claw_hand.R"] = flip(out["claw_hand.L"])
    parts = []
    for (a, b, c, r) in body.TOES + [body.DEW]:
        A, B, C_ = body.foot_world(*a), body.foot_world(*b), body.foot_world(*c)
        t = C_ - B; t[2] *= .35; t = unit(t); up = np.array([0, 0, 1.0]); up = unit(up - t * t[2])
        k = 1.0 if r > 12 else .62
        start = C_ + up * r * .18
        parts.append(spike([start - t * 5 * k, start + t * 13 * k + up * 2.5 * k, start + t * 26 * k - up * 4 * k, np.array([*(start + t * 34 * k)[:2], max(start[2] - 19 * k, 1.5)])], [r * .74, r * .66, r * .38, .4], seg=10, flat=.8, side=up, rows=9))
    out["claw_foot.L"] = join(parts); out["claw_foot.R"] = flip(out["claw_foot.L"])
    return out


def plate(c, T, S_, N, w, l, h, lift=0.0, seed=0, points=1.0, curve=0.0, wrap=0.0):
    """Placa ósea: ancha arriba, con dos puntas al costado y un pico al final. T: hacia dónde apunta; N: hacia afuera."""
    g = rnd(seed)
    us = np.array([-1, -.72, -.38, -.0, .0, .38, .72, 1]); vs = np.array([0, .16, .36, .56, .74, .88, 1.0])
    wide = np.interp(vs, [0, .16, .36, .56, .74, .88, 1], [.62, .86, .96, 1.0 + .16 * points, .74, .44, .07])
    top, bot = [], []
    for i, v in enumerate(vs):
        for k, u in enumerate(us):
            x = u * w * wide[i] * (1 + g.uniform(-.03, .03))
            y = l * (v - .13 * abs(u) * points * (v > .3) * (v < .8) + .05 * abs(u) ** 2 * (v < .2))
            bend = curve * (x / w) ** 2                                               # abraza el lomo o la cola
            crest = h * np.interp(v, [0, .2, .62, .88, 1], [.16, .40, .86, 1.0, .80]) * (1 - abs(u)) ** 1.25
            edge = 4.2 * np.interp(abs(u), [0, .72, 1], [1, 1, .55]) * np.interp(v, [0, .1, .9, 1], [.7, 1, 1, .8])
            p = np.asarray(c) + T * y + S_ * x - N * bend
            if wrap:                                                                  # sigue la redondez de la cola
                a = x / wrap; R = np.cos(a) * N + np.sin(a) * S_; o = np.asarray(c) + T * y - N * wrap
                top.append(o + R * (wrap + lift * v + crest + edge)); bot.append(o + R * (wrap + lift * v * .35 - 5.0))
                continue
            top.append(p + N * (lift * v + crest + edge)); bot.append(p + N * (lift * v * .35 - 5.0))
    m, k = len(vs), len(us)
    F, V = [], np.array(top + bot)
    q = np.arange(m * k).reshape(m, k)
    for i in range(m - 1):
        for j in range(k - 1):
            if j == 3: continue
            a, b, c_, d = q[i, j], q[i, j + 1], q[i + 1, j + 1], q[i + 1, j]
            F += [[a, b, c_], [a, c_, d]]
    off = m * k
    rim = [q[0, j] for j in range(k)] + [q[i, -1] for i in range(1, m)] + [q[-1, j] for j in range(k - 2, -1, -1)] + [q[i, 0] for i in range(m - 2, 0, -1)]
    for a, b in zip(rim, rim[1:] + rim[:1]):
        F += [[a, a + off, b + off], [a, b + off, b]]
    F = np.array(F)
    # Cada cara con su propia luz: son placas talladas, con el filo del medio bien marcado.
    fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]])
    if (fn[:len(F) // 2] @ N).sum() < 0: F = F[:, ::-1]; fn = -fn
    keep = np.linalg.norm(fn, axis=1) > 1e-6; F, fn = F[keep], fn[keep]
    group = np.where(F.min(1) * 0 + (F.max(1) >= off), 2, np.where((F % k).max(1) <= 3, 0, 1))
    v, f, n, uv = [], [], [], []
    quv = np.tile(np.stack(np.meshgrid(vs, us, indexing="ij")[::-1], -1).reshape(-1, 2), (2, 1))
    base = 0
    for gr in range(3):
        fs, fa = F[group == gr], fn[group == gr]
        ids, inv = np.unique(fs, return_inverse=True); inv = inv.reshape(-1, 3)
        nn = np.stack([sum(np.bincount(inv[:, a], fa[:, b], len(ids)) for a in range(3)) for b in range(3)], 1)
        v.append(V[ids]); uv.append(quv[ids] + [0, 0 if gr < 2 else 5]); f.append(inv + base); n.append(nn / (np.linalg.norm(nn, axis=1, keepdims=True) + 1e-9)); base += len(ids)
    return np.concatenate(v).astype(np.float32), np.concatenate(f).astype(np.int32), np.concatenate(n).astype(np.float32), np.concatenate(uv).astype(np.float32)


# Placas del lomo: fila de arriba, medio ancho, largo, alto del pico. Y las chicas de los costados.
BACK_PLATES = [(126, 27, 62, 30), (166, 42, 66, 36), (218, 38, 64, 34), (264, 33, 60, 30), (310, 24, 56, 22)]
BACK_SPIKES = [(60, 168, 42, 19), (61, 209, 44, 19), (54, 254, 41, 17.5), (46, 296, 33, 14), (37, 331, 23, 10)]


def back_point(x, row):
    ang = clothes.back_angle(x, zz(row))
    p = clothes.ring_point(ang, zz(row), 1.0)
    e = clothes.ring_point(ang, zz(row + 6), 1.0) - clothes.ring_point(ang, zz(row - 6), 1.0)
    s = clothes.ring_point(ang + .03, zz(row), 1.0) - clothes.ring_point(ang - .03, zz(row), 1.0)
    T = unit(e); S_ = unit(s - T * (T @ s)); N = np.cross(S_, T)
    if N[1] < 0: N = -N
    return p, T, S_, N


def plates():
    parts = []
    for i, (row, w, l, h) in enumerate(BACK_PLATES[::-1]):
        a, T, S_, N = back_point(0.0, row); b = back_point(0.0, row + l * .8)[0]
        T = unit(b - a); N = unit(N - T * (T @ N)); S_ = np.cross(T, N)
        parts.append(plate(a, T, S_, N, w, l, h, lift=9, seed=i, points=1.0, curve=9))
    for x, row, ln, r in BACK_SPIKES:
        for sg in (1, -1):
            a, T, S_, N = back_point(x * sg, row)
            up = unit(N * .82 + np.array([.32 * sg, .0, .42]))
            parts.append(spike([a - N * 6, a + up * ln * .5, a + up * ln + T * 3], [r, r * .74, .4], seg=6, flat=.62, side=(0, 0, 1), rows=6))
    out = {"plate": join(parts)}
    parts = []
    L = tail_curve(10)[1][-1]
    at = 26.0; i = 0
    while at < L * .93:
        c, d, s_, up, r, _ = tail_frame(at)
        l = np.interp(at / L, [0, .5, 1], [60, 46, 17]); n2 = tail_frame(min(at + l * .7, L * .99))
        d = unit(n2[0] + n2[3] * n2[4] - (c + up * r)); up = unit(up - d * (up @ d)); s_ = np.cross(d, up)
        parts.append(plate(c + up * r * .985, d, s_, up, r * np.interp(at / L, [0, 1], [1.32, 1.2]), l * 1.34, np.interp(at / L, [0, .5, 1], [15, 13, 5]), lift=r * .13, seed=20 + i, points=1.25, wrap=r))
        at += l * .80; i += 1
    out["scute"] = join(parts)
    # Pinchitos en la cabeza y en los costados de la cola.
    small = []
    for x, sx, row, ln, r in ((0, 262, 133, 11, 5.0), (0, 282, 125, 15, 6.0), (0, 304, 120, 17, 6.5), (0, 328, 119, 14, 6.0), (17, 288, 126, 9, 4.2), (24, 310, 126, 11, 4.6), (20, 334, 124, 9, 4.2)):
        for sg in ((1, -1) if x else (1,)):
            a = np.array(P(x * sg, sx, row + 4))
            small.append(spike([a, a + [x * sg * .10, ln * .30, ln * .75], a + [x * sg * .16, ln * .85, ln * 1.25]], [r, r * .66, .3], seg=7, flat=.75, side=(0, 1, 0), rows=5))
    out["crest"] = join(small)
    return out


def cuff_spikes():
    out = []
    ax = clothes.CUFF_AX; c = clothes.CUFF_C
    u = unit(np.cross(ax, [0, 1, 0.0])); v = np.cross(ax, u)
    for a in np.arange(0, 6.28, 6.2832 / 9):
        d = u * np.cos(a) + v * np.sin(a); root = c + d * (clothes.CUFF_R + 1.0)
        out.append(spike([root, root + d * 9, root + d * 20], [8.2, 4.6, .35], seg=9, rows=5, side=ax))
    m = join(out)
    return {"spikes.L": m, "spikes.R": flip(m)}


def eyes():
    out = {}
    for sd, sg in (("L", 1), ("R", -1)):
        lat, lon = np.meshgrid(np.linspace(-np.pi / 2, np.pi / 2, 16), np.linspace(0, 2 * np.pi, 24, endpoint=False), indexing="ij")
        n = np.stack([np.cos(lat) * np.cos(lon), np.cos(lat) * np.sin(lon), np.sin(lat)], -1).reshape(-1, 3)
        i = np.arange(15 * 24).reshape(15, 24); j = np.roll(i, -1, 1)
        f = np.concatenate([np.stack([i, j, j + 24], -1).reshape(-1, 3), np.stack([i, j + 24, i + 24], -1).reshape(-1, 3)])
        out[f"eye.{sd}"] = pack(body.EYE * [sg, 1, 1] + n * (body.EYE_R - .3), f, n)
    return out


def build(_):
    return {**horns(), **teeth(), **claws(), **plates(), **cuff_spikes(), **eyes()}
