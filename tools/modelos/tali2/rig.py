"""Esqueleto, pesos, animaciones y exportación del Tali nuevo. Sin abrir Blender:
blender -b --factory-startup -P rig.py -- <modelo.npz> <textura.png> <salida.glb> [copia.blend]"""
import bpy, sys, os, math
import numpy as np
from mathutils import Vector, Matrix, Quaternion

MODEL, TEX, OUT = sys.argv[sys.argv.index("--") + 1:][:3]
BLEND = sys.argv[-1] if sys.argv[-1].endswith(".blend") else ""
S = 0.0022          # metros por píxel del dibujo
FPS = 30
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
zz = lambda py: 940.0 - py

m = np.load(MODEL)
V, F, N, P, U = m["v"].astype(np.float64), m["f"], m["n"], m["part"], m["uv"]
L = m["lit"]
names = [str(s) for s in m["names"]]
kind = np.array([n.split(".")[0] for n in names])[P]
side_of = np.array([(n.split(".") + ["", ""])[1] for n in names])[P]

# ---------------------------------------------------------------- huesos (en píxeles)
TAIL = [(0, 5, zz(140)), (-9, 32, zz(180)), (-17, 60, zz(222)), (-22, 75, zz(262)), (-25, 86, zz(312)), (-8, 82, zz(390))]
SHO, ELB, WRI = (97, 22, zz(312)), (149, 30, zz(428)), (189, 8, zz(520))
DOWN = Vector((0.27, -0.10, -1.0)).normalized()
FWD = Vector((-0.18, -1.0, 0.05)); FWD = (FWD - DOWN * FWD.dot(DOWN)).normalized()
PALM = DOWN.cross(FWD).normalized()
if PALM.x > 0: PALM = -PALM
hp = lambda f, d, p: tuple(Vector(WRI) + FWD * f + DOWN * d + PALM * p)
HIP, KNEE, ANK, BALL, TOE = (36, 0, zz(530)), (56, -4, zz(690)), (84, 22, zz(868)), (100, -52, 14), (109, -92, 14)
WAIST_Z, HEM_Z = 455.0, 140.0
LEVELS = [WAIST_Z, 352.0, 248.0, HEM_Z]
# Pollera del saco: 9 cadenas alrededor. Ángulo 0 = atrás, crece hacia la izquierda de Tali.
CHAINS = [("FR", -2.62), ("SR", -2.0), ("R", -1.35), ("BR", -0.68), ("B", 0.0), ("BL", 0.68), ("L", 1.35), ("SL", 2.0), ("FL", 2.86)]


def skirt(ang, z):
    import json
    t = [455.0, 420, 395, 370, 345, 320, 295, 270, 245, 220, 195, 165, 110][::-1]
    w = [100.0, 118, 134, 147, 157, 168, 178, 189, 200, 211, 220, 228, 240][::-1]
    yf = [-92.0, -100, -105, -110, -116, -124, -128, -132, -137, -143, -147, -151, -156][::-1]
    yb = [62.0, 73, 82, 89, 96, 103, 110, 120, 130, 140, 148, 154, 162][::-1]
    a, b, c = np.interp(z, t, w), np.interp(z, t, yf), np.interp(z, t, yb)
    return (math.sin(ang) * a, (b + c) / 2 + math.cos(ang) * (c - b) / 2, z)


BONES = {"hips": (None, (0, 5, 415), (0, 5, 445)), "spine": ("hips", (0, 5, 447), (0, 3, 505)), "chest": ("spine", (0, 3, 505), (0, 0, 640)),
         "neck": ("chest", (0, -6, zz(262)), (0, -16, zz(208))), "head": ("neck", (0, -18, zz(204)), (0, -28, zz(100)))}
for i in range(5):
    BONES[f"tail{i + 1}"] = ("head" if i == 0 else f"tail{i}", TAIL[i], TAIL[i + 1])
for s, k in (("L", 1), ("R", -1)):
    f = lambda q: (q[0] * k, q[1], q[2])
    BONES[f"upper_arm.{s}"] = ("chest", f(SHO), f(ELB))
    BONES[f"forearm.{s}"] = (f"upper_arm.{s}", f(ELB), f(WRI))
    BONES[f"hand.{s}"] = (f"forearm.{s}", f(WRI), f(hp(0, 50, 0)))
    BONES[f"fingers1.{s}"] = (f"hand.{s}", f(hp(0, 53, 0)), f(hp(-1, 77, 5)))
    BONES[f"fingers2.{s}"] = (f"fingers1.{s}", f(hp(-1, 77, 5)), f(hp(-1, 102, 26)))
    BONES[f"thumb.{s}"] = (f"hand.{s}", f(hp(14, 17, 5)), f(hp(28, 60, 18)))
    BONES[f"lid.{s}"] = ("head", f((27.5, -81.5, zz(159))), f((27.5, -101.5, zz(159))))
    BONES[f"thigh.{s}"] = ("hips", f(HIP), f(KNEE))
    BONES[f"shin.{s}"] = (f"thigh.{s}", f(KNEE), f(ANK))
    BONES[f"foot.{s}"] = (f"shin.{s}", f(ANK), f(BALL))
    BONES[f"toe.{s}"] = (f"foot.{s}", f(BALL), f(TOE))
# "hips_" adelante: así la capa de arriba del juego no las toca (ver LOWER_BODY_BONES).
for nm, ang in CHAINS:
    for j in range(3):
        BONES[f"hips_coat_{nm}_{j + 1}"] = ("hips" if j == 0 else f"hips_coat_{nm}_{j}", skirt(ang, LEVELS[j]), skirt(ang, LEVELS[j + 1]))
BN = list(BONES); BI = {b: i for i, b in enumerate(BN)}

# ---------------------------------------------------------------- pesos
W = np.zeros((len(V), len(BN)))
st = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def put(mask, bone, w):
    W[mask, BI[bone]] += np.broadcast_to(w, mask.shape)[mask] if np.ndim(w) else w


def along(q, pts):
    """Posición sobre una línea quebrada: índice del tramo + fracción."""
    best, out = np.full(len(q), 1e9), np.zeros(len(q))
    for i, (a, b) in enumerate(zip(pts[:-1], pts[1:])):
        a, b = np.array(a, float), np.array(b, float)
        t = np.clip(((q - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
        d = np.linalg.norm(q - a - t[:, None] * (b - a), axis=1)
        k = d < best; best[k] = d[k]; out[k] = i + t[k]
    return out, best


x, y, z = V.T
ax = np.abs(x)


def torso(mask):
    a, b = st(425, 462, z), st(485, 540, z)
    put(mask, "hips", 1 - a); put(mask, "spine", a * (1 - b)); put(mask, "chest", a * b)


ang = np.arctan2(x / np.interp(z, [110, 245, 345, 455], [240, 200, 157, 100]), (y - np.interp(z, [110, 455], [3, -15])) / np.interp(z, [110, 245, 345, 455], [159, 133, 106, 77]))


def coat_weights(mask):
    """Pollera: mezcla entre las dos cadenas vecinas y entre niveles. Arriba del cinto, torso."""
    low = mask & (z < WAIST_Z + 22)
    torso(mask & ~low)
    a = np.array([c[1] for c in CHAINS])
    i = np.clip(np.searchsorted(a, ang) - 1, 0, len(a) - 2)
    t = np.clip((ang - a[i]) / (a[i + 1] - a[i]), 0, 1); t = t * t * (3 - 2 * t)
    free = 1 - st(WAIST_Z - 38, WAIST_Z + 18, z)
    put(low, "hips", 1 - free)
    l2, l3 = 1 - st(LEVELS[1] - 32, LEVELS[1] + 32, z), 1 - st(LEVELS[2] - 32, LEVELS[2] + 32, z)
    lev = [free * (1 - l2), free * l2 * (1 - l3), free * l2 * l3]
    for c, (nm, _) in enumerate(CHAINS):
        wc = np.where(i == c, 1 - t, np.where(i + 1 == c, t, 0))
        for j in range(3):
            put(low, f"hips_coat_{nm}_{j + 1}", wc * lev[j])


isin = lambda *k: np.isin(kind, k)
coat_weights(isin("coat", "strap_coat", "button", "pocket"))
torso(isin("belt_pants", "epaulet") | (isin("metal") & (z > 400)))
put(isin("belt_coat"), "hips", 1 - st(445, 470, z)); put(isin("belt_coat"), "spine", st(445, 470, z))
fur = isin("fur")
rim = fur & (np.hypot(np.abs(y - 18) / 37, (z - zz(316) + (ax - 100) * .42) / 49) < 1.28) & (ax > 72) & (z > 540)
coat_weights(fur & ~rim)
put(rim, "chest", 1 - .32 * st(80, 118, ax))
for s, k in (("L", 1), ("R", -1)): put(rim & (x * k > 0), f"upper_arm.{s}", .32 * st(80, 118, ax))
# Vincha del cuello con un poquito de cuello
col = fur & ~rim & (z > zz(262)) & (ax < 100); W[col] *= .8; put(col, "neck", .2)
# Cabeza, cuello y protuberancia
hd = kind == "head"
tp, td = along(V, TAIL)
# Cuello o protuberancia: gana la que está más cerca, medida en su propio grosor.
thick = np.interp(z, [550, 632, 661, 689, 718, 752, 807], [8, 21, 25, 29, 34, 38, 41])
neck_y, neck_r = np.interp(z, [640, 688, 715, 750], [-7, -12, -16, -18]), np.interp(z, [640, 668, 688, 715, 750], [80, 45, 30, 27, 26])
near_neck, near_tail = np.hypot(x, (y - neck_y) * 1.05) / neck_r, td / thick
under = 1 - st(728, 752, z)
on_tail = under * st(-.12, .12, near_neck - near_tail) + (1 - under) * st(-4, 34, y - np.interp(z, [740, 760, 850], [0, 2, 12]))
on_tail = np.maximum(on_tail, st(44, 54, y) * (1 - st(690, 712, z)))
nk = (1 - st(zz(236), zz(200), z)) * st(-66, -44, y) * (1 - on_tail)
low_chest = 1 - st(zz(275), zz(246), z)
put(hd, "chest", nk * low_chest); put(hd, "neck", nk * (1 - low_chest)); rest = (1 - nk)
put(hd, "head", rest * (1 - on_tail))
for i in range(5):
    c = np.clip(tp, 0, 4.999)
    f0 = np.where(np.floor(c) == i, 1.0, 0.0)
    fr = c - np.floor(c)
    up_, dn_ = st(.5, 1.0, fr) * .5, (1 - st(0, .5, fr)) * .5
    wi = f0 * (1 - up_ - dn_) + (np.floor(c) == i - 1) * up_ + (np.floor(c) == i + 1) * dn_
    put(hd, f"tail{i + 1}", rest * on_tail * wi)
    if i == 0: put(hd, "head", rest * on_tail * (np.floor(c) == 0) * dn_)
    if i == 4: put(hd, "tail5", rest * on_tail * (np.floor(c) == 4) * up_)
for s, k in (("L", 1), ("R", -1)):
    here = side_of == s
    q = V * [k, 1, 1]
    put((kind == "eye") & here, "head", 1.0); put((kind == "lid") & here, f"lid.{s}", 1.0)
    # Brazo
    ar = (np.isin(kind, ["arm", "wrap"])) & here
    c = lambda p0, p1, o: (q - np.array(o)) @ (np.array(p1, float) - np.array(p0, float)) / np.linalg.norm(np.array(p1, float) - np.array(p0, float))
    e = st(-15, 15, 0.5 * (c(SHO, ELB, ELB) + c(ELB, WRI, ELB)))
    w = st(-9, 11, c(ELB, WRI, WRI))
    d = q @ np.array(DOWN) - np.array(WRI) @ np.array(DOWN); pl = (q - np.array(WRI)) @ np.array(PALM); fw = (q - np.array(WRI)) @ np.array(FWD)
    f1, f2 = st(47, 60, d), st(70, 84, d + .35 * pl)
    pt = np.array([hp(12, 15, 4), hp(25, 33, 11), hp(29, 51, 16), hp(27, 65, 19)])
    _, dt = along(q, pt); _, df = along(q, np.array([hp(15.5, 45, 0), hp(16, 75, 3), hp(17, 100, 18)]))
    th = (1 - st(10, 14, dt)) * (dt < df) * st(16, 32, d) * (kind == "arm")
    f1, f2 = f1 * (1 - th), f2 * (1 - th)
    put(ar, f"upper_arm.{s}", 1 - e); put(ar, f"forearm.{s}", e * (1 - w)); h = e * w
    put(ar, f"hand.{s}", h * (1 - th) * (1 - f1)); put(ar, f"thumb.{s}", h * th)
    put(ar, f"fingers1.{s}", h * (1 - th) * f1 * (1 - f2)); put(ar, f"fingers2.{s}", h * (1 - th) * f1 * f2)
    put(np.isin(kind, ["cuff", "spikes"]) & here, f"forearm.{s}", 1.0)
    # Remera: mangas con el brazo
    sh = (kind == "shirt") & (x * k > 0)
    a = st(72, 112, ax + .35 * (zz(300) - z)) * (z > 520)
    before = W[sh].copy()
    torso(sh); W[sh] = before + (W[sh] - before) * (1 - a[sh])[:, None]; put(sh, f"upper_arm.{s}", a)
    # Piernas
    lg = (np.isin(kind, ["pants", "strap_leg", "strap_cuffs", "pad", "foot", "sole", "rope"]) | ((kind == "metal") & (z < 400))) & (x * k > 0)
    leg = (1 - st(355, 425, z)); mid = st(0, 14, ax) * .5 + .5
    kn = 1 - st(228, 272, z); an = 1 - st(58, 84, z)
    shoe = np.isin(kind, ["sole", "rope", "foot"])
    an = np.where(np.isin(kind, ["sole", "rope"]), 1.0, an)
    yaw = math.radians(13); v_ = -(q[:, 0] - 84) * math.sin(yaw) + (q[:, 1] - 22) * math.cos(yaw)
    te = 1 - st(-92, -68, v_)
    put(lg, "hips", 1 - leg); other = "R" if s == "L" else "L"
    put(lg, f"thigh.{s}", leg * (1 - kn) * mid); put(lg, f"thigh.{other}", leg * (1 - kn) * (1 - mid))
    put(lg, f"shin.{s}", leg * kn * (1 - an)); put(lg, f"foot.{s}", leg * kn * an * (1 - te)); put(lg, f"toe.{s}", leg * kn * an * te)
lost = W.sum(1) < 1e-4
print("sin peso:", lost.sum(), set(kind[lost]))
W[lost, BI["hips"]] = 1
order = np.argsort(-W, axis=1)[:, 4:]
np.put_along_axis(W, order, 0, axis=1)
W /= W.sum(1, keepdims=True)

# ---------------------------------------------------------------- malla y esqueleto
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = FPS
me = bpy.data.meshes.new("Tali_Cuerpo")
me.vertices.add(len(V)); me.vertices.foreach_set("co", (V * S).ravel())
me.loops.add(F.size); me.loops.foreach_set("vertex_index", F.ravel().astype(np.int32))
me.polygons.add(len(F)); me.polygons.foreach_set("loop_start", np.arange(0, F.size, 3))
me.update(calc_edges=True)
me.uv_layers.new(name="UVMap").data.foreach_set("uv", U[F.ravel()].ravel().astype(np.float32))
me.normals_split_custom_set_from_vertices(L.tolist())
mt = bpy.data.materials.new("Tali"); mt.use_nodes = True
bs = next(n for n in mt.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
bs.inputs["Roughness"].default_value = 0.85
ti = mt.node_tree.nodes.new("ShaderNodeTexImage"); ti.image = bpy.data.images.load(os.path.abspath(TEX)); ti.image.name = "tali"
mt.node_tree.links.new(ti.outputs["Color"], bs.inputs["Base Color"])
me.materials.append(mt)
body = bpy.data.objects.new("Tali_Cuerpo", me); scene.collection.objects.link(body)
ad = bpy.data.armatures.new("Tali_Esqueleto"); arm = bpy.data.objects.new("Tali_Esqueleto", ad); scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
for b, (par, h, t) in BONES.items():
    e = ad.edit_bones.new(b); e.head = Vector(h) * S; e.tail = Vector(t) * S
    if par: e.parent = ad.edit_bones[par]
bpy.ops.object.mode_set(mode="OBJECT")
for b in BN: body.vertex_groups.new(name=b)
for i, b in enumerate(BN):
    for v in np.where(W[:, i] > 1e-3)[0]:
        body.vertex_groups[i].add([int(v)], float(W[v, i]), "REPLACE")
body.parent = arm
body.modifiers.new("Esqueleto", "ARMATURE").object = arm
pb = arm.pose.bones
for b in pb: b.rotation_mode = "QUATERNION"
REST = {b.name: b.matrix_local.copy() for b in ad.bones}
RQ = {b: REST[b].to_quaternion() for b in REST}
REL = {b: (REST[BONES[b][0]].inverted() @ REST[b] if BONES[b][0] else REST[b].copy()) for b in BN}
for part in ("anims.py", "coat.py"):
    exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), part), encoding="utf-8").read())
make_all()
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=os.path.abspath(OUT), export_format="GLB", use_selection=True, export_animations=True, export_animation_mode="ACTIONS",
                          export_force_sampling=True, export_yup=True, export_image_format="AUTO", export_optimize_animation_size=True)
if BLEND:
    ti.image.pack(); bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(BLEND), compress=True)
print("LISTO", len(F), "triángulos", len(BN), "huesos")
