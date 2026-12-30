"""Distancia con signo a un polígono en el plano (negativa adentro)."""
import numpy as np


def inside_distance(x, z, poly):
    d = np.full(x.shape, 1e9, np.float32)
    inside = np.zeros(x.shape, bool)
    for (ax, az), (bx, bz) in zip(poly, np.roll(poly, -1, axis=0)):
        ex, ez = bx - ax, bz - az
        wx, wz = x - ax, z - az
        t = np.clip((wx * ex + wz * ez) / (ex * ex + ez * ez), 0, 1)
        d = np.minimum(d, np.hypot(wx - ex * t, wz - ez * t))
        cross = ((az > z) != (bz > z)) & (x < (bx - ax) * (z - az) / (bz - az + 1e-9) + ax)
        inside ^= cross
    return np.where(inside, -d, d).astype(np.float32)
