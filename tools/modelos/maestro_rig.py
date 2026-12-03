import bpy, math
from mathutils import Vector
from mathutils.geometry import intersect_point_line
col = bpy.data.collections["Maestro_prueba"]; root = bpy.data.objects["Maestro"]
old = bpy.data.objects.get("Maestro_Esqueleto")
if old: bpy.data.objects.remove(old, do_unlink=True)
ad_ = bpy.data.armatures.get("Maestro_Esqueleto")
if ad_: bpy.data.armatures.remove(ad_)
arm = bpy.data.armatures.new("Maestro_Esqueleto")
rig = bpy.data.objects.new("Maestro_Esqueleto", arm); col.objects.link(rig)
bpy.ops.object.select_all(action='DESELECT'); bpy.context.view_layer.objects.active = rig; rig.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
B = {}
def bone(n, h, t, parent=None, connect=False):
    b = arm.edit_bones.new(n); b.head = h; b.tail = t; b.roll = 0
    if parent: b.parent = B[parent]; b.use_connect = connect
    B[n] = b
bone("hips", (0,0,0.90), (0,0,1.06))
bone("spine", (0,0,1.06), (0,0,1.26), "hips", True)
bone("chest", (0,0,1.26), (0,0,1.48), "spine", True)
bone("neck", (0,0,1.48), (0,-0.03,1.60), "chest", True)
bone("head", (0,-0.03,1.60), (0,-0.05,1.86), "neck", True)
ARM = {"L": ((0.22,0.0,1.42), (0.33,-0.02,1.15), (0.37,-0.10,0.92), (0.38,-0.14,0.82)),
       "R": ((-0.22,0.0,1.42), (-0.32,-0.06,1.17), (-0.30,-0.24,1.02), (-0.29,-0.30,0.95))}
for s_, L in ((1,"L"), (-1,"R")):
    sh, el, wr, tip = ARM[L]
    bone(f"upper_arm.{L}", sh, el, "chest")
    bone(f"forearm.{L}", el, wr, f"upper_arm.{L}", True)
    bone(f"hand.{L}", wr, tip, f"forearm.{L}", True)
    bone(f"thigh.{L}", (0.12*s_,0,0.90), (0.12*s_,-0.01,0.52), "hips")
    bone(f"shin.{L}", (0.12*s_,-0.01,0.52), (0.12*s_,0.01,0.10), f"thigh.{L}", True)
    bone(f"foot.{L}", (0.12*s_,0.01,0.10), (0.12*s_,-0.08,0.04), f"shin.{L}", True)
    bone(f"toe.{L}", (0.12*s_,-0.08,0.04), (0.12*s_,-0.20,0.03), f"foot.{L}", True)
bpy.ops.object.mode_set(mode='OBJECT')
rig.parent = root
SEG = {b.name: (rig.matrix_world @ b.head_local, rig.matrix_world @ b.tail_local) for b in arm.bones}
meshes = [o for o in col.objects if o.type == 'MESH']
for o in meshes:
    bpy.ops.object.select_all(action='DESELECT'); bpy.context.view_layer.objects.active = o; o.select_set(True)
    for md in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=md.name)
RULES = [
 ("Pie", ["foot.{S}", "toe.{S}"]), ("Canilla", ["shin.{S}", "thigh.{S}"]), ("Muslo", ["thigh.{S}", "hips"]),
 ("Tunica", ["hips", "spine", "chest", "thigh.L", "thigh.R"]), ("Tronco_solapa", ["spine", "chest"]),
 ("Tronco", ["hips", "spine", "chest"]), ("Faja", ["hips", "spine"]),
 ("Hombro", ["chest", "upper_arm.{S}"]), ("Brazo", ["upper_arm.{S}", "chest"]), ("Codo", ["upper_arm.{S}", "forearm.{S}"]),
 ("Antebrazo", ["forearm.{S}"]), ("Mano", ["hand.{S}", "forearm.{S}"]), ("Dedo", ["hand.{S}"]), ("Pulgar", ["hand.{S}"]),
 ("Cuello", ["chest", "neck"]), ("Craneo", ["head"]), ("Nariz", ["head"]), ("Ojo", ["head"]), ("Ceja", ["head"]),
 ("Oreja", ["head"]), ("Barba", ["head"]), ("Bigote", ["head"]), ("Baston", ["hand.{S}"]),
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
body = next(o for o in meshes if o.name == "Tronco")
bpy.context.view_layer.objects.active = body
bpy.ops.object.join()
body.name = body.data.name = "Maestro_Cuerpo"
mw = body.matrix_world.copy(); body.parent = None; body.matrix_world = mw
bpy.ops.object.select_all(action='DESELECT'); body.select_set(True); bpy.context.view_layer.objects.active = body
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
body.parent = rig
md = body.modifiers.new("Esqueleto", 'ARMATURE'); md.object = rig
bpy.ops.object.mode_set(mode='WEIGHT_PAINT'); bpy.ops.object.vertex_group_normalize_all(lock_active=False); bpy.ops.object.mode_set(mode='OBJECT')
print(len(body.data.vertices), "vértices,", len(body.data.materials), "materiales, sin peso:", sum(1 for v in body.data.vertices if not v.groups))
