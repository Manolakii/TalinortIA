"""Esqueleto, pesos y animaciones del General Pipo, con su arma en la mano. Sin abrir Blender:
blender -b --factory-startup -P rig.py -- <modelo.npz> <huesos.npz> <textura.png> <salida.glb> [arma=<arma.npz>,<arma.png>] [copia.blend]"""
import os
HERE = os.path.dirname(os.path.abspath(__file__)); COMUN = os.path.join(HERE, "..", "comun")
S, TITLE = 2.0 / 912.0, "Pipo"
exec(open(os.path.join(COMUN, "rig.py"), encoding="utf-8").read())
GUN_MODEL, GUN_TEX = next(a for a in sys.argv if a.startswith("arma="))[5:].split(",")
AU = .00160                                          # metros por unidad del dibujo del arma
FIST, GRIP_AT = (38, 58, 26), (19.0, 20.0, 2.0)

SHO, ELB, WRI, HIP, KNEE, ANK, BALL = (tuple(h[k].tolist()) for k in ("SHOULDER", "ELBOW", "WRIST", "HIP", "KNEE", "ANKLE", "BALL"))
TOE = tuple(np.array(BALL) + nrm((np.array(BALL) - np.array(ANK)) * [1, 1, 0]) * 40)
FING, THUMB = h["fing"], h["thumb"]; NECK = [P(0, 522, 262), P(0, 508, 212), P(0, 484, 60)]
BONES.update({"hips": (None, P(0, 502, 520), P(0, 502, 480)), "spine": ("hips", P(0, 500, 478), P(0, 500, 400)), "chest": ("spine", P(0, 500, 400), P(0, 508, 268)), "neck": ("chest", NECK[0], NECK[1]), "head": ("neck", NECK[1], NECK[2])})
kn = [tuple(FING[:, j].mean(0)) for j in range(4)]
for s, k in (("L", 1), ("R", -1)):
    f = lambda q: (q[0] * k, q[1], q[2])
    BONES[f"clavicle.{s}"] = ("chest", f((26, SHO[1] - 6, SHO[2] + 4)), f(SHO)); BONES[f"upper_arm.{s}"] = (f"clavicle.{s}", f(SHO), f(ELB)); BONES[f"forearm.{s}"] = (f"upper_arm.{s}", f(ELB), f(WRI)); BONES[f"hand.{s}"] = (f"forearm.{s}", f(WRI), f(kn[0]))
    BONES[f"fingers1.{s}"] = (f"hand.{s}", f(kn[0]), f(kn[1])); BONES[f"fingers2.{s}"] = (f"fingers1.{s}", f(kn[1]), f(kn[3])); BONES[f"thumb.{s}"] = (f"hand.{s}", f(THUMB[0]), f(THUMB[3]))
    BONES[f"thigh.{s}"] = ("hips", f(HIP), f(KNEE)); BONES[f"shin.{s}"] = (f"thigh.{s}", f(KNEE), f(ANK)); BONES[f"foot.{s}"] = (f"shin.{s}", f(ANK), f(BALL)); BONES[f"toe.{s}"] = (f"foot.{s}", f(BALL), f(TOE))
# El arma: en reposo mira derecho hacia adelante desde el puño derecho. "grip" es el mango; "gun", la mitad del caño (ahí cuelga su luz).
w_, k_ = np.array(WRI) * [-1, 1, 1], np.array(kn[0]) * [-1, 1, 1]; d_ = nrm(k_ - w_); a_ = np.array([0, -1.0, 0]); a_ = nrm(a_ - d_ * (a_ @ d_)); m_d = np.cross(d_, a_); m_d = m_d * (1 if m_d[0] > 0 else -1)
GUN_AT = k_ - d_ * GRIP_AT[2] + m_d * GRIP_AT[1]; GUN_MID = 330 * AU / S; BONES["grip"] = ("hand.R", tuple(GUN_AT), tuple(GUN_AT + [0, -40, 0])); BONES["gun"] = ("grip", tuple(GUN_AT + [0, -GUN_MID, 100 * AU / S]), tuple(GUN_AT + [0, -GUN_MID - 40, 100 * AU / S]))

# ---------------------------------------------------------------- pesos
start_weights()


def torso(mask, k=1.0):
    a, b = st(zz(505), zz(462), z), st(zz(440), zz(372), z); put(mask, "hips", (1 - a) * k); put(mask, "spine", a * (1 - b) * k); put(mask, "chest", a * b * k)


hd = isin("head", "locks"); nc = st(228, 262, row); nh = 1 - st(200, 232, row); back_ = np.clip(1 - nh - nc, 0, 1)
put(hd, "chest", nc * (1 - nh)); put(hd, "neck", back_); put(hd, "head", np.maximum(1 - nc * (1 - nh) - back_, 0))
put(isin("eyes", "cyber", "lens", "cigar"), "head", 1.0); cl = isin("collar"); c_ = .4 * (1 - st(170, 225, row)); put(cl, "neck", c_); put(cl, "chest", 1 - c_)
put(isin("cup", "bars", "neckguard", "gorget", "front_plate", "fin", "back", "pack", "fan", "hoses", "lamps", "chest"), "chest", 1.0); torso(isin("sash", "sling", "clasp", "gadget"))
be = isin("belly", "bands"); b_ = st(486, 392, row); put(be, "spine", 1 - b_ * .6); put(be, "chest", b_ * .6)                    # placas: casi rígidas
put(isin("belt", "buckle"), "hips", 1.0); po = isin("pouches"); hol = po & (x < -90) & (row > 500); put(po & ~hol, "hips", 1.0); k_h = .55 * st(500, 545, row); put(hol, "thigh.R", k_h); put(hol, "hips", 1 - k_h)
for s, k in (("L", 1), ("R", -1)):
    here = (side_of == s) | ((side_of == "") & (x * k > 0)); q = V * [k, 1, 1]
    c = lambda p0, p1, o: (q - np.array(o)) @ nrm(np.array(p1) - np.array(p0))
    e = st(-22, 22, .5 * (c(SHO, ELB, ELB) + c(ELB, WRI, ELB))); w = st(-8, 14, c(ELB, WRI, WRI)); down_ = c(SHO, ELB, SHO)
    su = isin("suit") & here; sl = st(-18, 30, down_ + (ax - 118) * .6) * st(96, 126, ax); u_ = st(-20, 40, down_); torso(su, 1 - sl); put(su, f"clavicle.{s}", sl * (1 - u_) * .5); put(su, f"upper_arm.{s}", sl * (1 - (1 - u_) * .5) * (1 - e)); put(su, f"forearm.{s}", sl * (1 - (1 - u_) * .5) * e)
    # Hombreras: siguen al brazo; arriba, un poco menos.
    cap = here & (isin("arm_strap") | (isin("shoulder_r", "shoulder_l", "brim_l", "drape", "patch", "studs") & (ax > 88))); cu = .60 + .40 * st(190, 300, row); put(cap, f"upper_arm.{s}", cu); put(cap, f"clavicle.{s}", 1 - cu); put(isin("studs") & here & (ax <= 88), "chest", 1.0)
    wi = isin("wires") & here; kw = st(112, 184, ax); put(wi, f"upper_arm.{s}", kw); put(wi, "chest", 1 - kw)
    put(isin("cuffs", "guard", "cannon") & here, f"forearm.{s}", 1.0); fo = isin("fore") & here; ef = np.maximum(e, st(-24, -4, c(ELB, WRI, ELB))); put(fo, f"upper_arm.{s}", 1 - ef); put(fo, f"forearm.{s}", ef); put(isin("backhand") & here, f"hand.{s}", 1.0)
    d1 = nrm(np.array(kn[1]) - np.array(kn[0])); f1 = st(-8, 8, (q - np.array(kn[0])) @ d1); f2 = st(-6, 6, (q - np.array(kn[1])) @ nrm(np.array(kn[3]) - np.array(kn[1])))
    gl = isin("glove", "knuckles") & here; _, dt = along(q, THUMB); dfs = np.min([along(q, FING[i])[1] for i in range(4)], 0); th = (1 - st(12, 18, dt)) * (dt < dfs) * st(556, 574, row); th = np.where(isin("knuckles"), dt < dfs, th); f1, f2 = f1 * (1 - th), np.where(isin("knuckles"), 0, f2)
    put(gl, f"forearm.{s}", 1 - w); put(gl, f"hand.{s}", w * (1 - th) * (1 - f1)); put(gl, f"thumb.{s}", w * th); put(gl, f"fingers1.{s}", w * (1 - th) * f1 * (1 - f2)); put(gl, f"fingers2.{s}", w * (1 - th) * f1 * f2)
    # Piernas
    lg = isin("pants") & here; other = "R" if s == "L" else "L"; leg = 1 - st(zz(612), zz(532), z); md = st(0, 22, ax) * .5 + .5; kne = 1 - st(zz(752), zz(692), z)
    put(lg, "hips", 1 - leg); put(lg, f"thigh.{s}", leg * (1 - kne) * md); put(lg, f"thigh.{other}", leg * (1 - kne) * (1 - md)); put(lg, f"shin.{s}", leg * kne)
    tp = isin("thigh") & here; kt = .45 + .55 * st(545, 612, row); put(tp, f"thigh.{s}", kt); put(tp, "hips", 1 - kt); hm = isin("hem") & here; kt = .42 + .5 * st(540, 612, row); put(hm, f"thigh.{s}", kt); put(hm, "hips", 1 - kt)
    kp = isin("knee", "joints") & here; put(kp, f"thigh.{s}", .5); put(kp, f"shin.{s}", .5); put(isin("shin", "calf") & here, f"shin.{s}", 1.0); an = isin("ankle") & here; put(an, f"shin.{s}", .7); put(an, f"foot.{s}", .3)
    bo = isin("boot") & here; ab = st(858, 900, row); te = st(-12, 14, (q - np.array(BALL)) @ nrm(np.array(TOE) - np.array(BALL))) * .8; put(bo, f"shin.{s}", 1 - ab); put(bo, f"foot.{s}", ab * (1 - te)); put(bo, f"toe.{s}", ab * te)
    so = isin("sole", "boot_straps") & here; put(so, f"foot.{s}", 1 - te); put(so, f"toe.{s}", te)
exec(compile(open(os.path.join(HERE, "..", "pipo_arma", "piezas.py"), encoding="utf-8").read().split("GLOW = ()")[1], "piezas", "exec"))
finish(("lens", "lamps"), (os.path.join(HERE, "anims.py"),), weapon=dict(name="Pipo_Arma", model=GUN_MODEL, tex=GUN_TEX, bone="gun", at=GUN_AT, unit=AU, hide=EXTRA))
