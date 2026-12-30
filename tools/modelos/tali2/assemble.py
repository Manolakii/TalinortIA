"""Junta las piezas: las simplifica, suma ojos y párpados, y despliega todo en una sola textura.
python assemble.py <carpeta de piezas> <salida.npz>"""
import sys, os, time
import numpy as np
import fast_simplification, xatlas
from scipy import ndimage as nd
from scipy.spatial import cKDTree
import head

RAW, OUT = sys.argv[1], sys.argv[2]
# Triángulos por pieza y cuántos puntos de textura recibe (1 = un punto por píxel del dibujo).
PARTS = {
    "head": (13000, 1.75), "arm.L": (4800, 1.35), "arm.R": (4800, 1.35), "wrap.L": (2600, 1.35), "cuff.L": (1100, 1.1), "cuff.R": (700, 1.2),
    "spikes.L": (1500, 0.9), "spikes.R": (700, 1.0), "foot.L": (2700, 1.1), "foot.R": (2700, 1.1), "sole.L": (1800, 0.8), "sole.R": (1800, 0.8),
    "rope.L": (2000, 1.0), "rope.R": (2000, 1.0), "coat": (10500, 0.86), "fur": (22000, 0.88), "belt_coat": (1500, 1.0), "strap_coat": (1100, 1.0),
    "pocket": (400, 1.0), "button": (1300, 1.0), "epaulet": (260, 0.9), "shirt": (3600, 0.85), "pants": (5200, 0.95), "strap_cuffs": (700, 1.0),
    "strap_leg": (1300, 1.0), "pad": (420, 1.0), "belt_pants": (700, 1.0), "metal": (1100, 1.2)}


def ball(center, r, cap=None, seg=28, rings=18):
    """Esfera; cap: solo lo que queda por encima de esa inclinación (el párpado)."""
    lat = np.linspace(-np.pi / 2 if cap is None else cap, np.pi / 2, rings)
    lon = np.linspace(0, 2 * np.pi, seg, endpoint=False)
    la, lo = np.meshgrid(lat, lon, indexing="ij")
    n = np.stack([np.cos(la) * np.cos(lo), np.cos(la) * np.sin(lo), np.sin(la)], -1).reshape(-1, 3)
    i = np.arange((rings - 1) * seg).reshape(rings - 1, seg)
    a, b, c, d = i, np.roll(i, -1, 1), i + seg, np.roll(i, -1, 1) + seg
    f = np.concatenate([np.stack([a, b, d], -1).reshape(-1, 3), np.stack([a, d, c], -1).reshape(-1, 3)])
    return (center + n * r).astype(np.float32), f.astype(np.int32), n.astype(np.float32)


def bend(v, f, n):
    """Cuánto se hunde cada punto (pliegues): positivo = surco. En 1/px."""
    e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]])
    dv, dn = v[e[:, 1]] - v[e[:, 0]], n[e[:, 1]] - n[e[:, 0]]
    k = -(dv * dn).sum(1) / np.maximum((dv * dv).sum(1), 1e-4)
    s = np.bincount(e[:, 0], k, len(v)) + np.bincount(e[:, 1], k, len(v))
    c = np.bincount(e[:, 0], minlength=len(v)) + np.bincount(e[:, 1], minlength=len(v))
    s = s / np.maximum(c, 1)
    for _ in range(3):
        t = np.bincount(e[:, 0], s[e[:, 1]], len(v)) + np.bincount(e[:, 1], s[e[:, 0]], len(v))
        s = 0.5 * s + 0.5 * t / np.maximum(c, 1)
    return s.astype(np.float32)


def sole(sign):
    """Suela de la ojota, punto por punto: plana, con el canto redondeado y una ranura al costado."""
    import limbs
    t = np.linspace(-119, 26, 15)
    half = np.interp(t, [a for a, _ in limbs.SOLE][::-1], [b for _, b in limbs.SOLE][::-1])
    mid = np.interp(t, [-119, -80, -30, 26], [-3, 1.5, 1, 0])
    out = [(m + h, v) for m, h, v in zip(mid, half, t)] + [(0, 33.0)] + [(m - h, v) for m, h, v in zip(mid, half, t)][::-1] + [(-3, -124.0)]
    out = np.array(out)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(np.vstack([out, out[:1]]), axis=0), axis=1))])
    u = np.linspace(0, s[-1], 72, endpoint=False)
    ring = np.stack([np.interp(u, s, np.append(out[:, i], out[0, i])) for i in (0, 1)], 1)
    for _ in range(3):
        ring = .5 * ring + .25 * (np.roll(ring, 1, 0) + np.roll(ring, -1, 0))
    c = ring.mean(0)
    rows = [(0.0, 0, 0), (.965, 0, 0), (1.0, 0, 1.5), (1.0, 0, 6), (.975, 0, 7), (.975, 0, 8), (1.0, 0, 9), (1.0, 0, 14.5), (.97, 0, 16.2), (.0, 0, 15.2)]
    v = np.concatenate([np.column_stack([c + (ring - c) * k, np.full(72, h)]) for k, _, h in rows])
    a, b = np.cos(limbs.YAW), np.sin(limbs.YAW)
    v = np.column_stack([v[:, 0] * a - v[:, 1] * b + limbs.ANKLE[0], v[:, 0] * b + v[:, 1] * a + limbs.ANKLE[1], v[:, 2]])
    i = np.arange((len(rows) - 1) * 72).reshape(-1, 72)
    f = np.concatenate([np.stack([i, np.roll(i, -1, 1), np.roll(i, -1, 1) + 72], -1).reshape(-1, 3), np.stack([i, np.roll(i, -1, 1) + 72, i + 72], -1).reshape(-1, 3)])
    p = v[f]; fn = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
    f, fn = f[np.linalg.norm(fn, axis=1) > 1e-6], fn[np.linalg.norm(fn, axis=1) > 1e-6]
    if (fn * (v[f].mean(1) - v.mean(0))).sum() < 0:
        f, fn = f[:, ::-1], -fn
    n = np.stack([sum(np.bincount(f[:, k], fn[:, j], len(v)) for k in range(3)) for j in range(3)], 1)
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    if sign < 0:
        v, n, f = v * [-1, 1, 1], n * [-1, 1, 1], f[:, ::-1]
    return v.astype(np.float32), f.astype(np.int32).copy(), n.astype(np.float32)


def relax(v, f, rounds):
    """Alisa la malla (solo para desplegarla: con menos arrugas salen menos islas)."""
    e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]])
    a, b = np.concatenate([e[:, 0], e[:, 1]]), np.concatenate([e[:, 1], e[:, 0]])
    c = np.maximum(np.bincount(a, minlength=len(v)), 1)[:, None]
    v = v.astype(np.float64)
    for _ in range(rounds):
        v = 0.4 * v + 0.6 * np.stack([np.bincount(a, v[b, i], len(v)) for i in range(3)], 1) / c
    return v.astype(np.float32)


# Radio (en píxeles del dibujo) con que se alisa la luz de cada pieza. El sombreado cómic corta en
# seco entre luz y sombra: con las normales crudas, el corte sale quebrado.
SHADE = {"head": 7, "fur": 11, "coat": 4, "arm": 5, "shirt": 9, "pants": 7, "foot": 4, "strap_coat": 6, "belt_coat": 6}


def shading(v, n, r):
    """Normales alisadas, sin mezclar caras opuestas (la tela es finita)."""
    tree = cKDTree(v)
    d, j = tree.query(v, k=40, distance_upper_bound=r * 2.2)
    j = np.where(np.isfinite(d), j, 0)
    w0 = np.where(np.isfinite(d), np.exp(-(d / r) ** 2), 0)
    for _ in range(3):
        w = w0 * np.clip((n[j] * n[:, None]).sum(2) + .1, 0, 1)
        n = (n[j] * w[..., None]).sum(1) + n * 1e-3
        n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    return n


def prepare(job):
    """Una pieza: simplificada, con sus normales y desplegada."""
    name, faces = job
    if name[:3] in ("eye", "lid"):
        c = head.EYE * [1 if name.endswith("L") else -1, 1, 1]
        sv, sf, sn = ball(c, head.EYE_R - 1.0) if name[:3] == "eye" else ball(c, head.EYE_R - 0.15, 0.62)
        fine, shape, lit = {}, sv, sn
    elif name[:4] == "sole":
        sv, sf, sn = sole(1 if name.endswith("L") else -1)
        fine, shape, lit = {}, sv, sn
    else:
        z = np.load(f"{RAW}/{name}.npz")
        v, f, n = z["v"], z["f"], z["n"]
        fine = {name + ":v": v, name + ":k": bend(v, f, n)}
        sv, sf = v, f
        for agg in (4, 6, 7, 8, 9, 10):         # de a poco: así cuida más la forma
            if len(sf) > faces * 1.02:
                sv, sf = fast_simplification.simplify(np.asarray(sv, np.float32), np.asarray(sf, np.int32), target_count=faces, agg=agg)
        sv, sf = np.asarray(sv, np.float32), np.asarray(sf, np.int32)
        a, b, c = sv[sf[:, 0]], sv[sf[:, 1]], sv[sf[:, 2]]
        sf = sf[np.linalg.norm(np.cross(b - a, c - a), axis=1) > 1e-4]
        _, i = cKDTree(v).query(sv, k=4)
        sn = n[i].mean(1)
        sn /= np.linalg.norm(sn, axis=1, keepdims=True) + 1e-9
        r = SHADE.get(name.split(".")[0], 0)
        lit = shading(sv, sn, r) if r else sn
        if name == "head":
            # Comisuras y ojeras: el pliegue dejaba un triángulo de sombra y un filo blanco. Ahí la luz es
            # la de una cabeza lisa.
            ax = np.abs(sv[:, 0]); egg = (sv - [0, -30, head.zz(150)]) / np.array([40, 58, 75.]) ** 2
            egg /= np.linalg.norm(egg, axis=1, keepdims=True)
            blob = lambda x, z, rx, rz: np.exp(-(((ax - x) / rx) ** 2 + ((sv[:, 2] - head.zz(z)) / rz) ** 2) ** 2)
            near = np.maximum(blob(29, 197, 14, 11), blob(27.5, 172, 17, 9)) * np.clip((-40 - sv[:, 1]) / 12, 0, 1)
            lit = lit * (1 - near[:, None]) + egg * near[:, None]
            lit /= np.linalg.norm(lit, axis=1, keepdims=True) + 1e-9
        shape = relax(sv, sf, {"fur": 22, "coat": 6, "rope.L": 8, "rope.R": 8, "wrap.L": 6, "shirt": 5, "pants": 6}.get(name, 1))
    atlas = xatlas.Atlas()
    atlas.add_mesh(shape, sf.astype(np.uint32))
    co = xatlas.ChartOptions(); co.max_iterations = 1; co.max_cost = 4.0
    po = xatlas.PackOptions(); po.texels_per_unit = 1.0; po.padding = 2
    atlas.generate(co, po)
    vm, idx, uv = atlas[0]
    uv = uv * [atlas.width, atlas.height]
    # Tamaño real: la malla alisada encoge un poco.
    p, q = sv[vm][idx], uv[idx]
    real = np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1).sum()
    flat = np.abs(np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])).sum()
    print(name, len(sf), atlas.chart_count, flush=True)
    return name, sv[vm], idx.astype(np.int64), sn[vm], uv * np.sqrt(real / flat), atlas.chart_count, fine, lit[vm]


if __name__ == "__main__":
    from multiprocessing import Pool
    t0 = time.time()
    jobs = [(n, k) for n, (k, _) in PARTS.items()] + [(f"{a}.{b}", 0) for b in "LR" for a in ("eye", "lid")]
    dens = {n: d for n, (_, d) in PARTS.items()} | {"eye.L": 2.6, "eye.R": 2.6, "lid.L": 1.2, "lid.R": 1.2}
    with Pool(6) as pool:
        parts = pool.map(prepare, sorted(jobs, key=lambda j: -j[1]), chunksize=1)
    order = [j[0] for j in jobs]
    parts.sort(key=lambda r: order.index(r[0]))
    print("piezas", f"{time.time() - t0:.0f} s", sum(len(r[2]) for r in parts), "triángulos,", sum(r[5] for r in parts), "islas", flush=True)
    scale = 1.0
    while True:
        atlas = xatlas.Atlas()
        for r in parts:
            atlas.add_uv_mesh((r[4] * dens[r[0]]).astype(np.float32), r[2].astype(np.uint32))
        po = xatlas.PackOptions(); po.resolution = 2048; po.padding = 3; po.texels_per_unit = scale; po.rotate_charts = True
        atlas.generate(xatlas.ChartOptions(), po)
        print("escala", round(scale, 3), atlas.width, atlas.height, "hojas", atlas.atlas_count, f"{time.time() - t0:.0f} s", flush=True)
        if atlas.atlas_count == 1:
            break
        scale *= 0.93
    oV, oF, oN, oP, oU, oL, store = [], [], [], [], [], [], {}
    base = 0
    for i, r in enumerate(parts):
        vm, idx, uv = atlas[i]
        oV.append(r[1][vm]); oN.append(r[3][vm]); oL.append(r[7][vm]); oP.append(np.full(len(vm), i)); oU.append(uv); oF.append(idx.astype(np.int64) + base)
        base += len(vm)
        store.update(r[6])
    uv = np.concatenate(oU) * [atlas.width / 2048, atlas.height / 2048]
    np.savez(OUT, v=np.concatenate(oV), f=np.concatenate(oF), n=np.concatenate(oN), lit=np.concatenate(oL), part=np.concatenate(oP), uv=uv, names=np.array(order))
    np.savez(OUT.replace(".npz", "_fine.npz"), **store)
    print(f"{base} vértices, uv hasta {uv.max():.2f}, {time.time() - t0:.0f} s")
