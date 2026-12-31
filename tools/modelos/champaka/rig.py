"""Esqueleto, pesos y animaciones del Capitán Champaka. Sin abrir Blender:
blender -b --factory-startup -P rig.py -- <modelo.npz> <huesos.npz> <textura.png> <salida.glb> [copia.blend]"""
import os
HERE = os.path.dirname(os.path.abspath(__file__)); COMUN = os.path.join(HERE, "..", "comun")
S, TITLE = 2.4 / 893.0, "Champaka"
exec(open(os.path.join(COMUN, "rig.py"), encoding="utf-8").read())
SHO, ELB, WRI, HIP, KNEE, ANK, BALL = (tuple(h[k].tolist()) for k in ("SHOULDER", "ELBOW", "WRIST", "HIP", "KNEE", "ANKLE", "BALL"))
TOE = tuple(np.array(BALL) + nrm((np.array(BALL) - np.array(ANK)) * [1, 1, 0]) * 40)
FING, THUMB = {"L": h["fing"], "R": h["fing_r"]}, {"L": h["thumb"], "R": h["thumb_r"]}; NECK = [P(0, 520, 268), P(0, 510, 214), P(0, 505, 60)]
BONES.update({"hips": (None, P(0, 508, 530), P(0, 508, 490)), "spine": ("hips", P(0, 508, 482), P(0, 508, 400)), "chest": ("spine", P(0, 508, 400), P(0, 516, 274)), "neck": ("chest", NECK[0], NECK[1]), "head": ("neck", NECK[1], NECK[2])})
kn = [tuple(FING["L"][:, j].mean(0)) for j in range(4)]
for s, k in (("L", 1), ("R", -1)):
    f = lambda q: (q[0] * k, q[1], q[2]); th_ = THUMB["L"]
    BONES[f"clavicle.{s}"] = ("chest", f((26, SHO[1] - 6, SHO[2] + 4)), f(SHO)); BONES[f"upper_arm.{s}"] = (f"clavicle.{s}", f(SHO), f(ELB)); BONES[f"forearm.{s}"] = (f"upper_arm.{s}", f(ELB), f(WRI)); BONES[f"hand.{s}"] = (f"forearm.{s}", f(WRI), f(kn[0]))
    BONES[f"fingers1.{s}"] = (f"hand.{s}", f(kn[0]), f(kn[1])); BONES[f"fingers2.{s}"] = (f"fingers1.{s}", f(kn[1]), f(kn[3])); BONES[f"thumb.{s}"] = (f"hand.{s}", f(th_[0]), f(th_[3]))
    BONES[f"thigh.{s}"] = ("hips", f(HIP), f(KNEE)); BONES[f"shin.{s}"] = (f"thigh.{s}", f(KNEE), f(ANK)); BONES[f"foot.{s}"] = (f"shin.{s}", f(ANK), f(BALL)); BONES[f"toe.{s}"] = (f"foot.{s}", f(BALL), f(TOE))
# Faldón del chaleco: cinco tiras que cuelgan de la cintura (adelante, costados y espalda).
FLAP = {"hips_fl": (84, 432, (0, -1, 0)), "hips_fr": (-84, 432, (0, -1, 0)), "hips_sl": (126, 512, (1, 0, 0)), "hips_sr": (-126, 512, (-1, 0, 0)), "hips_b": (0, 610, (0, 1, 0))}
HANG = {}
for i, (b, (x_, c_, aw)) in enumerate(FLAP.items()):
    a, m1, t = P(x_ * .93, 512 + (c_ - 512) * .93, 462), P(x_ * .97, 512 + (c_ - 512) * .97, 505), P(x_, c_, 552); BONES[f"{b}_1"] = ("hips", a, m1); BONES[f"{b}_2"] = (f"{b}_1", m1, t); HANG[b] = dict(n=2, lag=.10, loose=.55, wind=.34 if b == "hips_b" else .10, sway=.10, away=aw, ph=i * 1.1)

# ---------------------------------------------------------------- pesos
start_weights()


def torso(mask, k=1.0):
    a, b = st(zz(520), zz(470), z), st(zz(440), zz(372), z); put(mask, "hips", (1 - a) * k); put(mask, "spine", a * (1 - b) * k); put(mask, "chest", a * b * k)


hd = isin("head"); nc = st(236, 266, row); nh = 1 - st(206, 238, row); back_ = np.clip(1 - nh - nc, 0, 1)
put(hd, "chest", nc * (1 - nh)); put(hd, "neck", back_); put(hd, "head", np.maximum(1 - nc * (1 - nh) - back_, 0)); put(isin("eyes", "hat", "hat_caps", "hat_vines"), "head", 1.0)
put(isin("collar", "caps_chest", "necklace"), "chest", 1.0); torso(isin("sling")); put(isin("belt", "buckle", "loops"), "hips", 1.0)
# Chaleco: arriba con el torso; el faldón, con sus tiras.
ve = isin("vest"); fl = st(446, 492, row); torso(ve, 1 - fl); an_ = np.arctan2(x, -(y + 4)); mid = {"hips_fl": .75, "hips_fr": -.75, "hips_sl": 1.65, "hips_sr": -1.65, "hips_b": math.pi}
near = {b: np.exp(-(np.abs((an_ - a + math.pi) % (2 * math.pi) - math.pi) / .55) ** 2) for b, a in mid.items()}; tot = sum(near.values()); low = st(488, 522, row)
for b in FLAP: put(ve, f"{b}_1", fl * near[b] / tot * (1 - low)); put(ve, f"{b}_2", fl * near[b] / tot * low)
for s, k in (("L", 1), ("R", -1)):
    here = (side_of == s) | ((side_of == "") & (x * k > 0)); q = V * [k, 1, 1]
    c = lambda p0, p1, o: (q - np.array(o)) @ nrm(np.array(p1) - np.array(p0))
    e = st(-24, 24, .5 * (c(SHO, ELB, ELB) + c(ELB, WRI, ELB))); w = st(-10, 16, c(ELB, WRI, WRI)); down_ = c(SHO, ELB, SHO); u_ = st(-20, 40, down_)
    # Torso cerca del hombro: acompaña un poco.
    sw = isin("sweater") & here; sl = st(82, 116, ax) * (1 - st(330, 390, row)) * .45; torso(sw, 1 - sl); put(sw, f"clavicle.{s}", sl)
    v2 = ve & here; up_ = st(80, 128, ax) * (1 - st(290, 380, row)) * .55; W[v2] *= (1 - up_[v2])[:, None]; put(v2, f"clavicle.{s}", up_); ah = isin("armhole") & here; put(ah, "chest", .55); put(ah, f"clavicle.{s}", .45)
    f1p, f2p, th_p = np.array([FING[s][:, j].mean(0) * [k, 1, 1] for j in range(4)]), FING[s] * [k, 1, 1], THUMB[s] * [k, 1, 1]
    d1 = nrm(f1p[1] - f1p[0]); f1 = st(-8, 8, (q - f1p[0]) @ d1); f2 = st(-6, 6, (q - f1p[1]) @ nrm(f1p[3] - f1p[1])); _, dt = along(q, th_p); dfs = np.min([along(q, f2p[i])[1] for i in range(4)], 0); th = (dt < dfs) * (1 - st(14, 22, dt)) * st(546, 566, row); f1, f2 = f1 * (1 - th), f2 * (1 - th)
    for m_, inner in ((isin("sleeve") & here, (70, 108)), (isin("arm") & here, (76, 116))):
        if not m_.any(): continue
        sl = st(*inner, ax + np.clip(row - 285, 0, 60) * (.5 if s == "L" else .0)); put(m_, "chest", 1 - sl); put(m_, f"clavicle.{s}", sl * (1 - u_) * .5); arm_ = sl * (1 - (1 - u_) * .5); put(m_, f"upper_arm.{s}", arm_ * (1 - e)); lo_ = arm_ * e
        if s == "L": put(m_, "forearm.L", lo_); continue
        put(m_, "forearm.R", lo_ * (1 - w)); lo_ = lo_ * w; put(m_, "hand.R", lo_ * (1 - th) * (1 - f1)); put(m_, "thumb.R", lo_ * th); put(m_, "fingers1.R", lo_ * (1 - th) * f1 * (1 - f2)); put(m_, "fingers2.R", lo_ * (1 - th) * f1 * f2)
    hn = isin("hand") & here; put(hn, f"forearm.{s}", 1 - w); put(hn, f"hand.{s}", w * (1 - th) * (1 - f1)); put(hn, f"thumb.{s}", w * th); put(hn, f"fingers1.{s}", w * (1 - th) * f1 * (1 - f2)); put(hn, f"fingers2.{s}", w * (1 - th) * f1 * f2)
    put(isin("band") & here, f"upper_arm.{s}", .9); put(isin("band") & here, f"forearm.{s}", .1); put(isin("caps_sleeve", "caps_up") & here, f"upper_arm.{s}", .82); put(isin("caps_sleeve", "caps_up") & here, f"clavicle.{s}", .18); put(isin("caps_fore") & here, f"forearm.{s}", 1.0)
    # Piernas
    lg = isin("shorts") & here; other = "R" if s == "L" else "L"; leg = 1 - st(zz(640), zz(552), z); md = st(0, 22, ax) * .5 + .5; kn_ = .30 * st(680, 735, row)
    put(lg, "hips", 1 - leg); put(lg, f"thigh.{s}", leg * (1 - kn_) * md); put(lg, f"thigh.{other}", leg * (1 - kn_) * (1 - md)); put(lg, f"shin.{s}", leg * kn_)
    hm = isin("hem") & here; put(hm, f"thigh.{s}", 1 - kn_); put(hm, f"shin.{s}", kn_); put(isin("pad") & here, f"thigh.{s}", .80); put(isin("pad") & here, f"shin.{s}", .20)
    lr = isin("leg") & here; kne = 1 - st(zz(744), zz(694), z); ab = st(872, 918, row); te = st(-14, 18, (q - np.array(BALL)) @ nrm(np.array(TOE) - np.array(BALL))) * .8; put(lr, f"thigh.{s}", 1 - kne); put(lr, f"shin.{s}", kne * (1 - ab)); put(lr, f"foot.{s}", kne * ab * (1 - te)); put(lr, f"toe.{s}", kne * ab * te)
    cl = isin("caps_leg") & here; put(cl, f"shin.{s}", 1.0)
# Los hilos claros van con el pedazo de brazo que tienen debajo.
ar, tr = np.flatnonzero(isin("arm")), np.flatnonzero(isin("threads"))
for i in range(0, len(tr), 400): j = tr[i:i + 400]; W[j] = W[ar[((V[j][:, None] - V[ar][None]) ** 2).sum(2).argmin(1)]]
finish((), (os.path.join(HERE, "anims.py"),))
