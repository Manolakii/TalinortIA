"""Piezas del arma de Pipo."""
from base import *


def volume(poly, w, step=2.6, pad=9):
    q = np.array(poly, float); lo, hi = q.min(0) - pad, q.max(0) + pad; a, b = at(hi[0], hi[1]), at(lo[0], lo[1]); x, y, z, info = grid((-w - pad, a[1], a[2]), (w + pad, b[1], b[2]), step); return (x, y, z), GX - y, GY - (z - ZH), info


def outline(p, poly): q = np.array([(GX - a, GY - b + ZH) for a, b in poly], float); return inside_distance(p[1][0], p[2][0], q)[None]
def rounded(d, side, w, r): e1, e2 = d + r, np.abs(side) - w + r; return np.sqrt(np.maximum(e1, 0) ** 2 + np.maximum(e2, 0) ** 2) + np.minimum(np.maximum(e1, e2), 0) - r
def done(d, info, keep=1): return mesh(nd.gaussian_filter(d, .55), info, keep)
def turned(c, r, profile, seg=24, axis=(0, -1.0, 0), q=None, crease=32, squash=1.0, x=0.0): return lathe(at(c, r, x), axis, profile, seg, squash, None, crease, q)
def slab_(poly, w, bevel=1.5, q=None, x=0.0): return slab([(-(a - GX), GY - b + ZH) for a, b in poly], w, ((x, 0, 0), (0, 1, 0), (0, 0, 1)), bevel, 30, q)
def both(poly, w, x, bevel=1.5, q=None): return [slab_(poly, w, bevel, q, s * x) for s in (1, -1)]


def solid_(name):
    poly, w, rd = SOLIDS[name]; p, c, r, info = volume(poly, w); d = outline(p, poly)
    if name == "grip": return done((np.sqrt(np.clip((d + 26) / 26, 0, None) ** 2 + (p[0] / w) ** 2) - 1) * 22, info)
    if name.startswith("blue"): w = w - 10 * np.clip((np.abs(r - (346 if name == "blue_up" else 477)) * -1 + 16) / 16, 0, 1)            # canto de afuera achaflanado
    e = rounded(d, p[0], w, rd)
    if name == "core":                                                                 # agujeros de ventilación
        for h in (543, 592, 644, 698, 752): e = smax(e, -np.maximum(np.hypot(c - h, r - 409) - 9.5, 40 - np.abs(p[0])), 1.2)
    if name in ("rail_up", "rail_low"):                                                 # boca hueca, en V
        k = np.maximum(np.abs(p[0]) - 17, np.maximum(893 - c, np.abs(r - (350 if name == "rail_up" else 474)) - (17 if name == "rail_up" else 19))); e = smax(e, -k, 1.5)
    if name in ("butt", "stock", "receiver"): e = smax(e, -np.maximum(np.abs(outline(p, poly) + 13) - 1.4, 5 * 0 + (w - 2.6) - np.abs(p[0])), .8)       # canaleta que sigue el contorno
    return done(e, info)


def frame(): p, c, r, info = volume(FRAME, 16); return done(rounded(np.maximum(outline(p, FRAME), -outline(p, HOLE)), p[0], 15, 4), info)


def handle():
    c, r = HANDLE; out = [slab_([(c - 76, 264), (c - 64, 248), (c - 46, 248), (c - 43, 264), (c - 46, 336), (c - 74, 338)], 25, 3), slab_([(c + 43, 248), (c + 60, 248), (c + 70, 264), (c + 76, 326), (c + 48, 326), (c + 43, 264)], 25, 3)]
    out.append(turned(c - 50, r + 12, [(0, 10), (100, 10)], 12, q=(0, 0))); return join(out)


def handle_grip():
    c, r = HANDLE; pr = [(-43, .05), (-43, 13)] + [(-40 + 10 * k + d, w) for k in range(8) for d, w in ((0, 13), (3, 15.5), (7, 15.5))] + [(43, 13), (43, .05)]; return turned(c, r + 12, pr, 16)


def drum():
    """Tambor: cuerpo con nervios y tapa con ventanas. q[0]: 0 acero, 1 tapa, 2 ventana."""
    x, c, r, R_ = DRUM; T = lambda pr, q: turned(c, r, pr, 36, q=(q, 0), x=x); out = [T([(-86, .05), (-86, R_ - 8), (-80, R_), (-66, R_), (-60, R_ - 7), (54, R_ - 7), (60, R_), (76, R_), (82, R_ - 8), (82, R_ - 14), (79, R_ - 18), (79, 30), (82, 28), (92, 26), (92, 15), (88, 13), (88, .05)], 0)]
    o = at(c, r, x); F_ = np.array([0, -1.0, 0])
    for a in np.linspace(0, 2 * np.pi, 9, endpoint=False): d = np.array([np.cos(a), 0, np.sin(a)]); out.append(slab([(-8, -58), (8, -58), (8, 52), (-8, 52)], 10, (o + d * (R_ - 6), unit(np.cross(F_, d)), F_), 2, 30, (0, 0)))
    for a in np.linspace(.35, 2 * np.pi + .35, 6, endpoint=False):
        t = np.linspace(-.36, .36, 6); pts = [(np.cos(a + u) * rr, np.sin(a + u) * rr) for rr, tt in ((R_ - 24, t), (40, t[::-1])) for u in tt]; out.append(slab(pts, 5, (o + F_ * 78.6, np.array([1.0, 0, 0]), np.array([0, 0, 1.0])), 1.2, 30, (2, 0)))
    return join(out)


def drum_glow():
    """Ranuras del tambor que se prenden con la Racha."""
    x, c, r, R_ = DRUM; o = at(c, r, x); F_ = np.array([0, -1.0, 0]); out = []
    for a in np.linspace(0, 2 * np.pi, 9, endpoint=False) + np.pi / 9: d = np.array([np.cos(a), 0, np.sin(a)]); out.append(slab([(-9, -44), (9, -44), (9, 40), (-9, 40)], 5, (o + d * (R_ - 6), unit(np.cross(F_, d)), F_), 1.4, 30))
    return join(out)


def box_side():
    """Caja del costado del cajón, con tornillos. q[0]: 0 acero, 1 remache."""
    out = both([(300, 400), (370, 400), (376, 450), (372, 458), (300, 458), (295, 450)], 12, 55, 3) + both([(308, 412), (362, 412), (366, 446), (306, 446)], 5, 62, 1.5) + both([(278, 444), (292, 438), (300, 466), (278, 470)], 8, 53, 1.5)
    for c, r, x in ((258, 362, 27), (306, 348, 52), (386, 350, 52), (853, 360, 63), (868, 362, 60), (853, 380, 63), (853, 440, 63), (853, 463, 60), (316, 420, 64), (356, 420, 64)): out += [lathe(at(c, r, s * x), (s, 0, 0), [(-2, 4.4), (1.5, 3.8), (2.4, .05)], 8, q=(1, 0)) for s in (1, -1)]
    return join(out)


def gold_bits(): return join(both([(414, 380), (456, 380), (461, 388), (461, 405), (456, 412), (414, 412)], 12, 62, 3) + both([(238, 348), (284, 348), (284, 430), (268, 430), (246, 402), (246, 378), (238, 372)], 5, 27, 1.4, (1, 0)))
def silver(): return join(both([(478, 366), (554, 364), (546, 389), (490, 389), (476, 380)], 12, 64, 3.5) + both([(478, 420), (546, 418), (556, 445), (490, 445), (476, 432)], 12, 64, 3.5) + both([(806, 398), (820, 398), (820, 434), (806, 434)], 12, 56, 2.5) + both([(842, 398), (858, 398), (858, 434), (842, 434)], 12, 56, 2.5) + [slab_([(566, 312), (598, 310), (602, 332), (562, 334)], 30, 3), slab_([(792, 314), (836, 312), (838, 330), (788, 332)], 34, 3)])
def muzzle(): return turned(0, AXIS, [(866, 24), (872, 27), (906, 27), (910, 33), (940, 34), (946, 30), (946, 21), (940, 19), (902, 19), (902, .05)], 26)
def hose(): return tube_mesh(spline([at(160, 356, 28), at(196, 360, 33), at(222, 336, 32), at(254, 318, 26), at(292, 326, 20)], 7), 6.5, 9)


def sling():
    """Correa de cuero, con sus dos argollas."""
    c = spline([at(176, 588), at(200, 626, 4), at(268, 668, 10), at(380, 694, 14), at(520, 692, 14), at(648, 648, 8), at(724, 588, 2), at(756, 548)], 5); t = np.gradient(c, axis=0); n = np.stack([0 * t[:, 0], t[:, 2], -t[:, 1]], 1); s = strap(c, 27, 5, n, False); s = (*s[:3], np.stack([np.zeros(len(s[0])), s[3][:, 1]], 1).astype(np.float32)); out = [s]
    for a, b in ((at(168, 574), at(176, 592)), (at(766, 508), at(757, 546))): d = unit(b - a); w = np.array([1.0, 0, 0]); m = (a + b) / 2; L = np.linalg.norm(b - a) / 2 + 4; out.append(tube_mesh(np.array([m - d * L - w * 8, m - d * L + w * 8, m + d * L + w * 16, m + d * L - w * 16]), 3, 7, True, (1, 0)))
    return join(out)


COILS = (640, 706, 772)


def coils():
    """Bobinas de Tesla sobre el riel. q[0]: 0 acero, 1 cobre."""
    out = [slab_([(612, 322), (620, 312), (796, 312), (804, 322)], 30, 3, (0, 0))]
    for c in COILS: o = at(c, 314); out += [lathe(o, (0, 0, 1), [(0, 15), (4, 15), (6, 9), (38, 9)], 14, q=(0, 0))] + [lathe(o + [0, 0, 7 + 8 * k], (0, 0, 1), [(0, 9), (1, 13), (4.4, 13), (5.4, 9)], 14, q=(1, 0)) for k in range(4)]
    for s in (1, -1): out.append(tube_mesh(spline([at(612, 318, s * 12), at(588, 296, s * 20), at(556, 306, s * 30), at(530, 330, s * 40)], 7), 4.2, 8, q=(1, 0)))
    return join(out)


def coil_glow(): return join([ball(at(c, 268), 13.5, 16, 10) for c in COILS] + [lathe(at(c, 314), (0, 0, 1), [(4.4 + 8 * k, 9.6), (7.4 + 8 * k, 9.6)], 12) for c in COILS for k in range(1, 4)])
def beads(): a = np.linspace(0, 2 * np.pi, 10, endpoint=False) + .31; return join([ball(at(918, AXIS) + [np.cos(t) * 38, 0, np.sin(t) * 38], 7.2, 12, 8) for t in a])


def bolt(seed):
    """Rayos que saltan de bobina en bobina y a la boca."""
    g = rnd(seed); out = []; tips = [at(c, 268) for c in COILS] + [at(918, AXIS - 38, 10 * (-1) ** seed), at(948, AXIS, 0)]
    for a, b in list(zip(tips[:-1], tips[1:])) + [(tips[2], at(918, AXIS + 20, 34 * (-1) ** seed)), (tips[0], at(500, 300, 20 * (-1) ** seed))]:
        n = 6; t = np.linspace(0, 1, n)[:, None]; p = a + (b - a) * t + g.normal(size=(n, 3)) * 11 * np.sin(t * np.pi) + np.array([0, 0, 15.0]) * np.sin(t * np.pi); out.append(tube_mesh(p, 2.2 * (1 - .5 * np.abs(t[:, 0] - .5)), 5, q=(0, 0)))
    return join(out)


JOBS = {n: ("solid_", (n,)) for n in SOLIDS}
JOBS.update({n: (n, ()) for n in ("frame", "handle", "handle_grip", "drum", "drum_glow", "box_side", "gold_bits", "silver", "muzzle", "hose", "sling", "coils", "coil_glow", "beads")})
JOBS.update({"bolt_a": ("bolt", (3,)), "bolt_b": ("bolt", (8,))})
