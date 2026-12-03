import bpy, math
rig = bpy.data.objects["Stewie_Esqueleto"]
rig.animation_data_create(); ad = rig.animation_data
R = math.radians
ALL = [pb.name for pb in rig.pose.bones]
PREFIX = "S_"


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


def merge(*ds):
    out = {}
    for d in ds: out.update(d)
    return out


BASE = {"neck": (-6, 0, 0), "jaw": (8, 0, 0)}
make("Idle", [(1, BASE), (30, merge(BASE, {"neck": (-10, 0, 3), "hips": (0, 0, 0, 0.015), "jaw": (12, 0, 0)})), (60, BASE)])


def step(t):
    return merge(BASE, {"thigh.FL": (25 * t, 0, 0), "thigh.BR": (25 * t, 0, 0), "thigh.FR": (-25 * t, 0, 0), "thigh.BL": (-25 * t, 0, 0),
                        "shin.FL": (-10 * t, 0, 0), "shin.BR": (-10 * t, 0, 0), "shin.FR": (10 * t, 0, 0), "shin.BL": (10 * t, 0, 0),
                        "hips": (0, 0, 3 * t), "neck": (-6, 0, -6 * t), "tail": (0, 0, 10 * t)})


mid = merge(BASE, {"hips": (0, 0, 0, 0.03)})
make("Walk", [(1, step(1)), (9, mid), (17, step(-1)), (25, mid), (33, step(1))])
# Golpe: se echa atrás, tira un tarascón con la cabeza y pisa fuerte con la pata de brasa.
BACK = merge(BASE, {"hips": (8, 0, 0), "neck": (15, 0, 0), "jaw": (30, 0, 0), "thigh.FR": (-50, 0, 0), "shin.FR": (40, 0, 0)})
BITE = merge(BASE, {"hips": (-6, 0, 0, -0.03), "neck": (-25, 0, 0), "head": (-10, 0, 0), "jaw": (0, 0, 0),
                    "thigh.FR": (35, 0, 0), "shin.FR": (-15, 0, 0)})
make("Attack", [(1, BASE), (5, BACK), (9, BITE), (14, BITE), (20, BASE)])
# Provocar: se para en dos patas y golpea el piso, rugiendo.
REAR = merge(BASE, {"hips": (-30, 0, 0, 0.25), "thigh.FL": (-60, 0, 0), "thigh.FR": (-60, 0, 0), "shin.FL": (40, 0, 0),
                    "shin.FR": (40, 0, 0), "thigh.BL": (25, 0, 0), "thigh.BR": (25, 0, 0), "neck": (25, 0, 0), "jaw": (45, 0, 0),
                    "tail": (25, 0, 0)})
SLAM = merge(BASE, {"hips": (5, 0, 0, -0.04), "thigh.FL": (30, 0, 0), "thigh.FR": (30, 0, 0), "neck": (-15, 0, 0), "jaw": (40, 0, 0)})
make("Taunt", [(1, BASE), (8, REAR), (12, SLAM), (20, REAR), (24, SLAM), (32, BASE)])
# Caudal de Agua: estira el cuello y abre la boca bien grande.
SPIT = merge(BASE, {"neck": (-12, 0, 0), "head": (-8, 0, 0), "jaw": (55, 0, 0), "hips": (-4, 0, 0),
                    "thigh.FL": (-15, 0, 0), "thigh.FR": (-15, 0, 0), "thigh.BL": (15, 0, 0), "thigh.BR": (15, 0, 0)})
make("Water", [(1, BASE), (6, SPIT), (12, merge(SPIT, {"head": (-4, 0, 3)})), (18, merge(SPIT, {"head": (-4, 0, -3)})), (24, SPIT)])
# Caparazón: mete la cabeza y las patas y se agacha.
HIDE = {"hips": (0, 0, 0, -0.18), "neck": (40, 0, 0), "head": (20, 0, 0), "jaw": (0, 0, 0), "tail": (30, 0, 0),
        "thigh.FL": (-40, 0, 30), "thigh.FR": (-40, 0, -30), "thigh.BL": (40, 0, 30), "thigh.BR": (40, 0, -30),
        "shin.FL": (60, 0, 0), "shin.FR": (60, 0, 0), "shin.BL": (-60, 0, 0), "shin.BR": (-60, 0, 0)}
make("Shell", [(1, BASE), (6, HIDE), (14, HIDE), (20, BASE)])
# Aparecer: sale del piso con un rugido.
make("Spawn", [(1, merge(HIDE, {"hips": (0, 0, 0, -0.5)})), (8, merge(REAR, {"hips": (-20, 0, 0, 0.15)})), (14, SLAM), (22, BASE)])
ad.action = None; reset(); bpy.context.scene.frame_set(1)
print("ok")
