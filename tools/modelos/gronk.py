"""Gronk y Gronk Gigante (2026-12-30): bestia de cuatro patas con cuernos, colmillos y escamas.
Se corre entero, sin abrir Blender:
    blender -b --factory-startup -P tools/modelos/gronk.py -- salida.glb [gigante]
Arma el cuerpo, el esqueleto y las animaciones (con los nombres que usa EnemyModel) y exporta. El
gigante es el mismo, más ancho de hombros, con un cuerno roto y la sombra de los Aguccis en el lomo.
Mira hacia -Y (en Godot, +Z; EnemyModel lo da vuelta)."""
import bpy, bmesh, math, random, sys
from mathutils import Vector, Matrix, Euler

args = sys.argv[sys.argv.index("--") + 1:]
OUT, GIANT = args[0], "gigante" in args
random.seed(4)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
col = scene.collection

COLORS = {
    "Cuero": (0.30, 0.215, 0.145), "Panza": (0.46, 0.37, 0.27), "Escama": (0.155, 0.125, 0.105),
    "Hueso": (0.72, 0.64, 0.47), "Pezuna": (0.085, 0.07, 0.06), "Boca": (0.25, 0.07, 0.065),
    "Ojo": (0.95, 0.9, 0.7), "Sombra": (0.10, 0.045, 0.17), "SombraLuz": (0.42, 0.12, 0.75),
}
MATS = {}
for name, c in COLORS.items():
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Roughness"].default_value = 0.85
    if name in ("Ojo", "SombraLuz"):
        b.inputs["Emission Color"].default_value = (*c, 1)
        b.inputs["Emission Strength"].default_value = 1.0
    MATS[name] = m


def add(name, bm, mat, smooth=True):
    me = bpy.data.meshes.new(name); bm.normal_update(); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); col.objects.link(o)
    me.materials.append(MATS[mat])
    for p in me.polygons: p.use_smooth = smooth
    return o


def ball(bm, c, s, rot=(0, 0, 0), seg=20):
    m = Matrix.Translation(c) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((*s, 1))
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=seg // 2, radius=1, matrix=m)


def tube(bm, pts, seg=10, cap=True):
    """pts: [(punto, radio)]. Tubo que se afina."""
    rows = []
    for i, (p, r) in enumerate(pts):
        p = Vector(p)
        a, b = Vector(pts[max(i - 1, 0)][0]), Vector(pts[min(i + 1, len(pts) - 1)][0])
        d = (b - a).normalized(); s = d.cross(Vector((0.21, 0.13, 0.97))).normalized(); u = s.cross(d)
        rows.append([bm.verts.new(p + (s * math.cos(k / seg * math.tau) + u * math.sin(k / seg * math.tau)) * r) for k in range(seg)])
    for a, b in zip(rows, rows[1:]):
        for k in range(seg): bm.faces.new((a[k], a[(k + 1) % seg], b[(k + 1) % seg], b[k]))
    if cap:
        bm.faces.new(rows[0]); bm.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)


def curve(pts, n=7):
    """Pasa una curva suave por los puntos (Catmull-Rom), con su radio."""
    out = []
    P = [(Vector(p), r) for p, r in pts]
    for i in range(len(P) - 1):
        p0, p1, p2, p3 = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        for k in range(n if i < len(P) - 2 else n + 1):
            t = k / n
            q = 0.5 * ((2 * p1[0]) + (p2[0] - p0[0]) * t + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t * t
                       + (3 * p1[0] - p0[0] - 3 * p2[0] + p3[0]) * t ** 3)
            out.append((q, p1[1] + (p2[1] - p1[1]) * t))
    return out


W = 1.12 if GIANT else 1.0  # hombros
# --- Cuerpo de una sola pieza: bolas y tubos fundidos ---
bm = bmesh.new()
ball(bm, (0, -0.42, 1.22), (0.80 * W, 0.80, 0.72 * W))
ball(bm, (0, 0.18, 1.02), (0.70, 0.80, 0.58))
ball(bm, (0, 0.78, 0.98), (0.62, 0.58, 0.55))
ball(bm, (0, -1.05, 1.08), (0.50, 0.50, 0.48))
ball(bm, (0, -1.42, 0.98), (0.45, 0.46, 0.40))                      # cráneo
ball(bm, (0, -1.80, 0.82), (0.33, 0.38, 0.27), (0.25, 0, 0))         # hocico
ball(bm, (0, -2.04, 0.80), (0.26, 0.17, 0.19))                       # nariz
for s in (-1, 1):
    ball(bm, (s * 0.27, -1.62, 1.20), (0.17, 0.27, 0.10), (0.3, s * 0.35, 0))  # ceja
    ball(bm, (s * 0.60 * W, -0.50, 0.98), (0.34, 0.40, 0.46))         # paleta
    ball(bm, (s * 0.50, 0.80, 0.82), (0.31, 0.42, 0.42))              # anca
    tube(bm, [((s * 0.63 * W, -0.52, 0.95), 0.30), ((s * 0.68 * W, -0.56, 0.50), 0.215), ((s * 0.68 * W, -0.60, 0.05), 0.23)], 14)
    ball(bm, (s * 0.68 * W, -0.66, 0.13), (0.27, 0.32, 0.17))
    ball(bm, (s * 0.56, 0.84, 0.12), (0.25, 0.30, 0.16))
    tube(bm, [((s * 0.52, 0.82, 0.85), 0.28), ((s * 0.56, 0.98, 0.48), 0.19), ((s * 0.56, 0.90, 0.05), 0.2)], 14)
tube(bm, [((0, 1.2, 1.05), 0.27), ((0, 1.55, 0.92), 0.19), ((0, 1.92, 0.66), 0.11), ((0, 2.12, 0.55), 0.05)], 12)
body = add("Cuerpo", bm, "Cuero")
bpy.context.view_layer.objects.active = body; body.select_set(True)
for kind, props in [("REMESH", {"mode": "VOXEL", "voxel_size": 0.045}), ("SMOOTH", {"factor": 0.6, "iterations": 9}),
                    ("DECIMATE", {"ratio": 0.17})]:
    md = body.modifiers.new(kind, kind)
    for k, v in props.items(): setattr(md, k, v)
    bpy.ops.object.modifier_apply(modifier=kind)
for p in body.data.polygons: p.use_smooth = True
# Panza y garganta más claras; las pezuñas son la parte de abajo de las patas.
body.data.materials.append(MATS["Panza"]); body.data.materials.append(MATS["Pezuna"])
for p in body.data.polygons:
    c = p.center
    if c.z < 0.06: p.material_index = 2
    elif p.normal.z < -0.35 and c.z > 0.42 and abs(c.x) < 0.5: p.material_index = 1

parts = [body]  # (objeto, hueso o None)
BONE = {}


def piece(o, bone):
    parts.append(o); BONE[o.name] = bone
    return o


# --- Mandíbula, colmillos, cuernos y ojos ---
bm = bmesh.new(); ball(bm, (0, -1.72, 0.60), (0.29, 0.40, 0.13), (0.12, 0, 0), 14); piece(add("Mandibula", bm, "Cuero"), "jaw")
bm = bmesh.new(); ball(bm, (0, -1.74, 0.665), (0.25, 0.36, 0.085), (0.12, 0, 0), 12); piece(add("Boca", bm, "Boca"), "jaw")
for s in (-1, 1):
    bm = bmesh.new()
    tube(bm, curve([((s * 0.21, -1.93, 0.60), 0.075), ((s * 0.34, -2.07, 0.76), 0.062), ((s * 0.35, -2.06, 0.99), 0.012)], 4), 8)
    piece(add("Colmillo", bm, "Hueso"), "jaw")
    broken = GIANT and s == 1
    k = 1.2 if GIANT else 1.0
    path = [((s * 0.26, -1.36, 1.24), 0.165 * k), ((s * 0.62 * k, -1.34, 1.46), 0.145 * k), ((s * 0.92 * k, -1.62, 1.62), 0.105 * k),
            ((s * 0.84 * k, -2.05, 1.80), 0.055 * k), ((s * 0.66 * k, -2.22, 1.92), 0.01)]
    pts = curve(path, 5)
    if broken: pts = pts[:11]
    bm = bmesh.new(); tube(bm, pts, 10); piece(add("Cuerno", bm, "Hueso"), "head")
    # Anillos oscuros en la base.
    for i in (1, 3, 5):
        p, r = pts[i]; q = pts[i + 1][0]
        bm = bmesh.new(); tube(bm, [(p, r * 1.12), (p + (q - p) * 0.55, r * 1.1)], 10); piece(add("Anillo", bm, "Escama"), "head")
    bm = bmesh.new(); ball(bm, (s * 0.335, -1.66, 1.045), (0.055, 0.085, 0.06), (0, 0, s * 0.3), 10); piece(add("Ojo", bm, "Ojo"), "head")
    bm = bmesh.new(); ball(bm, (s * 0.10, -2.20, 0.85), (0.045, 0.03, 0.04), (0, 0, 0), 8); piece(add("Narina", bm, "Pezuna"), "head")
    bm = bmesh.new()  # orejas
    tube(bm, [((s * 0.38, -1.2, 1.2), 0.09), ((s * 0.62, -1.08, 1.16), 0.075), ((s * 0.78, -0.98, 1.05), 0.01)], 6)
    piece(add("Oreja", bm, "Cuero"), "head")
    # Uñas de adelante de cada pata.
    for x, y in ((0.68 * W, -0.90), (0.56, 0.60)):
        for dx in (-0.13, 0.0, 0.13):
            bm = bmesh.new(); ball(bm, (s * x + dx, y, 0.075), (0.072, 0.11, 0.075), (0, 0, 0), 8)
            piece(add("Una", bm, "Pezuna"), ("shin.F" if y < 0 else "shin.B") + ("L" if s > 0 else "R"))
bm = bmesh.new(); tube(bm, [((0, -1.92, 1.0), 0.10), ((0, -2.05, 1.17), 0.055), ((0, -2.12, 1.32), 0.008)], 8); piece(add("CuernoNariz", bm, "Hueso"), "head")


def scale_plate(at, normal, size, back, mat="Escama", bone="body"):
    """Escama: rombo grueso, levantado de atrás."""
    n = Vector(normal).normalized(); b = Vector(back); b = (b - n * b.dot(n)).normalized(); s = n.cross(b)
    w, l, h = size
    bm = bmesh.new(); at = Vector(at)
    v = [bm.verts.new(at + p) for p in (-b * l * 0.55 - n * h * 0.4, s * w * 0.5 + b * l * 0.05, b * l * 0.62 + n * h, -s * w * 0.5 + b * l * 0.05, n * h * 0.95 - b * l * 0.02, -n * h * 0.8 + b * l * 0.2)]
    for f in ((0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (1, 0, 5), (2, 1, 5), (3, 2, 5), (0, 3, 5)): bm.faces.new([v[i] for i in f])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return piece(add("Escama", bm, mat, False), bone)


# Escamas apoyadas sobre el cuerpo de verdad: se tira un rayo desde afuera.
def on_body(origin, target):
    o, t = Vector(origin), Vector(target)
    hit, p, n, _ = body.ray_cast(o, (t - o).normalized())
    return (p, n) if hit else (t, (o - t).normalized())


for i, y in enumerate([-1.16, -0.86, -0.52, -0.16, 0.2, 0.55, 0.88, 1.18]):
    p, n = on_body((0, y, 4), (0, y, 0))
    big = [0.30, 0.40, 0.48, 0.46, 0.40, 0.35, 0.29, 0.22][i] * (1.15 if GIANT else 1)
    scale_plate(p, n, (big * 0.95, big * 1.25, big * 0.62), (0, 1, 0.12))
for s in (-1, 1):
    for y, a, big in ((-0.72, 0.62, 0.30), (-0.34, 0.66, 0.33), (0.05, 0.62, 0.28), (0.42, 0.6, 0.25), (0.78, 0.6, 0.22),
                      (-0.55, 1.05, 0.27), (-0.18, 1.08, 0.24), (0.7, 1.05, 0.2)):
        c = Vector((0, y, 1.05)); d = Vector((s * math.sin(a), 0, math.cos(a)))
        p, n = on_body(c + d * 3, c)
        scale_plate(p, n, (big, big * 1.2, big * 0.26), (s * 0.25, 1, -0.2))
    p, n = on_body((s * 0.12, -1.5, 3), (s * 0.12, -1.5, 0)); scale_plate(p, n, (0.2, 0.3, 0.07), (0, 1, 0.1), bone="head")
for y, z in ((1.36, 0.95), (1.58, 0.77)):
    p, n = on_body((0, y, 3), (0, y, 0)); scale_plate(p, n, (0.17, 0.24, 0.14), (0, 1, -0.1), bone="tail")

if GIANT:
    # La sombra de los Aguccis lo maneja: púas en el lomo y grietas que brillan.
    for i in range(9):
        y = -0.9 + i * 0.24; s = -1 if i % 2 else 1
        p, n = on_body((s * 0.32, y, 4), (s * 0.24, y, 0.8))
        tip = p + (n + Vector((s * 0.2, 0.75, 0.3))).normalized() * random.uniform(0.38, 0.62)
        bm = bmesh.new(); tube(bm, [(p - n * 0.06, 0.085), (p.lerp(tip, 0.5) + n * 0.05, 0.05), (tip, 0.004)], 6)
        piece(add("Pua", bm, "Sombra"), "body")
    for s in (-1, 1):
        for y0, a0 in ((-0.8, 0.95), (-0.15, 1.0), (0.45, 0.95)):
            y, a, prev = y0, a0, None
            for k in range(5):
                c = Vector((0, y, 1.05)); d = Vector((s * math.sin(a), 0, math.cos(a)))
                p, n = on_body(c + d * 3, c); p = p + n * 0.012
                if prev:
                    bm = bmesh.new(); tube(bm, [(prev, 0.032 - k * 0.004), (p, 0.028 - k * 0.004)], 5); piece(add("Grieta", bm, "SombraLuz"), "body")
                prev = p; y += random.uniform(-0.05, 0.2); a += random.uniform(0.08, 0.2)

# --- Esqueleto ---
arm = bpy.data.armatures.new("Esqueleto"); rig = bpy.data.objects.new("Gronk", arm); col.objects.link(rig)
bpy.ops.object.select_all(action='DESELECT'); bpy.context.view_layer.objects.active = rig; rig.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
EB = {}


def bone(n, h, t, parent=None):
    b = arm.edit_bones.new(n); b.head = h; b.tail = t; b.roll = 0
    if parent: b.parent = EB[parent]
    EB[n] = b


bone("root", (0, 0, 0), (0, 0.4, 0))
bone("body", (0, 0.4, 0.95), (0, -0.6, 1.05), "root")
bone("head", (0, -1.02, 1.08), (0, -1.9, 0.9), "body")
bone("jaw", (0, -1.42, 0.72), (0, -2.0, 0.6), "head")
bone("tail", (0, 1.25, 1.02), (0, 2.1, 0.58), "body")
LEG = {"FL": (0.64 * W, -0.52, 0.95, -0.56), "FR": (-0.64 * W, -0.52, 0.95, -0.56), "BL": (0.52, 0.82, 0.85, 0.98), "BR": (-0.52, 0.82, 0.85, 0.98)}
for n, (x, y, z, ky) in LEG.items():
    bone("thigh." + n, (x, y, z), (x, ky, 0.5), "body")
    bone("shin." + n, (x, ky, 0.5), (x, ky - 0.05, 0.05), "thigh." + n)
bpy.ops.object.mode_set(mode='OBJECT')


def smooth(a, b, v):
    t = min(max((v - a) / (b - a), 0), 1); return t * t * (3 - 2 * t)


# --- Pesos: el cuerpo se reparte por zonas; lo demás va pegado a su hueso ---
G = {b.name: body.vertex_groups.new(name=b.name) for b in arm.bones}
for v in body.data.vertices:
    p = v.co; w = {}
    side = "L" if p.x > 0 else "R"
    front = p.y < 0.15
    leg = ("F" if front else "B") + side
    lx = abs(LEG[leg][0])
    near = smooth(0.52, 0.30, abs(abs(p.x) - lx)) * smooth(0.62, 0.38, abs(p.y - LEG[leg][1])) if p.z > 0.55 else 1.0
    k = smooth(1.12, 0.62, p.z) * near
    shin = smooth(0.62, 0.38, p.z)
    w["thigh." + leg] = k * (1 - shin); w["shin." + leg] = k * shin
    head = smooth(-0.92, -1.28, p.y) * (1 - k); tail = smooth(1.15, 1.5, p.y) * (1 - k)
    w["head"] = head; w["tail"] = tail; w["body"] = max(1 - k - head - tail, 0)
    for n, x in w.items():
        if x > 0.001: G[n].add([v.index], x, 'REPLACE')
for o in parts[1:]:
    o.vertex_groups.new(name=BONE[o.name]).add(range(len(o.data.vertices)), 1.0, 'REPLACE')
bpy.ops.object.select_all(action='DESELECT')
for o in parts: o.select_set(True)
bpy.context.view_layer.objects.active = body
bpy.ops.object.join()
body.parent = rig
md = body.modifiers.new("Esqueleto", 'ARMATURE'); md.object = rig

# --- Animaciones (24 por segundo) ---
scene.render.fps = 24
rig.animation_data_create()
for pb in rig.pose.bones: pb.rotation_mode = 'XYZ'
REST = {b.name: b.matrix_local.to_3x3() for b in arm.bones}


def key(frame, pose):
    """pose: {hueso: (giro en ejes del mundo en grados, corrimiento en metros)}. Lo que falta, en reposo."""
    for pb in rig.pose.bones:
        rot, off = pose.get(pb.name, ((0, 0, 0), (0, 0, 0)))
        R = REST[pb.name]
        m = R.inverted() @ Euler([math.radians(a) for a in rot]).to_matrix() @ R
        pb.rotation_euler = m.to_euler('XYZ'); pb.location = R.inverted() @ Vector(off)
        pb.keyframe_insert("rotation_euler", frame=frame); pb.keyframe_insert("location", frame=frame)


def action(name, keys):
    act = bpy.data.actions.new(name); act.use_fake_user = True
    rig.animation_data.action = act
    for f, p in keys: key(f, p)
    return act


O = (0, 0, 0)
legs = ("FL", "FR", "BL", "BR")
action("Idle", [(f, {"body": ((0, 0, 0), (0, 0, 0.025 * s)), "head": ((3 * s, 0, 2 * c), O), "jaw": ((-2 - 2 * s, 0, 0), O),
                     "tail": ((0, 0, 10 * c), O)}) for f, s, c in [(1, 0, 1), (13, 1, 0), (25, 0, -1), (37, -1, 0), (49, 0, 1)]])


def gait(n, swing, lift, phases, bob, pitch, head):
    out = []
    for i in range(n + 1):
        t = i / n; pose = {}
        for l in legs:
            a = (t + phases[l]) * math.tau
            pose["thigh." + l] = ((-swing * math.sin(a), 0, 0), O)
            pose["shin." + l] = ((-lift * max(math.cos(a), 0) * (1 if l[0] == "B" else -1) * (-1), 0, 0), O)
        b = math.sin(t * math.tau * (1 if pitch > 4 else 2))
        pose["body"] = ((pitch * b, 0, 1.5 * math.sin(t * math.tau)), (0, 0, bob * abs(math.sin(t * math.tau))))
        pose["head"] = ((head - pitch * 0.8 * b, 0, 0), O); pose["tail"] = ((8 * b, 0, 12 * math.sin(t * math.tau)), O)
        pose["jaw"] = ((-3, 0, 0), O)
        out.append((1 + i * 2, pose))
    return out


action("Walking_A", gait(12, 24, 34, {"FL": 0, "BR": 0.08, "FR": 0.5, "BL": 0.58}, 0.05, 1.5, 2))
action("Running_A", gait(7, 42, 55, {"FL": 0, "FR": 0.12, "BL": 0.5, "BR": 0.62}, 0.14, 7, 14))
action("Hit_A", [(1, {}), (3, {"body": ((4, 0, 5), (0, 0.10, -0.03)), "head": ((-14, 0, 12), O), "jaw": ((-14, 0, 0), O)}), (9, {})])
# Se levanta de adelante y cae con todo: el golpe llega al 55% (EnemyModel.play_attack).
up = {"body": ((-19, 0, 0), (0, 0.18, 0.26)), "head": ((-12, 0, 0), O), "jaw": ((-22, 0, 0), O), "tail": ((18, 0, 0), O),
      "thigh.FL": ((-38, 0, 0), O), "thigh.FR": ((-28, 0, 0), O), "shin.FL": ((58, 0, 0), O), "shin.FR": ((48, 0, 0), O),
      "thigh.BL": ((19, 0, 0), O), "thigh.BR": ((19, 0, 0), O)}
down = {"body": ((7, 0, 0), (0, -0.16, -0.14)), "head": ((26, 0, 0), O), "jaw": ((-8, 0, 0), O), "tail": ((-14, 0, 0), O),
        "thigh.FL": ((-12, 0, 0), O), "thigh.FR": ((-12, 0, 0), O), "shin.FL": ((14, 0, 0), O), "shin.FR": ((14, 0, 0), O),
        "thigh.BL": ((-7, 0, 0), O), "thigh.BR": ((-7, 0, 0), O)}
action("Attack", [(1, {}), (9, up), (12, up), (15, down), (18, down), (25, {})])
action("Death_A", [(1, {}), (5, {"body": ((-9, 0, 0), (0, 0, 0.1)), "head": ((-25, 0, 0), O), "jaw": ((-25, 0, 0), O)}),
                   (15, {"root": ((0, 62, 0), (0.25, 0, 0.42)), "head": ((12, 0, 10), O), "thigh.FL": ((-22, 0, 0), O), "thigh.BL": ((18, 0, 0), O)}),
                   (19, {"root": ((0, 84, 0), (0.35, 0, 0.62)), "head": ((16, 0, 14), O), "jaw": ((-16, 0, 0), O), "thigh.FL": ((-30, 0, 0), O), "thigh.BL": ((26, 0, 0), O),
                         "thigh.FR": ((-12, 0, 0), O), "tail": ((0, 0, 12), O)}),
                   (24, {"root": ((0, 82, 0), (0.35, 0, 0.60)), "head": ((18, 0, 16), O), "jaw": ((-12, 0, 0), O), "thigh.FL": ((-26, 0, 0), O), "thigh.BL": ((22, 0, 0), O),
                         "thigh.FR": ((-10, 0, 0), O), "tail": ((0, 0, 12), O)})])
rig.animation_data.action = bpy.data.actions["Idle"]
rig.location.y = 0.35  # el centro del cuerpo, sobre el centro del enemigo
bpy.ops.object.select_all(action='DESELECT'); rig.select_set(True); body.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_selection=True, export_animations=True,
                          export_animation_mode='ACTIONS', export_force_sampling=True, export_yup=True)
print("LISTO", OUT, len(body.data.polygons), "caras")
