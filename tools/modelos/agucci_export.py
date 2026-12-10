# Agucci: exporta el normal y la Sombra consumida a .glb (2026-12-09).
# A las acciones se les saca el prefijo A_ solo mientras se exporta, para que Godot vea "Idle", "Run"...
# Uso: HERE = r"<ruta a tools/modelos>"; exec(open(HERE + r"\agucci_export.py", encoding="utf-8").read())
import bpy, os

OUT = os.path.join(HERE, "..", "..", "assets", "models", "characters", "agucci")
MODELS = [("agucci_prueba.glb", "Agucci", "Agucci_Esqueleto", "Agucci_Cuerpo"),
          ("agucci_sombra_prueba.glb", "Agucci_S", "Agucci_S_Esqueleto", "Agucci_S_Cuerpo")]

for name in ("Agucci_prueba", "Agucci_sombra"):
    bpy.data.collections[name].hide_viewport = False
bpy.data.objects["Agucci_S"].location = (0, 0, 0)
acts = [a for a in bpy.data.actions if a.name.startswith("A_")]
for _, _, rig_name, _ in MODELS:
    bpy.data.objects[rig_name].animation_data.action = None
bpy.context.scene.frame_set(0)
for a in acts:
    a.name = a.name[2:]
try:
    for file, root, rig_name, body in MODELS:
        bpy.ops.object.select_all(action='DESELECT')
        for n in (root, rig_name, body):
            bpy.data.objects[n].select_set(True)
        bpy.context.view_layer.objects.active = bpy.data.objects[rig_name]
        bpy.ops.export_scene.gltf(filepath=os.path.normpath(os.path.join(OUT, file)), export_format='GLB',
                                  use_selection=True, use_active_scene=True, export_apply=True,
                                  export_animation_mode='ACTIONS', export_force_sampling=True)
finally:
    for a in acts:
        a.name = "A_" + a.name
print("exportados:", [m[0] for m in MODELS])
