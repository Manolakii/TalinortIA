"""Esqueleto, pesos, animaciones y exportación de la Furia. Sin abrir Blender:
blender -b --factory-startup -P rig.py -- <modelo.npz> <huesos.npz> <textura.png> <salida.glb> [copia.blend]"""
import bpy, sys, os, math
import numpy as np
from mathutils import Vector, Matrix, Quaternion

MODEL, POINTS, TEX, OUT = sys.argv[sys.argv.index("--") + 1:][:4]
BLEND = sys.argv[-1] if sys.argv[-1].endswith(".blend") else ""
S = 2.0 / 851.0     # metros por píxel del dibujo: con los cuernos mide 2 m, como todos los personajes
FPS = 30
HERE = os.path.dirname(os.path.abspath(__file__)); TALI = os.path.join(HERE, "..", "tali2")
zz = lambda row: 917.0 - row
P = lambda x, sx, row: (float(x), sx - 455.0, 917.0 - row)

m, h = np.load(MODEL), np.load(POINTS)
V, F, U, L, PT = m["v"].astype(np.float64), m["f"], m["uv"], m["lit"], m["part"]
names = [str(s) for s in m["names"]]
kind = np.array([n.split(".")[0] for n in names])[PT]
side_of = np.array([(n.split(".") + ["", ""])[1] for n in names])[PT]

# ---------------------------------------------------------------- huesos (en píxeles)
SHO, ELB, WRI, HIP, KNEE, ANK, BALL = (tuple(h[k].tolist()) for k in ("SHOULDER", "ELBOW", "WRIST", "HIP", "KNEE", "ANKLE", "BALL"))
TOE = (134, -80, 22)
FING, TAIL = h["fing"], h["tail"][:, :3]
LEVELS = h["levels"].tolist(); CH_ANG = h["chain_ang"]
CHAINS = [(nm, float(a)) for nm, a in zip(("FR", "SR", "R", "BR", "B", "BL", "L", "SL", "FL"), CH_ANG)]


def skirt(ang, z):
    return tuple(h["chain"][int(np.argmin(np.abs(CH_ANG - ang)))][int(np.argmin(np.abs(np.array(LEVELS) - z)))])


NECK = [P(0, 412, 268), P(0, 372, 212), P(0, 334, 180), P(0, 205, 190)]
JAW = [P(0, 296, 194), P(0, 212, 242)]
BONES = {"hips": (None, P(0, 437, 474), P(0, 437, 444)), "spine": ("hips", P(0, 437, 442), P(0, 436, 370)), "chest": ("spine", P(0, 436, 370), P(0, 425, 262)),
         "neck": ("chest", NECK[1], NECK[2]), "head": ("neck", NECK[2], NECK[3]), "jaw": ("head", JAW[0], JAW[1])}
TAIL_N = 7
for i in range(TAIL_N): BONES[f"hips_tail_{i + 1}"] = ("hips" if i == 0 else f"hips_tail_{i}", tuple(TAIL[i]), tuple(TAIL[i + 1]))
knuckle = [tuple(FING[:4, j].mean(0)) for j in range(4)]
for s, k in (("L", 1), ("R", -1)):
    f = lambda q: (q[0] * k, q[1], q[2])
    BONES[f"upper_arm.{s}"] = ("chest", f(SHO), f(ELB)); BONES[f"forearm.{s}"] = (f"upper_arm.{s}", f(ELB), f(WRI)); BONES[f"hand.{s}"] = (f"forearm.{s}", f(WRI), f(knuckle[0]))
    BONES[f"fingers1.{s}"] = (f"hand.{s}", f(knuckle[0]), f(knuckle[1])); BONES[f"fingers2.{s}"] = (f"fingers1.{s}", f(knuckle[1]), f(knuckle[3])); BONES[f"thumb.{s}"] = (f"hand.{s}", f(FING[4, 0]), f(FING[4, 3]))
    BONES[f"thigh.{s}"] = ("hips", f(HIP), f(KNEE)); BONES[f"shin.{s}"] = (f"thigh.{s}", f(KNEE), f(ANK)); BONES[f"foot.{s}"] = (f"shin.{s}", f(ANK), f(BALL)); BONES[f"toe.{s}"] = (f"foot.{s}", f(BALL), f(TOE))
# "hips_" adelante: así la capa de arriba del juego no las toca (ver LOWER_BODY_BONES).
for nm, ang in CHAINS:
    for j in range(3): BONES[f"hips_coat_{nm}_{j + 1}"] = ("hips" if j == 0 else f"hips_coat_{nm}_{j}", skirt(ang, LEVELS[j]), skirt(ang, LEVELS[j + 1]))
BN = list(BONES); BI = {b: i for i, b in enumerate(BN)}

# ---------------------------------------------------------------- pesos
W = np.zeros((len(V), len(BN)))
st = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
isin = lambda *k: np.isin(kind, k)
x, y, z = V.T; ax = np.abs(x); sx, row = y + 455.0, 917.0 - z


def put(mask, bone, w):
    W[mask, BI[bone]] += np.broadcast_to(w, mask.shape)[mask] if np.ndim(w) else w


def along(q, pts):
    best, out = np.full(len(q), 1e9), np.zeros(len(q))
    for i, (a, b) in enumerate(zip(pts[:-1], pts[1:])):
        a, b = np.array(a, float), np.array(b, float)
        t = np.clip(((q - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1); d = np.linalg.norm(q - a - t[:, None] * (b - a), axis=1)
        k = d < best; best[k] = d[k]; out[k] = i + t[k]
    return out, best


def torso(mask, k=1.0):
    a, b = st(zz(462), zz(418), z), st(zz(405), zz(335), z)
    put(mask, "hips", (1 - a) * k); put(mask, "spine", a * (1 - b) * k); put(mask, "chest", a * b * k)


def skirt_weights(mask):
    low = mask & (z < LEVELS[0] + 16); torso(mask & ~low)
    i = np.clip(np.searchsorted(CH_ANG, h["ang"]) - 1, 0, 7)
    t = np.clip((h["ang"] - CH_ANG[i]) / (CH_ANG[i + 1] - CH_ANG[i]), 0, 1); t = t * t * (3 - 2 * t)
    free = 1 - st(LEVELS[0] - 26, LEVELS[0] + 14, z)
    a, b = st(zz(462), zz(418), z), 0
    put(low, "hips", (1 - free) * (1 - a)); put(low, "spine", (1 - free) * a)
    l2, l3 = 1 - st(LEVELS[1] - 18, LEVELS[1] + 18, z), 1 - st(LEVELS[2] - 18, LEVELS[2] + 18, z)
    for c, (nm, _) in enumerate(CHAINS):
        wc = np.where(i == c, 1 - t, np.where(i + 1 == c, t, 0))
        for j, lv in enumerate((free * (1 - l2), free * l2 * (1 - l3), free * l2 * l3)): put(low, f"hips_coat_{nm}_{j + 1}", wc * lv)


vest = isin("vest", "lapel")
cap = st(104, 168, ax) * st(zz(286), zz(236), z) * .55 * vest
skirt_weights(vest); W[vest] *= (1 - cap[vest])[:, None]
for s, k in (("L", 1), ("R", -1)): put(vest & (x * k > 0), f"upper_arm.{s}", cap)
collar = isin("lapel") & (row < 190) & (sx < 440); W[collar] *= .85; put(collar, "neck", .15)
torso(isin("trim", "shirt", "belt_vest", "plate", "belt_pants", "metal"))
# Cabeza, cogote y mandíbula
hd = kind == "head"
t, _ = along(V, NECK)
nh, nc = st(1.55, 2.2, t), 1 - st(.55, 1.35, t)
nc = np.maximum(nc, st(236, 286, row))
nh = nh * (1 - nc)
mid = np.interp(sx, [190, 227, 254, 272, 300], [221.5, 217, 203.5, 197, 194])
jw = st(-2.5, 2.5, row - mid) * (1 - st(284, 312, sx)) * (1 - st(256, 275, row)) * nh
put(hd, "chest", nc); put(hd, "head", nh - jw); put(hd, "jaw", jw); put(hd, "neck", np.maximum(1 - nc - nh, 0))
put(isin("horn", "eye", "tooth_up", "crest"), "head", 1.0); put(isin("tooth_low"), "jaw", 1.0)
# Cola
tl = isin("tail", "scute")
t, _ = along(V, TAIL); c = np.clip(t, 0, TAIL_N - .001); fl, fr = np.floor(c), c - np.floor(c)
for i in range(TAIL_N):
    up_, dn_ = st(.55, 1.0, fr) * .5, (1 - st(0, .45, fr)) * .5
    wi = (fl == i) * (1 - up_ - dn_) + (fl == i - 1) * up_ + (fl == i + 1) * dn_
    put(tl, f"hips_tail_{i + 1}", wi)
    if i == 0: put(tl, "hips", (fl == 0) * dn_)
    if i == TAIL_N - 1: put(tl, f"hips_tail_{TAIL_N}", (fl == i) * up_)
nrm = lambda a: np.array(a, float) / np.linalg.norm(a)
for s, k in (("L", 1), ("R", -1)):
    here = side_of == s; q = V * [k, 1, 1]
    c = lambda p0, p1, o: (q - np.array(o)) @ nrm(np.array(p1) - np.array(p0))
    ar = isin("arm", "wrap") & here; cl = isin("claw_hand") & here
    e = st(-20, 20, .5 * (c(SHO, ELB, ELB) + c(ELB, WRI, ELB))); w = st(-10, 14, c(ELB, WRI, WRI))
    r = q - np.array(WRI); d, pl = r @ h["DOWN"], r @ h["PALM"]
    _, dt = along(q, FING[4]); _, df = along(q, FING[:4].mean(0)); dfs = np.min([along(q, FING[i])[1] for i in range(4)], 0)
    th = np.where(cl, dt < dfs, (1 - st(12, 18, dt)) * (dt < dfs) * st(22, 40, d) * (kind == "arm"))
    f1, f2 = np.where(cl, 1.0, st(54, 70, d)) * (1 - th), np.where(cl, 1.0, st(82, 98, d + .3 * pl)) * (1 - th)
    e, w = np.where(cl, 1.0, e), np.where(cl, 1.0, w); a = ar | cl; hh = e * w
    put(a, f"upper_arm.{s}", 1 - e); put(a, f"forearm.{s}", e * (1 - w)); put(a, f"hand.{s}", hh * (1 - th) * (1 - f1)); put(a, f"thumb.{s}", hh * th)
    put(a, f"fingers1.{s}", hh * (1 - th) * f1 * (1 - f2)); put(a, f"fingers2.{s}", hh * (1 - th) * f1 * f2)
    put(isin("cuff", "spikes") & here, f"forearm.{s}", 1.0)
    lg = (isin("leg", "claw_foot") & here) | (isin("pants") & (x * k > 0))
    leg = 1 - st(zz(556), zz(490), z); md = np.where(isin("pants"), st(0, 20, ax) * .5 + .5, 1.0)
    kn = 1 - st(zz(718), zz(658), z)
    an = np.where(isin("pants"), 0.0, st(-16, 16, .5 * (c(KNEE, ANK, ANK) + c(ANK, BALL, ANK))))
    an = np.where(isin("claw_foot"), 1.0, an)
    yaw = math.radians(16); v_ = -(q[:, 0] - ANK[0]) * math.sin(yaw) + (q[:, 1] - ANK[1]) * math.cos(yaw)
    te = np.where(isin("claw_foot"), v_ < -60, 1 - st(-86, -58, v_)); other = "R" if s == "L" else "L"
    put(lg, "hips", 1 - leg); put(lg, f"thigh.{s}", leg * (1 - kn) * md); put(lg, f"thigh.{other}", leg * (1 - kn) * (1 - md))
    put(lg, f"shin.{s}", leg * kn * (1 - an)); put(lg, f"foot.{s}", leg * kn * an * (1 - te)); put(lg, f"toe.{s}", leg * kn * an * te)
lost = W.sum(1) < 1e-4
print("sin peso:", lost.sum(), set(kind[lost])); W[lost, BI["hips"]] = 1
np.put_along_axis(W, np.argsort(-W, axis=1)[:, 4:], 0, axis=1); W /= W.sum(1, keepdims=True)

# ---------------------------------------------------------------- malla y esqueleto
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene; scene.render.fps = FPS
me = bpy.data.meshes.new("Furia_Cuerpo")
me.vertices.add(len(V)); me.vertices.foreach_set("co", (V * S).ravel())
me.loops.add(F.size); me.loops.foreach_set("vertex_index", F.ravel().astype(np.int32))
me.polygons.add(len(F)); me.polygons.foreach_set("loop_start", np.arange(0, F.size, 3)); me.update(calc_edges=True)
me.uv_layers.new(name="UVMap").data.foreach_set("uv", U[F.ravel()].ravel().astype(np.float32))
me.normals_split_custom_set_from_vertices(L.tolist())
mt = bpy.data.materials.new("Furia"); mt.use_nodes = True
bs = next(n for n in mt.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); bs.inputs["Roughness"].default_value = .85
ti = mt.node_tree.nodes.new("ShaderNodeTexImage"); ti.image = bpy.data.images.load(os.path.abspath(TEX)); ti.image.name = "furia"
mt.node_tree.links.new(ti.outputs["Color"], bs.inputs["Base Color"]); me.materials.append(mt)
mesh_ob = bpy.data.objects.new("Furia_Cuerpo", me); scene.collection.objects.link(mesh_ob)
ad = bpy.data.armatures.new("Furia_Esqueleto"); arm = bpy.data.objects.new("Furia_Esqueleto", ad); scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
for b, (par, a, t) in BONES.items():
    e = ad.edit_bones.new(b); e.head = Vector(a) * S; e.tail = Vector(t) * S
    if par: e.parent = ad.edit_bones[par]
bpy.ops.object.mode_set(mode="OBJECT")
for i, b in enumerate(BN):
    g = mesh_ob.vertex_groups.new(name=b)
    for v in np.where(W[:, i] > 1e-3)[0]: g.add([int(v)], float(W[v, i]), "REPLACE")
mesh_ob.parent = arm; mesh_ob.modifiers.new("Esqueleto", "ARMATURE").object = arm
pb = arm.pose.bones
for b in pb: b.rotation_mode = "QUATERNION"
REST = {b.name: b.matrix_local.copy() for b in ad.bones}
RQ = {b: REST[b].to_quaternion() for b in REST}
REL = {b: (REST[BONES[b][0]].inverted() @ REST[b] if BONES[b][0] else REST[b].copy()) for b in BN}
# El sistema de poses y el del tapado son los del Tali normal; acá solo cambian las medidas y los movimientos.
LEG_R = ((.152, .132), (.122, .100))
for path in (os.path.join(TALI, "anims.py"), os.path.join(TALI, "coat.py"), os.path.join(HERE, "anims.py")):
    exec(open(path, encoding="utf-8").read())
make_all()
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=os.path.abspath(OUT), export_format="GLB", use_selection=True, export_animations=True, export_animation_mode="ACTIONS",
                          export_force_sampling=True, export_yup=True, export_image_format="AUTO", export_optimize_animation_size=True)
if BLEND: ti.image.pack(); bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(BLEND), compress=True)
print("LISTO", len(F), "triángulos", len(BN), "huesos")
