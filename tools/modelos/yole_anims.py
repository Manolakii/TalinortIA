# Yole Sajor: animaciones del brief (2026-12-06), una acción por pista NLA, como los otros personajes.
# Se corre después de yole_rig.py. 24 cuadros por segundo.
#   Idle  : se balancea, vigila a los costados y mueve la cola (loop).
#   Talk  : chamuyo, gesticula con la mano izquierda (la libre) (loop).
#   Offer : estira la mano izquierda con los yuyos y la deja ahí.
#   Deal  : cierra el trato: asiente y le da una palmada al bolsón.
#   React : se sorprende / se ofende.
# Pose base: mano derecha (la del guantelete) en la cintura, como en la presentación.
#
# Las poses se dan por hueso: "aim" = dirección (en el mundo, metros) hacia donde apunta el hueso, o
# "rot" = giro local en grados (x, y, z). Los huesos verticales (columna, cuello, cabeza) usan "rot":
# x adelante/atrás, y girar (mirar a los costados), z inclinar de costado.
import bpy, math
from mathutils import Vector, Euler, Quaternion

rig = bpy.data.objects["Yole_Esqueleto"]
rig.animation_data_create()
ad = rig.animation_data
bpy.context.scene.render.fps = 24
ORDER = [b.name for b in rig.data.bones]   # padres antes que hijos
R = math.radians


def reset():
    for pb in rig.pose.bones:
        pb.rotation_mode = 'QUATERNION'
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)


def apply_pose(pose):
    """pose: {hueso: ("aim", (x, y, z)) | ("rot", (x, y, z))}, más "_lift": subir/bajar la cadera (m)."""
    reset()
    for name in ORDER:
        pb = rig.pose.bones[name]
        spec = pose.get(name)
        if spec is None:
            continue
        kind, v = spec
        if kind == "rot":
            pb.rotation_quaternion = Euler((R(v[0]), R(v[1]), R(v[2])), 'XYZ').to_quaternion()
        else:
            bpy.context.view_layer.update()
            bone = pb.bone
            if pb.parent:
                rest = pb.parent.matrix @ bone.parent.matrix_local.inverted() @ bone.matrix_local
            else:
                rest = bone.matrix_local
            local = rest.to_3x3().inverted() @ Vector(v).normalized()
            pb.rotation_quaternion = Vector((0, 1, 0)).rotation_difference(local.normalized())
    if "_lift" in pose:
        rig.pose.bones["hips"].location = (0, pose["_lift"], 0)   # el eje Y de la cadera va para arriba
    bpy.context.view_layer.update()


def make(name, keys, loop=False):
    for tr in list(ad.nla_tracks):
        if tr.name == name:
            ad.nla_tracks.remove(tr)
    if bpy.data.actions.get(name):
        bpy.data.actions.remove(bpy.data.actions[name])
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    ad.action = act
    for f, pose in keys:
        apply_pose(pose)
        for pb in rig.pose.bones:
            pb.keyframe_insert("rotation_quaternion", frame=f)
            pb.keyframe_insert("location", frame=f)
    act.use_frame_range = True
    act.frame_range = (keys[0][0], keys[-1][0])
    act["loop"] = loop
    tr = ad.nla_tracks.new()
    tr.name = name
    tr.strips.new(name, int(keys[0][0]), act)
    tr.mute = True
    ad.action = None
    reset()


def merge(*ds):
    out = {}
    for d in ds:
        out.update(d)
    return out


def tail(amount, phase=0.0, lift=0.0):
    """Cola: onda de costado que viaja hacia la punta."""
    return {f"tail_{k}": ("rot", (lift * (k / 6), 0, amount * math.sin(phase + k * 0.7))) for k in range(1, 7)}


# Pose base: parado relajado, mano derecha en la cintura, la izquierda colgando suelta.
BASE = {
    "spine": ("rot", (3, 0, 0)), "chest": ("rot", (2, 0, 0)), "neck": ("rot", (-4, 0, 0)),
    "upper_arm.R": ("aim", (-0.62, 0.12, -0.78)), "forearm.R": ("aim", (0.72, -0.12, -0.7)),
    "hand.R": ("aim", (0.5, -0.1, -0.85)),
    "upper_arm.L": ("aim", (0.28, 0.03, -1)), "forearm.L": ("aim", (0.14, -0.22, -1)),
    "hand.L": ("aim", (0.1, -0.25, -1)),
    "thigh.L": ("rot", (0, 0, 2)), "thigh.R": ("rot", (0, 0, -2)),
}

# Idle: balanceo, mira a un lado y al otro, la cola se mueve, una oreja se mueve.
idle = []
for f, look, sway, ph, ear in ((1, 0, 0, 0.0, 0), (18, 22, 2, 1.6, 0), (36, 0, 0, 3.1, 14), (54, -22, -2, 4.7, 0),
                               (72, 0, 0, 6.28, 0)):
    idle.append((f, merge(BASE, tail(12, ph, 6), {
        "hips": ("rot", (0, 0, sway)), "spine": ("rot", (3, look * 0.15, -sway)),
        "chest": ("rot", (2 + (1.5 if f in (18, 54) else 0), look * 0.15, 0)),
        "head": ("rot", (0, look, sway * 0.5)), "neck": ("rot", (-4, look * 0.3, 0)),
        "ear.L": ("rot", (ear, 0, 0)), "bag": ("rot", (0, 0, -sway * 1.5)),
        "_lift": -0.004 if f in (18, 54) else 0.0})))
make("Idle", idle, loop=True)

# Talk: la mano izquierda gesticula entre dos gestos, la cabeza acompaña.
G1 = {"upper_arm.L": ("aim", (0.55, -0.55, -0.6)), "forearm.L": ("aim", (0.15, -0.9, 0.35)),
      "hand.L": ("aim", (0.05, -0.7, 0.7)), "head": ("rot", (4, 10, -6)), "chest": ("rot", (2, 8, 0))}
G2 = {"upper_arm.L": ("aim", (0.75, -0.3, -0.55)), "forearm.L": ("aim", (0.6, -0.65, 0.4)),
      "hand.L": ("aim", (0.7, -0.4, 0.55)), "head": ("rot", (-3, -6, 4)), "chest": ("rot", (2, -4, 0))}
make("Talk", [(1, merge(BASE, G1, tail(8, 0))), (12, merge(BASE, G2, tail(8, 1.5))),
              (24, merge(BASE, G1, {"head": ("rot", (6, 4, -4))}, tail(8, 3.1))),
              (36, merge(BASE, G2, {"head": ("rot", (-2, -10, 2))}, tail(8, 4.7))),
              (48, merge(BASE, G1, tail(8, 6.28)))], loop=True)

# Offer: estira la mano izquierda hacia adelante (los yuyos se ven solo acá), se inclina un poco.
REACH = {"upper_arm.L": ("aim", (0.25, -1, -0.15)), "forearm.L": ("aim", (0.05, -1, 0.1)),
         "hand.L": ("aim", (0.0, -1, 0.3)), "spine": ("rot", (7, 6, 0)), "chest": ("rot", (4, 6, 0)),
         "head": ("rot", (6, -8, -8)), "bag": ("rot", (-6, 0, 0))}
make("Offer", [(1, merge(BASE, tail(6, 0))), (9, merge(BASE, REACH, tail(10, 1.2))),
               (24, merge(BASE, REACH, {"head": ("rot", (4, -4, -10))}, tail(10, 2.6))),
               (40, merge(BASE, REACH, tail(8, 4.0)))])

# Deal: asiente y le da una palmada al bolsón con la izquierda (el bolsón rebota).
BACK = {"upper_arm.L": ("aim", (0.5, 0.75, -0.4)), "forearm.L": ("aim", (-0.15, 0.95, 0.2)),
        "hand.L": ("aim", (-0.3, 0.9, 0.0)), "chest": ("rot", (0, -18, 0)), "spine": ("rot", (2, -8, 0))}
make("Deal", [(1, merge(BASE, tail(6, 0))), (7, merge(BASE, {"head": ("rot", (14, 0, 0))}, tail(6, 0.8))),
              (12, merge(BASE, {"head": ("rot", (-4, 0, 0))}, tail(6, 1.6))),
              (20, merge(BASE, BACK, tail(10, 2.4))),
              (23, merge(BASE, BACK, {"bag": ("rot", (14, 0, 6)), "hand.L": ("aim", (-0.35, 1, -0.2))}, tail(12, 2.8))),
              (28, merge(BASE, BACK, {"bag": ("rot", (-8, 0, -4))}, tail(10, 3.3))),
              (36, merge(BASE, {"bag": ("rot", (3, 0, 0))}, tail(6, 4.2))),
              (44, merge(BASE, tail(6, 5.0)))])

# React: se echa para atrás sorprendido/ofendido, orejas para atrás, brazos abiertos, cola arriba.
SHOCK = {"spine": ("rot", (-6, 0, 0)), "chest": ("rot", (-4, 0, 0)), "neck": ("rot", (-5, 0, 0)),
         "head": ("rot", (-10, 0, 8)), "ear.L": ("rot", (-35, 0, 0)), "ear.R": ("rot", (-35, 0, 0)),
         "upper_arm.L": ("aim", (0.85, -0.2, -0.45)), "forearm.L": ("aim", (0.5, -0.5, 0.7)),
         "hand.L": ("aim", (0.3, -0.4, 0.85)), "bag": ("rot", (10, 0, 0)), "_lift": 0.012}
make("React", [(1, merge(BASE, tail(6, 0))), (5, merge(BASE, SHOCK, tail(4, 0.5, 35))),
               (18, merge(BASE, SHOCK, {"head": ("rot", (-8, 12, 10))}, tail(8, 2.0, 30))),
               (30, merge(BASE, tail(6, 3.5)))])

apply_pose(BASE)
print("animaciones:", [t.name for t in ad.nla_tracks])
