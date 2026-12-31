"""Animaciones del Maestro Uwey (las corre comun/rig.py después de pose.py): viejo encorvado que camina apoyado en su
bastón y, cuando pega, se mueve como un maestro. Los golpes pegan apenas salen: el contacto está en los primeros cuadros."""
TIP, HEAD_ = 1.262, .905                              # del mango a la punta de abajo y a la de arriba
_A = [(-1.24, -.095), (-1.07, -.080), (-.93, -.067), (-.78, -.043), (-.645, -.054), (-.515, -.060), (-.346, -.030), (-.178, -.009), (0, 0), (.16, .007), (.31, .009), (.40, -.002), (.485, .0), (.545, .05), (.61, .088), (.67, .077), (.75, .047), (.905, .036)]
CROOK = 78.0                                          # cómo está girado en la mano, para que el codo de arriba se vea de frente


def off(a): return float(np.interp(a, [q[0] for q in _A], [q[1] for q in _A]))         # la rama es torcida: cuánto se corre del eje


def crook_of(f, u): return Quaternion(f, rad(CROOK)) @ u


def staff(p, pos, fwd, up=(0, 1, 0), slide=0.0, pole=None):
    """Mano derecha en el bastón. pos = el puño, fwd = hacia la cabeza del bastón, slide = cuánto más abajo lo agarra (m)."""
    f = Vector(fwd).normalized(); hold(p, pos, f, up, "R", pole or (-.8, .55, -.6)); u = basis(f, up) @ Z; c = crook_of(f, u); p.slide = slide; o = Vector(pos) + f * slide - c * off(-slide); return lambda a: o + f * a + c * off(a)


def bar(p, pos, axis, knuckles, s="L", pole=None, fist=None):
    """Mano cerrada sobre el bastón. axis: hacia dónde queda el pulgar; knuckles: hacia dónde salen los nudillos."""
    g = GRIP[s]; k = 1 if s == "L" else -1; rot = turn_between(g["d"], g["a"], knuckles, axis); p.hands[s] = (Vector(pos) + rot @ (at_rest(f"hand.{s}") - g["c"]), rot, Vector(pole or (k * .8, .2, -.9))); p.fist(s, *(fist or FIST))


def palm(p, s, pos, knuckles, thumb, pole=None, curl=8):
    g = GRIP[s]; k = 1 if s == "L" else -1; p.hands[s] = (Vector(pos), turn_between(g["d"], g["a"], Vector(knuckles), Vector(thumb)), Vector(pole or (k * 1.0, .35, -.6))); return p.fist(s, curl * .6, curl, 0)


def from_arm(p, s):
    M = solve(p); k = 1 if s == "L" else -1; p.hands[s] = (M[f"hand.{s}"].translation.copy(), M[f"hand.{s}"].to_quaternion() @ RQ[f"hand.{s}"].inverted(), Vector((k * .9, .6, -.5))); return p


def mix(p, q, s, k):
    """Lleva la mano s de p hacia la de q."""
    u, v = p.hands[s], q.hands[s]; p.hands[s] = (u[0].lerp(v[0], k), u[1].slerp(v[1], k), u[2].lerp(v[2], k)); return p


def planted(p, tip, hand, slide=0.0, up=(.15, 1, 0), pole=None):
    """Bastón con la punta en tip y la mano por la línea hacia hand."""
    tip, f = Vector(tip), (Vector(hand) - Vector(tip)).normalized()
    for _ in range(3): c = crook_of(f, basis(f, up) @ Z); base = tip - c * (off(-1.24) - off(-slide)); f = (Vector(hand) - base).normalized()
    return staff(p, base + f * (TIP - slide), f, up, slide, pole)


def hunch(p, k=1.0, look=0.0, nod=0.0):
    """La joroba: espalda doblada y la cara mirando adelante."""
    p.turn("spine", x=9 * k); p.turn("chest", x=13 * k); p.turn("neck", x=6 * k, z=look * .4); p.turn("head", x=-19 * k + nod, z=look * .6); return p


def after_frames(fn, length, loop, Ms):
    """El bastón va clavado en el puño derecho, que puede correrse a lo largo."""
    g = GRIP["R"]; b0 = basis(Vector((0, -1, 0)), Z)
    for i, M in enumerate(Ms):
        sl = getattr(pose_at(fn, i / FPS, length, loop), "slide", 0.0); rot = M["hand.R"].to_quaternion() @ RQ["hand.R"].inverted(); f, u = rot @ g["fwd"], rot @ g["up"]; c = M["hand.R"].translation + rot @ (g["c"] - at_rest("hand.R")); cr = crook_of(f, u)
        m_ = ((basis(f, cr) @ b0.transposed()).to_quaternion() @ RQ["staff"]).to_matrix().to_4x4(); m_.translation = c + f * sl - cr * off(-sl); M["staff"] = m_


LOW = .92                                             # para pegar lo agarra casi de la punta
SIDE = Vector((-.47, -.34, 0))                        # dónde apoya el bastón parado


def rest_arm(p, br=0.0): return p.arm("L", 5 + 1.5 * br, 5 + br, 30, 0, 4, 20)


def ready(p, br=0.0, k=1.0, look=0.0):
    """Parado: encorvado, apoyado en el bastón."""
    stand(p, (0, .02 * k, -.045 * k - .006 * br), .02, dict(L=-.05, R=.05)); hunch(p, k * (1 + .08 * br), look); rest_arm(p, br); planted(p, SIDE, SIDE + Vector((.05, -.02, 1.2))); return p


def idle(t):
    T = 3.0; p = Pose(); w = 2 * math.pi / T; br = math.sin(w * t); sw = math.sin(w * t - .8); look = keys(t, (0, 0), (.5, 0), (.95, 14), (1.6, 14), (2.2, -6), (3.0, 0))
    ready(p, br, 1.0, look); p.hip.x = .010 * sw; p.turn("hips", y=1.0 * sw); p.turn("head", y=-1.0 * sw); return p


def walk(t):
    T = 1.0; p = Pose(); a = 2 * math.pi * t / T
    gait(p, t, T, .62, 2.0, .225, .070, 22, 12); p.hip = Vector((.030 * math.cos(a - .9), .0, -.080 + .018 * math.cos(2 * a - 1.4))); hunch(p, 1.15, 0, 1.5 * math.cos(2 * a - 1.8)); p.turn("hips", y=3.5 * math.cos(a - .9), z=5 * math.cos(a)); p.turn("chest", z=-6 * math.cos(a), y=-2.4 * math.cos(a - .9)); p.turn("head", z=3 * math.cos(a))
    c = -math.cos(a - .25); p.arm("L", 6 + 22 * c, 6, 32 + 8 * max(0, c), 0, 4, 22)
    # El bastón pisa junto con el pie izquierdo y se queda clavado mientras el cuerpo pasa.
    f = (t / T) % 1.0; d = .52; front, back = -.90, -.90 + 2.0 * d * T
    if f < d: y_, z_ = front + (back - front) * f / d, 0.0
    else: u = (f - d) / (1 - d); y_, z_ = back + (front - back) * ease(0, 1, u), .13 * math.sin(math.pi * u)
    planted(p, (-.45, y_, z_), (-.40, -.36 + .30 * (y_ - (front + back) / 2), 1.2 + z_)); return p


def run(t):
    T = .667; p = Pose(); a = 2 * math.pi * t / T; p.wind = 1.0
    gait(p, t, T, .35, 4.3, .195, .15, 40, 7); p.hip = Vector((.022 * math.cos(a - .6), -.03, -.115 - .034 * math.cos(2 * a - 1.9))); hunch(p, 1.5, 0, -8 - 2 * math.cos(2 * a - 1.0)); p.turn("hips", x=8, y=4 * math.cos(a - .6), z=8 * math.cos(a)); p.turn("chest", z=-9 * math.cos(a), y=-3 * math.cos(a - .6)); p.turn("head", z=5 * math.cos(a))
    c = -math.cos(a - .2); p.arm("L", 2 + 42 * c, 12, 62 + 14 * c, 0, 0, 46); b = math.cos(2 * a - 1.2)
    staff(p, (-.47, -.12 + .035 * math.cos(a - .2), .93 + .020 * b), (.10, -1, .16 + .03 * b), (0, .2, 1), .06, (-.8, .7, -.3)); return p


def recover(p, back):
    """Vuelve a la guardia; el bastón pasa por afuera del cuerpo."""
    r = ready(Pose(), 0, 1); from_arm(r, "L"); mix(p, r, "L", back); mix(p, r, "R", back); w_, q, po = p.hands["R"]; b = math.sin(math.pi * back); p.hands["R"] = (w_ + Vector((-.16, -.20, .06)) * b, q, po)
    p.slide = LOW * (1 - back) ** 1.0; p.fist("L", -FIST[0] * .7 * back, -FIST[1] * .7 * back); return p


def swing(p, yaw, z_, tilt=0.0, r=.60, slide=LOW, dx=0.0, dy=0.0, both=True):
    """Bastón agarrado con las dos manos cerca de la punta. yaw = hacia dónde apunta (0 = adelante, + = su izquierda)."""
    d = Vector((math.sin(rad(yaw)), -math.cos(rad(yaw)), 0)); f = (d * math.cos(rad(tilt)) + Z * math.sin(rad(tilt))).normalized(); w = abs(d.x); h_ = d * (r - .20 * w); pt = staff(p, (h_.x + dx, h_.y + dy - .34 * w, z_), f, Z if abs(tilt) < 60 else -d, slide, (-.7, .5, -.6))
    if both: bar(p, pt(-slide - .25), f, (basis(f, Z) @ Vector((-1, 0, -.25))) if abs(tilt) < 60 else d, "L", (.8, .3, -.7))
    return pt


def lunge(p, k, side="L", deep=.10):
    """Paso adelante con un pie."""
    o = "R" if side == "L" else "L"; stand(p, (0, -.10 * k, -.05 - deep * k), .05, {side: -.26 * k - .04, o: .22 * k + .04}, **{o: 22 * k}); return p


def sweep(t, D, a0, a1, side, z0=1.08, z1=1.02, rise=0.0, reach=0.0):
    """Barrida: arranca armada, cruza el frente en 0,07 s, sigue de largo y vuelve a la guardia."""
    p = Pose(); u = keys(t, (0, .12), (.10, .82), (.20, 1.0), (D, 1.0)); k = keys(t, (0, .6), (.09, 1), (.24, 1), (D, 0)); yaw = a0 + (a1 - a0) * u; back = ease(.24, D, t)
    lunge(p, k, side); tw = yaw * .30 * k; hunch(p, .9 + .35 * k); p.turn("hips", z=tw * .7); p.turn("spine", z=tw * .7); p.turn("chest", z=tw * .9); p.turn("neck", z=-tw * .9); p.turn("head", z=-tw * 1.1)
    swing(p, yaw, z0 + (z1 - z0) * u, rise * (u - .5) + 4, dy=-.08 * k); recover(p, back); p.stiff = .25 * k; return p


def attack1(t): return sweep(t, .5, -104, 82, "L")
def attack2(t): return sweep(t, .5, 98, -90, "R", 1.12, 1.0)


def over(p, u, x_=0.0):
    """Bastón por arriba de la cabeza (u = 0) hasta el piso adelante (u = 1)."""
    an = 118 - 138 * u; d = Vector((0, -math.cos(rad(an)), math.sin(rad(an)))); pos = Vector((-.10 + x_, -.30 - .34 * u + .16 * (1 - u), 1.72 - .92 * u + .12 * math.sin(math.pi * u))); up = Vector((0, math.sin(rad(an)), math.cos(rad(an))))
    pt = staff(p, pos, d, up, LOW, (-.9, .2, -.4)); bar(p, pt(-LOW - .24), d, up * -.6 + Vector((-.7, 0, 0)), "L", (.9, .2, -.4)); return pt


def attack3(t):
    D = .583; p = Pose(); u = keys(t, (0, .05), (.085, .95), (.14, 1), (D, 1)); k = keys(t, (0, .7), (.09, 1), (.30, 1), (D, 0)); back = ease(.30, D, t); jolt = math.exp(-max(0, t - .09) * 16) * math.cos(max(0, t - .09) * 40) * (t >= .085)
    lunge(p, k, "L", .15); p.turn("hips", x=8 * u * k); p.turn("spine", x=(-6 + 24 * u) * k + 9 * (1 - k)); p.turn("chest", x=(-8 + 28 * u) * k + 13 * (1 - k) + 1.5 * jolt); p.turn("neck", x=-8 * u * k + 6 * (1 - k)); p.turn("head", x=-22 * u * k - 19 * (1 - k) - 2 * jolt)
    over(p, u); recover(p, back); p.stiff = .2 * k; return p


def fan(t):
    """Abanico: levanta desde el piso hasta arriba, con todo el cuerpo."""
    D = .75; p = Pose(); u = keys(t, (0, .10), (.11, .85), (.24, 1), (D, 1)); k = keys(t, (0, .7), (.10, 1), (.40, 1), (D, 0)); back = ease(.42, D, t); low = (1 - u) * k
    lunge(p, k * .8, "R", .02 + .20 * low); p.turn("hips", x=12 * low, z=(-22 + 44 * u) * k); p.turn("spine", x=(16 * low - 10 * u) * k + 9 * (1 - k), z=(-14 + 28 * u) * k); p.turn("chest", x=(18 * low - 14 * u) * k + 13 * (1 - k), z=(-18 + 34 * u) * k); p.turn("neck", x=6 * (1 - k), z=(16 - 32 * u) * k); p.turn("head", x=(-20 * low + 4 * u) * k - 19 * (1 - k), z=(22 - 44 * u) * k)
    yaw, ti = -62 + 92 * u, -34 + 92 * u; f = Vector((math.sin(rad(yaw)) * math.cos(rad(ti)), -math.cos(rad(yaw)) * math.cos(rad(ti)), math.sin(rad(ti)))).normalized(); pos = Vector((-.34 + .42 * u, -.46 - .04 * u, .82 + .78 * u)); up = (Z - f * f.z).normalized(); pt = staff(p, pos, f, up, LOW, (-.8, .3, -.5)); bar(p, pt(-LOW - .24), f, basis(f, up) @ Vector((-1, 0, -.35)), "L", (.8, .3, -.7))
    recover(p, back); p.wind = .5 * k; p.stiff = .15 * k; return p


def spin(t):
    D = .75; p = Pose(); k = keys(t, (0, .5), (.08, 1), (.50, 1), (D, 0)); yaw = 360 * keys(t, (0, 0), (.02, .02), (.52, 1), (D, 1)); back = ease(.52, D, t)
    stand(p, (0, -.02 * k, -.05 - .07 * k + .03 * math.sin(math.pi * min(1, t / .5))), .07 * k + .02, dict(L=-.05, R=.05), L=24 * k, R=24 * k); hunch(p, 1 - .1 * k); swing(p, 12, 1.10, 3, .60); p.turn("chest", z=6 * k)
    recover(p, back); p.wind = .35 * k; p.spin = yaw; return p


def kanji(t):
    """Dibuja el kanji en el aire con la mano libre."""
    D = .708; p = Pose(); k = keys(t, (0, 0), (.10, 1), (.55, 1), (D, 0)); ready(p, 0, 1 - .45 * k, 0); a = 2 * math.pi * keys(t, (0, 0), (.08, 0), (.52, 1.15), (D, 1.15)); p.turn("chest", z=-10 * k); p.turn("head", x=-6 * k, z=6 * k); from_arm(p, "L"); q = Pose()
    palm(q, "L", (.33 + .17 * math.sin(a), -.60, 1.56 + .17 * math.cos(a)), (-.05 + .3 * math.sin(a), -.75, .65), (-.8, 0, .5), (1, .1, -.5), 0); mix(p, q, "L", k); p.fist("L", -8 * k, -14 * k); p.wind = .30 * k; return p


def dash(t):
    """Corte del Kanji Rojo: se tira al ras del piso con el bastón por delante."""
    D = .458; p = Pose(); k = keys(t, (0, .4), (.06, 1), (.30, 1), (D, 0)); back = ease(.32, D, t); cut = keys(t, (0, 0), (.20, .15), (.30, 1), (D, 1)); p.wind = 1.1 * k
    stand(p, (0, -.16 * k, -.05 - .24 * k), .05, dict(L=-.42 * k - .04, R=.46 * k + .04), R=48 * k); p.turn("hips", x=16 * k, z=(-16 + 26 * cut) * k); p.turn("spine", x=9 + 13 * k, z=(-10 + 16 * cut) * k); p.turn("chest", x=13 + 9 * k, z=(-12 + 22 * cut) * k); p.turn("neck", x=6 - 16 * k, z=(16 - 26 * cut) * k); p.turn("head", x=-19 - 14 * k, z=(16 - 28 * cut) * k)
    swing(p, -26 + 74 * cut, .84 + .1 * cut, 2, .60, dy=-.18 * k); recover(p, back); return p


def channel(t):
    """Kanji Verde: bastón clavado adelante y la palma abierta. Tres segundos, como la habilidad."""
    D = 3.0; p = Pose(); k = keys(t, (0, 0), (.16, 1), (2.78, 1), (D, 0)); w = math.sin(t * 5.2); s_ = math.sin(t * 2.6)
    stand(p, (0, -.03 * k, -.045 - .07 * k + .006 * s_), .02 + .09 * k, dict(L=-.05 - .12 * k, R=.05 + .10 * k), R=8 * k); hunch(p, 1 - .25 * k + .04 * s_); p.turn("chest", z=-16 * k); p.turn("neck", z=8 * k); p.turn("head", x=5 * k, z=8 * k)
    rest_arm(p); from_arm(p, "L"); planted(p, SIDE.lerp(Vector((-.40, -.42, 0)), k), SIDE + Vector((.05 + .06 * k, -.02 - .06 * k, 1.2))); q = Pose(); palm(q, "L", (.24, -.68 - .012 * w, 1.27 + .010 * s_), (.05, -.25, 1), (-1, 0, .1), (1, .2, -.7), -6); mix(p, q, "L", k); p.fist("L", -10 * k, -14 * k); p.wind = (.62 + .14 * w) * k; return p


def pole(t):
    """Salto de Bastón: lo clava adelante y pasa por arriba con las piernas juntas. La altura la pone el juego."""
    D = .5; p = Pose(); u = t / D; air = keys(u, (0, 0), (.22, 1), (.74, 1), (1, 0)); over_ = keys(u, (0, 0), (.9, 1), (1, 1)); land = keys(u, (0, .5), (.12, 1), (.25, 0), (.84, 0), (.94, 1), (1, .7)); p.wind = 1.0 * air
    stand(p, (0, -.05, -.06 - .12 * land), .03); r = {s: p.feet[s] for s in "LR"}; tilt = 26 - 52 * over_; p.turn("hips", x=tilt * air + 10 * land); p.turn("spine", x=9 + 10 * air); p.turn("chest", x=13 + 4 * air); p.turn("neck", x=6 - 8 * air); p.turn("head", x=-19 - 8 * air)
    for s, dy in (("L", -.06), ("R", .10)): a = Vector((P_ANK.x * (1 if s == "L" else -1), .02 + dy + .30 * (1 - over_) - .34 * over_, .46)); b = r[s]; p.feet[s] = (b[0].lerp(a, air), b[1] + 38 * air * (1 - over_) - 18 * air * over_, 0, 14 * air)
    tip = Vector((-.10, -.95 + 1.5 * over_, .0 - .55 * air)); hand = Vector((-.26, -.50 + .30 * over_, 1.32 + .10 * air)); g = Vector((-.47, -.34, 0)); pt = planted(p, g.lerp(tip, max(air, .7 * land)), (g + Vector((.05, -.02, 1.2))).lerp(hand, max(air, .7 * land)), .12 * air); k = max(air, .6 * land); f = (pt(.3) - pt(-.3)).normalized()
    rest_arm(p); from_arm(p, "L"); q = Pose(); bar(q, pt(-.42), f, (-.5, -.8, -.1), "L", (.9, .3, -.5)); mix(p, q, "L", k); p.fist("L", FIST[0] * .7 * k, FIST[1] * .7 * k); return p


def summon(t):
    """Alma de la Tortuga: levanta el bastón con las dos manos y lo clava en el piso."""
    D = 1.0; p = Pose(); up_ = keys(t, (0, 0), (.20, 1), (.30, 1), (.40, 0), (D, 0)); low = keys(t, (0, 0), (.30, 0), (.40, 1), (.78, 1), (D, 0)); jolt = math.exp(-max(0, t - .40) * 9) * math.cos(max(0, t - .40) * 32) * (t >= .39)
    stand(p, (0, -.02 * low, -.045 + .035 * up_ - .20 * low), .02 + .08 * low, dict(L=-.05 - .10 * low, R=.05 + .12 * low), L=14 * up_, R=14 * up_ + 14 * low); p.turn("spine", x=9 - 15 * up_ + 11 * low); p.turn("chest", x=13 - 22 * up_ + 9 * low + 1.5 * jolt); p.turn("neck", x=6 - 8 * up_ - 6 * low); p.turn("head", x=-19 + 6 * up_ - 6 * low - 2 * jolt)
    rest_arm(p); from_arm(p, "L"); k = max(up_, low, keys(t, (0, 0), (.2, 1), (.78, 1), (D, 0))); tip = SIDE.lerp(Vector((.0, -.52, .52 * up_)), k); hand = (SIDE + Vector((.05, -.02, 1.2))).lerp(Vector((.0, -.46, 1.75 + .50 * up_)), k); pt = planted(p, tip, hand, .10 * k * (1 - up_) + .02); q = Pose(); bar(q, pt(-.36), (0, -.05, 1), (-.75, -.6, 0), "L", (.9, .2, -.5)); mix(p, q, "L", k); p.fist("L", FIST[0] * .7 * k, FIST[1] * .7 * k); p.wind = .7 * low; return p


def down(t):
    """Se le aflojan las rodillas y cae de espaldas; el bastón queda en el piso, al lado."""
    D = .6; p = Pose(); p.floor = True; f = ease(0, .36, t) ** 1.5; bounce = keys(t, (0, 0), (.35, 0), (.43, 1), (.52, 0), (.6, 0)); sit = keys(t, (0, 0), (.16, 1), (.36, 0), (.6, 0))
    p.hip = Vector((0, .20 * f + .10 * sit, -.845 * f - .12 * sit * (1 - f) + .022 * bounce)); p.turn("hips", x=-84 * f, z=-4 * f); p.turn("spine", x=9 - 5 * f + 16 * sit + 2 * bounce); p.turn("chest", x=13 - 10 * f + 14 * sit + 3 * bounce); p.turn("neck", x=6 + 4 * f + 10 * sit); p.turn("head", x=-19 + 24 * f + 8 * sit + 4 * bounce, z=16 * f)
    p.arm("L", 5 + 34 * sit, 5 + 52 * f, 30 - 27 * f, 0, 4 - 4 * f, 20); p.turn("thigh.L", x=-36 * sit - 8 * f, y=-10 * f); p.turn("thigh.R", x=-40 * sit - 30 * f, y=7 * f); p.turn("shin.L", x=32 * sit + 12 * f); p.turn("shin.R", x=36 * sit + 54 * f); p.turn("foot.R", x=-12 * f)
    a = SIDE + Vector((.05, -.02, 1.2)); staff(p, a.lerp(Vector((-.86, .42, .055 + .02 * bounce)), f), Vector((.04, 0, 1)).lerp(Vector((-.25, 1, .0)), f), Vector((.15, 1, 0)).lerp(Vector((.0, .0, 1)), f)); p.fall = f; return p


ANIMS = [("Idle", idle, 3.0, True), ("Walk", walk, 1.0, True), ("Run", run, .667, True), ("Attack1", attack1, .5, False), ("Attack2", attack2, .5, False), ("Attack3", attack3, .583, False), ("Fan", fan, .75, False), ("Spin", spin, .75, False), ("Kanji", kanji, .708, False), ("Dash", dash, .458, False), ("Channel", channel, 3.0, False), ("Pole", pole, .5, False), ("Summon", summon, 1.0, False), ("Down", down, .6, False)]
