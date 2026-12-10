# Agucci: animaciones, una por pista NLA (2026-12-09). Antes de exec: RIG_NAME, BODY_NAME, PREFIX.
# Convenciones del esqueleto (medidas en Blender): capa, X positivo = se levanta hacia atrás; X negativo = hacia adelante (brazos, muslos, codos);
# en la columna, X positivo = se inclina adelante. Brazo izquierdo: Z negativo = se abre; derecho: Z positivo.
# Y en la cadera/columna = gira el torso (positivo, hacia su izquierda).
import bpy, math
rig = bpy.data.objects[RIG_NAME]
rig.animation_data_create(); ad = rig.animation_data
R = math.radians
ALL = [pb.name for pb in rig.pose.bones]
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


# Postura base: ninja atento, rodillas apenas flexionadas, brazos sueltos al costado.
BASE = {"spine": (5, 0, 0), "chest": (3, 0, 0), "neck": (-6, 0, 0), "head": (-2, 0, 0),
        "upper_arm.L": (4, 0, 16), "forearm.L": (-18, 0, 0), "hand.L": (-5, 0, 0),
        "upper_arm.R": (4, 0, -16), "forearm.R": (-18, 0, 0), "hand.R": (-5, 0, 0),
        "thigh.L": (-6, 0, -2), "thigh.R": (-6, 0, 2), "shin.L": (10, 0, 0), "shin.R": (10, 0, 0),
        "foot.L": (-4, 0, 0), "foot.R": (-4, 0, 0), "cape": (6, 0, 0)}
make("Idle", [(1, BASE),
              (30, merge(BASE, {"chest": (1, 0, 0), "cape": (10, 0, 2), "forearm.L": (-22, 0, 0), "forearm.R": (-22, 0, 0)})),
              (60, BASE)])


def walk(t):
    return merge(BASE, {"thigh.L": (-24 * t - 6, 0, -2), "thigh.R": (24 * t - 6, 0, 2),
                        "shin.L": (8 if t > 0 else 30, 0, 0), "shin.R": (30 if t > 0 else 8, 0, 0),
                        "foot.L": (-6 * t, 0, 0), "foot.R": (6 * t, 0, 0),
                        "upper_arm.L": (20 * t, 0, 14), "upper_arm.R": (-20 * t, 0, -14),
                        "chest": (3, -6 * t, 0), "cape": (20, 0, 3 * t), "hips": (0, 0, 0, -0.02)})


wmid = merge(BASE, {"shin.L": (22, 0, 0), "shin.R": (22, 0, 0), "thigh.L": (-10, 0, -2), "thigh.R": (-10, 0, 2), "cape": (16, 0, 0)})
make("Walk", [(1, walk(1)), (7, wmid), (13, walk(-1)), (19, wmid), (25, walk(1))])


# Carrera de ninja: inclinado, brazos atrás.
def run(t):
    return merge(BASE, {"thigh.L": (-40 * t - 8, 0, -2), "thigh.R": (40 * t - 8, 0, 2),
                        "shin.L": (12 if t > 0 else 65, 0, 0), "shin.R": (65 if t > 0 else 12, 0, 0),
                        "foot.L": (-12 * t, 0, 0), "foot.R": (12 * t, 0, 0), "spine": (22, 0, 0), "neck": (-18, 0, 0),
                        "upper_arm.L": (45, 0, 10), "forearm.L": (-15, 0, 0), "upper_arm.R": (45, 0, -10),
                        "forearm.R": (-15, 0, 0), "chest": (4, -5 * t, 0), "cape": (48, 0, 7 * t), "hips": (0, 0, 0, -0.06)})


rmid = merge(BASE, {"shin.L": (40, 0, 0), "shin.R": (40, 0, 0), "thigh.L": (-12, 0, -2), "thigh.R": (-12, 0, 2),
                    "spine": (22, 0, 0), "neck": (-18, 0, 0), "upper_arm.L": (45, 0, 10), "upper_arm.R": (45, 0, -10),
                    "cape": (40, 0, 0)})
make("Run", [(1, run(1)), (5, rmid), (8, run(-1)), (12, rmid), (16, run(1))])

# --- Combo: tres cortes de katana (mano derecha) y la patada ---
GUARD = merge(BASE, {"upper_arm.R": (-40, 0, 10), "forearm.R": (-50, 0, 0), "thigh.L": (-20, 0, -4), "shin.L": (20, 0, 0)})
# Corte 1: de arriba a la derecha, cruzado hacia la izquierda.
C1_WIND = merge(GUARD, {"upper_arm.R": (-120, 0, 50), "forearm.R": (-40, 0, 0), "chest": (0, -30, 0), "spine": (5, -12, 0)})
C1_HIT = merge(GUARD, {"upper_arm.R": (-70, 0, -45), "forearm.R": (-5, 0, 0), "chest": (8, 30, 0), "spine": (10, 12, 0),
                       "thigh.L": (-35, 0, -4), "shin.L": (30, 0, 0)})
make("Cut1", [(1, BASE), (3, C1_WIND), (6, C1_HIT), (11, GUARD)])
# Corte 2: de revés, de izquierda a derecha.
C2_WIND = merge(GUARD, {"upper_arm.R": (-80, 0, -60), "forearm.R": (-60, 0, 0), "chest": (4, 35, 0), "spine": (8, 12, 0)})
C2_HIT = merge(GUARD, {"upper_arm.R": (-75, 0, 70), "forearm.R": (-5, 0, 0), "chest": (8, -35, 0), "spine": (10, -14, 0),
                       "thigh.R": (-30, 0, 4), "shin.R": (28, 0, 0)})
make("Cut2", [(1, GUARD), (3, C2_WIND), (6, C2_HIT), (11, GUARD)])
# Corte 3: de arriba hacia abajo, con las dos manos.
C3_UP = merge(GUARD, {"upper_arm.R": (-165, 0, 5), "forearm.R": (-20, 0, 0), "upper_arm.L": (-160, 0, -5),
                      "forearm.L": (-25, 0, 0), "spine": (-8, 0, 0), "chest": (-6, 0, 0)})
C3_DOWN = merge(GUARD, {"upper_arm.R": (-55, 0, -10), "forearm.R": (-5, 0, 0), "upper_arm.L": (-55, 0, 10),
                        "forearm.L": (-10, 0, 0), "spine": (30, 0, 0), "chest": (10, 0, 0),
                        "thigh.L": (-45, 0, -4), "shin.L": (45, 0, 0), "thigh.R": (15, 0, 4), "hips": (0, 0, 0, -0.06)})
make("Cut3", [(1, GUARD), (4, C3_UP), (7, C3_DOWN), (13, BASE)])
# Patada frontal con la derecha.
K_CHAMBER = merge(BASE, {"thigh.R": (-75, 0, 2), "shin.R": (95, 0, 0), "spine": (-6, 0, 0), "upper_arm.L": (-30, 0, 30),
                         "upper_arm.R": (20, 0, -30)})
K_HIT = merge(BASE, {"thigh.R": (-85, 0, 2), "shin.R": (5, 0, 0), "foot.R": (30, 0, 0), "spine": (-14, 0, 0),
                     "chest": (-6, 0, 0), "upper_arm.L": (-40, 0, 35), "upper_arm.R": (30, 0, -35), "cape": (28, 0, 0)})
make("Kick", [(1, BASE), (3, K_CHAMBER), (6, K_HIT), (9, K_HIT), (13, BASE)])
# Ráfaga de UZI con la izquierda (va en la capa de arriba: las piernas siguen).
AIM = merge(BASE, {"upper_arm.L": (-82, 0, -4), "forearm.L": (-4, 0, 0), "hand.L": (0, 0, 0), "chest": (2, 18, 0),
                   "neck": (-4, -12, 0)})
make("Shoot", [(1, BASE), (3, AIM), (5, merge(AIM, {"upper_arm.L": (-90, 0, -4), "hand.L": (-12, 0, 0)})), (7, AIM),
               (9, merge(AIM, {"upper_arm.L": (-90, 0, -4), "hand.L": (-12, 0, 0)})), (11, AIM), (15, BASE)])
# Paso de Sombra: tira el kunai de la mano derecha, de atrás de la cabeza hacia adelante.
T_WIND = merge(BASE, {"upper_arm.R": (-150, 0, -25), "forearm.R": (-70, 0, 0), "chest": (-4, -25, 0), "spine": (0, -10, 0),
                      "upper_arm.L": (-60, 0, 20)})
T_REL = merge(BASE, {"upper_arm.R": (-75, 0, -5), "forearm.R": (-5, 0, 0), "hand.R": (20, 0, 0), "chest": (8, 25, 0),
                     "spine": (10, 10, 0), "upper_arm.L": (20, 0, 25), "thigh.L": (-30, 0, -4), "shin.L": (25, 0, 0)})
make("Throw", [(1, BASE), (3, T_WIND), (5, T_REL), (10, BASE)])
# Tajo de sombra / Mordida: dash agachado con la katana atrás.
LUNGE = merge(BASE, {"spine": (40, 0, 0), "chest": (10, 0, 0), "neck": (-30, 0, 0), "upper_arm.R": (40, 0, -40),
                     "forearm.R": (-5, 0, 0), "upper_arm.L": (-60, 0, 20), "forearm.L": (-30, 0, 0),
                     "thigh.L": (-60, 0, -4), "shin.L": (55, 0, 0), "thigh.R": (30, 0, 4), "shin.R": (20, 0, 0),
                     "cape": (80, 0, 0), "hips": (0, 0, 0, -0.1)})
make("Dash", [(1, BASE), (3, LUNGE), (8, LUNGE), (12, BASE)])
# Esquiva: se agacha y se escurre (se mete en la sombra).
DUCK = merge(BASE, {"spine": (35, 0, 0), "chest": (10, 0, 0), "neck": (-25, 0, 0), "thigh.L": (-70, 0, -6),
                    "shin.L": (100, 0, 0), "thigh.R": (-35, 0, 6), "shin.R": (90, 0, 0), "upper_arm.L": (-20, 0, 40),
                    "upper_arm.R": (-20, 0, -40), "cape": (60, 0, 0), "hips": (0, 0, 0, -0.25)})
make("Dodge", [(1, BASE), (3, DUCK), (8, DUCK), (12, BASE)])
# Definitiva: rodilla al piso, una mano a la sombra del suelo.
CALL = merge(BASE, {"spine": (30, 0, 0), "neck": (-20, 0, 0), "thigh.L": (-80, 0, -4), "shin.L": (90, 0, 0),
                    "thigh.R": (10, 0, 4), "shin.R": (110, 0, 0), "foot.R": (40, 0, 0), "upper_arm.R": (-70, 0, -5),
                    "forearm.R": (-5, 0, 0), "hand.R": (-40, 0, 0), "upper_arm.L": (10, 0, 40), "hips": (0, 0, 0, -0.35)})
make("Call", [(1, BASE), (5, CALL), (16, CALL), (22, BASE)])

# --- Posesión ---
# Encorvado: la sombra lo maneja, brazos colgando adelante con las garras abiertas.
HUNCH = merge(BASE, {"spine": (22, 0, 0), "chest": (14, 0, 0), "neck": (-28, 0, 0), "head": (-6, 0, 0),
                     "upper_arm.L": (-25, 0, 10), "forearm.L": (-25, 0, 0), "hand.L": (-10, 0, 0),
                     "upper_arm.R": (-25, 0, -10), "forearm.R": (-25, 0, 0), "hand.R": (-10, 0, 0),
                     "thigh.L": (-25, 0, -6), "thigh.R": (-20, 0, 6), "shin.L": (35, 0, 0), "shin.R": (30, 0, 0),
                     "cape": (14, 0, 0), "hips": (0, 0, 0, -0.05)})
make("IdleHunched", [(1, HUNCH), (20, merge(HUNCH, {"chest": (18, 4, 0), "neck": (-32, 6, 0), "upper_arm.L": (-30, 0, 12)})),
                     (40, HUNCH)])
# Mordida de Sombra: salta adelante con las dos garras.
BITE_HIT = merge(LUNGE, {"upper_arm.R": (-100, 0, -25), "forearm.R": (-10, 0, 0), "upper_arm.L": (-100, 0, 25),
                         "forearm.L": (-10, 0, 0), "hand.L": (-30, 0, 0), "hand.R": (-30, 0, 0)})
make("Bite", [(1, HUNCH), (3, merge(HUNCH, {"upper_arm.R": (20, 0, -50), "upper_arm.L": (20, 0, 50)})), (6, BITE_HIT),
              (10, BITE_HIT), (14, HUNCH)])
# Abrazo del Valle sin Luz: abre los brazos y los cierra (atrapa a los de alrededor).
OPEN = merge(HUNCH, {"upper_arm.L": (-30, 0, -70), "upper_arm.R": (-30, 0, 70), "forearm.L": (-10, 0, 0),
                     "forearm.R": (-10, 0, 0), "spine": (-5, 0, 0), "chest": (-10, 0, 0), "neck": (-5, 0, 0)})
CLOSE = merge(HUNCH, {"upper_arm.L": (-80, 0, 30), "upper_arm.R": (-80, 0, -30), "forearm.L": (-60, 0, 0),
                      "forearm.R": (-60, 0, 0), "spine": (25, 0, 0)})
make("Embrace", [(1, HUNCH), (6, OPEN), (12, CLOSE), (24, CLOSE), (30, HUNCH)])

# Transformación (entra en Posesión): se agarra la cabeza, se encoge y se arquea rugiendo con los
# brazos abiertos; después queda encorvado.
CLUTCH = merge(BASE, {"spine": (30, 0, 0), "chest": (15, 0, 0), "neck": (-5, 0, 0), "head": (15, 0, 0),
                      "upper_arm.L": (-120, 0, -20), "forearm.L": (-110, 0, 0), "upper_arm.R": (-120, 0, 20),
                      "forearm.R": (-110, 0, 0), "thigh.L": (-45, 0, -8), "thigh.R": (-40, 0, 8), "shin.L": (70, 0, 0),
                      "shin.R": (65, 0, 0), "cape": (10, 0, 0), "hips": (0, 0, 0, -0.15)})
ROAR = merge(BASE, {"spine": (-18, 0, 0), "chest": (-14, 0, 0), "neck": (-20, 0, 0), "head": (-15, 0, 0),
                    "upper_arm.L": (-40, 0, -80), "forearm.L": (-25, 0, 0), "hand.L": (-25, 0, 0),
                    "upper_arm.R": (-40, 0, 80), "forearm.R": (-25, 0, 0), "hand.R": (-25, 0, 0),
                    "thigh.L": (-20, 0, -14), "thigh.R": (-15, 0, 14), "shin.L": (30, 0, 0), "shin.R": (25, 0, 0),
                    "cape": (55, 0, 0), "hips": (0, 0, 0, -0.04)})
make("Possess", [(1, BASE), (6, CLUTCH), (10, merge(CLUTCH, {"spine": (38, 0, 0), "head": (22, 0, 0)})), (15, ROAR),
                 (21, merge(ROAR, {"chest": (-18, 0, 0), "neck": (-26, 0, 0)})), (30, HUNCH)])

# Caer: de rodillas y al piso.
make("Down", [(1, BASE),
              (6, merge(BASE, {"hips": (15, 0, 0, -0.25), "thigh.L": (-60, 0, 0), "thigh.R": (-55, 0, 0), "shin.L": (85, 0, 0),
                               "shin.R": (90, 0, 0), "spine": (25, 0, 0)})),
              (13, {"hips": (80, 0, 6, -0.55), "thigh.L": (-5, 0, 0), "thigh.R": (5, 0, 0), "shin.L": (25, 0, 0),
                    "shin.R": (30, 0, 0), "neck": (-35, 0, 0), "upper_arm.L": (-150, 0, -15), "upper_arm.R": (-140, 0, 20)})])

# Apoyar en el piso: corrige la altura de la cadera en cada clave (el punto más bajo toca el piso).
body = bpy.data.objects[BODY_NAME]


def min_z(f):
    bpy.context.scene.frame_set(f)
    dg = bpy.context.evaluated_depsgraph_get(); e = body.evaluated_get(dg); m = e.to_mesh()
    z = min((body.matrix_world @ v.co).z for v in m.vertices)
    e.to_mesh_clear(); return z


def hips_curve(act):
    for layer in act.layers:
        for strip in layer.strips:
            for bag in strip.channelbags:
                for fc in bag.fcurves:
                    if 'pose.bones["hips"].location' in fc.data_path and fc.array_index == 1: return fc


for name in NAMES:
    act = bpy.data.actions[PREFIX + name]; ad.action = act; fc = hips_curve(act)
    for _ in range(2):
        for kp in fc.keyframe_points:
            dz = min_z(int(kp.co.x))
            kp.co.y -= dz; kp.handle_left.y -= dz; kp.handle_right.y -= dz
        fc.update()
ad.action = None; reset(); bpy.context.scene.frame_set(1)
print("animaciones:", NAMES)
