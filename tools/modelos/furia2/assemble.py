"""Junta las piezas de la Furia: las simplifica y despliega todo en una sola textura.
python assemble.py <carpeta de piezas> <salida.npz>"""
import sys, os, time, importlib.util
import numpy as np
import fast_simplification, xatlas
from scipy.spatial import cKDTree
HERE = os.path.dirname(os.path.abspath(__file__))
# Las cuentas de malla son las mismas del Tali normal.
sys.path.append(os.path.join(HERE, "..", "tali2"))
spec = importlib.util.spec_from_file_location("tali_assemble", os.path.join(HERE, "..", "tali2", "assemble.py"))
base = importlib.util.module_from_spec(spec); spec.loader.exec_module(base)

RAW, OUT = sys.argv[1], sys.argv[2]
# Triángulos por pieza (0 = como viene) y cuántos puntos de textura recibe.
PARTS = {
    "head": (17000, 1.75), "arm.L": (5600, 1.15), "arm.R": (5600, 1.15), "leg.L": (5200, 1.0), "leg.R": (5200, 1.0), "tail": (6500, .85),
    "vest": (10500, .82), "trim": (1700, .8), "lapel": (4200, 1.0), "shirt": (2200, .85), "pants": (8000, .85),
    "belt_vest": (1300, 1.0), "belt_pants": (900, 1.0), "metal": (800, 1.3), "cuff.L": (1100, 1.1), "cuff.R": (1100, 1.1), "wrap.L": (2000, 1.1), "wrap.R": (2000, 1.1),
    "horn.L": (0, 1.2), "horn.R": (0, 1.2), "tooth_up": (0, 1.5), "tooth_low": (0, 1.5), "claw_hand.L": (0, 1.2), "claw_hand.R": (0, 1.2), "claw_foot.L": (0, 1.1),
    "claw_foot.R": (0, 1.1), "plate": (0, 1.05), "scute": (0, .95), "crest": (0, 1.2), "spikes.L": (0, 1.0), "spikes.R": (0, 1.0), "eye.L": (0, 2.6), "eye.R": (0, 2.6)}
# Radio con que se alisa la luz de cada pieza (el material del juego corta en seco entre luz y sombra).
SHADE = {"head": 4.5, "arm": 6, "leg": 6, "tail": 5, "vest": 6, "lapel": 6, "shirt": 9, "pants": 8, "belt_vest": 5, "belt_pants": 5, "wrap": 5, "trim": 14}
FLAT = {"vest": 6, "wrap": 6, "shirt": 5, "pants": 6, "lapel": 5, "trim": 4, "tail": 3, "arm": 2, "leg": 2}


def prepare(job):
    name, faces = job
    kind = name.split(".")[0]
    z = np.load(f"{RAW}/{name}.npz")
    v, f, n = z["v"], z["f"], z["n"]
    fine = {}
    if faces == 0:
        sv, sf, sn, lit, shape = v, f, n, n, v
        q = z["q"]
    else:
        fine = {name + ":v": v, name + ":k": base.bend(v, f, n)}
        sv, sf = v, f
        for agg in (4, 6, 7, 8, 9, 10):
            if len(sf) > faces * 1.02:
                sv, sf = fast_simplification.simplify(np.asarray(sv, np.float32), np.asarray(sf, np.int32), target_count=faces, agg=agg)
        sv, sf = np.asarray(sv, np.float32), np.asarray(sf, np.int32)
        a, b, c = sv[sf[:, 0]], sv[sf[:, 1]], sv[sf[:, 2]]
        sf = sf[np.linalg.norm(np.cross(b - a, c - a), axis=1) > 1e-4]
        _, i = cKDTree(v).query(sv, k=4)
        sn = n[i].mean(1); sn /= np.linalg.norm(sn, axis=1, keepdims=True) + 1e-9
        lit = base.shading(sv, sn, SHADE[kind]) if kind in SHADE else sn
        if kind in ("belt_vest", "belt_pants", "cuff"):      # la luz de un cinto liso: si no, el canto de arriba queda blanco
            lit = lit * [1, 1, .25]; lit /= np.linalg.norm(lit, axis=1, keepdims=True) + 1e-9
        if kind == "trim":                                       # es el forro: queda en sombra, sin filo de luz
            lit = lit * .35 + np.stack([np.sign(sv[:, 0]) * .4, 0 * sv[:, 0], 0 * sv[:, 0] - .8], 1); lit /= np.linalg.norm(lit, axis=1, keepdims=True) + 1e-9
        shape = base.relax(sv, sf, FLAT.get(kind, 1))
        q = np.zeros((len(sv), 2), np.float32)
    atlas = xatlas.Atlas()
    atlas.add_mesh(shape, sf.astype(np.uint32))
    co = xatlas.ChartOptions(); co.max_iterations = 1; co.max_cost = 4.0
    po = xatlas.PackOptions(); po.texels_per_unit = 1.0; po.padding = 2
    atlas.generate(co, po)
    vm, idx, uv = atlas[0]
    uv = uv * [atlas.width, atlas.height]
    p, w = sv[vm][idx], uv[idx]
    real = np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1).sum()
    flat = np.abs(np.cross(w[:, 1] - w[:, 0], w[:, 2] - w[:, 0])).sum()
    print(name, len(sf), atlas.chart_count, flush=True)
    return name, sv[vm], idx.astype(np.int64), sn[vm], uv * np.sqrt(real / flat), atlas.chart_count, fine, lit[vm], q[vm]


if __name__ == "__main__":
    from multiprocessing import Pool
    t0 = time.time()
    with Pool(6) as pool:
        parts = pool.map(prepare, sorted([(n, k) for n, (k, _) in PARTS.items()], key=lambda j: -j[1]), chunksize=1)
    order = list(PARTS); parts.sort(key=lambda r: order.index(r[0]))
    print("piezas", f"{time.time() - t0:.0f} s", sum(len(r[2]) for r in parts), "triángulos,", sum(r[5] for r in parts), "islas", flush=True)
    scale = 1.0
    while True:
        atlas = xatlas.Atlas()
        for r in parts: atlas.add_uv_mesh((r[4] * PARTS[r[0]][1]).astype(np.float32), r[2].astype(np.uint32))
        po = xatlas.PackOptions(); po.resolution = 2048; po.padding = 3; po.texels_per_unit = scale; po.rotate_charts = True
        atlas.generate(xatlas.ChartOptions(), po)
        print("escala", round(scale, 3), atlas.width, atlas.height, "hojas", atlas.atlas_count, f"{time.time() - t0:.0f} s", flush=True)
        if atlas.atlas_count == 1: break
        scale *= 0.94
    out = {k: [] for k in ("v", "f", "n", "lit", "part", "uv", "q")}; store = {}; at = 0
    for i, r in enumerate(parts):
        vm, idx, uv = atlas[i]
        for k, a in (("v", r[1][vm]), ("n", r[3][vm]), ("lit", r[7][vm]), ("q", r[8][vm]), ("part", np.full(len(vm), i)), ("uv", uv), ("f", idx.astype(np.int64) + at)): out[k].append(a)
        at += len(vm); store.update(r[6])
    out = {k: np.concatenate(a) for k, a in out.items()}
    out["uv"] = out["uv"] * [atlas.width / 2048, atlas.height / 2048]
    np.savez(OUT, names=np.array(order), **out)
    np.savez(OUT.replace(".npz", "_fine.npz"), **store)
    print(f"{at} vértices, uv hasta {out['uv'].max():.2f}, {time.time() - t0:.0f} s")
