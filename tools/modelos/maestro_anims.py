import bpy, math
rig = bpy.data.objects["Maestro_Esqueleto"]
rig.animation_data_create(); ad = rig.animation_data
R = math.radians
ALL = [pb.name for pb in rig.pose.bones]
PREFIX = "M_"
NAMES = []


def reset():
    for pb in rig.pose.bones:
        pb.rotation_mode = 'XYZ'; pb.rotation_euler = (0, 0, 0); pb.location = (0, 0, 0)


def make(name, keys):
    full = PREFIX + name
    for tr in list(ad.nla_tracks):
        if tr.name in (full, name): ad.nla_tracks.remove(tr)
    if bpy.data.actions.get(full): bpy.data.actions.remove(bpy.data.actions[full])
    reset()
    act = bpy.data.actions.new(full); act.use_fake_user = True
    ad.action = act
    for f, vals in keys:
        for b in ALL:
            v = vals.get(b, (0, 0, 0))
            pb = rig.pose.bones[b]
            pb.rotation_euler = [R(x) for x in v[:3]]; pb.keyframe_insert("rotation_euler", frame=f)
            pb.location = (0, v[3] if len(v) > 3 else 0, 0); pb.keyframe_insert("location", frame=f)
    act.use_frame_range = True; act.frame_range = (keys[0][0], keys[-1][0])
    tr = ad.nla_tracks.new(); tr.name = name; tr.strips.new(full, int(keys[0][0]), act); tr.mute = True
    ad.action = None; reset()
    NAMES.append(name)


def merge(*ds):
    out = {}
    for d in ds: out.update(d)
    return out


# Postura base: viejito un poco encorvado, bastón en la derecha.
BASE = {"spine": (8, 0, 0), "chest": (6, 0, 0), "neck": (-10, 0, 0), "head": (-4, 0, 0),
        "upper_arm.L": (0, 0, -8), "forearm.L": (-25, 0, 0), "upper_arm.R": (-8, 0, 6), "forearm.R": (-30, 0, 0),
        "thigh.L": (-4, 0, -2), "thigh.R": (-4, 0, 2), "shin.L": (6, 0, 0), "shin.R": (6, 0, 0)}
make("Idle", [(1, BASE),
              (36, merge(BASE, {"chest": (3, 0, 0), "neck": (-7, 0, 0), "forearm.L": (-30, 0, 0), "hips": (0, 0, 0, -0.008)})),
              (71, BASE)])


def walk(t):
    return merge(BASE, {"thigh.L": (-22 * t - 4, 0, -2), "thigh.R": (22 * t - 4, 0, 2),
                        "shin.L": (6 if t > 0 else 26, 0, 0), "shin.R": (26 if t > 0 else 6, 0, 0),
                        "foot.L": (-6 * t, 0, 0), "foot.R": (6 * t, 0, 0),
                        "upper_arm.L": (16 * t, 0, -8), "upper_arm.R": (-8 - 8 * t, 0, 6),
                        "chest": (6, -5 * t, 4 * t), "hips": (0, 0, 0, -0.02)})


wmid = merge(BASE, {"shin.L": (18, 0, 0), "shin.R": (18, 0, 0), "thigh.L": (-8, 0, -2), "thigh.R": (-8, 0, 2)})
make("Walk", [(1, walk(1)), (7, wmid), (13, walk(-1)), (19, wmid), (25, walk(1))])


def run(t):
    return merge(BASE, {"thigh.L": (-36 * t - 6, 0, -2), "thigh.R": (36 * t - 6, 0, 2),
                        "shin.L": (10 if t > 0 else 55, 0, 0), "shin.R": (55 if t > 0 else 10, 0, 0),
                        "foot.L": (-10 * t, 0, 0), "foot.R": (10 * t, 0, 0), "spine": (18, 0, 0),
                        "upper_arm.L": (32 * t, 0, -12), "forearm.L": (-60, 0, 0),
                        "upper_arm.R": (-20, 0, 8), "forearm.R": (-40, 0, 0), "hips": (0, 0, 0, -0.05)})


rmid = merge(BASE, {"shin.L": (35, 0, 0), "shin.R": (35, 0, 0), "thigh.L": (-10, 0, -2), "thigh.R": (-10, 0, 2), "spine": (18, 0, 0)})
make("Run", [(1, run(1)), (5, rmid), (8, run(-1)), (12, rmid), (16, run(1))])

# --- Maestro del Bastón: tres golpes y el abanico que levanta ---
WIND_R = merge(BASE, {"upper_arm.R": (-40, 0, 60), "forearm.R": (-50, 0, 0), "chest": (6, -25, 0), "spine": (8, -10, 0)})
HIT_L = merge(BASE, {"upper_arm.R": (-80, 0, -35), "forearm.R": (-10, 0, 0), "chest": (10, 30, 0), "spine": (12, 12, 0),
                     "thigh.L": (-25, 0, -4), "shin.L": (20, 0, 0)})
make("Attack1", [(1, BASE), (4, WIND_R), (7, HIT_L), (12, BASE)])
WIND_L = merge(BASE, {"upper_arm.R": (-70, 0, -40), "forearm.R": (-30, 0, 0), "chest": (6, 30, 0), "spine": (8, 10, 0)})
HIT_R = merge(BASE, {"upper_arm.R": (-75, 0, 55), "forearm.R": (-8, 0, 0), "chest": (10, -30, 0), "spine": (12, -12, 0),
                     "thigh.R": (-25, 0, 4), "shin.R": (20, 0, 0)})
make("Attack2", [(1, BASE), (4, WIND_L), (7, HIT_R), (12, BASE)])
RAISE = merge(BASE, {"upper_arm.R": (-160, 0, 10), "forearm.R": (-20, 0, 0), "spine": (-6, 0, 0), "chest": (-8, 0, 0), "neck": (0, 0, 0)})
SMASH = merge(BASE, {"upper_arm.R": (-60, 0, 5), "forearm.R": (-5, 0, 0), "spine": (30, 0, 0), "chest": (15, 0, 0),
                     "thigh.L": (-35, 0, -4), "shin.L": (40, 0, 0), "thigh.R": (10, 0, 4)})
make("Attack3", [(1, BASE), (5, RAISE), (8, SMASH), (14, BASE)])
LOW = merge(BASE, {"upper_arm.R": (-20, 0, 50), "forearm.R": (-10, 0, 0), "spine": (25, -15, 0), "chest": (10, -20, 0),
                   "thigh.L": (-30, 0, -6), "shin.L": (45, 0, 0), "thigh.R": (-20, 0, 6), "shin.R": (35, 0, 0)})
UP = merge(BASE, {"upper_arm.R": (-150, 0, -30), "forearm.R": (-5, 0, 0), "spine": (-10, 20, 0), "chest": (-12, 25, 0),
                  "neck": (5, 0, 0), "thigh.L": (-5, 0, -2), "thigh.R": (5, 0, 2)})
make("Fan", [(1, BASE), (5, LOW), (9, UP), (13, UP), (18, BASE)])
# Golpe giratorio (con 25 almas): vuelta entera con el bastón afuera.
SPIN_OUT = merge(BASE, {"upper_arm.R": (-85, 0, 85), "forearm.R": (-5, 0, 0), "upper_arm.L": (-30, 0, -60)})
make("Spin", [(1, BASE), (3, merge(SPIN_OUT, {"hips": (0, 0, 0)})), (7, merge(SPIN_OUT, {"hips": (0, 0, -120)})),
              (11, merge(SPIN_OUT, {"hips": (0, 0, -240)})), (15, merge(SPIN_OUT, {"hips": (0, 0, -360)})), (19, BASE)])

# --- Kanji Místico: con la mano libre dibuja el kanji en el aire ---
DRAW1 = merge(BASE, {"upper_arm.L": (-120, 0, -20), "forearm.L": (-20, 0, 0), "hand.L": (-10, 0, 0), "chest": (-4, -8, 0), "neck": (-2, 0, 0)})
DRAW2 = merge(BASE, {"upper_arm.L": (-95, 0, 15), "forearm.L": (-30, 0, 0), "hand.L": (10, 0, 0), "chest": (-2, 6, 0)})
make("Kanji", [(1, BASE), (5, DRAW1), (9, DRAW2), (13, DRAW1), (17, BASE)])
# Rojo: dash agachado con el bastón adelante.
LUNGE = merge(BASE, {"spine": (35, 0, 0), "chest": (10, 0, 0), "neck": (-25, 0, 0), "upper_arm.R": (-90, 0, -10),
                     "forearm.R": (-5, 0, 0), "upper_arm.L": (40, 0, -20), "thigh.L": (-55, 0, -4), "shin.L": (50, 0, 0),
                     "thigh.R": (25, 0, 4), "shin.R": (20, 0, 0), "hips": (0, 0, 0, -0.08)})
make("Dash", [(1, BASE), (3, LUNGE), (8, LUNGE), (11, BASE)])
# Verde: canaliza con el bastón plantado y la mano abierta adelante.
CHANNEL = merge(BASE, {"upper_arm.L": (-85, 0, -5), "forearm.L": (-5, 0, 0), "hand.L": (-60, 0, 0),
                       "upper_arm.R": (-20, 0, 15), "forearm.R": (-45, 0, 0), "spine": (2, 0, 0), "chest": (-4, 0, 0),
                       "thigh.L": (-15, 0, -10), "thigh.R": (10, 0, 10), "shin.L": (15, 0, 0), "shin.R": (10, 0, 0)})
make("Channel", [(1, BASE), (6, CHANNEL), (16, merge(CHANNEL, {"chest": (-6, 0, 0)})), (26, CHANNEL)])
# Salto de Bastón: planta el bastón y salta con las piernas recogidas.
PLANT = merge(BASE, {"upper_arm.R": (-110, 0, 0), "forearm.R": (-20, 0, 0), "spine": (20, 0, 0), "thigh.L": (-30, 0, -4),
                     "shin.L": (40, 0, 0), "thigh.R": (-30, 0, 4), "shin.R": (40, 0, 0), "hips": (0, 0, 0, -0.06)})
AIR = merge(BASE, {"upper_arm.R": (-170, 0, 0), "forearm.R": (-5, 0, 0), "spine": (-10, 0, 0), "thigh.L": (-80, 0, -6),
                   "shin.L": (100, 0, 0), "thigh.R": (-75, 0, 6), "shin.R": (95, 0, 0), "upper_arm.L": (-40, 0, -50)})
make("Pole", [(1, BASE), (3, PLANT), (6, AIR), (10, AIR), (13, BASE)])
# Alma de la Tortuga: levanta el bastón y lo clava en el piso.
make("Summon", [(1, BASE), (6, merge(RAISE, {"upper_arm.L": (-150, 0, -30)})), (10, SMASH), (20, SMASH), (26, BASE)])
# Caer: de rodillas y al piso.
make("Down", [(1, BASE),
              (6, merge(BASE, {"hips": (15, 0, 0, -0.25), "thigh.L": (-60, 0, 0), "thigh.R": (-55, 0, 0), "shin.L": (85, 0, 0),
                               "shin.R": (90, 0, 0), "spine": (25, 0, 0)})),
              (13, {"hips": (80, 0, 6, -0.55), "thigh.L": (-5, 0, 0), "thigh.R": (5, 0, 0), "shin.L": (25, 0, 0),
                    "shin.R": (30, 0, 0), "neck": (-35, 0, 0), "upper_arm.L": (-150, 0, -15), "upper_arm.R": (-140, 0, 20)})])

# Apoyar en el piso: corrige la altura de la cadera en cada clave.
body = bpy.data.objects["Maestro_Cuerpo"]


def min_z(f):
    bpy.context.scene.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get(); e = body.evaluated_get(dg); m = e.to_mesh()
    z = min((body.matrix_world @ v.co).z for v in m.vertices if (body.matrix_world @ v.co).z < 0.6 or True)
    e.to_mesh_clear(); return z


def hips_curve(act):
    for layer in act.layers:
        for strip in layer.strips:
            for bag in strip.channelbags:
                for fc in bag.fcurves:
                    if 'pose.bones["hips"].location' in fc.data_path and fc.array_index == 1: return fc


# El bastón llega más abajo que los pies: se mide sin él (vértices pesados solo a la mano derecha).
staff_group = body.vertex_groups.get("hand.R")
feet = [v.index for v in body.data.vertices if not any(g.group == staff_group.index and g.weight > 0.99 for g in v.groups)]


def min_z_feet(f):
    bpy.context.scene.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get(); e = body.evaluated_get(dg); m = e.to_mesh()
    z = min((body.matrix_world @ m.vertices[i].co).z for i in feet)
    e.to_mesh_clear(); return z


for name in NAMES:
    if name in ("Pole",):
        continue
    act = bpy.data.actions[PREFIX + name]; ad.action = act; fc = hips_curve(act)
    for _ in range(2):
        for kp in fc.keyframe_points:
            dz = min_z_feet(int(kp.co.x))
            kp.co.y -= dz; kp.handle_left.y -= dz; kp.handle_right.y -= dz
        fc.update()
ad.action = None; reset(); bpy.context.scene.frame_set(1)
print("animaciones:", NAMES)
