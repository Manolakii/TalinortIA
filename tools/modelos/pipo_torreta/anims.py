"""Animaciones de la torreta (las corre comun/rig.py). Las patas buscan dónde apoyar; los engranajes giran engranados."""
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1)); rad = math.radians; at_rest = lambda b: REST[b].translation
HIPS, KNEES, FEET = ([Vector(LEGS[i, k]) * S for i in range(3)] for k in range(3)); OUTW = [Vector(d) for d in DIRS]


def ease(a, b, t): t = max(0.0, min(1.0, (t - a) / (b - a))); return t * t * (3 - 2 * t)


def keys(t, *pts):
    if t <= pts[0][0]: return pts[0][1]
    for (a, u), (b, v) in zip(pts[:-1], pts[1:]):
        if t <= b: return u + (v - u) * ease(a, b, t)
    return pts[-1][1]


def pose(up=0.0, tilt=(0, 0, 0), side=(0, 0), head=(0, 0, 0), back=0.0, spin=0.0, gear=0.0, swing=0.0, feet=None, loose=None):
    """up: cuánto sube el mástil; tilt, head: giros (x, y, z) en grados; back: retroceso; feet: corrimiento de cada pie; loose: patas al aire (giro)."""
    rot = lambda a: Quaternion(Z, rad(a[2])) @ Quaternion(Y, rad(a[1])) @ Quaternion(X, rad(a[0])); M = {"root": REL["root"].copy()}
    def put_(b, q, off=Vector((0, 0, 0))): base = M[BONES[b][0]] @ REL[b]; M[b] = Matrix.Translation(off) @ base @ (RQ[b].inverted() @ q @ RQ[b]).to_matrix().to_4x4()
    put_("mast", rot(tilt), Vector((side[0], side[1], up))); put_("turn", Quaternion()); q_ = M["turn"].to_quaternion() @ RQ["turn"].inverted(); put_("head", rot(head), q_ @ Vector((0, back, 0)))
    put_("barrel", Quaternion(Y, rad(spin))); put_("gear", Quaternion(X, rad(gear))); put_("gear_b", Quaternion(X, rad(-gear * 16 / 12))); put_("gear_top", Quaternion(X, rad(-gear))); put_("gear_low", Quaternion(Vector((-.45, .89, 0)).normalized(), rad(gear))); put_("loops", Quaternion(X, rad(swing)))
    for i in range(3):
        b, c = f"leg.{i + 1}", f"leg_low.{i + 1}"
        if loose is not None: ax = OUTW[i].cross(Z); put_(b, Quaternion(ax, rad(loose[0]))); put_(c, Quaternion(ax, rad(loose[1]))); continue
        hp = (M["mast"] @ REL[b]).translation; to = FEET[i] + (feet[i] if feet else Vector((0, 0, 0))); l1, l2 = (KNEES[i] - HIPS[i]).length, (FEET[i] - KNEES[i]).length; d = to - hp; ln = min(d.length, (l1 + l2) * .9995); d.normalize(); k = max(-1, min(1, (l1 * l1 + ln * ln - l2 * l2) / (2 * l1 * ln)))
        pole = OUTW[i] + Z * .8; pole = (pole - d * pole.dot(d)).normalized(); kn = hp + (d * k + pole * math.sqrt(1 - k * k)) * l1; q = (KNEES[i] - HIPS[i]).rotation_difference(kn - hp); M[b] = Matrix.Translation(hp) @ (q @ RQ[b]).to_matrix().to_4x4(); q = (FEET[i] - KNEES[i]).rotation_difference(hp + d * ln - kn); M[c] = Matrix.Translation(kn) @ (q @ RQ[c]).to_matrix().to_4x4()
    return M


BASE_UP = 0.0


def idle(t):
    w = 2 * math.pi * t / 2.04; return pose(BASE_UP - .006 - .006 * math.sin(w), (.6 * math.sin(w - .4), .5 * math.sin(w), 0), head=(1.6 * math.sin(w - .9), 1.2 * math.sin(w + .6), 0), spin=60 * t / 2.04, gear=360 * t / 2.04, swing=3.0 * math.sin(w - 1.4))


def shoot(t):
    k = ease(-.01, .02, t) * math.exp(-t * 13); return pose(-.006 - .010 * k, (-1.6 * k, 0, 0), head=(-4.2 * k, 1.4 * k, 0), back=.050 * k, spin=300 * ease(-.12, .29, t) - 300 * ease(-.12, .29, 0), gear=45 * t / .29, swing=9 * k)


def walk(t):
    T = 1.29; w = 2 * math.pi * t / T; feet = []
    for i in range(3):
        f = (t / T + i / 3) % 1.0; st_ = .11; feet.append(Vector((0, st_ * (1 - 2 * ease(0, 1, (f - .66) / .34)) * -1 if f > .66 else -st_ + 2 * st_ * f / .66, .09 * math.sin(math.pi * (f - .66) / .34) if f > .66 else 0)))
    return pose(-.020 + .012 * math.cos(3 * w), (3 + 1.5 * math.cos(3 * w), 2.4 * math.sin(w), 0), (.012 * math.sin(w), 0), head=(-2 + 1.6 * math.cos(3 * w - .8), -1.6 * math.sin(w - .5), 0), spin=60 * t / T, gear=360 * t / T, swing=6 * math.sin(3 * w - 1.2), feet=feet)


def deploy(t):
    """Cae plegada, abre las patas de golpe y la cabeza se acomoda."""
    D = .625; low = keys(t, (0, 1), (.10, 1), (.27, -.10), (.38, .06), (.48, 0), (D, 0)); drop = keys(t, (0, 1), (.10, 0), (D, 0)); nod = keys(t, (0, 1), (.12, 1), (.34, -.22), (.46, .08), (D, 0)); f = keys(t, (0, 1), (.08, 1), (.24, 0), (D, 0))
    return pose(-.215 * max(low, -.03 if low < 0 else 0) if low > 0 else .012 * -low / .10, (0, 0, 60 * low if low > 0 else 0), head=(24 * nod, 0, 0), spin=360 * ease(.1, D, t), gear=360 * ease(0, D, t), swing=-16 * nod, feet=[OUTW[i] * (-.05 * f) + Vector((0, 0, .03 * drop)) for i in range(3)])


def down(t):
    """Se le vencen las patas, la cabeza cae para adelante y queda torcida."""
    D = .5; f = ease(0, .26, t) ** 1.5; b = keys(t, (0, 0), (.25, 0), (.33, 1), (.42, 0), (D, 0)); return pose(-.225 * f + .018 * b, (7 * f - 2 * b, -9 * f, 0), (-.02 * f, 0), head=(26 * f - 5 * b, 10 * f, 0), spin=70 * f, gear=120 * f, swing=-22 * f, feet=[OUTW[i] * (.035 * f) for i in range(3)])


ANIMS = [("Idle", idle, 2.04, True), ("Shoot", shoot, .29, False), ("Walk", walk, 1.29, True), ("Deploy", deploy, .625, False), ("Down", down, .5, False)]


def make_all():
    for name, fn, length, loop in ANIMS:
        n = max(1, round(length * FPS)); frames = [fn(length * i / n) for i in range(n + 1)]; act = bpy.data.actions.new(name); act.use_fake_user = True; arm.animation_data_create(); arm.animation_data.action = act; fr = np.arange(n + 1, dtype=np.float32); curves = act.fcurves if hasattr(act, "fcurves") else None
        if curves is None: slot = act.slots.new(id_type="OBJECT", name=arm.name); bag = act.layers.new("Capa").strips.new(type="KEYFRAME").channelbag(slot, ensure=True); arm.animation_data.action_slot = slot; curves = bag.fcurves
        for b in BN:
            last = None; val = []
            for M in frames:
                par = BONES[b][0]; loc, q, _ = (((M[par] @ REL[b]) if par else REL[b]).inverted() @ M[b]).decompose()
                if last and last.dot(q) < 0: q.negate()
                last = q.copy(); val.append((*q, *loc))
            val = np.array(val, np.float32)
            for path, k, col_ in [("rotation_quaternion", i, i) for i in range(4)] + [("location", i, 4 + i) for i in range(3)]:
                c = curves.new(f'pose.bones["{b}"].{path}', index=k); c.keyframe_points.add(n + 1); c.keyframe_points.foreach_set("co", np.stack([fr, val[:, col_]], 1).ravel()); c.keyframe_points.foreach_set("interpolation", [1] * (n + 1)); c.update()
        print(name, n + 1, "cuadros")
    scene.frame_set(0)
