"""Base común para esculpir a los personajes (sale de lo que se hizo con Tali y su Furia).

Todos usan las mismas medidas: los dibujos se alinean antes (alinear.py) a un lienzo de 1024 x 1024 con el
centro en 512 y el piso en la fila 960. X = hacia la izquierda del personaje, Y = hacia atrás, Z = hacia arriba."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.append(os.path.join(HERE, "..", "tali2"))
import numpy as np
from sdf import *
from matplotlib_free import inside_distance
from scipy.interpolate import PchipInterpolator, CubicSpline

CX, FLOOR = 512.0, 960.0


def zz(row): return FLOOR - np.asarray(row, dtype=np.float32)


def P(x, col, row):
    """Punto: X y dónde cae en el dibujo del lado izquierdo (columna, fila)."""
    return (float(x), float(col) - CX, float(FLOOR - row))


def F(col, row, y=0.0):
    """Punto a partir del dibujo de frente (columna, fila) y su profundidad."""
    return (float(col) - CX, float(y), float(FLOOR - row))


def C(x, col, row, r): return (*P(x, col, row), r)


def unit(v):
    v = np.asarray(v, float)
    return v / np.linalg.norm(v)


def rnd(seed): return np.random.default_rng(seed)


def zigzag(t, seed, n):
    """Borde rasgado: picos de distinto largo. t de 0 a 1 (cíclico), devuelve 0 a 1."""
    g = rnd(seed)
    x = np.sort((np.arange(n) + g.uniform(-.3, .3, n)) / n % 1.0)
    h = np.where(np.arange(n) % 2 == 0, g.uniform(.0, .35, n), g.uniform(.6, 1.0, n))
    return np.interp(np.mod(t, 1.0), np.concatenate([[x[-1] - 1], x, [x[0] + 1]]), np.concatenate([[h[-1]], h, [h[0]]])).astype(np.float32)


def mirrored(m):
    k = np.array([-1, 1, 1], np.float32)
    return (m[0] * k, m[1][:, ::-1].copy(), m[2] * k, *m[3:])


flip = mirrored


def spindle(p, a, b, r, flat=1.0, side=(1, 0, 0)):
    """Músculo: huso de a hasta b, con su parte más gorda (r) en el medio."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    T = unit(b - a); S_ = unit(np.asarray(side, float) - T * np.dot(side, T)); N_ = np.cross(T, S_)
    c = (a + b) / 2; q = [p[i] - c[i] for i in range(3)]
    loc = [sum(q[i] * float(v[i]) for i in range(3)).astype(np.float32) for v in (S_, N_, T)]
    return ell(loc, (0, 0, 0), (r * flat, r, np.linalg.norm(b - a) / 2))


def local(p, o, X_, Y_, Z_):
    """Coordenadas en un marco propio."""
    q = [p[i] - o[i] for i in range(3)]
    return [sum(q[i] * float(v[i]) for i in range(3)).astype(np.float32) for v in (X_, Y_, Z_)]


def limb(p, pts, k=3.0, power=2.0):
    """Miembro o tela en tubo: pts = (centro xyz, radio de lado, radio de fondo), con secciones perpendiculares al eje."""
    pts = [np.asarray(a, float) for a in pts]; d = None
    for a, b in zip(pts[:-1], pts[1:]):
        T = unit(b[:3] - a[:3]); S_ = unit(np.array([1.0, 0, 0]) - T * T[0]); N_ = np.cross(T, S_); L = np.linalg.norm(b[:3] - a[:3])
        u, v, t = local(p, a[:3], S_, N_, T); h = np.clip(t / L, 0, 1)
        ra, rb = a[3] + (b[3] - a[3]) * h, a[4] + (b[4] - a[4]) * h
        over = t - h * L
        e = (np.sqrt(np.abs(u / ra) ** power + np.abs(v / rb) ** power + (over / np.minimum(ra, rb)) ** 2) - 1) * np.minimum(ra, rb)
        d = e if d is None else (np.minimum(d, e) if k <= 0 else smin(d, e, k))
    return d


def spline(pts, n=8, each=None):
    """Curva suave por los puntos (y lo que traigan de más, como el radio)."""
    t = np.array(pts, float); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(t[:, :3], axis=0), axis=1))])
    u = np.linspace(0, s[-1], each or (len(t) - 1) * n + 1)
    q = CubicSpline(s, t)(u)
    if t.shape[1] > 3: q[:, 3:] = PchipInterpolator(s, t[:, 3:])(u)
    return q


def cord(p, pts, r, k=0.0):
    """Cordón o correa redonda que sigue una curva."""
    q = spline(pts, 6)
    return chain(p, [(*a[:3], r) for a in q], k)


def poly_xz(p, poly):
    """Distancia a un contorno visto de frente (lista de (x, fila)). La grilla tiene que ser pareja."""
    q = np.array([(a, FLOOR - b) for a, b in poly], float)
    return inside_distance(p[0][:, 0, :], p[2][:, 0, :], q)[:, None, :]


def poly_yz(p, poly):
    """Distancia a un contorno visto de costado (lista de (columna, fila) del dibujo izquierdo)."""
    q = np.array([(a - CX, FLOOR - b) for a, b in poly], float)
    return inside_distance(p[1][0, :, :], p[2][0, :, :], q)[None, :, :]


# ---------------------------------------------------------------- piezas punto por punto
def normals(v, f):
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    n = np.stack([sum(np.bincount(f[:, k], fn[:, j], len(v)) for k in range(3)) for j in range(3)], 1)
    return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9)


def pack(v, f, n=None, q=None):
    """q: dos números por punto para la pintura (cuerno, diente o garra: (9, largo de 0 a 1))."""
    v, f = np.asarray(v, float), np.asarray(f, int)
    f = f[np.linalg.norm(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]), axis=1) > 1e-7]
    return v.astype(np.float32), f.astype(np.int32), (normals(v, f) if n is None else n).astype(np.float32), (np.zeros((len(v), 2)) if q is None else np.asarray(q)).astype(np.float32)


def join(parts):
    v, f, n, q, base = [], [], [], [], 0
    for a, b, c, d in parts:
        v.append(a); f.append(b + base); n.append(c); q.append(d); base += len(a)
    return np.concatenate(v), np.concatenate(f), np.concatenate(n), np.concatenate(q)


def outward(v, f, inside):
    """Da vuelta las caras si miran hacia adentro. inside: un punto de adentro por cara (o uno solo)."""
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    return f[:, ::-1] if (fn * (v[f].mean(1) - inside)).sum() < 0 else f


def spike(pts, radii, seg=10, flat=1.0, side=None, rows=9, ridge=0.0, rings=0.0, n_rings=8, keel=0.0):
    """Cuerno, garra o diente: un cono que sigue una curva. keel: filo de los dos lados (hoja)."""
    pts = np.asarray(pts, float); t = np.linspace(0, 1, len(pts)); u = np.linspace(0, 1, rows)
    c = CubicSpline(t, pts)(u) if len(pts) > 2 else pts[0] + (pts[-1] - pts[0]) * u[:, None]
    r = PchipInterpolator(np.linspace(0, 1, len(radii)), radii)(u)
    if rings: r = r * (1 + rings * ((u * n_rings % 1.0) - .35) * (u < .93))
    d = np.gradient(c, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True) + 1e-9
    ref = np.array(side if side is not None else (1, 0, 0), float); a = np.linspace(0, 2 * np.pi, seg, endpoint=False)
    shape = 1 + ridge * np.clip(np.cos(a), 0, 1) ** 6 + keel * np.abs(np.cos(a)) ** 5
    v = []
    for i in range(rows):
        s = unit(ref - d[i] * (ref @ d[i])); w = np.cross(d[i], s)
        v.append(c[i] + r[i] * shape[:, None] * (np.cos(a)[:, None] * s + flat * np.sin(a)[:, None] * w))
    v.append(c[:1]); v = np.concatenate(v)
    i = np.arange((rows - 1) * seg).reshape(rows - 1, seg); j = np.roll(i, -1, 1); cap = rows * seg
    f = np.concatenate([np.stack([i, j, j + seg], -1).reshape(-1, 3), np.stack([i, j + seg, i + seg], -1).reshape(-1, 3), np.stack([j[0], i[0], np.full(seg, cap)], -1)])
    mid = np.concatenate([np.repeat(c[:-1], seg, 0), np.repeat(c[:-1], seg, 0), np.repeat(c[1:2], seg, 0)])
    return pack(v, outward(v, f, mid), None, np.stack([np.full(cap + 1, 9.0), np.append(np.repeat(u, seg), 0)], 1))


def ball(c, r, seg=24, rings=16, q=None):
    lat, lon = np.meshgrid(np.linspace(-np.pi / 2, np.pi / 2, rings), np.linspace(0, 2 * np.pi, seg, endpoint=False), indexing="ij")
    n = np.stack([np.cos(lat) * np.cos(lon), np.cos(lat) * np.sin(lon), np.sin(lat)], -1).reshape(-1, 3)
    i = np.arange((rings - 1) * seg).reshape(rings - 1, seg); j = np.roll(i, -1, 1)
    f = np.concatenate([np.stack([i, j, j + seg], -1).reshape(-1, 3), np.stack([i, j + seg, i + seg], -1).reshape(-1, 3)])
    r = np.broadcast_to(np.asarray(r, float), 3); v = np.asarray(c) + n * r
    m = n / r; m /= np.linalg.norm(m, axis=1, keepdims=True)
    return pack(v, f, m, None if q is None else np.tile(q, (len(v), 1)))


def lathe(o, axis, profile, seg=24, squash=1.0, side=None, crease=35.0, q=None, start=0.0):
    """Pieza torneada: profile = (distancia sobre el eje, radio). Los cantos vivos quedan vivos."""
    A = unit(axis); s = unit(np.cross(A, [0, 0, 1.0]) if side is None and abs(A[2]) < .9 else (np.cross(A, [0, 1.0, 0]) if side is None else np.asarray(side, float) - A * np.dot(side, A)))
    w = np.cross(A, s); a = start + np.linspace(0, 2 * np.pi, seg, endpoint=False); pr = np.array(profile, float)
    v = np.concatenate([np.asarray(o) + A * h + r * (np.cos(a)[:, None] * s + squash * np.sin(a)[:, None] * w) for h, r in pr])
    i = np.arange((len(pr) - 1) * seg).reshape(-1, seg); j = np.roll(i, -1, 1)
    f = np.concatenate([np.stack([i, j, j + seg], -1).reshape(-1, 3), np.stack([i, j + seg, i + seg], -1).reshape(-1, 3)])
    # Hacia afuera: con el perfil recorrido de abajo hacia arriba.
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); rad = v[f].mean(1) - np.asarray(o); rad -= (rad @ A)[:, None] * A
    if (fn * rad).sum() < 0: f = f[:, ::-1]
    return sharp(v, f, crease, None if q is None else np.tile(q, (len(v), 1)))


def sharp(v, f, angle=35.0, q=None):
    """Normales suaves salvo en los cantos: separa los puntos donde dos caras forman un ángulo grande."""
    v, f = np.asarray(v, float), np.asarray(f, int)
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); ar = np.linalg.norm(fn, axis=1); keep = ar > 1e-7
    f, fn, ar = f[keep], fn[keep], ar[keep]; un = fn / ar[:, None]; lim = np.cos(np.radians(angle))
    _, same = np.unique(np.round(v, 3), axis=0, return_inverse=True); same = same.reshape(-1)
    order = np.argsort(same[f].ravel(), kind="stable"); flat = same[f].ravel()[order]
    cuts = np.flatnonzero(np.diff(flat)) + 1
    out_v, out_n, out_q, idx, at = [], [], [], np.zeros(f.size, int), 0
    for grp in np.split(order, cuts):
        fi = grp // 3; N = un[fi]; near = (N @ N.T) > lim
        nn = near @ (N * ar[fi][:, None]); nn /= np.linalg.norm(nn, axis=1, keepdims=True) + 1e-9
        key, inv = np.unique(np.round(nn, 2), axis=0, return_inverse=True); inv = inv.reshape(-1)
        for k in range(len(key)):
            m = grp[inv == k]; idx[m] = at; at += 1
            vi = f.ravel()[m[0]]; out_v.append(v[vi]); out_n.append(nn[inv == k][0]); out_q.append((0, 0) if q is None else q[vi])
    return pack(np.array(out_v), idx.reshape(-1, 3), np.array(out_n), np.array(out_q, float))


def slab(outline, thick, frame, bevel=0.0, crease=35.0, q=None, bulge=0.0):
    """Placa con un contorno (x, y) en un marco (origen, eje x, eje y): caja con forma, de canto biselado."""
    o, X_, Y_ = (np.asarray(a, float) for a in frame); N = np.cross(X_, Y_); pts = np.array(outline, float); n = len(pts)
    if np.sum(pts[:, 0] * np.roll(pts[:, 1], -1) - np.roll(pts[:, 0], -1) * pts[:, 1]) < 0: pts = pts[::-1]
    e = np.roll(pts, -1, 0) - pts; e /= np.linalg.norm(e, axis=1, keepdims=True) + 1e-9; nr = np.stack([e[:, 1], -e[:, 0]], 1)
    m = nr + np.roll(nr, 1, 0); m /= np.maximum((m * nr).sum(1, keepdims=True), .35)
    rows = [(0.0, -thick / 2), (bevel, -thick / 2 + 0), (0, -thick / 2 + bevel), (0, thick / 2 - bevel), (bevel, thick / 2)] if bevel else [(0, -thick / 2), (0, thick / 2)]
    if bevel: rows = rows[1:]
    ring = lambda ins, h: o + (pts - m * ins)[:, :1] * X_ + (pts - m * ins)[:, 1:] * Y_ + N * h
    v = np.concatenate([ring(*r) for r in rows]); F_ = []
    i = np.arange((len(rows) - 1) * n).reshape(-1, n); j = np.roll(i, -1, 1)
    F_ += np.concatenate([np.stack([i, j, j + n], -1).reshape(-1, 3), np.stack([i, j + n, i + n], -1).reshape(-1, 3)]).tolist()
    tri = earcut(pts); last = (len(rows) - 1) * n
    F_ += [[last + a, last + b, last + c] for a, b, c in tri] + [[c, b, a] for a, b, c in tri]
    return sharp(v, np.array(F_), crease, None if q is None else np.tile(q, (len(v), 1)))


def earcut(p):
    """Triángulos de un contorno simple (en sentido antihorario)."""
    idx = list(range(len(p))); out = []; cr = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]); guard = 0
    while len(idx) > 3 and guard < 4000:
        guard += 1; best = None
        for k in range(len(idx)):
            a, b, c = idx[k - 1], idx[k], idx[(k + 1) % len(idx)]; A, B, C_ = p[a], p[b], p[c]
            if cr(A, B, C_) <= 1e-9: continue
            if any(cr(A, B, p[o]) >= 0 and cr(B, C_, p[o]) >= 0 and cr(C_, A, p[o]) >= 0 for o in idx if o not in (a, b, c)): continue
            d = np.linalg.norm(C_ - A)
            if best is None or d < best[0]: best = (d, k, (a, b, c))
        if best is None: break
        out.append(best[2]); idx.pop(best[1])
    if len(idx) == 3: out.append(tuple(idx))
    return out


def surface(grid, closed=True, thick=0.0, q=None, n_out=None, crease=0):
    """Malla de una grilla de puntos [u, v, xyz]. closed: la segunda dirección da la vuelta. thick: le da cuerpo de tela
    (cara de afuera, forro y borde). n_out: hacia dónde es afuera (un punto de adentro por fila o uno solo)."""
    g = np.asarray(grid, float); a, b = g.shape[:2]; v = g.reshape(-1, 3)
    i = np.arange(a * b).reshape(a, b); r = np.roll(i, -1, 1) if closed else i[:, 1:]; l = i if closed else i[:, :-1]
    f = np.concatenate([np.stack([l[:-1], r[:-1], r[1:]], -1).reshape(-1, 3), np.stack([l[:-1], r[1:], l[1:]], -1).reshape(-1, 3)])
    uv = np.stack(np.meshgrid(np.linspace(0, 1, a), np.linspace(0, 1, b), indexing="ij"), -1).reshape(-1, 2) if q is None else np.asarray(q).reshape(-1, 2)
    inside = v.mean(0) if n_out is None else np.asarray(n_out, float)
    if inside.ndim == 2: inside = np.repeat(inside, b, 0)[f].mean(1)
    f = outward(v, f, inside); n = normals(v, f)
    if not thick: return pack(v, f, n, uv)
    vi = v - n * thick; m = len(v); fb = f[:, ::-1] + m
    e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]); key = np.sort(e, 1); _, first, cnt = np.unique(key, axis=0, return_index=True, return_counts=True)
    rim = e[first[cnt == 1]]                                # el canto, con sus propios puntos
    rv = np.concatenate([v[rim[:, 0]], v[rim[:, 1]], vi[rim[:, 1]], vi[rim[:, 0]]]); k = len(rim); o = 2 * m + np.arange(k)
    rf = np.concatenate([np.stack([o + k, o, o + 3 * k], -1), np.stack([o + k, o + 3 * k, o + 2 * k], -1)])
    rn = np.cross(v[rim[:, 1]] - v[rim[:, 0]], n[rim[:, 0]]); rn /= np.linalg.norm(rn, axis=1, keepdims=True) + 1e-9
    V_ = np.concatenate([v, vi, rv]); F_ = np.concatenate([f, fb, rf]); N_ = np.concatenate([n, -n, np.tile(rn, (4, 1))])
    ruv = np.concatenate([uv[rim[:, 0]], uv[rim[:, 1]], uv[rim[:, 1]], uv[rim[:, 0]]])
    # El segundo número lleva +10 en el forro, para pintarlo distinto.
    return pack(V_, F_, N_, np.concatenate([uv, uv + [0, 10], ruv]))


def strap(path, width, thick, normal, closed=True, q=None, crease=40):
    """Correa plana: sigue una curva; normal = hacia afuera en cada punto."""
    c, nr = np.asarray(path, float), np.asarray(normal, float); nr = nr / np.linalg.norm(nr, axis=1, keepdims=True)
    t = (np.roll(c, -1, 0) - np.roll(c, 1, 0)) if closed else np.gradient(c, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True)
    w = np.cross(t, nr); w /= np.linalg.norm(w, axis=1, keepdims=True); wd = np.broadcast_to(np.asarray(width, float), len(c))[:, None] / 2; b = min(thick * .35, 1.2)
    sec = [(-1, 0, 0), (-1, thick - b, 0), (-1, thick, b), (1, thick, -b), (1, thick - b, 0), (1, 0, 0)]
    g = np.stack([c + w * (s * wd + o) + nr * h for s, h, o in sec], 1); n, k = len(c), len(sec)
    i = np.arange(n * k).reshape(n, k); nx = np.roll(i, -1, 0) if closed else i[1:]; cu = i if closed else i[:-1]
    f = [np.stack([cu, np.roll(cu, -1, 1), np.roll(nx, -1, 1)], -1).reshape(-1, 3), np.stack([cu, np.roll(nx, -1, 1), nx], -1).reshape(-1, 3)]
    if not closed: f += [np.array([[i[0, 0], i[0, a + 1], i[0, a]] for a in range(1, k - 1)]), np.array([[i[-1, 0], i[-1, a], i[-1, a + 1]] for a in range(1, k - 1)])]
    f = np.concatenate(f); v = g.reshape(-1, 3)
    mid = np.repeat(c + nr * thick / 2, k, 0)[f].mean(1)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))])
    uv = np.stack(np.broadcast_arrays(s[:, None], np.array([a for a, _, _ in sec], float)), -1).reshape(-1, 2) if q is None else np.tile(q, (len(v), 1))
    return sharp(v, outward(v, f, mid), crease, uv)


def tube_mesh(path, radius, seg=8, closed=False, q=None):
    """Cordón o caño: malla redonda sobre una curva."""
    c = np.asarray(path, float); r = np.broadcast_to(np.asarray(radius, float), len(c)); t = (np.roll(c, -1, 0) - np.roll(c, 1, 0)) if closed else np.gradient(c, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True) + 1e-9
    s = unit(np.cross(t[0], [.3, .5, .8])); g = []
    a = np.linspace(0, 2 * np.pi, seg, endpoint=False)
    for i in range(len(c)):
        s = unit(s - t[i] * (s @ t[i])); w = np.cross(t[i], s); g.append(c[i] + r[i] * (np.cos(a)[:, None] * s + np.sin(a)[:, None] * w))
    g = np.array(g + ([g[0]] if closed else [])); m = np.concatenate([c, c[:1]]) if closed else c
    L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(m, axis=0), axis=1))])
    uv = np.stack(np.broadcast_arrays(L[:, None], a[None] / 6.2832), -1) if q is None else np.tile(q, (g.shape[0] * seg, 1))
    out = [surface(g, True, 0, uv, m)]
    if not closed:
        for k in (0, -1): out.append(ball(c[k], r[k] * .98, seg, 5, (0, 0) if q is None else q))
    return join(out)


def ring_at(d_at, angles, z):
    """Contorno de una sección a cierta altura: d_at(ang, z) -> punto. Para pasar correas sobre el cuerpo."""
    return np.array([d_at(a, z) for a in angles])


def reach(field, info, origin, dirs, far=300.0, off=0.0):
    """Tira rayos desde adentro de un volumen esculpido y devuelve dónde sale cada uno (más off)."""
    lo, step = info; o = np.broadcast_to(np.asarray(origin, float), np.shape(dirs)); t = np.arange(0, far, step * .5)
    pts = o[:, None] + np.asarray(dirs)[:, None] * t[None, :, None]; c = (pts - lo) / step
    v = nd.map_coordinates(field, c.reshape(-1, 3).T, order=1, mode="nearest").reshape(len(o), -1)
    inside = v < 0; last = np.where(inside.any(1), inside.shape[1] - 1 - np.argmax(inside[:, ::-1], 1), 0)
    return o + np.asarray(dirs) * (t[last] + off)[:, None]


def cloth(nu, nv, sd, place, thick=2.4, uv=None, n_out=None):
    """Tela con el borde rasgado y agujeros: una grilla de 0 a 1 recortada donde sd(u, v) < 0 y llevada al espacio por place(u, v).
    El corte es exacto (parte los triángulos), así los jirones quedan en punta con pocos puntos."""
    a, b = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv), indexing="ij"); pt = np.stack([a, b], -1).reshape(-1, 2); s = np.asarray(sd(pt[:, 0], pt[:, 1]), float); s = np.where(np.abs(s) < 1e-4, 1e-4, s)
    i = np.arange(nu * nv).reshape(nu, nv); flip_ = (np.add.outer(np.arange(nu - 1), np.arange(nv - 1)) % 2).ravel() == 1
    A, B_, C_, D_ = i[:-1, :-1].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(), i[:-1, 1:].ravel()
    tr = np.concatenate([np.where(flip_[:, None], np.stack([A, B_, D_], 1), np.stack([A, B_, C_], 1)), np.where(flip_[:, None], np.stack([B_, C_, D_], 1), np.stack([A, C_, D_], 1))])
    pts, cut, out = list(pt), {}, []

    def mid(j, k):
        key = (min(j, k), max(j, k))
        if key not in cut: t = s[j] / (s[j] - s[k]); cut[key] = len(pts); pts.append(pt[j] + (pt[k] - pt[j]) * t)
        return cut[key]
    for t in tr:
        on = s[t] > 0; c = on.sum()
        if c == 0: continue
        if c == 3: out.append(t); continue
        k = int(np.argmax(on)) if c == 1 else int(np.argmin(on)); x, y, z = t[k], t[(k + 1) % 3], t[(k + 2) % 3]
        if c == 1: out.append((x, mid(x, y), mid(x, z)))
        else: out += [(mid(x, y), y, z), (mid(x, y), z, mid(x, z))]
    f = np.array(out); used, inv = np.unique(f, return_inverse=True); f = inv.reshape(-1, 3); pt = np.array(pts)[used]; v = np.asarray(place(pt[:, 0], pt[:, 1]), float)
    q = pt if uv is None else np.asarray(uv(pt[:, 0], pt[:, 1]))
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); f = f[np.linalg.norm(fn, axis=1) > 1e-3]
    f = outward(v, f, v.mean(0) if n_out is None else np.asarray(n_out, float)); n = normals(v, f)
    # Normales de la superficie entera: en los picos finitos no se tuercen.
    e = 2e-3; du = np.asarray(place(np.minimum(pt[:, 0] + e, 1), pt[:, 1])) - np.asarray(place(np.maximum(pt[:, 0] - e, 0), pt[:, 1])); dv = np.asarray(place(pt[:, 0], np.minimum(pt[:, 1] + e, 1))) - np.asarray(place(pt[:, 0], np.maximum(pt[:, 1] - e, 0)))
    m = np.cross(du, dv); m /= np.linalg.norm(m, axis=1, keepdims=True) + 1e-9; n = m * np.sign((m * n).sum(1).mean() + 1e-9)
    if not thick: return pack(v, f, n, q)
    return pack(np.concatenate([v, v - n * thick]), np.concatenate([f, f[:, ::-1] + len(v)]), np.concatenate([n, -n]), np.concatenate([q, q + [0, 10]]))


def tatters(u, rows, seed, n, depth, sharp_=1.0):
    """Borde rasgado para cloth: hasta qué fila llega la tela en cada u. rows(u) = ruedo parejo; depth = largo de los jirones."""
    return np.asarray(rows, float) - depth * (1 - zigzag(u * .999, seed, n)) ** sharp_
