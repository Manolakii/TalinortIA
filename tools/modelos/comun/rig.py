"""Esqueleto, pesos y exportación: la parte que comparten los personajes (la corre el rig.py de cada uno adentro de Blender).
Antes de incluirla hay que definir S (metros por píxel) y TITLE. Argumentos: <modelo.npz> <huesos.npz> <textura.png> <salida.glb> [copia.blend]"""
import bpy, sys, os, math
import numpy as np
from mathutils import Vector, Matrix, Quaternion

MODEL, POINTS, TEX, OUT = sys.argv[sys.argv.index("--") + 1:][:4]
BLEND = sys.argv[-1] if sys.argv[-1].endswith(".blend") else ""
FPS = 30
zz = lambda row: 960.0 - row
P = lambda x, col, row: (float(x), col - 512.0, 960.0 - row)
m, h = np.load(MODEL), np.load(POINTS)
V, F, U, L, PT = m["v"].astype(np.float64), m["f"], m["uv"], m["lit"], m["part"]
names = [str(s) for s in m["names"]]
kind = np.array([n.split(".")[0] for n in names])[PT]
side_of = np.array([(n.split(".") + ["", ""])[1] for n in names])[PT]
x, y, z = V.T; ax = np.abs(x); col, row = y + 512.0, 960.0 - z
st = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))
isin = lambda *k: np.isin(kind, k)
nrm = lambda a: np.array(a, float) / np.linalg.norm(a)
BONES, W, BN, BI = {}, None, [], {}


def start_weights():
    global W
    BN[:] = list(BONES); BI.clear(); BI.update({b: i for i, b in enumerate(BN)}); W = np.zeros((len(V), len(BN)))


def put(mask, bone, w):
    W[mask, BI[bone]] += np.broadcast_to(w, mask.shape)[mask] if np.ndim(w) else w


def along(q, pts):
    """Cuánto avanzó cada punto sobre una línea quebrada (0, 1, 2... en cada vértice) y a qué distancia está."""
    best, out = np.full(len(q), 1e9), np.zeros(len(q))
    for i, (a, b) in enumerate(zip(pts[:-1], pts[1:])):
        a, b = np.array(a, float), np.array(b, float)
        t = np.clip(((q - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1); d = np.linalg.norm(q - a - t[:, None] * (b - a), axis=1)
        k = d < best; best[k] = d[k]; out[k] = i + t[k]
    return out, best


def down_chain(mask, prefix, pts, parent=None, share=None, blend=.5):
    """Reparte una pieza larga (cola, tira, mechón) entre los huesos de su cadena."""
    n = len(pts) - 1; t, _ = along(V, pts); c = np.clip(t, 0, n - .001); fl, fr = np.floor(c), c - np.floor(c); k = 1.0 if share is None else share
    for i in range(n):
        up_, dn_ = st(1 - blend * .9, 1.0, fr) * .5, (1 - st(0, blend * .9, fr)) * .5
        wi = (fl == i) * (1 - up_ - dn_) + (fl == i - 1) * up_ + (fl == i + 1) * dn_
        if i == n - 1: wi = wi + (fl == i) * up_
        put(mask, f"{prefix}_{i + 1}", wi * k)
        if i == 0: put(mask, parent if parent else f"{prefix}_1", (fl == 0) * dn_ * k)


def carry(o):
    """Arma que va adentro del mismo .glb, pegada entera a un hueso. o: name, model, tex, bone, at (el mango, en píxeles),
    unit (metros por unidad del arma), hide (material -> piezas que maneja el juego por su nombre)."""
    m_ = np.load(o["model"]); v = (m_["v"].astype(float) - [0, 0, 480]) * o["unit"] + np.array(o["at"]) * S; f, uv, pt = m_["f"], m_["uv"], m_["part"]; nm_ = [str(s) for s in m_["names"]]
    me = bpy.data.meshes.new(o["name"]); me.vertices.add(len(v)); me.vertices.foreach_set("co", v.ravel()); me.loops.add(f.size); me.loops.foreach_set("vertex_index", f.ravel().astype(np.int32)); me.polygons.add(len(f)); me.polygons.foreach_set("loop_start", np.arange(0, f.size, 3)); me.update(calc_edges=True)
    me.uv_layers.new(name="UVMap").data.foreach_set("uv", uv[f.ravel()].ravel().astype(np.float32)); me.normals_split_custom_set_from_vertices(m_["lit"].tolist()); img = bpy.data.images.load(os.path.abspath(o["tex"])); img.name = o["name"].lower(); slot_ = np.zeros(len(f), np.int32)
    for i, (nm, parts_) in enumerate([(o["name"], ())] + list(o.get("hide", {}).items())):
        mt = bpy.data.materials.new(nm); mt.use_nodes = True; bs = next(n for n in mt.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); bs.inputs["Roughness"].default_value = .7; me.materials.append(mt)
        if i == 0: ti = mt.node_tree.nodes.new("ShaderNodeTexImage"); ti.image = img; mt.node_tree.links.new(ti.outputs["Color"], bs.inputs["Base Color"])
        else: bs.inputs["Base Color"].default_value = (.4, .75, 1, 1); slot_[np.isin(pt[f[:, 0]], [nm_.index(k) for k in parts_])] = i
    me.polygons.foreach_set("material_index", slot_); ob = bpy.data.objects.new(o["name"], me); scene.collection.objects.link(ob); ob.vertex_groups.new(name=o["bone"]).add(list(range(len(v))), 1.0, "REPLACE"); ob.parent = arm; ob.modifiers.new("Esqueleto", "ARMATURE").object = arm; print("arma", len(f), "triángulos"); return img


def finish(glow=(), scripts=(), rough=.85, energy=1.2, weapon=None, poses=True, glow_name=""):
    """Malla, materiales, esqueleto, animaciones y exportación. glow: piezas que van en un material aparte, que brilla."""
    global arm, ad, pb, REST, RQ, REL, scene
    lost = W.sum(1) < 1e-4; print("sin peso:", lost.sum(), set(kind[lost])); W[lost, BI.get("hips", 0)] = 1
    np.put_along_axis(W, np.argsort(-W, axis=1)[:, 4:], 0, axis=1); W[:] = W / W.sum(1, keepdims=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene; scene.render.fps = FPS
    me = bpy.data.meshes.new(f"{TITLE}_Cuerpo"); me.vertices.add(len(V)); me.vertices.foreach_set("co", (V * S).ravel())
    me.loops.add(F.size); me.loops.foreach_set("vertex_index", F.ravel().astype(np.int32)); me.polygons.add(len(F)); me.polygons.foreach_set("loop_start", np.arange(0, F.size, 3)); me.update(calc_edges=True)
    me.uv_layers.new(name="UVMap").data.foreach_set("uv", U[F.ravel()].ravel().astype(np.float32)); me.normals_split_custom_set_from_vertices(L.tolist())
    image = bpy.data.images.load(os.path.abspath(TEX)); image.name = TITLE.lower()
    for nm, shine in [(TITLE, 0.0)] + ([(glow_name or f"{TITLE}_Brillo", energy)] if glow else []):
        mt = bpy.data.materials.new(nm); mt.use_nodes = True; bs = next(n for n in mt.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); bs.inputs["Roughness"].default_value = rough
        ti = mt.node_tree.nodes.new("ShaderNodeTexImage"); ti.image = image; mt.node_tree.links.new(ti.outputs["Color"], bs.inputs["Base Color"])
        if shine: mt.node_tree.links.new(ti.outputs["Color"], bs.inputs["Emission Color"]); bs.inputs["Emission Strength"].default_value = shine
        me.materials.append(mt)
    if glow: me.polygons.foreach_set("material_index", np.isin(kind[F[:, 0]], glow).astype(np.int32))
    mesh_ob = bpy.data.objects.new(f"{TITLE}_Cuerpo", me); scene.collection.objects.link(mesh_ob)
    ad = bpy.data.armatures.new(f"{TITLE}_Esqueleto"); arm = bpy.data.objects.new(f"{TITLE}_Esqueleto", ad); scene.collection.objects.link(arm); bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for b, (par, a, t) in BONES.items():
        e = ad.edit_bones.new(b); e.head = Vector(a) * S; e.tail = Vector(t) * S
        if par: e.parent = ad.edit_bones[par]
    bpy.ops.object.mode_set(mode="OBJECT")
    for i, b in enumerate(BN):
        g = mesh_ob.vertex_groups.new(name=b); w = np.round(W[:, i], 2)
        for value in np.unique(w[w > 0]): g.add(np.where(w == value)[0].tolist(), float(value), "REPLACE")
    mesh_ob.parent = arm; mesh_ob.modifiers.new("Esqueleto", "ARMATURE").object = arm; extra = carry(weapon) if weapon else None
    pb = arm.pose.bones
    for b in pb: b.rotation_mode = "QUATERNION"
    REST = {b.name: b.matrix_local.copy() for b in ad.bones}; RQ = {b: REST[b].to_quaternion() for b in REST}
    REL = {b: (REST[BONES[b][0]].inverted() @ REST[b] if BONES[b][0] else REST[b].copy()) for b in BN}
    for path in ((os.path.join(COMUN, "pose.py"),) if poses else ()) + tuple(scripts): exec(compile(open(path, encoding="utf-8").read(), path, "exec"), globals())
    make_all()
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(OUT), export_format="GLB", use_selection=True, export_animations=True, export_animation_mode="ACTIONS",
                              export_force_sampling=True, export_yup=True, export_image_format="AUTO", export_optimize_animation_size=True)
    if BLEND and extra: extra.pack()
    if BLEND: image.pack(); bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(BLEND), compress=True)
    print("LISTO", len(F), "triángulos", len(BN), "huesos")
