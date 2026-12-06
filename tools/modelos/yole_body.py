# Yole Sajor (el mapache del mercado negro de Birig Bamba): modelo base de prueba (2026-12-06), a partir
# del brief y la hoja 3D del grupo (fotos aprobadas/recortes 3D definitivos/Yole Sajor).
# Arma las piezas sueltas; cada una lleva en "grupo" a qué objeto final va (cuerpo, chaleco, bermuda,
# cinturones, guantelete, banda, aros, bolson, yuyos). yole_rig.py las pesa y las une por grupo.
#
# Uso, desde Blender: HERE = r"<carpeta tools/modelos>"; exec(open(HERE + r"\yole_body.py", encoding="utf-8").read())
# Convenciones del proyecto: metros, pies en z=0, mira a -Y, el lado izquierdo del personaje es +X.
# Alto sin orejas: 0,6 de Tali (1,843 m en Blender) = 1,106 m.
import bpy, bmesh, math, os
from mathutils import Vector

COL_NAME = "Yole_prueba"
ROOT_NAME = "Yole"
exec(open(os.path.join(HERE, "gen_helpers.py"), encoding="utf-8").read())
clear()
root.scale = (1, 1, 1)   # el alto se ajusta al final


def srgb(h):
    h = h.lstrip("#")
    out = []
    for i in (0, 2, 4):
        c = int(h[i:i + 2], 16) / 255
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return tuple(out)


# Paleta del brief (muestreada de la presentación). Blanco, Negro, Ojo y Costura no están en el brief:
# hocico y mejillas blancos, nariz y uñas negras, como en el dibujo.
PAL = {"Pelaje": "#cfd2d5", "PelajeOscuro": "#5f6368", "Blanco": "#eef0f0", "Chaleco": "#606747",
       "Vivo": "#d1a040", "Banda": "#8f8763", "Bermuda": "#69664b", "Cuero": "#92694b", "Correa": "#567d74",
       "Bronce": "#d9bc64", "Lente": "#b1dab8", "Bolson": "#805b42", "BolsonSombra": "#5b3c31",
       "Soga": "#887563", "Yuyos": "#4b713f", "Negro": "#1b1b1e", "Ojo": "#f0ede4", "Costura": "#3b271e"}
for k, h in PAL.items():
    M[k] = mat("Yole_" + k, srgb(h), rough=0.4 if k == "Bronce" else 0.8, metal=0.35 if k == "Bronce" else 0.0)


def G(o, grupo):
    o["grupo"] = grupo
    return o


def ring_pts(rx, ry, yo, z, a0, a1, n):
    """Puntos de un arco de elipse (ángulo 0 = +X, -90 = adelante)."""
    return [Vector((math.cos(a) * rx, yo + math.sin(a) * ry, z))
            for a in (a0 + (a1 - a0) * i / (n - 1) for i in range(n))]


def sheet(name, rows, m, thick=0.008, subd=1):
    """Malla abierta entre filas de puntos (mismo largo), con grosor. Para chaleco y cuello."""
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in row] for row in rows]
    for r in range(len(vs) - 1):
        for i in range(len(vs[r]) - 1):
            bm.faces.new((vs[r][i], vs[r][i + 1], vs[r + 1][i + 1], vs[r + 1][i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    col.objects.link(o)
    finish(o, m, subd, name=name)
    sol = o.modifiers.new("Grosor", 'SOLIDIFY')
    sol.thickness = thick
    sol.offset = 1.0
    o.modifiers.move(len(o.modifiers) - 1, 0)
    return o


def catmull(pts, n):
    """Curva suave que pasa por los puntos (para la cola)."""
    P = [Vector(p) for p in pts]
    P = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]
    out = []
    for i in range(1, len(P) - 2):
        for k in range(n):
            t = k / n
            p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                              + (-p0 + 3 * p1 - 3 * p2 + p3) * t * t * t))
    out.append(P[-2])
    return out


def banded_tube(name, pts, radius, bands, mats, seg=14):
    """Tubo por una curva, con anillos de colores alternados y cada anillo un poco abombado (la cola)."""
    path = catmull(pts, 14)
    n = len(path)
    bm = bmesh.new()
    rows = []
    up = Vector((0, 0, 1))
    for i, p in enumerate(path):
        t = i / (n - 1)
        d = (path[min(i + 1, n - 1)] - path[max(i - 1, 0)]).normalized()
        side = d.cross(up)
        if side.length < 1e-4:
            side = d.cross(Vector((1, 0, 0)))
        side.normalize()
        nrm = side.cross(d).normalized()
        band_t = (t * bands) % 1.0
        r = radius(t) * (0.9 + 0.12 * math.sin(math.pi * band_t))
        rows.append([bm.verts.new(p + (side * math.cos(a) + nrm * math.sin(a)) * r)
                     for a in (j / seg * math.tau for j in range(seg))])
    me = bpy.data.meshes.new(name)
    for m in mats:
        me.materials.append(M[m])
    for i in range(n - 1):
        band = min(int((i + 0.5) / (n - 1) * bands), bands - 1)
        for j in range(seg):
            f = bm.faces.new((rows[i][j], rows[i][(j + 1) % seg], rows[i + 1][(j + 1) % seg], rows[i + 1][j]))
            f.material_index = band % 2
            f.smooth = True
    cap0 = bm.faces.new(list(reversed(rows[0])))
    cap0.material_index = 0
    tip = bm.verts.new(path[-1] + (path[-1] - path[-2]).normalized() * 0.02)
    for j in range(seg):
        f = bm.faces.new((rows[-1][j], rows[-1][(j + 1) % seg], tip))
        f.material_index = (bands - 1) % 2
        f.smooth = True
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    col.objects.link(o)
    o.parent = root
    sd = o.modifiers.new("Subd", 'SUBSURF')
    sd.levels = sd.render_levels = 1
    return o


def leg_tube(name, top, bottom, r_top, r_bot, m, seg=18, jag=0.028):
    """Pierna de la bermuda: tubo abierto abajo con la botamanga rota en zigzag."""
    bm = bmesh.new()
    rows = []
    steps = 5
    for k in range(steps + 1):
        t = k / steps
        c = top.lerp(bottom, t)
        r = r_top + (r_bot - r_top) * t
        row = []
        for j in range(seg):
            a = j / seg * math.tau
            p = c + Vector((math.cos(a) * r, math.sin(a) * r * 0.9, 0))
            if k == steps:
                p.z += jag * (j % 2) + 0.008 * math.sin(j * 2.3)
            row.append(bm.verts.new(p))
        rows.append(row)
    for k in range(steps):
        for j in range(seg):
            bm.faces.new((rows[k][j], rows[k][(j + 1) % seg], rows[k + 1][(j + 1) % seg], rows[k + 1][j]))
    bm.faces.new(list(reversed(rows[0])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    col.objects.link(o)
    finish(o, m, 0, name=name)
    sol = o.modifiers.new("Grosor", 'SOLIDIFY')
    sol.thickness = 0.008
    sol.offset = -1.0
    return o


L, R = 1, -1   # lado del personaje: izquierdo en +X

# ---------------------------------------------------------------- Cuerpo (pelaje, cola, cara)
G(loft("Torso", [(0.44, 0.115, 0.09, 0.0), (0.52, 0.122, 0.092, 0.0), (0.62, 0.122, 0.09, -0.004),
                 (0.72, 0.14, 0.092, 0.0), (0.80, 0.16, 0.092, 0.004), (0.85, 0.15, 0.085, 0.008),
                 (0.88, 0.085, 0.068, 0.008), (0.92, 0.062, 0.058, 0.0), (0.96, 0.058, 0.056, 0.0)],
       "Pelaje"), "cuerpo")
# Mechón de pelo oscuro en el centro del pecho: mancha chica y puntas que bajan.
G(sphere("Pecho_mechon", (0, -0.084, 0.8), (0.034, 0.016, 0.05), "PelajeOscuro"), "cuerpo")
for i, (dx, z_tip) in enumerate(((0.0, 0.7), (-0.022, 0.725), (0.022, 0.722), (-0.036, 0.76), (0.036, 0.758))):
    o = cyl(f"Pecho_punta_{i}", (dx * 0.6, -0.086, 0.8), (dx, -0.09, z_tip), 0.02, 0.002, "PelajeOscuro", verts=8)
    o.scale = (1, 0.4, 1)
    G(o, "cuerpo")
for s in (L, R):
    G(sphere(f"Hombro_{s}", (s * 0.158, 0.0, 0.835), (0.052, 0.05, 0.05), "Pelaje"), "cuerpo")

# Cabeza. Las manchas, los ojos y la boca se apoyan sobre la superficie del cráneo y del hocico
# (si no, desde el costado parecen anteojos pegados).
HC, HR = Vector((0, 0.005, 1.005)), Vector((0.105, 0.1, 0.098))


def head_y(x, z, out=0.0):
    """Y del frente del cráneo en (x, z), adelantado `out` metros."""
    k = 1 - (x / HR.x) ** 2 - ((z - HC.z) / HR.z) ** 2
    return HC.y - HR.y * math.sqrt(max(k, 0.0)) - out


def head_ring(z, a, out):
    """Punto del cráneo a la altura z y ángulo a (0 = +X, -90 = adelante), afuera `out` metros."""
    k = math.sqrt(max(1 - ((z - HC.z) / HR.z) ** 2, 0.0))
    return Vector((math.cos(a) * (HR.x * k + out), HC.y + math.sin(a) * (HR.y * k + out), z))


def face_rot(x):
    return (0, 0, math.asin(max(-0.95, min(0.95, x / HR.x))))


G(sphere("Craneo", HC, HR, "Pelaje"), "cuerpo")
MA, MB, MR = Vector((0, -0.045, 0.968)), Vector((0, -0.182, 0.956)), (0.06, 0.027)
G(sphere("Hocico_base", (0, -0.068, 0.958), (0.07, 0.055, 0.05), "Blanco"), "cuerpo")
G(cyl("Hocico", MA, MB, MR[0], MR[1], "Blanco", verts=16, subd=1), "cuerpo")
G(sphere("Nariz", MB + Vector((0, -0.006, 0.01)), (0.022, 0.016, 0.016), "Negro"), "cuerpo")
G(sphere("Menton", (0, -0.08, 0.93), (0.045, 0.04, 0.024), "Blanco"), "cuerpo")


def muzzle_pt(t, phi, out=0.003):
    c = MA.lerp(MB, t)
    r = (MR[0] + (MR[1] - MR[0]) * t) * 0.93 + out
    return c + Vector((math.sin(phi) * r, 0, -math.cos(phi) * r))


# Media sonrisa ladeada: sube del lado derecho del personaje (-X).
G(tube("Boca", [(muzzle_pt(t, phi), 0.0028) for t, phi in
                ((0.6, 0.6), (0.72, 0.15), (0.7, -0.35), (0.58, -0.85), (0.42, -1.15))], "Negro", res=8), "cuerpo")
# Antifaz de mapache: manchas oscuras alrededor de los ojos que siguen hacia las mejillas.
for s in (L, R):
    x = s * 0.05
    G(sphere(f"Antifaz_{s}", (x, head_y(x, 1.0, 0.0), 1.0), (0.052, 0.014, 0.03), "PelajeOscuro",
             rot=(0, math.radians(-12 * s), face_rot(x)[2])), "cuerpo")
    x = s * 0.088
    G(sphere(f"Antifaz_cola_{s}", (x, head_y(x, 0.982, 0.0), 0.982), (0.03, 0.013, 0.021), "PelajeOscuro",
             rot=face_rot(x)), "cuerpo")
G(sphere("Frente_blanca", (0, head_y(0, 1.01, 0.004), 1.01), (0.014, 0.01, 0.028), "Blanco"), "cuerpo")
# Ojos entrecerrados (el izquierdo queda detrás del monóculo).
for s in (L, R):
    x = s * 0.05
    G(sphere(f"Ojo_{s}", (x, head_y(x, 1.004, 0.011), 1.004), (0.019, 0.004, 0.0075), "Ojo",
             rot=(0, math.radians(-8 * s), face_rot(x)[2])), "cuerpo")
    x = s * 0.046
    G(sphere(f"Pupila_{s}", (x, head_y(x, 1.003, 0.014), 1.003), (0.008, 0.003, 0.0065), "Negro",
             rot=face_rot(x)), "cuerpo")
    x = s * 0.05
    G(sphere(f"Parpado_{s}", (x, head_y(x, 1.012, 0.012), 1.012), (0.024, 0.005, 0.0065), "PelajeOscuro",
             rot=(0, math.radians(-10 * s), face_rot(x)[2])), "cuerpo")
# Mejillas con pelo blanco desflecado.
for s in (L, R):
    G(sphere(f"Mejilla_{s}", (s * 0.062, -0.055, 0.958), (0.05, 0.045, 0.04), "Blanco"), "cuerpo")
    for (a, b, r) in (((0.08, -0.045, 0.962), (0.142, -0.03, 0.925), 0.032),
                      ((0.075, -0.04, 0.945), (0.125, -0.025, 0.893), 0.028),
                      ((0.085, -0.03, 0.98), (0.138, -0.012, 0.968), 0.022)):
        G(cyl(f"Fleco_{s}", (s * a[0], a[1], a[2]), (s * b[0], b[1], b[2]), r, 0.003, "Blanco", verts=10), "cuerpo")
# Orejas grandes, con el interior oscuro mirando adelante.
for s in (L, R):
    o = cyl(f"Oreja_{s}", (s * 0.066, 0.015, 1.065), (s * 0.115, 0.022, 1.16), 0.052, 0.005, "Pelaje", verts=14)
    o.scale = (1, 0.6, 1)
    G(o, "cuerpo")
    o = cyl(f"Oreja_dentro_{s}", (s * 0.069, -0.004, 1.075), (s * 0.108, 0.0, 1.145), 0.034, 0.003, "PelajeOscuro",
            verts=12)
    o.scale = (1, 0.3, 1)
    G(o, "cuerpo")

# Brazos (pose A, como la hoja 3D).
ARMS = {L: [(0.15, 0.0, 0.85), (0.205, 0.004, 0.75), (0.246, 0.008, 0.652), (0.264, 0.0, 0.575), (0.278, -0.008, 0.5)],
        R: [(-0.15, 0.0, 0.85), (-0.205, 0.004, 0.75), (-0.245, 0.008, 0.65), (-0.266, 0.0, 0.565), (-0.284, -0.008, 0.485)]}
RADII = [0.044, 0.037, 0.032, 0.03, 0.026]
for s, pts in ARMS.items():
    G(tube(f"Brazo_{s}", [(p, r) for p, r in zip(pts, RADII)], "Pelaje"), "cuerpo")
    wx, wy, wz = pts[-1]
    G(sphere(f"Mano_{s}", (wx + s * 0.006, wy - 0.006, wz - 0.042), (0.034, 0.04, 0.05), "Pelaje"), "cuerpo")
    for k, dy in enumerate((-0.032, -0.012, 0.008, 0.026)):
        a = Vector((wx + s * 0.01, wy + dy - 0.004, wz - 0.075))
        b = a + Vector((s * 0.006, -0.006, -0.05))
        G(cyl(f"Dedo_{s}", a, b, 0.013, 0.01, "Pelaje", verts=8), "cuerpo")
        G(cyl(f"Uña_{s}", b, b + Vector((0, -0.006, -0.012)), 0.0045, 0.0005, "Negro", verts=6), "cuerpo")
    th = Vector((wx - s * 0.004, wy - 0.03, wz - 0.03))
    G(cyl(f"Pulgar_{s}", th, th + Vector((-s * 0.006, -0.02, -0.035)), 0.011, 0.008, "Pelaje", verts=8), "cuerpo")

# Piernas cortas y patas grandes con garras.
for s in (L, R):
    G(tube(f"Pierna_{s}", [((s * 0.082, 0.0, 0.48), 0.062), ((s * 0.095, 0.0, 0.3), 0.05),
                           ((s * 0.1, 0.005, 0.2), 0.042), ((s * 0.104, 0.012, 0.11), 0.033),
                           ((s * 0.106, 0.015, 0.055), 0.03)], "Pelaje"), "cuerpo")
    G(sphere(f"Pata_{s}", (s * 0.11, -0.04, 0.03), (0.052, 0.095, 0.031), "Pelaje"), "cuerpo")
    G(sphere(f"Talon_{s}", (s * 0.108, 0.025, 0.038), (0.036, 0.036, 0.034), "Pelaje"), "cuerpo")
    for dx in (-0.03, -0.01, 0.01, 0.03):
        t = Vector((s * 0.11 + dx, -0.125, 0.022))
        G(sphere(f"Dedo_pie_{s}", t, (0.016, 0.022, 0.017), "Pelaje"), "cuerpo")
        G(cyl(f"Garra_{s}", t + Vector((0, -0.016, -0.002)), t + Vector((0, -0.04, -0.016)), 0.006, 0.0006,
              "Negro", verts=6), "cuerpo")

# Cola grande con anillos (6 oscuros, la punta oscura). Sale de atrás y barre hacia el lado izquierdo.
TAIL = [(0.0, 0.085, 0.47), (0.02, 0.2, 0.39), (0.08, 0.27, 0.26), (0.21, 0.23, 0.14), (0.36, 0.12, 0.14),
        (0.46, 0.02, 0.28)]


def tail_radius(t):
    if t < 0.3:
        return 0.045 + 0.06 * (t / 0.3)
    if t < 0.82:
        return 0.105
    return 0.105 * max(0.0, 1 - (t - 0.82) / 0.18) ** 0.7 + 0.012


G(banded_tube("Cola", TAIL, tail_radius, 12, ["Pelaje", "PelajeOscuro"]), "cuerpo")

# ---------------------------------------------------------------- Chaleco (abierto, sin mangas)
VEST = [(0.575, 0.152, 0.118, 0.0, 16), (0.65, 0.148, 0.112, 0.0, 18), (0.74, 0.158, 0.108, 0.002, 24),
        (0.81, 0.172, 0.106, 0.006, 32), (0.858, 0.162, 0.096, 0.01, 40), (0.885, 0.11, 0.082, 0.01, 44)]
rows = []
for z, rx, ry, yo, gap in VEST:
    g = math.radians(gap)
    rows.append(ring_pts(rx, ry, yo, z, -math.pi / 2 + g, 1.5 * math.pi - g, 40))
G(sheet("Chaleco", rows, "Chaleco"), "chaleco")
# Cuello levantado.
collar = [ring_pts(0.1, 0.082, 0.01, 0.875, -math.pi / 2 + math.radians(48), 1.5 * math.pi - math.radians(48), 30),
          ring_pts(0.088, 0.078, 0.012, 0.935, -math.pi / 2 + math.radians(52), 1.5 * math.pi - math.radians(52), 30)]
G(sheet("Chaleco_cuello", collar, "Chaleco", thick=0.007), "chaleco")
# Vivos mostaza: bordes del frente, ruedo y cuello.
for side in (0, -1):
    edge = [rows[r][side] for r in range(len(rows))] + [collar[0][side], collar[1][side]]
    G(tube(f"Vivo_frente_{side}", [(p + (p - Vector((0, 0, p.z))).normalized() * 0.006, 0.0065) for p in edge],
           "Vivo", res=6), "chaleco")
hem = rows[0][::3] if (len(rows[0]) - 1) % 3 == 0 else rows[0][::3] + [rows[0][-1]]
G(tube("Vivo_ruedo", [(p + (p - Vector((0, 0, p.z))).normalized() * 0.007, 0.0065) for p in hem], "Vivo", res=4),
  "chaleco")
top = collar[1][::3] if (len(collar[1]) - 1) % 3 == 0 else collar[1][::3] + [collar[1][-1]]
G(tube("Vivo_cuello", [(p + Vector((0, 0, 0.002)), 0.006) for p in top], "Vivo", res=4), "chaleco")
# Bolsillo mostaza en el pecho (lado izquierdo) y dos bolsillos de ranura abajo.
a = math.radians(-55)
G(box("Bolsillo_pecho", (math.cos(a) * 0.163, math.sin(a) * 0.104 - 0.01, 0.765), (0.05, 0.008, 0.046), "Vivo",
      rot=(0, 0, a + math.pi / 2), bevel=0.002), "chaleco")
for s in (L, R):
    a = math.radians(-90 + s * 45)
    G(box(f"Ranura_{s}", (math.cos(a) * 0.152, math.sin(a) * 0.112 - 0.008, 0.645), (0.042, 0.006, 0.009), "Vivo",
          rot=(0, math.radians(28 * s), a + math.pi / 2)), "chaleco")

# ---------------------------------------------------------------- Bermuda cargo
G(loft("Bermuda_cadera", [(0.44, 0.158, 0.112, 0.0), (0.5, 0.152, 0.11, 0.0), (0.56, 0.138, 0.104, 0.0),
                          (0.585, 0.134, 0.102, 0.0)], "Bermuda", subd=1), "bermuda")
for s in (L, R):
    G(leg_tube(f"Bermuda_pierna_{s}", Vector((s * 0.085, 0.0, 0.47)), Vector((s * 0.1, 0.0, 0.215)), 0.088, 0.083,
               "Bermuda"), "bermuda")
    G(box(f"Bolsillo_cargo_{s}", (s * 0.19, 0.0, 0.36), (0.022, 0.072, 0.085), "Bermuda", bevel=0.004), "bermuda")
    G(box(f"Tapa_cargo_{s}", (s * 0.197, 0.0, 0.4), (0.014, 0.078, 0.02), "Bermuda",
          rot=(0, math.radians(-12 * s), 0), bevel=0.003), "bermuda")

# ---------------------------------------------------------------- Cinturón, correas y cadena
G(loft("Cinturon", [(0.528, 0.152, 0.12, 0.0), (0.565, 0.148, 0.117, 0.0)], "Cuero", cap_top=False,
       cap_bottom=False, subd=0), "cinturones")
bpy.data.objects["Cinturon"].modifiers.new("Grosor", 'SOLIDIFY').thickness = -0.008
G(box("Hebilla", (0, -0.125, 0.546), (0.05, 0.01, 0.038), "Bronce", bevel=0.003), "cinturones")
G(box("Hebilla_centro", (0, -0.131, 0.546), (0.03, 0.006, 0.02), "Cuero"), "cinturones")
for s in (L, R):
    for a_deg in (-90 + s * 38, -90 + s * 118):
        a = math.radians(a_deg)
        G(box(f"Pasador_{s}", (math.cos(a) * 0.156, math.sin(a) * 0.123, 0.546), (0.012, 0.008, 0.044), "Correa",
              rot=(0, 0, a + math.pi / 2)), "cinturones")
    G(tube(f"Correa_{s}", [((s * 0.09, -0.118, 0.53), 0.009), ((s * 0.155, -0.075, 0.455), 0.009),
                           ((s * 0.188, 0.0, 0.44), 0.009), ((s * 0.16, 0.085, 0.465), 0.009),
                           ((s * 0.09, 0.118, 0.53), 0.009)], "Correa", res=8), "cinturones")
# Cadena de bronce que cuelga entre las caderas.
for i in range(12):
    t = i / 11
    x = -0.08 + 0.16 * t
    z = 0.522 - 0.045 * math.sin(math.pi * t)
    y = -0.128 - 0.006 * math.sin(math.pi * t)
    G(torus(f"Eslabon_{i}", (x, y, z), 0.0075, 0.0022, "Bronce", scale=(1, 1, 0.65),
            rot=(math.radians(90), 0, 0) if i % 2 else (0, math.radians(90), 0)), "cinturones")

# ---------------------------------------------------------------- Guantelete de bronce (antebrazo derecho)
el, wr = Vector(ARMS[R][2]), Vector(ARMS[R][4])
a, b = el.lerp(wr, 0.15), el.lerp(wr, 0.98)
G(cyl("Guantelete", a, b, 0.047, 0.041, "Bronce", verts=16), "guantelete")
for t, r in ((0.17, 0.051), (0.5, 0.048), (0.95, 0.045)):
    p = el.lerp(wr, t)
    o = torus(f"Guantelete_aro", p, r, 0.006, "Bronce")
    o.rotation_mode = 'QUATERNION'
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference((wr - el).normalized())
    G(o, "guantelete")
G(box("Guantelete_placa", el.lerp(wr, 0.55) + Vector((-0.042, -0.012, 0)), (0.012, 0.05, 0.1), "Bronce",
      rot=(0, math.radians(-12), 0), bevel=0.003), "guantelete")
G(box("Guantelete_mano", wr + Vector((-0.012, -0.012, -0.03)), (0.016, 0.042, 0.04), "Bronce", bevel=0.003),
  "guantelete")

# ---------------------------------------------------------------- Banda de la cabeza y monóculo
# Banda de tela pegada al cráneo, sobre la frente (un poco más alta atrás), con el nudo atrás.
band = [[head_ring(z + 0.007 * math.sin(a), a, 0.004) for a in (i / 48 * math.tau for i in range(49))]
        for z in (1.026, 1.046, 1.066)]
G(sheet("Banda", band, "Banda", thick=0.007), "banda")
G(sphere("Banda_nudo", (0.0, 0.102, 1.052), (0.022, 0.016, 0.02), "Banda"), "banda")
mono = Vector((0.05, head_y(0.05, 1.004, 0.018), 1.004))
G(torus("Monoculo", mono, 0.029, 0.0075, "Bronce", rot=(math.radians(90), 0, face_rot(0.05)[2])), "banda")
G(cyl("Monoculo_lente", mono + Vector((0, 0.004, 0)), mono + Vector((0, -0.002, 0)), 0.024, 0.024, "Lente",
      verts=20, smooth=False), "banda")
G(box("Monoculo_soporte", (0.068, head_y(0.068, 1.034, 0.012), 1.034), (0.012, 0.022, 0.02), "Bronce",
      rot=(math.radians(-25), 0, face_rot(0.068)[2]), bevel=0.002), "banda")
G(cyl("Monoculo_tornillo", mono + Vector((0.028, 0.0, 0.0)), mono + Vector((0.04, 0.008, 0.0)), 0.007, 0.007,
      "Bronce", verts=8), "banda")
chain = [mono + Vector((0.026, 0.0, -0.016)), Vector((0.083, -0.085, 0.958)), Vector((0.098, -0.062, 0.925)),
         Vector((0.104, -0.04, 0.912))]
G(tube("Monoculo_cadena", [(p, 0.0022) for p in chain], "Bronce", res=8), "banda")

# ---------------------------------------------------------------- Aros dorados (oreja izquierda)
for i, (z, r) in enumerate(((1.09, 0.016), (1.112, 0.014), (1.132, 0.012))):
    G(torus(f"Aro_{i}", (0.093 + 0.004 * i, 0.016, z), r, 0.0035, "Bronce", rot=(0, math.radians(90), 0)), "aros")

# ---------------------------------------------------------------- Bolsón de cuero con soga
G(sphere("Bolson", (0, 0.205, 0.665), (0.15, 0.122, 0.172), "Bolson"), "bolson")
G(sphere("Bolson_fondo", (0, 0.215, 0.6), (0.135, 0.11, 0.1), "BolsonSombra"), "bolson")
G(cyl("Bolson_boca", (0, 0.21, 0.8), (0, 0.215, 0.875), 0.075, 0.036, "Bolson", verts=16, subd=1), "bolson")
for i, (dx, dy, lean) in enumerate(((-0.03, 0.0, -25), (0.028, 0.006, 22), (0.0, 0.03, 4), (0.012, -0.02, -8))):
    o = cyl(f"Bolson_punta_{i}", (dx * 0.5, 0.215 + dy * 0.5, 0.865), (dx * 2.2, 0.215 + dy * 1.6, 0.95), 0.032,
            0.012, "Bolson", verts=10, subd=1)
    o.scale = (1, 0.5, 1)
    G(o, "bolson")
# Costura zurcida: curva sobre la espalda del bolsón con puntadas cruzadas.
seam = [(-0.06, 0.3, 0.79), (-0.03, 0.322, 0.71), (0.0, 0.327, 0.63), (0.045, 0.31, 0.555), (0.085, 0.27, 0.52)]
G(tube("Costura", [(p, 0.003) for p in seam], "Costura", res=10), "bolson")
sp = catmull(seam, 3)
for i in range(1, len(sp) - 1):
    d = (sp[i + 1] - sp[i - 1]).normalized()
    o = box(f"Puntada_{i}", sp[i], (0.026, 0.004, 0.004), "Costura")
    o.rotation_mode = 'QUATERNION'
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d) @ \
        Vector((1, 0, 0)).rotation_difference(Vector((1, 0, 0)))
    G(o, "bolson")
G(torus("Soga_boca", (0, 0.212, 0.83), 0.058, 0.012, "Soga", scale=(1, 0.95, 1)), "bolson")
G(sphere("Soga_nudo", (0.01, 0.272, 0.825), (0.022, 0.018, 0.02), "Soga"), "bolson")
for dx in (-0.006, 0.02):
    G(tube(f"Soga_punta", [((dx, 0.282, 0.82), 0.008), ((dx + 0.01, 0.295, 0.76), 0.007),
                           ((dx + 0.006, 0.292, 0.7), 0.0065)], "Soga", res=8), "bolson")
for s in (L, R):
    G(tube(f"Soga_hombro_{s}", [((s * 0.06, 0.17, 0.83), 0.01), ((s * 0.115, 0.07, 0.892), 0.01),
                                ((s * 0.16, -0.02, 0.875), 0.01), ((s * 0.19, -0.03, 0.8), 0.01),
                                ((s * 0.175, 0.055, 0.735), 0.01), ((s * 0.12, 0.15, 0.62), 0.01)], "Soga", res=10),
      "bolson")

# ---------------------------------------------------------------- Yuyos (aparte, sin pesos)
hand = Vector(ARMS[L][4]) + Vector((0.006, -0.006, -0.042))
for i in range(7):
    ang = i / 7 * math.tau
    base = hand + Vector((0.006 * math.cos(ang), -0.01, 0.006 * math.sin(ang)))
    tip = base + Vector((0.025 * math.cos(ang), -0.13 - 0.02 * (i % 3), 0.035 + 0.02 * math.sin(ang)))
    G(cyl(f"Yuyo_tallo_{i}", base, tip, 0.0035, 0.0025, "Yuyos", verts=6), "yuyos")
    for k in range(3):
        p = base.lerp(tip, 0.45 + 0.25 * k)
        o = sphere(f"Yuyo_hoja_{i}_{k}", p + Vector((0.008 * math.cos(ang + k), 0, 0.008 * math.sin(ang + k))),
                   (0.012, 0.026, 0.004), "Yuyos", seg=8, subd=0, rot=(0, ang + k, 0))
        G(o, "yuyos")

curves_to_mesh()
print("piezas:", len([o for o in col.objects if o.type == 'MESH']))

# Cabeza un poco más grande, como en el dibujo (cabezón): se agranda alrededor del cuello.
HEAD_PARTS = ("Craneo", "Hocico", "Nariz", "Menton", "Boca", "Antifaz", "Frente", "Ojo", "Pupila", "Parpado",
              "Mejilla", "Fleco", "Oreja", "Banda", "Monoculo", "Aro")
from mathutils import Matrix
pivot = Vector((0, -0.02, 0.93))
head_m = Matrix.Translation(pivot) @ Matrix.Scale(1.12, 4) @ Matrix.Translation(-pivot)
for o in col.objects:
    if o.type == 'MESH' and o.name.startswith(HEAD_PARTS):
        o.matrix_world = head_m @ o.matrix_world

# Alto exacto sin orejas: 1,106 m (0,6 de Tali). Se escala todo desde los pies.
bpy.context.view_layer.update()
top = max((o.matrix_world @ v.co).z for o in col.objects if o.type == 'MESH' and o.name.startswith(("Craneo", "Banda"))
          for v in o.data.vertices)
root.scale = Vector((1, 1, 1)) * (1.106 / top)
print("alto sin orejas antes de escalar:", round(top, 3), "escala", round(1.106 / top, 3))
