"""Animaciones del Tali nuevo (las corre rig.py). Cada una es una función del tiempo; el saco y la
protuberancia se simulan encima, y todo queda horneado cuadro por cuadro."""
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
rad = math.radians
SOFT = [f"tail{i}" for i in range(1, 6)] + [b for b in BN if b.startswith("hips_coat")]
# Largo de las piernas y punto de apoyo (la pelota del pie), en metros.
P_HIP, P_KNEE, P_ANK, P_BALL = (Vector(q) * S for q in (HIP, KNEE, ANK, BALL))
L1, L2 = (P_KNEE - P_HIP).length, (P_ANK - P_KNEE).length
HEEL = Vector((79, 48, 10)) * S


def ease(a, b, t):
    t = max(0.0, min(1.0, (t - a) / (b - a)))
    return t * t * (3 - 2 * t)


def keys(t, *pts):
    """Curva suave que pasa por (tiempo, valor)."""
    if t <= pts[0][0]: return pts[0][1]
    for (a, u), (b, v) in zip(pts[:-1], pts[1:]):
        if t <= b: return u + (v - u) * ease(a, b, t)
    return pts[-1][1]


class Pose:
    """Giros en ejes del mundo, por hueso, y dónde van la cadera y los pies."""
    def __init__(self):
        self.r = {}; self.hip = Vector((0, 0, 0)); self.feet = {}; self.wind = 0.0; self.floor = False

    def turn(self, bone, x=0.0, y=0.0, z=0.0):
        """x: hacia adelante (+) o atrás; y: ladeo; z: giro a la izquierda (+). En grados."""
        q = Quaternion(Z, rad(z)) @ Quaternion(Y, rad(y)) @ Quaternion(X, rad(x))
        self.r[bone] = q @ self.r.get(bone, Quaternion())
        return self

    def arm(self, s, lift=0.0, out=0.0, bend=0.0, twist=0.0, wrist=0.0, curl=0.0):
        """lift: brazo hacia adelante; out: lo separa del cuerpo; bend: dobla el codo."""
        k = 1 if s == "L" else -1
        self.turn(f"upper_arm.{s}", x=-lift, y=-out * k, z=twist * k)
        self.turn(f"forearm.{s}", x=-bend)
        self.turn(f"hand.{s}", x=-wrist)
        self.turn(f"fingers1.{s}", y=curl * .6 * k); self.turn(f"fingers2.{s}", y=curl * k); self.turn(f"thumb.{s}", y=curl * .3 * k)
        return self


def solve(pose):
    """Matriz de cada hueso en el espacio del esqueleto."""
    M = {}
    for b in BN:
        par = BONES[b][0]
        base = (M[par] @ REL[b]) if par else REL[b].copy()
        if b == "hips": base = Matrix.Translation(pose.hip) @ base
        kn = b.split(".")[0]
        if kn in ("thigh", "shin", "foot", "toe") and b[-1] in pose.feet:
            s = b[-1]; k = 1 if s == "L" else -1
            ank, pitch, yaw, toe = pose.feet[s]
            if kn == "thigh":
                h = base.translation
                d = ank - h; ln = min(d.length, (L1 + L2) * .9995); d.normalize()
                c = max(-1, min(1, (L1 * L1 + ln * ln - L2 * L2) / (2 * L1 * ln)))
                pole = Vector((k * .22, -1, 0)); pole = (pole - d * pole.dot(d)).normalized()
                knee = h + (d * c + pole * math.sqrt(max(0, 1 - c * c))) * L1
                pose._knee = getattr(pose, "_knee", {}); pose._knee[s] = knee
                a, tgt = P_KNEE - P_HIP, knee - h
            elif kn == "shin":
                a, tgt = P_ANK - P_KNEE, ank - base.translation
            if kn in ("thigh", "shin"):
                a = Vector((a.x * k, a.y, a.z))
                q = a.rotation_difference(tgt)
                rot = (q @ RQ[b]).to_matrix().to_4x4()
            else:
                extra = pitch if kn == "foot" else pitch + toe
                rot = ((Quaternion(Z, rad(yaw * k)) @ Quaternion(X, rad(extra))) @ RQ[b]).to_matrix().to_4x4()
            M[b] = Matrix.Translation(base.translation) @ rot
            continue
        q = pose.r.get(b)
        if q is not None:
            # Giro en ejes del mundo de reposo, llevado al hueso.
            base = base @ (RQ[b].inverted() @ q @ RQ[b]).to_matrix().to_4x4()
        M[b] = base
    return M


def foot_at(s, x, y, pitch=0.0, lift=0.0, yaw=0.0, toe=0.0):
    """Pie apoyado en (x, y) medido en la pelota del pie. pitch > 0: talón arriba (gira sobre la pelota); < 0: punta arriba (sobre el talón)."""
    k = 1 if s == "L" else -1
    piv = P_BALL if pitch >= 0 else HEEL
    ref = Vector((x, y, 0)) + Vector((piv.x - P_BALL.x, piv.y - P_BALL.y, piv.z + lift))
    a = P_ANK - piv
    a = Quaternion(X, rad(pitch)) @ a
    p = ref + a
    return (Vector((p.x * k, p.y, p.z)), pitch, yaw, toe if toe else (-pitch if pitch > 0 and lift < .02 else 0.0))


REST_FOOT = (P_BALL.x, P_BALL.y)


def gait(p, t, T, duty, speed, width, height, heel, strike):
    """Pasos: mientras apoya, el pie va hacia atrás justo a la velocidad del suelo (no patina)."""
    span = speed * duty * T
    for s, off in (("L", 0.0), ("R", 0.5)):
        f = (t / T + off) % 1.0
        front, back = P_BALL.y * .0 - span / 2 - .03, span / 2 - .03
        if f < duty:
            u = f / duty
            y = front + (back - front) * u
            pitch = -strike * (1 - ease(0, .22, u)) + heel * ease(.45, 1.0, u) ** 1.3
            p.feet[s] = foot_at(s, width, y, pitch)
        else:
            u = (f - duty) / (1 - duty)
            y = back + (front - back) * ease(0, 1, u)
            pitch = heel * (1 - ease(0, .55, u)) * (1 + .25 * math.sin(math.pi * min(1, u * 2))) - strike * ease(.6, 1, u)
            p.feet[s] = foot_at(s, width, y, pitch, height * math.sin(math.pi * u) ** 1.0 + 1e-4, 0, 12 * math.sin(math.pi * u))


def idle(t):
    p = Pose(); w = 2 * math.pi / 4.0
    br = math.sin(w * 2 * t); sway = math.sin(w * t)
    p.hip = Vector((.012 * sway, .004, -.014 - .004 * br))
    p.turn("hips", y=1.2 * sway, z=1.5 * sway)
    p.turn("spine", x=2 + .6 * br, y=-1.0 * sway); p.turn("chest", x=1.5 - 1.3 * br, z=-2.0 * sway)
    look = keys(t, (0, 0), (.9, 0), (1.25, 13), (2.0, 13), (2.35, -9), (3.1, -9), (3.5, 0), (4, 0))
    p.turn("neck", x=1.5 + .8 * br, z=look * .35)
    p.turn("head", x=-1.5 - 1.0 * br + abs(look) * .15, y=2.0 * sway - look * .15, z=look * .65)
    for s, k in (("L", 1), ("R", -1)):
        p.arm(s, 3 + 1.5 * math.sin(w * 2 * t - .6), -7 + 1.0 * br, 14 + 2.0 * math.sin(w * 2 * t - .9), 0, 4, 6 + 4 * math.sin(w * t + k))
        p.feet[s] = foot_at(s, REST_FOOT[0], REST_FOOT[1])
        blink = max(ease(b, b + .07, t) - ease(b + .10, b + .22, t) for b in (.8, 2.2, 3.2))
        p.turn(f"lid.{s}", x=62 * blink)
    return p


def walk(t):
    T = .8; p = Pose(); a = 2 * math.pi * t / T
    p.wind = .35
    gait(p, t, T, .56, 2.0, .15, .07, 38, 16)
    p.hip = Vector((.022 * math.cos(a - .9), -.01, -.062 + .016 * math.cos(2 * a - 1.4)))
    p.turn("hips", x=4, y=3.0 * math.cos(a - .9), z=7 * math.cos(a))
    p.turn("spine", x=2, z=-4 * math.cos(a)); p.turn("chest", x=3 + 1.2 * math.cos(2 * a), y=-2.5 * math.cos(a - .9), z=-9 * math.cos(a))
    p.turn("neck", x=3, z=3 * math.cos(a)); p.turn("head", x=-7 - 2 * math.cos(2 * a - .6), y=2.5 * math.cos(a), z=3 * math.cos(a))
    for s, k in (("L", 1), ("R", -1)):
        p.arm(s, 4 - 26 * k * math.cos(a), -6, 24 - 12 * k * math.cos(a - .4), 0, 6 * k * math.cos(a - .9), 10)
    return p


def run(t):
    T = .6; p = Pose(); a = 2 * math.pi * t / T
    p.wind = 1.0
    gait(p, t, T, .30, 4.3, .125, .17, 58, 8)
    p.hip = Vector((.014 * math.cos(a - .6), -.03, -.085 - .034 * math.cos(2 * a - 1.9)))
    p.turn("hips", x=9, y=3.5 * math.cos(a - .6), z=10 * math.cos(a))
    p.turn("spine", x=6, z=-6 * math.cos(a)); p.turn("chest", x=7 + 2 * math.cos(2 * a - .5), y=-3 * math.cos(a - .6), z=-14 * math.cos(a))
    p.turn("neck", x=0, z=5 * math.cos(a)); p.turn("head", x=-17 - 3.5 * math.cos(2 * a - 1.2), y=4 * math.cos(a), z=5 * math.cos(a))
    for s, k in (("L", 1), ("R", -1)):
        c = math.cos(a - .15)
        # Corre medio torpe: codos afuera y manos sueltas.
        p.arm(s, 6 - 42 * k * c, 6 + 5 * math.sin(2 * a), 72 - 16 * k * math.cos(a - .5), 0, 12 * k * math.cos(a - 1.2), 16)
    return p


def throw(t):
    p = Pose()
    wind = keys(t, (0, 0), (.07, 1), (.12, .75), (.21, 0), (.6, 0)); hit = keys(t, (0, 0), (.08, 0), (.21, 1), (.30, .9), (.6, 0))
    p.hip = Vector((-.02 * wind, .05 * wind - .10 * hit, -.02 * wind - .05 * hit))
    p.turn("hips", x=-4 * wind + 9 * hit, z=-16 * wind + 17 * hit)
    p.turn("spine", x=-5 * wind + 7 * hit, z=-10 * wind + 9 * hit); p.turn("chest", x=-8 * wind + 11 * hit, y=6 * wind - 6 * hit, z=-20 * wind + 21 * hit)
    p.turn("neck", z=12 * wind - 14 * hit); p.turn("head", x=4 * wind - 12 * hit, z=22 * wind - 24 * hit)
    p.arm("R", keys(t, (0, 3), (.07, -58), (.13, 60), (.21, 96), (.30, 62), (.6, 3)), 18 * wind - 4 * hit, keys(t, (0, 14), (.07, 92), (.13, 58), (.21, 8), (.36, 26), (.6, 14)), 0,
          -25 * wind + 28 * hit, 55 * wind - 12 * hit)
    p.arm("L", 58 * wind - 38 * hit, 10 * wind + 14 * hit, 14 + 22 * wind + 24 * hit, 0, 0, 10)
    p.feet["L"] = foot_at("L", REST_FOOT[0], REST_FOOT[1] - .20 * keys(t, (0, 0), (.12, 1), (.34, 1), (.6, 0)), 0, .05 * math.sin(math.pi * ease(0, .13, t)) + .04 * math.sin(math.pi * ease(.36, .6, t)))
    p.feet["R"] = foot_at("R", REST_FOOT[0], REST_FOOT[1] + .05 * ease(0, .06, t) * (1 - ease(.4, .6, t)), 34 * hit)
    return p


def dodge(t):
    """Tropezón: se va de boca, revolea los brazos y se acomoda."""
    D = .37; p = Pose(); u = t / D
    dive = keys(u, (0, 0), (.28, 1), (.5, .85), (1, 0)); flail = keys(u, (0, 0), (.3, .5), (.55, 1), (.75, .6), (1, 0))
    p.wind = 1.2 * ease(0, .3, u) * (1 - ease(.55, .95, u))
    p.hip = Vector((.03 * math.sin(6 * u), -.05 * dive, -.17 * dive))
    p.turn("hips", x=24 * dive, y=7 * math.sin(7 * u) * (1 - u)); p.turn("spine", x=13 * dive); p.turn("chest", x=16 * dive - 9 * flail, y=-9 * flail, z=10 * flail)
    p.turn("neck", x=-8 * dive); p.turn("head", x=-26 * dive + 8 * flail, y=8 * flail)
    p.arm("R", 3 + 70 * dive + 62 * flail, 10 * dive + 26 * flail, 14 + 28 * dive, 0, 20 * flail, -8)
    p.arm("L", 3 + 95 * dive - 25 * flail, 12 * dive + 38 * flail, 14 + 34 * dive, 0, -15 * flail, -8)
    f1 = keys(u, (0, 0), (.22, -.34), (.5, .10), (.75, .16), (1, 0)); f2 = keys(u, (0, 0), (.25, .30), (.55, -.30), (.8, -.10), (1, 0))
    p.feet["L"] = foot_at("L", REST_FOOT[0], REST_FOOT[1] + f1, 40 * keys(u, (0, 0), (.45, 1), (.7, 1), (1, 0)), .07 * math.sin(math.pi * ease(0, .24, u)) + .06 * math.sin(math.pi * ease(.68, 1, u)))
    p.feet["R"] = foot_at("R", REST_FOOT[0], REST_FOOT[1] + f2, 52 * keys(u, (0, 0), (.2, 1), (.42, .7), (.58, 0), (1, 0)), .13 * math.sin(math.pi * ease(.2, .58, u)) + .05 * math.sin(math.pi * ease(.75, 1, u)))
    return p


def call(t):
    """Llamado Salvaje: toma aire, brazos en V y grito al cielo."""
    D = .63; p = Pose(); u = t / D
    dip = keys(u, (0, 0), (.13, 1), (.28, 0), (1, 0)); up = keys(u, (0, 0), (.11, 0), (.30, 1), (.68, 1), (1, 0)); sh = math.sin(t * 62) * up
    p.hip = Vector((0, .02 * up, -.09 * dip - .02 * up + .012 * up))
    p.turn("hips", x=6 * dip - 5 * up); p.turn("spine", x=8 * dip - 8 * up); p.turn("chest", x=10 * dip - 13 * up + .8 * sh)
    p.turn("neck", x=6 * dip - 12 * up); p.turn("head", x=8 * dip - 24 * up + 1.2 * sh)
    for s in "LR":
        p.arm(s, 3 - 12 * dip + 150 * up, 6 * dip + 14 * up + 1.5 * sh, 14 + 40 * dip + 8 * up, 0, -14 * up, 30 * dip - 26 * up)
        p.feet[s] = foot_at(s, REST_FOOT[0], REST_FOOT[1], 0); p.turn(f"lid.{s}", x=60 * up)
    return p


def down(t):
    """Se desploma de cara al piso, con los ojos cerrados."""
    D = .6; p = Pose(); p.floor = True
    f = ease(0, .30, t) ** 1.7; bounce = keys(t, (0, 0), (.29, 0), (.38, 1), (.48, 0), (.6, 0)); kn = keys(t, (0, 0), (.14, 1), (.30, .12), (.6, .06))
    p.hip = Vector((0, .02 - .10 * f, -.915 * f + .215 * f + .035 * bounce - .10 * kn * (1 - f)))
    p.turn("hips", x=84 * f, z=5 * f); p.turn("spine", x=3 * f - 4 * bounce); p.turn("chest", x=2 * f - 6 * bounce, z=-4 * f)
    p.turn("neck", x=-6 * f - 4 * bounce); p.turn("head", x=-14 * f - 9 * bounce, z=42 * f)
    p.arm("R", 3 + 128 * f, 22 * f, 14 + 30 * f, 0, 10 * f, -10 * f); p.arm("L", 3 + 60 * f, 30 * f, 14 + 48 * f, 0, 0, -10 * f)
    p.turn("thigh.L", x=-34 * kn + 2 * f, y=-5 * f); p.turn("thigh.R", x=-28 * kn - 1 * f, y=6 * f)
    p.turn("shin.L", x=58 * kn + 4 * f); p.turn("shin.R", x=52 * kn + 9 * f)
    for s in "LR": p.turn(f"foot.{s}", x=52 * f); p.turn(f"lid.{s}", x=62 * ease(.05, .2, t))
    return p


# ---------------------------------------------------------------- saco y protuberancia
CHAIN_LIST = [([f"hips_coat_{nm}_{j}" for j in (1, 2, 3)], "coat") for nm, _ in CHAINS] + [([f"tail{i}" for i in range(1, 6)], "tail")]


def closest(a, b, q):
    d = b - a; t = max(0.0, min(1.0, (q - a).dot(d) / max(d.length_squared, 1e-9)))
    return a + d * t


def simulate(fn, length, loop):
    """Puntas de cada hueso como resortes: siguen al cuerpo con retraso, caen y no atraviesan las piernas."""
    n = max(1, round(length * FPS)); sub = 6; dt = 1.0 / FPS / sub
    state, frames = None, []
    total = n * 4 if loop else n
    lead = 0 if loop else 24          # las que no son en loop arrancan ya asentadas
    for i in range(-lead * sub, total * sub + 1):
        t = max(i, 0) * dt
        t = (t % length) if loop else min(t, length)
        pose = fn(t); M = solve(pose)
        if state is None:
            state = {}
            for bs_, _k in CHAIN_LIST:
                for b in bs_:
                    tip = M[b] @ Vector((0, ad.bones[b].length, 0)); state[b] = [tip.copy(), Vector((0, 0, 0))]
        legs = []
        for s in "LR":
            legs.append((M[f"thigh.{s}"].translation, M[f"shin.{s}"].translation, .088, .08)); legs.append((M[f"shin.{s}"].translation, M[f"foot.{s}"].translation, .08, .066))
        body_ax = (M["hips"].translation, M["neck"].translation)
        up_body = (body_ax[1] - body_ax[0]).normalized()
        for bs_, kd in CHAIN_LIST:
            parent = BONES[bs_[0]][0]; prev = M[parent]
            for j, b in enumerate(bs_):
                rest_m = prev @ REL[b]; L = ad.bones[b].length
                head_, goal = rest_m.translation, rest_m @ Vector((0, L, 0))
                pos_, vel = state[b]
                if kd == "coat":
                    k, damp, g, w = (170, 95, 70)[j], 12.0, 2.2 + 7.0 * pose.floor, 6.5 + 3.5 * j
                else:
                    k, damp, g, w = (520, 380, 300, 240, 190)[j], 19.0, 1.4 + 9.0 * pose.floor, 1.5 + 2.2 * j
                acc = (goal - pos_) * k - vel * damp + Vector((0, w * pose.wind * (1 + .22 * math.sin(t * 2 * math.pi / length * (3 if loop else 5) + j + len(b))), -g))
                vel = vel + acc * dt; new = pos_ + vel * dt
                if kd == "coat":
                    out = goal - closest(M["hips"].translation, M["hips"] @ Vector((0, -1, 0)), goal)
                    out.x *= 2.2          # las puntas de adelante se abren a los costados, no para arriba
                    out.z = 0
                    for a, c, r1, r2 in legs:
                        q = closest(a, c, new); d = new - q; r = r1 + .012
                        if d.length < r:
                            o = d if d.dot(out) > 0 else out
                            o = o.normalized() * .55 + out.normalized() * .45
                            new = q + o.normalized() * r
                else:
                    q = closest(body_ax[0], body_ax[1], new); d = new - q; r = .165 if j > 1 else .13
                    if d.length < r: new = q + d.normalized() * r
                if pose.floor and new.z < .035: new.z = .035
                d = new - head_; new = head_ + d.normalized() * L
                # Nunca se dobla más de lo que la tela da.
                lim = rad(40 if kd == "coat" else (12, 16, 20, 22, 24)[j]); dg = goal - head_
                an = dg.angle(new - head_, 0)
                if an > lim: new = head_ + (Quaternion(dg.cross(new - head_).normalized(), lim) @ dg)
                state[b] = [new, (new - pos_) / dt]
                q = (rest_m.to_quaternion() @ Y).rotation_difference(new - head_)
                m_ = (q @ rest_m.to_quaternion()).to_matrix().to_4x4(); m_.translation = head_
                M[b] = m_; prev = m_
        if i >= 0 and i % sub == 0: frames.append(M)
    if not loop: return frames
    frames = frames[-(n + 1):]; frames[-1] = frames[0]
    return frames


def bake(name, fn, length, loop):
    frames = simulate(fn, length, loop)
    act = bpy.data.actions.new(name); act.use_fake_user = True
    arm.animation_data_create(); arm.animation_data.action = act
    last = {}
    for i, M in enumerate(frames):
        for b in BN:
            par = BONES[b][0]
            basis = ((M[par] @ REL[b]) if par else REL[b]).inverted() @ M[b]
            loc, q, _ = basis.decompose()
            if b in last and last[b].dot(q) < 0: q.negate()
            last[b] = q
            bone = pb[b]; bone.rotation_quaternion = q
            bone.keyframe_insert("rotation_quaternion", frame=i)
            if b == "hips":
                bone.location = loc; bone.keyframe_insert("location", frame=i)
    print(name, len(frames), "cuadros")


def make_all():
    only = os.environ.get("ANIMS", "").split(",") if os.environ.get("ANIMS") else None
    for name, fn, length, loop in (("Idle", idle, 4.0, True), ("Walk", walk, .8, True), ("Run", run, .6, True), ("Throw", throw, .6, False),
                                   ("Dodge", dodge, 11 / 30, False), ("Call", call, 19 / 30, False), ("Down", down, .6, False)):
        if only is None or name in only: bake(name, fn, length, loop)
    scene.frame_set(0)
