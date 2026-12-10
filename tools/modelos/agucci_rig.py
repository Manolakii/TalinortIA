import bpy, math
from mathutils import Vector
from mathutils.geometry import intersect_point_line
# Agucci: esqueleto, pesos y une las piezas en un solo cuerpo (2026-12-09). Basado en maestro_rig.py.
col = bpy.data.collections[COL]; root = bpy.data.objects[ROOT]
# Las curvas (correas) pasan a malla antes de pesar.
cs = [o for o in col.objects if o.type == 'CURVE']
if cs:
    bpy.ops.object.select_all(action='DESELECT')
    for o in cs: o.select_set(True)
    bpy.context.view_layer.objects.active = cs[0]
    bpy.ops.object.convert(target='MESH')
old = bpy.data.objects.get(RIG_NAME)
if old: bpy.data.objects.remove(old, do_unlink=True)
ad_ = bpy.data.armatures.get(RIG_NAME)
if ad_: bpy.data.armatures.remove(ad_)
arm = bpy.data.armatures.new(RIG_NAME)
rig = bpy.data.objects.new(RIG_NAME, arm); col.objects.link(rig)
bpy.ops.object.select_all(action='DESELECT'); bpy.context.view_layer.objects.active = rig; rig.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
B = {}
def bone(n, h, t, parent=None, connect=False):
    b = arm.edit_bones.new(n); b.head = h; b.tail = t; b.roll = 0
    if parent: b.parent = B[parent]; b.use_connect = connect
    B[n] = b
bone("hips", (0,0,0.93), (0,0,1.08))
bone("spine", (0,0,1.08), (0,0,1.26), "hips", True)
bone("chest", (0,0,1.26), (0,0,1.46), "spine", True)
bone("neck", (0,0,1.46), (0,-0.005,1.58), "chest", True)
bone("head", (0,-0.005,1.58), (0,-0.005,1.84), "neck", True)
# Capa: cuelga de la espalda (se mueve sola al correr).
bone("cape", (0,0.14,1.42), (0,0.24,0.55), "chest")
ARM = {"L": ((0.215,0.0,1.43), (0.30,0.0,1.17), (0.375,-0.01,0.95), (0.405,-0.02,0.83))}
ARM["R"] = tuple((-x, y, z) for x, y, z in ARM["L"])
for s_, L in ((1,"L"), (-1,"R")):
    sh, el, wr, tip = ARM[L]
    bone(f"upper_arm.{L}", sh, el, "chest")
    bone(f"forearm.{L}", el, wr, f"upper_arm.{L}", True)
    bone(f"hand.{L}", wr, tip, f"forearm.{L}", True)
    bone(f"thigh.{L}", (0.095*s_,0,0.93), (0.095*s_,-0.01,0.53), "hips")
    bone(f"shin.{L}", (0.095*s_,-0.01,0.53), (0.095*s_,0.0,0.10), f"thigh.{L}", True)
    bone(f"foot.{L}", (0.095*s_,0.0,0.10), (0.095*s_,-0.08,0.04), f"shin.{L}", True)
    bone(f"toe.{L}", (0.095*s_,-0.08,0.04), (0.095*s_,-0.16,0.03), f"foot.{L}", True)
bpy.ops.object.mode_set(mode='OBJECT')
rig.parent = root
SEG = {b.name: (rig.matrix_world @ b.head_local, rig.matrix_world @ b.tail_local) for b in arm.bones}
meshes = [o for o in col.objects if o.type == 'MESH']
for o in meshes:
    bpy.ops.object.select_all(action='DESELECT'); bpy.context.view_layer.objects.active = o; o.select_set(True)
    for md in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=md.name)
RULES = [
 ("Pie", ["foot.{S}", "toe.{S}"]), ("Canilla", ["shin.{S}", "thigh.{S}"]), ("Rodilla", ["shin.{S}", "thigh.{S}"]),
 ("Muslo", ["thigh.{S}", "hips"]), ("Tunica", ["hips", "thigh.L", "thigh.R"]),
 ("Tronco", ["hips", "spine", "chest"]), ("Faja", ["hips", "spine"]),
 ("Hombro", ["chest", "upper_arm.{S}"]), ("Brazo", ["upper_arm.{S}", "chest"]), ("Codo", ["upper_arm.{S}", "forearm.{S}"]),
 ("Antebrazo", ["forearm.{S}"]), ("Mano", ["hand.{S}", "forearm.{S}"]), ("Dedo", ["hand.{S}"]), ("Pulgar", ["hand.{S}"]),
 ("Cuello", ["chest", "neck"]), ("Bufanda", ["chest", "neck"]), ("Craneo", ["head"]), ("Mascara", ["head"]),
 ("Ojo", ["head"]), ("Ceja", ["head"]), ("Capucha", ["head", "neck"]), ("Capa", ["chest", "cape"]),
 ("Sombra_hombro", ["chest", "upper_arm.{S}"]), ("Sombra_brazo", ["upper_arm.{S}", "forearm.{S}", "hand.{S}"]), ("Sombra_garra", ["hand.{S}"]),
 ("Sombra_pierna", ["shin.{S}", "foot.{S}"]), ("Sombra_pie", ["foot.{S}", "toe.{S}"]), ("Sombra_lomo", ["chest"]),
 ("Pelo", ["head"]), ("Grieta", ["head"]),
]
def seg_dist(p, a, b):
    pt, t = intersect_point_line(p, a, b)
    t = min(max(t, 0.0), 1.0)
    return (p - (a + (b - a) * t)).length
missing = []
for o in meshes:
    o.vertex_groups.clear()
    rule = next((bones for pre, bones in RULES if o.name.startswith(pre)), None)
    if rule is None:
        missing.append(o.name); continue
    mw = o.matrix_world
    cx = sum(((mw @ v.co).x for v in o.data.vertices)) / max(len(o.data.vertices), 1)
    side = "L" if cx > 0 else "R"
    cands = [b.replace("{S}", side) for b in rule]
    groups = {b: o.vertex_groups.new(name=b) for b in cands}
    if len(cands) == 1:
        groups[cands[0]].add(range(len(o.data.vertices)), 1.0, 'REPLACE'); continue
    for v in o.data.vertices:
        p = mw @ v.co
        ds = sorted((seg_dist(p, *SEG[b]), b) for b in cands)[:2]
        w = [1.0 / (d**4 + 1e-6) for d, _ in ds]; tot = sum(w)
        for (d, b), wi in zip(ds, w):
            groups[b].add([v.index], wi / tot, 'REPLACE')
print("sin regla:", missing)
for o in bpy.context.scene.objects: o.select_set(False)   # también los de colecciones ocultas
for o in meshes: o.select_set(True)
body = next(o for o in meshes if o.name.startswith("Tronco"))
bpy.context.view_layer.objects.active = body
bpy.ops.object.join()
body.name = body.data.name = BODY_NAME
mw = body.matrix_world.copy(); body.parent = None; body.matrix_world = mw
bpy.ops.object.select_all(action='DESELECT'); body.select_set(True); bpy.context.view_layer.objects.active = body
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
body.parent = rig
md = body.modifiers.new("Esqueleto", 'ARMATURE'); md.object = rig
bpy.ops.object.mode_set(mode='WEIGHT_PAINT'); bpy.ops.object.vertex_group_normalize_all(lock_active=False); bpy.ops.object.mode_set(mode='OBJECT')
print(len(body.data.vertices), "vértices,", len(body.data.materials), "materiales, sin peso:", sum(1 for v in body.data.vertices if not v.groups))
