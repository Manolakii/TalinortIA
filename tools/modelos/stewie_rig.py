import bpy, math
from mathutils import Vector
from mathutils.geometry import intersect_point_line
col = bpy.data.collections["Stewie_prueba"]; root = bpy.data.objects["Stewie"]
old = bpy.data.objects.get("Stewie_Esqueleto")
if old: bpy.data.objects.remove(old, do_unlink=True)
if bpy.data.armatures.get("Stewie_Esqueleto"): bpy.data.armatures.remove(bpy.data.armatures["Stewie_Esqueleto"])
arm = bpy.data.armatures.new("Stewie_Esqueleto")
rig = bpy.data.objects.new("Stewie_Esqueleto", arm); col.objects.link(rig)
bpy.ops.object.select_all(action='DESELECT'); bpy.context.view_layer.objects.active = rig; rig.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
B = {}


def bone(n, h, t, parent=None, connect=False):
    b = arm.edit_bones.new(n); b.head = h; b.tail = t; b.roll = 0
    if parent: b.parent = B[parent]; b.use_connect = connect
    B[n] = b


bone("hips", (0, 0.05, 0.40), (0, 0.05, 0.75))
bone("neck", (0, -0.55, 0.55), (0, -0.85, 0.62), "hips")
bone("head", (0, -0.85, 0.62), (0, -1.30, 0.72), "neck", True)
bone("jaw", (0, -0.90, 0.55), (0, -1.28, 0.45), "neck")
bone("tail", (0, 0.80, 0.48), (0, 1.25, 0.25), "hips")
LEGS = {"FL": (0.42, -0.45), "FR": (-0.42, -0.45), "BL": (0.42, 0.55), "BR": (-0.42, 0.55)}
for n, (x, y) in LEGS.items():
    hip = Vector((x * 0.85, y, 0.50)); knee = Vector((x * 1.25, y - 0.05, 0.32)); foot = Vector((x * 1.3, y - 0.08, 0.06))
    bone(f"thigh.{n}", hip, knee, "hips")
    bone(f"shin.{n}", knee, foot, f"thigh.{n}", True)
    bone(f"foot.{n}", foot, foot + Vector((0, -0.22, 0)), f"shin.{n}", True)
bpy.ops.object.mode_set(mode='OBJECT')
rig.parent = root
SEG = {b.name: (rig.matrix_world @ b.head_local, rig.matrix_world @ b.tail_local) for b in arm.bones}
meshes = [o for o in col.objects if o.type == 'MESH']
for o in meshes:
    bpy.ops.object.select_all(action='DESELECT'); bpy.context.view_layer.objects.active = o; o.select_set(True)
    for md in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=md.name)


def bones_for(name):
    for leg in LEGS:
        if name.endswith(leg) or f"_{leg}" in name:
            if name.startswith("Muslo"): return [f"thigh.{leg}", "hips"]
            if name.startswith("Canilla"): return [f"shin.{leg}", f"thigh.{leg}"]
            if name.startswith("Pie"): return [f"foot.{leg}", f"shin.{leg}"]
    if name.startswith(("Caparazon", "Panza")): return ["hips"]
    if name.startswith("Cuello"): return ["neck", "hips", "head"]
    if name.startswith("Mandibula"): return ["jaw"]
    if name.startswith(("Craneo", "Ceja", "Ojo")): return ["head"]
    if name.startswith("Cola"): return ["tail", "hips"]
    return None


def seg_dist(p, a, b):
    pt, t = intersect_point_line(p, a, b)
    t = min(max(t, 0.0), 1.0)
    return (p - (a + (b - a) * t)).length


missing = []
for o in meshes:
    o.vertex_groups.clear()
    cands = bones_for(o.name)
    if cands is None:
        missing.append(o.name); continue
    groups = {b: o.vertex_groups.new(name=b) for b in cands}
    if len(cands) == 1:
        groups[cands[0]].add(range(len(o.data.vertices)), 1.0, 'REPLACE'); continue
    mw = o.matrix_world
    for v in o.data.vertices:
        p = mw @ v.co
        ds = sorted((seg_dist(p, *SEG[b]), b) for b in cands)[:2]
        w = [1.0 / (d ** 4 + 1e-6) for d, _ in ds]; tot = sum(w)
        for (d, b), wi in zip(ds, w):
            groups[b].add([v.index], wi / tot, 'REPLACE')
print("sin regla:", missing)
for o in bpy.context.scene.objects: o.select_set(False)
for o in meshes: o.select_set(True)
body = bpy.data.objects["Caparazon"]
bpy.context.view_layer.objects.active = body
bpy.ops.object.join()
body.name = body.data.name = "Stewie_Cuerpo"
mw = body.matrix_world.copy(); body.parent = None; body.matrix_world = mw
bpy.ops.object.select_all(action='DESELECT'); body.select_set(True); bpy.context.view_layer.objects.active = body
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
body.parent = rig
md = body.modifiers.new("Esqueleto", 'ARMATURE'); md.object = rig
bpy.ops.object.mode_set(mode='WEIGHT_PAINT'); bpy.ops.object.vertex_group_normalize_all(lock_active=False); bpy.ops.object.mode_set(mode='OBJECT')
print(len(body.data.vertices), "vértices, sin peso:", sum(1 for v in body.data.vertices if not v.groups))
