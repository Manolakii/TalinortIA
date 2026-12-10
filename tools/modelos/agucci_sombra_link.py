# Agucci · Sombra consumida: le pasa las animaciones del Agucci normal (2026-12-09).
# Correr después de agucci_rig.py (con los nombres de la sombra) y cada vez que se rehagan las
# animaciones del normal con agucci_anims.py (que borra y vuelve a crear las acciones A_*).
# Uso: exec(open(HERE + r"\agucci_sombra_link.py", encoding="utf-8").read())
import bpy

rig = bpy.data.objects["Agucci_S_Esqueleto"]
# Las acciones mueven rotation_euler: con el modo por defecto (cuaternión) no se moverían.
for pb in rig.pose.bones:
    pb.rotation_mode = 'XYZ'
ad = rig.animation_data or rig.animation_data_create()
ad.action = None
for tr in list(ad.nla_tracks):
    ad.nla_tracks.remove(tr)
for act in sorted((a for a in bpy.data.actions if a.name.startswith("A_")), key=lambda a: a.name):
    tr = ad.nla_tracks.new(); tr.name = act.name[2:]
    strip = tr.strips.new(act.name, int(act.frame_range[0]), act)
    tr.mute = True
print("sombra: %d animaciones" % len(ad.nla_tracks))
