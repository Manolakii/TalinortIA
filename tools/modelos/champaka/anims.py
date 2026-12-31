"""Animaciones del Capitán Champaka (las corre comun/rig.py después de pose.py): grandote, pesado y cariñoso.
En el juego los golpes pegan apenas salen: por eso cada ataque llega al contacto en los primeros cuadros y se queda ahí."""


def palm(p, s, pos, knuckles, thumb, pole=None, curl=8):
    """Mano abierta: dónde va la muñeca, hacia dónde salen los dedos y hacia dónde queda el pulgar."""
    g = GRIP[s]; k = 1 if s == "L" else -1; p.hands[s] = (Vector(pos), turn_between(g["d"], g["a"], Vector(knuckles), Vector(thumb)), Vector(pole or (k * 1.0, .35, -.6))); return p.fist(s, curl * .6, curl, 0)


def blend_hands(a, b, k):
    """De unas manos a otras (k = 0 a 1)."""
    for s in "LR":
        if s in a.hands and s in b.hands: u, v = a.hands[s], b.hands[s]; a.hands[s] = (u[0].lerp(v[0], k), u[1].slerp(v[1], k), u[2].lerp(v[2], k))
    return a


def from_arms(p):
    """Pasa los brazos puestos por giros a manos en el espacio, para mezclarlos."""
    M = solve(p)
    for s, k in (("L", 1), ("R", -1)): p.hands[s] = (M[f"hand.{s}"].translation.copy(), M[f"hand.{s}"].to_quaternion() @ RQ[f"hand.{s}"].inverted(), Vector((k * .9, .6, -.5)))
    return p


def calm(p, br=0.0, sw=0.0):
    """Brazos sueltos, apenas doblados y separados de la panza."""
    p.arm("L", 3 + 1.5 * sw, 6 + 1.0 * br, 14, 0, 4, 16); return p.arm("R", 5 - 1.5 * sw, 5 + 1.0 * br, 18, 0, 4, 14)


def idle(t):
    T = 3.2; p = Pose(); w = 2 * math.pi / T; br = math.sin(w * t); sw = math.sin(w * t - .8)
    stand(p, (.014 * sw, 0, -.018 - .008 * br), .02); look = keys(t, (0, 0), (.7, 0), (1.15, 13), (1.8, 13), (2.4, -5), (3.2, 0)); p.turn("hips", y=1.4 * sw); p.turn("spine", x=-1.5 - 1.2 * br, y=-1.0 * sw); p.turn("chest", x=1.5 - 1.6 * br, y=-.6 * sw)
    p.turn("neck", x=.8 * br, z=look * .4); p.turn("head", x=2 + 1.4 * math.sin(w * t - 1.2), z=look * .6, y=-.8 * sw); calm(p, br, math.sin(w * t - 1.1)); return p


def walk(t):
    T = .96; p = Pose(); a = 2 * math.pi * t / T
    gait(p, t, T, .62, 2.0, .300, .085, 24, 13); p.hip = Vector((.050 * math.cos(a - .9), 0, -.062 + .024 * math.cos(2 * a - 1.4)))
    p.turn("hips", x=1, y=5.0 * math.cos(a - .9), z=6 * math.cos(a)); p.turn("spine", x=2, z=-5 * math.cos(a), y=-3.0 * math.cos(a - .9)); p.turn("chest", x=3 + 1.2 * math.cos(2 * a - 1), z=-6 * math.cos(a), y=-2.6 * math.cos(a - .9)); p.turn("head", x=-1 + 1.6 * math.cos(2 * a - 2.0), z=4 * math.cos(a), y=1.4 * math.cos(a - 1.4))
    for s, k in (("L", 1), ("R", -1)): c = math.cos(a - .25) * -k; p.arm(s, 4 + 24 * c, 7, 20 + 10 * max(0, c), 0, 4, 22)
    return p


def run(t):
    T = .667; p = Pose(); a = 2 * math.pi * t / T; p.wind = 1.0
    gait(p, t, T, .36, 4.3, .270, .17, 42, 8); p.hip = Vector((.036 * math.cos(a - .6), -.03, -.105 - .042 * math.cos(2 * a - 1.9)))
    p.turn("hips", x=7, y=5.0 * math.cos(a - .6), z=9 * math.cos(a)); p.turn("spine", x=6, z=-8 * math.cos(a), y=-3 * math.cos(a - .6)); p.turn("chest", x=7 - 2.0 * math.cos(2 * a - 1.4), z=-10 * math.cos(a), y=-2.5 * math.cos(a - .6)); p.turn("neck", x=-6); p.turn("head", x=-7 - 2.4 * math.cos(2 * a - 1.0), z=9 * math.cos(a), y=1.5 * math.cos(a - 1.2))
    for s, k in (("L", 1), ("R", -1)): c = math.cos(a - .2) * -k; p.arm(s, 4 + 44 * c, 13, 66 + 16 * c, 0, 0, 50)
    return p


def clap(t):
    """Aplauso de Papá: abre los brazos de golpe y los junta adelante con todo el cuerpo."""
    D = .583; p = Pose(); open_ = keys(t, (0, 0), (.055, 1), (.115, 0), (D, 0)); hit = keys(t, (0, 0), (.06, 0), (.125, 1), (.30, .92), (D, 0)); jolt = math.exp(-max(0, t - .125) * 16) * math.cos(max(0, t - .125) * 42) * (t >= .12)
    stand(p, (0, .05 * open_ - .07 * hit, -.03 - .07 * hit), .03, dict(L=-.07 * hit, R=.07 * hit)); p.turn("spine", x=-7 * open_ + 9 * hit); p.turn("chest", x=-9 * open_ + 13 * hit + 2 * jolt); p.turn("neck", x=-5 * hit); p.turn("head", x=5 * open_ - 7 * hit - 3 * jolt)
    calm(p); from_arms(p); o, c = Pose(), Pose()
    for s, k in (("L", 1), ("R", -1)):
        palm(o, s, (.84 * k, -.12, 1.66), (.75 * k, -.45, .25), (0, -.3, 1), (.6 * k, .7, -.6), -8); palm(c, s, ((.085 + .012 * jolt) * k, -.60 - .02 * jolt, 1.50), (-.04 * k, -.92, .30), (0, .3, 1), (1.0 * k, .1, -.55), 4)
    blend_hands(p, o, open_); blend_hands(p, c, hit)
    for s in "LR": p.fist(s, -6 * hit - 8 * open_, -8 * hit - 8 * open_, 0)
    return p


def hug(t):
    """Abrazo de Oso: abre, envuelve y levanta. Se queda apretando, con mecidita."""
    D = 1.2; p = Pose(); open_ = keys(t, (0, 0), (.07, 1), (.15, .4), (.20, 0), (D, 0)); wrap = keys(t, (0, 0), (.07, 0), (.20, 1), (D, 1)); lift = keys(t, (0, 0), (.14, 0), (.36, 1), (D, 1)); rock = math.sin((t - .3) * 9) * ease(.3, .5, t) * (1 - ease(1.05, 1.2, t))
    stand(p, (.018 * rock, .02 * open_ - .05 * wrap + .08 * lift, -.04 - .05 * wrap + .05 * lift), .05, dict(L=-.10 * wrap, R=.08 * wrap)); p.turn("hips", x=-2 * lift, y=1.5 * rock); p.turn("spine", x=6 * wrap - 13 * lift - 5 * open_, y=1.5 * rock); p.turn("chest", x=12 * wrap - 17 * lift - 7 * open_, y=2.0 * rock); p.turn("neck", x=4 * lift); p.turn("head", x=9 * lift, z=8 * lift, y=-3 * rock)
    calm(p); from_arms(p); o, c = Pose(), Pose(); sq = .012 * math.sin((t - .3) * 18) * ease(.3, .5, t); up_ = .10 * lift
    for s, k in (("L", 1), ("R", -1)):
        palm(o, s, (.80 * k, -.30, 1.50), (.62 * k, -.70, .15), (0, 0, 1), (.7 * k, .6, -.6), -6); palm(c, s, ((.20 + sq) * k, -.58, 1.38 + up_ + (.09 if s == "R" else -.05)), (-.82 * k, -.42, .10), (0, .1, 1), (1.0 * k, -.05, -.25), 30)
    blend_hands(p, o, open_); blend_hands(p, c, wrap)
    for s in "LR": p.fist(s, 26 * wrap - 6 * open_, 34 * wrap - 8 * open_, 10 * wrap)
    return p


def hug_slam(t):
    """Lo baja contra el piso con todo el peso y vuelve."""
    D = .5; p = Pose(); up_ = keys(t, (0, .75), (.045, 1), (.13, 0), (D, 0)); low = keys(t, (0, 0), (.05, 0), (.13, 1), (.27, .95), (D, 0)); jolt = math.exp(-max(0, t - .13) * 14) * math.cos(max(0, t - .13) * 40) * (t >= .125)
    stand(p, (0, -.03 * low + .05 * up_, -.04 - .27 * low), .05, dict(L=-.12 * low, R=.10 * low)); p.turn("hips", x=17 * low - 3 * up_); p.turn("spine", x=16 * low - 7 * up_); p.turn("chest", x=18 * low - 10 * up_ + 2 * jolt); p.turn("neck", x=-12 * low); p.turn("head", x=-16 * low + 5 * up_ - 3 * jolt)
    calm(p); from_arms(p); o, c = Pose(), Pose()
    for s, k in (("L", 1), ("R", -1)): palm(o, s, (.24 * k, -.52, 1.86), (-.45 * k, -.75, .5), (0, .3, 1), (1 * k, .1, -.3), 30); palm(c, s, (.20 * k, -.80, .62 + .02 * jolt), (-.20 * k, -.55, -.80), (-.5 * k, -.6, .4), (1 * k, .3, .1), 22)
    blend_hands(p, o, up_); blend_hands(p, c, low); 
    for s in "LR": p.fist(s, 22, 30, 8)
    return p


def dodge(t):
    """Panzazo: carga con la panza adelante, los brazos atrás y dos zancadas."""
    D = .5; p = Pose(); u = t / D; go = keys(u, (0, .25), (.16, 1), (.86, 1), (1, .8)); a = 2 * math.pi * u; p.wind = 1.0 * go
    gait(p, t, D, .36, 4.3, .30, .19, 38, 10); p.hip = Vector((.03 * math.cos(a - .6), -.10 * go, -.10 - .030 * math.cos(2 * a - 1.9)))
    p.turn("hips", x=-9 * go, y=4 * math.cos(a - .6), z=7 * math.cos(a)); p.turn("spine", x=-11 * go, z=-5 * math.cos(a)); p.turn("chest", x=-7 * go, z=-6 * math.cos(a), y=-3 * math.cos(a - .6)); p.turn("neck", x=9 * go); p.turn("head", x=14 * go + 2 * math.cos(2 * a), z=4 * math.cos(a))
    for s, k in (("L", 1), ("R", -1)): p.arm(s, -34 * go + 5 * math.cos(a) * k, 30 * go, 26, 0, -14 * go, 12)
    return p


def belly_hit(t):
    """El panzazo: frena clavando los pies y la panza rebota."""
    D = .417; p = Pose(); hit = keys(t, (0, .7), (.05, 1), (.17, .75), (D, 0)); jolt = math.exp(-t * 9) * math.cos(t * 34); 
    stand(p, (0, -.13 * hit, -.05 - .09 * hit + .012 * jolt), .06, dict(L=-.20 * hit, R=.16 * hit), R=14 * hit); p.turn("hips", x=-12 * hit - 2 * jolt); p.turn("spine", x=-13 * hit - 3 * jolt); p.turn("chest", x=-4 * hit + 4 * jolt); p.turn("neck", x=8 * hit); p.turn("head", x=17 * hit - 5 * jolt)
    e_ = 1 - ease(.12, D, t)
    p.arm("L", 3 - 34 * e_, 6 + 34 * e_, 14 + 16 * e_, 0, 4 - 16 * e_, 16); p.arm("R", 5 - 34 * e_, 5 + 34 * e_, 18 + 14 * e_, 0, 4 - 16 * e_, 14); return p


def bloom(t):
    """Floración: levanta el brazo de raíces y lo planta en el piso."""
    D = 1.167; p = Pose(); up_ = keys(t, (0, 0), (.20, 1), (.30, 1), (.44, 0), (D, 0)); low = keys(t, (0, 0), (.28, 0), (.45, 1), (.86, 1), (D, 0)); push = math.exp(-max(0, t - .45) * 7) * math.sin(max(0, t - .45) * 26) * (t >= .45)
    p.hip = Vector((0, .02 * low, -.03 - .44 * low + .01 * push)); p.feet["L"] = foot_at("L", REST_FOOT[0] + .05, REST_FOOT[1] - .05 - .22 * low); p.feet["R"] = foot_at("R", REST_FOOT[0] + .03, REST_FOOT[1] + .05 + .30 * low, 46 * low)
    p.turn("hips", x=20 * low - 3 * up_, z=4 * low); p.turn("spine", x=18 * low - 8 * up_, z=10 * low - 8 * up_); p.turn("chest", x=16 * low - 10 * up_ + 1.5 * push, z=14 * low - 12 * up_); p.turn("neck", x=-12 * low + 4 * up_, z=-10 * low); p.turn("head", x=-20 * low - 4 * up_, z=-14 * low + 12 * up_)
    calm(p); from_arms(p); rest_ = p.hands["L"]; o, c = Pose(), Pose(); palm(o, "R", (-.46, -.20, 2.36), (-.10, -.15, 1), (.3, -1, 0), (-1, .5, -.2), 4); palm(c, "R", (-.16, -.74, .25 + .008 * push), (-.05, -.35, -.94), (.35, -.9, .3), (-1, .3, .3), -14)
    blend_hands(p, o, up_); blend_hands(p, c, low); q = Pose(); palm(q, "L", p.hip + Vector((.40, -.32, .90)), (-.35, -.85, -.25), (-.6, .3, .7), (1, .3, .2), 20); p.hands["L"] = tuple(a.lerp(b, low) if i != 1 else a.slerp(b, low) for i, (a, b) in enumerate(zip(rest_, q.hands["L"])))
    p.fist("R", 40 * up_ - 12 * low, 46 * up_ - 16 * low, 0); p.fist("L", 14, 20, 0); return p


def down(t):
    """Cae sentado y queda panza arriba."""
    D = .6; p = Pose(); p.floor = True; f = ease(0, .34, t) ** 1.6; bounce = keys(t, (0, 0), (.33, 0), (.41, 1), (.50, 0), (.6, 0)); sit = keys(t, (0, 0), (.16, 1), (.34, .0), (.6, 0))
    p.hip = Vector((0, .20 * f + .10 * sit, -.900 * f - .14 * sit * (1 - f) + .035 * bounce)); p.turn("hips", x=-86 * f, z=-5 * f); p.turn("spine", x=3 * f + 16 * sit + 3 * bounce); p.turn("chest", x=2 * f + 14 * sit + 4 * bounce); p.turn("neck", x=5 * f + 12 * sit + 3 * bounce); p.turn("head", x=4 * f + 10 * sit + 5 * bounce, z=14 * f)
    p.arm("L", 3 - 4 * f + 40 * sit, 6 + 58 * f, 14 + 14 * f, 0, 4, 16); p.arm("R", 5 - 4 * f + 40 * sit, 5 + 44 * f, 18 + 24 * f, 0, 4, 14)
    p.turn("thigh.L", x=-34 * sit - 10 * f, y=-13 * f); p.turn("thigh.R", x=-40 * sit - 34 * f, y=9 * f); p.turn("shin.L", x=30 * sit + 14 * f); p.turn("shin.R", x=36 * sit + 60 * f); p.turn("foot.R", x=-14 * f); p.fall = f; return p


ANIMS = [("Idle", idle, 3.2, True), ("Walk", walk, .96, True), ("Run", run, .667, True), ("Clap", clap, .583, False), ("Hug", hug, 1.2, False), ("HugSlam", hug_slam, .5, False), ("Dodge", dodge, .5, False), ("BellyHit", belly_hit, .417, False), ("Bloom", bloom, 1.167, False), ("Down", down, .6, False)]
