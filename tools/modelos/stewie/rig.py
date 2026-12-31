"""Esqueleto, pesos y animaciones de Stewie (cuatro patas). Sin abrir Blender:
blender -b --factory-startup -P rig.py -- <modelo.npz> <huesos.npz> <textura.png> <salida.glb> [copia.blend]
Las patas de atrás usan los huesos de las piernas y las de adelante los de los brazos, así sirven las mismas cuentas."""
import os
HERE = os.path.dirname(os.path.abspath(__file__)); COMUN = os.path.join(HERE, "..", "comun")
S, TITLE = 1.0, "Stewie"
exec(open(os.path.join(COMUN, "rig.py"), encoding="utf-8").read())
S = 2.1 / float(h["TOP"])                                                          # 2,1 m hasta la púa más alta
SHO, ELB, WRI, PAW, HIP, KNEE, ANK, SOLE, HINGE, CHIN = (tuple(h[k].tolist()) for k in ("SHO", "ELB", "WRI", "PAW", "HIP", "KNEE", "ANK", "SOLE", "HINGE", "CHIN"))
NECK, TAIL_P = [tuple(a) for a in h["NECK"].tolist()], [tuple(a) for a in h["TAIL"].tolist()]
BALL, SOLE_B = (PAW[0], PAW[1] - 20, 14.0), (SOLE[0], SOLE[1] - 8, 13.0)
BONES.update({"hips": (None, (0, 90, 300), (0, 20, 300)), "neck1": ("hips", NECK[0], NECK[1]), "neck2": ("neck1", NECK[1], NECK[2]), "head": ("neck2", NECK[2], NECK[3]), "jaw": ("head", HINGE, CHIN)})
for s, k in (("L", 1), ("R", -1)):
    f = lambda q: (q[0] * k, q[1], q[2])
    BONES[f"upper_arm.{s}"] = ("hips", f(SHO), f(ELB)); BONES[f"forearm.{s}"] = (f"upper_arm.{s}", f(ELB), f(WRI)); BONES[f"hand.{s}"] = (f"forearm.{s}", f(WRI), f(BALL)); BONES[f"fingers1.{s}"] = (f"hand.{s}", f(BALL), f((BALL[0], BALL[1] - 60, 12)))
    BONES[f"thigh.{s}"] = ("hips", f(HIP), f(KNEE)); BONES[f"shin.{s}"] = (f"thigh.{s}", f(KNEE), f(ANK)); BONES[f"foot.{s}"] = (f"shin.{s}", f(ANK), f(SOLE_B)); BONES[f"toe.{s}"] = (f"foot.{s}", f(SOLE_B), f((SOLE_B[0], SOLE_B[1] - 50, 12)))
for j in range(4): BONES[f"hips_tail_{j + 1}"] = ("hips" if j == 0 else f"hips_tail_{j}", TAIL_P[j], TAIL_P[j + 1])
HANG = {"hips_tail": dict(n=4, lag=.10, loose=.35, wind=.06, sway=.22)}
MOVES, K_POLE = ("hips", "neck1"), (.44, -.9, 0)

# ---------------------------------------------------------------- pesos
start_weights()
put(isin("shell", "rim", "spines", "body", "belly"), "hips", 1.0)


def neck_w(mask, k=1.0):
    t = -(y + .25 * (z - 420)); a, b, c = st(118, 188, t), st(212, 268, t), st(286, 330, t); put(mask, "hips", (1 - a) * k); put(mask, "neck1", a * (1 - b) * k); put(mask, "neck2", a * b * (1 - c) * k); put(mask, "head", a * b * c * k)


neck_w(isin("head")); put(isin("eyes", "teeth_up"), "head", 1.0); put(isin("jaw", "tongue", "teeth_low"), "jaw", 1.0); put(isin("throat"), "head", .5); put(isin("throat"), "jaw", .5)
cr = isin("crest"); neck_w(cr & (ax < 100) & (y < 0)); tl = isin("tail") | (cr & (ax < 100) & (y > 0)); root = st(372, 408, y); put(tl, "hips", 1 - root); down_chain(tl, "hips_tail", TAIL_P, None, root)
for s, k in (("L", 1), ("R", -1)):
    here = x * k > 0; q = V * [k, 1, 1]; c = lambda p0, p1, o: (q - np.array(o)) @ nrm(np.array(p1) - np.array(p0))
    fr = here & (isin("ember", "arm", "claws_ember", "claws_arm", "thorns") | (cr & (ax >= 100) & (y < 100)))
    u = st(-52, 26, c(SHO, ELB, SHO)) * st(82, 140, ax); e = st(-26, 26, .5 * (c(SHO, ELB, ELB) + c(ELB, WRI, ELB))); w = st(-20, 18, c(ELB, WRI, WRI)); t = st(-16, 14, -(q[:, 1] - BALL[1])) * .85; t = np.where(isin("claws_ember", "claws_arm"), 1.0, t)
    put(fr, "hips", 1 - u); put(fr, f"upper_arm.{s}", u * (1 - e)); put(fr, f"forearm.{s}", u * e * (1 - w)); put(fr, f"hand.{s}", u * e * w * (1 - t)); put(fr, f"fingers1.{s}", u * e * w * t)
    bk = here & (isin("leg", "claws_leg") | (cr & (ax >= 100) & (y > 100)))
    u = st(-34, 30, c(HIP, KNEE, HIP)); e = st(-26, 26, .5 * (c(HIP, KNEE, KNEE) + c(KNEE, ANK, KNEE))); w = st(-20, 16, c(KNEE, ANK, ANK)); t = st(-14, 12, -(q[:, 1] - SOLE_B[1])) * .85; t = np.where(isin("claws_leg"), 1.0, t)
    put(bk, "hips", 1 - u); put(bk, f"thigh.{s}", u * (1 - e)); put(bk, f"shin.{s}", u * e * (1 - w)); put(bk, f"foot.{s}", u * e * w * (1 - t)); put(bk, f"toe.{s}", u * e * w * t)
finish(("eyes",), (os.path.join(HERE, "anims.py"),), energy=2.2)
