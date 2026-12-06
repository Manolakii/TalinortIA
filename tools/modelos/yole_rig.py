# Yole Sajor: esqueleto, pesos y unión por grupo (2026-12-06). Se corre después de yole_body.py, en la misma
# escena. Mismos nombres de huesos que los otros personajes (hips, spine, chest, neck, head, upper_arm/forearm/
# hand, thigh/shin/foot/toe) más lo que pide el brief: ear.L/.R, tail_1..tail_6 y bag (el bolsón se bambolea).
# No lleva mandíbula: la boca está pintada sobre el hocico (el brief la deja opcional).
#
# Resultado: Yole_Esqueleto con Yole_Cuerpo, Yole_Chaleco, Yole_Bermuda, Yole_Cinturones, Yole_Guantelete,
# Yole_Banda, Yole_Aros y Yole_Bolson pesados; Yole_Yuyos queda aparte, sin pesos (va a la mano en Godot).
import bpy, math
from mathutils import Vector, Matrix
from mathutils.geometry import intersect_point_line

col = bpy.data.collections["Yole_prueba"]
root = bpy.data.objects["Yole"]
S = root.scale.x   # el modelo se armó a escala de diseño y se ajustó al alto con el root

# 1. Hornear: modificadores y transformaciones aplicados, sin padre (todo en metros reales).
dg = bpy.context.evaluated_depsgraph_get()
parts = [o for o in col.objects if o.type == 'MESH']
for o in parts:
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    me.transform(o.matrix_world)
    old = o.data
    o.modifiers.clear()
    o.data = me
    o.parent = None
    o.matrix_world = Matrix.Identity(4)
    if old.users == 0:
        bpy.data.meshes.remove(old)
    for p in me.polygons:
        p.use_smooth = True

# 2. Esqueleto (posiciones de diseño; se escalan con S).
for name in ("Yole_Esqueleto",):
    if bpy.data.objects.get(name):
        bpy.data.objects.remove(bpy.data.objects[name], do_unlink=True)
    if bpy.data.armatures.get(name):
        bpy.data.armatures.remove(bpy.data.armatures[name])
arm = bpy.data.armatures.new("Yole_Esqueleto")
rig = bpy.data.objects.new("Yole_Esqueleto", arm)
col.objects.link(rig)
bpy.ops.object.select_all(action='DESELECT')
bpy.context.view_layer.objects.active = rig
rig.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
B = {}


def head_scaled(p):
    """Las piezas de la cabeza se agrandaron 1,12 alrededor del cuello (yole_body.py)."""
    pivot = Vector((0, -0.02, 0.93))
    return pivot + (Vector(p) - pivot) * 1.12


def bone(n, h, t, parent=None, connect=False):
    b = arm.edit_bones.new(n)
    b.head = Vector(h) * S
    b.tail = Vector(t) * S
    b.roll = 0
    if parent:
        b.parent = B[parent]
        b.use_connect = connect
    B[n] = b


bone("hips", (0, 0, 0.47), (0, 0, 0.56))
bone("spine", (0, 0, 0.56), (0, 0, 0.68), "hips", True)
bone("chest", (0, 0, 0.68), (0, 0, 0.85), "spine", True)
bone("neck", (0, 0, 0.85), (0, -0.01, 0.93), "chest", True)
bone("head", (0, -0.01, 0.93), (0, -0.01, 1.08), "neck", True)
ARMS = {"L": [(0.15, 0.0, 0.85), (0.246, 0.008, 0.652), (0.278, -0.008, 0.5), (0.29, -0.02, 0.4)],
        "R": [(-0.15, 0.0, 0.85), (-0.245, 0.008, 0.65), (-0.284, -0.008, 0.485), (-0.296, -0.02, 0.39)]}
for side, sx in (("L", 1), ("R", -1)):
    sh, el, wr, tip = ARMS[side]
    bone(f"upper_arm.{side}", sh, el, "chest")
    bone(f"forearm.{side}", el, wr, f"upper_arm.{side}", True)
    bone(f"hand.{side}", wr, tip, f"forearm.{side}", True)
    bone(f"thigh.{side}", (sx * 0.082, 0, 0.47), (sx * 0.1, 0.005, 0.2), "hips")
    bone(f"shin.{side}", (sx * 0.1, 0.005, 0.2), (sx * 0.106, 0.015, 0.055), f"thigh.{side}", True)
    bone(f"foot.{side}", (sx * 0.106, 0.015, 0.055), (sx * 0.11, -0.08, 0.025), f"shin.{side}", True)
    bone(f"toe.{side}", (sx * 0.11, -0.08, 0.025), (sx * 0.11, -0.15, 0.02), f"foot.{side}", True)
    bone(f"ear.{side}", head_scaled((sx * 0.066, 0.015, 1.065)), head_scaled((sx * 0.115, 0.022, 1.16)), "head")
# Cola: 6 huesos por la curva de la cola.
TAIL = [(0.0, 0.085, 0.47), (0.02, 0.2, 0.39), (0.08, 0.27, 0.26), (0.21, 0.23, 0.14), (0.36, 0.12, 0.14),
        (0.46, 0.02, 0.28)]


def catmull(pts, n):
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


curve = catmull(TAIL, 20)
lengths = [0.0]
for i in range(1, len(curve)):
    lengths.append(lengths[-1] + (curve[i] - curve[i - 1]).length)
marks = []
for k in range(7):
    target = lengths[-1] * k / 6
    i = next(j for j in range(len(lengths)) if lengths[j] >= target - 1e-9)
    marks.append(curve[i])
for k in range(6):
    bone(f"tail_{k + 1}", marks[k], marks[k + 1], "hips" if k == 0 else f"tail_{k}", k > 0)
bone("bag", (0, 0.17, 0.86), (0, 0.21, 0.6), "chest")
bpy.ops.object.mode_set(mode='OBJECT')
SEG = {b.name: (b.head_local.copy(), b.tail_local.copy()) for b in arm.bones}

# 3. Pesos: cada pieza se reparte entre los huesos que le tocan (los dos más cercanos).
TAIL_BONES = [f"tail_{k}" for k in range(1, 7)]
RULES = [
    ("Torso", ["hips", "spine", "chest", "neck"]), ("Pecho", ["chest"]), ("Hombro", ["chest", "upper_arm.{S}"]),
    (("Craneo", "Hocico", "Nariz", "Menton", "Boca", "Antifaz", "Frente", "Ojo", "Pupila", "Parpado", "Mejilla",
      "Fleco"), ["head"]),
    ("Oreja", ["ear.{S}"]), ("Brazo", ["upper_arm.{S}", "forearm.{S}", "chest"]),
    (("Mano", "Uña", "Pulgar"), ["hand.{S}"]), ("Dedo_pie", ["toe.{S}"]), ("Dedo", ["hand.{S}"]),
    ("Pierna", ["thigh.{S}", "shin.{S}", "hips"]), (("Pata", "Talon"), ["foot.{S}", "toe.{S}"]),
    ("Garra", ["toe.{S}"]), ("Cola", ["hips"] + TAIL_BONES),
    (("Chaleco", "Vivo", "Bolsillo_pecho", "Ranura"), ["spine", "chest", "neck"]),
    ("Bermuda_cadera", ["hips", "spine"]), ("Bermuda_pierna", ["thigh.{S}", "hips"]),
    (("Bolsillo_cargo", "Tapa_cargo"), ["thigh.{S}"]),
    (("Cinturon", "Hebilla", "Pasador", "Correa", "Eslabon"), ["hips"]),
    ("Guantelete_mano", ["hand.R"]), ("Guantelete", ["forearm.R"]),
    (("Banda", "Monoculo"), ["head"]), ("Aro", ["ear.L"]),
    ("Soga_hombro", ["bag", "chest"]), (("Bolson", "Costura", "Puntada", "Soga"), ["bag"]),
]


def seg_dist(p, a, b):
    pt, t = intersect_point_line(p, a, b)
    t = min(max(t, 0.0), 1.0)
    return (p - (a + (b - a) * t)).length


missing = []
for o in parts:
    o.vertex_groups.clear()
    if o.get("grupo") == "yuyos":
        continue
    rule = next((bones for pre, bones in RULES if o.name.startswith(pre)), None)
    if rule is None:
        missing.append(o.name)
        continue
    cx = sum(v.co.x for v in o.data.vertices) / max(len(o.data.vertices), 1)
    side = "L" if cx > 0 else "R"
    cands = [b.replace("{S}", side) for b in rule]
    groups = {b: o.vertex_groups.new(name=b) for b in cands}
    if len(cands) == 1:
        groups[cands[0]].add(range(len(o.data.vertices)), 1.0, 'REPLACE')
        continue
    for v in o.data.vertices:
        ds = sorted((seg_dist(v.co, *SEG[b]), b) for b in cands)[:2]
        w = [1.0 / (d ** 4 + 1e-7) for d, _ in ds]
        tot = sum(w)
        for (d, b), wi in zip(ds, w):
            groups[b].add([v.index], wi / tot, 'REPLACE')
print("sin regla:", missing)

# 4. Unir por grupo y engancharlos al esqueleto.
NAMES = {"cuerpo": "Yole_Cuerpo", "chaleco": "Yole_Chaleco", "bermuda": "Yole_Bermuda",
         "cinturones": "Yole_Cinturones", "guantelete": "Yole_Guantelete", "banda": "Yole_Banda",
         "aros": "Yole_Aros", "bolson": "Yole_Bolson", "yuyos": "Yole_Yuyos"}
DECIMATE = {"cuerpo": 0.36, "bolson": 0.4, "cinturones": 0.45, "chaleco": 0.55, "banda": 0.55}
by_group = {g: [o for o in parts if o.get("grupo") == g] for g in NAMES}
for grupo, final in NAMES.items():
    objs = by_group[grupo]
    if not objs:
        continue
    for o in bpy.context.scene.objects:
        o.select_set(False)
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = o.data.name = final
    # Misma densidad que los otros personajes (40.000 a 57.000 triángulos): se simplifica la malla
    # (los pesos se mantienen).
    if grupo in DECIMATE:
        dm = o.modifiers.new("Simplificar", 'DECIMATE')
        dm.ratio = DECIMATE[grupo]
        with bpy.context.temp_override(object=o, active_object=o, selected_objects=[o]):
            bpy.ops.object.modifier_apply(modifier=dm.name)
    if grupo == "yuyos":
        o.parent = root
        continue
    o.parent = rig
    md = o.modifiers.new("Esqueleto", 'ARMATURE')
    md.object = rig
    unweighted = sum(1 for v in o.data.vertices if not v.groups)
    print(final, len(o.data.vertices), "vértices,", len(o.data.materials), "materiales, sin peso:", unweighted)
root.scale = (1, 1, 1)
rig.parent = root
print("huesos:", len(arm.bones))
