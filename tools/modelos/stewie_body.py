COL_NAME = "Stewie_prueba"; ROOT_NAME = "Stewie"
exec(open(r"C:/Users/USUARIO/AppData/Local/Temp/claude/70991b2a31e58945/10c5a082-4f39-4f47-a06d-1ac2b8fdf410/scratchpad/gen_helpers.py").read())
import random
random.seed(5)
clear("")
# Adelante = -Y. Tortuga mordedora grande (~1,7 m de largo, ~1 m de alto).
M.update({
 "skin": mat("Stewie_Piel", (0.27, 0.29, 0.14), 0.75),
 "skin_light": mat("Stewie_PielClara", (0.42, 0.40, 0.22), 0.75),
 "shell": mat("Stewie_Caparazon", (0.25, 0.24, 0.13), 0.65),
 "shell_dark": mat("Stewie_CaparazonOscuro", (0.12, 0.11, 0.07), 0.7),
 "spike": mat("Stewie_Puas", (0.45, 0.40, 0.28), 0.6),
 "rune": mat("Stewie_Runas", (0.55, 0.06, 0.04), 0.5, 0.0, 0.6),
 "belly": mat("Stewie_Panza", (0.38, 0.30, 0.18), 0.8),
 "eye": mat("Stewie_Ojos", (0.30, 0.85, 1.0), 0.2, 0.0, 6.0),
 "beak": mat("Stewie_Pico", (0.40, 0.36, 0.22), 0.5),
 "tooth": mat("Stewie_Dientes", (0.88, 0.85, 0.72), 0.4),
 "mouth": mat("Stewie_Boca", (0.45, 0.12, 0.10), 0.6),
 "lava": mat("Stewie_PataBrasa", (0.85, 0.30, 0.10), 0.5, 0.0, 1.5),
 "claw": mat("Stewie_Garras", (0.90, 0.62, 0.40), 0.4),
})

# --- Caparazón: domo con placas, borde aserrado y púas ---
sphere("Caparazon", (0, 0.05, 0.62), (0.62, 0.78, 0.40), "shell", subd=1, seg=32)
sphere("Caparazon_borde", (0, 0.05, 0.50), (0.68, 0.84, 0.12), "shell_dark", subd=1, seg=32)
sphere("Panza", (0, 0.05, 0.42), (0.56, 0.70, 0.16), "belly", subd=1, seg=24)
# Placas del caparazón (escudos) con runa roja
for row, (yy, n, r) in enumerate([(-0.35, 3, 0.30), (0.05, 3, 0.36), (0.42, 3, 0.30)]):
    for k in range(n):
        xx = (k - (n - 1) / 2) * r
        z = 0.62 + 0.40 * math.sqrt(max(0.0, 1 - (xx / 0.62) ** 2 - ((yy - 0.05) / 0.78) ** 2)) - 0.02
        n_ = Vector((xx / 0.62 ** 2, (yy - 0.05) / 0.78 ** 2, (z - 0.62) / 0.40 ** 2)).normalized()
        p = Vector((xx, yy, z))
        o = plate(f"Caparazon_placa{row}{k}", p - n_ * 0.02, n_, (0.15, 0.15, 0.05), "shell")
        o.data.materials.clear(); o.data.materials.append(M["shell"])
        # Runa: dos trazos cruzados finitos
        for s in (-1, 1):
            a = p + n_ * 0.035
            t = n_.cross(Vector((0, 0, 1))).normalized() if abs(n_.z) < 0.99 else Vector((1, 0, 0))
            b = n_.cross(t).normalized()
            cyl(f"Caparazon_runa{row}{k}{s}", a + (t * 0.06 + b * 0.05 * s), a - (t * 0.06 + b * 0.05 * s), 0.008, 0.008, "rune", verts=5)
# Púas: cresta del medio y alrededor
for k in range(6):
    yy = -0.55 + k * 0.22
    z = 0.62 + 0.40 * math.sqrt(max(0.0, 1 - ((yy - 0.05) / 0.78) ** 2))
    plate(f"Caparazon_pua{k}", (0, yy, z - 0.02), (0, 0.25, 1), (0.06, 0.06, 0.16), "spike")
for k in range(16):
    a = k / 16 * math.tau
    p = Vector((math.cos(a) * 0.66, 0.05 + math.sin(a) * 0.82, 0.52))
    plate(f"Caparazon_pua_borde{k}", p, (math.cos(a), math.sin(a), -0.2), (0.05, 0.05, 0.10), "spike")
for s in (-1, 1):
    for k in range(4):
        yy = -0.35 + k * 0.28
        p = Vector((s * 0.38, yy, 0.86))
        plate(f"Caparazon_pua_lado{s}{k}", p, (s * 0.6, 0.1, 1), (0.045, 0.045, 0.12), "spike")

# --- Cabeza: cuello grueso, cabeza de tortuga mordedora, pico con dientes ---
loft("Cuello", [(0.0, 0.17, 0.15, 0.0), (0.0, 0.16, 0.14, 0.0)], "skin", seg=16)
bpy.data.objects.remove(bpy.data.objects["Cuello"], do_unlink=True)
cyl("Cuello", (0, -0.62, 0.55), (0, -0.92, 0.62), 0.20, 0.17, "skin", verts=16, subd=1)
sphere("Craneo", (0, -1.02, 0.66), (0.22, 0.26, 0.19), "skin", subd=1, seg=24)
sphere("Craneo_frente", (0, -1.10, 0.74), (0.16, 0.18, 0.08), "skin_light", subd=1, seg=16)
for s, L in ((1, "L"), (-1, "R")):
    sphere(f"Ceja_{L}", (0.11 * s, -1.14, 0.76), (0.07, 0.06, 0.04), "skin", subd=1, seg=12)
    sphere(f"Ojo_{L}", (0.12 * s, -1.17, 0.725), (0.035, 0.025, 0.025), "eye", subd=0, seg=12)
# Pico de arriba (gancho) y mandíbula abierta
plate("Craneo_pico", (0, -1.22, 0.67), (0, -1, -0.5), (0.09, 0.07, 0.14), "beak")
sphere("Mandibula", (0, -1.10, 0.53), (0.17, 0.20, 0.06), "skin_light", subd=1, seg=16)
sphere("Mandibula_boca", (0, -1.12, 0.585), (0.15, 0.17, 0.035), "mouth", subd=0, seg=16)
for k in range(7):
    a = math.radians(-60 + k * 20)
    p = Vector((math.sin(a) * 0.15, -1.08 - math.cos(a) * 0.14, 0.62))
    plate(f"Craneo_diente{k}", p, (0, 0, -1), (0.015, 0.015, 0.05), "tooth")
    plate(f"Mandibula_diente{k}", p + Vector((0, 0.01, -0.06)), (0, 0, 1), (0.013, 0.013, 0.04), "tooth")
# Granos de la piel en el cuello y la cabeza
for k in range(30):
    a = random.uniform(0, math.tau)
    y = random.uniform(-0.95, -0.65)
    p = Vector((math.cos(a) * 0.19, y, 0.58 + math.sin(a) * 0.15))
    sphere(f"Cuello_grano{k}", p, (0.025, 0.025, 0.02), "skin_light", subd=0, seg=8)

# --- Patas: gruesas, con escamas; la delantera derecha de brasa naranja ---
LEGS = {"FL": (0.42, -0.45), "FR": (-0.42, -0.45), "BL": (0.42, 0.55), "BR": (-0.42, 0.55)}
for name, (x, y) in LEGS.items():
    s = 1 if x > 0 else -1
    lava = name == "FR"
    m = "lava" if lava else "skin"
    hip = Vector((x * 0.85, y, 0.50)); knee = Vector((x * 1.25, y - 0.05, 0.32)); foot = Vector((x * 1.3, y - 0.08, 0.06))
    cyl(f"Muslo_{name}", hip, knee, 0.17, 0.15, m, verts=14, subd=1)
    cyl(f"Canilla_{name}", knee, foot, 0.15, 0.17, m, verts=14, subd=1)
    sphere(f"Pie_{name}", foot + Vector((0, -0.05, -0.01)), (0.17, 0.20, 0.07), m, subd=1, seg=14)
    for c in range(4):
        base = foot + Vector(((c - 1.5) * 0.07, -0.20, 0.0))
        plate(f"Pie_garra_{name}{c}", base, (0, -1, -0.4), (0.025, 0.025, 0.11 if lava else 0.08), "claw")
    # Escamas
    for k in range(10):
        t = random.uniform(0, 1)
        p = hip.lerp(foot, t) + Vector((s * 0.15, random.uniform(-0.1, 0.05), 0))
        sphere(f"Canilla_escama_{name}{k}", p, (0.035, 0.035, 0.03), "skin_light" if not lava else "lava", subd=0, seg=8)
    if lava:
        for k in range(5):
            t = 0.2 + k * 0.15
            p = hip.lerp(foot, t) + Vector((s * 0.12, -0.12, 0))
            plate(f"Canilla_pua_{name}{k}", p, (s * 0.5, -1, 0.2), (0.03, 0.03, 0.09), "claw")

# --- Cola corta con púas ---
tube("Cola", [(Vector((0, 0.80, 0.48)), 0.12), (Vector((0, 1.05, 0.38)), 0.08), (Vector((0, 1.25, 0.25)), 0.02)], "skin")
for k in range(3):
    plate(f"Cola_pua{k}", (0, 0.88 + k * 0.12, 0.52 - k * 0.07), (0, 0.4, 1), (0.03, 0.03, 0.08), "spike")
curves_to_mesh()
print("tortuga lista:", len([o for o in col.objects if o.type == 'MESH']))
