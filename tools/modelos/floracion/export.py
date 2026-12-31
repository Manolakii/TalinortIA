"""Exporta el jardín: una malla por cosa, sin esqueleto. blender -b --factory-startup -P export.py -- <modelo.npz> <textura.png> <salida.glb> [copia.blend]"""
import bpy, sys, os
import numpy as np
a = sys.argv[sys.argv.index("--") + 1:]; m = np.load(a[0]); names = [str(s) for s in m["names"]]; V, F, U, L, PT = m["v"].astype(float), m["f"], m["uv"], m["lit"], m["part"]
PLACE = {"HongoGigante": 0, "FlorRosa": 400, "FlorBlanca": 560, "FlorAmarilla": 720, "Campanitas": 880, "HongosTurquesa": 1040, "HongosRosa": 1200, "Brote": 1360}
bpy.ops.wm.read_factory_settings(use_empty=True); img = bpy.data.images.load(os.path.abspath(a[1])); img.name = "floracion"; mt = bpy.data.materials.new("Floracion"); mt.use_nodes = True; bs = next(n for n in mt.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); bs.inputs["Roughness"].default_value = .85; ti = mt.node_tree.nodes.new("ShaderNodeTexImage"); ti.image = img; mt.node_tree.links.new(ti.outputs["Color"], bs.inputs["Base Color"])
for name, x in PLACE.items():
    ids = [i for i, n in enumerate(names) if (n.startswith("giant") if name == "HongoGigante" else n == name)]; vi = np.flatnonzero(np.isin(PT, ids)); f = F[np.isin(PT[F[:, 0]], ids)]; f = np.searchsorted(vi, f); s = .01 if name == "HongoGigante" else .003; v = (V[vi] - [x, 0, 0]) * s
    me = bpy.data.meshes.new(name); me.vertices.add(len(v)); me.vertices.foreach_set("co", v.ravel()); me.loops.add(f.size); me.loops.foreach_set("vertex_index", f.ravel().astype(np.int32)); me.polygons.add(len(f)); me.polygons.foreach_set("loop_start", np.arange(0, f.size, 3)); me.update(calc_edges=True); me.uv_layers.new(name="UVMap").data.foreach_set("uv", U[vi][f.ravel()].ravel().astype(np.float32)); me.normals_split_custom_set_from_vertices(L[vi].tolist()); me.materials.append(mt)
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); print(name, len(f), "triángulos", v.min(0).round(2), v.max(0).round(2))
bpy.ops.object.select_all(action="SELECT"); bpy.ops.export_scene.gltf(filepath=os.path.abspath(a[2]), export_format="GLB", use_selection=True, export_yup=True, export_animations=False)
if len(a) > 3: img.pack(); bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(a[3]), compress=True)
print("LISTO")
