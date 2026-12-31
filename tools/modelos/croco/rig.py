"""Esqueleto, pesos y animaciones del Croco. Sin abrir Blender:
blender -b --factory-startup -P rig.py -- <modelo.npz> <huesos.npz> <textura.png> <salida.glb> [copia.blend]"""
import os
HERE = os.path.dirname(os.path.abspath(__file__)); COMUN = os.path.join(HERE, "..", "comun")
S, TITLE = 2.15 / 897.0, "Croco"            # con el sombrero mide 2,15 m; sin él, los 2 m de todos
exec(open(os.path.join(COMUN, "rig.py"), encoding="utf-8").read())

SHO, ELB, WRI, HIP, KNEE, ANK, BALL = (tuple(h[k].tolist()) for k in ("SHOULDER", "ELBOW", "WRIST", "HIP", "KNEE", "ANKLE", "BALL"))
TOE = tuple(np.array(BALL) + nrm(np.array(BALL) - np.array(ANK) * [1, 1, 0]) * [1, 1, 0] * 40)
FING, THUMB, TAIL, LIP = h["fing"], h["thumb"], h["tail"][:, :3], h["lip"]
TAIL_N, TAIL_R = 7, [float(r) * S for r in h["tail"][:, 3]]
STRIP = [P(138, 594, 366), P(136, 612, 424), P(136, 634, 486), P(144, 654, 552)]; CORD = [P(101, 440, 530), P(110, 436, 575), P(112, 436, 640)]
NECK = [P(0, 512, 268), P(0, 505, 206), P(0, 470, 130)]; JAW = [P(0, 486, 182), P(0, 340, 206)]
BONES.update({"hips": (None, P(0, 512, 508), P(0, 512, 470)), "spine": ("hips", P(0, 512, 468), P(0, 512, 392)), "chest": ("spine", P(0, 512, 392), P(0, 512, 270)),
              "neck": ("chest", NECK[0], NECK[1]), "head": ("neck", NECK[1], NECK[2]), "jaw": ("head", JAW[0], JAW[1])})
for i in range(TAIL_N): BONES[f"hips_tail_{i + 1}"] = ("hips" if i == 0 else f"hips_tail_{i}", tuple(TAIL[i]), tuple(TAIL[i + 1]))
for i in range(3): BONES[f"hips_poncho_{i + 1}"] = ("chest" if i == 0 else f"hips_poncho_{i}", STRIP[i], STRIP[i + 1])
for i in range(2): BONES[f"hips_bolas_{i + 1}"] = ("hips" if i == 0 else f"hips_bolas_{i}", CORD[i], CORD[i + 1])
kn = [tuple(FING[:, j].mean(0)) for j in range(4)]
for s, k in (("L", 1), ("R", -1)):
    f = lambda q: (q[0] * k, q[1], q[2])
    BONES[f"clavicle.{s}"] = ("chest", f((22, SHO[1], SHO[2] + 6)), f(SHO)); BONES[f"upper_arm.{s}"] = (f"clavicle.{s}", f(SHO), f(ELB)); BONES[f"forearm.{s}"] = (f"upper_arm.{s}", f(ELB), f(WRI)); BONES[f"hand.{s}"] = (f"forearm.{s}", f(WRI), f(kn[0]))
    BONES[f"fingers1.{s}"] = (f"hand.{s}", f(kn[0]), f(kn[1])); BONES[f"fingers2.{s}"] = (f"fingers1.{s}", f(kn[1]), f(kn[3])); BONES[f"thumb.{s}"] = (f"hand.{s}", f(THUMB[0]), f(THUMB[3]))
    BONES[f"thigh.{s}"] = ("hips", f(HIP), f(KNEE)); BONES[f"shin.{s}"] = (f"thigh.{s}", f(KNEE), f(ANK)); BONES[f"foot.{s}"] = (f"shin.{s}", f(ANK), f(BALL)); BONES[f"toe.{s}"] = (f"foot.{s}", f(BALL), f(TOE))

# ---------------------------------------------------------------- pesos
start_weights()


def torso(mask, k=1.0):
    a, b = st(zz(496), zz(452), z), st(zz(430), zz(360), z); put(mask, "hips", (1 - a) * k); put(mask, "spine", a * (1 - b) * k); put(mask, "chest", a * b * k)


torso(isin("belly", "belt_up")); put(isin("belt_low", "shells"), "hips", 1.0)
# Cabeza, cogote y mandíbula (la boca está cortada: arriba y abajo no comparten puntos).
hd = isin("head"); nc = st(238, 288, row); nh = (1 - st(196, 236, row)) * (1 - nc); lipr = np.interp(col, LIP[:, 0], LIP[:, 1])
jw = st(-1.2, 1.2, row - lipr) * (1 - st(474, 500, col)) * (1 - st(222, 236, row + np.maximum(col - 440, 0) * .10)) * nh
put(hd, "chest", nc * .7); put(hd, "neck", np.maximum(1 - nh - nc * .7, 0)); put(hd, "head", nh - jw); put(hd, "jaw", jw)
put(isin("crown", "brim", "band", "eye", "cyber", "cybereye", "monocle", "lens", "tooth_up"), "head", 1.0); put(isin("tooth_low"), "jaw", 1.0)
g = isin("gum"); put(g & (row <= lipr), "head", 1.0); put(g & (row > lipr), "jaw", 1.0)
cr = isin("crest"); put(cr & (row < 300), "head", 1 - st(205, 240, row)); put(cr & (row < 300), "neck", st(205, 240, row))
kr = isin("kerchief", "knot"); k_ = .45 * (1 - st(205, 262, row)); put(kr, "neck", k_); put(kr, "chest", 1 - k_); torso(isin("ktip"))
# Cola
tl = isin("tail") | (cr & (row >= 300)); down_chain(tl, "hips_tail", TAIL, "hips"); root = tl * (1 - st(18, 70, along(V, TAIL)[0] * 60)); W[tl] *= (1 - root[tl])[:, None]; put(tl, "hips", root)
# Paño de atrás y boleadoras
down_chain(isin("strip"), "hips_poncho", STRIP, "chest"); down_chain(isin("cords", "bolas"), "hips_bolas", CORD, "hips")
mt = isin("metal"); put(mt & (row < 140), "head", 1.0)
belt_m = mt & (row >= 470) & (ax < 135) & ~((x < -60) & (row > 560)); put(belt_m, "hips", 1.0); torso(mt & (row >= 140) & (row < 470) & (ax < 135)); put(mt & (x < -60) & (ax < 135) & (row > 560), "thigh.R", 1.0)
hs = isin("holster"); put(hs, "thigh.R", .65); put(hs, "hips", .35)
for s, k in (("L", 1), ("R", -1)):
    here = (side_of == s) | ((side_of == "") & (x * k > 0)); q = V * [k, 1, 1]
    c = lambda p0, p1, o: (q - np.array(o)) @ nrm(np.array(p1) - np.array(p0))
    e = st(-24, 24, .5 * (c(SHO, ELB, ELB) + c(ELB, WRI, ELB))); w = st(-10, 16, c(ELB, WRI, WRI))
    # Campera: la manga sale del torso alrededor del hombro.
    ja = isin("jacket") & here; down_ = c(SHO, ELB, SHO); sl = st(-14, 34, down_ + (ax - 112) * .55) * st(92, 128, ax + np.maximum(row - 320, 0) * .02); near = along(q, [SHO, ELB])[1]; sl = np.where(row > 318, np.minimum(sl, 1 - st(43, 53, near)), sl); torso(ja, 1 - sl); put(ja, f"clavicle.{s}", sl * (1 - st(-10, 40, down_)) * .5); put(ja, f"upper_arm.{s}", sl * (1 - (1 - st(-10, 40, down_)) * .5) * (1 - e)); put(ja, f"forearm.{s}", sl * (1 - (1 - st(-10, 40, down_)) * .5) * e)
    cu = isin("cuff") & here; ce = st(-34, 40, .5 * (c(SHO, ELB, ELB) + c(ELB, WRI, ELB))); put(cu, f"upper_arm.{s}", 1 - ce); put(cu, f"forearm.{s}", ce)
    arm_ = isin("arm", "glove", "claw_hand") & here; claw = isin("claw_hand"); stud = mt & here & (ax >= 135); put(isin("tracker", "tstraps") & here, f"forearm.{s}", 1.0)
    d1 = nrm(np.array(kn[1]) - np.array(kn[0])); f1 = st(-8, 8, (q - np.array(kn[0])) @ d1); f2 = st(-6, 6, (q - np.array(kn[1])) @ nrm(np.array(kn[3]) - np.array(kn[1])))
    _, dt = along(q, THUMB); dfs = np.min([along(q, FING[i])[1] for i in range(4)], 0); th = np.where(claw, dt < dfs, (1 - st(11, 17, dt)) * (dt < dfs)) * 1.0; f1 = np.where(claw, 1.0, f1) * (1 - th); f2 = np.where(claw, 1.0, f2)
    f1 = np.where(isin("glove"), f1 * .8, f1); f2 = np.where(isin("glove"), 0, f2); e_, w_ = np.where(claw, 1.0, e), np.where(claw, 1.0, w); hh = e_ * w_
    put(arm_, f"upper_arm.{s}", 1 - e_); put(arm_, f"forearm.{s}", e_ * (1 - w_)); put(arm_, f"hand.{s}", hh * (1 - th) * (1 - f1)); put(arm_, f"thumb.{s}", hh * th); put(arm_, f"fingers1.{s}", hh * (1 - th) * f1 * (1 - f2)); put(arm_, f"fingers2.{s}", hh * (1 - th) * f1 * f2)
    put(stud, f"hand.{s}", w); put(stud, f"forearm.{s}", 1 - w)
    # Piernas
    lg = (isin("pants") & here) | (isin("boot", "foot", "claw_foot") & here); other = "R" if s == "L" else "L"
    leg = 1 - st(zz(610), zz(530), z); md = np.where(isin("pants"), st(0, 22, ax) * .5 + .5, 1.0); kne = 1 - st(zz(742), zz(684), z); an = st(-14, 14, .5 * (c(KNEE, ANK, ANK) + c(ANK, BALL, ANK) * .6 + (np.array(ANK)[2] - z) * .4)); an = np.where(isin("foot", "claw_foot"), 1.0, np.where(isin("pants"), 0.0, an))
    te = st(-10, 10, (q - np.array(BALL)) @ nrm(np.array(TOE) - np.array(BALL))); te = np.where(isin("claw_foot"), 1.0, te)
    put(lg, "hips", 1 - leg); put(lg, f"thigh.{s}", leg * (1 - kne) * md); put(lg, f"thigh.{other}", leg * (1 - kne) * (1 - md)); put(lg, f"shin.{s}", leg * kne * (1 - an)); put(lg, f"foot.{s}", leg * kne * an * (1 - te)); put(lg, f"toe.{s}", leg * kne * an * te)
    put(isin("spur", "astrap") & here, f"foot.{s}", .7); put(isin("spur", "astrap") & here, f"shin.{s}", .3)
# Poncho: apoyado en los hombros; el lado izquierdo cae sobre el brazo y lo acompaña.
po = isin("poncho", "fringe"); bk = st(15, 95, y); al = st(74 + 22 * bk, 146 + 39 * bk, x) * st(250, 318, row) * (.94 - .72 * bk); ar = st(104, 150, -x) * .45; torso(po, 1 - al - ar); put(po, "upper_arm.L", al); put(po, "clavicle.R", ar)
HANG = {"hips_poncho": dict(n=3, loose=.85, lag=.12, wind=.75, sway=.16, away=(0, 1, 0)), "hips_bolas": dict(n=2, loose=1.0, lag=.10, wind=.35, sway=.22, ph=1.0, away=(0, -1, 0))}
finish(("cybereye", "lens", "bolas"), (os.path.join(HERE, "anims.py"),), energy=.9)
g = GRIP["R"]; B_ = basis(g["fwd"], g["up"]); gl = lambda v: f"Vector3({v.x:.4f}, {v.z:.4f}, {-v.y:.4f})"
print("ARMA", "Transform3D(" + ", ".join((gl(B_ @ X), gl(g["up"]), gl(g["fwd"]), gl(g["c"]))) + ")")
