"""Herramientas para esculpir con volúmenes (distancia con signo) y pasarlos a malla.

Todo se mide en píxeles de los dibujos del grupo: X = hacia la izquierda de Tali, Y = hacia atrás,
Z = hacia arriba (0 = el piso). Así el modelo cae justo encima de los dibujos.
"""
import os
import numpy as np
from scipy import ndimage as nd
from scipy.spatial import cKDTree
from skimage import measure

FRONT_CX, SIDE_CY, FLOOR = 506.0, 510.0, 940.0


def zz(py):
    """Fila del dibujo -> altura."""
    return FLOOR - np.asarray(py, dtype=np.float32)


DRAFT = float(os.environ.get("DRAFT", 1))  # 1.6: boceto rápido


def grid(lo, hi, step):
    step = step * DRAFT
    axes = [np.arange(a, b + step, step, dtype=np.float32) for a, b in zip(lo, hi)]
    x, y, z = np.meshgrid(*axes, indexing="ij")
    return x, y, z, (np.array(lo, dtype=np.float32), step)


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


def cone(p, a, b, r1, r2, squash=(1, 1, 1)):
    """Cápsula que se afina de r1 a r2."""
    s = np.asarray(squash, dtype=np.float32)
    a, b = np.asarray(a, np.float32) / s, np.asarray(b, np.float32) / s
    ba = b - a
    q = [p[i] / s[i] - a[i] for i in range(3)]
    t = np.clip((q[0] * ba[0] + q[1] * ba[1] + q[2] * ba[2]) / max(float(ba @ ba), 1e-6), 0, 1)
    d = np.sqrt(sum((q[i] - t * ba[i]) ** 2 for i in range(3)))
    return (d - (r1 + (r2 - r1) * t)) * float(s.min())


def chain(p, pts, k=0.0):
    d = None
    for (a, b) in zip(pts[:-1], pts[1:]):
        c = cone(p, a[:3], b[:3], a[3], b[3])
        d = c if d is None else (np.minimum(d, c) if k <= 0 else smin(d, c, k))
    return d


def ell(p, c, r):
    q = [(p[i] - c[i]) for i in range(3)]
    k0 = np.sqrt(sum((q[i] / r[i]) ** 2 for i in range(3)))
    k1 = np.sqrt(sum((q[i] / r[i] ** 2) ** 2 for i in range(3))) + 1e-6
    return k0 * (k0 - 1) / k1


def box(p, c, half, rot=None, r=0.0):
    q = [p[i] - c[i] for i in range(3)]
    if rot is not None:
        rot = np.asarray(rot, np.float32)
        q = [q[0] * rot[0, j] + q[1] * rot[1, j] + q[2] * rot[2, j] for j in range(3)]
    e = [np.abs(q[i]) - half[i] + r for i in range(3)]
    out = np.sqrt(sum(np.maximum(v, 0) ** 2 for v in e))
    return out + np.minimum(np.maximum(np.maximum(e[0], e[1]), e[2]), 0) - r


def tube(p, pts, k=0.0):
    """Tubo de sección elíptica: pts = (x, y, z, radio en x, radio en el plano de costado)."""
    d = None
    for a, b in zip(pts[:-1], pts[1:]):
        a, b = np.asarray(a, np.float32), np.asarray(b, np.float32)
        ba = b[1:3] - a[1:3]
        t = np.clip(((p[1] - a[1]) * ba[0] + (p[2] - a[2]) * ba[1]) / float(ba @ ba), 0, 1)
        m = [a[i] + (b[i] - a[i]) * t for i in range(5)]
        per = np.sqrt((p[1] - m[1]) ** 2 + (p[2] - m[2]) ** 2)
        e = (np.sqrt(((p[0] - m[0]) / m[3]) ** 2 + (per / m[4]) ** 2) - 1) * np.minimum(m[3], m[4])
        d = e if d is None else (np.minimum(d, e) if k <= 0 else smin(d, e, k))
    return d


def sheet(p, pts, thick, reach=14.0):
    """Lámina: distancia a una nube de puntos (x, y, z) menos su grosor (número o uno por punto)."""
    pts = np.asarray(pts, np.float32).reshape(-1, 3)
    out = np.full(p[0].shape, reach, np.float32)
    lo, hi = pts.min(0) - reach, pts.max(0) + reach
    m = np.ones(p[0].shape, bool)
    for i in range(3):
        m &= (p[i] > lo[i]) & (p[i] < hi[i])
    q = np.stack([p[0][m], p[1][m], p[2][m]], 1)
    d, i = cKDTree(pts).query(q, distance_upper_bound=reach * 1.8, workers=4)
    bad = ~np.isfinite(d)
    i[bad] = 0
    t = np.asarray(thick, np.float32)
    v = d - (t.reshape(-1)[i] if t.ndim else t)
    v[bad] = reach
    out[m] = np.minimum(v, reach)
    return out


_lattice = np.random.default_rng(7).random((64, 64, 64)).astype(np.float32) * 2 - 1


def noise(p, size, seed=0):
    """Ruido suave de -1 a 1; size: tamaño de la mancha (número o uno por eje)."""
    s = np.broadcast_to(np.asarray(size, np.float32), 3)
    c = [np.asarray(p[i], np.float32) / s[i] + seed * 7.31 * (i + 1) for i in range(3)]
    return nd.map_coordinates(_lattice, [v.ravel() for v in c], order=1, mode="grid-wrap").reshape(np.shape(p[0]))


def tufts(p, d, size, height, seed=0, near=14.0, stretch=(1, 1, 1.7)):
    """Mechones: sale una puntita por celda. Devuelve cuánto empujar la superficie hacia afuera."""
    out = np.zeros(d.shape, np.float32)
    m = np.abs(d) < near
    q = np.stack([p[i][m] / (size * stretch[i]) for i in range(3)], 1)
    rng = np.random.default_rng(seed)
    lo, hi = np.floor(q.min(0)) - 1, np.ceil(q.max(0)) + 1
    cells = np.stack(np.meshgrid(*[np.arange(a, b) for a, b in zip(lo, hi)], indexing="ij"), -1).reshape(-1, 3)
    pts = cells + rng.random(cells.shape)
    f, _ = cKDTree(pts).query(q, workers=4)
    out[m] = height * np.clip(1 - f / 0.75, 0, 1)
    return out


def even(f, step):
    """Convierte una función cualquiera en distancia pareja cerca de su superficie."""
    g = np.gradient(f, step)
    return f / np.maximum(np.sqrt(g[0] ** 2 + g[1] ** 2 + g[2] ** 2), 0.05)


def mesh(d, info, keep=1):
    """Malla con normales suaves. keep: cuántos pedazos sueltos conservar (0 = todos)."""
    lo, step = info
    d = np.pad(d, 1, constant_values=10.0)
    if keep:
        lab, n = nd.label(d < 0)
        if n > keep:
            size = nd.sum(np.ones_like(lab), lab, range(1, n + 1))
            ok = np.argsort(size)[::-1][:keep] + 1
            d = np.where((lab > 0) & ~np.isin(lab, ok), 0.5, d)
    v, f, _, _ = measure.marching_cubes(d, 0.0)
    g = np.gradient(nd.gaussian_filter(d, 0.7))
    n = np.stack([nd.map_coordinates(c, v.T, order=1) for c in g], 1)
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    v = (v - 1) * step + lo
    a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
    fn = np.cross(b - a, c - a)
    if (fn * n[f[:, 0]]).sum() < 0:
        f = f[:, ::-1]
    return v.astype(np.float32), f.astype(np.int32), n.astype(np.float32)


def curve(table, at):
    t = np.asarray(table, np.float32)
    o = np.argsort(t[:, 0])
    from scipy.interpolate import PchipInterpolator
    at = np.clip(np.asarray(at, np.float32), t[o[0], 0], t[o[-1], 0])
    return PchipInterpolator(t[o, 0], t[o, 1])(at).astype(np.float32)


def solid(inside, step, blur=1.2):
    """Distancia pareja a partir de adentro/afuera, con los escalones suavizados."""
    d = nd.distance_transform_edt(~inside).astype(np.float32) - nd.distance_transform_edt(inside).astype(np.float32)
    d = np.where(d > 0, d - 0.5, d + 0.5) * step
    return nd.gaussian_filter(d, blur)


def fine(table, n=4):
    """Más puntos sobre una curva suave que pasa por los de la tabla."""
    from scipy.interpolate import PchipInterpolator
    t = np.asarray(table, float)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(t[:, :3], axis=0), axis=1))])
    u = np.interp(np.arange((len(t) - 1) * n + 1) / n, np.arange(len(t)), s)
    return PchipInterpolator(s, t)(u)
