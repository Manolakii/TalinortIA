"""El cuerpo de Champaka: cabeza con barba, pulóver de cuello alto, manga y mano izquierda, y lo que es de raíces."""
from base import *

EYE = np.array([17.0, 466.5 - CX, zz(183.5)]); MOUTH = 221.5


def head_d(p):
    x, y, z = p; a = (np.abs(x), y, z)
    d = ell(p, P(0, 504, 160), (41, 45, 48)); d = smin(d, limb(p, [(*P(0, 487, 176), 37, 33), (*P(0, 481, 204), 34, 30), (*P(0, 474, 226), 26, 22)], 8, 2.4), 9)
    d = smin(d, ell(a, P(23, 468, 197), (12, 12, 11)), 7)                                             # pómulos
    d = smin(d, chain(a, [C(34, 508, 212, 8), C(24, 482, 232, 9.5), C(8, 464, 239, 9.5)], 3), 8)      # mandíbula
    d = smin(d, chain(a, [C(3, 457, 176, 5.6), C(17, 456, 172.5, 6), C(32, 466, 177, 5)], 2), 5)      # cejas
    d = smax(d, -ell(a, P(17, 452, 184.5), (11.5, 8.5, 6.6)), 4)
    d = smin(d, chain(p, [C(0, 459, 178, 4.6), C(0, 448.5, 197, 6.6)], 1), 4.5); d = smin(d, ell(a, P(8.2, 455, 202), (6.2, 7.2, 5)), 2.6); d = smax(d, -ell(a, P(5.5, 449.5, 206), (3, 4.2, 2.2)), 1)       # nariz ancha
    # Labios carnosos
    d = smin(d, chain(a, [C(0, 453.5, 218, 3.6), C(8, 456, 217.8, 3.2), C(15.5, 462, 221, 1.8)], 1), 2.6); d = smin(d, chain(a, [C(0, 453.5, 225.6, 4.2), C(8, 457, 225.4, 3.6), C(15, 462, 222, 1.8)], 1), 2.6)
    d = smin(d, limb(p, [(*P(0, 512, 200), 36, 34), (*P(0, 520, 262), 40, 40)], 4), 8)
    lid = np.sqrt(sum((a[i] - EYE[i]) ** 2 for i in range(3))) - 9.2; u, w = a[0] - EYE[0], z - EYE[2]
    slit = np.maximum(np.abs(w + .3 - .05 * u) - 3.5 * np.sqrt(np.clip(1 - (u / 8.6) ** 2, 0, 1)), a[1] - EYE[1])
    return smin(d, np.maximum(lid, -slit), 1.8)


def beard_mask(x, c, r):
    """> 0 donde hay barba o pelo rapado."""
    ax_ = np.abs(x); chin = np.minimum(r - np.interp(ax_, [0, 9, 17, 24, 30, 38, 44], [231, 231, 224, 219, 206, 192, 176]), 520 - c + np.clip((r - 206) * .4, -20, 10))
    lip = 5.0 - np.hypot((ax_ - 9) / 1.9, r - 212.5) + 1.0; lip = np.where(ax_ < 9, 4.6 - np.abs(r - 211.6), lip); side = 5.2 - np.abs(ax_ - 20.5 + (r - 215) * .10) - np.clip(212 - r, 0, 99) - np.clip(r - 232, 0, 99)
    hair = np.minimum(np.interp(c, [470, 500, 512, 530, 545], [168, 171, 186, 204, 208]) - r, 60); hair = np.where((c > 498), hair, r * 0 - 5)
    soul = 3.6 - np.abs(x) - np.clip(226 - r, 0, 99) - np.clip(r - 234, 0, 99); return np.maximum.reduce([chin, np.where(c < 476, np.maximum(lip, side), -5), hair, np.where(c < 476, soul, -5)])


def head():
    x, y, z, info = grid((-52, 436 - CX, zz(262)), (52, 556 - CX, zz(108)), 1.0); p = (x, y, z); a = (np.abs(x), y, z); d = head_d(p); row, col = FLOOR - z, y + CX
    d = smin(d, ell(a, P(43, 513, 190), (6, 9, 13.5)), 2.5); d = smax(d, -ell(a, P(49, 510, 189), (5, 5.5, 8.5)), 2)                                          # orejas
    b = np.clip(beard_mask(x, col, row) / 4, 0, 1); d = d - b * (1.8 + 1.0 * noise(p, (3.4, 3.4, 9), 2)) * (row > 205) - b * .8 * (row <= 205)
    d = smax(d, -np.maximum(np.abs(row - MOUTH - .4 * np.cos(x / 5)) - .7, np.maximum(np.abs(x) - 14, col - 462)), .6); return mesh(np.maximum(d, zz(256) - z), info, 1)


def eyes(): return join([ball(EYE * [s, 1, 1], 8.2, 18, 12) for s in (1, -1)])


def ribs(an, n, w=.30): return np.clip((np.abs(((an * n) % 1) - .5) - w) / (.5 - w), 0, 1)


def sweater():
    """Pulóver de cuello alto, acanalado."""
    x, y, z, info = grid((-112, 408 - CX, zz(520)), (112, 604 - CX, zz(212)), 1.7); p = (x, y, z); row = FLOOR - z
    t = np.maximum(torso_d(p, -2), z - zz(236)); d = smin(t, upper_d(p, -4), 6)
    roll = limb(p, [(*P(0, 510, 224), 45, 47), (*P(0, 512, 246), 49, 53), (*P(0, 514, 262), 58, 62)], 5); fold = 3.4 * np.abs(np.sin(np.clip((row - 222) / 20, 0, 1) * np.pi)) ** .7 + 2.2 * np.sin(np.clip((row - 243) / 13, 0, 1) * np.pi); d = smin(d, roll - fold, 5)
    an = np.arctan2(x, -(y - (512 - CX))) / (2 * np.pi); d = d + 1.5 * ribs(an + .01 * noise(p, 60, 3), 46) * np.clip((row - 226) / 6, 0, 1)
    d = d + 2.0 * noise(p, (50, 50, 14), 5) * np.clip((row - 280) / 40, 0, 1) + 2.2 * np.clip(np.sin((row + .22 * x) / 6.4 + 2.5 * noise(p, 60, 8)), 0, 1) * np.clip((row - 405) / 30, 0, 1)
    d = np.maximum(d, z - zz(220)); d = np.maximum(d, -limb(p, [(*P(0, 508, 205), 39, 40), (*P(0, 510, 236), 39, 40)], 2)); return mesh(np.maximum(d, zz(512) - z), info, 1)


S_, E_, W_ = np.array(SHOULDER), np.array(ELBOW), np.array(WRIST)
SLEEVE = [(*P(110, 535, 280), 37, 48), (*P(130, 541, 320), 41, 47), (*P(143, 549, 362), 39, 45), (*P(158, 556, 410), 32, 38), (*P(175, 548, 455), 28, 34), (*P(190, 532, 495), 24, 27), (*P(199, 522, 520), 22, 24)]


def sleeve_d(p, off=0.0): return limb(p, [(*a[:3], a[3] + off, a[4] + off) for a in SLEEVE], 8)


SL_AX = spline([a[:3] for a in SLEEVE], 10); SL_S = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(SL_AX, axis=0), axis=1))])


def sleeve_st(pts):
    i = cKDTree(SL_AX).query(pts, workers=4)[1]; i0, i1 = np.maximum(i - 1, 0), np.minimum(i + 1, len(SL_AX) - 1); T = SL_AX[i1] - SL_AX[i0]; T /= np.linalg.norm(T, axis=1, keepdims=True); r = pts - SL_AX[i]; a = (r * T).sum(1); r = r - T * a[:, None]; return SL_S[i] + a, np.arctan2(r[:, 0], -r[:, 1])


CUFF = 104.0                                     # hasta dónde llega la manga corta de arriba (largo sobre la manga)


def sleeve():
    """Manga izquierda: corta y gorda hasta la vivo marrón, y larga y ajustada abajo."""
    x, y, z, info = grid((66, 470 - CX, zz(536)), (232, 614 - CX, zz(222)), 1.6); p = (x, y, z); d = sleeve_d(p); s, an = (v.reshape(x.shape).astype(np.float32) for v in sleeve_st(np.stack([x.ravel(), y.ravel(), z.ravel()], 1)))
    up = np.clip((CUFF - s) / 4 + .5, 0, 1); d = d - 5.0 * up; d = d + 1.3 * ribs(an / 6.2832 + .02 * noise(p, 50, 3), 17, .34)
    d = d + 2.6 * noise((x, y, s), (44, 44, 15), 5) * (1 - up) + 2.4 * np.clip(np.sin(s / 4.6 + 1.2 * np.sin(an + .8) + 2 * noise(p, 40, 9)), 0, 1) * np.clip(1 - np.abs(s - 152) / 34, 0, 1) + 1.8 * np.clip(np.sin(s / 5.2 + an), 0, 1) * np.clip((s - 236) / 12, 0, 1)
    d = d - 1.8 * np.clip((s - 246) / 2, 0, 1); d = np.maximum(d, s - 262); d = np.maximum(d, 66 - x); return mesh(d, info, 1)


def hand():
    x, y, z, info = grid((166, 456 - CX, zz(646)), (246, 562 - CX, zz(506)), 1.1); p = (x, y, z)
    d = limb(p, [(*P(199, 522, 512), 15.5, 19), (*P(206, 519, 540), 16.5, 25), (*P(216, 517, 566), 15, 30), (*P(220, 518, 582), 13, 30)], 7, 2.4); d = smin(d, limb(p, [(*P(197, 498, 542), 13, 14), (*P(207, 510, 556), 14, 16)], 4), 9); fs = None
    for pts in HAND["fingers"]:
        f = chain(p, [(*a, r) for a, r in pts], 1.8)
        for a, r in pts[:3]: f = smin(f, ell(p, a, (r * 1.10, r * 1.08, r)), 2)
        fs = f if fs is None else np.minimum(fs, f)
    d = smin(d, fs, 2.8); d = smin(d, chain(p, [(*a, r) for a, r in THUMB], 2), 4)
    for col in (504, 518, 532): d = d + 1.2 * np.exp(-((y - (col - CX)) / 2.6) ** 2) * np.clip((x - 212) / 6, 0, 1) * np.clip((FLOOR - z - 548) / 20, 0, 1) * (FLOOR - z < 592)
    return mesh(np.maximum(d, z - zz(512)), info, 1)


# ---------------------------------------------------------------- raíces
def arm_core(p):
    d = limb(p, ARM_R, 9); d = smin(d, ell(p, (-104, 6, zz(278)), (42, 48, 40)), 14); d = smin(d, limb(p, [(-96, -28, zz(292), 32, 30), (-68, -54, zz(318), 28, 24)], 8), 12)
    return smin(d, limb(p, [(-104, 10, zz(262), 30, 34), (-84, 4, zz(246), 14, 24)], 6), 12)


def arm():
    """Brazo derecho: hombro y mano de micelio, antebrazo de raíces."""
    x, y, z, info = grid((-240, -96, zz(676)), (-34, 84, zz(226)), 1.55); p = (x, y, z); row = FLOOR - z; pts = np.stack([x.ravel(), y.ravel(), z.ravel()], 1)
    d = arm_core(p); r = roots_d(p, ROOTS["A"], 2.6); d = smin(d + 5.0 * np.clip((row - 395) / 40, 0, 1) * np.clip((560 - row) / 30, 0, 1), r, 3); fs = None
    for pts_ in HAND_R:
        f = chain(p, [(*a, q) for a, q in pts_], 3.0)
        for a, q in pts_[:3]: f = smin(f, ell(p, a + [-1.5, 0, 0], (q * 1.12, q * 1.02, q * 1.25)), 2.4)
        fs = f if fs is None else np.minimum(fs, f)
    d = smin(d, fs, 3); th = chain(p, [(*a, q) for a, q in THUMB_R], 3)
    for a, q in THUMB_R[1:3]: th = smin(th, ell(p, a, (q * 1.15, q * 1.15, q * 1.2)), 2)
    d = smin(d, smin(th, limb(p, [(-190, -14, zz(540), 14, 18), (*THUMB_R[0][0], 11, 11)], 4), 5), 5); d = smin(d, cone(p, (-150, 34, zz(412)), (-184, 30, zz(398)), 20, 11), 6)                 # el tocón del codo
    net = np.full(x.size, 9.0, np.float32); m = np.abs(d.ravel()) < 7; net[m] = web(pts[m]); net = net.reshape(x.shape); amount, disc = web_amount(x, y, row); d = d + amount * (5.6 * np.clip((net - .9) / 3.0, 0, 1) - 1.6)
    d = d - 2.6 * np.clip(1 - np.abs(disc - 1.0) / .10, 0, 1) + 1.2 * noise(p, (9, 9, 30), 5); d = smax(d, x + 94 - 16 * np.clip((row - 246) / 18, 0, 1) - 60 * np.clip((row - 284) / 14, 0, 1), 3); return mesh(d, info, 1)


def leg(s):
    k = 1 if s == "L" else -1; lo, hi = ((36, -78, 0), (184, 92, zz(700))) if k > 0 else ((-206, -122, 0), (-26, 90, zz(700)))
    x, y, z, info = grid(lo, hi, 1.5); p = (x, y, z); ax = AXIS_L if k > 0 else AXIS_R; d = roots_d(p, ROOTS[s], .8); d = smin(d, chain(p, [(*a[:3], a[3] * .30) for a in ax], 6), 1.5); return mesh(np.maximum(d, 1.5 - z), info, 1)


JOBS = {"head": ("head", ()), "eyes": ("eyes", ()), "sweater": ("sweater", ()), "sleeve.L": ("sleeve", ()), "hand.L": ("hand", ()), "arm.R": ("arm", ()), "leg.L": ("leg", ("L",)), "leg.R": ("leg", ("R",))}
