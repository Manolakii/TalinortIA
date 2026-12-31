"""Animaciones de Stewie: pesado y de cuatro patas. Las patas quedan plantadas en el piso y el cuerpo se mueve encima."""
P_PAW = at_rest("fingers1.L").copy()
A_POLE = Vector((.55, .83, .05))
sn = lambda t, T, ph=0.0: math.sin(2 * math.pi * (t / T + ph))


def paw(p, s, dx=0.0, dy=0.0, lift=0.0, pitch=0.0, yaw=0.0):
    """Pata de adelante. dy < 0: más adelante; pitch > 0: talón arriba."""
    k = 1 if s == "L" else -1; w = P_PAW + Vector((dx, dy, lift)) + Quaternion(X, rad(pitch)) @ (P_WRI - P_PAW)
    p.hands[s] = (Vector((w.x * k, w.y, w.z)), Quaternion(Z, rad(yaw * k)) @ Quaternion(X, rad(pitch)), Vector((A_POLE.x * k, A_POLE.y, A_POLE.z)))
    if pitch > 0 and lift < .02: p.turn(f"fingers1.{s}", x=-pitch)
    return p


def back(p, s, dx=0.0, dy=0.0, lift=0.0, pitch=0.0, yaw=0.0): p.feet[s] = foot_at(s, REST_FOOT[0] + dx, REST_FOOT[1] + dy, pitch, lift, yaw); return p


def planted(z=0.0, y=0.0, x=0.0, wide=0.0, front=0.0):
    p = Pose(); p.hip = Vector((x, y, z)); p.move = {}
    for s in "LR": paw(p, s, wide, front); back(p, s, wide)
    return p


def neck(p, a=0.0, b=0.0, c=0.0, yaw=0.0, jaw=-20.0, roll=0.0):
    """a, b, c: agacha el cuello (+) por tramo; jaw: 0 = bien abierta, -20 = apenas abierta, -29 = cerrada."""
    p.turn("neck1", x=a, z=yaw * .35, y=roll * .3); p.turn("neck2", x=b, z=yaw * .35, y=roll * .3); p.turn("head", x=c, z=yaw * .3, y=roll * .4); p.turn("jaw", x=jaw); return p


def idle(t):
    T = 3.0; b = sn(t, T); p = planted(-.030 + .016 * b, 0, .012 * sn(t, T, .25)); p.turn("hips", x=.8 * sn(t, T, .1), y=.7 * sn(t, T, .25))
    return neck(p, 2 + 2.2 * sn(t, T, -.1), 1 + 1.8 * sn(t, T, -.17), 1 - 2.5 * sn(t, T, -.22), 5 * sn(t, T, .05), -21 + 3 * sn(t, T, -.05), 1.5 * sn(t, T, .3))


def walk(t):
    """Trote pesado: van juntas las patas cruzadas. Mientras apoyan, van para atrás justo a la velocidad del piso (2 m/s)."""
    T, duty = .80, .56; span = 2.0 * duty * T; p = Pose(); p.move = {}
    p.hip = Vector((.030 * sn(t, T, -.02), -.02, -.085 + .030 * sn(t, T / 2, -.10))); p.turn("hips", x=1.6 * sn(t, T / 2, .12), y=-3.2 * sn(t, T, .02), z=3.0 * sn(t, T, .25))
    for s, off, fn, high, mid in (("L", 0.0, paw, .17, -.015), ("R", .5, paw, .17, -.015), ("R", 0.03, back, .12, .02), ("L", .53, back, .12, .02)):
        f = (t / T + off) % 1.0; a, b = -span / 2 + mid, span / 2 + mid
        if f < duty: u = f / duty; fn(p, s, 0, a + (b - a) * u, 0, 34 * ease(.62, 1.0, u) ** 1.3)
        else: u = (f - duty) / (1 - duty); fn(p, s, .02 * math.sin(math.pi * u), b + (a - b) * ease(0, 1, u), high * math.sin(math.pi * u) ** .8 + 1e-4, 34 * (1 - ease(0, .6, u)) - 14 * math.sin(math.pi * ease(.4, 1, u)))
    p.wind = .5; return neck(p, 5 + 2.4 * sn(t, T / 2, -.05), 2 + 2.2 * sn(t, T / 2, -.15), -5 - 3.4 * sn(t, T / 2, -.12), 4 * sn(t, T, .05), -20 + 4 * sn(t, T / 2, .1), 2 * sn(t, T, .1))


def attack(t):
    """Zarpazo de brasa: arranca con la garra ya arriba y cae enseguida, porque el golpe es instantáneo."""
    k = lambda *a: keys(t, *a); p = planted(); p.hip = Vector((k((0, -.05), (.09, .06), (.24, .06), (.6, 0)), k((0, .04), (.09, -.20), (.24, -.20), (.6, 0)), k((0, .02), (.09, -.13), (.24, -.12), (.6, -.03))))
    p.turn("hips", x=k((0, -9), (.09, 7), (.24, 6), (.6, 0)), y=k((0, -7), (.09, 6), (.24, 5), (.6, 0)), z=k((0, -10), (.09, 9), (.24, 8), (.6, 0)))
    paw(p, "L", k((0, .02), (.09, -.10), (.26, -.10), (.6, 0)), k((0, -.24), (.09, -.44), (.28, -.44), (.42, -.24), (.6, 0)), k((0, .62), (.05, .40), (.09, 0), (.28, 0), (.42, .14), (.6, 0)), k((0, -38), (.05, -20), (.09, 0), (.28, 0), (.42, 14), (.6, 0)))
    paw(p, "R", .03, k((0, 0), (.6, 0))); return neck(p, k((0, -10), (.09, 10), (.24, 9), (.6, 2)), k((0, -6), (.09, 5), (.24, 4), (.6, 1)), k((0, -4), (.09, -12), (.24, -10), (.6, 1)), k((0, 8), (.09, -9), (.24, -8), (.6, 0)), k((0, -16), (.10, 3), (.26, 2), (.44, -27), (.6, -20)))


def taunt(t):
    """Tres saltos que golpean el piso (el salto lo hace el juego) y un rugido con la parte de adelante levantada."""
    if t < 1.35:
        u = (t % .45) / .45; air = math.sin(math.pi * min(1, max(0, (u - .06) / .86))); land = max(0, 1 - u / .16) if t > .2 else 0; land = max(land, ease(.93, 1, u)); p = planted(-.16 * land - .02, 0, 0, .05 * air); p.turn("hips", x=-7 * air + 4 * land)
        for s in "LR": paw(p, s, .05 * air, -.10 * air, .10 * air, 24 * air); back(p, s, .04 * air, .10 * air, .08 * air, 26 * air)
        return neck(p, -6 * air + 6 * land, -4 * air + 3 * land, -6 * air, 0, -6 - 16 * land)
    k = lambda *a: keys(t, *a); r = k((1.35, 0), (1.66, 1), (2.62, 1), (3.0, 0)); sh = r * sn(t, .11); p = planted(); p.hip = Vector((0, .07 * r, k((1.35, -.17), (1.46, -.17), (1.72, .02), (2.6, .02), (3.0, -.03)))); p.turn("hips", x=-15 * r + k((1.35, 4), (1.5, 3), (1.7, 0), (3, 0)), y=.7 * sh)
    st_ = k((1.95, 0), (2.10, 1), (2.22, 0)); st2 = k((2.24, 0), (2.38, 1), (2.50, 0)); paw(p, "L", .04 * r, -.10 * r, .24 * st_, 20 * st_); paw(p, "R", .04 * r, -.10 * r, .24 * st2, 20 * st2)
    return neck(p, k((1.35, 6), (1.48, 10), (1.72, -13), (2.6, -13), (3, 2)), k((1.35, 3), (1.48, 8), (1.75, -11), (2.6, -11), (3, 1)), k((1.35, 0), (1.48, 6), (1.78, -8), (2.6, -8), (3, 1)) + 1.2 * sh, 9 * r * sn(t - 1.35, 1.1), k((1.35, -22), (1.5, -27), (1.74, 7), (2.62, 7), (3, -21)) + 1.5 * sh, 0)


def water(t):
    """Baja la cabeza, abre la boca a la altura del chorro y aguanta el empuje."""
    k = lambda *a: keys(t, *a); r = k((0, 0), (.16, 1), (2.78, 1), (3.0, 0)); sh = r * sn(t, .09); p = planted(-.03 - .13 * r + .006 * sh, .05 * r + .012 * r * sn(t, .75), 0, .05 * r, -.05 * r); p.turn("hips", x=5 * r + .5 * sh)
    return neck(p, 2 + 13 * r + .5 * sh, 1 + 9 * r + .8 * sh, 1 - 27 * r + .8 * sh, 5 * r * sn(t, 1.5), k((0, -20), (.16, 3), (2.78, 3), (3, -20)) + .8 * sh)


def shell(t):
    """Se mete adentro del caparazón y vuelve a salir."""
    k = lambda *a: keys(t, *a); r = k((0, 0), (.14, 1), (.42, 1), (.7, 0)); p = planted(-.03 * (1 - r) - .40 * r, 0, 0, .10 * r, .10 * r); p.move["neck1"] = Vector((0, .62 * r, -.10 * r)); p.turn("hips", y=1.5 * r * sn(t, .12))
    for s in "LR": back(p, s, .06 * r, -.03 * r, 0, 0, 14 * r); paw(p, s, .06 * r, .26 * r, 0, 0, 30 * r)
    return neck(p, 10 * r, -10 * r, 6 * r, 0, -20 - 9 * r)


def spawn(t):
    """Cae pesado, se hunde y se planta."""
    k = lambda *a: keys(t, *a); p = planted(k((0, .06), (.16, -.24), (.27, -.24), (.6, -.03)), 0, 0, k((0, 0), (.16, .07), (.6, 0))); a = 1 - ease(0, .14, t); p.turn("hips", x=k((0, -8), (.16, 4), (.6, 0)))
    for s in "LR": paw(p, s, .06, -.08 * a, .12 * a, 16 * a); back(p, s, .05, .06 * a, .10 * a, 18 * a)
    return neck(p, k((0, -10), (.18, 16), (.42, -6), (.6, 2)), k((0, -6), (.18, 9), (.42, -4), (.6, 1)), k((0, -4), (.18, 4), (.42, -8), (.6, 1)), 0, k((0, -10), (.18, -28), (.40, 2), (.6, -20)))


ANIMS = [("Idle", idle, 3.0, True), ("Walk", walk, .80, True), ("Attack", attack, .6, False), ("Taunt", taunt, 3.0, False), ("Water", water, 3.0, False), ("Shell", shell, .7, False), ("Spawn", spawn, .6, False)]
