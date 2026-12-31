"""Piezas de la torreta, todas armadas punto por punto."""
from base import *
Q = lambda m, k=0: (MAT[m], k)


def box(x0, x1, y0, y1, r0, r1, m="iron", b=2.0, cut=0.0):
    c = cut; w, h = (x1 - x0) / 2, (r1 - r0) / 2; o = [(-w + c, -h), (w - c, -h), (w, -h + c), (w, h - c), (w - c, h), (-w + c, h), (-w, h - c), (-w, -h + c)] if c else [(-w, -h), (w, -h), (w, h), (-w, h)]
    return slab(o, y1 - y0, (A((x0 + x1) / 2, (y0 + y1) / 2, (r0 + r1) / 2), X_, Z_), b, 30, Q(m))


def turned(o, axis, pr, m="iron", seg=20, crease=32): return lathe(o, axis, pr, seg, crease=crease, q=Q(m))
def frame_of(n, up=(0, 0, 1)): n = unit(n); u = unit(np.array(up, float) - n * (n @ np.array(up, float))); return np.cross(u, n), u, n
def plate(o, n, pts, m, t=5, up=(0, 0, 1), b=1.4, turn=0.0): s, u, n = frame_of(n, up); c, k = np.cos(turn), np.sin(turn); return slab(pts, t, (np.asarray(o, float), s * c + u * k, u * c - s * k), b, 30, Q(m))
def rivet(o, n, r=3.6, m="steel"): return lathe(o, n, [(-1.5, r), (1.4, r * .85), (2.4, .05)], 7, q=Q(m))
def cable(pts, m, r=3.4, n=4, seg=5): return tube_mesh(spline([np.asarray(p, float) for p in pts], n), r, seg, q=Q(m))


def gear(o, axis, r, teeth, t=12, m="steel", hub=.36, spokes=0, holes=0, inner=.62):
    """Engranaje: aro dentado, tapa hundida y cubo. spokes: rayos con el hueco a la vista."""
    s, u, n = frame_of(axis, (0, 0, 1) if abs(unit(axis)[2]) < .9 else (0, 1, 0)); a = np.arange(teeth) * 2 * np.pi / teeth; w = np.pi / teeth; pts = []
    for k in a: pts += [(np.cos(k + d) * rr, np.sin(k + d) * rr) for d, rr in ((-w * .95, r * .84), (-w * .52, r * .84), (-w * .36, r), (w * .36, r), (w * .52, r * .84))]
    out = []; q = np.array(pts); L = len(q); ri = r * inner
    if spokes:                                                            # aro con hueco: dos anillos unidos
        an = np.arctan2(q[:, 1], q[:, 0]); iq = np.stack([np.cos(an), np.sin(an)], 1) * ri; rows = [(iq, -t / 2), (q, -t / 2), (q, t / 2), (iq, t / 2)]; v = np.concatenate([np.asarray(o) + p[:, :1] * s + p[:, 1:] * u + n * h for p, h in rows]); i = np.arange(4 * L).reshape(4, L); f = []
        for a_ in range(4): x, y = i[a_], i[(a_ + 1) % 4]; f += [np.stack([x, np.roll(x, -1), np.roll(y, -1)], -1), np.stack([x, np.roll(y, -1), y], -1)]
        f = np.concatenate(f); mid = v[f].mean(1) - np.asarray(o); rad = mid - (mid @ n)[:, None] * n; c0 = np.asarray(o) + rad / np.linalg.norm(rad, axis=1, keepdims=True) * (ri + r) / 2; out.append(sharp(v, outward(v, f, c0), 30, np.tile(Q(m), (len(v), 1))))
        for k in np.arange(spokes) * 2 * np.pi / spokes + .3: d = s * np.cos(k) + u * np.sin(k); out.append(slab([(-r * .10, r * hub * .7), (r * .10, r * hub * .7), (r * .10, ri + 2), (-r * .10, ri + 2)], t * .7, (np.asarray(o), np.cross(d, n), d), 1, 30, Q(m)))
    else: out.append(slab(pts, t, (np.asarray(o), s, u), 1.2, 30, Q(m)))
    out.append(turned(o, axis, [(-t * .75, .05), (-t * .75, r * hub), (t * .7, r * hub), (t * .95, r * hub * .85), (t * .95, r * hub * .5), (t * .7, r * hub * .45), (t * .7, .05)], m, 18))
    if not spokes: out.append(turned(np.asarray(o) + n * t * .5, axis, [(-.5, r * .66), (1.6, r * .66), (2.6, r * .60), (2.6, r * .56), (.6, r * .54), (.6, .05)], "iron", 24))
    return join(out)


def loop(pts, w, t):
    """Oruga o manguera segmentada que cuelga: eslabones que siguen la curva."""
    c = spline([np.asarray(p, float) for p in pts], 24); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]); n = int(L[-1] / 17); u = (np.arange(n) + .5) * L[-1] / n; p = np.stack([np.interp(u, L, c[:, i]) for i in range(3)], 1); d = np.gradient(p, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); mid = c.mean(0); out = [tube_mesh(p, t * .42, 6, q=Q("hole"))]
    for i in range(n): nr = p[i] - mid; nr = unit(nr - d[i] * (nr @ d[i])); s = np.cross(d[i], nr); g = 8.0 if i % 2 else 7.4; k = 1.0 if i % 2 else .90; out.append(slab([(-w * k / 2, -g), (w * k / 2, -g), (w * k / 2, g), (-w * k / 2, g)], t * k, (p[i], s, -d[i]), 1.8, 30, Q("belt")))
    return join(out)


# ---------------------------------------------------------------- base
def disc():
    out = [turned(A(0, 0, 742), Z_, [(-34, .05), (-34, 30), (-24, 46), (-10, 56), (-4, 84), (2, 92), (22, 94), (30, 88), (33, 60), (33, 40), (38, 36), (48, 34), (52, 24), (52, .05)], "rust", 30), turned(A(0, 0, 800), Z_, [(-24, .05), (-24, 14), (-20, 18), (10, 18), (10, 24), (36, 24), (36, .05)], "iron", 14)]
    out += [rivet(A(np.sin(a) * 76, -np.cos(a) * 76, 711.5), Z_, 4) for a in np.arange(8) * np.pi / 4 + .3]; return join(out)


def mast():
    out = [turned(A(0, 0, 700), Z_, [(0, 20), (250, 20)], "iron", 18), turned(A(0, 0, 606), Z_, [(0, 21), (0, 32), (4, 36), (14, 36), (18, 31), (40, 31), (44, 36), (52, 36), (56, 31), (56, 21)], "rust", 18), turned(A(0, 0, 470), Z_, [(0, 21), (4, 30), (22, 36), (26, 46), (26, .05)], "iron", 20)]
    for i in range(3): d = leg_dir(i); a, b = A(0, 0, 578) + d * 34, A(0, 0, 712) + d * 76; out += [turned(a, b - a, [(-6, .05), (-6, 7.5), (np.linalg.norm(b - a), 7.5)], "iron", 10), turned(b, Z_, [(-3, 13), (3, 13), (6, 9), (6, .05)], "steel", 10), slab([(-11, -14), (11, -14), (11, 14), (-11, 14)], 14, (A(0, 0, 580) + d * 34, np.cross(d, Z_), Z_), 2, 30, Q("steel"))]
    return join(out)


def leg(i):
    d = leg_dir(i); s = np.cross(d, Z_); k, n = leg_at(i, *KNUCKLE), leg_at(i, *KNEE); t = unit(n - k); up = np.cross(t, s)
    out = [turned(k - s * 19, s, [(0, .05), (0, 15), (3, 21), (35, 21), (38, 15), (38, .05)], "steel", 18), turned(k - s * 23, s, [(0, .05), (0, 9), (46, 9), (46, .05)], "iron", 12), slab([(-22, -16), (10, -16), (16, 6), (-10, 12), (-22, 10)], 26, (k, d, Z_), 2.4, 30, Q("iron"))]
    L = np.linalg.norm(n - k); out += [slab([(-14, 8), (14, 8), (17, 34), (17, L), (-17, L), (-17, 34)], 26, (k, s, t), 2.6, 30, Q("rust")), slab([(-11, 44), (11, 44), (11, L - 10), (-11, L - 10)], 31, (k, s, t), 1.5, 30, Q("iron"))]
    out += [rivet(k + t * 50 + s * sg * 16.5, s * sg, 4.4) for sg in (1, -1)] + [rivet(k + t * (L - 12) + s * sg * 17, s * sg, 4) for sg in (1, -1)]; return join(out)


def leglow(i):
    d = leg_dir(i); s = np.cross(d, Z_); n, f = leg_at(i, *KNEE), leg_at(i, *FOOT); t = unit(f - n); L = np.linalg.norm(f - n)
    out = [turned(n - t * 24, t, [(0, .05), (0, 11), (22, 11), (22, 14), (30, 14), (30, 10.5), (24 + L, 10.5)], "steel", 14), slab([(-42, -7), (42, -7), (42, 2), (34, 7), (-34, 7), (-42, 2)], 46, (leg_at(i, 211, 942), d, Z_), 1.6, 30, Q("rust")), turned(f - s * 17, s, [(0, .05), (0, 8), (34, 8), (34, .05)], "steel", 12)]
    for sg in (1, -1): out.append(slab([(-20, -14), (20, -14), (12, 8), (5, 13), (-5, 13), (-12, 8)], 6, (f + s * sg * 13 + Z_ * 2, d, Z_), 1.2, 30, Q("iron")))
    return join(out)


def battery():
    """Batería grande, emparchada, con zunchos."""
    x0, x1, y0, y1 = 36, 146, -58, 56; out = [box(x0, x1, y0, y1, 528, 694, "gray", 5, 12), box(x0 + 14, x1 - 14, y0 + 12, y1 - 12, 518, 530, "iron", 2, 6), box(x0 - 4, x1 + 4, y0 - 4, y1 + 4, 600, 617, "brass", 1.6), box(x1 - 34, x1 - 24, y0 - 5, y1 + 5, 524, 698, "iron", 1.4), box(18, 40, -14, 14, 590, 620, "iron", 2)]
    P_ = lambda s, pts, m, h=0: plate({"f": A(91, y0 - 1.5 - h, 611), "b": A(91, y1 + 1.5 + h, 611), "s": A(x1 + 1.5 + h, 0, 611)}[s], {"f": (0, -1, 0), "b": (0, 1, 0), "s": (1, 0, 0)}[s], pts, m, 5, b=1)
    out += [P_("f", [(-50, 72), (-8, 74), (-6, 18), (-50, 20)], "patch"), P_("f", [(4, 46), (30, 52), (32, 16), (0, 18)], "olive"), P_("f", [(-48, -14), (-24, -18), (-20, -70), (-48, -72)], "olive"), P_("f", [(-16, -20), (32, -14), (30, -74), (-14, -72)], "orange")]
    out += [P_("b", [(-48, 74), (-20, 76), (-18, 34), (-48, 30)], "patch"), P_("b", [(12, 76), (50, 72), (50, 30), (14, 34)], "olive"), P_("b", [(-22, 28), (34, 30), (32, -22), (-20, -20)], "steel", 3), P_("b", [(-50, -26), (-16, -28), (-14, -74), (-50, -74)], "violet"), P_("b", [(18, -28), (50, -26), (50, -66), (24, -74)], "olive")]
    out += [P_("s", [(-46, 66), (-10, 70), (-12, 16), (-46, 18)], "olive"), P_("s", [(6, 72), (46, 66), (46, 20), (4, 18)], "violet"), P_("s", [(-46, -16), (44, -14), (44, -72), (-46, -70)], "steel")]
    out += [rivet(A(x, y1 + 8, r), Y_, 2.6) for x, r in ((62, 584), (118, 584), (62, 628), (118, 628))]; return join(out)


def smallbat():
    out = [box(-98, -26, -26, 30, 520, 594, "gray", 2.6, 4), box(-101, -23, -29, 33, 512, 526, "black", 2), box(-101, -23, -29, 33, 570, 598, "brass", 2), box(-30, -14, -12, 14, 548, 584, "rust", 2), plate(A(-66, -28, 546), (0, -1, 0), [(-10, -6), (10, -6), (10, 6), (-10, 6)], "orange", 3, b=.6)]
    out += [turned(A(x, 2, 514), Z_, [(0, 9), (6, 9), (8, 6), (14, 6), (14, .05)], "steel", 10) for x in (-82, -46)]; return join(out)


def gear_low(): return join([gear(GEAR_LOW, (-.45, .89, 0), 64, 18, 13, "steel", .32, 4, 0, .66), turned(GEAR_LOW, (.45, -.89, 0), [(0, 9), (60, 9)], "iron", 10)])


def cables_low():
    out = []
    for a0, a1, dr, m in ((-1.0, -.25, 72, "red"), (-.75, .1, 88, "black"), (.2, .95, 84, "black"), (.35, 1.0, 58, "red"), (1.4, 2.3, 80, "black"), (2.4, 3.1, 62, "red"), (-2.4, -1.5, 78, "black")): p = [A(np.sin(a) * r, -np.cos(a) * r, w) for a, r, w in ((a0, 66, 756), (a0 * .8 + a1 * .2, 66, 756 + dr * .75), ((a0 + a1) / 2, 62, 756 + dr), (a0 * .2 + a1 * .8, 56, 756 + dr * .75), (a1, 40, 760))]; out.append(cable(p, m, 3.6))
    out += [cable([A(92, -64, 588), A(104, -84, 612), A(140, -80, 640), A(166, -50, 610), A(172, -8, 650), A(168, 30, 720), A(120, 84, 782), A(40, 104, 792), A(-34, 104, 772)], "blue", 4), cable([A(100, -64, 600), A(122, -86, 636), A(160, -66, 660), A(182, -14, 690), A(172, 36, 750), A(116, 92, 806), A(30, 112, 814), A(-42, 112, 780)], "red", 4)]
    out += [cable([A(-50, 2, 502), A(-44, 0, 484), A(-20, 4, 466), A(-10, 6, 446)], "red", 3.4), cable([A(-80, 2, 502), A(-76, -4, 478), A(-34, -8, 470), A(-16, -8, 444)], "black", 3.4), cable([A(60, -10, 520), A(44, -18, 498), A(30, -10, 470), A(16, -6, 446)], "blue", 3.6), cable([A(76, 20, 520), A(58, 26, 490), A(30, 22, 480), A(14, 14, 446)], "red", 3.4), cable([A(60, 54, 660), A(40, 78, 690), A(10, 92, 726), A(-24, 96, 760)], "black", 6)]; return join(out)


# ---------------------------------------------------------------- cabeza
def plate_ring(): return join([turned(A(0, 0, 442), Z_, [(-4, .05), (-4, 46), (4, 60), (12, 90), (16, 95), (32, 95), (37, 90), (38, 62), (46, 60), (58, 58), (58, .05)], "iron", 32), *[rivet(A(np.sin(a) * 80, -np.cos(a) * 80, 404.5), Z_, 4) for a in np.arange(10) * np.pi / 5]])


def head():
    """Cajón: perfil de costado, con el frente del lente un poco salido."""
    side = [(-84, 178), (-72, 164), (176, 160), (198, 176), (204, 380), (176, 398), (-58, 398), (-84, 376)]; sl = lambda pts, x0, x1, m, b=3: slab([(y, 950 - r) for y, r in pts], x1 - x0, (np.array([(x0 + x1) / 2, 0, 0.0]), Y_, Z_), b, 30, Q(m))
    out = [sl(side, -46, 106, "iron", 4), sl([(-94, 150), (-60, 146), (-52, 160), (-52, 290), (-94, 290)], -40, 108, "steel", 4), sl([(-60, 146), (150, 142), (150, 162), (-60, 166)], -30, 96, "rust", 3), sl([(-88, 296), (-60, 292), (-40, 404), (-70, 408), (-94, 380)], -34, 100, "iron", 3), sl([(60, 190), (190, 190), (190, 330), (60, 330)], -56, 114, "rust", 3)]
    out += [sl([(-30, 126), (120, 124), (120, 146), (-30, 146)], x, x + 14, "iron", 2) for x in (-8, 22, 52)]
    out += [box(-34, 100, -100, -92, 388, 397, "steel", 1.2), box(-30, 96, -98, -90, 300, 308, "iron", 1)]
    out += [rivet(A(x, -94.5, r), (0, -1, 0), 4) for x in (-30, 98) for r in (160, 280)]; return join(out)


def lens_ring(): return join([turned(LENS + [0, 6, 0], (0, -1, 0), [(0, 60), (6, 60), (10, 56), (14, 54), (24, 54), (28, 50), (28, 45), (18, 42), (12, 41), (12, .05)], "steel", 30), *[slab([(-7, -9), (7, -9), (7, 9), (-7, 9)], 18, (LENS + np.array([np.cos(a) * 56, -8, np.sin(a) * 56]), np.array([-np.sin(a), 0, np.cos(a)]), np.array([np.cos(a), 0, np.sin(a)])), 1.4, 30, Q("iron")) for a in (0, np.pi, .9)]])
def lens(): return lathe(LENS, (0, -1, 0), [(4, 43), (12, 40), (19, 32), (24, 20), (26, 8), (26.4, .05)], 28, crease=80, q=Q("glass"))
def glow(): return join([box(84, 96, -112, -100, 207, 224, "glow", 1), box(-128, -122, -96, -78, 236, 252, "glow", 1), box(-140, -112, -106, -100, 176, 188, "glow", 1), box(-104, -96, -106, -100, 176, 188, "glow", 1)])


def grille():
    out = [plate(A(48, -96, 338), (0, -1, 0), [(-30, -22), (30, -22), (24, 22), (-34, 22)], "hole", 4)]
    for k in range(-5, 6):
        for sg in (1, -1): out.append(plate(A(48 + k * 8, -99, 338), (0, -1, 0), [(-1.3, -25), (1.3, -25), (1.3, 25), (-1.3, 25)], "steel", 2.4, b=.4, turn=sg * .6))
    return join(out[:1] + out[5:19])


def plates():
    """Chapas remachadas, cada una torcida para su lado."""
    n1, n2 = unit((.97, -.24, .06)), unit((.72, -.66, -.12)); o1, o2 = A(112, -26, 218), A(100, -92, 336)
    p1, p2 = [(-50, 42), (34, 52), (52, 26), (40, -26), (6, -54), (-36, -50), (-52, -6)], [(-34, 58), (8, 70), (38, 40), (34, -58), (-30, -66), (-38, -20)]; out = [plate(o1, n1, p1, "rust", 6), plate(o2, n2, p2, "steel", 6)]
    for o, n, pts in ((o1, n1, ((-40, 32), (38, 28), (-28, -40), (8, -42))), (o2, n2, ((-26, 48), (24, 36), (26, -48), (-22, -54)))): s, u, n = frame_of(n); out += [rivet(o + s * a + u * b + n * 3, n, 4) for a, b in pts]
    out.append(plate(A(-72, -98, 354), (0, -1, 0), [(-42, 24), (40, 26), (42, -24), (-40, -25)], "rust", 6)); out += [rivet(A(-72 + a, -101, 354 + b), (0, -1, 0), 4) for a in (-34, 32) for b in (-17, 17)]
    out.append(plate(A(-60, -92, 300), (0, -1, 0), [(-30, 30), (28, 30), (28, -30), (-30, -30)], "hole", 4))
    br = [(-42, 30), (-10, 34), (0, 20), (16, 30), (42, 34), (44, 6), (30, -6), (34, -26), (10, -32), (-8, -18), (-40, -14)]; out.append(plate(A(117, 146, 290), (1, 0, 0), br, "steel", 9)); out += [rivet(A(122, 146 + a, 290 - b), X_, 4) for a, b in ((-30, 16), (30, 18), (6, -14))]
    out += [plate(A(-60, 80, 300), (-1, 0, 0), [(-60, 60), (50, 66), (62, -50), (-50, -64)], "rust", 6), box(-128, -60, 20, 96, 300, 384, "rust", 3, 8)]; return join(out)


def exhaust():
    out = []
    for o, d, L in ((A(116, 72, 236), unit((.30, .66, .69)), 168), (A(6, 112, 168), unit((-.04, .22, .97)), 82)):
        k = L / 168; out.append(turned(o, d, [(0, .05), (0, 18), (10, 22), (12, 26), (92 * k, 26), (96 * k, 20), (108 * k, 20), (112 * k, 26), (L - 14, 26), (L - 12, 30), (L, 30), (L, 23), (L - 16, 22), (L - 16, .05)], "iron", 18)); s, u, n = frame_of(d)
        if L > 100: out += [turned(o + n * h + (s * np.cos(a) + u * np.sin(a)) * 25.4, s * np.cos(a) + u * np.sin(a), [(0, 5.4), (1.2, 5.4), (1.2, .05)], "hole", 8) for j, h in enumerate((28, 46, 64, 82)) for a in np.arange(7) * 2 * np.pi / 7 + j * .45]
    return join(out)


def mount():
    """Caja del cañón y su tambor."""
    ax = BARREL; out = [box(-150, -52, -72, 36, 206, 312, "iron", 4, 10), box(-142, -84, -100, -30, 168, 214, "steel", 3, 5), box(-146, -86, 36, 104, 220, 300, "brass", 3, 6), turned(ax + [0, -62, 0], (0, -1, 0), [(0, 50), (10, 52), (14, 48), (30, 48), (34, 53), (46, 53), (50, 46), (64, 46), (68, 40), (68, .05)], "iron", 26)]
    out += [slab([(-5, 44), (5, 44), (5, 57), (-5, 57)], 34, (ax + [0, -84, 0], np.array([-np.sin(a), 0, np.cos(a)]), np.array([np.cos(a), 0, np.sin(a)])), 1, 30, Q("steel")) for a in np.arange(12) * np.pi / 6]; return join(out)


def barrel():
    ax = BARREL; d = (0, -1, 0); out = [turned(ax, d, [(128, .05), (128, 38), (150, 38), (154, 33), (164, 33), (164, .05)], "steel", 24), turned(ax, d, [(160, 9), (250, 9)], "iron", 10), turned(ax, d, [(244, .05), (244, 33), (248, 38), (268, 38), (272, 33), (276, 33), (278, 37), (366, 38), (370, 34), (370, 25), (300, 23), (300, .05)], "rust", 26)]
    for a in np.arange(6) * np.pi / 3: r = np.array([np.cos(a), 0, np.sin(a)]); out += [turned(ax + r * 24, d, [(160, 8.6), (250, 8.6)], "steel", 10)]
    out += [turned(ax + np.array([np.cos(a) * 37.2, -h, np.sin(a) * 37.2]), (np.cos(a), 0, np.sin(a)), [(0, 7), (1.2, 7), (1.2, .05)], "hole", 9) for j, h in enumerate((302, 324, 346)) for a in np.arange(6) * np.pi / 3 + j * .52]
    out.append(turned(ax, d, [(298, 23.5), (301, 23.5), (301, .05)], "hole", 16)); return join(out)


def panel():
    """Mochila de atrás: ventilador, luces, rejillas y cilindros (el mismo aire que la de Pipo)."""
    f = A(30, 296, 243); out = [box(-50, 108, 196, 262, 176, 372, "iron", 4, 10), box(82, 130, 188, 298, 180, 280, "steel", 3, 4), box(-76, -24, 188, 296, 172, 280, "steel", 3, 4), box(-52, 104, 256, 286, 298, 358, "rust", 3, 8), box(2, 60, 268, 298, 292, 322, "iron", 3, 6)]
    out += [turned(f + [0, -34, 0], Y_, [(0, .05), (0, 50), (22, 50), (26, 47), (34, 47), (36, 43), (36, 37), (24, 36), (24, .05)], "steel", 28), turned(f, Y_, [(-8, 12), (2, 12), (6, 8), (8, .05)], "steel", 14)]
    for k in np.arange(12) * np.pi / 6: r = np.array([np.cos(k), 0, np.sin(k)]); s = np.cross(Y_, r); out.append(slab([(-3, 10), (3, 10), (6, 36), (-2, 36)], 2, (f + [0, -5, 0], unit(s + Y_ * .5), r), .4, 30, Q("iron")))
    for r, m in ((386, "steel"), (158, "iron")): out += [turned(A(-46, 262 if r > 200 else 190, r), X_, [(0, .05), (0, 16), (4, 21), (148, 21), (152, 16), (152, .05)], m, 18), *[turned(A(x, 262 if r > 200 else 190, r), X_, [(0, 21), (0, 23.5), (22, 23.5), (22, 21)], "brass", 18) for x in (-42, 76)]]
    out += [box(-66, -34, 294, 300, r, r + 8, "orange", 1) for r in (236, 248, 260)] + [box(-66, -34, 294, 298, r, r + 5, "hole", .5) for r in (186, 198)] + [turned(A(106, 298, 202), Y_, [(0, 9), (3, 9), (6, 6), (7, .05)], "redlamp", 12), turned(A(106, 298, 224), Y_, [(0, 6), (3, 6), (5, .05)], "green", 10)]
    out += [turned(A(130, 252, 215), X_, [(0, 24), (4, 24), (7, 20), (7, 13), (2, 11), (2, .05)], "steel", 18)]; return join(out)


def gears(): return join([turned(A(96, 52, 282), X_, [(0, 14), (24, 14)], "iron", 10), turned(A(-104, 24, 186), X_, [(0, 13), (60, 13)], "iron", 10), box(-60, -40, 0, 60, 160, 210, "iron", 2)])
def gear_a(): return gear(GEAR_A, X_, 58, 16, 12, "steel", .38)
def gear_b(): return gear(GEAR_B, X_, 45, 12, 14, "steel", .42)
def gear_top(): return gear(GEAR_TOP, X_, 68, 18, 15, "steel", .30, 5, 0, .64)


def loops():
    return join([loop([A(112, 58, 338), A(178, 74, 372), A(208, 108, 440), A(172, 140, 520), A(112, 158, 542), A(52, 168, 506), A(20, 170, 420)], 42, 17), loop([A(-120, 52, 344), A(-196, 62, 356), A(-232, 88, 424), A(-212, 118, 500), A(-150, 140, 536), A(-82, 152, 502), A(-28, 154, 416)], 38, 17)])


def cables():
    out = [cable([A(100, 262 - 40, 214), A(150, 236, 226), A(148, 170, 236), A(118, 120, 214), A(108, 90, 200)], "red", 4), cable([A(130, 252, 220), A(156, 220, 240), A(146, 160, 246), A(116, 112, 224)], "blue", 4), cable([A(122, 200, 280), A(140, 214, 380), A(132, 222, 452), A(120, 214, 460), A(116, 196, 400), A(108, 180, 330)], "blue", 4), cable([A(116, 150, 310), A(134, 176, 360), A(128, 190, 430), A(104, 180, 380)], "red", 4),
           cable([A(120, 110, 310), A(136, 104, 350), A(120, 80, 380), A(100, 60, 392)], "yellow", 4), cable([A(-6, -60, 146), A(30, -80, 128), A(66, -60, 130), A(90, -40, 146)], "red", 4), cable([A(20, -20, 140), A(44, -30, 116), A(70, 0, 122), A(80, 30, 142)], "yellow", 4), cable([A(-22, -96, 232), A(-14, -112, 262), A(24, -112, 292), A(72, -108, 288), A(98, -98, 280)], "blue", 3.4), cable([A(-26, -96, 226), A(-22, -114, 276), A(26, -116, 304), A(90, -104, 296)], "blue", 3.4),
           cable([A(-112, -252, 300), A(-112, -222, 324), A(-108, -170, 326), A(-104, -130, 306)], "red", 4), cable([A(-106, -246, 300), A(-104, -214, 334), A(-100, -166, 334), A(-96, -126, 308)], "blue", 4), cable([A(-60, 252, 262), A(-90, 240, 288), A(-118, 180, 292), A(-126, 104, 270)], "red", 4), cable([A(-60, 246, 274), A(-92, 232, 302), A(-124, 176, 304), A(-130, 104, 282)], "green", 3.6), cable([A(96, 276, 304), A(124, 288, 322), A(126, 286, 360), A(104, 270, 384)], "belt", 8), cable([A(-44, 276, 304), A(-72, 288, 322), A(-74, 286, 360), A(-50, 270, 384)], "belt", 8), cable([A(60, 292, 290), A(66, 306, 306), A(50, 310, 316), A(38, 300, 312)], "red", 4)]; return join(out)


ONE = ("disc", "mast", "battery", "smallbat", "gear_low", "cables_low", "plate_ring", "head", "lens_ring", "lens", "glow", "grille", "plates", "exhaust", "mount", "barrel", "panel", "gears", "gear_a", "gear_b", "gear_top", "loops", "cables")
JOBS = {n: (n, ()) for n in ONE}; JOBS.update({f"leg{i + 1}": ("leg", (i,)) for i in range(3)}); JOBS.update({f"leglow{i + 1}": ("leglow", (i,)) for i in range(3)})
