"""Pinta al General Pipo: python paint.py <modelo.npz> <dibujos alineados> <salida.png> [tamaño]"""
from base import *
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "comun"))
from pincel import *
import pincel, body, garb

STEEL, DARK_STEEL, GOLD, LEATHER, SUIT, CANVAS, VIOLET = (178, 171, 158), (104, 102, 108), (190, 142, 54), (112, 74, 52), (52, 52, 57), (104, 92, 62), (86, 58, 92)
plates = ("chest", "belly", "gorget", "thigh", "knee", "shin", "ankle", "front_plate", "back", "patch")
FAMILY = {"head": "face", "locks": "fur", **{k: "steel" for k in plates}, "bands": "gold", "fin": "gold", "guard": "gold", "brim_l": "gold", "shoulder_r": "leather", "fore": "leather", "boot": "leather", "calf": "leather", "hem": "leather", "glove": "glove", "drape": "violet", "backhand": "steel"}
BASE = {**{k: STEEL for k in plates}, "backhand": (150, 144, 138), "cuffs": (150, 147, 146), "head": (206, 202, 200), "locks": (206, 202, 200), "suit": SUIT, "pants": SUIT, "collar": (46, 46, 51), "bands": GOLD, "fin": GOLD, "guard": (184, 142, 66), "brim_l": GOLD, "shoulder_r": LEATHER, "shoulder_l": LEATHER,
        "fore": (100, 66, 47), "boot": (104, 74, 50), "calf": (88, 62, 50), "hem": (112, 74, 52), "glove": (106, 72, 52), "drape": VIOLET, "sash": VIOLET, "eyes": (190, 184, 170), "cyber": (120, 122, 126), "lens": (180, 78, 26), "cigar": (120, 76, 38), "cup": (164, 122, 54), "bars": (150, 150, 146), "neckguard": (160, 155, 146),
        "belt": (70, 58, 74), "buckle": (186, 186, 186), "pouches": CANVAS, "sling": CANVAS, "clasp": DARK_STEEL, "gadget": LEATHER, "arm_strap": LEATHER, "studs": (168, 164, 158), "wires": (130, 46, 40), "pack": (120, 118, 116), "fan": (128, 128, 130), "hoses": (84, 66, 56), "lamps": (200, 60, 40), "cannon": (128, 128, 132), "knuckles": (150, 146, 140),
        "joints": (118, 114, 116), "sole": (84, 62, 48), "boot_straps": (146, 112, 62)}


def masks(im, hsv, back):
    h, s, v = hsv[..., 0] * 360, hsv[..., 1], hsv[..., 2]
    gold = (h > 26) & (h < 48) & (s > .42) & (v > .42); brown = (h > 6) & (h < 36) & (s > .22) & (v > .15) & (v < .72); pale = (s < .34) & (v > .36); rust = (h < 40) & (s > .2) & (s < .62) & (v > .34); skin = ((h < 30) | (h > 330)) & (s > .08) & (s < .5) & (v > .35)
    return {"steel": clean((pale | rust) & ~gold, back, 6, 2.5, 7), "gold": clean(gold | ((h > 22) & (h < 50) & (s > .3) & (v > .3)), back, 6, 2.5, 7), "leather": clean(brown, back, 7, 3, 8), "glove": clean(brown | ((s < .2) & (v > .3) & (v < .62)), back, 6, 2, 6),
            "fur": clean((s < .16) & (v > .38), back, 8, 3, 8), "face": clean(((s < .16) & (v > .34)) | skin, back, 9, 2, 6), "violet": clean((h > 255) & (h < 320) & (s > .16) & (v > .14), back, 6, 2, 6)}


soft = soft_normals({"head": 12, "chest": 14, "belly": 14, "thigh": 14, "shin": 14, "boot": 12, "shoulder_r": 14, "suit": 20, "pants": 18, "knee": 10, "gorget": 10, "bands": 12, "guard": 10})
g_f = sel("head", "locks")


def tweak(view, w):
    if view == "left": w = w * np.where(sel("shoulder_l", "brim_l", "drape"), 0, 1)                          # el dibujo de costado muestra la hombrera derecha
    if view == "right": w = w * np.where(g_f & (col < 478), 0, 1)                                            # y la cara izquierda, con la cicatriz
    if view != "front": w = w * np.where(sel("belly", "gorget"), .4, 1)
    if view in ("left", "right"): w = w * np.where(sel("bands", "thigh", "hem") & (row > 470), .0, 1) * np.where(sel("chest") & (col > 505), 0, 1)
    if view == "front": w = w * np.where(sel("back", "ankle"), 0, 1)
    return w


fam_t = project(FAMILY, masks, {"steel": (4, 11), "gold": (3, 9), "leather": (4, 12), "fur": (2, 6), "face": (1, 4), "glove": (2, 7), "violet": (2, 7)}, tweak, soft)

# ---- Lo que un dibujo tapa o no coincide: vuelve al color base.
hl = body.hair_line(X, col, row); hair = np.where(sel("locks"), 1.0, sel("head") * np.clip(hl / 2.5 + .5, 0, 1)); ear = sel("head") * np.clip(1.4 - np.sqrt(((ax - 62) / 13) ** 2 + ((col - 500) / 17) ** 2 + ((row - 149) / 21) ** 2), 0, 1) * 4; ear = np.clip(ear, 0, 1) * (ax > 56); hair = hair * (1 - ear); skin = sel("head") * (1 - hair)
sat = 1 - color.min(1) / np.maximum(color.max(1), 1); eye_d = np.hypot(np.hypot(ax - body.EYE[0], (row - 151) * 1.2), (col - 425) * .5); cig = np.hypot(np.clip((X + 10) / -1, None, 0), 0) + np.abs((row - 197) - (X + 14) * -.47) * (X < -4) + 99 * (X >= -4)
known[g_f & (hair > .5) & (sat > .17)] = 0; known[sel("head") & (skin > .5) & (sat < .07)] *= .5; known[sel("head")] *= np.clip((eye_d[sel("head")] - 12) / 5, 0, 1); known[sel("head") & (cig < 13) & (col < 440)] = 0
known[sel("head") & (X < -18) & (row > 112) & (row < 182) & (col < 470)] = 0                                 # debajo de la placa del ojo
known[sel("head") & (np.abs(Z - zz(body.MOUTH(X))) < 7) & (ax < 46) & (col < 440)] *= .0
gx = np.hypot((X + 57 - .30 * (row - 345)) / 34, (row - 348) / 66); known[sel("chest", "belly") & (gx < 1.15) & (col < 470)] = 0       # debajo del parche de cables
known[sel("chest") & (row < 300) & (ax < 95)] *= .4; known[sel("thigh") & (ax > 118) & (row < 640)] *= .3
fill(BASE, FAMILY, {"drape": .16, "sash": .14, "suit": .10, "pants": .10, "head": .06, "locks": .1, "shoulder_r": .12, "boot": .12, "pouches": .1})
free = 1 - known; rgb0 = rgb.copy(); n1, n2, n3 = noise(q, (15, 15, 15), 31), noise(q, (6, 6, 6), 33), noise(q, (30, 30, 30), 35); up = np.clip(nor[:, 2], -1, 1)

# ---- Cara
SK = (178, 138, 132); over(skin * free, SK); over(skin * free * np.clip(n1 * 1.6 - .3, 0, 1), (196, 156, 148), .5); over(skin * free * np.clip(-n1 * 1.6 - .3, 0, 1), (142, 104, 102), .5); over(skin * np.clip((-up - .1) * 1.4, 0, 1) * free, (112, 78, 78), .6)
over(skin * np.clip((19 - eye_d) / 7, 0, 1), (112, 74, 74), .75); over(ear * free, (150, 112, 108)); over(ear * np.clip((13 - np.hypot(col - 498, (row - 150) * .8)) / 6, 0, 1) * (ax > 60), (84, 54, 54), .8)
over(sel("head") * np.clip((62 - ax) / 4, 0, 1) * line(np.hypot((ax - 12) / 1.25, (row - 173)) - 0, 5.4) * (col < 418), (40, 20, 20), .95)                                            # fosas
mrow = body.MOUTH(X); lips = np.clip((9 - np.abs(row - mrow)) / 3, 0, 1) * np.clip((42 - ax) / 4, 0, 1) * (col < 440) * skin; over(lips, (150, 100, 98), .55); over(sel("head") * line(np.abs(row - mrow), 1.7) * (ax < 42) * (col < 442), (38, 16, 16))
for a_, b_ in (((20, 168), (36, 190)), ((25, 172), (44, 200)), ((9, 158), (2, 165)), ((4, 126), (5, 145)), ((30, 162), (48, 158)), ((28, 166), (46, 166)), ((46, 206), (40, 214))): d_ = cKDTree(np.linspace(a_, b_, 24)).query(np.stack([ax, row], 1))[0]; over(skin * line(d_, 1.1) * (col < 455), INK, .7)
# Cicatriz del lado izquierdo: cruza la ceja y el pómulo.
sc = cKDTree(spline([(x_, r_, 0) for x_, r_ in ((44, 112), (36, 126), (38, 140), (41, 160), (47, 172), (44, 184))], 10)[:, :2]).query(np.stack([X, row], 1))[0]; here = skin * (col < 470); over(here * line(sc, 4.2), (104, 58, 56), .85); over(here * line(sc, 1.6), (214, 176, 166), .9)
# ---- Pelo: mechones largos con sombra lila.
c0, r0 = col - 448, 158 - row; ra, an = np.hypot(c0, r0), np.arctan2(r0, c0); ln = an * np.maximum(ra, 30); wob = 5 * noise((X, ra, ln), (26, 26, 40), 8); st1, st2 = noise((X + wob, ra + wob, ln), (2.6, 2.6, 46), 3), noise((X + wob, ra + wob, ln), (7, 7, 60), 5)
hf = hair * (.35 + .65 * free); over(hf * np.clip(st2 * 2.2 - .4, 0, 1), (150, 145, 158), .6); over(hf * np.clip(-st2 * 2.2 - .4, 0, 1), (238, 234, 226), .6); over(hair * np.clip(st1 * 3 - 1.75, 0, 1), (62, 54, 66), .60); over(hair * np.clip((col - 500) / 60, 0, 1) * free, (150, 144, 160), .35); over(hair * np.clip(-up * 1.6 - .2, 0, 1), (120, 114, 128), .5)
over(sel("locks") * np.clip(1 - quv[:, 1] * 2.6, 0, 1), (150, 145, 158), .35); over(sel("head") * line(np.abs(hl), 1.3) * (np.sin(ax * .9 + row * .7) > -.2) * (ear < .3), (80, 60, 64), .55)
over(sel("head") * np.clip((row - 236) / 4, 0, 1), (40, 38, 42))

# ---- Chapa blanca: sombra, óxido, rayones y marcos.
pl = sel(*plates, "backhand", "neckguard", "cuffs"); wf = pl * (.25 + .75 * free)
over(wf * np.clip(n3 * 1.6 - .2, 0, 1), (146, 140, 142), .45); over(wf * np.clip(-n3 * 1.6 - .2, 0, 1), (206, 200, 184), .45); over(pl * np.clip((-up - .15) * 1.6, 0, 1), (92, 86, 98), .55)
ru = np.clip((noise(q, (17, 17, 20), 41) + .55 * n2 - .62) * 4, 0, 1); over(pl * free * ru, (128, 74, 44), .8); over(pl * free * np.clip((noise(q, (17, 17, 20), 41) + .55 * n2 - .9) * 5, 0, 1), (84, 46, 32), .8)
sk_ = noise((X + .6 * Z, Y + .5 * Z, Z * .8 - .5 * X), (2.4, 2.4, 26), 47); over(pl * free * np.clip(sk_ * 6 - 4.75, 0, 1), INK, .85)
drip = noise(q, (4, 4, 40), 49); over(pl * free * np.clip(drip * 3 - 1.7, 0, 1), (110, 88, 74), .45)


def frame(k, ed, w, tone=(92, 90, 97), hard_=1.0):
    """Marco gris de una placa, con tinta en el borde y adentro."""
    s = sel(k); over(s * np.clip((w - ed) / 1.2 + .5, 0, 1), tone, hard_); over(s * np.clip((w - ed) / 1.2 + .5, 0, 1) * np.clip(up * 1.6 - .3, 0, 1), tuple(min(255, c * 1.35) for c in tone), .6); over(s * line(np.abs(ed - w), 1.2), INK, .85); over(s * line(np.abs(ed - .9), 1.0), INK, .75); over(s * (ed < .35), (66, 60, 66), .8)


P3 = (X, Y, Z); ed = garb.ed_chest(P3); frame("chest", ed, 6.5); a_t = turn_of(X, Y, Z)
for c_ in garb.CHEST_CUTS: over(sel("chest") * line(np.abs(a_t - c_ - .0022 * (row - 370)) * 110, 1.8) * (ed > 6), INK, .9); over(sel("chest") * line(np.abs(np.abs(a_t - c_ - .0022 * (row - 370)) * 110 - 3.6), 1.3) * (ed > 6), (112, 108, 112), .8)
over(sel("chest") * np.clip((a_t - garb.CHEST_CUTS[1]) * 30, 0, 1) * (ed > 6), (118, 114, 118), .5)
frame("belly", garb.ed_belly(P3), 5.5); frame("front_plate", garb.ed_front(P3), 5.8); frame("ankle", garb.ed_ankle(P3), 4.5)
for bx, br, rr in garb.HOLES: h = np.hypot(X - bx, row - br); s = sel("belly"); over(s * np.clip((rr + 5 - h) / 3, 0, 1), (112, 76, 56), .6); over(s * line(np.abs(h - rr - 2.6), 1.2), INK, .8); over(s * np.clip(rr + .8 - h, 0, 1), (24, 17, 17))
over(sel("suit", "bands") * (np.min([np.hypot(X - b, row - r_) for b, r_, _ in garb.HOLES], 0) < 9) * (Y < -60), (24, 17, 17))
s = sel("gorget"); top = garb.ed_poly(X, row, garb.sym([(0, 281), (36, 278), (62, 260), (77, 232), (120, 232), (120, 400), (0, 400)])); over(s * np.clip((7.5 - top) + .5, 0, 1), (214, 208, 194), .85); over(s * line(np.abs(top - 8), 1.3), INK, .85); over(s * line(np.abs(garb.ed_gorget(P3) - .6), 1.4), INK, .8); over(s * (nor[:, 1] > .1), (70, 66, 72), .8)
s = sel("thigh"); g_ = garb.gold_thigh(P3); over(s * np.clip(3.6 - g_, 0, 1), GOLD); over(s * line(np.abs(g_ - 3.8), 1.1), INK, .85); over(s * line(np.abs(garb.ed_thigh(P3)), 1.8), INK, .8)
s = sel("knee"); ek = garb.ed_knee(P3); over(s * line(np.abs(ek - 1), 1.6), INK, .8); rc = garb.ed_poly(ax, row, [(125, 694), (156, 694), (153, 752), (121, 752)]) - 99 * (col > 470); over(s * np.clip(rc + .5, 0, 1), GOLD); over(s * np.clip(rc + .5, 0, 1) * np.clip((722 - row) / 40, 0, 1), (226, 184, 92), .7); over(s * line(np.abs(rc), 1.5), INK, .9)
ln_ = np.abs(row - 742 - .06 * (ax - 110)); over(s * line(ln_, 2.2) * (rc < 0) * (ek > 3), (170, 120, 48), .95); over(s * line(np.abs(ln_ - 2.7), .9) * (rc < 0) * (ek > 3), INK, .7); over(s * (ell(m_, P(110, 482, 726), (66, 80, 82)) < -7), (52, 47, 50), .9)
over(s * np.clip((row - 745) / 6, 0, 1) * free, (138, 130, 122), .35)
s = sel("shin"); tr = garb.shin_trim(P3); over(s * np.clip(tr + .5, 0, 1), GOLD); over(s * line(np.abs(tr), 1.4), INK, .85); over(s * line(np.abs(ax - 122 + .10 * (row - 800)), .9) * (col < 500) * (tr < 0), INK, .55); ec = garb.ed_calf(P3); over(s * np.clip(5.5 - ec, 0, 1) * (col > 536), DARK_STEEL, .9); over(s * line(np.abs(ec - 5.5), 1.1) * (col > 536), INK, .8); over(s * line(np.abs(garb.ed_shin(P3) - .8), 1.5), INK, .8)
s = sel("backhand"); eb = garb.ed_poly(col, row, [(492, 537), (548, 546), (552, 562), (543, 594), (484, 580), (478, 566)]); over(s * line(np.abs(eb - 3.8), 1.0), INK, .8); over(s * line(np.abs(eb), 1.4), INK, .8)
s = sel("patch"); ep = garb.ed_patch(P3); over(s, (150, 147, 146), .55); over(s * ru, (128, 74, 44), .6); over(s * line(np.abs(ep - .6), 1.6), INK, .85); over(s * line(np.abs(ep - 4), 1.0), (206, 202, 192), .6)
for a_, b_ in (((566, 250), (604, 264)), ((572, 262), (598, 280)), ((612, 268), (622, 284)), ((528, 296), (548, 310))): d_ = cKDTree(np.linspace(a_, b_, 24)).query(np.stack([col, row], 1))[0]; over(s * line(d_, 1.0), INK, .8)

s = sel("cuffs"); t_c = arm_uvt((ax, Y, Z))[2]; tc = np.where(t_c < 60, t_c - 3, t_c - (ARM_L - 30)); wd = np.where(t_c < 60, 31, 25)
over(s * line(np.abs(tc - 1.5), 1.6), INK, .8); over(s * line(np.abs(wd - tc - 1.5), 1.6), INK, .8); over(s * line(np.abs(tc - 11), 1.3) * (t_c < 60), INK, .8); over(s * np.clip(np.sin(np.arctan2(Y - 40, ax - 210) * 5) * 1.5 - .6, 0, 1), (206, 204, 200), .5); over(s * np.clip(-np.sin(np.arctan2(Y - 40, ax - 210) * 5) * 1.5 - .6, 0, 1), (98, 94, 100), .5)

# ---- Dorado: gastado, con manchas.
go = sel("bands", "fin", "guard", "brim_l"); gf = go * (.3 + .7 * free); over(gf * np.clip(n3 * 1.8 - .3, 0, 1), (142, 98, 40), .5); over(gf * np.clip(-n3 * 1.8 - .3, 0, 1), (218, 172, 84), .5); over(go * np.clip((-up - .1) * 1.5, 0, 1), (98, 64, 34), .6); over(go * free * np.clip((n1 + .5 * n2 - .7) * 4, 0, 1), (98, 62, 32), .7); over(go * np.clip(sk_ * 6 - 4.9, 0, 1), INK, .8)
s = sel("bands"); br_ = garb.band_row(P3); cut = np.min([np.abs(br_ - e) for e in garb.BAND_E], 0); over(s * np.clip((3.4 - cut) / 1.2, 0, 1), (84, 66, 58)); over(s * line(np.abs(cut - 3.4), 1.2), INK, .9); over(s * line(np.abs(a_t - 2.72) * 100, 2), INK, .8); over(s * np.clip((garb.ed_poly(X, row, garb.sym([(0, 352), (64, 366), (87, 380), (84, 398), (56, 490), (0, 490)]))) + .5, 0, 1) * (Y < -30), (40, 32, 34), .9)
s = sel("fin"); ef = garb.ed_fin(P3) * 62; over(s * line(np.abs(ef - 6), 1.2), INK, .75); over(s * line(np.abs(ef - .6), 1.6), INK, .8); over(s * np.clip((row - 196) / 3, 0, 1), (166, 161, 152)); over(s * line(np.abs(row - 196), 1.4), INK, .85)
s = sel("guard"); eg = garb.ed_guard((ax, Y, Z)); frame("guard", eg, 5, (150, 112, 54)); u_, v_, t_ = arm_uvt((ax, Y, Z)); over(s * line(np.abs(t_ - 34 - .12 * v_), 1.4) * (eg > 5), INK, .8)
s = sel("brim_l"); an_ = np.arctan2(Y - (550 - CX), X - 128); m_ = np.abs((an_ * 5.2) % 1 - .5) * 70 / 5.2; eb_ = garb.ed_gold_l(P3); over(s * line(np.abs(m_ - 2.6), 1.2) * (eb_ > 7), INK, .85); over(s * np.clip(2.6 - m_, 0, 1) * (eb_ > 7), (150, 104, 44), .8); over(s * line(np.abs(eb_ - 5), 1.1), INK, .7); over(s * line(np.abs(eb_ - .5), 1.5), INK, .8)

# ---- Hombreras
s = sel("shoulder_l") * (row < 246); over(s, (182, 176, 164)); over(s * ru, (128, 74, 44), .7); over(s * np.clip(n3 * 1.6 - .2, 0, 1), (146, 140, 142), .5); over(s * line(np.abs(X - 100), 2), INK, .8); over(s * line(np.abs(row - 187), 1.4), INK, .8); over(s * line(np.abs(np.arctan2(Y - 40, X - 128) - .5) * 60, 1.4), INK, .7)
s = sel("shoulder_r"); band = np.clip((206 + 8 * np.cos((col - 552) / 40) - row) / 1.5, 0, 1); over(s * band, (170, 164, 152)); over(s * band * ru, (128, 74, 44), .7); over(s * line(np.abs(206 + 8 * np.cos((col - 552) / 40) - row), 1.6), INK, .9); l2 = row - (230 + 6 * np.sin(col / 13)); over(s * line(np.abs(l2), 1.5), INK, .85); over(s * np.clip(1 - np.abs(l2 - 5) / 5, 0, 1), (74, 46, 35), .6)
le = sel("shoulder_r", "fore", "boot", "calf", "hem", "glove", "arm_strap", "gadget") | (sel("shoulder_l") & (row > 246)); le = le * (1 - sel("shoulder_r") * band); gr = noise(q, (6, 6, 40), 8); over(le * free * np.clip(gr * 3 - 1.8, 0, 1), INK, .5); over(le * free * np.clip(-gr * 3 - 1.7, 0, 1), (160, 118, 84), .25); over(le * free * np.clip(noise(q, (20, 20, 20), 44) * 2 - .8, 0, 1), (148, 104, 72), .35); over(le * np.clip((-up - .2) * 1.4, 0, 1), (58, 36, 30), .5)
cr = np.abs(noise(q, (22, 22, 22), 61)); over(sel("shoulder_r", "shoulder_l") * (row > 240) * line(cr * 24, .55), INK, .8)
s = sel("hem"); eh = 9.5 - np.abs(row - garb.STRAP_T(ax)) * .84; over(s * line(np.abs(eh), 1.7), INK, .8); over(s * line(np.abs(eh - 3), .7) * ((ax / 6) % 1 < .6), (164, 122, 84), .6)

# ---- Traje, cuello y telas.
su = sel("suit", "pants", "collar"); over(su * np.clip(noise(q, (12, 12, 40), 12) * 2.4 - .9, 0, 1), (34, 33, 38), .6); over(su * np.clip(-noise(q, (12, 12, 40), 12) * 2.4 - .9, 0, 1), (80, 80, 87), .5); over(su * np.clip(up * 1.5 - .4, 0, 1), (78, 78, 85), .4)
s = sel("pants"); over(s * line(np.abs(ax - 44), 1.2) * (row < 575), INK, .8); over(s * line(ax, 1.1) * (row < 600), INK, .8)
s = sel("suit"); fan = np.arctan2(row - 210, ax - 60); over(s * np.clip(1 - np.abs(ax - 118) / 32, 0, 1) * np.clip((row - 226) / 16, 0, 1) * np.clip((388 - row) / 30, 0, 1) * np.clip(np.sin(fan * 46 + 2 * noise(m_ if False else (ax, Y, Z), 40, 2)) * 2 - 1.1, 0, 1), INK, .7)
s = sel("collar"); over(s * np.clip(up * 2 - .8, 0, 1), (92, 92, 98), .5)
cl = sel("drape", "sash"); over(cl * np.clip(noise(q, (30, 30, 6), 15) * 2.4 - .8, 0, 1), (48, 30, 54), .7); over(cl * np.clip(-noise(q, (30, 30, 6), 15) * 2.4 - .9, 0, 1), (120, 86, 124), .5); over(cl * np.clip((-up - .1) * 1.6, 0, 1), (44, 28, 50), .6)

# ---- Cintos, carteras, metal suelto.
s = sel("belt"); w_ = np.abs(quv[:, 1]); vio = s & (quv[:, 0] < 900); cnv = s & (quv[:, 0] >= 900) & (quv[:, 0] < 1900); flat_ = vio & (quv[:, 0] < 450); over(cnv, CANVAS); over(s & (quv[:, 0] >= 1900), (74, 74, 80)); over(vio & (quv[:, 0] >= 450), (128, 86, 124)); over(flat_ * np.clip((w_ - .78) * 20, 0, 1), (128, 86, 124)); over(flat_ * line(np.abs(w_ - .78) * 21, 1.2), INK, .8)
sl = sel("sling") | cnv; over(sel("sling") * line(np.abs(np.abs(quv[:, 1]) - .72) * 12, .9), INK, .5); over(sl * line((1 - np.abs(quv[:, 1])) * 12, 1.5), INK, .7); cs = sel("pouches", "sling") | cnv; over(cs * np.clip(noise(q, (9, 9, 24), 16) * 2.6 - 1.1, 0, 1), (66, 58, 40), .6); over(cs * np.clip(-noise(q, (14, 14, 14), 17) * 2.4 - .9, 0, 1), (134, 120, 84), .4)
over(sel("pouches") * np.clip(up * 1.5 - .3, 0, 1), (140, 126, 88), .5); over(sel("pouches") * (quv[:, 0] > .5), (150, 140, 110)); over(sel("pouches") * (quv[:, 1] > 4), (74, 64, 44))
s = sel("cup"); gr_ = quv[:, 0] > .5; over(s * gr_, (34, 31, 34)); over(s * (~gr_) * np.clip(np.abs(quv[:, 1]) - .9, 0, 1), (120, 82, 36), .8); over(s * (~gr_) * np.clip(-n3 * 2, 0, 1), (222, 176, 88), .5)
s = sel("cannon", "knuckles") * (quv[:, 0] > .5); over(s, (158, 118, 56)); over(s * np.clip(up * 1.6 - .2, 0, 1), (196, 154, 82), .55); over(s * np.clip(n1 * 2 - .6, 0, 1), (132, 90, 42), .6); over(sel("boot_straps") * np.clip(up * 1.4 - .4, 0, 1), (180, 142, 80), .5); over(sel("boot_straps") * np.clip(n1 * 2 - .5, 0, 1), (120, 86, 46), .5)
me = sel("cannon", "knuckles", "joints", "studs", "buckle", "bars", "cyber", "clasp", "fan") * (quv[:, 0] < .5); over(me * np.clip(noise(q, (8, 8, 8), 61) * 2 - .6, 0, 1), (80, 80, 84), .5); over(me * np.clip((up - .3) * 2, 0, 1), (196, 196, 194), .45); over(me * np.clip((-up - .2) * 2, 0, 1), (56, 54, 60), .6)
k = quv[:, 0].round(); s = sel("pack"); steel_ = s & (k == 0); over(s & (k == 1), (158, 153, 144)); over(s & (k == 2), (50, 48, 52)); over(s & (k == 3), (104, 68, 48)); over(s & (k == 4), (152, 114, 56)); over(s * (k < 1.5) * ru, (120, 72, 46), .75); over(s * (k < 1.5) * np.clip(drip * 3 - 1.6, 0, 1), (92, 84, 80), .5); over(s * np.clip(up * 1.5 - .4, 0, 1) * (k != 2), (206, 200, 188), .35); over(s * np.clip((-up - .2) * 2, 0, 1), (48, 44, 50), .5); over(s & (k == 3) & (gr > .5), INK, .5)
s = sel("fan"); over(s & (k == 2), (36, 34, 38)); s = sel("hoses"); rib = np.sin(quv[:, 1] * .75) > 0; over(s & (k == 0), (92, 70, 56)); over(s & (k == 1), (108, 98, 88)); over(s & (k == 2), (150, 48, 42)); over(s * (k < 1.5) * (~rib), INK, .7); over(s * np.clip(up * 1.6 - .4, 0, 1), (190, 150, 130), .3)
s = sel("wires"); over(s & (k == 1), (96, 108, 78)); over(s & (k == 2), (112, 114, 122)); over(s * np.clip(up * 1.6 - .4, 0, 1), (226, 170, 150), .35)
s = sel("gadget"); over(s & (k == 1), (140, 138, 136)); over(s & (k == 2), (150, 48, 42)); over(s & (quv[:, 1] > .5), (170, 162, 148)); over(s * np.clip(up * 1.6 - .5, 0, 1), (210, 180, 150), .3)
s = sel("cigar"); over(s * np.clip(np.sin(Z * .9 + X * .4) * 2 - 1, 0, 1) * (k == 0), (82, 48, 26), .6); over(s & (k == 1), (178, 120, 48)); over(s & (k == 2), (206, 96, 40)); over(s * (k == 2) * np.clip(n2 * 3, 0, 1), (90, 80, 76), .7)
s = sel("sole"); over(s & (k == 1), (132, 118, 104)); over(s * line(np.abs(row - 933.5), 1.2), INK, .9); over(s * np.clip(noise(q, (9, 9, 9), 71) * 2 - .5, 0, 1), (56, 40, 32), .5)
s = sel("glove"); tips = np.clip((row - 611 + .10 * (ax - 260)) / 1.5, 0, 1) * np.clip((ax - 226) / 6, 0, 1); f_t = np.array([p_ for p_, _ in THUMB]); a_, b_ = f_t[1], f_t[3]; q3 = np.stack([ax, Y, Z], 1); tt = ((q3 - a_) @ (b_ - a_)) / ((b_ - a_) @ (b_ - a_)); dt = np.linalg.norm(q3 - a_ - np.clip(tt, 0, 1)[:, None] * (b_ - a_), axis=1); th_ = (dt < 18) * np.clip(tt * 12 - 1, 0, 1); grey = np.maximum(tips, th_)
over(s * grey, (92, 88, 92)); over(s * grey * np.clip(n1 * 2 - .4, 0, 1), (66, 62, 68), .5); over(s * grey * np.clip(up * 1.6 - .3, 0, 1), (122, 118, 120), .5); over(s * line(np.abs(row - 611 + .10 * (ax - 260)), 1.5) * (ax > 232), INK, .8); over(s * line(np.abs(tt - .08) * 40, 1.4) * (dt < 18), INK, .8)
rgb[sel("glove") & (grey < .5) & (sat < .2)] = rgb[sel("glove") & (grey < .5) & (sat < .2)] * .3 + np.array((106, 72, 52)) * .7
s = sel("boot"); u_b, v_b, w_b = body.boot_uvw((ax, Y, Z)); over(s * line(np.abs(v_b - 62), 1.5) * (w_b > 12), INK, .8); over(s * line(np.abs(v_b + 26 - .3 * (w_b - 30)), 1.4), INK, .7); over(s * np.clip((v_b - 80) / 30, 0, 1) * np.clip(up * 2 - .8, 0, 1), (150, 112, 74), .5)
say("detalle")
crease({"head": (.10, .22), "suit": (.07, .15), "pants": (.07, .15), "chest": (.10, .2), "belly": (.10, .2), "gorget": (.10, .2), "thigh": (.09, .18), "knee": (.09, .18), "shin": (.09, .18), "cuffs": (.09, .18), "guard": (.09, .18), "shoulder_r": (.10, .2), "shoulder_l": (.10, .2), "drape": (.08, .17), "fore": (.08, .17), "calf": (.08, .17), "glove": (.10, .2), "boot": (.09, .18), "collar": (.08, .16), "front_plate": (.1, .2), "backhand": (.1, .2), "patch": (.1, .2)},
       {"head": .12, "suit": .2, "pants": .2}, sel("head") & ((np.abs(row - mrow) < 2) | (hair > .5)))

# ---- Ojos
s = sel("eyes"); e_ = np.hypot(X - body.EYE[0] + 4, row - 151.5); over(s, (196, 186, 172)); over(s * np.clip((5.6 - e_) * 1.5, 0, 1), (150, 158, 160)); over(s * line(np.abs(e_ - 5.6), 1.1), (60, 50, 50), .8); over(s * np.clip(1.8 - e_, 0, 1), (28, 22, 24)); over(s * np.clip((149 - row) / 3, 0, 1), (90, 66, 64), .7); over(s & (X < 0), (30, 22, 22))
s = sel("lens"); lu, lv = quv[:, 0], quv[:, 1]; r_ = np.hypot(lu, lv); over(s, (196, 78, 24)); over(s * np.clip((r_ - .5) * 2.4, 0, 1), (96, 32, 14)); over(s * np.clip((.42 - np.hypot(lu - .1, lv)) * 3, 0, 1), (255, 150, 60), .8); over(s * np.clip((.2 - np.hypot(lu + .35, lv - .35)) * 9, 0, 1), (255, 230, 190))
s = sel("lamps"); hi = np.clip(nor @ unit([-.3, .7, .6]), 0, 1); over(s & (k == 0), (206, 40, 34)); over(s & (k == 1), (110, 220, 90)); over(s & (k == 2), (214, 140, 56)); over(s * np.clip((hi - .8) * 5, 0, 1), (255, 236, 210), .7)
sc_ = lambda *ks: {k_: (.80, 0) for k_ in ks}
grade({"head": (.86, 0), "locks": (.80, 0), **{k_: (.80, .0) for k_ in plates}, "backhand": (.8, 0), "neckguard": (.78, 0), "cuffs": (.80, 0), "suit": (.80, .3), "pants": (.80, .3), "collar": (.78, .3), "bands": (.84, 0), "fin": (.84, 0), "guard": (.84, 0), "brim_l": (.84, 0), "shoulder_r": (.86, .3), "shoulder_l": (.86, .1), "fore": (.88, .3), "boot": (.88, .3), "calf": (.88, .3), "hem": (.9, .3), "glove": (.9, 0),
       "drape": (.86, 0), "sash": (.86, 0), "pouches": (.82, .2), "sling": (.82, .2), "pack": (.84, 0), "fan": (.84, 0), "cannon": (.86, 0), "buckle": (.85, 0), "sole": (.86, 0), "belt": (.85, 0), "studs": (.85, 0), "joints": (.8, 0), "knuckles": (.8, 0), "cup": (.95, 0), "cyber": (.85, 0)})
warm(sel("lens", "lamps", "eyes"))
save()
