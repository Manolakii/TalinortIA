"""Cofre y mímico (2026-12-30). Se corre entero, sin abrir Blender:
    blender -b --factory-startup -P tools/modelos/cofre.py -- carpeta_de_salida
Exporta cofre_base, cofre_tapa, mimico_base y mimico_tapa (.glb). La tapa tiene su origen en la bisagra
de atrás, porque en el juego la abre el código. Mide 1 m de ancho; el frente mira a -Y (+Z en Godot)."""
import bpy, bmesh, math, random, sys
from mathutils import Vector, Matrix, Euler

OUT = sys.argv[sys.argv.index("--") + 1:][0]
COLORS = {"Madera": (0.27, 0.155, 0.075), "MaderaOscura": (0.15, 0.085, 0.045), "Hierro": (0.13, 0.135, 0.15),
          "Oro": (0.85, 0.52, 0.08), "Adentro": (0.045, 0.028, 0.02), "Encia": (0.30, 0.07, 0.085), "Diente": (0.78, 0.72, 0.55),
          "Lengua": (0.44, 0.10, 0.13), "Ojo": (0.95, 0.9, 0.72), "Pupila": (0.02, 0.02, 0.02)}
W, D, H = 0.5, 0.35, 0.5   # medio ancho, medio fondo y alto de la caja


def start():
    global MATS, objs
    random.seed(9)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS, objs = {}, []
    for name, c in COLORS.items():
        m = bpy.data.materials.new(name); m.use_nodes = True
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Roughness"].default_value = 0.8
        if name == "Ojo":
            b.inputs["Emission Color"].default_value = (*c, 1); b.inputs["Emission Strength"].default_value = 1.0
        MATS[name] = m


def add(bm, mat, smooth=False):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(mat); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(mat, me); bpy.context.scene.collection.objects.link(o)
    me.materials.append(MATS[mat])
    for p in me.polygons: p.use_smooth = smooth
    objs.append(o); return o


def box(c, s, mat, rot=(0, 0, 0), bevel=0.012):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Translation(c) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((*s, 1)))
    if bevel:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bevel, min(s) * 0.3), segments=1, affect='EDGES')
    return add(bm, mat)


def ball(c, s, mat, seg=12, rot=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=seg // 2, radius=1,
                              matrix=Matrix.Translation(c) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((*s, 1)))
    return add(bm, mat, True)


def cone(a, b, r, mat, seg=6):
    """Diente curvo: de `a` a la punta `b`."""
    a, b = Vector(a), Vector(b); d = (b - a); n = d.normalized()
    s = n.cross(Vector((0.3, 0.9, 0.2))).normalized(); u = s.cross(n)
    bm = bmesh.new(); rows = []
    for t, k in ((0, 1), (0.55, 0.72)):
        rows.append([bm.verts.new(a + d * t + (s * math.cos(i / seg * math.tau) + u * math.sin(i / seg * math.tau)) * r * k) for i in range(seg)])
    tip = bm.verts.new(b)
    for i in range(seg):
        j = (i + 1) % seg
        bm.faces.new((rows[0][i], rows[0][j], rows[1][j], rows[1][i])); bm.faces.new((rows[1][i], rows[1][j], tip))
    return add(bm, mat)


def strip(pts, widths, thick, mat):
    """Lengua: cinta gruesa que sigue los puntos."""
    bm = bmesh.new(); rows = []
    for (p, w) in zip(pts, widths):
        p = Vector(p)
        rows.append([bm.verts.new(p + Vector((x * w, 0, z))) for x, z in ((-1, 0), (-0.55, thick), (0, thick * 0.45), (0.55, thick), (1, 0), (0, -thick * 0.6))])
    for a, b in zip(rows, rows[1:]):
        for i in range(6): bm.faces.new((a[i], a[(i + 1) % 6], b[(i + 1) % 6], b[i]))
    bm.faces.new(rows[0]); bm.faces.new(rows[-1])
    return add(bm, mat, True)


def export(name):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = name
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", export_format='GLB', use_selection=True, export_yup=True)
    print("LISTO", name, len(o.data.polygons))


def base(mimic):
    start()
    t = 0.05
    # Tablas acostadas al frente y atrás, un poco desparejas.
    for i in range(3):
        z = 0.045 + (i + 0.5) * (H - 0.045) / 3; h = (H - 0.045) / 3 - 0.012
        for s in (-1, 1):
            box((0, s * (D - t / 2), z), (2 * W - 0.05, t, h), "Madera" if i != 1 else "MaderaOscura", (0, random.uniform(-0.012, 0.012), 0))
            box((s * (W - t / 2), 0, z), (t, 2 * D - 0.06, h), "Madera" if i != 1 else "MaderaOscura")
    box((0, 0, 0.05), (2 * W - 0.04, 2 * D - 0.04, 0.06), "MaderaOscura")
    box((0, 0, 0.33), (2 * W - 0.09, 2 * D - 0.09, 0.02), "Encia" if mimic else "Adentro", bevel=0)
    # Esquineros y flejes de hierro, con remaches.
    for x in (-W, W):
        for y in (-D, D): box((x * 0.985, y * 0.98, H / 2), (0.075, 0.075, H + 0.015), "Hierro")
    for x in (-0.24, 0.24):
        box((x, -D - 0.004, H / 2), (0.07, 0.03, H), "Hierro"); box((x, D + 0.004, H / 2), (0.07, 0.03, H), "Hierro")
        for z in (0.09, 0.27, 0.43): ball((x, -D - 0.022, z), (0.017, 0.013, 0.017), "Oro" if not mimic else "Diente", 6)
    box((0, 0, H - 0.02), (2 * W + 0.035, 2 * D + 0.035, 0.05), "Hierro")
    box((0, 0, H + 0.004), (2 * W - 0.12, 2 * D - 0.12, 0.012), "Encia" if mimic else "Adentro", bevel=0)
    if mimic:
        # Encía y dientes de abajo, torcidos y de distinto largo, adelante y a los costados.
        box((0, -D + 0.055, H + 0.012), (2 * W - 0.07, 0.085, 0.06), "Encia", bevel=0.02)
        for s in (-1, 1): box((s * (W - 0.055), 0.0, H + 0.012), (0.085, 2 * D - 0.1, 0.06), "Encia", bevel=0.02)
        for i in range(8):
            x = -0.415 + i * 0.83 / 7
            if abs(x) < 0.1: continue
            l = random.uniform(0.1, 0.17) * (1.45 if i in (0, 7) else 1)
            cone((x, -D + 0.05, H + 0.03), (x + random.uniform(-0.03, 0.03), -D + 0.02, H + 0.03 + l), 0.042, "Diente")
        for s in (-1, 1):
            for y in (-0.13, 0.02, 0.17): cone((s * (W - 0.055), y, H + 0.03), (s * (W - 0.04), y - 0.02, H + 0.03 + random.uniform(0.08, 0.13)), 0.036, "Diente")
        # Lengua: sale, cae por el frente y se levanta en la punta.
        strip([(0.02, 0.18, H + 0.02), (0.0, -0.08, H + 0.08), (-0.02, -0.30, H + 0.085), (-0.04, -0.44, H - 0.02), (-0.03, -0.50, H - 0.20), (0.02, -0.60, H - 0.33), (0.07, -0.74, H - 0.33)],
              [0.13, 0.15, 0.145, 0.14, 0.135, 0.115, 0.04], 0.035, "Lengua")
        # Patas de garra.
        for x in (-0.4, 0.4):
            for y in (-0.27, 0.27):
                ball((x * 1.12, y * 1.12, 0.05), (0.10, 0.11, 0.07), "MaderaOscura", 10)
                f = -1 if y < 0 else 1
                for dx in (-0.055, 0, 0.055): cone((x * 1.12 + dx, y * 1.12 + f * 0.07, 0.045), (x * 1.12 + dx * 1.5, y * 1.12 + f * 0.17, 0.005), 0.024, "Diente", 5)
    export("mimico_base" if mimic else "cofre_base")


def lid(mimic):
    start()
    # Tapa redondeada de tablas; el origen es la bisagra (atrás, arriba de la caja).
    n, top = 6, 0.25
    def arc(k): a = math.pi * k / n; return Vector((0, -D - math.cos(a) * -D * -1, 0))
    def at(a, r=1.0): return (-D + math.cos(a) * D * r, math.sin(a) * top * r)
    for i in range(n):
        a0, a1 = math.pi * i / n, math.pi * (i + 1) / n
        (y0, z0), (y1, z1) = at(a0), at(a1)
        c = Vector((0, (y0 + y1) / 2, (z0 + z1) / 2)); ang = math.atan2(z1 - z0, y1 - y0)
        ln = math.hypot(y1 - y0, z1 - z0)
        nrm = Vector((0, -math.sin(ang), math.cos(ang))); nrm = nrm if nrm.z >= 0 else -nrm
        box(c - nrm * 0.02, (2 * W - 0.04 + random.uniform(-0.015, 0.015), ln - 0.012, 0.045), "Madera" if i % 2 else "MaderaOscura", (ang, 0, 0))
    for s in (-1, 1):   # tapas de los costados
        bm = bmesh.new(); f = []; b = []
        for k in range(n + 1):
            y, z = at(math.pi * k / n, 0.93)
            f.append(bm.verts.new((s * (W - 0.03), y, z))); b.append(bm.verts.new((s * (W - 0.075), y, z)))
        bm.faces.new(f); bm.faces.new(list(reversed(b)))
        for k in range(n + 1): j = (k + 1) % (n + 1); bm.faces.new((f[k], b[k], b[j], f[j]))
        add(bm, "MaderaOscura")
    for x in (-W + 0.02, -0.24, 0.24, W - 0.02):
        for i in range(n):
            a0, a1 = math.pi * i / n, math.pi * (i + 1) / n
            (y0, z0), (y1, z1) = at(a0, 1.05), at(a1, 1.05)
            box((x, (y0 + y1) / 2, (z0 + z1) / 2), (0.07, math.hypot(y1 - y0, z1 - z0) + 0.012, 0.03), "Hierro", (math.atan2(z1 - z0, y1 - y0), 0, 0), 0.006)
    box((0, -D, 0.012), (2 * W + 0.02, 2 * D + 0.02, 0.03), "Hierro")
    # Cerradura.
    box((0, -2 * D - 0.02, 0.0), (0.17, 0.05, 0.19), "Oro", bevel=0.02)
    box((0, -2 * D - 0.047, -0.015), (0.035, 0.012, 0.07), "Pupila", bevel=0)
    if mimic:
        box((0, -D, -0.012), (2 * W - 0.1, 2 * D - 0.1, 0.03), "Encia", bevel=0.01)
        for i in range(8):
            x = -0.40 + i * 0.80 / 7; l = random.uniform(0.12, 0.2) * (1.4 if i in (1, 6) else 1)
            cone((x, -2 * D + 0.055, -0.01), (x + random.uniform(-0.03, 0.03), -2 * D + 0.03, -0.01 - l), 0.045, "Diente")
        for s in (-1, 1):
            for y in (-0.18, -0.34, -0.5): cone((s * (W - 0.06), y, -0.01), (s * (W - 0.045), y - 0.02, -0.01 - random.uniform(0.09, 0.14)), 0.036, "Diente")
        # Ojos saltones que asoman arriba de la tapa, uno más grande que el otro.
        for x, r in ((-0.19, 0.115), (0.2, 0.085)):
            ball((x, -2 * D + 0.13, 0.215), (r, r, r), "Ojo", 14)
            ball((x + 0.01, -2 * D + 0.13 - r * 0.78, 0.215 + r * 0.18), (r * 0.42, r * 0.36, r * 0.5), "Pupila", 10)
            box((x, -2 * D + 0.155, 0.215 + r * 0.92), (r * 2.3, r * 1.9, 0.05), "MaderaOscura", (0.5, 0.35 if x < 0 else -0.35, 0))
    export("mimico_tapa" if mimic else "cofre_tapa")


for m in (False, True):
    base(m); lid(m)
