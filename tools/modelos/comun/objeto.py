"""Exporta un objeto sin esqueleto (arma, torreta suelta) con sus nudos separados:
blender -b --factory-startup -P objeto.py -- <personaje> <modelo.npz> <textura.png> <salida.glb> <metros por unidad> [copia.blend]
En piezas.py, NODES dice qué piezas lleva cada nudo y GLOW cuáles brillan. El origen es (0, 0, 480);
OFFSET corre el de cada nudo hacia el costado, si en el taller van una pieza al lado de la otra."""
import bpy, sys, os
import numpy as np
from mathutils import Vector
WHO, MODEL, TEX, OUT, UNIT = sys.argv[sys.argv.index("--") + 1:][:5]; S = float(UNIT); HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, "..", WHO)]
src = open(os.path.join(HERE, "..", WHO, "piezas.py"), encoding="utf-8").read(); ns = {}; exec(src[src.index("GLOW ="):], ns); NODES, GLOW, OFFSET = ns["NODES"], ns["GLOW"], ns.get("OFFSET", {})
m = np.load(MODEL); V, F, U, L, PT = m["v"].astype(float) - [0, 0, 480], m["f"], m["uv"], m["lit"], m["part"]; names = [str(s) for s in m["names"]]
bpy.ops.wm.read_factory_settings(use_empty=True); scene = bpy.context.scene; image = bpy.data.images.load(os.path.abspath(TEX)); image.name = WHO; mats = []
for nm, shine in ((WHO, 0), (WHO + "_brillo", 1.2)):
    mt = bpy.data.materials.new(nm); mt.use_nodes = True; bs = next(n for n in mt.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); bs.inputs["Roughness"].default_value = .7; ti = mt.node_tree.nodes.new("ShaderNodeTexImage"); ti.image = image
    mt.node_tree.links.new(ti.outputs["Color"], bs.inputs["Base Color"]); mats.append(mt)
    if shine: mt.node_tree.links.new(ti.outputs["Color"], bs.inputs["Emission Color"]); bs.inputs["Emission Strength"].default_value = shine
total = 0
for node, use in NODES.items():
    ids = [names.index(n) for n in use]; f = F[np.isin(PT[F[:, 0]], ids)]; k, inv = np.unique(f, return_inverse=True); f = inv.reshape(-1, 3); v = (V[k] - [OFFSET.get(node, 0), 0, 0]) * S; me = bpy.data.meshes.new(node); total += len(f)
    me.vertices.add(len(v)); me.vertices.foreach_set("co", v.ravel()); me.loops.add(f.size); me.loops.foreach_set("vertex_index", f.ravel().astype(np.int32)); me.polygons.add(len(f)); me.polygons.foreach_set("loop_start", np.arange(0, f.size, 3)); me.update(calc_edges=True)
    me.uv_layers.new(name="UVMap").data.foreach_set("uv", U[k][f.ravel()].ravel().astype(np.float32)); me.normals_split_custom_set_from_vertices(L[k].tolist()); me.materials.append(mats[0])
    g = np.isin(np.array([n.split(".")[0] for n in names])[PT[k]][f[:, 0]], GLOW) if GLOW else np.zeros(len(f), bool)
    if g.any(): me.materials.append(mats[1]); me.polygons.foreach_set("material_index", g.astype(np.int32))
    scene.collection.objects.link(bpy.data.objects.new(node, me)); print(node, len(f))
bpy.ops.object.select_all(action="SELECT"); bpy.ops.export_scene.gltf(filepath=os.path.abspath(OUT), export_format="GLB", use_selection=True, export_yup=True, export_animations=False)
if sys.argv[-1].endswith(".blend"): image.pack(); bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(sys.argv[-1]), compress=True)
print("LISTO", total, "triángulos")
