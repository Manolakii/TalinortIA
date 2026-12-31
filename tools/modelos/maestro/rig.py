"""Esqueleto, pesos y animaciones del Maestro Uwey, con su bastón en la mano. Sin abrir Blender:
blender -b --factory-startup -P rig.py -- <modelo.npz> <huesos.npz> <textura.png> <salida.glb> baston=<baston.npz>,<baston.png> [copia.blend]"""
import os
HERE = os.path.dirname(os.path.abspath(__file__)); COMUN = os.path.join(HERE, "..", "comun")
S, TITLE = 2.0 / 892.0, "Maestro"
exec(open(os.path.join(COMUN, "rig.py"), encoding="utf-8").read())
STAFF_MODEL, STAFF_TEX = next(a for a in sys.argv if a.startswith("baston="))[7:].split(",")
FIST, GRIP_AT = (50, 62, 26), (78.0, 19.0, 3.0)

SHO, ELB, WRI, HIP, KNEE, ANK, BALL = (tuple(h[k].tolist()) for k in ("SHOULDER", "ELBOW", "WRIST", "HIP", "KNEE", "ANKLE", "BALL"))
TOE = tuple(np.array(BALL) + nrm((np.array(BALL) - np.array(ANK)) * [1, 1, 0]) * 40)
FING, THUMB = h["fing"], h["thumb"]; NECK = [P(0, 516, 258), P(0, 484, 190), P(0, 470, 64)]
BONES.update({"hips": (None, P(0, 512, 520), P(0, 512, 480)), "spine": ("hips", P(0, 512, 474), P(0, 513, 390)), "chest": ("spine", P(0, 513, 390), P(0, 520, 264)), "neck": ("chest", NECK[0], NECK[1]), "head": ("neck", NECK[1], NECK[2])})
kn = [tuple(FING[:, j].mean(0)) for j in range(4)]
for s, k in (("L", 1), ("R", -1)):
    f = lambda q: (q[0] * k, q[1], q[2])
    BONES[f"clavicle.{s}"] = ("chest", f((26, SHO[1] - 4, SHO[2] + 6)), f(SHO)); BONES[f"upper_arm.{s}"] = (f"clavicle.{s}", f(SHO), f(ELB)); BONES[f"forearm.{s}"] = (f"upper_arm.{s}", f(ELB), f(WRI)); BONES[f"hand.{s}"] = (f"forearm.{s}", f(WRI), f(kn[0]))
    BONES[f"fingers1.{s}"] = (f"hand.{s}", f(kn[0]), f(kn[1])); BONES[f"fingers2.{s}"] = (f"fingers1.{s}", f(kn[1]), f(kn[3])); BONES[f"thumb.{s}"] = (f"hand.{s}", f(THUMB[0]), f(THUMB[3]))
    BONES[f"thigh.{s}"] = ("hips", f(HIP), f(KNEE)); BONES[f"shin.{s}"] = (f"thigh.{s}", f(KNEE), f(ANK)); BONES[f"foot.{s}"] = (f"shin.{s}", f(ANK), f(BALL)); BONES[f"toe.{s}"] = (f"foot.{s}", f(BALL), f(TOE))
    BONES[f"cuff{s}_1"] = (f"forearm.{s}", f(P(160, 572, 420)), f(P(182, 592, 498))); BONES[f"cuff{s}_2"] = (f"cuff{s}_1", f(P(182, 592, 498)), f(P(196, 612, 580)))
# El bastón: en reposo apunta derecho hacia adelante desde el puño derecho.
w_, k_ = np.array(WRI) * [-1, 1, 1], np.array(kn[0]) * [-1, 1, 1]; d_ = nrm(k_ - w_); a_ = np.array([0, -1.0, 0]); a_ = nrm(a_ - d_ * (a_ @ d_)); m_d = np.cross(d_, a_); m_d = m_d * (1 if m_d[0] > 0 else -1)
STAFF_AT = k_ - d_ * GRIP_AT[2] + m_d * GRIP_AT[1]; BONES["staff"] = ("hand.R", tuple(STAFF_AT), tuple(STAFF_AT + [0, -40, 0]))
# Barba y pelo.
BEARD, HAIR = [P(0, 392, 200), P(0, 387, 252), P(0, 389, 308), P(0, 400, 366)], [P(0, 590, 232), P(0, 616, 286), P(0, 624, 336), P(0, 626, 392)]
for pre, pts, root in (("beard", BEARD, "head"), ("hair", HAIR, "chest")):
    for j in range(3): BONES[f"{pre}_{j + 1}"] = (root if j == 0 else f"{pre}_{j}", pts[j], pts[j + 1])
FRONT_T = [P(0, 398, 478), P(0, 396, 540), P(0, 396, 610), P(0, 396, 700)]
for j in range(3): BONES[f"hips_tf_{j + 1}"] = ("hips" if j == 0 else f"hips_tf_{j}", FRONT_T[j], FRONT_T[j + 1])
HANG = {"beard": dict(n=3, lag=.09, loose=.62, wind=.42, sway=.10, away=(0, -1, 0)), "hair": dict(n=3, lag=.10, loose=.55, wind=.55, sway=.13, away=(0, 1, 0)), "hips_tf": dict(n=3, lag=.09, loose=.8, wind=.10, sway=.16, away=(0, -1, 0)),
        **{f"cuff{s}": dict(n=2, lag=.06, loose=.82, wind=.22, sway=.05, away=(0, 1, 0), max=58) for s in "LR"}}
# Faldón de la bata: nueve tiras (lo mueve coat.py, el del tapado de Tali).
CHAINS = list(zip(("FR", "SR", "R", "BR", "B", "BL", "L", "SL", "FL"), h["coat_ang"].tolist())); LEVELS = [zz(r) for r in (480, 590, 700, 815)]; LEG_R = ((.135, .150), (.140, .075))
skirt = lambda a, z_: tuple(h["coat"][int(np.argmin(np.abs(h["coat_ang"] - a))), int(np.argmin(np.abs(np.array(LEVELS) - z_)))].tolist())
for nm, an_ in CHAINS:
    for j in range(3): BONES[f"hips_coat_{nm}_{j + 1}"] = ("hips" if j == 0 else f"hips_coat_{nm}_{j}", skirt(an_, LEVELS[j]), skirt(an_, LEVELS[j + 1]))

# ---------------------------------------------------------------- pesos
start_weights()


def torso(mask, k=1.0):
    a, b = st(zz(516), zz(462), z), st(zz(440), zz(366), z); put(mask, "hips", (1 - a) * k); put(mask, "spine", a * (1 - b) * k); put(mask, "chest", a * b * k)


ang = np.arctan2(x, y - 2.0)


def coat_weights(mask, up_=1.0):
    """Faldón: mezcla entre las dos tiras vecinas y entre niveles; arriba de la faja, el torso."""
    free = st(470, 520, row); torso(mask, (1 - free) * up_); a = h["coat_ang"]; i = np.clip(np.searchsorted(a, ang) - 1, 0, 7); t = np.clip((ang - a[i]) / (a[i + 1] - a[i]), 0, 1); t = t * t * (3 - 2 * t)
    l2, l3 = st(558, 622, row), st(668, 732, row); lev = [free * (1 - l2), free * l2 * (1 - l3), free * l2 * l3]
    for c, (nm, _) in enumerate(CHAINS):
        wc = np.where(i == c, 1 - t, np.where(i + 1 == c, t, 0))
        for j in range(3): put(mask, f"hips_coat_{nm}_{j + 1}", wc * lev[j])


hd = isin("head"); nc = st(226, 256, row) * st(470, 500, col); nh = 1 - st(192, 228, row + .25 * np.clip(470 - col, 0, 60) * -1); back_ = np.clip(1 - nh - nc, 0, 1); put(hd, "chest", nc * (1 - nh)); put(hd, "neck", back_); put(hd, "head", np.maximum(1 - nc * (1 - nh) - back_, 0)); put(isin("eyes", "brows"), "head", 1.0)
bd = isin("beard", "beard_locks"); chin = st(196, 236, row) * (1 - st(434, 446, col) * (row < 232)); put(bd, "head", 1 - chin); down_chain(bd, "beard", BEARD, None, chin)
mn = isin("mane", "hair_locks"); dn = st(150, 256, row + .35 * (col - 540)); put(mn, "head", (1 - dn) ** 1.0); hc = st(228, 262, row); put(mn, "chest", dn * (1 - hc)); down_chain(mn, "hair", HAIR, None, dn * hc)
put(isin("collar"), "chest", 1.0); torso(isin("tunic")); sa = isin("sash", "knot"); put(sa, "hips", 1 - st(zz(490), zz(440), z) * .6); put(sa, "spine", st(zz(490), zz(440), z) * .6)
tl = isin("tails"); down_chain(tl, "hips_tf", FRONT_T, "hips"); coat_weights(isin("ribbon"))
# Paño de adelante: baja de la cintura y lo llevan los muslos.
pn = isin("panel"); kp = .85 * st(505, 640, row); md = st(-34, 34, x); put(pn, "hips", 1 - kp); put(pn, "thigh.L", kp * md); put(pn, "thigh.R", kp * (1 - md))
co = isin("coat"); cap = st(78, 150, ax) * (1 - st(300, 372, row)); coat_weights(co, 1 - .8 * cap)
for s, k in (("L", 1), ("R", -1)):
    here = (side_of == s) | ((side_of == "") & (x * k > 0)); q = V * [k, 1, 1]
    c = lambda p0, p1, o: (q - np.array(o)) @ nrm(np.array(p1) - np.array(p0))
    e = st(-26, 26, .5 * (c(SHO, ELB, ELB) + c(ELB, WRI, ELB))); w = st(-10, 14, c(ELB, WRI, WRI)); down_ = c(SHO, ELB, SHO); u_ = st(-20, 40, down_)
    put(co & here, f"clavicle.{s}", .35 * cap); put(co & here, f"upper_arm.{s}", .45 * cap)
    # Manga: arriba con el brazo; el vuelo de atrás cae con su propio peso.
    sl = isin("sleeve") & here; inn = st(66, 100, ax); put(sl, "chest", (1 - inn) * .6); put(sl, f"clavicle.{s}", (1 - inn) * .4 + inn * (1 - u_) * .45); arm_ = inn * (1 - (1 - u_) * .45); put(sl, f"upper_arm.{s}", arm_ * (1 - e))
    axis = np.interp(row, [396, 440, 484, 528, 576], [544 - 512, 545 - 512, 545 - 512, 547 - 512, 549 - 512]); fall = st(-30, 52, y - axis) * st(418, 520, row); n2_ = st(476, 530, row); lo_ = arm_ * e; put(sl, f"forearm.{s}", lo_ * (1 - fall)); put(sl, f"cuff{s}_1", lo_ * fall * (1 - n2_)); put(sl, f"cuff{s}_2", lo_ * fall * n2_)
    d1 = nrm(np.array(kn[1]) - np.array(kn[0])); f1 = st(-8, 8, (q - np.array(kn[0])) @ d1); f2 = st(-6, 6, (q - np.array(kn[1])) @ nrm(np.array(kn[3]) - np.array(kn[1])))
    hn = isin("hand", "nails") & here; _, dt = along(q, THUMB); dfs = np.min([along(q, FING[i])[1] for i in range(4)], 0); th = np.where(isin("nails"), dt < dfs, (1 - st(12, 19, dt)) * (dt < dfs) * st(532, 552, row)); f1, f2 = np.where(isin("nails"), 1.0, f1) * (1 - th), np.where(isin("nails"), 1.0, f2) * (1 - th)
    put(hn, f"upper_arm.{s}", (1 - w) * (1 - e)); put(hn, f"forearm.{s}", (1 - w) * e); put(hn, f"hand.{s}", w * (1 - th) * (1 - f1)); put(hn, f"thumb.{s}", w * th); put(hn, f"fingers1.{s}", w * (1 - th) * f1 * (1 - f2)); put(hn, f"fingers2.{s}", w * (1 - th) * f1 * f2)
    # Bombacho y pies vendados
    lg = isin("trousers") & here; other = "R" if s == "L" else "L"; leg = 1 - st(zz(640), zz(540), z); md = st(0, 26, ax) * .5 + .5; kne = 1 - st(zz(772), zz(690), z)
    put(lg, "hips", 1 - leg); put(lg, f"thigh.{s}", leg * (1 - kne) * md); put(lg, f"thigh.{other}", leg * (1 - kne) * (1 - md)); put(lg, f"shin.{s}", leg * kne)
    ft = isin("foot", "toenails") & here; ab = st(874, 912, row); te = st(-12, 14, (q - np.array(BALL)) @ nrm(np.array(TOE) - np.array(BALL))) * .8; put(ft, f"shin.{s}", 1 - ab); put(ft, f"foot.{s}", ab * (1 - te)); put(ft, f"toe.{s}", ab * te)
finish(("eyes",), (os.path.join(HERE, "anims.py"), os.path.join(HERE, "..", "tali2", "coat.py")), weapon=dict(name="Maestro_Baston", model=STAFF_MODEL, tex=STAFF_TEX, bone="staff", at=STAFF_AT, unit=S))
