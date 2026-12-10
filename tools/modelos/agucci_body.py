# Agucci (normal): piezas del cuerpo, a partir de los recortes 3D definitivos del grupo (2026-12-09).
# Uso en Blender: HERE = r"<ruta a tools/modelos>"; exec(open(HERE + r"\agucci_body.py", encoding="utf-8").read())
# Mira hacia -Y. Su izquierda es +X. Mide 1,85 m hasta la punta de la capucha.
import bpy, bmesh, math, random
from mathutils import Vector
COL_NAME, ROOT_NAME = "Agucci_prueba", "Agucci"
exec(open(HERE + r"\gen_helpers.py", encoding="utf-8").read())
clear()
rnd = random.Random(7)


def hexc(h):
    h = h.lstrip("#")
    return tuple((int(h[i:i + 2], 16) / 255.0) ** 2.2 for i in (0, 2, 4))


M["tunica"] = mat("A_Tunica", hexc("#4a4a36"), 0.85)
M["azul"] = mat("A_Azul", hexc("#2f3550"), 0.8)
M["faja"] = mat("A_Faja", hexc("#b9a988"), 0.9)
M["cuero"] = mat("A_Cuero", hexc("#5a4030"), 0.7)
M["piel"] = mat("A_Piel", hexc("#c9a08a"), 0.6)
M["venda"] = mat("A_Venda", hexc("#cdbfa2"), 0.9)
M["negro"] = mat("A_Negro", hexc("#1c1c1c"), 0.75)
M["capucha"] = mat("A_Capucha", hexc("#2b2c26"), 0.85)
M["armadura"] = mat("A_Armadura", hexc("#2e2d29"), 0.6)
M["hebilla"] = mat("A_Hebilla", hexc("#8d8a82"), 0.4, 0.6)
M["ojo"] = mat("A_Ojo", hexc("#2a201a"), 0.3)
M["acero"] = mat("A_Acero", hexc("#7a7a7e"), 0.35, 0.7)


def ring_mesh(name, rows, m, closed=True, subd=1, solid=0.0):
    """rows: lista de listas de puntos (cada fila, un anillo o una tira). Une fila con fila."""
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in row] for row in rows]
    n = len(rows[0])
    for r in range(len(vs) - 1):
        for i in range(n if closed else n - 1):
            j = (i + 1) % n
            bm.faces.new((vs[r][i], vs[r][j], vs[r + 1][j], vs[r + 1][i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); col.objects.link(o)
    finish(o, m, subd, name=name)
    if solid:
        md = o.modifiers.new("Grosor", 'SOLIDIFY'); md.thickness = solid; md.offset = 0
        o.modifiers.move(len(o.modifiers) - 1, 0)
    return o


def oval(z, rx, ry, yo=0.0, seg=28, xo=0.0):
    return [(xo + math.cos(i / seg * math.tau) * rx, yo + math.sin(i / seg * math.tau) * ry, z) for i in range(seg)]


# ---------- Torso ----------
loft("Tronco", [(0.86, 0.15, 0.11, 0.0), (0.98, 0.165, 0.115, 0.0), (1.10, 0.155, 0.11, 0.0), (1.24, 0.18, 0.12, 0.0),
                (1.36, 0.205, 0.125, 0.0), (1.45, 0.19, 0.11, 0.01), (1.50, 0.08, 0.07, 0.01)], "tunica", subd=1)
# Faja de tela crema y cinturón azul con hebilla.
loft("Faja", [(1.00, 0.17, 0.122, 0.0), (1.05, 0.175, 0.126, 0.0), (1.13, 0.168, 0.122, 0.0), (1.17, 0.162, 0.118, 0.0)],
     "faja", cap_top=False, cap_bottom=False)
loft("Faja_cinto", [(1.06, 0.183, 0.132, 0.0), (1.10, 0.183, 0.132, 0.0)], "azul", cap_top=False, cap_bottom=False, subd=0)
box("Faja_hebilla", (0, -0.135, 1.08), (0.05, 0.012, 0.04), "hebilla", bevel=0.004)
for sx in (-1, 1):
    box(f"Faja_bolsa_{sx}", (0.095 * sx, -0.13, 1.06), (0.065, 0.035, 0.075), "cuero", bevel=0.01)
    box(f"Faja_tapa_{sx}", (0.095 * sx, -0.15, 1.085), (0.068, 0.012, 0.03), "cuero", bevel=0.006)
# Correas cruzadas en el pecho (X) y la diagonal de la cadera.
for s in (-1, 1):
    tube(f"Tronco_correa_{s}", [((0.13 * s, -0.04, 1.47), 0.016), ((0.06 * s, -0.135, 1.33), 0.016),
                                ((-0.06 * s, -0.135, 1.20), 0.016), ((-0.15 * s, -0.09, 1.12), 0.016)], "azul")
    tube(f"Tronco_correa_atras_{s}", [((0.13 * s, 0.05, 1.47), 0.016), ((-0.15 * s, 0.1, 1.15), 0.016)], "azul")
box("Tronco_hebilla_pecho", (0, -0.14, 1.27), (0.04, 0.012, 0.035), "hebilla", rot=(0, 0, 0.6), bevel=0.003)
tube("Faja_diagonal", [((-0.17, -0.07, 1.02), 0.017), ((0.0, -0.14, 0.96), 0.017), ((0.19, -0.06, 0.90), 0.017)], "azul")


# Faldón de túnica roto (de la cintura a media pierna), con flecos desparejos.
def skirt(name, z0, z1, r0, r1, m, seg=36, back_long=0.0):
    top = oval(z0, r0[0], r0[1], seg=seg)
    mid = oval((z0 + z1) / 2, (r0[0] + r1[0]) / 2, (r0[1] + r1[1]) / 2, seg=seg)
    bot = []
    for i in range(seg):
        a = i / seg * math.tau
        jag = rnd.uniform(0.0, 0.09) if i % 2 else rnd.uniform(-0.02, 0.02)
        z = z1 + jag - back_long * max(math.sin(a), 0)
        bot.append((math.cos(a) * r1[0], math.sin(a) * r1[1], z))
    return ring_mesh(name, [top, mid, bot], m, solid=0.008)


skirt("Tunica_falda", 1.0, 0.70, (0.17, 0.125), (0.205, 0.15), "tunica")
# Pechera de tela crema rota adelante (asoma debajo de la faja).
ring_mesh("Tunica_frente", [[(-0.06, -0.135, 1.0), (0.0, -0.145, 1.0), (0.06, -0.135, 1.0)],
                            [(-0.065, -0.15, 0.90), (0.0, -0.158, 0.89), (0.065, -0.15, 0.90)],
                            [(-0.05, -0.155, 0.80), (0.005, -0.16, 0.76), (0.055, -0.155, 0.82)]],
          "faja", closed=False, subd=1, solid=0.006)

# ---------- Cuello, bufanda y cabeza ----------
cyl("Cuello", (0, 0.0, 1.46), (0, -0.005, 1.58), 0.055, 0.05, "piel")
torus("Bufanda", (0, 0.0, 1.50), 0.085, 0.045, "azul", scale=(1.15, 1.05, 1.0))
torus("Bufanda_arriba", (0, -0.005, 1.545), 0.075, 0.035, "azul", scale=(1.1, 1.05, 1.0))
sphere("Craneo", (0, -0.005, 1.67), (0.093, 0.10, 0.115), "piel", subd=1)
# Máscara negra que tapa nariz y boca.
mk = sphere("Mascara", (0, -0.02, 1.625), (0.098, 0.098, 0.075), "negro", subd=1)
for sx in (-1, 1):
    sphere(f"Ojo_{sx}", (0.034 * sx, -0.093, 1.69), (0.016, 0.008, 0.009), "ojo", subd=0, seg=12)
    sphere(f"Ceja_{sx}", (0.036 * sx, -0.094, 1.712), (0.024, 0.007, 0.006), "capucha", subd=0, seg=10)


# Capucha: una esfera abierta adelante para la cara, con la punta un poco hacia atrás.
def hood():
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, radius=1, location=(0, 0.012, 1.69))
    o = bpy.context.active_object
    o.scale = (0.128, 0.142, 0.15)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    c = Vector((0, 0.012, 1.69))
    bm = bmesh.new(); bm.from_mesh(o.data)
    kill = [f for f in bm.faces if f.calc_center_median().y - c.y < -0.07 and -0.13 < f.calc_center_median().z - c.z < 0.06]
    bmesh.ops.delete(bm, geom=kill, context='FACES')
    for v in bm.verts:
        d = v.co - c
        if d.z > 0.08:  # punta de la capucha hacia atrás
            v.co.y += (d.z - 0.08) * 0.6
        if d.z < -0.08:  # cae sobre los hombros
            v.co.x = c.x + d.x * 1.15; v.co.y = c.y + d.y * 1.1
    bm.to_mesh(o.data); bm.free()
    finish(o, "capucha", 1, name="Capucha")
    md = o.modifiers.new("Grosor", 'SOLIDIFY'); md.thickness = 0.012
    o.modifiers.move(1, 0)


hood()

# ---------- Brazos (pose A) ----------
ARM = {1: ((0.215, 0.0, 1.43), (0.30, 0.0, 1.17), (0.375, -0.01, 0.95), (0.405, -0.02, 0.83))}
ARM[-1] = tuple((-x, y, z) for x, y, z in ARM[1])
for s in (1, -1):
    sh, el, wr, tip = (Vector(p) for p in ARM[s])
    cyl(f"Brazo_{s}", sh, el, 0.06, 0.049, "venda", subd=1)
    # Vendas en el brazo, hasta el codo.
    for k in range(5):
        p = sh.lerp(el, 0.25 + k * 0.17)
        d = (el - sh).normalized()
        bpy.ops.mesh.primitive_torus_add(major_radius=0.056 - k * 0.002, minor_radius=0.0055, major_segments=20,
                                         minor_segments=6, location=p)
        o = bpy.context.active_object
        o.rotation_mode = 'QUATERNION'
        o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d) @ \
            Vector((0, 0, 1)).rotation_difference(Vector((rnd.uniform(-0.15, 0.15), 0, 1)).normalized())
        finish(o, "venda", name=f"Codo_venda_{s}_{k}")
    sphere(f"Codo_{s}", el, (0.05, 0.05, 0.05), "piel", subd=0, seg=16)
    # Brazal de cuero oscuro con correas azules.
    cyl(f"Antebrazo_{s}", el + (wr - el) * 0.12, wr, 0.056, 0.047, "armadura", subd=1)
    for k in range(2):
        p = el.lerp(wr, 0.35 + k * 0.35)
        bpy.ops.mesh.primitive_torus_add(major_radius=0.056 - k * 0.004, minor_radius=0.008, major_segments=20,
                                         minor_segments=6, location=p)
        o = bpy.context.active_object
        o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference((wr - el).normalized())
        finish(o, "azul", name=f"Antebrazo_correa_{s}_{k}")
    # Mano: palma, dedos juntos y pulgar adelante.
    d = (tip - wr).normalized()
    sphere(f"Mano_{s}", wr + d * 0.045, (0.038, 0.022, 0.05), "piel", subd=1)
    for f in range(4):
        base = wr + d * 0.08 + Vector((0, -0.024 + f * 0.016, 0))
        cyl(f"Dedo_{s}_{f}", base, base + d * 0.05 + Vector((0.006 * s, 0, 0)), 0.009, 0.007, "piel", verts=8)
    cyl(f"Pulgar_{s}", wr + d * 0.03 + Vector((0, -0.025, 0)), wr + d * 0.06 + Vector((0, -0.05, 0)), 0.01, 0.008, "piel", verts=8)
    # Hombrera de tela rota (jirones que caen).
    sphere(f"Hombro_{s}", sh + Vector((0.03 * s, 0, 0.02)), (0.085, 0.08, 0.055), "tunica", subd=1)
    for k in range(6):
        a = (k / 5.0 - 0.5) * 2.4
        p = sh + Vector((0.03 * s + math.sin(a) * 0.03 * s, math.cos(a) * 0.0 + (k / 5.0 - 0.5) * 0.14, 0.0))
        plate(f"Hombro_jiron_{s}_{k}", p, (s * 0.8, (k / 5.0 - 0.5) * 0.6, rnd.uniform(-0.6, -0.1)),
              (0.022, 0.01, rnd.uniform(0.05, 0.09)), "tunica")

# ---------- Piernas ----------
for s in (1, -1):
    x = 0.095 * s
    loft(f"Muslo_{s}", [(0.93, 0.09, 0.095, 0.0), (0.80, 0.083, 0.088, 0.0), (0.62, 0.07, 0.074, 0.0),
                        (0.50, 0.063, 0.066, 0.005), (0.44, 0.06, 0.062, 0.005)], "tunica", subd=1)
    bpy.data.objects[f"Muslo_{s}"].location.x = x
    for z in (0.79, 0.68):
        torus(f"Muslo_correa_{s}_{z}", (x, 0, z), 0.082 if z > 0.7 else 0.076, 0.011, "azul")
        box(f"Muslo_hebilla_{s}_{z}", (x + 0.03 * s, -0.08, z), (0.025, 0.01, 0.022), "hebilla", bevel=0.002)
    sphere(f"Rodilla_{s}", (x, -0.045, 0.53), (0.062, 0.045, 0.065), "armadura", subd=1)
    loft(f"Canilla_{s}", [(0.56, 0.06, 0.062, 0.0), (0.50, 0.064, 0.066, 0.0), (0.38, 0.062, 0.068, 0.0),
                          (0.22, 0.052, 0.057, 0.0), (0.10, 0.056, 0.062, 0.0), (0.05, 0.056, 0.06, 0.0)], "armadura", subd=1)
    bpy.data.objects[f"Canilla_{s}"].location.x = x
    for z in (0.44, 0.33, 0.22):
        torus(f"Canilla_correa_{s}_{z}", (x, 0, z), 0.063, 0.009, "azul")
    # Bota con la punta separada (tabi).
    sphere(f"Pie_{s}", (x, -0.03, 0.06), (0.06, 0.11, 0.06), "armadura", subd=1)
    sphere(f"Pie_punta_{s}", (x - 0.022 * s, -0.125, 0.035), (0.022, 0.035, 0.03), "armadura", subd=0, seg=12)
    box(f"Pie_suela_{s}", (x, -0.03, 0.012), (0.12, 0.23, 0.024), "negro", bevel=0.01)

# Kunais en la funda del muslo izquierdo (+X) y bolsa en el derecho.
box("Muslo_funda_1", (0.18, -0.03, 0.84), (0.03, 0.06, 0.11), "cuero", bevel=0.008)
for k in range(3):
    zx = 0.165 + k * 0.016
    cyl(f"Muslo_kunai_mango_{k}", (zx, -0.03 + k * 0.012, 0.93), (zx, -0.03 + k * 0.012, 0.87), 0.007, 0.007, "negro", verts=8)
    torus(f"Muslo_kunai_aro_{k}", (zx, -0.03 + k * 0.012, 0.94), 0.012, 0.003, "hebilla", rot=(math.pi / 2, 0, 0))
    plate(f"Muslo_kunai_hoja_{k}", (zx, -0.03 + k * 0.012, 0.80), (0, 0, -1), (0.013, 0.005, 0.07), "acero")
box("Muslo_bolsa_-1", (-0.185, -0.02, 0.76), (0.04, 0.07, 0.09), "cuero", bevel=0.01)


# ---------- Capa ----------
def cape():
    rows = []
    n = 30
    zs = [1.47, 1.40, 1.15, 0.85, 0.55, 0.30]
    for zi, z in enumerate(zs):
        row = []
        t = zi / (len(zs) - 1)
        spread = 0.55 + 0.35 * t  # se abre hacia abajo (radianes a cada lado de la espalda)
        r = 0.20 + 0.16 * t
        for i in range(n):
            u = i / (n - 1) * 2 - 1
            a = math.pi / 2 + u * (math.pi / 2) * spread * 1.6
            zz = z
            if zi == len(zs) - 1:
                zz = z + (rnd.uniform(0.0, 0.2) if i % 2 else rnd.uniform(-0.05, 0.04)) + abs(u) * 0.1
            row.append((math.cos(a) * r * 1.05, math.sin(a) * r * 0.8 + 0.04, zz))
        rows.append(row)
    o = ring_mesh("Capa", rows, "azul", closed=False, subd=1, solid=0.01)
    # Agujeros de capa rota en la parte de abajo.
    bm = bmesh.new(); bm.from_mesh(o.data)
    low = [f for f in bm.faces if f.calc_center_median().z < 0.62]
    rnd.shuffle(low)
    bmesh.ops.delete(bm, geom=low[:5], context='FACES')
    bm.to_mesh(o.data); bm.free()
    return o


cape()
print("piezas:", len([o for o in col.objects if o.type in ('MESH', 'CURVE')]))
