# Armas de Agucci: katana, vaina y subfusil (2026-12-09), desde la hoja de referencia del grupo.
# Uso: HERE = r"<ruta a tools/modelos>"; exec(open(HERE + r"\agucci_weapons.py", encoding="utf-8").read())
# Cada arma es un objeto aparte (Katana, Vaina, Subfusil) con el origen donde se agarra:
#   Katana: centro del mango (la hoja apunta a +Z, el filo hacia -Y).
#   Vaina: el punto de enganche en la espalda (la boca arriba, en +Z).
#   Subfusil: el agarre (el cañón apunta a -Y, el cargador hacia -Z).
# Medidas relativas a Agucci (1,85 m): katana 1,05 m, vaina 0,78 m, subfusil 0,34 m.
import bpy, bmesh, math
from mathutils import Vector, Matrix
COL_NAME, ROOT_NAME = "Agucci_armas", "Agucci_armas_raiz"
exec(open(HERE + r"\gen_helpers.py", encoding="utf-8").read())
clear()
for n in ("Katana", "Vaina", "Subfusil"):
    o = bpy.data.objects.get(n)
    if o: bpy.data.objects.remove(o, do_unlink=True)


def hexc(h):
    h = h.lstrip("#")
    return tuple((int(h[i:i + 2], 16) / 255.0) ** 2.2 for i in (0, 2, 4))


# Materiales separados por parte (así el motor puede sumarles efectos sin tocar la malla).
M["acero"] = mat("W_Acero", hexc("#5a5a5c"), 0.35, 0.8)
M["filo"] = mat("W_Filo", hexc("#8a8a8c"), 0.25, 0.9)
M["mancha"] = mat("W_Mancha", hexc("#5e2a2e"), 0.9, 0.0)
M["hierro"] = mat("W_Hierro", hexc("#2e2e30"), 0.55, 0.6)
M["trenza"] = mat("W_Trenzado", hexc("#1c1c1e"), 0.8)
M["rojo"] = mat("W_Mango", hexc("#6a1e2a"), 0.8)
M["vaina"] = mat("W_Vaina", hexc("#232325"), 0.45)
M["cinta"] = mat("W_Cinta", hexc("#8a8676"), 0.95)
M["cordon"] = mat("W_Cordon", hexc("#161618"), 0.9)


def join(name, objs):
    """Convierte curvas, aplica modificadores y une todo en un objeto con origen en (0,0,0)."""
    bpy.ops.object.select_all(action='DESELECT')
    curves = [o for o in objs if o.type == 'CURVE']
    if curves:
        for o in curves: o.select_set(True)
        bpy.context.view_layer.objects.active = curves[0]
        bpy.ops.object.convert(target='MESH')
        bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        bpy.context.view_layer.objects.active = o; o.select_set(True)
        for md in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=md.name)
        o.select_set(False)
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.active_object
    o.parent = None
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    o.name = o.data.name = name
    return o


def curve_y(z, length, sag):
    """Curva de la katana: se arquea hacia el lomo (+Y) a lo largo de la hoja."""
    t = max(z, 0.0) / length
    return sag * (t * t)


# ---------- Katana ----------
HANDLE, BLADE, SAG = 0.28, 0.74, 0.045
parts = []
# Hoja: sección en forma de rombo aplanado, se afina hacia la punta, con la punta cortada en diagonal (kissaki).
bm = bmesh.new(); rows = []
N = 24
for i in range(N + 1):
    t = i / N
    z = 0.155 + t * BLADE
    y0 = curve_y(z - 0.155, BLADE, SAG)
    w = 0.016 * (1 - 0.35 * t)        # ancho (de filo a lomo) / 2
    th = 0.0045 * (1 - 0.4 * t)        # grosor / 2
    if i == N:
        w = 0.002; th = 0.001
    zz = z - (0.035 if i == N else 0.0)
    rows.append([bm.verts.new(p) for p in [(0, y0 - w * 1.1, zz), (th, y0, zz), (0, y0 + w * 0.9, zz + (0.035 if i == N else 0)),
                                           (-th, y0, zz)]])
for r in range(N):
    for k in range(4):
        bm.faces.new((rows[r][k], rows[r][(k + 1) % 4], rows[r + 1][(k + 1) % 4], rows[r + 1][k]))
bm.faces.new(list(reversed(rows[0])))
me = bpy.data.meshes.new("K_Hoja"); bm.to_mesh(me); bm.free()
o = bpy.data.objects.new("K_Hoja", me); col.objects.link(o); finish(o, "acero", smooth=False, name="K_Hoja"); parts.append(o)
# Filo más claro: una tira fina pegada al borde.
for i in range(N):
    t = (i + 0.5) / N
    z = 0.155 + t * BLADE
    y0 = curve_y(z - 0.155, BLADE, SAG) - 0.016 * (1 - 0.35 * t) * 1.05
    parts.append(box(f"K_Filo_{i}", (0, y0, z), (0.0035, 0.003, BLADE / N * 1.02), "filo"))
# Manchas rojo oscuro (sin brillo) a los dos lados.
for k, (t, s) in enumerate([(0.15, 0.9), (0.32, 0.6), (0.5, 1.0), (0.66, 0.7), (0.8, 0.5)]):
    z = 0.155 + t * BLADE
    y0 = curve_y(z - 0.155, BLADE, SAG) + 0.002
    for sx in (-1, 1):
        sp = sphere(f"K_Mancha_{k}_{sx}", (sx * 0.0035, y0, z), (0.0015, 0.008 * s, 0.03 * s), "mancha", subd=0, seg=10)
        parts.append(sp)
# Habaki (collar) y guarda redonda con relieves en espiral.
parts.append(box("K_Habaki", (0, 0, 0.152), (0.012, 0.036, 0.022), "hierro", bevel=0.002))
parts.append(cyl("K_Guarda", (0, 0, 0.138), (0, 0, 0.148), 0.042, 0.042, "hierro", verts=28))
parts.append(torus("K_Guarda_borde", (0, 0, 0.143), 0.041, 0.004, "hierro"))
for k in range(8):
    a = k / 8 * math.tau
    parts.append(torus(f"K_Guarda_espiral_{k}", (math.cos(a) * 0.027, math.sin(a) * 0.027, 0.149), 0.008, 0.0016, "hierro"))
# Mango: base rojo oscuro, trenzado negro en dos hélices cruzadas (forman los rombos) y el pomo.
parts.append(cyl("K_Mango", (0, 0, -0.135), (0, 0, 0.137), 0.017, 0.0175, "rojo", verts=16))
for hand in (1, -1):
    for ph in (0.0, math.pi):
        pts = []
        turns = 7
        for i in range(57):
            t = i / 56
            a = ph + hand * t * turns * math.tau
            pts.append(((math.cos(a) * 0.0185, math.sin(a) * 0.0185 * 1.12, -0.128 + t * 0.258), 0.0035))
        parts.append(tube(f"K_Trenza_{hand}_{int(ph)}", pts, "trenza", res=2))
parts.append(cyl("K_Pomo", (0, 0, -0.152), (0, 0, -0.132), 0.019, 0.02, "hierro", verts=16))
parts.append(cyl("K_Seppa", (0, 0, 0.128), (0, 0, 0.136), 0.022, 0.022, "hierro", verts=16))
katana = join("Katana", parts)

# ---------- Vaina ----------
L = 0.78
bm = bmesh.new(); rows = []
N = 20
for i in range(N + 1):
    t = i / N
    z = 0.39 - t * L
    y0 = curve_y(t * L, L, SAG)
    rx, ry = 0.011, 0.024
    if i == N:
        rx, ry = 0.007, 0.012
    rows.append([bm.verts.new((math.cos(k / 12 * math.tau) * rx, y0 + math.sin(k / 12 * math.tau) * ry, z)) for k in range(12)])
for r in range(N):
    for k in range(12):
        bm.faces.new((rows[r][k], rows[r][(k + 1) % 12], rows[r + 1][(k + 1) % 12], rows[r + 1][k]))
bm.faces.new(rows[0]); bm.faces.new(list(reversed(rows[-1])))
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
me = bpy.data.meshes.new("V_Cuerpo"); bm.to_mesh(me); bm.free()
o = bpy.data.objects.new("V_Cuerpo", me); col.objects.link(o); finish(o, "vaina", subd=1, name="V_Cuerpo")
vparts = [o]
# Boca reforzada, punta redondeada y el cordón (sageo) con dos puntas que cuelgan.
vparts.append(torus("V_Boca", (0, 0, 0.385), 0.019, 0.006, "hierro", scale=(0.7, 1.25, 1)))
vparts.append(sphere("V_Punta", (0, curve_y(L, L, SAG), 0.39 - L), (0.009, 0.014, 0.014), "hierro", subd=0, seg=12))
vparts.append(torus("V_Cordon", (0, 0, 0.30), 0.02, 0.004, "cordon", scale=(0.7, 1.25, 1)))
vparts.append(torus("V_Cordon2", (0, 0, 0.285), 0.02, 0.004, "cordon", scale=(0.7, 1.25, 1)))
for s in (-1, 1):
    vparts.append(tube(f"V_Cordon_punta_{s}", [((0.012, 0.0, 0.29), 0.003), ((0.02, 0.012 * s, 0.24), 0.003),
                                               ((0.022, 0.02 * s, 0.19), 0.0025)], "cordon", res=4))
vaina = join("Vaina", vparts)

# ---------- Subfusil compacto (tipo UZI) ----------
g = []
# Cuerpo: caja negra gastada, el cañón asoma adelante (-Y).
g.append(box("S_Cuerpo", (0, -0.035, 0.085), (0.042, 0.24, 0.06), "hierro", bevel=0.004))
g.append(box("S_Tapa", (0, -0.035, 0.119), (0.036, 0.22, 0.012), "hierro", bevel=0.003))
g.append(cyl("S_Canon", (0, -0.155, 0.085), (0, -0.21, 0.085), 0.011, 0.011, "hierro", verts=12))
g.append(cyl("S_Boca", (0, -0.205, 0.085), (0, -0.215, 0.085), 0.014, 0.014, "hierro", verts=12))
g.append(box("S_Mira_adelante", (0, -0.14, 0.135), (0.008, 0.01, 0.022), "hierro"))
g.append(box("S_Mira_atras", (0, 0.07, 0.133), (0.02, 0.01, 0.018), "hierro"))
g.append(box("S_Palanca", (0.0, 0.03, 0.128), (0.008, 0.03, 0.008), "hierro"))
# Culata plegada: dos varillas a los costados y la cantonera adelante abajo.
for s in (-1, 1):
    g.append(cyl(f"S_Culata_{s}", (0.024 * s, 0.085, 0.07), (0.024 * s, -0.11, 0.07), 0.004, 0.004, "hierro", verts=8))
g.append(box("S_Cantonera", (0, -0.115, 0.055), (0.052, 0.01, 0.04), "hierro", bevel=0.002))
# Agarre (en el origen) con el cargador recto que sale por abajo.
g.append(box("S_Agarre", (0, 0.0, 0.0), (0.034, 0.05, 0.12), "hierro", rot=(math.radians(-6), 0, 0), bevel=0.005))
g.append(box("S_Cargador", (0, 0.004, -0.095), (0.026, 0.038, 0.08), "hierro", rot=(math.radians(-6), 0, 0), bevel=0.003))
g.append(torus("S_Guardamonte", (0, -0.042, 0.035), 0.022, 0.004, "hierro", rot=(0, math.pi / 2, 0)))
g.append(box("S_Gatillo", (0, -0.035, 0.038), (0.005, 0.006, 0.02), "hierro"))
# Cinta de tela gastada envuelta en el agarre, con dos flecos sueltos.
for k in range(7):
    z = -0.045 + k * 0.014
    g.append(torus(f"S_Cinta_{k}", (0, 0.0 + z * 0.1, z), 0.03, 0.005, "cinta", scale=(0.68, 1.0, 1.0),
                   rot=(math.radians(-6 + (k % 2) * 10), math.radians((k % 3 - 1) * 6), 0)))
g.append(tube("S_Fleco_1", [((0.018, 0.02, -0.02), 0.004), ((0.024, 0.04, -0.05), 0.0035), ((0.02, 0.05, -0.08), 0.002)], "cinta", res=4))
g.append(tube("S_Fleco_2", [((-0.018, 0.022, 0.01), 0.004), ((-0.026, 0.045, -0.02), 0.003), ((-0.022, 0.05, -0.04), 0.002)], "cinta", res=4))
subfusil = join("Subfusil", g)

# Las armas quedan sueltas en la colección, separadas para verlas.
katana.location = (0.4, 0, 0.6); vaina.location = (0.6, 0, 0.6); subfusil.location = (0.8, 0, 0.6)
for w in (katana, vaina, subfusil):
    if w.name not in col.objects: col.objects.link(w)
print("armas:", [(w.name, tuple(round(x, 3) for x in w.dimensions)) for w in (katana, vaina, subfusil)])
