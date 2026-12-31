"""Junta las piezas de un personaje: las simplifica y despliega todo en una sola textura.
python assemble.py <personaje> <carpeta de piezas> <salida.npz>. La lista de piezas está en el piezas.py de cada uno."""
import sys, os, time, importlib.util
import numpy as np
import fast_simplification, xatlas
from scipy.spatial import cKDTree
HERE = os.path.dirname(os.path.abspath(__file__))
# Las cuentas de malla son las mismas del Tali normal.
sys.path.append(os.path.join(HERE, "..", "tali2"))
spec = importlib.util.spec_from_file_location("tali_assemble", os.path.join(HERE, "..", "tali2", "assemble.py"))
base = importlib.util.module_from_spec(spec); spec.loader.exec_module(base)

CHAR, RAW, OUT = sys.argv[1:4]
sys.path.insert(0, os.path.join(HERE, "..", CHAR))
from piezas import PARTS, SHADE, FLAT, LEVEL, LINING
DRAPE = getattr(__import__("piezas"), "DRAPE", {})               # telas con pliegues: radio con que se empareja la luz
SIZE = 2048
TOL = getattr(__import__("piezas"), "TOL", 9.0)                 # lo más que se puede apartar una pieza simplificada de la esculpida


def off(v, sv, sf):
    """Distancia máxima de la pieza fina a la simplificada (con puntos repartidos sobre sus triángulos)."""
    rng = np.random.default_rng(0); p = sv[sf]; ar = np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1); n = 60000
    i = rng.choice(len(sf), n, p=ar / ar.sum()); a, b = np.sqrt(rng.random(n)), rng.random(n); q = p[i, 0] * (1 - a)[:, None] + p[i, 1] * (a * (1 - b))[:, None] + p[i, 2] * (a * b)[:, None]
    pick = v[rng.choice(len(v), min(len(v), 12000), replace=False)]; return np.quantile(cKDTree(np.concatenate([q, sv])).query(pick)[0], .999)


def level(n):
    """La luz de una tira lisa: si no, el canto de arriba queda blanco."""
    n = n * [1, 1, .25]; return n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9)


def drape(v, n, lining, r):
    """La luz de una tela con pliegues: la del paño entero, con un resto de cada pliegue. Con la del pliegue solo,
    cada arista toma luz de borde y de lejos se ve como una veta blanca."""
    out = np.zeros_like(n)
    for side in (False, True):
        k = np.where(lining == side)[0]
        if not len(k): continue
        d = cKDTree(v[k]).sparse_distance_matrix(cKDTree(v[k]), 2 * r, output_type="coo_matrix").tocsr(); d.data = np.exp(-(d.data / r) ** 2 * 1.5)
        a = d @ n[k]; a /= np.linalg.norm(a, axis=1, keepdims=True) + 1e-9; out[k] = a * .8 + n[k] * .2
    out[:, 2] -= .38          # cuelga: mira un poco para abajo, así el lado de atrás no queda todo blanco
    return out / (np.linalg.norm(out, axis=1, keepdims=True) + 1e-9)


def prepare(job):
    name, faces = job
    kind = name.split(".")[0]
    z = np.load(f"{RAW}/{name}.npz")
    v, f, n = z["v"], z["f"], z["n"]
    fine = {}
    if faces == 0:
        sv, sf, sn, lit, shape = v, f, n, (level(n) if kind in LEVEL else n), v
        q = z["q"]
        if kind in DRAPE: lit = drape(np.asarray(v, float), np.asarray(n, float), q[:, 1] > 5, DRAPE[kind])
    else:
        fine = {name + ":v": v, name + ":k": base.bend(v, f, n)}
        for more in (1, 1.35, 1.8, 2.5):                          # si se come una punta, prueba con más triángulos
            sv, sf = v, f
            for agg in (4, 6, 7, 8, 9, 10):
                if len(sf) > faces * more * 1.02:
                    sv, sf = fast_simplification.simplify(np.asarray(sv, np.float32), np.asarray(sf, np.int32), target_count=int(faces * more), agg=agg)
            if off(v, sv, sf) < TOL: break
        sv, sf = np.asarray(sv, np.float32), np.asarray(sf, np.int32)
        a, b, c = sv[sf[:, 0]], sv[sf[:, 1]], sv[sf[:, 2]]
        sf = sf[np.linalg.norm(np.cross(b - a, c - a), axis=1) > 1e-4]
        _, i = cKDTree(v).query(sv, k=4)
        sn = n[i].mean(1); sn /= np.linalg.norm(sn, axis=1, keepdims=True) + 1e-9
        lit = base.shading(sv, sn, SHADE[kind]) if kind in SHADE else sn
        if kind in LEVEL:      # la luz de un cinto liso: si no, el canto de arriba queda blanco
            lit = level(lit)
        if kind in LINING:                                       # es el forro: queda en sombra, sin filo de luz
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
    # xatlas a veces da vuelta las caras de una pieza espejada: mandan las normales.
    v_, f_ = out["v"], out["f"]; fn = np.cross(v_[f_[:, 1]] - v_[f_[:, 0]], v_[f_[:, 2]] - v_[f_[:, 0]]); back = (fn * out["n"][f_].sum(1)).sum(1) < 0; out["f"][back] = f_[back][:, ::-1]
    out["uv"] = out["uv"] * [atlas.width / 2048, atlas.height / 2048]
    np.savez(OUT, names=np.array(order), **out)
    np.savez(OUT.replace(".npz", "_fine.npz"), **store)
    print(f"{at} vértices, uv hasta {out['uv'].max():.2f}, {time.time() - t0:.0f} s")
