COL_NAME = "Maestro_prueba"; ROOT_NAME = "Maestro"
exec(open(r"C:/Users/USUARIO/AppData/Local/Temp/claude/70991b2a31e58945/10c5a082-4f39-4f47-a06d-1ac2b8fdf410/scratchpad/gen_helpers.py").read())
import random
random.seed(7)
clear("")
# Adelante = -Y. Su derecha = -X (R, la mano del bastón). Su izquierda = +X (L).
M.update({
 "skin": mat("Maestro_Piel", (0.30, 0.52, 0.48), 0.6),
 "skin_dark": mat("Maestro_PielOscura", (0.20, 0.38, 0.35), 0.7),
 "beard": mat("Maestro_Barba", (0.86, 0.86, 0.82), 0.9),
 "robe": mat("Maestro_Tunica", (0.80, 0.77, 0.66), 0.85),
 "robe_dirt": mat("Maestro_TunicaSucia", (0.62, 0.56, 0.44), 0.9),
 "sash": mat("Maestro_Faja", (0.62, 0.48, 0.20), 0.7),
 "pants": mat("Maestro_Pantalon", (0.16, 0.15, 0.14), 0.9),
 "wrap": mat("Maestro_Vendas", (0.72, 0.66, 0.54), 0.9),
 "wood": mat("Maestro_Madera", (0.30, 0.19, 0.11), 0.85),
 "wood_dark": mat("Maestro_MaderaOscura", (0.18, 0.11, 0.07), 0.9),
 "eye": mat("Maestro_Ojos", (1.0, 0.55, 0.15), 0.3, 0.0, 3.0),
 "mouth": mat("Maestro_Boca", (0.12, 0.08, 0.07), 0.6),
})

# --- Piernas: pantalón holgado y pies vendados ---
for s, L in ((1, "L"), (-1, "R")):
    x = 0.12 * s
    loft(f"Muslo_{L}", [(0.92, 0.12, 0.12, 0.0), (0.70, 0.12, 0.12, -0.01), (0.50, 0.11, 0.11, 0.0)], "pants", seg=16)
    bpy.context.active_object
    o = bpy.data.objects[f"Muslo_{L}"]; o.location.x = x
    o = loft(f"Canilla_{L}", [(0.52, 0.11, 0.11, 0.0), (0.30, 0.10, 0.10, 0.01), (0.14, 0.075, 0.075, 0.01)], "pants", seg=16)
    o.location.x = x
    # Vendas en el tobillo
    for k in range(3):
        torus(f"Canilla_venda_{L}{k}", (x, 0.01, 0.12 + k * 0.04), 0.07, 0.018, "wrap")
    sphere(f"Pie_{L}", (x, -0.07, 0.045), (0.065, 0.13, 0.05), "skin", subd=1, seg=16)
    torus(f"Pie_venda_{L}", (x, -0.06, 0.06), 0.068, 0.016, "wrap", scale=(1.0, 1.4, 1.0))
    for t in range(3):
        sphere(f"Pie_dedo_{L}{t}", (x + (t - 1) * 0.03, -0.19, 0.03), (0.018, 0.03, 0.02), "skin", subd=0, seg=8)

# --- Torso: camisa cruzada, túnica larga rota y faja ---
loft("Tronco", [(0.88, 0.17, 0.13, 0.0), (1.05, 0.18, 0.14, 0.0), (1.25, 0.20, 0.15, -0.01),
                (1.40, 0.21, 0.14, 0.0), (1.48, 0.16, 0.11, 0.01), (1.52, 0.07, 0.06, 0.01)], "robe", seg=24)
# Túnica: cae desde los hombros hasta abajo de la rodilla, abierta adelante.
bm = bmesh.new(); rings = [(1.46, 0.24, 0.17, 0.0), (1.20, 0.26, 0.19, 0.0), (0.95, 0.27, 0.21, 0.0),
                           (0.70, 0.30, 0.24, 0.0), (0.42, 0.33, 0.27, 0.02)]
rows = []
seg = 28
for ri, (z, rx, ry, yo) in enumerate(rings):
    row = []
    for i in range(seg + 1):
        a = math.radians(-60 + 300 * i / seg) - math.pi / 2 + math.radians(30)
        # Abierta adelante (-Y): de -60° a 240° alrededor desde el frente.
        ang = math.radians(-90 + 35 + (360 - 70) * i / seg)
        zz = z
        if ri == len(rings) - 1:
            zz += random.uniform(-0.08, 0.05)  # dobladillo roto
        row.append(bm.verts.new((math.cos(ang) * rx, yo + math.sin(ang) * ry, zz)))
    rows.append(row)
for r in range(len(rows) - 1):
    for i in range(seg):
        bm.faces.new((rows[r][i], rows[r][i + 1], rows[r + 1][i + 1], rows[r + 1][i]))
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
me = bpy.data.meshes.new("Tunica"); bm.to_mesh(me); bm.free()
o = bpy.data.objects.new("Tunica", me); col.objects.link(o)
sol = o.modifiers.new("Grosor", 'SOLIDIFY'); sol.thickness = 0.02
finish(o, "robe", 1, name="Tunica")
# Jirones colgando del dobladillo
for k in range(9):
    a = math.radians(-20 + k * 28)
    p = Vector((math.cos(a) * 0.31, math.sin(a) * 0.26 + 0.02, 0.38))
    plate(f"Tunica_jiron{k}", p, (0, 0, -1), (0.05, 0.015, random.uniform(0.08, 0.16)), "robe_dirt")
# Solapas cruzadas adelante
cyl("Tronco_solapa_L", (0.15, -0.15, 1.46), (-0.05, -0.17, 1.02), 0.045, 0.04, "robe_dirt", verts=8)
cyl("Tronco_solapa_R", (-0.15, -0.15, 1.46), (0.06, -0.165, 1.05), 0.045, 0.04, "robe", verts=8)
# Faja dorada y las puntas que cuelgan
torus("Faja", (0, 0.0, 0.98), 0.20, 0.05, "sash", scale=(1.0, 0.78, 1.0))
cyl("Faja_punta1", (0.10, -0.15, 0.96), (0.14, -0.18, 0.62), 0.04, 0.025, "sash", verts=8)
cyl("Faja_punta2", (0.15, -0.13, 0.96), (0.22, -0.13, 0.70), 0.035, 0.022, "sash", verts=8)

# --- Brazos: mangas anchas y manos verdes ---
ARM = {"L": ((0.22, 0.0, 1.42), (0.33, -0.02, 1.15), (0.37, -0.10, 0.92), (0.38, -0.14, 0.82)),
       "R": ((-0.22, 0.0, 1.42), (-0.32, -0.06, 1.17), (-0.30, -0.24, 1.02), (-0.29, -0.30, 0.95))}
for s, L in ((1, "L"), (-1, "R")):
    sh, el, wr, tip = [Vector(v) for v in ARM[L]]
    sphere(f"Hombro_{L}", sh, (0.09, 0.09, 0.08), "robe", subd=1, seg=16)
    cyl(f"Brazo_{L}", sh, el, 0.08, 0.075, "robe", verts=14, subd=1)
    sphere(f"Codo_{L}", el, (0.075, 0.075, 0.075), "robe", subd=0, seg=12)
    cyl(f"Antebrazo_{L}", el, wr + (wr - el).normalized() * 0.02, 0.075, 0.12, "robe", verts=16, subd=1)
    cyl(f"Antebrazo_borde_{L}", wr - (wr - el).normalized() * 0.03, wr + (wr - el).normalized() * 0.03, 0.125, 0.125, "robe_dirt", verts=16)
    cyl(f"Mano_muneca_{L}", wr - (wr - el).normalized() * 0.05, wr + (wr - el).normalized() * 0.04, 0.035, 0.04, "skin", verts=10)
    sphere(f"Mano_{L}", wr + (tip - wr) * 0.5, (0.05, 0.045, 0.06), "skin", subd=1, seg=14)
    for f in range(4):
        base = wr + (tip - wr) * 0.8 + Vector(((f - 1.5) * 0.018 * s, -0.01, 0))
        cyl(f"Dedo_{L}{f}", base, base + (tip - wr).normalized() * 0.07 + Vector((0, -0.01, 0)), 0.012, 0.009, "skin", verts=6)
    cyl(f"Pulgar_{L}", wr + Vector((0.02 * s, -0.04, 0)), wr + Vector((0.03 * s, -0.08, -0.03)), 0.013, 0.01, "skin", verts=6)

# --- Cuello y cabeza: pelado, orejas puntiagudas, barba larga ---
cyl("Cuello", (0, 0.0, 1.48), (0, -0.03, 1.60), 0.06, 0.055, "skin", verts=12)
sphere("Craneo", (0, -0.04, 1.71), (0.115, 0.125, 0.13), "skin", subd=1, seg=24)
sphere("Craneo_mejilla_L", (0.06, -0.12, 1.66), (0.05, 0.04, 0.04), "skin", subd=0, seg=12)
sphere("Craneo_mejilla_R", (-0.06, -0.12, 1.66), (0.05, 0.04, 0.04), "skin", subd=0, seg=12)
sphere("Nariz", (0, -0.165, 1.68), (0.03, 0.05, 0.035), "skin", subd=1, seg=12)
for s, L in ((1, "L"), (-1, "R")):
    sphere(f"Ojo_{L}", (0.045 * s, -0.145, 1.725), (0.022, 0.012, 0.016), "eye", subd=0, seg=10)
    sphere(f"Ceja_{L}", (0.05 * s, -0.15, 1.755), (0.035, 0.015, 0.014), "beard", subd=0, seg=8)
    # Oreja: cono aplanado hacia el costado y para atrás
    plate(f"Oreja_{L}", (0.11 * s, -0.02, 1.71), (s, 0.35, 0.25), (0.045, 0.015, 0.13), "skin")
    plate(f"Oreja_in_{L}", (0.112 * s, -0.025, 1.71), (s, 0.35, 0.25), (0.03, 0.008, 0.09), "skin_dark")
# Barba: mechones que caen del mentón
for k in range(9):
    a = (k - 4) * 0.022
    tube(f"Barba{k}", [(Vector((a, -0.13, 1.64)), 0.035), (Vector((a * 1.4, -0.17, 1.48)), 0.03),
                       (Vector((a * 1.2 + random.uniform(-0.02, 0.02), -0.15, 1.30)), 0.018),
                       (Vector((a * 0.8, -0.13, 1.16 + random.uniform(-0.04, 0.04))), 0.004)], "beard")
for s, L in ((1, "L"), (-1, "R")):
    tube(f"Bigote_{L}", [(Vector((0.0, -0.175, 1.655)), 0.016), (Vector((0.05 * s, -0.17, 1.64)), 0.014),
                         (Vector((0.08 * s, -0.15, 1.58)), 0.004)], "beard")
# Pelo blanco largo atrás
for k in range(7):
    a = math.radians(140 + k * 10)
    p0 = Vector((math.cos(a) * 0.1, 0.02 + abs(math.sin(a)) * 0.08, 1.70))
    tube(f"Barba_pelo{k}", [(p0, 0.03), (p0 + Vector((0, 0.08, -0.15)), 0.025),
                            (p0 + Vector((0, 0.10, -0.40)), 0.012), (p0 + Vector((0, 0.08, -0.58)), 0.003)], "beard")
curves_to_mesh()
print("cuerpo listo:", len([o for o in col.objects if o.type == 'MESH']), "piezas")
