"""Animaciones de Agucci (las corre comun/rig.py después de pose.py). La katana va en la mano derecha y el subfusil en la izquierda.
Los golpes duran el doble de lo que se ven: el juego los acelera, así hay más cuadros por corte. El filo pasa por adelante justo cuando pega."""
GRIP["R"] = grips(-24.0, 22.0, 6.0)["R"]                     # la katana sale del puño algo caída hacia adelante


def blade(p, pos, a, b, th, back=False, two=False, pole=None):
    """Katana en un plano de corte: a = adelante, b = hacia dónde viaja. th en grados: 0 = la hoja apunta a a."""
    a = Vector(a).normalized(); b = Vector(b); b = (b - a * b.dot(a)).normalized(); c, s_ = math.cos(rad(th)), math.sin(rad(th)); up = a * c + b * s_; edge = (b * c - a * s_) * (-1 if back else 1)
    hold(p, pos, edge, up, "R", pole or (-.8, .55, -.5))
    if two: hold(p, Vector(pos) - up * .17, edge, up, "L", (.9, .4, -.5))
    return up


def guard(p, dx=0.0, dz=0.0, dy=0.0):
    """Los brazos sueltos, listos."""
    p.arm("R", 4 + dy, -7 + dx, 24 + dz, 8, 4, 34); p.arm("L", 8 - dy, -6 + dx, 30 + dz, -10, 2, 34); return p


def idle(t):
    T = 4.0; p = Pose(); w = 2 * math.pi / T; br = math.sin(2 * w * t); sw = math.sin(w * t); stand(p, (.012 * sw, .012, -.040 - .006 * br), .015, dict(L=-.07, R=.05)); p.wind = .10 + .05 * math.sin(w * t + 1)
    p.turn("hips", x=3, y=1.2 * sw, z=-9); p.turn("spine", x=4 + .7 * br, y=-1.0 * sw, z=2); p.turn("chest", x=4 - 1.4 * br, z=3 - 1.2 * sw)
    look = keys(t, (0, 0), (1.0, 0), (1.25, 20), (1.9, 20), (2.2, -14), (3.0, -14), (3.4, 0), (4, 0)); p.turn("neck", x=1 + .6 * br, z=2 + look * .4); p.turn("head", x=-7 - .8 * br, z=2 + look * .6, y=-look * .12)
    return guard(p, 1.2 * br, 2 * math.sin(2 * w * t - .8), 1.2 * math.sin(2 * w * t - .5))


def walk(t):
    T = .84; p = Pose(); a = 2 * math.pi * t / T; p.wind = .38
    gait(p, t, T, .56, 2.0, .165, .08, 34, 14); p.hip = Vector((.022 * math.cos(a - .9), -.01, -.062 + .018 * math.cos(2 * a - 1.4)))
    p.turn("hips", x=5, y=3.0 * math.cos(a - .9), z=8 * math.cos(a)); p.turn("spine", x=4, z=-5 * math.cos(a)); p.turn("chest", x=4 + 1.2 * math.cos(2 * a), y=-2.6 * math.cos(a - .9), z=-9 * math.cos(a)); p.turn("neck", x=1, z=3 * math.cos(a)); p.turn("head", x=-10 - 1.5 * math.cos(2 * a - .6), z=3 * math.cos(a))
    p.arm("R", 4 + 25 * math.cos(a), -4, 28 + 12 * math.cos(a - .4), 6, -5 * math.cos(a - .9), 38); p.arm("L", 4 - 25 * math.cos(a), -4, 28 - 12 * math.cos(a - .4), -6, 5 * math.cos(a - .9), 38); return p


def run(t):
    """Carrera de ninja: el torso tirado hacia adelante y los brazos hacia atrás."""
    T = .60; p = Pose(); a = 2 * math.pi * t / T; p.wind = 1.0
    gait(p, t, T, .30, 4.3, .145, .19, 54, 6); p.hip = Vector((.016 * math.cos(a - .6), -.04, -.12 - .034 * math.cos(2 * a - 1.9)))
    p.turn("hips", x=15, y=3.2 * math.cos(a - .6), z=11 * math.cos(a)); p.turn("spine", x=11, z=-6 * math.cos(a)); p.turn("chest", x=11 + 2 * math.cos(2 * a - .5), y=-3 * math.cos(a - .6), z=-10 * math.cos(a)); p.turn("neck", x=-9, z=3 * math.cos(a)); p.turn("head", x=-25 - 3 * math.cos(2 * a - 1.2), z=4 * math.cos(a))
    p.arm("R", -26 + 17 * math.cos(a - .1), 10, 34 + 9 * math.cos(a - .5), 14, 0, 46); p.arm("L", -26 - 17 * math.cos(a - .1), 10, 34 - 9 * math.cos(a - .5), -14, 0, 46); return p


def dodge(t):
    """Disolverse: se hunde en su sombra, hecho un ovillo hacia adelante."""
    u = t / .5; k = keys(u, (0, 0), (.22, 1), (.72, 1), (1, 0)); p = Pose(); p.wind = .9 * k; stand(p, (0, -.10 * k, -.44 * k - .03), .05 * k, dict(L=-.22 * k, R=.26 * k), R=40 * k)
    p.turn("hips", x=26 * k, z=-14 * k); p.turn("spine", x=22 * k); p.turn("chest", x=20 * k, z=-10 * k); p.turn("neck", x=-8 * k); p.turn("head", x=-22 * k)
    p.arm("R", 4 - 56 * k, -6 + 18 * k, 24 + 6 * k, 0, 0, 34); p.arm("L", 8 + 52 * k, -6 + 4 * k, 30 + 62 * k, 0, 0, 34); return p


def down(t):
    p = Pose(); p.floor = True; f = ease(0, .32, t) ** 1.7; bounce = keys(t, (0, 0), (.31, 0), (.40, 1), (.50, 0), (.6, 0)); kn_ = keys(t, (0, 0), (.14, 1), (.32, .12), (.6, .06))
    p.hip = Vector((0, .05 - .08 * f, -.93 * f + .17 * f + .03 * bounce - .09 * kn_ * (1 - f))); p.turn("hips", x=84 * f, z=6 * f); p.turn("spine", x=3 * f - 4 * bounce); p.turn("chest", x=2 * f - 5 * bounce, z=-5 * f); p.turn("neck", x=-18 * f - 3 * bounce); p.turn("head", x=-24 * f - 6 * bounce, z=38 * f, y=10 * f)
    p.arm("R", 4 + 112 * f, 22 * f, 24 + 30 * f, 0, 0, 30); p.arm("L", 8 + 38 * f, 28 * f, 30 + 40 * f, 0, 0, 30); p.turn("thigh.L", x=-32 * kn_ + 3 * f, y=-5 * f); p.turn("thigh.R", x=-26 * kn_ - 14 * f, y=10 * f); p.turn("shin.L", x=54 * kn_ + 3 * f); p.turn("shin.R", x=48 * kn_ + 34 * f)
    for s in "LR": p.turn(f"foot.{s}", x=44 * f)
    p.fall = f; return p


# ---------------------------------------------------------------- katana (pega a los 0,06 s de 0,27: u = 0,22)
def body_twist(p, k, lean=8.0, low=0.0, step=0.0):
    """k de -1 (cargado a la derecha) a 1 (la fuerza se fue a la izquierda)."""
    stand(p, (.05 * k, -.05 + .02 * abs(k), -.10 - low), .05, dict(L=-.20 - step * .5, R=.16 + step * .5), R=16 + 10 * step); p.turn("hips", x=lean * .5, z=16 * k); p.turn("spine", x=lean * .6, z=14 * k); p.turn("chest", x=lean, z=24 * k, y=-4 * k); p.turn("neck", z=-14 * k); p.turn("head", x=-lean * 1.4, z=-24 * k)


def off_arm(p, k, u): p.arm("L", -14 + 26 * k, 26 - 6 * k, 58, -20, 0, 46)


def cut1(t):
    """De arriba a la derecha hacia abajo a la izquierda."""
    u = t / .54; e = keys(u, (0, 0), (.06, 0), (.34, 1), (1, 1.10)); p = Pose(); k = -1 + 2 * min(e, 1.05); body_twist(p, k * .9, 10, .02 * e, e); p.wind = .3
    th = -118 + 226 * e; a, b = Vector((0, -1, -.06)), Vector((1, 0, -.62)); ph = rad(th * .52); r = .40 + .10 * math.sin(math.pi * min(e, 1)); c = p.hip + Vector((-.06, -.10, 1.27)); blade(p, c + (a * math.cos(ph) + b.normalized() * math.sin(ph)) * r, a, b, th); off_arm(p, -k, u); return p


def cut2(t):
    """De vuelta: de abajo a la izquierda hacia arriba a la derecha, con el revés."""
    u = t / .54; e = keys(u, (0, 0), (.05, 0), (.34, 1), (1, 1.08)); p = Pose(); k = 1 - 2 * min(e, 1.04); body_twist(p, k * .95, 8, .03 * (1 - e), 1 - .4 * e); p.wind = .3
    th = 112 - 222 * e; a, b = Vector((0, -1, .04)), Vector((1, 0, -.42)); ph = rad(th * .50); r = .40 + .12 * math.sin(math.pi * min(e, 1)); c = p.hip + Vector((-.06, -.10, 1.24)); blade(p, c + (a * math.cos(ph) + b.normalized() * math.sin(ph)) * r, a, b, th, True); off_arm(p, -k, u); return p


def cut3(t):
    """Hachazo a dos manos de arriba abajo, con el paso adelante."""
    u = t / .54; e = keys(u, (0, 0), (.07, 0), (.32, 1), (1, 1.05)); p = Pose(); kk = min(e, 1.03); stand(p, (0, -.04 - .06 * kk, -.03 - .19 * kk), .05, dict(L=-.14 - .20 * kk, R=.12 + .16 * kk), R=8 + 26 * kk); p.wind = .3
    p.turn("hips", x=-4 + 16 * kk, z=-10); p.turn("spine", x=-8 + 22 * kk, z=-4); p.turn("chest", x=-12 + 32 * kk, z=-4 + 8 * kk); p.turn("neck", x=4 - 6 * kk, z=6); p.turn("head", x=8 - 34 * kk, z=8)
    th = -138 + 196 * e; a, b = Vector((0, -1, 0)), Vector((.06, 0, -1)); ph = rad(-78 + 92 * min(e, 1.04)); c = p.hip + Vector((-.07, -.08, 1.24)); blade(p, c + (a * math.cos(ph) + b * math.sin(ph)) * (.36 + .08 * math.sin(math.pi * min(e, 1))), a, b, th, False, True, (-.95, .2, -.3)); return p


def kick(t):
    """Patada de frente con la derecha (pega a los 0,1 s de 0,38: u = 0,26)."""
    u = t / .76; k = keys(u, (0, 0), (.26, 1), (.42, 1), (.78, .1), (1, 0)); lift = keys(u, (0, .15), (.13, 1), (.45, 1), (.8, .15), (1, 0)); p = Pose(); p.wind = .4
    p.hip = Vector((.05 * lift, .05 * lift - .10 * k, -.05 - .03 * k)); p.feet["L"] = foot_at("L", REST_FOOT[0] - .04, REST_FOOT[1], 0, 0, 14 * lift); r0 = foot_at("R", REST_FOOT[0], REST_FOOT[1] + .10); chamber = Vector((-.10, -.30, .72)); out = Vector((-.06, -.86, .98)); pos = r0[0].lerp(chamber, lift).lerp(out, k)
    p.feet["R"] = (pos, -72 * k - 8 * lift * (1 - k), 0, 0); p.turn("hips", x=-15 * k, z=16 * k); p.turn("spine", x=-10 * k + 4, z=4 * k); p.turn("chest", x=2 + 6 * k, z=-16 * k); p.turn("neck", x=6 * k); p.turn("head", x=8 * k - 4, z=-4 * k)
    p.arm("R", -20 * k, 16 * k, 44 + 14 * k, 0, 0, 0); p.fist("R", *FIST); p.arm("L", 26 + 16 * k, 12 * k, 72, -20, 0, 60); return p


def shoot(t):
    """Ráfaga en abanico con la izquierda. Va en la parte de arriba: camina y dispara. Balas a los 0,05 + 0,08 n segundos."""
    p = Pose(); stand(p, (0, 0, -.04), .02); inn = 1 - ease(.46, .62, t); rec = sum(ease(-.008, .010, t - .05 - .08 * i) * math.exp(-(t - .05 - .08 * i) * 34) for i in range(5) if t >= .04 + .08 * i); sw = -22 + 44 * keys(t, (0, 0), (.05, 0), (.38, 1), (.62, 1))
    p.turn("spine", z=(-8 - sw * .25) * inn, x=3); p.turn("chest", z=(-16 - sw * .4) * inn, x=4 - 4 * rec); p.turn("neck", z=12 * inn); p.turn("head", x=-7, z=(14 - sw * .2) * inn)
    ya = rad(-sw); f = Vector((math.sin(ya), -math.cos(ya), .05 * rec)); pos = Vector((.22, -.02, 1.36)) + f * (.46 - .05 * rec) + Vector((0, 0, .015 * rec)); q = Pose(); guard(q); Mq = solve(stand(q, (0, 0, -.04), .02)); hold(p, pos, f, (0, 0, 1), "L", (.8, .5, -.7))
    if inn < 1:
        h0 = p.hands["L"]; m0 = Mq["hand.L"]; el = (Mq["forearm.L"].translation - (Mq["upper_arm.L"].translation + m0.translation) / 2).normalized(); p.hands["L"] = (h0[0].lerp(m0.translation, 1 - inn), h0[1].slerp(m0.to_quaternion() @ RQ["hand.L"].inverted(), 1 - inn), h0[2].lerp(el, 1 - inn))
    p.arm("R", -8, -2, 40, 8, 0, 0); p.fist("R", *FIST); return p


def throw(t):
    """Kunai con la izquierda, de afuera hacia adelante."""
    u = t / .5; e = keys(u, (0, 0), (.05, .1), (.24, 1), (1, 1)); out = ease(.6, 1, u); p = Pose(); p.wind = .3; stand(p, (0, -.05 * e, -.07), .04, dict(L=-.10, R=.12), R=14); z_ = 34 - 62 * e; z_ *= 1 - out
    p.turn("hips", z=z_ * .3, x=4); p.turn("spine", z=z_ * .3, x=5); p.turn("chest", z=z_ * .5, x=8 * e + 2); p.turn("neck", z=-z_ * .3); p.turn("head", x=-10, z=-z_ * .5)
    pos = Vector((.52, .10, 1.52)).lerp(Vector((.10, -.66, 1.26)), e) + Vector((0, -.12, .10)) * math.sin(math.pi * e); f = Vector((.3, .4, .9)).lerp(Vector((-.1, -1, -.12)), e); p.arm("L", 8, -6, 30, -10, 2, 34); Mq = solve(p) if out > 0 else None; hold(p, pos, f, (0, 0, 1) if e > .5 else (0, -1, .2), "L", (.9, .3, -.3), False); p.fist("L", 60 - 46 * e, 66 - 50 * e, 10)
    if out > 0: h0 = p.hands["L"]; m0 = Mq["hand.L"]; el = (Mq["forearm.L"].translation - (Mq["upper_arm.L"].translation + m0.translation) / 2).normalized(); p.hands["L"] = (h0[0].lerp(m0.translation, out), h0[1].slerp(m0.to_quaternion() @ RQ["hand.L"].inverted(), out), h0[2].lerp(el, out))
    p.arm("R", -20 * (1 - out), 8, 50, 10, 0, 0); p.fist("R", *FIST); return p


def dash(t):
    """Estocada baja: todo el cuerpo hecho una línea, con la katana atrás que barre al llegar."""
    u = t / .5; k = keys(u, (0, .6), (.12, 1), (.62, 1), (1, .15)); e = keys(u, (0, 0), (.30, 0), (.70, 1), (1, 1)); p = Pose(); p.wind = 1.0; stand(p, (0, -.10 * k, -.27 * k - .03), .04, dict(L=-.44 * k, R=.52 * k), R=52 * k)
    z_ = -30 + 62 * e; p.turn("hips", x=26 * k, z=z_ * .25); p.turn("spine", x=16 * k, z=z_ * .3); p.turn("chest", x=12 * k, z=z_ * .5); p.turn("neck", x=-10 * k, z=-z_ * .3); p.turn("head", x=-34 * k, z=-z_ * .5)
    th = -150 + 262 * e; a, b = Vector((0, -1, -.05)), Vector((1, 0, -.10)); ph = rad(-96 + 160 * e); c = p.hip + Vector((-.04, -.30 * k, 1.02)); blade(p, c + (a * math.cos(ph) + b * math.sin(ph)) * .44, a, b, th); p.arm("L", -44 * k + 20 * e, 16, 34, 0, 0, 40); return p


# ---------------------------------------------------------------- sombra
def call(t):
    """Noche del Valle sin Luz: junta las manos y abre los brazos de golpe."""
    u = t / .9; a = keys(u, (0, 0), (.24, 1), (.36, 1), (.50, 0), (1, 0)); b = keys(u, (0, 0), (.34, 0), (.52, 1), (.80, 1), (1, .1)); p = Pose(); p.wind = .25 + 1.1 * b; stand(p, (0, 0, -.05 - .13 * a - .02 * b), .05, dict(L=-.06, R=.08))
    p.turn("hips", x=8 * a - 3 * b); p.turn("spine", x=16 * a - 9 * b); p.turn("chest", x=18 * a - 15 * b); p.turn("neck", x=12 * a - 6 * b); p.turn("head", x=14 * a - 16 * b)
    for s in "LR": k = 1 if s == "L" else -1; p.arm(s, 8 + 62 * a + 22 * b, -7 - 6 * a + 62 * b, 30 + 66 * a + 8 * b, 24 * k * a, -26 * b, 36 - 20 * b)
    return p


def possess(t):
    """La sombra toma el control: se agarra la cabeza, se dobla y ruge con los brazos hacia atrás."""
    u = t / 1.0; a = keys(u, (0, 0), (.20, 1), (.46, 1), (.60, 0), (1, 0)); b = keys(u, (0, 0), (.44, 0), (.60, 1), (.86, 1), (1, .35)); sh = math.sin(t * 70) * (a + .6 * b); p = Pose(); p.wind = .2 + 1.2 * b; stand(p, (.004 * sh, 0, -.05 - .22 * a - .13 * b), .08 * (a + b), dict(L=-.10 * b, R=.10 * b))
    p.turn("hips", x=10 * a + 4 * b); p.turn("spine", x=24 * a - 6 * b, y=1.2 * sh); p.turn("chest", x=24 * a - 12 * b, z=2 * sh); p.turn("neck", x=14 * a - 10 * b); p.turn("head", x=18 * a - 26 * b, y=2 * sh)
    for s in "LR": k = 1 if s == "L" else -1; p.arm(s, 8 + 74 * a - 34 * b, -7 + 20 * a + 40 * b, 30 + 100 * a + 26 * b, 34 * k * a, 14 * b, 34 + 16 * b)
    return p


def hunched(t):
    """Reposo de la Sombra: encorvada, con las garras abiertas."""
    T = 2.4; p = Pose(); w = 2 * math.pi / T; br = math.sin(w * t); b2 = math.sin(2 * w * t); tw = keys(t, (0, 0), (1.3, 0), (1.36, 1), (1.5, .8), (1.6, 0), (T, 0)); p.wind = .28 + .10 * math.sin(w * t + 1)
    stand(p, (.01 * br, .02, -.15 - .012 * br), .07, dict(L=-.12, R=.08), R=10); p.turn("hips", x=10, z=-8); p.turn("spine", x=17 + 1.6 * br, z=2); p.turn("chest", x=16 + 2.4 * br, z=4); p.turn("neck", x=-4); p.turn("head", x=-26 - 2 * br, z=4 + 7 * tw, y=9 * tw)
    for s in "LR": k = 1 if s == "L" else -1; p.arm(s, 16 + 2 * math.sin(w * t - .5) + (5 if s == "L" else 0), 15 + 2 * br, 46 + 3 * math.sin(w * t - .8), 12 * k, -14, 26 + 7 * math.sin(2 * w * t + k))
    return p


def bite(t):
    """Mordida: salta con las dos garras cruzadas y las abre desgarrando."""
    u = t / .66; a = keys(u, (0, .3), (.12, 1), (.40, 1), (.60, 0), (1, 0)); b = keys(u, (0, 0), (.38, 0), (.60, 1), (.82, 1), (1, .3)); p = Pose(); p.wind = 1.0; k_ = max(a, b); stand(p, (0, -.10 * k_, -.10 - .16 * k_), .05, dict(L=-.40 * k_, R=.42 * k_), R=46 * k_)
    p.turn("hips", x=20 * a + 12 * b); p.turn("spine", x=16 * a + 4 * b); p.turn("chest", x=16 * a - 2 * b); p.turn("neck", x=-10 * k_); p.turn("head", x=-28 * k_)
    for s in "LR": k = 1 if s == "L" else -1; p.arm(s, 10 + 84 * a + 26 * b, -4 - 26 * a + 58 * b, 34 + 34 * a + 14 * b, 20 * k * a, -10, 28 + 14 * a)
    return p


def embrace(t):
    """Abrazo: abre los brazos enormes y los va cerrando."""
    u = t / 1.0; b = keys(u, (0, 0), (.16, 1), (.30, 1), (.88, 0), (1, 0)); a = keys(u, (0, 0), (.30, 0), (.86, 1), (1, .8)); sh = math.sin(t * 60) * .5 * a; p = Pose(); p.wind = .4 + .7 * b; stand(p, (0, .02, -.12 - .06 * a), .09, dict(L=-.10, R=.10))
    p.turn("hips", x=4 + 6 * a); p.turn("spine", x=-4 * b + 14 * a); p.turn("chest", x=-10 * b + 16 * a, z=sh); p.turn("neck", x=-4); p.turn("head", x=-10 - 6 * b - 12 * a, y=sh)
    for s in "LR": k = 1 if s == "L" else -1; p.arm(s, 30 + 26 * b + 44 * a, 8 + 66 * b - 14 * a, 30 - 8 * b + 58 * a, 16 * k * a, -16 * b, 24 + 22 * a)
    return p


ANIMS = [("Idle", idle, 4.0, True), ("Walk", walk, .84, True), ("Run", run, .60, True), ("Dodge", dodge, .5, False), ("Down", down, .6, False), ("Cut1", cut1, .54, False), ("Cut2", cut2, .54, False), ("Cut3", cut3, .54, False), ("Kick", kick, .76, False), ("Shoot", shoot, .62, False),
         ("Throw", throw, .5, False), ("Dash", dash, .5, False), ("Call", call, .9, False), ("Possess", possess, 1.0, False), ("IdleHunched", hunched, 2.4, True), ("Bite", bite, .66, False), ("Embrace", embrace, 1.0, False)]
