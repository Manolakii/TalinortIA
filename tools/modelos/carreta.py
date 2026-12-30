"""Carreta de los Talinorteanos (2026-12-30). Se corre entero, sin abrir Blender:
    blender -b --factory-startup -P tools/modelos/carreta.py -- carpeta_de_salida
Exporta carreta.glb (sin ruedas) y carreta_rueda.glb (con el origen en el eje, porque en el juego la gira el
código). El frente mira a -Y (+Z en Godot). Caja de 1,8 x 2,6 m, como el choque; ruedas de 0,48 m de radio."""
import bpy, bmesh, math, random, sys
from mathutils import Vector, Matrix, Euler

OUT = sys.argv[sys.argv.index("--") + 1:][0]
COLORS = {"Madera": (0.27, 0.155, 0.075), "MaderaClara": (0.40, 0.26, 0.135), "MaderaOscura": (0.13, 0.072, 0.038),
          "Hierro": (0.13, 0.135, 0.15), "Bolsa": (0.50, 0.40, 0.24), "Soga": (0.44, 0.34, 0.18),
          "Tela": (0.21, 0.24, 0.11), "TelaClara": (0.62, 0.57, 0.44), "Paja": (0.52, 0.41, 0.16),
          "Huevo": (0.80, 0.74, 0.62), "Zapallo": (0.33, 0.36, 0.10)}
FLOOR = 0.74        # alto del piso de la caja
W, L = 0.80, 1.28   # medio ancho y medio largo


def start():
    global MATS, objs
    random.seed(21)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS, objs = {}, []
    for name, c in COLORS.items():
        m = bpy.data.materials.new(name); m.use_nodes = True
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Roughness"].default_value = 0.85
        MATS[name] = m


def add(bm, mat, smooth=False):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(mat); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(mat, me); bpy.context.scene.collection.objects.link(o)
    me.materials.append(MATS[mat])
    for p in me.polygons: p.use_smooth = smooth
    objs.append(o); return o


def box(c, s, mat, rot=(0, 0, 0), bevel=0.014):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Translation(c) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((*s, 1)))
    if bevel:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bevel, min(s) * 0.3), segments=1, affect='EDGES')
    return add(bm, mat)


def ball(c, s, mat, seg=12, rot=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=max(seg // 2, 4), radius=1,
                              matrix=Matrix.Translation(c) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((*s, 1)))
    return add(bm, mat, True)


def rod(a, b, r0, r1, mat, seg=8):
    a, b = Vector(a), Vector(b); d = b - a
    bm = bmesh.new()
    q = d.to_track_quat('Z', 'Y').to_matrix().to_4x4()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r0, radius2=r1, depth=d.length, matrix=Matrix.Translation((a + b) / 2) @ q)
    return add(bm, mat)


def ring(center, axis_x, r_in, r_out, width, mat, seg=20):
    """Aro con el eje en x."""
    bm = bmesh.new(); rows = []
    for i in range(seg):
        a = math.tau * i / seg; c, s = math.cos(a), math.sin(a)
        rows.append([bm.verts.new(Vector(center) + Vector((x, c * r, s * r))) for x, r in
                     ((-width / 2, r_in), (-width / 2, r_out), (width / 2, r_out), (width / 2, r_in))])
    for i in range(seg):
        a, b = rows[i], rows[(i + 1) % seg]
        for k in range(4): bm.faces.new((a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k]))
    return add(bm, mat)


def export(name):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = name
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", export_format='GLB', use_selection=True, export_yup=True)
    print("LISTO", name, len(o.data.polygons))


def wheel():
    start()
    ring((0, 0, 0), 0, 0.445, 0.48, 0.12, "Hierro")
    ring((0, 0, 0), 0, 0.355, 0.447, 0.10, "Madera")
    for i in range(8):
        a = math.tau * i / 8
        rod((0, math.cos(a) * 0.07, math.sin(a) * 0.07), (0, math.cos(a) * 0.38, math.sin(a) * 0.38), 0.034, 0.028, "MaderaClara", 6)
    rod((-0.11, 0, 0), (0.11, 0, 0), 0.105, 0.105, "MaderaOscura", 10)
    rod((-0.135, 0, 0), (0.135, 0, 0), 0.05, 0.05, "Hierro", 8)
    export("carreta_rueda")


def cart():
    start()
    # Piso de tablas a lo ancho, desparejas.
    n = 9
    for i in range(n):
        y = -L + (i + 0.5) * 2 * L / n
        box((random.uniform(-0.012, 0.012), y, FLOOR - 0.03), (2 * W + random.uniform(-0.02, 0.04), 2 * L / n - 0.015, 0.06),
            "Madera" if i % 2 else "MaderaClara", (0, 0, random.uniform(-0.01, 0.01)))
    # Largueros, travesaños y ejes.
    for x in (-0.5, 0.5): box((x, 0, FLOOR - 0.11), (0.12, 2 * L + 0.12, 0.11), "MaderaOscura")
    for y in (-0.80, 0.80):
        box((0, y, 0.56), (1.3, 0.16, 0.15), "MaderaOscura")
        rod((-0.93, y, 0.48), (0.93, y, 0.48), 0.05, 0.05, "Hierro")
    # Barandas de los costados: parantes y dos tablas, abiertas hacia afuera; una está rota y atada con soga.
    for s in (-1, 1):
        lean = s * 0.16
        for y in (-L + 0.05, -0.42, 0.42, L - 0.05):
            box((s * (W + 0.045), y, FLOOR + 0.23), (0.075, 0.09, 0.62), "MaderaOscura", (0, lean, 0))
            ball((s * (W + 0.045 + 0.055), y, FLOOR + 0.545), (0.055, 0.055, 0.045), "MaderaOscura", 8)
        for k, z in enumerate((0.13, 0.36)):
            if s == 1 and k == 1:
                box((s * (W + 0.03), -0.55, FLOOR + z), (0.05, 1.42, 0.17), "MaderaClara", (0.035, lean, 0))
                box((s * (W + 0.045), 0.73, FLOOR + z - 0.03), (0.05, 1.08, 0.17), "Madera", (-0.07, lean, 0))
                box((s * (W + 0.04), 0.17, FLOOR + z), (0.085, 0.13, 0.205), "Soga", (0, lean, 0), 0.03)
            else:
                box((s * (W + (0.0 if k == 0 else 0.035)), 0, FLOOR + z), (0.05, 2 * L + random.uniform(0, 0.05), 0.18),
                    "Madera" if k == 0 else "MaderaClara", (0, lean, 0))
    # Compuerta de atrás y tabla de adelante, más baja.
    for k, z in enumerate((0.12, 0.33)): box((0, L + 0.02, FLOOR + z), (2 * W + 0.06, 0.05, 0.18), "MaderaClara" if k else "Madera", (-0.1, 0, 0))
    box((0, -L - 0.01, FLOOR + 0.1), (2 * W + 0.04, 0.05, 0.2), "Madera", (0.12, 0, 0))
    # Asiento del que va adelante y el banco de los de atrás.
    box((0, -0.72, FLOOR + 0.27), (1.24, 0.38, 0.07), "MaderaClara")
    for x in (-0.5, 0.5): box((x, -0.72, FLOOR + 0.12), (0.09, 0.3, 0.24), "MaderaOscura")
    box((0, 0.30, FLOOR + 0.27), (1.46, 0.36, 0.07), "MaderaClara", (0, 0, 0.015))
    for x in (-0.55, 0.55): box((x, 0.30, FLOOR + 0.12), (0.09, 0.28, 0.24), "MaderaOscura")
    # Lonjas de lona colgadas de los costados, con los picos cosidos.
    for s in (-1, 1):
        for i in range(6):
            y = -1.0 + i * 0.4
            bm = bmesh.new()
            top = [bm.verts.new((s * (W + 0.115), y - 0.19, FLOOR + 0.22)), bm.verts.new((s * (W + 0.115), y + 0.19, FLOOR + 0.22))]
            low = bm.verts.new((s * (W + 0.085), y, FLOOR - 0.08))
            inner = [bm.verts.new(v.co + Vector((-s * 0.02, 0, 0))) for v in (*top, low)]
            bm.faces.new((top[0], top[1], low)); bm.faces.new((inner[0], inner[2], inner[1]))
            for a, b in ((0, 1), (1, 2), (2, 0)):
                o = (*top, low); bm.faces.new((o[a], o[b], inner[b], inner[a]))
            add(bm, "Tela" if i % 2 else "TelaClara")
    # Carga: bolsas, el cajón de huevos con paja, un zapallo y un barrilito atado atrás.
    for c, s, r in (((-0.50, 0.98, FLOOR + 0.17), (0.26, 0.22, 0.20), 0.1), ((-0.10, 1.03, FLOOR + 0.16), (0.24, 0.20, 0.19), -0.2), ((-0.30, 0.98, FLOOR + 0.42), (0.24, 0.20, 0.15), 0.35)):
        ball(c, s, "Bolsa", 12, (0, 0, r))
        ball((c[0] + s[0] * 0.75, c[1] - 0.03, c[2] + s[2] * 0.55), (0.06, 0.06, 0.07), "Soga", 8)
    box((0.45, 0.95, FLOOR + 0.13), (0.52, 0.42, 0.24), "MaderaOscura", (0, 0, 0.06))
    box((0.45, 0.95, FLOOR + 0.245), (0.46, 0.36, 0.05), "Paja", (0, 0, 0.06), 0.02)
    for i in range(7):
        ball((0.31 + (i % 3) * 0.14 + (0.07 if i // 3 == 1 else 0), 0.84 + (i // 3) * 0.11, FLOOR + 0.31), (0.052, 0.052, 0.068), "Huevo", 8)
    ball((0.42, -0.18, FLOOR + 0.12), (0.17, 0.17, 0.13), "Zapallo", 10); rod((0.42, -0.18, FLOOR + 0.23), (0.45, -0.18, FLOOR + 0.31), 0.025, 0.018, "MaderaOscura", 5)
    rod((-0.32, L + 0.22, FLOOR + 0.12), (0.32, L + 0.22, FLOOR + 0.12), 0.17, 0.17, "Madera", 10)
    for x in (-0.24, 0.24): rod((x - 0.02, L + 0.22, FLOOR + 0.12), (x + 0.02, L + 0.22, FLOOR + 0.12), 0.18, 0.18, "Hierro", 10)
    # Las varas de adelante: la empujan, así que van cruzadas y atadas para arriba.
    for s in (-1, 1): rod((s * 0.42, -L - 0.02, FLOOR - 0.08), (s * 0.34, -L - 0.55, FLOOR - 0.02), 0.05, 0.036, "MaderaOscura", 7)
    rod((-0.42, -L - 0.46, FLOOR - 0.03), (0.42, -L - 0.46, FLOOR - 0.03), 0.034, 0.034, "MaderaClara", 7)
    export("carreta")


wheel(); cart()
