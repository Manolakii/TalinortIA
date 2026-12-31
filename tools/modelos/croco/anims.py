"""Animaciones del Croco (las corre comun/rig.py después de pose.py). Todo sale de dónde está el arma: la mano derecha
la agarra y la izquierda la sostiene. Lo que dispara es solo de la parte de arriba: camina y dispara a la vez."""
AU = .001                                           # metros por unidad del dibujo del arma (igual que en el juego)
AXLE = 132 * AU                                      # del mango al eje del caño


def low_gun(p, dx=0.0, dy=0.0, dz=0.0, pitch=-24.0, yaw=6.0):
    """Arma baja, lista: a la altura de la cadera, apuntando adelante y al piso."""
    f = Quaternion(Z, rad(yaw)) @ Quaternion(X, rad(-pitch)) @ Vector((0, -1, 0)); return hold(p, p.hip + Vector((-.43 + dx, -.17 + dy, 1.03 + dz)), f, (-.12, 0, 1), "R", (-.75, .6, -.45))


def idle(t):
    T = 4.0; p = Pose(); w = 2 * math.pi / T; br = math.sin(2 * w * t); sw = math.sin(w * t)
    stand(p, (.014 * sw - .01, .0, -.022 - .005 * br), .02)
    p.turn("hips", y=1.4 * sw, z=-4 + 1.2 * sw); p.turn("spine", x=2 + .7 * br, y=-1.2 * sw); p.turn("chest", x=2 - 1.5 * br, z=-3 - 1.5 * sw)
    look = keys(t, (0, 0), (.8, 0), (1.15, 15), (2.0, 15), (2.4, -10), (3.2, -10), (3.6, 0), (4, 0))
    p.turn("neck", x=1 + .8 * br, z=4 + look * .4); p.turn("head", x=-1 - .9 * br, y=1.5 * sw - look * .1, z=4 + look * .6); p.turn("jaw", x=1.0 + 1.0 * br)
    low_gun(p, .006 * sw, 0, .010 * br, -26 + 1.5 * math.sin(2 * w * t - .6))
    p.arm("L", 8 + 1.5 * math.sin(2 * w * t - .7), 10 + 1.2 * br, 30 + 2 * math.sin(2 * w * t - 1), -6, 4, 26 + 9 * math.sin(2 * w * t - 1.2))
    p.tail = (0, 9, 12, 0); return p


def walk(t):
    T = .84; p = Pose(); a = 2 * math.pi * t / T; p.wind = .35
    gait(p, t, T, .56, 2.0, .185, .08, 34, 14); p.hip = Vector((.026 * math.cos(a - .9), -.01, -.072 + .018 * math.cos(2 * a - 1.4)))
    p.turn("hips", x=4, y=3.4 * math.cos(a - .9), z=8 * math.cos(a) - 3); p.turn("spine", x=2, z=-4 * math.cos(a)); p.turn("chest", x=3 + 1.2 * math.cos(2 * a), y=-3 * math.cos(a - .9), z=-8 * math.cos(a))
    p.turn("neck", x=2, z=3 * math.cos(a)); p.turn("head", x=-7 - 2 * math.cos(2 * a - .6), y=2 * math.cos(a), z=3 + 2 * math.cos(a)); p.turn("jaw", x=1.5)
    low_gun(p, 0, .035 * math.cos(a), .012 * math.cos(2 * a - 1.2), -24 + 3 * math.cos(2 * a - 1.5), 6 + 2 * math.cos(a))
    p.arm("L", 5 - 25 * math.cos(a), 6, 26 - 12 * math.cos(a - .4), 0, 6 * math.cos(a - .9), 24); p.tail = (8, 14, 15, 0); return p


def run(t):
    T = .62; p = Pose(); a = 2 * math.pi * t / T; p.wind = 1.0
    gait(p, t, T, .30, 4.3, .165, .18, 52, 6); p.hip = Vector((.018 * math.cos(a - .6), -.04, -.115 - .036 * math.cos(2 * a - 1.9)))
    p.turn("hips", x=11, y=3.5 * math.cos(a - .6), z=10 * math.cos(a) - 4); p.turn("spine", x=7, z=-5 * math.cos(a)); p.turn("chest", x=8 + 2 * math.cos(2 * a - .5), y=-3 * math.cos(a - .6), z=-11 * math.cos(a) - 2)
    p.turn("neck", x=-4, z=4 * math.cos(a) + 3); p.turn("head", x=-17 - 3 * math.cos(2 * a - 1.2), y=3 * math.cos(a), z=4 * math.cos(a) + 3); p.turn("jaw", x=4 + 2 * math.cos(2 * a - 1.4))
    low_gun(p, -.01, -.03 + .05 * math.cos(a), .06 + .020 * math.cos(2 * a - 1.0), -20 + 5 * math.cos(2 * a - 1.4), 9 + 4 * math.cos(a))
    p.arm("L", 6 - 44 * math.cos(a - .15), 10 + 4 * math.sin(2 * a), 58 - 20 * math.cos(a - .5), 0, 10 * math.cos(a - 1.2), 40); p.tail = (30, 12, 20, 4); return p


def dodge(t):
    """Voltereta: se tira de cabeza, rueda hecho una bola y sale parado."""
    D = .3; p = Pose(); u = max(0, min(1, t / D)); roll = 360 * keys(u, (0, 0), (.12, .06), (.86, .97), (1, 1)); tuck = keys(u, (0, 0), (.22, 1), (.74, 1), (1, 0))
    p.stiff = ease(0, .18, u); p.wind = .4 * (1 - p.stiff)
    p.hip = Vector((0, -.05 * tuck, -.50 * tuck + .05 * math.sin(math.pi * u)))
    p.turn("hips", x=roll); p.turn("spine", x=24 * tuck); p.turn("chest", x=28 * tuck); p.turn("neck", x=22 * tuck); p.turn("head", x=20 * tuck)
    for s in "LR": p.turn(f"thigh.{s}", x=-108 * tuck, y=0); p.turn(f"shin.{s}", x=118 * tuck); p.turn(f"foot.{s}", x=20 * tuck)
    p.arm("R", 14 + 40 * tuck, 6, 62 + 34 * tuck, 0, 0, 0); p.fist("R", *FIST); p.arm("L", 14 + 56 * tuck, 4, 40 + 60 * tuck, 0, 0, 40); p.tail = (30 - 22 * tuck, 0, 0, 0); return p


def down(t):
    D = .6; p = Pose(); p.floor = True
    f = ease(0, .30, t) ** 1.7; bounce = keys(t, (0, 0), (.29, 0), (.38, 1), (.48, 0), (.6, 0)); kn_ = keys(t, (0, 0), (.14, 1), (.30, .12), (.6, .06))
    p.hip = Vector((0, .05 - .08 * f, -.955 * f + .26 * f + .035 * bounce - .09 * kn_ * (1 - f)))
    p.turn("hips", x=83 * f, z=5 * f); p.turn("spine", x=3 * f - 4 * bounce); p.turn("chest", x=2 * f - 5 * bounce, z=-4 * f)
    p.turn("neck", x=-22 * f - 3 * bounce); p.turn("head", x=-34 * f - 6 * bounce, z=22 * f, y=8 * f); p.turn("jaw", x=6 * f)
    p.arm("R", 14 + 104 * f, 26 * f, 40 * (1 - f) + 34 * f, 0, 0, 0); p.fist("R", *FIST); p.arm("L", 6 + 40 * f, 26 * f, 20 + 40 * f, 0, 0, 24)
    p.turn("thigh.L", x=-32 * kn_ + 3 * f, y=-5 * f); p.turn("thigh.R", x=-26 * kn_, y=6 * f); p.turn("shin.L", x=54 * kn_ + 3 * f); p.turn("shin.R", x=48 * kn_ + 8 * f)
    for s in "LR": p.turn(f"foot.{s}", x=44 * f)
    p.fall = f; return p


# ---------------------------------------------------------------- disparos
def aimed(p, k=1.0, kick=0.0, up=0.0, long=True, pump=0.0, reach=.40, grip=True, hip=(0, 0, 0), z_=1.17):
    """Apunta derecho hacia adelante. kick: retroceso en metros; up: cuánto se levanta el caño, en grados."""
    if long:
        p.turn("spine", x=5 - 14 * kick, z=-16); p.turn("chest", x=9 - 26 * kick, z=-24, y=2); p.turn("neck", x=2, z=16); p.turn("head", x=-8 + 12 * kick, z=24, y=-3)
        pos = p.hip + Vector((-.245, -.245 + kick, z_ - AXLE + kick * .25)); f = Quaternion(X, rad(-up)) @ Vector((0, -1, 0)); pt, _ = hold(p, pos, f, (0, 0, 1), "R", (-1.0, .5, -.35))
        at_ = pt(reach + pump, (-.045 if grip else .0))
        if grip: hold(p, at_, f, (0, 0, 1), "L", (.9, -.1, -.8))
        else: under(p, at_, f, (0, 0, 1), "L", (.9, -.1, -.9), 40)
    else:                                                                       # revólver: una mano, el brazo estirado
        p.turn("spine", x=2 - 8 * kick, z=10); p.turn("chest", x=4 - 20 * kick, z=20); p.turn("neck", z=-10); p.turn("head", x=-5, z=-18, y=3)
        pos = p.hip + Vector((-.20, -.47 + kick, z_ + .10 - AXLE + kick * .4)); f = Quaternion(X, rad(-up)) @ Vector((0, -1, 0)); hold(p, pos, f, (.10, 0, 1), "R", (-.9, .3, -.8))
        p.arm("L", -8, 14, 62, -30, 0, 46)
    return p


def shot(kind, D, hits, power, lift, fall_from):
    """hits: cuándo sale cada bala; después sostiene la puntería y al final baja el arma."""
    def fn(t):
        p = Pose(); stand(p, (0, .02, -.055), .03, dict(L=-.12, R=.10)); p.turn("hips", z=-12 if kind != "pistol" else 8); kick = up = 0.0
        for h_ in hits:
            if t >= h_ - 1e-6: q = t - h_; e_ = ease(-.012, .022, q) * math.exp(-q * (11 if len(hits) == 1 else 22)); kick = max(kick, e_); up = max(up, ease(-.004, .045, q) * math.exp(-q * (8.5 if len(hits) == 1 else 16)))
        pump = -.09 * keys(t, (0, 0), (.34, 0), (.46, 1), (.54, 1), (.68, 0), (D, 0)) if kind == "shotgun" else 0.0
        aimed(p, 1, power * kick, lift * up, kind != "pistol", pump, {"shotgun": .405, "rifle": .33}.get(kind, 0), kind == "shotgun")
        p.turn("jaw", x=9 * kick); out = ease(fall_from, D, t)
        if out > 0:                                                             # vuelve a la guardia baja
            q = Pose(); stand(q, (0, .0, -.04), .02); q = low_ready(q); mix(p, q, out)
        p.tail = (6 + 8 * kick, 0, 0, 0); return p
    return fn


def low_ready(p):
    p.turn("hips", z=-4); p.turn("spine", x=2); p.turn("chest", x=2, z=-3); p.turn("neck", x=1, z=4); p.turn("head", x=-3, z=4); low_gun(p); p.arm("L", 8, 10, 30, -6, 4, 26); return p


def mix(p, q, k):
    """Lleva p hacia q. Las manos se interpolan por dónde quedan."""
    Mp, Mq = solve(p), solve(q)
    for b in set(p.r) | set(q.r):
        if b.split(".")[0] in ("upper_arm", "forearm", "hand"): continue
        p.r[b] = p.r.get(b, Quaternion()).slerp(q.r.get(b, Quaternion()), k)
    for s in "LR":
        k_ = 1 if s == "L" else -1; g = [(M[f"hand.{s}"].translation.copy(), M[f"hand.{s}"].to_quaternion() @ RQ[f"hand.{s}"].inverted(), (M[f"forearm.{s}"].translation - (M[f"upper_arm.{s}"].translation + M[f"hand.{s}"].translation) / 2).normalized()) for M in (Mp, Mq)]
        p.hands[s] = (g[0][0].lerp(g[1][0], k), g[0][1].slerp(g[1][1], k), g[0][2].lerp(g[1][2], k))
    p.hip = p.hip.lerp(q.hip, k)


def kneel(p):
    """Rodilla derecha al piso, la izquierda adelante."""
    p.hip = Vector((-.02, .06, -.46)); p.feet["L"] = foot_at("L", REST_FOOT[0] + .02, REST_FOOT[1] - .26); a = foot_at("R", REST_FOOT[0], REST_FOOT[1] + .42, 62); p.feet["R"] = a; p.turn("hips", x=4, z=-20); p.tail = (14, 0, 0, 0); return p


def aim_long(p, kick=0.0, up=0.0, breath=0.0):
    p.turn("spine", x=6 - 10 * kick, z=-16); p.turn("chest", x=11 - 24 * kick, z=-24); p.turn("neck", x=4, z=20); p.turn("head", x=-9 + 8 * kick, z=34, y=8)
    pos = p.hip + Vector((-.215, -.25 + kick, 1.33 - AXLE + breath)); f = Quaternion(X, rad(-up)) @ Vector((0, -1, 0)); pt, _ = hold(p, pos, f, (0, 0, 1), "R", (-1.0, .4, -.5)); under(p, pt(.34 - kick * .3, .0), f, (0, 0, 1), "L", (.5, -.3, -1), 48); return p


def aim(t):
    """Tiro por Contrato: rodilla al piso, quieto, respirando."""
    p = kneel(Pose()); aim_long(p, 0, 0, .004 * math.sin(2 * math.pi * t / 1.6)); p.tail = (14, 5, 8, 0); return p


def snipe(t):
    D = .6; k = ease(0, .03, t) * math.exp(-t * 9); p = kneel(Pose()); aim_long(p, .16 * k, 17 * k); p.turn("jaw", x=8 * k); rise = ease(.30, D, t)
    if rise > 0:
        q = Pose(); stand(q, (0, 0, -.04), .02); q = low_ready(q); Mp = solve(p); mix(p, q, rise)
        for s in "LR": a, b = Mp[f"foot.{s}"].translation, q.feet[s]; pf = foot_at(s, REST_FOOT[0], 0)[1]; p.feet[s] = (a.lerp(b[0], rise) + Vector((0, 0, .06 * math.sin(math.pi * rise))), (62 if s == "R" else 0) * (1 - rise), 0, 0)
    p.tail = (14 * (1 - rise), 0, 0, 0); return p


def rail(t):
    """Riel: piernas abiertas, el cañón a la cintura y todo el cuerpo haciendo fuerza."""
    T = .5; p = Pose(); sh = math.sin(2 * math.pi * t / T * 3); s2 = math.cos(2 * math.pi * t / T * 2)
    stand(p, (0, .04, -.13), .09, dict(L=-.16, R=.16)); p.turn("hips", x=3, z=-14); p.turn("spine", x=6, z=-14); p.turn("chest", x=10 + .8 * sh, z=-22 + .5 * s2); p.turn("neck", x=0, z=16); p.turn("head", x=-10 + .9 * s2, z=26); p.turn("jaw", x=12 + 1.5 * sh)
    pos = p.hip + Vector((-.265 + .003 * s2, -.20 + .006 * sh, 1.18 - AXLE + .004 * s2)); f = Vector((0, -1, 0)); pt, _ = hold(p, pos, f, (0, 0, 1), "R", (-1, .5, -.3)); hold(p, pt(.40, -.21), f, (0, 0, 1), "L", (.9, .1, -.7)); p.tail = (16, 0, 6, 0); p.wind = .7; return p


ANIMS = [("Idle", idle, 4.0, True), ("Walk", walk, .84, True), ("Run", run, .62, True), ("Dodge", dodge, .3, False), ("Down", down, .6, False),
         ("Shotgun", shot("shotgun", 1.3, (0.0,), .15, 21, 1.02), 1.3, False), ("Pistol", shot("pistol", .9, (0.0,), .11, 30, .66), .9, False), ("Rifle", shot("rifle", 1.3, (0.0, .08, .16), .055, 5, 1.02), 1.3, False),
         ("Aim", aim, 1.6, True), ("Snipe", snipe, .6, False), ("Rail", rail, .5, True)]
