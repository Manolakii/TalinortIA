"""Esqueleto y pesos de Agucci. Lo comparten el Agucci normal y su Sombra consumida (mismos huesos: las animaciones y las armas sirven para los dos)."""
S = 2.0 / 871.0
SHO, ELB, WRI, HIP, KNEE, ANK, BALL = (tuple(h[k].tolist()) for k in ("SHOULDER", "ELBOW", "WRIST", "HIP", "KNEE", "ANKLE", "BALL"))
TOE = tuple(np.array(BALL) + nrm(np.array(BALL) - np.array(ANK) * [1, 1, 0]) * [1, 1, 0] * 34)
FING, THUMB, CAPE = h["fing"], h["thumb"], h["cape"]
BONES.update({"hips": (None, P(0, 512, 508), P(0, 512, 470)), "spine": ("hips", P(0, 512, 468), P(0, 508, 396)), "chest": ("spine", P(0, 508, 396), P(0, 516, 262)), "neck": ("chest", P(0, 516, 262), P(0, 506, 212)), "head": ("neck", P(0, 506, 212), P(0, 492, 130))})
CN = ("L", "C", "R")
for j, c_ in enumerate(CN):
    for i in range(4): BONES[f"hips_cape{c_}_{i + 1}"] = ("chest" if i == 0 else f"hips_cape{c_}_{i}", tuple(CAPE[j, i]), tuple(CAPE[j, i + 1]))
kn = [tuple(FING[:, j].mean(0)) for j in range(4)]
for s, k in (("L", 1), ("R", -1)):
    f = lambda q: (q[0] * k, q[1], q[2])
    BONES[f"clavicle.{s}"] = ("chest", f((18, SHO[1], SHO[2] + 6)), f(SHO)); BONES[f"upper_arm.{s}"] = (f"clavicle.{s}", f(SHO), f(ELB)); BONES[f"forearm.{s}"] = (f"upper_arm.{s}", f(ELB), f(WRI)); BONES[f"hand.{s}"] = (f"forearm.{s}", f(WRI), f(kn[0]))
    BONES[f"fingers1.{s}"] = (f"hand.{s}", f(kn[0]), f(kn[1])); BONES[f"fingers2.{s}"] = (f"fingers1.{s}", f(kn[1]), f(kn[3])); BONES[f"thumb.{s}"] = (f"hand.{s}", f(THUMB[0]), f(THUMB[3]))
    BONES[f"thigh.{s}"] = ("hips", f(HIP), f(KNEE)); BONES[f"shin.{s}"] = (f"thigh.{s}", f(KNEE), f(ANK)); BONES[f"foot.{s}"] = (f"shin.{s}", f(ANK), f(BALL)); BONES[f"toe.{s}"] = (f"foot.{s}", f(BALL), f(TOE))

start_weights()


def torso(mask, k=1.0):
    a, b = st(zz(500), zz(450), z), st(zz(425), zz(350), z); put(mask, "hips", (1 - a) * k); put(mask, "spine", a * (1 - b) * k); put(mask, "chest", a * b * k)


buck = isin("buckles"); belt_b = buck & (row > 400) & (row < 520); thigh_b = buck & (row >= 520)
torso(isin("straps", "sash") | (buck & (row <= 400))); put(isin("belts") | belt_b, "hips", .8); put(isin("belts") | belt_b, "spine", .2)
# Cabeza y capucha; el cuello de la máscara se reparte hasta el pecho.
hd = isin("head", "mask", "hood", "eyes", "hair", "ears"); nc = np.where(isin("hood"), st(205, 232, row) * .5, st(214, 250, row)); hk = 1 - st(192, 224, row); put(hd, "head", hk * (1 - nc)); put(hd, "neck", (1 - hk) * (1 - nc)); put(hd, "chest", nc)
co = isin("collar"); ck = .55 * (1 - st(205, 256, row)); put(co, "neck", ck); put(co, "chest", 1 - ck); cw = isin("cowl")
for s, k in (("L", 1), ("R", -1)): q_ = st(58, 118, x * k) * .30; put(cw, f"clavicle.{s}", q_)
put(cw, "chest", 1 - W[:, BI["clavicle.L"]] - W[:, BI["clavicle.R"]])
# Capa: tres cadenas (izquierda, medio, derecha) que se reparten el ancho; arriba, pegada a la espalda.
cp = isin("cape", "backspikes"); u_ = m["q"][:, 0]; root = 1 - st(248, 300, row)
if "backspikes" in names: u_ = np.where(isin("backspikes"), np.clip(.5 + x / 210, 0, 1), u_)
sh = [st(.5, .84, u_), None, 1 - st(.16, .5, u_)]; sh[1] = 1 - sh[0] - sh[2]
for j, c_ in enumerate(CN):
    down_chain(cp, f"hips_cape{c_}", [tuple(p_) for p_ in CAPE[j]], "chest", sh[j] * (1 - root))
put(cp, "chest", root)
# Taparrabos y ruedo: siguen a la cadera y se dejan llevar por las piernas.
lo = isin("loin", "skirt"); lk = st(490, 560, row) * .62; sd_ = st(-26, 26, x); put(lo, "hips", 1 - lk); put(lo, "thigh.L", lk * sd_); put(lo, "thigh.R", lk * (1 - sd_))
po = isin("pouches"); pl = po & (x < -78) & (row > 528); put(po & ~pl, "hips", 1.0); put(pl, "thigh.R", .8); put(pl, "hips", .2); ku = isin("kunai"); put(ku, "thigh.L", .75); put(ku, "hips", .25)
for s, k in (("L", 1), ("R", -1)):
    here = (side_of == s) | ((side_of == "") & (x * k > 0)); q = V * [k, 1, 1]
    c = lambda p0, p1, o: (q - np.array(o)) @ nrm(np.array(p1) - np.array(p0))
    down_ = c(SHO, ELB, SHO); e = st(-20, 20, .5 * (c(SHO, ELB, ELB) + c(ELB, WRI, ELB))); w = st(-10, 12, c(ELB, WRI, WRI))
    # Túnica: el hombro sigue al brazo de a poco.
    tu = isin("tunic") & here; sl = st(66, 104, ax) * st(-26, 26, down_ + (ax - 94) * .4) * (1 - st(300, 330, row)); torso(tu, 1 - sl); put(tu, f"clavicle.{s}", sl * .45); put(tu, f"upper_arm.{s}", sl * .55)
    pd = isin("pad") & here; pk = .55 + .3 * st(-10, 50, down_); put(pd, f"upper_arm.{s}", pk); put(pd, f"clavicle.{s}", 1 - pk)
    ar = isin("arm", "claw_hand", "arm_spikes") & here; claw = isin("claw_hand")
    d1 = nrm(np.array(kn[1]) - np.array(kn[0])); f1 = st(-8, 8, (q - np.array(kn[0])) @ d1); f2 = st(-6, 6, (q - np.array(kn[1])) @ nrm(np.array(kn[3]) - np.array(kn[1])))
    _, dt = along(q, THUMB); dfs = np.min([along(q, FING[i])[1] for i in range(4)], 0); th = np.where(claw, dt < dfs, (1 - st(10, 16, dt)) * (dt < dfs)) * 1.0; f1 = np.where(claw, 1.0, f1) * (1 - th); f2 = np.where(claw, 1.0, f2); e_, w_ = np.where(claw, 1.0, e), np.where(claw, 1.0, w); hh = e_ * w_
    put(ar, f"upper_arm.{s}", 1 - e_); put(ar, f"forearm.{s}", e_ * (1 - w_)); put(ar, f"hand.{s}", hh * (1 - th) * (1 - f1)); put(ar, f"thumb.{s}", hh * th); put(ar, f"fingers1.{s}", hh * (1 - th) * f1 * (1 - f2)); put(ar, f"fingers2.{s}", hh * (1 - th) * f1 * f2)
    put(isin("bracer") & here, f"forearm.{s}", 1.0); put(isin("backhand") & here, f"hand.{s}", 1.0)
    # Piernas
    cloth_ = isin("trousers", "thigh") | thigh_b; lg = (cloth_ | isin("calf", "boot", "greave", "leg_spikes", "claw_foot", "knee_straps")) & here; other = "R" if s == "L" else "L"
    leg = 1 - st(zz(600), zz(520), z); md = np.where(cloth_, st(0, 20, ax) * .5 + .5, 1.0); kne = 1 - st(zz(722), zz(668), z); kne = np.where(isin("greave", "calf"), 1.0, kne)
    an = st(-14, 14, .5 * (c(KNEE, ANK, ANK) + c(ANK, BALL, ANK) * .6 + (np.array(ANK)[2] - z) * .4)); an = np.where(isin("claw_foot"), 1.0, np.where(isin("boot", "leg_spikes"), an, 0.0)); te = st(-10, 10, (q - np.array(BALL)) @ nrm(np.array(TOE) - np.array(BALL))); te = np.where(isin("claw_foot"), 1.0, te)
    put(lg, "hips", 1 - leg); put(lg, f"thigh.{s}", leg * (1 - kne) * md); put(lg, f"thigh.{other}", leg * (1 - kne) * (1 - md)); put(lg, f"shin.{s}", leg * kne * (1 - an)); put(lg, f"foot.{s}", leg * kne * an * (1 - te)); put(lg, f"toe.{s}", leg * kne * an * te)
    put(isin("kneepad") & here, f"shin.{s}", .5); put(isin("kneepad") & here, f"thigh.{s}", .5); put(isin("anklet") & here, f"foot.{s}", 1.0)
HANG = {f"hips_cape{c_}": dict(n=4, loose=.80, lag=.13, wind=.62, sway=s_, ph=p_, away=(0, 1, 0)) for c_, s_, p_ in (("L", .15, .6), ("C", .11, 0.0), ("R", .15, -.6))}
