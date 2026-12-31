"""La nave de fletes (2026-12-31): la que manejaba el grupo, arreglada por el General Pipo con lo que había. Yole
Sajor va al volante y los jugadores suben a la caja de atrás. Se corre entero, sin abrir Blender:
    blender -b --factory-startup -P tools/modelos/nave.py -- carpeta_de_salida
Exporta nave.glb y los dos motores (nave_motor_a.glb y nave_motor_b.glb), que van aparte y con el origen en el eje
porque en el juego giran para aterrizar. La trompa mira a -Y (+Z en Godot); el piso de la caja está a FLOOR."""
import bpy, bmesh, math, random, sys
from mathutils import Vector, Matrix, Euler

OUT = sys.argv[sys.argv.index("--") + 1:][0]
COLORS = {"Chapa": (0.20, 0.27, 0.34), "ChapaClara": (0.36, 0.43, 0.48), "ChapaOscura": (0.075, 0.09, 0.115),
          "Rojo": (0.36, 0.075, 0.07), "Crema": (0.62, 0.55, 0.42), "Oxido": (0.25, 0.115, 0.06),
          "Verde": (0.13, 0.22, 0.17), "Madera": (0.27, 0.155, 0.075), "MaderaClara": (0.40, 0.26, 0.135),
          "Soga": (0.44, 0.34, 0.18), "Cuero": (0.17, 0.085, 0.05), "Goma": (0.03, 0.03, 0.035),
          "Bolsa": (0.50, 0.40, 0.24), "Vidrio": (0.45, 0.66, 0.75), "Luz": (1.0, 0.93, 0.72), "Fuego": (0.35, 0.72, 1.0)}
FLOOR = 0.78


def start():
    global MATS, objs
    random.seed(7)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS, objs = {}, []
    for name, c in COLORS.items():
        m = bpy.data.materials.new(name); m.use_nodes = True
        b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Roughness"].default_value = 0.8
        if name in ("Luz", "Fuego"):
            b.inputs["Emission Color"].default_value = (*c, 1); b.inputs["Emission Strength"].default_value = 1.6
        MATS[name] = m


def add(bm, mat, smooth=False):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(mat); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(mat, me); bpy.context.scene.collection.objects.link(o)
    me.materials.append(MATS[mat])
    for p in me.polygons: p.use_smooth = smooth
    objs.append(o); return o


def box(c, s, mat, rot=(0, 0, 0), bevel=0.02):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Translation(c) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((*s, 1)))
    if bevel: bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bevel, min(s) * 0.3), segments=1, affect='EDGES')
    return add(bm, mat)


def ball(c, s, mat, seg=14, rot=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=max(seg // 2, 4), radius=1,
                              matrix=Matrix.Translation(c) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((*s, 1)))
    return add(bm, mat, True)


def rod(a, b, r0, r1, mat, seg=10):
    a, b = Vector(a), Vector(b); d = b - a
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r0, radius2=r1, depth=d.length,
                          matrix=Matrix.Translation((a + b) / 2) @ d.to_track_quat('Z', 'Y').to_matrix().to_4x4())
    return add(bm, mat)


def lathe(profile, center, mat, seg=20):
    """Cuerpo de revolución con el eje en Y. `profile`: [(y, radio), ...], cerrado."""
    bm = bmesh.new(); rows = []
    for i in range(seg):
        a = math.tau * i / seg
        rows.append([bm.verts.new(Vector(center) + Vector((math.cos(a) * r, y, math.sin(a) * r))) for y, r in profile])
    m = len(profile)
    for i in range(seg):
        a, b = rows[i], rows[(i + 1) % seg]
        for k in range(m): bm.faces.new((a[k], a[(k + 1) % m], b[(k + 1) % m], b[k]))
    return add(bm, mat, False)


def mirror_x(f):
    for s in (-1, 1): f(s)


def ease(a, b, t):
    t = max(0.0, min(1.0, t)); return a + (b - a) * t * t * (3 - 2 * t)


# --- El casco: medio ancho, panza y borde según qué tan atrás se está ---
def half(y):
    if y < -1.5: return ease(0.42, 1.18, (y + 3.45) / 1.95)
    return ease(1.18, 1.30, (y + 1.5) / 1.4) if y < 0.6 else ease(1.30, 1.16, (y - 0.6) / 2.1)


def belly(y):
    if y < -1.2: return ease(0.80, 0.42, (y + 3.45) / 2.25)
    return ease(0.42, 0.62, (y - 1.2) / 1.5)


def rim(y):
    if y < -1.5: return ease(1.10, 1.52, (y + 3.45) / 1.95)
    return ease(1.52, 1.40, (y + 1.5) / 1.4)


def side(y, k, inset=0.0):
    """Punto del costado: k 0 = borde de arriba, 1 = panza al medio. Redondo abajo, casi recto arriba."""
    w, b, r = half(y) - inset, belly(y) + inset, rim(y)
    a = k * math.pi / 2
    x = w * (abs(math.cos(a)) ** 0.55)
    if k < 0.35: x += 0.05 * math.sin(k / 0.35 * math.pi)
    return x, r - (r - b) * (math.sin(a) ** 0.85)


def tub(y0, y1, steps):
    """Casco abierto arriba: afuera, adentro y el canto."""
    n = 7
    ys = [y0 + (y1 - y0) * i / steps for i in range(steps + 1)]
    for inset, mat in ((0.0, "Chapa"), (0.10, "ChapaOscura")):
        bm = bmesh.new(); rows = []
        for y in ys:
            row = [Vector((side(y, k / n, inset)[0], y, side(y, k / n, inset)[1])) for k in range(n + 1)]
            row += [Vector((-v.x, v.y, v.z)) for v in reversed(row[:-1])]
            rows.append([bm.verts.new(v) for v in row])
        for a, b in zip(rows, rows[1:]):
            for i in range(len(a) - 1): bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
        o = add(bm, mat, inset == 0.0)
        if inset:  # la cara que se ve es la de adentro
            for p in o.data.polygons: p.flip()
    for s in (-1, 1):
        for a, b in zip(ys, ys[1:]):
            rod((s * (half(a) - 0.05), a, rim(a)), (s * (half(b) - 0.05), b, rim(b)), 0.085, 0.085, "ChapaClara", 8)


def nose(y0, y1, steps):
    """Trompa cerrada, con el capó redondeado."""
    n = 7; bm = bmesh.new(); rows = []
    for i in range(steps + 1):
        y = y0 + (y1 - y0) * i / steps
        low = [Vector((side(y, k / n)[0], y, side(y, k / n)[1])) for k in range(n + 1)]
        w, r = half(y), rim(y)
        hood = [Vector((w * math.cos(a), y, r + 0.20 * math.sin(a))) for a in (math.pi * k / 8 for k in range(1, 8))]
        ring = low + [Vector((-v.x, v.y, v.z)) for v in reversed(low[:-1])] + list(reversed(hood))
        rows.append([bm.verts.new(v) for v in ring])
    for a, b in zip(rows, rows[1:]):
        for i in range(len(a)): bm.faces.new((a[i], a[(i + 1) % len(a)], b[(i + 1) % len(b)], b[i]))
    bm.faces.new(rows[0]); bm.faces.new(rows[-1])
    add(bm, "Chapa", True)


def patch(s, y, k, size, mat, turn=0.0, rivets=True):
    """Parche de chapa remachado en el costado."""
    x, z = side(y, k)
    x2, z2 = side(y, k + 0.06)
    tilt = math.atan2(x - x2, z - z2)
    yaw = math.atan2(half(y + 0.1) - half(y - 0.1), 0.2)
    frame = Matrix.Translation((s * (x + 0.035), y, z)) @ Euler((0, s * tilt, -s * yaw)).to_matrix().to_4x4() @ Euler((turn, 0, 0)).to_matrix().to_4x4()
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1, matrix=frame @ Matrix.Diagonal((0.09, *size, 1)))
    add(bm, mat)
    if not rivets: return
    for a in (-1, 1):
        for b in (-1, 0, 1):
            p = frame @ Vector((s * 0.05, b * (size[0] / 2 - 0.06), a * (size[1] / 2 - 0.055)))
            ball(p, (0.028, 0.028, 0.028), "ChapaOscura", 6)


def inside(y, z):
    """Hasta dónde llega el casco por adentro a esa altura."""
    for i in range(101):
        x, h = side(y, i / 100, 0.10)
        if h <= z: return x
    return 0.0


def words(text, s, y, z, size, mat):
    c = bpy.data.curves.new("t", 'FONT'); c.body = text; c.size = size; c.extrude = 0.012; c.align_x = 'CENTER'; c.align_y = 'CENTER'
    c.resolution_u = 2; c.space_character = 1.06; c.offset = 0.010
    o = bpy.data.objects.new("t", c); bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.update()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o)
    x = half(y) + 0.085
    turn = Matrix.Rotation(s * math.pi / 2, 4, 'Z') @ Matrix.Rotation(math.pi / 2, 4, 'X')
    me.transform(Matrix.Translation((s * x, y, z)) @ turn)
    me.materials.clear(); me.materials.append(MATS[mat])
    o = bpy.data.objects.new("texto", me); bpy.context.scene.collection.objects.link(o); objs.append(o)


def export(name):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = name
    bpy.ops.export_scene.gltf(filepath=f"{OUT}/{name}.glb", export_format='GLB', use_selection=True, export_yup=True)
    print("LISTO", name, len(o.data.polygons), [round(v, 2) for v in o.dimensions])


def ship():
    start()
    nose(-3.45, -1.5, 9); tub(-1.5, 2.7, 10)
    # Paragolpes, parrilla con dientes de menos y faros de distinto tamaño.
    rod((-0.55, -3.5, 0.86), (0.55, -3.5, 0.86), 0.10, 0.10, "ChapaOscura")
    for i in range(5):
        if i != 3: box((-0.26 + i * 0.13, -3.54, 1.04), (0.06, 0.08, 0.20), "Crema", (0, 0.05 * (i % 2), 0))
    for x, r in ((-0.46, 0.21), (0.46, 0.16)):
        rod((x, -2.78, 1.36), (x, -3.12, 1.36), r + 0.02, r + 0.05, "ChapaOscura", 14)
        ball((x, -3.12, 1.36), (r, 0.07, r), "Luz", 14)
        rod((x * 0.85, -2.92, 1.0), (x, -2.92, 1.3), 0.07, 0.07, "ChapaClara", 8)
    # Trompa colorada y franja crema, pintadas a mano.
    ball((0, -3.40, 1.02), (0.41, 0.16, 0.27), "Rojo", 16)
    box((0, -2.35, 1.675), (0.34, 1.55, 0.05), "Rojo", (0.19, 0, 0))
    for x in (-0.24, 0.24): box((x, -2.35, 1.668), (0.07, 1.55, 0.05), "Crema", (0.19, 0, 0))
    # Toma de aire del capó, atada con soga porque ya no cierra.
    box((-0.62, -1.95, 1.66), (0.42, 0.56, 0.18), "ChapaClara", (0.1, 0.12, 0.05)); box((-0.62, -2.24, 1.66), (0.32, 0.04, 0.10), "Goma", (0.1, 0.12, 0.05))
    box((-0.62, -1.95, 1.67), (0.46, 0.09, 0.20), "Soga", (0.1, 0.12, 0.05), 0.03)
    # Piso, mamparo y compuerta de atrás.
    n = 11
    for i in range(n):
        y = -0.42 + (i + 0.5) * 3.05 / n
        box((random.uniform(-0.01, 0.01), y, FLOOR - 0.03), (2 * inside(y, FLOOR - 0.03) + 0.06, 3.05 / n - 0.015, 0.05), "Madera" if i % 3 else "MaderaClara")
    box((0, -1.0, FLOOR - 0.05), (1.7, 1.1, 0.05), "ChapaOscura")
    box((0, -0.46, 1.17), (2.36, 0.10, 0.78), "ChapaClara"); box((0, -0.46, 1.60), (2.44, 0.17, 0.12), "Crema")
    box((0, 2.68, 1.05), (2.26, 0.12, 0.74), "MaderaClara", (0.05, 0, 0)); box((0, 2.75, 1.22), (2.30, 0.06, 0.12), "ChapaOscura"); box((0, 2.75, 0.88), (2.30, 0.06, 0.12), "ChapaOscura")
    # Barandas de la caja: caños para agarrarse.
    for s in (-1, 1):
        pts = [(s * (half(y) - 0.05), y, rim(y)) for y in (-0.30, 0.65, 1.60, 2.58)]
        for p in pts: rod(p, (p[0], p[1], p[2] + 0.34), 0.042, 0.042, "ChapaOscura", 8)
        for a, b in zip(pts, pts[1:]): rod((a[0], a[1], a[2] + 0.34), (b[0], b[1], b[2] + 0.34), 0.05, 0.05, "Oxido" if s > 0 else "ChapaClara", 8)
    # Cabina: butaca de living, volante de auto, palanca y relojes.
    box((0, -0.62, 1.02), (0.74, 0.16, 0.72), "Cuero", (-0.12, 0, 0), 0.05); box((0, -0.92, 0.88), (0.74, 0.52, 0.20), "Cuero", (0, 0, 0), 0.06)
    box((0, -1.42, 1.38), (1.9, 0.24, 0.34), "Madera", (-0.35, 0, 0))
    for x, m in ((-0.62, "Luz"), (-0.40, "Fuego"), (0.45, "Crema"), (0.68, "Rojo")): ball((x, -1.31, 1.46), (0.075, 0.05, 0.075), m, 10)
    wheel_at = Matrix.Translation((0, -1.20, 1.42)) @ Euler((math.radians(62), 0, 0)).to_matrix().to_4x4()
    ring = [wheel_at @ Vector((0.21 * math.cos(math.tau * i / 14), 0.21 * math.sin(math.tau * i / 14), 0)) for i in range(14)]
    for i in range(14): rod(ring[i], ring[(i + 1) % 14], 0.028, 0.028, "Goma", 6)
    for i in (0, 5, 9): rod(wheel_at @ Vector((0, 0, 0)), ring[i], 0.02, 0.02, "ChapaClara", 6)
    rod(wheel_at @ Vector((0, 0, 0)), (0, -1.40, 1.30), 0.035, 0.035, "ChapaOscura", 6)
    rod((0.42, -1.12, 0.80), (0.47, -1.20, 1.26), 0.025, 0.025, "ChapaClara", 6); ball((0.47, -1.20, 1.29), (0.06, 0.06, 0.06), "Rojo", 10)
    # Parabrisas bajito: marco abollado y vidrio de medio lado (el otro se rompió).
    lo, hi = 1.60, 2.02
    A, B, C, D = (-0.96, -1.62, lo), (0.96, -1.62, lo), (0.78, -1.40, hi), (-0.80, -1.42, hi - 0.03)
    M0, M1 = (0.02, -1.66, lo + 0.03), (0.0, -1.44, hi + 0.01)
    for a, b in ((A, D), (D, M1), (M1, C), (C, B), (M0, M1)): rod(a, b, 0.045, 0.045, "ChapaClara", 8)
    bm = bmesh.new(); vs = [bm.verts.new(v) for v in (A, M0, M1, D)]; bm.faces.new(vs)
    bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.03); add(bm, "Vidrio")
    # Espejos: el de la izquierda cuelga.
    rod((-1.08, -1.45, 1.55), (-1.42, -1.55, 1.78), 0.03, 0.03, "ChapaOscura", 6); box((-1.46, -1.54, 1.84), (0.20, 0.07, 0.28), "Rojo", (0, 0.1, 0.2), 0.03)
    rod((1.08, -1.45, 1.55), (1.40, -1.55, 1.56), 0.03, 0.03, "ChapaOscura", 6); box((1.43, -1.55, 1.44), (0.20, 0.07, 0.28), "Rojo", (0, -0.5, -0.2), 0.03)
    # Alas cortas donde van los motores, una más vieja que la otra.
    for s, m in ((-1, "Rojo"), (1, "Verde")):
        bm = bmesh.new()
        top = [Vector((s * 1.25, 0.35, 1.08)), Vector((s * 2.02, 0.95, 1.12)), Vector((s * 2.02, 1.95, 1.12)), Vector((s * 1.16, 2.35, 1.08))]
        t = [bm.verts.new(v) for v in top]; b = [bm.verts.new(v - Vector((0, 0, 0.16))) for v in top]
        bm.faces.new(t); bm.faces.new(b)
        for i in range(4): bm.faces.new((t[i], t[(i + 1) % 4], b[(i + 1) % 4], b[i]))
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=0.03, segments=1, affect='EDGES'); add(bm, m)
        rod((s * 1.18, 0.75, 0.72), (s * 1.92, 1.30, 1.02), 0.05, 0.05, "ChapaOscura", 8)
        rod((s * 1.95, 1.45, 1.05), (s * 2.20, 1.45, 1.05), 0.13, 0.13, "ChapaOscura", 12)
    # Parches, cinta y la puerta de otra nave.
    patch(-1, -2.15, 0.26, (0.62, 0.42), "Oxido", 0.10); patch(-1, -1.02, 0.52, (0.50, 0.36), "Crema", -0.12)
    patch(1, -2.05, 0.30, (0.70, 0.46), "Verde", -0.08); patch(1, -0.95, 0.30, (0.78, 0.60), "Rojo", 0.0); patch(1, -0.70, 0.62, (0.42, 0.30), "Oxido", 0.2)
    patch(-1, 2.35, 0.30, (0.44, 0.48), "ChapaClara", 0.06); patch(1, 2.25, 0.46, (0.50, 0.36), "Crema", 0.1)
    for turn in (0.75, -0.75): patch(-1, -2.72, 0.30, (0.46, 0.10), "Crema", turn, False)
    box((1.235, -0.72, 1.24), (0.05, 0.20, 0.05), "Crema")
    # El cartel, a los dos lados.
    def sign(s):
        x = half(1.1) + 0.03
        box((s * x, 1.12, rim(1.1) + 0.17), (0.06, 2.35, 0.46), "Crema", (0.012 * s, 0, 0))
        for y in (0.02, 2.22): box((s * (x + 0.01), y, rim(1.1) + 0.17), (0.08, 0.10, 0.54), "MaderaClara")
        words("FLETES YOLE", s, 1.12, rim(1.1) + 0.17, 0.36, "Rojo")
    mirror_x(sign)
    # Patines para apoyarse.
    for s in (-1, 1):
        rod((s * 0.95, -1.75, 0.10), (s * 0.95, 2.05, 0.10), 0.085, 0.085, "Goma" if s > 0 else "ChapaOscura", 8)
        ball((s * 0.95, -1.80, 0.14), (0.09, 0.14, 0.10), "ChapaClara", 8)
        for y in (-1.15, 1.45): rod((s * 0.95, y, 0.10), (s * 0.72, y, belly(y) + 0.16), 0.06, 0.07, "ChapaClara", 8)
    # Antena doblada con banderín, caño de escape y la carga de Yole.
    rod((-0.95, -0.40, 1.58), (-1.00, -0.36, 2.55), 0.022, 0.018, "ChapaOscura", 6); rod((-1.00, -0.36, 2.55), (-0.86, -0.22, 2.86), 0.018, 0.012, "ChapaOscura", 6)
    bm = bmesh.new()
    f = [bm.verts.new(v) for v in ((-0.99, -0.34, 2.56), (-0.93, -0.28, 2.82), (-0.90, 0.22, 2.62))]; bm.faces.new(f)
    bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.02); add(bm, "Rojo")
    for x in (0.80, 0.98): rod((x, -0.52, 1.30), (x, -0.40, 2.02), 0.055, 0.065, "Oxido", 10); rod((x, -0.40, 1.99), (x, -0.32, 2.12), 0.07, 0.07, "ChapaOscura", 10)
    box((-0.80, 2.30, FLOOR + 0.20), (0.54, 0.46, 0.40), "MaderaClara", (0, 0, 0.12)); box((-0.80, 2.30, FLOOR + 0.20), (0.58, 0.10, 0.43), "Madera", (0, 0, 0.12))
    ball((0.78, 2.32, FLOOR + 0.20), (0.27, 0.24, 0.23), "Bolsa"); ball((0.78, 2.32, FLOOR + 0.44), (0.09, 0.09, 0.09), "Soga", 8)
    # Rueda de auxilio (nadie sabe de qué).
    lathe([(-0.11, 0.20), (-0.11, 0.40), (0.11, 0.40), (0.11, 0.20)], (0, 2.92, 1.10), "Goma", 18); lathe([(-0.06, 0.05), (-0.06, 0.22), (0.12, 0.22), (0.12, 0.05)], (0, 2.92, 1.10), "ChapaClara", 12)
    export("nave")


def engine(name, r, length, body, trim):
    """El origen está en el eje del ala; el escape sale para atrás (+Y)."""
    start()
    y0, y1 = -length * 0.5, length * 0.5
    lathe([(y0, r * 0.70), (y0 + 0.10, r * 0.92), (y0 + length * 0.35, r), (y1 - 0.30, r * 0.94), (y1, r * 0.72), (y1, r * 0.56), (y0 + 0.35, r * 0.56), (y0 + 0.10, r * 0.62)], (0, 0, 0), body, 18)
    lathe([(y0 - 0.05, r * 0.66), (y0 - 0.05, r * 0.86), (y0 + 0.10, r * 0.98), (y0 + 0.10, r * 0.66)], (0, 0, 0), trim, 18)
    lathe([(y1 - 0.02, r * 0.54), (y1 - 0.02, r * 0.78), (y1 + 0.17, r * 0.88), (y1 + 0.17, r * 0.76)], (0, 0, 0), "ChapaOscura", 18)
    lathe([(-0.07, r * 0.9), (-0.07, r * 1.05), (0.07, r * 1.05), (0.07, r * 0.9)], (0, 0.02, 0), "ChapaOscura", 18)
    # Hélice de adelante y brasa de atrás.
    ball((0, y0 + 0.10, 0), (r * 0.22, 0.14, r * 0.22), "Crema", 10)
    for i in range(5):
        a = math.tau * i / 5
        box((math.cos(a) * r * 0.38, y0 + 0.14, math.sin(a) * r * 0.38), (r * 0.52, 0.03, r * 0.17), "ChapaClara", (0.5, -a, 0), 0)
    rod((0, y1 - 0.12, 0), (0, y1 - 0.06, 0), r * 0.56, r * 0.56, "Fuego", 16)
    for i in range(3): box((math.cos(0.6 + i * 0.5) * r * 0.99, 0.32, math.sin(0.6 + i * 0.5) * r * 0.99), (0.05, 0.22, 0.10), "ChapaOscura", (0, -0.6 - i * 0.5, 0))
    export(name)


ship()
engine("nave_motor_a", 0.46, 1.75, "ChapaClara", "Rojo")
engine("nave_motor_b", 0.38, 1.45, "Verde", "Oxido")
