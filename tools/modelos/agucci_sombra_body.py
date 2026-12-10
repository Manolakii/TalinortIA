# Agucci · Sombra consumida (Posesión): piezas del cuerpo (2026-12-09), a partir de los recortes del grupo.
# Parte del Agucci normal (agucci_body.py) y le cambia lo que pide el brief: sin capucha, pelo, ojos rojos,
# grietas; brazo izquierdo entero de sombra, el derecho desde el antebrazo; grebas y pies de sombra con
# garras; capa en jirones y púas que salen del lomo por el lado izquierdo.
# Uso en Blender: HERE = r"<ruta a tools/modelos>"; exec(open(HERE + r"\agucci_sombra_body.py", encoding="utf-8").read())
# Mira hacia -Y. Su izquierda es +X. Misma altura y mismo esqueleto que el normal.
src = open(HERE + r"\agucci_body.py", encoding="utf-8").read()
src = src.replace('COL_NAME, ROOT_NAME = "Agucci_prueba", "Agucci"', 'COL_NAME, ROOT_NAME = "Agucci_sombra", "Agucci_S"')
exec(src)
rnd = random.Random(11)

M["sombra"] = mat("A_Sombra", hexc("#141414"), 0.55)
M["sombra_luz"] = mat("A_SombraLuz", hexc("#3a3a3e"), 0.45)
M["pelo"] = mat("A_Pelo", hexc("#3a3028"), 0.8)
M["ojo_rojo"] = mat("A_OjoRojo", hexc("#ff3b3b"), 0.4)


def kill(*prefixes):
    for o in list(col.objects):
        if any(o.name.startswith(p) for p in prefixes):
            bpy.data.objects.remove(o, do_unlink=True)


# ---------- Lo que se va ----------
kill("Capucha", "Ceja")
# Brazo izquierdo (+X): entero.
kill("Brazo_1", "Codo_venda_1_", "Codo_1", "Antebrazo_1", "Antebrazo_correa_1_", "Mano_1", "Dedo_1_", "Pulgar_1",
     "Hombro_1", "Hombro_jiron_1_")
# Brazo derecho (-X): del antebrazo para abajo.
kill("Antebrazo_-1", "Antebrazo_correa_-1_", "Mano_-1", "Dedo_-1_", "Pulgar_-1")
# Piernas: de la rodilla para abajo (sin botas).
kill("Rodilla_", "Canilla_", "Pie_")
# Hombrera derecha de cuero (en el normal es de tela).
bpy.data.objects["Hombro_-1"].data.materials[0] = M["cuero"]
for o in col.objects:
    if o.name.startswith("Ojo_"):
        o.data.materials[0] = M["ojo_rojo"]


def flame(name, base, direction, length, r, m="sombra", curl=(0, 0, 0.35)):
    """Púa tipo llama: tubo que se afina y se curva un poco hacia arriba."""
    d = Vector(direction).normalized()
    c = Vector(curl)
    p1 = Vector(base) + d * length * 0.5 + c * length * 0.15
    p2 = Vector(base) + d * length + c * length * 0.5
    return tube(name, [(Vector(base), r), (p1, r * 0.55), (p2, 0.002)], m, res=6)


def claw(name, wr, d, side, spread=0.024, length=0.08, m="sombra"):
    """Mano en garra: palma, cuatro dedos largos con uñas y pulgar."""
    sphere(name + "_palma", wr + d * 0.05, (0.046, 0.03, 0.058), m, subd=1)
    for f in range(4):
        base = wr + d * 0.085 + Vector((0, -0.036 + f * spread, 0))
        mid = base + d * length * 0.6 + Vector((0.012 * side, -0.01, 0))
        tip = mid + d * length * 0.35 + Vector((-0.02 * side, -0.025, 0))
        tube(f"{name}_dedo_{f}", [(base, 0.011), (mid, 0.008), (tip, 0.001)], "sombra_luz" if f % 2 else m, res=6)
    b = wr + d * 0.03 + Vector((0, -0.03, 0))
    tube(f"{name}_pulgar", [(b, 0.011), (b + d * 0.03 + Vector((0, -0.035, 0)), 0.008),
                            (b + d * 0.06 + Vector((-0.012 * side, -0.05, 0)), 0.001)], m, res=6)


# ---------- Brazo izquierdo: todo sombra ----------
sh, el, wr, tip = (Vector(p) for p in ARM[1])
sphere("Sombra_hombro_1", sh + Vector((0.035, 0, 0.02)), (0.095, 0.09, 0.075), "sombra", subd=1)
cyl("Sombra_brazo_1_sup", sh, el, 0.07, 0.058, "sombra", subd=1)
sphere("Sombra_brazo_1_codo", el, (0.058, 0.058, 0.058), "sombra", subd=0, seg=16)
cyl("Sombra_brazo_1_ante", el, wr, 0.062, 0.052, "sombra", subd=1)
# Vetas de corteza: anillos finitos más claros, torcidos.
for k in range(5):
    a, b = (sh, el) if k < 2 else (el, wr)
    t = 0.35 + (k % 3) * 0.25
    p = a.lerp(b, t)
    torus(f"Sombra_brazo_1_veta_{k}", p, 0.062 - k * 0.003, 0.006, "sombra_luz",
          rot=(rnd.uniform(-0.4, 0.4), rnd.uniform(0.6, 1.0) * 0.4, 0))
# Púas tipo llama: en el hombro hacia arriba y a lo largo del brazo hacia afuera.
for k, (up, out, ln) in enumerate([(1.0, 0.3, 0.16), (0.8, 0.6, 0.13), (0.6, 0.2, 0.12)]):
    flame(f"Sombra_hombro_1_pua_{k}", sh + Vector((0.05 + k * 0.03, -0.03 + k * 0.03, 0.06)),
          (out, rnd.uniform(-0.2, 0.2), up), ln, 0.022, "sombra_luz" if k == 1 else "sombra")
for k in range(6):
    a, b = (sh, el) if k < 3 else (el, wr)
    p = a.lerp(b, 0.25 + (k % 3) * 0.3)
    flame(f"Sombra_brazo_1_pua_{k}", p + Vector((0.045, rnd.uniform(-0.03, 0.03), 0)),
          (1.0, rnd.uniform(-0.3, 0.3), 0.5), rnd.uniform(0.07, 0.11), 0.016)
claw("Sombra_garra_1", wr, (tip - wr).normalized(), 1)

# ---------- Brazo derecho: sombra desde el antebrazo ----------
sh, el, wr, tip = (Vector(p) for p in ARM[-1])
cyl("Sombra_brazo_-1_ante", el + (wr - el) * 0.05, wr, 0.06, 0.052, "sombra", subd=1)
# Borde desflecado donde la sombra le come la piel.
for k in range(7):
    a = k / 7 * math.tau
    p = el + (wr - el) * 0.08 + Vector((math.cos(a) * 0.05, math.sin(a) * 0.05, 0))
    flame(f"Sombra_brazo_-1_borde_{k}", p, (math.cos(a) * 0.3, math.sin(a) * 0.3, 1.0), rnd.uniform(0.04, 0.07), 0.012)
for k in range(3):
    p = el.lerp(wr, 0.35 + k * 0.22)
    flame(f"Sombra_brazo_-1_pua_{k}", p + Vector((-0.045, 0, 0)), (-1.0, rnd.uniform(-0.3, 0.3), 0.4),
          rnd.uniform(0.06, 0.09), 0.015, "sombra_luz" if k == 1 else "sombra")
claw("Sombra_garra_-1", wr, (tip - wr).normalized(), -1)

# ---------- Piernas: grebas y pies de sombra ----------
for s in (1, -1):
    x = 0.095 * s
    loft(f"Sombra_pierna_{s}", [(0.58, 0.066, 0.07, -0.005), (0.52, 0.072, 0.076, -0.01), (0.40, 0.07, 0.076, 0.0),
                                (0.24, 0.058, 0.062, 0.0), (0.12, 0.06, 0.066, 0.0), (0.07, 0.062, 0.068, 0.0)],
         "sombra", subd=1)
    bpy.data.objects[f"Sombra_pierna_{s}"].location.x = x
    # Rodillera en punta y púas hacia afuera y atrás, tipo llama.
    flame(f"Sombra_pierna_{s}_rodilla", (x, -0.06, 0.52), (0, -0.5, 1.0), 0.12, 0.03, "sombra_luz")
    for k, z in enumerate((0.46, 0.36, 0.26, 0.17)):
        flame(f"Sombra_pierna_{s}_pua_{k}", (x + 0.055 * s, 0.01, z), (s * 1.0, rnd.uniform(0.0, 0.6), 0.7),
              rnd.uniform(0.06, 0.1), 0.016)
        if k % 2:
            flame(f"Sombra_pierna_{s}_pua_atras_{k}", (x, 0.06, z), (0, 1.0, 0.8), rnd.uniform(0.05, 0.08), 0.014)
    # Pie de sombra con garras (tres dedos adelante y uno atrás).
    sphere(f"Sombra_pie_{s}", (x, -0.04, 0.055), (0.062, 0.11, 0.055), "sombra", subd=1)
    for f in range(3):
        bx = x + (f - 1) * 0.032
        tube(f"Sombra_pie_{s}_garra_{f}", [(Vector((bx, -0.11, 0.04)), 0.017), (Vector((bx, -0.17, 0.03)), 0.011),
                                            (Vector((bx + (f - 1) * 0.01, -0.21, 0.004)), 0.001)], "sombra_luz", res=6)
    tube(f"Sombra_pie_{s}_espolon", [(Vector((x, 0.05, 0.05)), 0.015), (Vector((x, 0.1, 0.02)), 0.001)], "sombra", res=6)

# ---------- Cabeza: pelo castaño desordenado y grietas ----------
sphere("Pelo_base", (0, 0.004, 1.705), (0.1, 0.108, 0.085), "pelo", subd=1)
for k in range(16):
    a = k / 16 * math.tau
    base = Vector((math.cos(a) * 0.07, 0.005 + math.sin(a) * 0.075, 1.74 + rnd.uniform(-0.01, 0.02)))
    out = Vector((math.cos(a), math.sin(a), 0.0))
    # Adelante cae sobre la frente; atrás y arriba, mechones parados.
    tipv = base + out * rnd.uniform(0.04, 0.06) + Vector((0, 0, rnd.uniform(-0.04, 0.03) if math.sin(a) < 0 else rnd.uniform(0.0, 0.04)))
    tube(f"Pelo_mechon_{k}", [(base, 0.03), (base.lerp(tipv, 0.6), 0.018), (tipv, 0.002)], "pelo", res=6)
for k in range(5):
    base = Vector((rnd.uniform(-0.05, 0.05), rnd.uniform(-0.03, 0.05), 1.77))
    tube(f"Pelo_punta_{k}", [(base, 0.025), (base + Vector((rnd.uniform(-0.03, 0.03), rnd.uniform(0.0, 0.04), 0.05)), 0.002)],
         "pelo", res=6)
# Grietas alrededor del ojo derecho (-X).
for k, (dz, ang, ln) in enumerate([(0.03, 0.9, 0.035), (0.018, 2.2, 0.03), (-0.02, -0.6, 0.028), (0.04, 2.6, 0.022)]):
    p = Vector((-0.034 - 0.02 * math.cos(ang), -0.094, 1.69 + dz))
    q = p + Vector((math.cos(ang) * ln * 0.6, 0.004, math.sin(ang) * ln))
    tube(f"Grieta_{k}", [(p, 0.0035), (p.lerp(q, 0.5) + Vector((0.004, 0, 0)), 0.003), (q, 0.0008)], "sombra", res=4)

# ---------- Lomo: púas de sombra por debajo de la capa, del lado izquierdo ----------
for k, (x, z, ln) in enumerate([(0.10, 1.40, 0.22), (0.16, 1.32, 0.2), (0.20, 1.44, 0.17), (0.13, 1.22, 0.15)]):
    flame(f"Sombra_lomo_{k}", (x, 0.12, z), (0.6, 0.7, 0.9), ln, 0.03, "sombra_luz" if k == 2 else "sombra")

# ---------- Capa en jirones que se deshacen en sombra ----------
capa = bpy.data.objects["Capa"]
bm = bmesh.new(); bm.from_mesh(capa.data)
low = [f for f in bm.faces if f.calc_center_median().z < 0.95]
rnd.shuffle(low)
bmesh.ops.delete(bm, geom=low[:len(low) // 5], context='FACES')
bm.to_mesh(capa.data); bm.free()
# Puntas de sombra colgando del borde de abajo.
for k in range(14):
    u = k / 13 * 2 - 1
    a = math.pi / 2 + u * (math.pi / 2) * 0.9 * 1.6
    r = 0.36
    base = Vector((math.cos(a) * r * 1.05, math.sin(a) * r * 0.8 + 0.04, 0.32 + rnd.uniform(0.0, 0.12) + abs(u) * 0.08))
    tube(f"Capa_sombra_{k}", [(base, 0.03), (base + Vector((0, 0.02, -0.08)), 0.018),
                              (base + Vector((rnd.uniform(-0.03, 0.03), 0.04, -rnd.uniform(0.12, 0.2))), 0.001)],
         "sombra", res=6)
print("piezas sombra:", len([o for o in col.objects if o.type in ('MESH', 'CURVE')]))
