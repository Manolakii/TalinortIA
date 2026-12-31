"""Animaciones del General Pipo (las corre comun/rig.py después de pose.py). Todo sale de dónde está el arma:
la mano derecha la agarra del mango y la izquierda de la manija de arriba. Disparar es solo de la parte de arriba."""
HANDLE = Vector((0, 258 * AU, 246 * AU))             # manija: (costado, adelante, arriba) desde el mango


def bar(p, pos, axis, knuckles, s="L", pole=None, fist=(44, 62, 30)):
    """Mano cerrada sobre un barrote. axis: hacia dónde queda el pulgar; knuckles: hacia dónde salen los nudillos."""
    g = GRIP[s]; k = 1 if s == "L" else -1; rot = turn_between(g["d"], g["a"], knuckles, axis); p.hands[s] = (Vector(pos) + rot @ (at_rest(f"hand.{s}") - g["c"]), rot, Vector(pole or (k * .8, .2, -.9)))
    if fist: p.fist(s, *fist)


def twist(p, hips=-14, spine=-13, chest=-15, lean=0.0, look=0.0):
    """Cuerpo de costado, con la cara mirando adelante."""
    p.turn("hips", z=hips); p.turn("spine", x=3 + lean * .4, z=spine); p.turn("chest", x=5 + lean * .6, z=chest); t_ = -(hips + spine + chest)
    p.turn("neck", x=1 - lean * .4, z=t_ * .42 + look * .4); p.turn("head", x=-4 - lean * .6, z=t_ * .50 + look * .6); return p


def gun(p, dx=0.0, dy=0.0, dz=0.0, pitch=-9.0, yaw=7.0, both=True, roll=0.0):
    """Arma a la cintura, del lado derecho. pitch > 0: caño arriba."""
    f = Quaternion(Z, rad(yaw)) @ Quaternion(X, rad(-pitch)) @ Vector((0, -1, 0)); u = Quaternion(f, rad(roll)) @ Vector((0, 0, 1)); pt, B_ = hold(p, p.hip + Vector((-.335 + dx, -.115 + dy, .985 + dz)), f, u, "R", (-.75, .65, -.35))
    if both: bar(p, pt(HANDLE.y, HANDLE.z), -f, B_ @ Vector((-1.0, -.15, -.55)), "L", (.9, .1, -.75))
    return pt, B_


def after_frames(fn, length, loop, Ms):
    """El arma va clavada en el puño derecho."""
    g = GRIP["R"]; b0 = basis(Vector((0, -1, 0)), Z)
    for M in Ms:
        rot = M["hand.R"].to_quaternion() @ RQ["hand.R"].inverted(); B_ = rot.to_matrix() @ basis(g["fwd"], g["up"]); c = M["hand.R"].translation + rot @ (g["c"] - at_rest("hand.R"))
        m_ = ((B_ @ b0.transposed()).to_quaternion() @ RQ["grip"]).to_matrix().to_4x4(); m_.translation = c; M["grip"] = m_; M["gun"] = m_ @ REL["gun"]


def idle(t):
    T = 2.8; p = Pose(); w = 2 * math.pi / T; br = math.sin(w * t); sw = math.sin(w * t - .9)
    stand(p, (.010 * sw, .0, -.030 - .007 * br), .02, dict(L=-.07, R=.07)); look = keys(t, (0, 0), (.6, 0), (.95, 9), (1.6, 9), (2.0, 0), (2.8, 0)); twist(p, -13, -13, -14, 1.2 * br, look); p.turn("hips", y=1.0 * sw)
    gun(p, .004 * sw, 0, .010 * br, -9 + 1.2 * math.sin(w * t - .6)); return p


def walk(t):
    T = .96; p = Pose(); a = 2 * math.pi * t / T
    gait(p, t, T, .60, 2.0, .245, .075, 26, 12); p.hip = Vector((.038 * math.cos(a - .9), -.01, -.070 + .020 * math.cos(2 * a - 1.4)))
    twist(p, -7 + 5 * math.cos(a), -16 - 2 * math.cos(a), -16 - 3 * math.cos(a), 4); p.turn("hips", x=3, y=4.0 * math.cos(a - .9)); p.turn("chest", y=-3.4 * math.cos(a - .9)); p.turn("head", y=1.2 * math.cos(a))
    gun(p, 0, .012 * math.cos(a), .014 * math.cos(2 * a - 1.2), -9 + 2.4 * math.cos(2 * a - 1.5), 7 + 1.5 * math.cos(a)); return p


def run(t):
    T = .667; p = Pose(); a = 2 * math.pi * t / T; p.wind = 1.0
    gait(p, t, T, .34, 4.3, .215, .16, 44, 6); p.hip = Vector((.026 * math.cos(a - .6), -.04, -.115 - .036 * math.cos(2 * a - 1.9)))
    twist(p, -8 + 7 * math.cos(a), -14 - 3 * math.cos(a), -14 - 4 * math.cos(a), 13); p.turn("hips", x=8, y=4.0 * math.cos(a - .6)); p.turn("chest", y=-3.5 * math.cos(a - .6)); p.turn("head", x=-4 - 2 * math.cos(2 * a - 1.2))
    gun(p, 0, -.05 + .018 * math.cos(a), .030 + .022 * math.cos(2 * a - 1.0), -10 + 4 * math.cos(2 * a - 1.4), 8 + 2.5 * math.cos(a)); return p


def shoot(t):
    D = .75; p = Pose(); k = ease(-.012, .022, t) * math.exp(-t * 10); up_ = ease(-.004, .045, t) * math.exp(-t * 8); settle = 1 - ease(.45, D, t)
    stand(p, (0, .02 * k, -.03 - .02 * settle), .02, dict(L=-.07, R=.07)); twist(p, -13, -13 - 5 * k, -14 - 8 * k, 4 * settle - 22 * k); p.turn("head", x=7 * k)
    gun(p, 0, -.03 * settle + .13 * k, .035 * settle + .035 * k, -9 + 7 * settle + 15 * up_, 7 - 3 * settle); return p


def dodge(t):
    """Repliegue: salta para atrás con el arma por delante, levanta la punta de los pies y cae agazapado."""
    D = .5; p = Pose(); u = t / D; air = math.sin(math.pi * max(0, min(1, (u - .08) / .66))); crouch = keys(u, (0, .4), (.10, 1), (.30, 0), (.70, .1), (.82, 1), (1, .15)); lean = keys(u, (0, 0), (.25, -16), (.6, -6), (.82, 14), (1, 2))
    p.hip = Vector((0, .02, -.05 - .15 * crouch + .24 * air)); twist(p, -13, -12, -13, lean); p.turn("hips", x=-.5 * lean)
    for s, o in (("L", -.12), ("R", .10)): p.feet[s] = foot_at(s, REST_FOOT[0] + .03, REST_FOOT[1] + o - .24 * air, -24 * air, .30 * air + (.07 * air if s == "L" else 0))
    gun(p, 0, -.05, .03 + .05 * air, -4 + 12 * air); return p


def deploy(t):
    """Saca la torreta de la muñequera: se agacha y la planta adelante con la mano izquierda."""
    D = .875; p = Pose(); low = keys(t, (0, 0), (.16, .25), (.42, 1), (.58, 1), (D, 0)); wind_ = keys(t, (0, 0), (.17, 1), (.36, 0), (D, 0)); press = keys(t, (0, 0), (.20, 0), (.42, 1), (.60, 1), (D, 0))
    p.hip = Vector((0, .03 * low, -.03 - .34 * low)); p.feet["L"] = foot_at("L", REST_FOOT[0] + .04, REST_FOOT[1] - .07 - .16 * low); p.feet["R"] = foot_at("R", REST_FOOT[0] + .02, REST_FOOT[1] + .07 + .20 * low, 42 * low)
    twist(p, -13 + 5 * low, -13 + 10 * low - 6 * wind_, -14 + 8 * low - 8 * wind_, 24 * low - 6 * wind_, 4 * low); p.turn("head", x=10 * low)
    pt, B_ = gun(p, -.05 * low, .10 * low, .05 * low, -9 + 6 * low, 7 - 10 * low, False); q = Pose(); q.hip = p.hip.copy(); q.r = dict(p.r); gun(q, 0, 0, 0)
    rest_, up_, dn_ = q.hands["L"], Vector((.30, -.34, 1.42)), Vector((.17, -.66, .50 + .12 * (1 - press)))
    away = keys(t, (0, 0), (.15, 1), (.70, 1), (D, 0)); mid = up_.lerp(dn_, press); g = GRIP["L"]; rot = turn_between(g["d"], g["a"], Vector((-.15, -.65 - .1 * press, .75 - 1.35 * press)), Vector((-1, -.1, .1)))
    p.hands["L"] = (rest_[0].lerp(mid, away), rest_[1].slerp(rot, away), rest_[2].lerp(Vector((1, .3, -.4)), away)); o_ = 1 - away; p.fist("L", 44 * o_ - 22 * away * press, 62 * o_ - 30 * away, 30 * o_); return p


def order(t):
    """¡Allá!: levanta el puño y señala adelante con todo el brazo."""
    D = 1.21; p = Pose(); up_ = keys(t, (0, 0), (.20, 1), (.32, 1), (.46, 0), (D, 0)); pt_ = keys(t, (0, 0), (.30, 0), (.46, 1), (.86, 1), (D, 0)); away = keys(t, (0, 0), (.16, 1), (.90, 1), (D, 0)); hit = math.exp(-max(0, t - .46) * 12) * (t >= .44)
    stand(p, (0, -.03 * pt_, -.03 - .02 * pt_), .02, dict(L=-.07, R=.07)); twist(p, -13 - 3 * pt_, -13 + 12 * up_ - 5 * pt_, -14 + 16 * up_ - 12 * pt_, 7 * pt_ - 5 * up_, 0); p.turn("head", x=-3 * hit)
    gun(p, -.02 * away, .05 * away, 0, -9 - 6 * away, 7 - 6 * away, False); q = Pose(); q.hip = p.hip.copy(); q.r = dict(p.r); gun(q); rest_ = q.hands["L"]; g = GRIP["L"]
    hi, fw = Vector((.44, -.10, 1.86)), Vector((.10, -.84 - .03 * hit, 1.56)); mid = hi.lerp(fw, pt_); rot = turn_between(g["d"], g["a"], Vector((-.1, -.3, 1)).lerp(Vector((-.06, -1, .06)), pt_), Vector((-.6, .8, 0)).lerp(Vector((-.4, 0, .9)), pt_))
    p.hands["L"] = (rest_[0].lerp(mid, away) + Vector((0, 0, .06 * math.sin(math.pi * pt_))), rest_[1].slerp(rot, away), rest_[2].lerp(Vector((1, .2, -.7)), away)); c = 1 - .9 * pt_; p.fist("L", 44 * c, 62 * c - 34 * pt_, 30 * c); return p


def down(t):
    D = .6; p = Pose(); p.floor = True; f = ease(0, .32, t) ** 1.7; bounce = keys(t, (0, 0), (.31, 0), (.40, 1), (.49, 0), (.6, 0)); kn_ = keys(t, (0, 0), (.15, 1), (.32, .12), (.6, .06))
    p.hip = Vector((0, .05 - .08 * f, -.965 * f + .315 * f + .030 * bounce - .09 * kn_ * (1 - f))); p.turn("hips", x=84 * f, z=6 * f); p.turn("spine", x=3 * f - 3 * bounce); p.turn("chest", x=-2 * f - 4 * bounce, z=-3 * f); p.turn("neck", x=-20 * f - 3 * bounce); p.turn("head", x=-30 * f - 5 * bounce, z=24 * f, y=6 * f)
    p.arm("R", 16 + 88 * f, 34 * f, 40 * (1 - f) + 30 * f, 0, 14 * f, 0); p.fist("R", *FIST); p.arm("L", 20 + 60 * f, 34 * f, 40 + 30 * f, 0, 0, 10)
    p.turn("thigh.L", x=-32 * kn_ + 3 * f, y=-5 * f); p.turn("thigh.R", x=-26 * kn_, y=6 * f); p.turn("shin.L", x=54 * kn_ + 3 * f); p.turn("shin.R", x=48 * kn_ + 8 * f)
    for s in "LR": p.turn(f"foot.{s}", x=40 * f)
    M = solve(p); a = (M["hand.R"].translation.copy(), M["hand.R"].to_quaternion() @ RQ["hand.R"].inverted()); hold(p, (-.40, -1.10, .215 + .02 * bounce), (.12, -1, .02), (.94, .1, .34), "R", (-1, .2, .5)); b = p.hands["R"]; p.hands["R"] = (a[0].lerp(b[0], f), a[1].slerp(b[1], f), b[2])      # el arma cae de costado, sin hundirse
    p.fall = f; return p


def relax(t):
    """En la cabaña: manos en la cintura, sin el arma."""
    T = 3.75; p = Pose(); w = 2 * math.pi / T; br = math.sin(2 * w * t); sw = math.sin(w * t)
    stand(p, (.022 * sw, 0, -.018 - .006 * br), .02); look = keys(t, (0, 0), (.7, 0), (1.1, 16), (1.9, 16), (2.4, -12), (3.1, -12), (3.6, 0), (3.75, 0)); p.turn("hips", y=2.0 * sw); p.turn("spine", x=-1 - .5 * br, y=-1.6 * sw); p.turn("chest", x=-2 - 1.4 * br); p.turn("neck", z=look * .4, x=1 + .6 * br); p.turn("head", z=look * .6, y=-look * .12, x=1 + 1.0 * br)
    for s, k in (("L", 1), ("R", -1)): g = GRIP[s]; rot = turn_between(g["d"], g["a"], Vector((-.42 * k, -.80, -.42)), Vector((-.2 * k, -.4, 1))); p.hands[s] = (p.hip + Vector((.360 * k, -.02, 1.085 + .004 * br)), rot, Vector((1.0 * k, .75, 0))); p.fist(s, 34, 46, 20)
    return p


ANIMS = [("Idle", idle, 2.8, True), ("Walk", walk, .96, True), ("Run", run, .667, True), ("Shoot", shoot, .75, False), ("Dodge", dodge, .5, False), ("Deploy", deploy, .875, False), ("Order", order, 1.21, False), ("Down", down, .6, False), ("Relax", relax, 3.75, True)]
