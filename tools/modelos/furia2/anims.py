"""Animaciones de la Furia (las corre rig.py, después de las del Tali normal, de donde salen Pose, solve,
gait, bake y el sistema del tapado). Los momentos en que pega cada golpe los marca el juego: no moverlos."""
HEEL = Vector((102, 62, 6)) * S
SWAY, WAVE, SWEEP = SWAY * .55, WAVE * .7, SWEEP * .8       # cuero grueso: se mueve menos que el tapado
OPEN_MAX = OPEN_MAX * .8
REST_FOOT = (P_BALL.x, P_BALL.y)
TAIL_R = [float(r) * S for r in h["tail"][:, 3]]


def stand(p, hip=(0, 0, 0), wide=0.0, **pitch):
    """Los dos pies apoyados."""
    p.hip = Vector(hip)
    for s in "LR": p.feet[s] = foot_at(s, REST_FOOT[0] + wide, REST_FOOT[1], pitch.get(s, 0))
    return p


def idle(t):
    T = 2.6; p = Pose(); a = 2 * math.pi * t / T
    br, sw = math.sin(a), math.sin(a - .7)
    stand(p, (.010 * sw, .0, -.030 - .008 * br))
    p.turn("hips", y=.8 * sw); p.turn("spine", x=3 + 1.0 * br); p.turn("chest", x=4 - 2.2 * br, z=1.5 * sw)
    p.turn("neck", x=1.5 * br, z=-1.5 * sw); p.turn("head", x=-3 + 2.0 * math.sin(a - .5), z=-2.5 * sw); p.turn("jaw", x=2.5 + 3.0 * math.sin(a - .3))
    for s, k in (("L", 1), ("R", -1)):
        p.arm(s, 4 + 2.0 * math.sin(a - .6), 3 + 2.2 * br, 6 + 3 * math.sin(a - .8), 0, 4, 8 + 9 * math.sin(a - 1.1 + .5 * k))
    p.tail = (0, 5, 9, 0)
    return p


def walk(t):
    T = .84; p = Pose(); a = 2 * math.pi * t / T
    p.wind = .35
    gait(p, t, T, .56, 2.0, .245, .10, 30, 5)
    p.hip = Vector((.034 * math.cos(a - .9), -.02, -.105 + .020 * math.cos(2 * a - 1.4)))
    p.turn("hips", x=5, y=3.5 * math.cos(a - .9), z=8 * math.cos(a))
    p.turn("spine", x=3, z=-4 * math.cos(a)); p.turn("chest", x=5 + 1.5 * math.cos(2 * a), y=-3 * math.cos(a - .9), z=-10 * math.cos(a))
    p.turn("neck", x=-3, z=3 * math.cos(a)); p.turn("head", x=-7 - 2 * math.cos(2 * a - .7), z=3 * math.cos(a)); p.turn("jaw", x=3 + 2 * math.cos(2 * a - 1.0))
    for s, k in (("L", 1), ("R", -1)):
        p.arm(s, 5 - 23 * k * math.cos(a), 5, 14 - 10 * k * math.cos(a - .4), 4, 6 * k * math.cos(a - .9), 14)
    p.tail = (8, 12, 14, 0)
    return p


def run(t):
    """Carrera de bestia: inclinada, con los cuernos adelante, brazos abiertos y la cola de contrapeso."""
    T = .62; p = Pose(); a = 2 * math.pi * t / T
    p.wind = .9
    gait(p, t, T, .30, 4.3, .225, .22, 42, 3)
    p.hip = Vector((.022 * math.cos(a - .6), -.05, -.135 - .042 * math.cos(2 * a - 1.9)))
    p.turn("hips", x=15, y=4 * math.cos(a - .6), z=11 * math.cos(a))
    p.turn("spine", x=9 + 2 * math.cos(2 * a - .3), z=-6 * math.cos(a)); p.turn("chest", x=10 + 3 * math.cos(2 * a - .6), y=-4 * math.cos(a - .6), z=-16 * math.cos(a))
    p.turn("neck", x=-10, z=5 * math.cos(a)); p.turn("head", x=-17 - 4 * math.cos(2 * a - 1.3), z=6 * math.cos(a)); p.turn("jaw", x=8 + 4 * math.cos(2 * a - 1.6))
    for s, k in (("L", 1), ("R", -1)):
        c = math.cos(a - .15)
        p.arm(s, 6 - 44 * k * c, 11 + 4 * math.sin(2 * a), 34 - 24 * k * math.cos(a - .5), 8, 12 * k * math.cos(a - 1.2), 24)
    p.tail = (30, 11, 20, 4)
    return p


def charge(t):
    """Embestida: baja los cuernos, mete los hombros y sale disparada."""
    D = .4167; p = Pose(); u = t / D
    go = keys(u, (0, 0), (.16, 1), (.62, 1), (1, 0)); st_ = keys(u, (0, 0), (.14, -1), (.42, 1), (.68, .5), (1, 0))
    p.wind = 1.0 * ease(0, .25, u) * (1 - ease(.6, 1, u))
    p.hip = Vector((0, -.12 * go, -.19 * go))
    p.turn("hips", x=24 * go, z=-8 * go); p.turn("spine", x=13 * go, z=-5 * go); p.turn("chest", x=15 * go, z=-12 * go, y=5 * go)
    p.turn("neck", x=4 * go, z=9 * go); p.turn("head", x=3 * go, z=12 * go); p.turn("jaw", x=11 * go)
    p.arm("L", 4 + 34 * go, 12 * go, 6 + 78 * go, -14 * go, 0, 8 + 30 * go); p.arm("R", 4 - 46 * go, 24 * go, 6 + 30 * go, 0, 0, 8 + 26 * go)
    p.feet["L"] = foot_at("L", REST_FOOT[0], REST_FOOT[1] - .34 * st_, 26 * max(0, -st_), .09 * math.sin(math.pi * ease(.12, .44, u)) + .05 * math.sin(math.pi * ease(.68, 1, u)))
    p.feet["R"] = foot_at("R", REST_FOOT[0], REST_FOOT[1] + .36 * st_, 40 * max(0, st_), .10 * math.sin(math.pi * ease(.0, .16, u)) + .06 * math.sin(math.pi * ease(.66, 1, u)))
    p.tail = (20 + 14 * go, 4, 4, 0)     # casi siempre sale corriendo: la cola ya viene levantada
    return p


def down(t):
    D = .6; p = Pose(); p.floor = True
    f = ease(0, .30, t) ** 1.7; bounce = keys(t, (0, 0), (.29, 0), (.38, 1), (.48, 0), (.6, 0)); kn = keys(t, (0, 0), (.14, 1), (.30, .12), (.6, .06))
    p.hip = Vector((0, .05 - .08 * f, -.80 * f + .16 * f + .035 * bounce - .08 * kn * (1 - f)))
    p.turn("hips", x=82 * f, z=5 * f); p.turn("spine", x=4 * f - 4 * bounce); p.turn("chest", x=2 * f - 6 * bounce, z=-4 * f)
    p.turn("neck", x=-22 * f - 4 * bounce); p.turn("head", x=-34 * f - 7 * bounce, z=26 * f, y=12 * f); p.turn("jaw", x=9 * f)
    p.arm("R", 4 + 118 * f, 14 * f, 6 + 24 * f, 0, 10 * f, 8); p.arm("L", 4 + 46 * f, 26 * f, 6 + 40 * f, 0, 0, 8)
    p.turn("thigh.L", x=-30 * kn + 4 * f, y=-4 * f); p.turn("thigh.R", x=-24 * kn, y=5 * f); p.turn("shin.L", x=50 * kn + 2 * f); p.turn("shin.R", x=44 * kn + 8 * f)
    for s in "LR": p.turn(f"foot.{s}", x=34 * f)
    p.tail = (0, 0, 0, 0); p.fall = f
    return p


def swipe(side):
    """Zarpazo: carga corta y cruza el brazo entero. Pega a los 0,115 s."""
    k = 1 if side == "L" else -1; off = "R" if side == "L" else "L"

    def fn(t):
        p = Pose(); wind = keys(t, (0, 0), (.05, 1), (.115, 0), (.5, 0)); hit = keys(t, (0, 0), (.045, 0), (.115, .62), (.17, 1), (.27, .92), (.5, 0))
        stand(p, (.03 * k * wind - .05 * k * hit, .03 * wind - .13 * hit, -.05 * wind - .10 * hit), .02 * (wind + hit), **{side: 22 * hit})
        step = keys(t, (0, 0), (.12, 1), (.30, 1), (.5, 0))
        p.feet[off] = foot_at(off, REST_FOOT[0] + .03 * step, REST_FOOT[1] - .20 * step, 0, .07 * math.sin(math.pi * ease(0, .12, t)) + .05 * math.sin(math.pi * ease(.32, .5, t)))
        p.turn("hips", x=8 * hit, z=k * (12 * wind - 18 * hit)); p.turn("spine", x=6 * hit, z=k * (8 * wind - 13 * hit)); p.turn("chest", x=-5 * wind + 9 * hit, y=-6 * k * wind + 9 * k * hit, z=k * (16 * wind - 25 * hit))
        p.turn("neck", z=-k * (12 * wind - 16 * hit)); p.turn("head", x=-3 * wind - 8 * hit, z=-k * (20 * wind - 26 * hit)); p.turn("jaw", x=16 * max(wind, hit))
        lift = keys(t, (0, 4), (.05, 88), (.115, 84), (.17, 66), (.27, 52), (.5, 4)); tw = keys(t, (0, 0), (.05, 58), (.115, -6), (.17, -52), (.27, -58), (.5, 0))
        p.arm(side, lift, 16 * wind, keys(t, (0, 6), (.05, 44), (.115, 2), (.17, 8), (.27, 22), (.5, 6)), tw, keys(t, (0, 4), (.05, -30), (.115, 6), (.2, 26), (.5, 4)), keys(t, (0, 8), (.05, -22), (.14, 4), (.27, 34), (.5, 8)))
        p.arm(off, 4 - 34 * hit + 24 * wind, 16 * hit + 6 * wind, 6 + 46 * hit + 26 * wind, 0, 0, 24)
        p.tail = (8 * hit, 0, 0, 24 * k * (hit - .6 * wind))
        return p
    return fn


def claw3(t):
    """El tercero: los dos brazos arriba y abajo, contra el piso. Pega a los 0,135 s."""
    p = Pose(); wind = keys(t, (0, 0), (.065, 1), (.135, 0), (.58, 0)); hit = keys(t, (0, 0), (.06, 0), (.135, 1), (.33, .92), (.583, 0))
    stand(p, (0, .05 * wind - .05 * hit, .02 * wind - .42 * hit), .09 * hit, L=16 * wind, R=16 * wind)
    p.turn("hips", x=-6 * wind + 30 * hit); p.turn("spine", x=-9 * wind + 21 * hit); p.turn("chest", x=-14 * wind + 21 * hit)
    p.turn("neck", x=-6 * wind - 20 * hit); p.turn("head", x=-10 * wind - 34 * hit); p.turn("jaw", x=20 * max(wind, hit))
    for s in "LR":
        p.arm(s, keys(t, (0, 4), (.065, 164), (.10, 128), (.135, 62), (.33, 62), (.583, 4)), 12 * wind + 3 * hit, keys(t, (0, 6), (.065, 46), (.135, -8), (.33, -4), (.583, 6)), -6 * hit, -22 * wind + 10 * hit, 26 * wind + 4 * hit)
    p.tail = (26 * hit - 8 * wind, 0, 0, 0)
    return p


def slam(t):
    """Aplastón: salta con los puños arriba y los clava en el piso a los 0,525 s (0,63 de su largo)."""
    D = .8333; p = Pose(); H = D * .63
    dip = keys(t, (0, 0), (.06, 1), (.15, 0), (D, 0)); air = keys(t, (0, 0), (.07, 0), (.17, 1), (.42, 1), (H, 0), (D, 0)); hit = keys(t, (0, 0), (.43, 0), (H, 1), (H + .14, .95), (D, 0))
    stand(p, (0, -.02 * hit + .03 * air, -.16 * dip + .05 * air - .47 * hit), .10 * hit)
    p.turn("hips", x=12 * dip - 8 * air + 34 * hit); p.turn("spine", x=8 * dip - 10 * air + 22 * hit); p.turn("chest", x=10 * dip - 18 * air + 20 * hit)
    p.turn("neck", x=-6 * dip - 4 * air - 22 * hit); p.turn("head", x=-8 * dip + 6 * air - 36 * hit); p.turn("jaw", x=6 + 18 * max(air, hit) - 4)
    for s, k in (("L", 1), ("R", -1)):
        p.arm(s, 4 - 40 * dip + 164 * air + 62 * hit, 10 * dip + 12 * air + 4 * hit, 6 + 20 * dip + 52 * air - 14 * hit, -6 * hit, -16 * air + 8 * hit, 60 * max(air, hit))
        # En el aire las piernas se recogen; al caer, abiertas y firmes.
        p.feet[s] = foot_at(s, REST_FOOT[0] + .05 * hit + .03 * air, REST_FOOT[1] + (.05 + .09 * k) * air, 34 * air + 20 * dip * 0, .24 * air + 1e-4)
    p.wind = .5 * air; p.tail = (-6 * dip + 22 * air + 26 * hit, 0, 0, 0)
    return p


def toss(t):
    """Revoleo: agarra (0,1), lo levanta (0,275) y lo revolea para adelante (hasta 0,86)."""
    D = .9167; p = Pose()
    grab = keys(t, (0, 0), (.10, 1), (.26, 0), (D, 0)); hold = keys(t, (0, 0), (.12, 0), (.275, 1), (.52, 1), (.68, 0), (D, 0)); back = keys(t, (0, 0), (.38, 0), (.52, 1), (.62, .3), (.68, 0), (D, 0))
    hit = keys(t, (0, 0), (.54, 0), (.70, 1), (.80, .9), (D, 0)); sh = math.sin(t * 58) * hold
    stand(p, (0, -.10 * grab + .06 * back - .14 * hit, -.24 * grab - .05 * hold - .14 * hit), .05 * max(grab, hold, hit))
    p.turn("hips", x=20 * grab - 5 * hold - 4 * back + 15 * hit); p.turn("spine", x=16 * grab - 6 * hold - 6 * back + 14 * hit); p.turn("chest", x=18 * grab - 9 * hold - 9 * back + 17 * hit + .8 * sh)
    p.turn("neck", x=-14 * grab - 6 * hold - 8 * hit); p.turn("head", x=-22 * grab - 12 * hold - 20 * hit); p.turn("jaw", x=6 * grab + 14 * hold + 22 * hit)
    for s in "LR":
        p.arm(s, keys(t, (0, 4), (.10, 62), (.275, 172), (.52, 186), (.70, 92), (.80, 66), (D, 4)), 12 * grab + 5 * hold, keys(t, (0, 6), (.10, 20), (.275, 26), (.52, 44), (.70, 2), (D, 6)),
              -8 * grab, 10 * grab - 58 * hold + 20 * hit, 30 * grab - 26 * hold - 20 * hit + 1.5 * sh)
    p.tail = (22 * grab + 6 * hold + 24 * hit, 0, 0, 0)
    return p


def roar(t):
    """Rugido: se encoge, abre el pecho y los brazos y ruge al cielo."""
    D = .75; p = Pose(); u = t / D
    dip = keys(u, (0, 0), (.13, 1), (.28, 0), (1, 0)); up = keys(u, (0, 0), (.11, 0), (.30, 1), (.74, 1), (1, 0)); sh = math.sin(t * 66) * up
    stand(p, (0, .03 * up - .03 * dip, -.15 * dip - .05 * up), .05 * up)
    p.turn("hips", x=8 * dip - 4 * up); p.turn("spine", x=11 * dip - 9 * up); p.turn("chest", x=15 * dip - 17 * up + .9 * sh)
    p.turn("neck", x=8 * dip - 14 * up); p.turn("head", x=8 * dip - 22 * up + 1.4 * sh, z=1.2 * sh); p.turn("jaw", x=27 * up - 3 * dip)
    for s in "LR":
        p.arm(s, 4 + 26 * dip - 10 * up, 4 * dip + 40 * up + 1.2 * sh, 6 + 54 * dip + 44 * up, 26 * up - 20 * dip, -18 * up, 46 * dip - 24 * up)
    p.tail = (18 * up, 0, 0, 10 * math.sin(t * 20) * up)
    return p


# ---------------------------------------------------------------- cola
def tail_frames(fn, length, n, loop, Ms):
    """Cuelga de la cadera, la sigue con retraso y ondula: p.tail = (levantada, vaivén al costado, onda, giro)."""
    at = lambda t: fn(t % length if loop else max(0.0, min(length, t)))
    q0 = RQ["hips"].inverted()
    lag = [.02 + .030 * j for j in range(TAIL_N)]
    for i, M in enumerate(Ms):
        t = i / FPS; ph = 2 * math.pi * t / length; prev = M["hips"]
        for j in range(TAIL_N):
            b = f"hips_tail_{j + 1}"; pz = at(t - lag[j] * (1 if not loop else .8)); lift, sway, wave, turn_ = pz.tail
            hq = solve(pz)["hips"].to_quaternion() @ q0; f = hq @ Vector((0, -1, 0)); fall = getattr(pz, "fall", 0.0)
            yaw = Quaternion(Z, math.atan2(f.x, -f.y)); keep = max((.55, .30, .12, 0, 0, 0, 0)[j], fall * .9)
            base = yaw.slerp(hq, keep)
            share = (.55, .85, 1.0, .95, .75, .5, .25)[j]
            side = (sway * .55 * math.sin(ph - .55 * j) * (.35 + .16 * j) + wave * .5 * math.sin(ph - .62 * j - .5) * (j / TAIL_N) + turn_ * (.35 + .13 * j)) if loop else turn_ * (.35 + .13 * j)
            bob = 2.5 * math.sin(2 * ph - .7 * j) * (1 if loop and fn is not idle else .4) if loop else 0.0
            q = Quaternion(Z, rad(side)) @ base @ Quaternion(X, rad(lift * share + bob * share)) @ RQ[b]
            head_ = (prev @ REL[b]).translation; ln = ad.bones[b].length
            if fall > 0:                                         # caída: la punta también se apoya
                d_ = q @ Y; q = d_.rotation_difference(Vector((d_.x, d_.y, d_.z * (1 - .92 * fall))).normalized()) @ q
            for _ in range(60):                                  # nunca atraviesa el piso
                if (head_ + q @ Vector((0, ln, 0))).z >= TAIL_R[j + 1] * .95 or fall > .5 and (head_ + q @ Vector((0, ln, 0))).z >= .03: break
                q = Quaternion((yaw @ X), rad(1.5)) @ q
            prev = q.to_matrix().to_4x4(); prev.translation = head_; M[b] = prev


def simulate(fn, length, loop):
    n = max(1, round(length * FPS))
    Ms = coat_frames(fn, length, n if loop else n + 1, loop)
    tail_frames(fn, length, len(Ms), loop, Ms)
    # Se suaviza en el tiempo: el tope del piso podía dar saltitos.
    for _ in range(2):
        for j in range(TAIL_N):
            b = f"hips_tail_{j + 1}"; qs = [M[b].to_quaternion() for M in Ms]; N_ = len(qs)
            new = []
            for i in range(N_):
                a, c = (qs[i - 1], qs[(i + 1) % N_]) if loop else (qs[max(i - 1, 0)], qs[min(i + 1, N_ - 1)])
                new.append(qs[i].slerp(a.slerp(c, .5), .45))
            for M, q in zip(Ms, new):
                k = q.to_matrix().to_4x4(); k.translation = M[b].translation; M[b] = k
    for M in Ms:
        prev = M["hips"]
        for j in range(TAIL_N):
            b = f"hips_tail_{j + 1}"; M[b].translation = (prev @ REL[b]).translation; prev = M[b]
    return Ms + [Ms[0]] if loop else Ms


def make_all():
    only = os.environ.get("ANIMS", "").split(",") if os.environ.get("ANIMS") else None
    for name, fn, length, loop in (("Idle", idle, 2.6, True), ("Walk", walk, .84, True), ("Run", run, .62, True), ("Dodge", charge, .4167, False), ("Down", down, .6, False),
                                   ("Claw1", swipe("R"), .5, False), ("Claw2", swipe("L"), .5, False), ("Claw3", claw3, .5833, False), ("Slam", slam, .8333, False), ("Toss", toss, .9167, False), ("Roar", roar, .75, False)):
        if only is None or name in only: bake(name, fn, length, loop)
    scene.frame_set(0)
