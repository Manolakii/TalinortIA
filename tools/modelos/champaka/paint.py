"""Pinta al Capitán Champaka: python paint.py <modelo.npz> <dibujos alineados> <salida.png> [tamaño]"""
from base import *
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "comun"))
from pincel import *
import body, garb

SKIN, KNIT, VEST, LINE_, CANVAS, STEEL, MOSS = (98, 62, 48), (88, 92, 92), (60, 58, 50), (94, 62, 50), (100, 92, 68), (104, 102, 97), (66, 66, 42)
FAMILY = {"head": "skin", "hand": "skin", "sweater": "knit", "sleeve": "knit", "vest": "vest", "shorts": "canvas", "hem": "canvas", "hat": "moss", "pad": "steel"}
BASE = {"head": SKIN, "hand": SKIN, "sweater": KNIT, "sleeve": KNIT, "vest": VEST, "shorts": CANVAS, "hem": (92, 86, 66), "hat": MOSS, "pad": STEEL, "eyes": (222, 212, 198), "collar": VEST, "belt": (112, 106, 94), "loops": (84, 76, 60), "buckle": (170, 166, 156), "sling": (76, 60, 44), "necklace": (62, 48, 36),
        "band": LINE_, "armhole": LINE_, "hat_caps": (150, 120, 90), "hat_vines": (170, 152, 112), "threads": (188, 168, 142), "caps_up": (150, 120, 90), "caps_chest": (150, 120, 90), "caps_fore": (150, 120, 90), "caps_sleeve": (150, 120, 90), "caps_leg": (150, 120, 90), "arm": (116, 88, 66), "leg": (124, 98, 72)}


def masks(im, hsv, back):
    h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]; brown = ((h < .07) | (h > .94)) & (s > .38) & (v > .24)
    return {"skin": clean((v > .10) & (s > .2) & ((h < .09) | (h > .93)), back, 9, 1.5, 5), "knit": clean((s < .16) & (v > .18) & (v < .62), back, 8, 2.5, 6), "vest": clean((v < .34) & ~brown, back, 5, 3, 7), "canvas": clean((h > .08) & (h < .20) & (s > .14) & (v > .16) & (v < .62), back, 8, 2.5, 7), "moss": clean((h > .06) & (h < .22) & (s > .15), back, 5, 1.5, 5), "steel": clean((s < .14) & (v > .3), back, 8, 3, 7)}


soft = soft_normals({"vest": 10, "shorts": 10, "sweater": 10, "sleeve": 8, "hat": 10, "head": 5, "hand": 6})


def tweak(view, w):
    w = w * np.where(sel("vest") & (X < 0) & (row < 400) & (view != "back"), 0, 1)                           # ahí va el brazo de hongos
    if view == "left": w = w * np.where(sel("vest", "sweater") & (col < 492), 0, 1) * np.where((sel("shorts", "hem") & (X < 40)), 0, 1)
    if view == "right": w = w * np.where(sel("vest", "sweater") & (col < 500), 0, 1) * np.where(sel("shorts") & (row < 672) & (Y < 40), 0, 1) * np.where(sel("shorts", "hem") & (X > -40), 0, 1)
    if view in ("left", "right"): w = w * np.where(sel("head") & (row > 238), 0, 1)
    if view == "back": w = w * np.where(sel("sweater"), 0, 1) * np.where(sel("vest"), np.clip((row - 268) / 40, 0, 1), 1)
    if view == "front": w = w * np.where(sel("shorts") & (X > 44) & (row > 614), 0, 1)
    w = w * np.where(sel("hem", "pad"), 0, 1)
    return w


fam_t = project(FAMILY, masks, {"vest": (4, 12), "knit": (4, 11), "canvas": (3, 10), "moss": (1, 5), "skin": (1, 4), "steel": (3, 9)}, tweak, soft)
hd = sel("head"); front_ = col < 470; eye_d = np.hypot(ax - body.EYE[0], (row - 183.5) * 1.3) + 99 * ~front_
known[hd & (eye_d < 12)] *= np.clip((eye_d[hd & (eye_d < 12)] - 8) / 4, 0, 1); known[hd & front_ & (np.abs(row - 221.5) < 9) & (ax < 19)] *= .0; known[hd & (row < 178)] *= .5
pk, pu, pv = garb.pocket(X, Y, Z); inpk = sel("shorts") & (X > 0) & (pk < 7); known[inpk] = 0; known[sel("sweater") & (row < 268)] *= .4; known[sel("hat")] *= .30
fill(BASE, FAMILY, {"vest": .16, "shorts": .12, "hat": .16, "sweater": .10, "sleeve": .10, "head": .05, "hand": .05}); free = 1 - known; up = np.clip(nor[:, 2], -1, 1); n1, n2, n3 = noise(q, (15, 15, 15), 31), noise(q, (5, 5, 5), 33), noise(q, (34, 34, 34), 35)

# ---- Cabeza
bm = body.beard_mask(X, col, row); beard = hd * np.clip(bm / 2.5 + .3, 0, 1); skin = hd * (1 - beard)
over(skin * free * np.clip(n1 * 1.6 - .2, 0, 1), (120, 76, 56), .5); over(skin * np.clip((-up - .1) * 1.4, 0, 1), (60, 34, 28), .5); over(skin * np.clip(1 - np.hypot((ax - 23) / 11, (row - 194) / 7), 0, 1) * front_, (140, 90, 66), .7); over(skin * np.clip(1 - np.hypot(X / 5, (row - 192) / 11), 0, 1) * (col < 456), (146, 94, 70), .75)
hr = noise((X, Y, Z), (1.8, 1.8, 6), 3); over(beard, (40, 29, 26), .86); over(beard * np.clip(hr * 2 - .5, 0, 1), (74, 56, 48), .55); over(beard * np.clip(-hr * 2 - .5, 0, 1), (22, 14, 13), .6)
over(skin * np.clip((13 - eye_d) / 5, 0, 1), (52, 30, 25), .75); brow = cKDTree(spline([(5, 176, 0), (16, 173, 0), (29, 178, 0)], 8)[:, :2]).query(np.stack([ax, row], 1))[0]; over(hd * front_ * line(brow, 3.0), (26, 16, 15))
u_ = np.clip(ax / 16.5, 0, 1.2); lips = np.clip(np.minimum(row - (215.6 + 5.6 * u_ ** 2 - 1.2 * np.exp(-(ax / 2.2) ** 2) * -1), 229.6 - 8.0 * u_ ** 2.2 - row) / 1.8 + .3, 0, 1) * front_ * hd; over(lips, (96, 56, 50), .9); over(lips * np.clip((row - 222.5) / 3, 0, 1), (120, 72, 64), .8); over(lips * np.clip(1 - np.hypot(ax / 7, (row - 225.6) / 1.6), 0, 1), (156, 104, 94), .7); over(hd * front_ * line(np.abs(row - 221.5 - .6 * u_ ** 2), 1.2) * (ax < 15.5), (24, 10, 10))
over(hd * line(np.hypot((ax - 5.8) / 1.4, row - 205.5), 2.2) * (col < 456), (24, 12, 11)); over(hd * front_ * line(np.abs(np.hypot(ax - 8.5, (row - 201)) - 7.6), .9) * (ax > 9) * (row > 196), INK, .7)
for a_, b_ in (((15, 204), (24, 220)), ((8, 190), (24, 194)), ((4, 168), (5, 177))): d_ = cKDTree(np.linspace(a_, b_, 24)).query(np.stack([ax, row], 1))[0]; over(skin * front_ * line(d_, .9), INK, .6)
ear = hd * (ax > 40) * np.clip(1.3 - np.hypot((col - 512) / 10, (row - 190) / 14), 0, 1) * 3; over(np.clip(ear, 0, 1), (104, 64, 48)); over(np.clip(ear, 0, 1) * np.clip(1 - np.hypot((col - 510) / 5, (row - 189) / 8), 0, 1), (48, 26, 22), .9)
ey = sel("eyes"); E_ = body.EYE; re_ = np.hypot(ax - E_[0] + .8, Z - E_[2] - .3); fr = Y < E_[1]; over(ey, (182, 168, 152)); over(ey * np.clip((Z - E_[2] - 1.0) / 2, 0, 1), (112, 88, 80), .6); over(ey * fr * line(re_, 3.7), (30, 16, 12)); over(ey * fr * line(re_, 2.7), (92, 56, 32)); over(ey * fr * line(re_, 1.5), (12, 8, 8)); over(ey * fr * line(np.hypot(X - np.sign(X) * E_[0] + 1.4, Z - E_[2] - 1.8), 1.0), (255, 250, 240))

# ---- Pulóver: acanalado y arrugas
an = np.arctan2(X, -(Y - (512 - CX))) / (2 * np.pi); s_, sa = body.sleeve_st(pos); s_, sa = s_.astype(np.float32), sa.astype(np.float32); sw, sl = sel("sweater"), sel("sleeve")
rb = lambda t: np.abs((t % 1) - .5) * 2
over(sw * np.clip((rb(an * 46 + .46 * noise(q, 60, 3)) - .72) / .18, 0, 1), (44, 45, 46), .75); over(sl * np.clip((rb(sa / 6.2832 * 17 + .34 * noise(q, 50, 3)) - .80) / .14, 0, 1), (44, 45, 46), .75); over((sw | sl) * np.clip(n3 * 1.5 - .3, 0, 1) * free, (106, 110, 110), .4); over(sw * np.clip((258 - row) / 30, 0, 1), (56, 57, 57), .35)
for r_ in (245, 260): over(sw * line(np.abs(row - r_ - 5 * np.cos(an * 6.28)), 1.2) * (row < 270), INK, .8)
# Venas claras del hongo en el antebrazo y la mano izquierda, donde el dibujo no llega.
vn = np.abs(noise((pos + 6 * np.stack([noise(q, 20, k) for k in (11, 12, 13)], 1)).T, (17, 17, 40), 21)); hv = sel("hand") | (sl & (s_ > 176)); vf = hv * free * np.clip((s_ - 176) / 40, 0, 1) * (row < 600); over(vf * line(vn * 26, 1.1), (206, 158, 136), .8)
hn = sel("hand"); over(hn * free * np.clip(n1 * 1.6 - .2, 0, 1), (120, 76, 56), .4); over(hn * np.clip((-up - .2) * 1.2, 0, 1), (66, 38, 30), .5)
for f in body.HAND["fingers"] + [body.THUMB]: tip, prev = np.array(f[-1][0]), np.array(f[-2][0]); t_ = unit(tip - prev); nl = np.linalg.norm((pos - tip - t_ * 1.0 - np.array([5.0, 0, 1.0])) / [4, 4, 5], axis=1); over(hn * np.clip((1.1 - nl) * 3, 0, 1), (152, 108, 90), .8)
over(sl * line(np.abs(s_ - 245), 1.3), INK, .85)

# ---- Chaleco: cuero gastado, vivos marrones y el escudo de la espalda
ve = sel("vest"); e, h, sh = garb.vest_marks(X, Y, Z); inner = garb.vest_d(q) < -4.2; vo = ve & ~inner
rust = np.clip((noise(q, (22, 22, 34), 41) * .6 + noise(q, (7, 7, 11), 42) * .5 - .30) * 4, 0, 1) * vo; over(rust * free, (104, 62, 42), .55); over(vo * np.clip(-n1 * 1.8 - .5, 0, 1) * free, (40, 38, 34), .5); over(vo * np.clip(noise((X + .8 * Z, Y, Z * .2), (5, 14, 30), 44) * 3 - 1.7, 0, 1), INK, .55)
leather = lambda m_: (over(m_, LINE_), over(m_ * np.clip(n1 * 1.8 - .2, 0, 1), (118, 80, 64), .5), over(m_ * np.clip(-n2 * 2 - .5, 0, 1), (64, 42, 34), .5))
tr = np.maximum(np.clip(TRIM - e, 0, 1), np.clip(13 - h, 0, 1)) * vo; leather(tr); spine_ = np.clip(4.4 - ax, 0, 1) * (Y > 0) * (row > 366) * vo; yk = np.clip(3.2 - np.abs(row - 304.5), 0, 1) * (ax > 58) * (Y > 0) * vo; pane = np.clip(-sh, 0, 1) * vo; leather(np.clip(pane + spine_ + yk, 0, 1)); over(pane * np.clip(-sh / 14, 0, 1) * np.clip(n3 + .4, 0, 1), (116, 78, 60), .5)
for d_, w_ in ((np.abs(e - TRIM), 1.3), (np.abs(h - 13), 1.3), (np.abs(sh), 1.6), (np.abs(sh + 6), 1.0), (np.abs(np.abs(row - 304.5) - 3.2) + 99 * ((ax < 60) | (Y < 0)), 1.0), (np.abs(ax - 4.4) + 99 * ((row < 366) | (Y < 0)), 1.1), (np.abs(ax) + 99 * ((Y < 0) | (row > 366) | (row < 276)), 1.4)): over(vo * line(d_, w_), INK, .9)
sg = lambda a_, b_, c_: cKDTree(np.linspace(a_, b_, 40)).query(np.stack([c_, row], 1))[0]
d_ = sg((456, 428), (500, 474), col); m_ = vo & (ax > 66) & (Y < 30); leather(m_ * np.clip(5.0 - d_, 0, 1)); over(m_ * line(np.abs(d_ - 5.2), 1.2), INK, .9)                            # bolsillos
m_ = vo & (X > 0) & (Y < 0); tri_ = np.maximum(np.abs(X - 74) * .62 - (330 - row), 318 - row); leather(m_ * np.clip(-tri_, 0, 1)); over(m_ * line(np.abs(tri_), 1.2) * (row > 316), INK, .9); leather(m_ * np.clip(2.6 - np.abs(row - 316.5), 0, 1) * (np.abs(X - 74) < 21)); over(m_ * line(np.abs(np.abs(row - 316.5) - 2.8), .9) * (np.abs(X - 74) < 22), INK, .9)
over(ve & inner, (38, 33, 30), .85)
co = sel("collar"); lin = quv[:, 1] > 5; vv = quv[:, 1] - 10 * lin; uu = quv[:, 0]; over(co, VEST); over(co * np.clip(-n1 * 2 - .3, 0, 1), (40, 38, 34), .5); over(co & lin, (74, 48, 38), .8); ct = co * np.clip(np.maximum(uu - .80, np.abs(vv - .5) - .465) * 40, 0, 1); leather(ct); over(co * line(np.minimum(np.abs(uu - .80) * 40, 9), 1.2) * (np.abs(vv - .5) < .47), INK, .9)
for k_ in ("band", "armhole"): leather(sel(k_) * 1.0); over(sel(k_) * line(4.0 - np.abs(np.abs(quv[:, 1]) - 0) * 4, .8), INK, .7)

# ---- Bermudas
st_ = sel("shorts"); over(inpk * 1.0, (104, 96, 70)); over(inpk * line(np.abs(pk), 1.6), INK, .95); over(inpk * line(np.abs(pk + 5), .9) * (pk < 0), INK, .6); over(inpk * line(np.minimum(np.abs(pu * 22 / 36 - pv), np.abs(pu * 22 / 36 + pv)) * .85, 1.1) * (pk < -5), INK, .75)
over(st_ * np.clip(n3 * 1.5 - .3, 0, 1) * free, (122, 112, 82), .4); over(st_ * line(np.abs(X), 1.2) * (row < 612) * free, INK, .8); over(sel("shorts", "hem") * np.clip((-up - .2) * 1.2, 0, 1), (56, 50, 38), .4)
hm = sel("hem"); hr_ = row + .05 * (ax - 80); over(hm * line(np.abs(hr_ - 709), 1.7), INK, .95); over(hm * line(np.abs(hr_ - 687), 1.6), INK, .9); over(hm * np.clip((hr_ - 726) / 7, 0, 1), (58, 53, 42), .6)

# ---- Rodillera, cinto, hebilla, correa y collar
pa = sel("pad"); pan, pvv = garb.pad_uv(X, Y, Z); e_ = np.maximum(np.abs(pan) * 1.12 - 58, np.abs(pvv) - 33); brushed = noise((X * .3, Y * .3, Z), (9, 9, 2.2), 51); over(pa, STEEL); over(pa * np.clip(np.abs(pan - 4) / 34 - .25, 0, 1), (66, 64, 61), .75); over(pa * np.clip(1 - np.abs(pan + 10 + .3 * pvv) / 13, 0, 1), (158, 155, 148), .75); over(pa * np.clip(brushed * 2 - .4, 0, 1), (140, 138, 132), .4); over(pa * np.clip(-n1 * 1.8 - .2, 0, 1), (76, 73, 68), .6); over(pa * np.clip(n2 * 2.4 - 1.2, 0, 1), (98, 72, 54), .65); over(pa * line(np.abs(e_ + 6), 1.3), INK, .9); over(pa * np.clip((e_ + 5) / 2, 0, 1), (150, 148, 142), .6)
for a_ in (-1, 1): over(pa * line(np.abs(np.hypot((pan - a_ * 44) * .9, pvv - 20) - 2.4), 1.0), INK, .8)
be = sel("belt", "loops", "sling"); over(be * np.clip(n1 * 1.8 - .2, 0, 1), (134, 126, 112), .4); over(be * np.clip(-n2 * 2 - .5, 0, 1), (60, 50, 40), .5); bh = np.abs(Z - zz(481)); over(sel("belt") * line(np.abs(bh - 11.5), 1.0), INK, .8); over(sel("belt") * np.clip((bh - 14.5) / 1.5, 0, 1), INK, .6); sg_ = sel("sling") & (np.abs(quv[:, 0] - 7) > .01); over(sg_ * line(np.abs(np.abs(quv[:, 1]) - .72) * 8, .9), INK, .7); over(sel("sling") & ~sg_, (110, 100, 86))
bu = sel("buckle"); over(bu, (142, 138, 129)); over(bu * np.clip(brushed * 2 - .4, 0, 1), (176, 172, 162), .5); over(bu * np.clip(-n1 * 2 - .4, 0, 1), (120, 114, 104), .5); over(bu & (quv[:, 0] > 1.5), (52, 44, 38))
ne = sel("necklace"); seed_ = quv[:, 0] > .5; over(ne & seed_, (182, 144, 66)); over(ne * seed_ * np.clip(nor[:, 2] * 1.5, 0, 1), (222, 190, 108), .6); over(ne * seed_ * np.clip(-nor[:, 2] * 1.2, 0, 1), (112, 78, 34), .7)

# ---- Raíces y micelio
WL, WM, WD, PALE, PIT = (106, 91, 76), (68, 56, 47), (40, 30, 26), (150, 138, 120), (44, 33, 29)
for s in ("A", "L", "R"):
    mk = np.flatnonzero(sel("arm") if s == "A" else (sel("leg") & (sidek == s)))
    if not len(mk): continue
    p_ = pos[mk]; D, S_, A_ = root_info(p_, ROOTS[s]); o = np.sort(D, 0); i = D.argmin(0); c = np.arange(len(mk)); ss, aa = S_[i, c], A_[i, c]; crev = o[1] - o[0]; far = np.clip((o[0] - 2.0) / 5, 0, 1)
    g1, g2 = noise((aa * 7, ss, i * 13.0), (2.4, 40, 5), 4), noise((aa * 7, ss, i * 13.0), (9, 60, 5), 6); full = np.zeros(len(pos), np.float32); put = lambda v, c_, a=1.0: (full.__setitem__(slice(None), 0), full.__setitem__(mk, np.asarray(v, np.float32)), over(full, c_, a)); on = 1 - far
    put(np.ones(len(mk)), WM); ridge = np.clip(1.15 - np.abs(noise((aa * 7, ss, i * 13.0), (3.4, 60, 5), 14)) * 5, 0, 1); put(on * np.clip(g2 * 1.8, 0, 1), WL, .65); put(on * np.clip(noise((aa * 7, ss, i * 13.0), (3.0, 34, 5), 9) * 2.6 - .5, 0, 1), (126, 109, 90), .6); put(on * np.clip(crev / 13 - .15, 0, 1) * np.clip(up[mk] * .5 + .7, 0, 1), WL, .45); put(on * np.clip(1 - crev / 5, 0, 1), WD, .6); put(on * ridge * np.clip(noise((aa * 7, ss, i * 13.0), (12, 30, 5), 16) * 3 + .4, 0, 1), INK, .7); put(on * line(crev, 2.0), INK, .9); put(far, PIT, .85); put(np.clip(noise(p_.T, (3.2, 3.2, 3.2), 57) * 3 - 2.0, 0, 1) * on, INK, .7)
    if s == "A":
        am, disc = web_amount(p_[:, 0], p_[:, 1], FLOOR - p_[:, 2]); net = web(p_); a_ = np.clip(am * 1.2, 0, 1); pit = np.clip((net - 1.9) / 1.2, 0, 1); put(a_ * pit, PIT); put(a_ * pit * np.clip((net - 3.6) / 4, 0, 1), (68, 54, 45), .85); put(a_ * pit * np.clip(noise(p_.T, (4, 4, 16), 58) * 2 - .6, 0, 1), (52, 32, 26), .6); put(a_ * (1 - pit), PALE); put(a_ * line(np.abs(net - 2.3), 1.0), INK, .85); put(a_ * line(net, .8), (176, 164, 144), .6)
        ds = np.clip((1.0 - disc) * 12, 0, 1); put(ds, (76, 60, 50)); put(ds * np.clip(noise(p_.T, 9, 59) * 2 - .3, 0, 1), (96, 78, 66), .5); put(line(np.abs(disc - .97) * 28, 1.6), INK, .9); put(np.clip(1 - np.abs(disc - 1.08) / .07, 0, 1), PALE)
        kn = np.min([np.linalg.norm((p_ - a - np.array([-5, 0, 0])) / [q_ * 1.0, q_ * .85, q_ * 1.15], axis=1) for f in HAND_R for a, q_ in f[:3]] + [np.linalg.norm((p_ - a - np.array([-2, -4, 0])) / [q_, q_ * .95, q_ * 1.1], axis=1) for a, q_ in THUMB_R[1:3]], 0); put(np.clip((1.0 - kn) * 5, 0, 1), (112, 92, 70)); put(np.clip((.6 - kn) * 3, 0, 1), (146, 124, 96), .7); put(line(np.abs(kn - 1.0) * 8, 1.1), INK, .8)
    put(np.clip((-up[mk] - .3) * 1.3, 0, 1), WD, .45)
for k_, c_ in (("hat_vines", (116, 106, 82)), ("threads", PALE)): s = sel(k_); over(s, c_); over(s * np.clip(noise(q, (5, 5, 9), 61) * 2 - .5, 0, 1), (144, 132, 104), .5); over(s * np.clip((-up - .05) * 2, 0, 1), WD, .7)
# ---- Sombrero de musgo
hs = sel("hat"); hrw, hu = hat_top(X, Y); under_ = hs & (row > hrw + 6) & (hu < .955); pore = noise(q, (4, 4, 4), 71) * .6 + noise(q, (9, 9, 9), 72) * .6; over(hs * np.clip(-pore * 2.2 - .15, 0, 1), (40, 38, 26), .75); over(hs * np.clip(pore * 2 - .5, 0, 1), (90, 90, 56), .5); over(hs * np.clip((hu - .90) / .05, 0, 1) * ~under_, (92, 92, 58), .7); over(hs * line(np.abs(hu - .955) * 110, 1.2) * ~under_ * (row < hrw + 8), INK, .6)
over(under_, (50, 40, 32), .95); hang = np.arctan2(X - HAT[0], -(Y - HAT[1])); over(under_ * np.clip(np.sin(hang * 60) * 2 - .8, 0, 1), (78, 62, 46), .6)
vd = cKDTree(V[PT == names.index("hat_vines")]).query(pos[hs], workers=4)[0]; t_ = np.zeros(len(pos), np.float32); t_[hs] = line(vd, 4.4) * ~under_[hs] * (hu[hs] < .90); over(t_, INK, .75)
if "threads.R" in names: ar = sel("arm"); vd = cKDTree(V[PT == names.index("threads.R")]).query(pos[ar], workers=4)[0]; t_ = np.zeros(len(pos), np.float32); t_[ar] = line(vd, 4.6); over(t_, INK, .75)

# ---- Hongos: (centro, borde) del sombrerito
CAP = [((126, 86, 46), (156, 124, 80)), ((98, 58, 84), (130, 88, 110)), ((58, 80, 118), (92, 118, 146)), ((52, 100, 92), (92, 134, 120)), ((130, 50, 60), (158, 86, 88)), ((84, 70, 54), (112, 98, 80)), ((88, 54, 40), (118, 80, 60)), ((82, 44, 38), (110, 68, 56)), ((80, 62, 50), (112, 94, 78))]
cp = sel("hat_caps", "caps_up", "caps_chest", "caps_fore", "caps_sleeve", "caps_leg"); w = np.flatnonzero(cp); cd = np.clip((quv[w, 0] + .001) // 10, 0, 8).astype(int); t = quv[w, 0] - 10 * cd; a = quv[w, 1]; C0, C1 = np.array([c[0] for c in CAP], np.float32)[cd], np.array([c[1] for c in CAP], np.float32)[cd]; top_ = (t >= 1) & (t < 2.6); stem_ = t > 2.8
k = np.clip(t - 1, 0, 1)[:, None]; k = k + .20 * noise(q, (6, 6, 6), 81)[w][:, None]; c = C1 * (1 - np.clip(k * 1.25, 0, 1)) + C0 * np.clip(k * 1.25, 0, 1); shlf = np.isin(cd, (6, 7)); band_ = np.clip(np.sin(t * 24 + 2.0 * noise(q, 14, 82)[w]) * 1.4 - .5, 0, 1) * shlf; c = c * (1 - .28 * band_[:, None]); rim = np.clip((1.20 - t) / .07, 0, 1)[:, None]; c = np.where(shlf[:, None], c * (1 - rim) + np.array((142, 116, 92), np.float32) * rim, c)
dots = np.clip((noise(q, (2.6, 2.6, 2.6), 83)[w] - .46) * 6, 0, 1) * ~shlf; c = c * (1 - .55 * dots[:, None]) + np.array((206, 196, 176), np.float32) * .55 * dots[:, None]
gill = np.clip(np.abs(((a / 3.1) % 1) - .5) * 4 - .9, 0, 1)[:, None]; cu = np.array((128, 106, 86), np.float32) * (1 - gill) + np.array((60, 42, 35), np.float32) * gill; cu = cu * (.62 + .38 * np.clip(t, 0, 1))[:, None]; st = np.array((132, 118, 98), np.float32) * (1 + .22 * noise(q, (3, 3, 12), 84)[w])[:, None]; st = np.where((nor[w, 2] < -.1)[:, None], st * .7, st)
rgb[w] = np.where(top_[:, None], c, np.where(stem_[:, None], st, cu)); f_ = np.zeros(len(pos), np.float32); f_[w] = line(np.abs(t - .99) * np.where(shlf, 26, 13), .9) * ~stem_; over(f_, INK, .85)

# El material del juego aclara y satura: acá se compensa, pieza por pieza.
grade({"vest": (np.array((.72, .74, .72), np.float32), 0.0), "collar": (np.array((.80, .80, .78), np.float32), .1), "shorts": (np.array((.80, .84, .87), np.float32), .1), "hem": (np.array((.80, .86, .86), np.float32), .1), "head": (np.array((1.22, 1.26, 1.26), np.float32), .1), "hat": (np.array((.88, .94, .86), np.float32), 0.0), "hand": (np.array((1.04, 1.06, 1.08), np.float32), .1)}, sel("eyes") | (np.maximum.reduce([tr, pane, spine_, yk]) > .4))
crease({"head": (.10, .34), "sweater": (.10, .30), "vest": (.10, .30), "shorts": (.09, .28), "hem": (.12, .34), "hand": (.11, .34), "sleeve": (.10, .30), "arm": (.14, .42), "leg": (.20, .55), "hat": (.14, .46), "pad": (.14, .4)}, {"arm": .30, "leg": .30, "hat": .18, "vest": .16, "shorts": .16, "head": .10, "sweater": .10, "sleeve": .10}, sel("eyes"))
sh_ = shade_near(24, .72); over(sh_ * ~sel("eyes") * ~(hs & (hu > .88) & ~under_), INK, .85)
warm(sel("eyes"), 26); save()
