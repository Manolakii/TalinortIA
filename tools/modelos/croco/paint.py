"""Pinta al Croco: python paint.py <modelo.npz> <dibujos alineados> <salida.png> [tamaño]"""
from base import *
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "comun"))
from pincel import *
import pincel, body, garb

FAMILY = {"head": "skin", "arm": "skin", "foot": "claw", "tail": "skin", "belly": "skin", "jacket": "leather", "cuff": "roll", "pants": "leg", "boot": "leather", "crown": "leather", "glove": "leather"}
OLIVE, PALE = (112, 138, 64), (201, 189, 138)
LEATHER = {"crown": (108, 70, 48), "brim": (104, 67, 46), "band": (66, 41, 30), "jacket": (94, 65, 46), "cuff": (134, 108, 82), "pants": (122, 80, 50), "boot": (112, 71, 47), "glove": (108, 71, 48), "belt_up": (92, 60, 41), "belt_low": (112, 72, 47),
           "holster": (112, 70, 45), "astrap": (120, 78, 52), "tstraps": (100, 66, 45)}
BASE = {**LEATHER, "head": OLIVE, "arm": OLIVE, "foot": OLIVE, "tail": OLIVE, "belly": OLIVE, "gum": (72, 20, 24), "kerchief": (62, 96, 70), "knot": (62, 96, 70), "ktip": (62, 96, 70), "poncho": (112, 45, 51), "fringe": (150, 84, 80), "strip": (112, 45, 51),
        "tooth_up": (236, 226, 196), "tooth_low": (236, 226, 196), "eye": (176, 170, 60), "cyber": (62, 64, 64), "cybereye": (20, 40, 26), "monocle": (140, 143, 140), "lens": (90, 170, 120), "crest": (98, 122, 58), "claw_hand": (92, 90, 72), "claw_foot": (118, 116, 104),
        "shells": (176, 150, 104), "metal": (150, 150, 142), "spur": (140, 143, 140), "cords": (134, 104, 74), "bolas": (125, 220, 160), "tracker": (120, 124, 122)}


def masks(im, hsv, back):
    h, s, v = hsv[..., 0] * 360, hsv[..., 1], hsv[..., 2]
    green = (h > 62) & (h < 112) & (s > .22) & (v > .2); pale = (h > 38) & (h < 64) & (s > .16) & (v > .52); brown = (h > 8) & (h < 40) & (s > .22) & (v > .13) & (v < .72)
    olive = (h > 25) & (h < 75) & (s > .12) & (v > .1) & (v < .36)
    return {"skin": clean(green | pale, back, 8, 3, 8), "claw": clean(green | pale | brown, back, 8, 3, 8), "leather": clean(brown, back, 8, 3, 9), "leg": clean(brown | olive, back, 8, 3, 9), "roll": clean((h > 14) & (h < 42) & (s > .15) & (v > .3) & (v < .75), back, 6, 3, 7)}


soft = soft_normals({"jacket": 22, "pants": 18, "boot": 12, "head": 10, "tail": 12, "belly": 14, "crown": 12, "arm": 10})


def tweak(view, w):
    if view in ("left", "right"): w = w * np.where(sel("boot") & (row > 868), 0, 1)               # de costado las botas son cerradas: ahí manda el frente
    if view == "back": w = w * np.where(sel("boot") & (row > 880), .2, 1)
    if view != "front": w = w * np.where(sel("foot"), 0, 1)
    w = w * np.where(sel("glove") & (view in ("front", "back")), .3, 1)
    return w


fam_t = project(FAMILY, masks, {"skin": (4, 12), "leather": (6, 16), "leg": (6, 16), "claw": (3, 10), "roll": (5, 12)}, tweak, soft)

# ---- Cabeza: el límite entre el verde y el claro lo marca la boca del modelo.
lipz = zz(curve(body.LIP, np.clip(col, 318, 496))); below = np.clip((lipz - Z) / 1.2 + .5, 0, 1)
cheek = np.interp(col, [320, 450, 470, 486, 498, 506, 508], [203, 184, 172, 169, 172, 182, 199]); jaw_low = np.interp(col, [320, 470, 490, 503, 509], [240, 240, 226, 208, 196])
jaw = sel("head") * np.clip((row - cheek) / 1.2, 0, 1) * np.clip((jaw_low + 26 - row) / 6, 0, 1) * np.clip((508 - col) / 2, 0, 1); neck = sel("head") * np.clip((row - 212) / 6, 0, 1) * np.clip((np.interp(row, [212, 235, 280], [500, 486, 474]) - col) / 6, 0, 1)
pale_head = np.clip(np.maximum(jaw, neck), 0, 1)
edge = np.abs(row - cheek) + 99 * (col > 507); known[sel("head")] *= np.clip((np.abs(Z - lipz)[sel("head")] - 5) / 5, 0, 1)
is_pale = (color[:, 0] > color[:, 1] * .98); known[sel("head") & ((is_pale) != (pale_head > .5))] = 0
eye_d = np.linalg.norm(np.stack([ax, Y, Z], 1) - body.EYE, axis=1); known[sel("head")] *= np.clip((eye_d[sel("head")] - 20) / 6, 0, 1)
# ---- Cola: panza clara; el resto, verde.
i_t, t_up, t_sd, t_t = tail_at(pos); t_up, t_sd = t_up[i_t], t_sd[i_t]; rel = pos - TAIL_C[i_t, :3]; ang = np.abs(np.arctan2((rel * t_sd).sum(1), (rel * t_up).sum(1)))
belly_t = sel("tail") * np.clip((ang - 1.98) / .08, 0, 1); known[sel("tail") & (is_pale != (belly_t > .5))] = 0
# ---- Brazos y panza
E, W = np.array(ELBOW), np.array(WRIST); t_a = ((np.stack([ax, Y, Z], 1) - E) @ (W - E)) / ((W - E) @ (W - E)); axis = E + (W - E) * t_a[:, None]
inner = np.clip((-(ax - axis[:, 0]) * .8 - (Y - axis[:, 1]) * .6 - 11) / 3, 0, 1) * sel("arm") * np.clip((1.05 - t_a) * 10, 0, 1); known[sel("arm") & (is_pale != (inner > .5))] = 0
front_b = sel("belly") * np.clip((-Y - 30) / 8, 0, 1) * np.clip((60 + (row - 400) * .06 - ax) / 3, 0, 1); known[sel("belly") & (is_pale != (front_b > .5))] = 0

fill(BASE, FAMILY, {"poncho": .16, "strip": .2, "kerchief": .14, "ktip": .2, "knot": .14, "brim": .16, "holster": .12, "belt_low": .1, "head": .08, "arm": .08, "tail": .1})
free = 1 - known
for mask in (pale_head, belly_t, inner, front_b): over(mask * free, PALE)
rgb *= (1 + .10 * noise(q, (18, 18, 30), 71) * free)[:, None]
shade = np.clip((row - 215) / 20, 0, 1) * neck * free; over(shade, (150, 136, 92), .35)

# ---- Piel: manchas, escamas y luz.
skin = sel("head", "arm", "tail", "foot", "belly") * (1 - np.maximum.reduce([pale_head, belly_t, inner, front_b]))
over(skin * np.clip(noise(q, (22, 22, 22), 31) * 1.8 - .35, 0, 1), (70, 94, 46), .40); over(skin * free * np.clip(noise(q, (15, 15, 15), 37) * 1.8 - .5, 0, 1), (150, 176, 92), .35)
over(skin * free * line(cells(pos, 8.5, 4.0), .7) * np.clip(noise(q, (22, 22, 22), 23) * 2.4 - .3, 0, 1), INK, .40)
over(sel("tail") * np.clip((.55 - ang) / .3, 0, 1) * (1 - belly_t), (84, 108, 52), .35)
over(sel("tail") * line(np.abs(ang - 1.98) * TAIL_C[i_t, 3], 1.5), INK, .8)
over(sel("head") * line(np.abs(row - cheek) * .8, 1.4) * (col > 452) * (col < 506) * (row < 205), INK, .9)
over(sel("head") * line(np.abs(col - 507), 1.2) * (row > 186) * (row < 214), INK, .8)
hd = sel("head") * (1 - pale_head); over(hd * np.clip((158 - row) / 14, 0, 1) * np.clip((col - 420) / 20, 0, 1), (66, 86, 46), .55)      # sombra del ala del sombrero
# Cicatrices bien marcadas en el lado izquierdo del hocico.
for k_, s_ in enumerate(body.SCARS):
    sp = spline([(0, c - CX, zz(r)) for c, r in s_], 10); d = cKDTree(sp[:, 1:]).query(np.stack([Y, Z], 1))[0]; here = sel("head") * (X > 4)
    over(here * line(d, 4.4), (86, 44, 36), .95); over(here * line(d, 2.7), (201, 160, 138)); over(here * line(d, .9), (224, 188, 166), .8)
for a_, b_ in (((464, 180), (480, 214)), ((484, 184), (458, 208))):
    sp = np.linspace(a_, b_, 20); d = cKDTree(sp).query(np.stack([col, row], 1))[0]; here = sel("head") * (X > 30); over(here * line(d, 2.6), (110, 58, 46), .9); over(here * line(d, 1.2), (201, 160, 138))
# Boca y fosas.
mouth = np.clip((1.35 - np.abs(Z - lipz)) * 2, 0, 1) * (col < 488); over(sel("head") * mouth, (50, 16, 18))
over(sel("head") * line(np.abs(Z - lipz) - 1.2, 1.5) * (col < 496), INK, .95); over(sel("head") * line(ell(m_, P(17, 342, 177.5), (3.4, 5.2, 3.6)), 1.6), INK, .95)
over(sel("gum") * np.clip((lipz - Z) / 3, 0, 1), (110, 40, 44), .8)
over(sel("head") * np.clip((22 - eye_d) / 5, 0, 1), (44, 52, 34), .75)

# ---- Sombrero, cueros y telas.
# El costado que tapa el brazo: ahí la campera sigue por abajo (si no, al apuntar se ve piel).
side_ = sel("belly") * (1 - front_b) * np.clip((ax - 62) / 2, 0, 1); over(side_ * np.clip((458 - row) / 1.5, 0, 1), LEATHER["jacket"]); over(side_ * line(np.abs(row - 456), 2.2), INK, .9)
leather = sel("crown", "brim", "band", "jacket", "pants", "boot", "glove", "belt_up", "belt_low", "holster", "astrap", "tstraps", "cuff")
gr = noise(q, (7, 7, 44), 8); over(leather * free * np.clip(gr * 3 - 1.7, 0, 1), INK, .5); over(leather * free * np.clip(-gr * 3 - 1.6, 0, 1), (168, 124, 88), .22)
over(leather * free * np.clip(noise(q, (20, 20, 20), 44) * 2 - .9, 0, 1), (160, 112, 76), .30)                                     # cuero gastado
lin = quv[:, 1] > 5; u_b = np.where(lin, quv[:, 0], quv[:, 0]); br = sel("brim"); th = np.arctan2(X, -(Y - (478 - CX)))
over(br * (nor[:, 2] < -.1), (64, 41, 31), .85); over(br * (nor[:, 2] < -.1) * np.clip(np.sin(th * 70 + 2 * noise(q, 30, 3)) * 2 - 1.1, 0, 1), INK, .5)
over(br * line((1 - np.clip(u_b, 0, 1)) * 60, 5) * (nor[:, 2] > 0), (150, 104, 72), .7); over(br * line(np.abs((1 - np.clip(u_b, 0, 1)) * 60 - 6), 1.0) * (nor[:, 2] > 0), INK, .7)
over(br * line(u_b * 60, 4) * (nor[:, 2] > 0), INK, .7)
for k_ in ("belt_up", "belt_low", "astrap", "tstraps", "band"):                                                                    # canto y costura de las correas
    s = sel(k_) & (np.abs(quv[:, 1]) <= 1.01); over(s * line((1 - np.abs(quv[:, 1])) * 12, 1.6), INK, .75); over(s * line(np.abs(np.abs(quv[:, 1]) - .70) * 12, .7) * ((quv[:, 0] / 7) % 1 < .6), (170, 126, 86), .6)
over(sel("holster") * (nor[:, 2] > .4) * (row < 560), (24, 15, 12), .9)
chap = garb.chap_edge(ax, row, Y > np.interp(row, [500, 700, 800], [505, 505, 520]) - CX); back_l = Y > np.interp(row, [500, 700, 800], [505, 505, 520]) - CX
chap = np.where(back_l, np.minimum(chap, (np.hypot((ax - 82) / 27, (row - 756) / 58) - 1) * 14), chap); tr = sel("pants") * np.clip(.5 - chap / 1.5, 0, 1)
over(tr * free, (60, 54, 40)); over(tr * free * np.clip(noise(q, (9, 9, 50), 12) * 3 - 1.4, 0, 1), INK, .6); over(sel("pants") * line(np.abs(chap), 1.6), INK, .9); over(sel("pants") * line(np.abs(chap - 5.5), .7) * ((row / 7) % 1 < .6), (176, 130, 88), .5)
pt = np.maximum(np.abs(ax - 88 + .1 * (row - 715)) - 21, np.abs(row - 716) - 25); pt = np.where(~back_l, pt, 99); per = np.where(np.abs(row - 716) > 23, X, row)
over(sel("pants") * free * np.clip(-pt, 0, 1), (146, 98, 64), .55); over(sel("pants") * line(np.abs(pt), 1.3), INK, .85); over(sel("pants") * line(np.abs(pt) - 3, 1.0) * ((per / 7.5) % 1 < .22), INK, .85)

# ---- Pañuelo
ks = sel("kerchief", "knot", "ktip"); st = noise(q, (10, 10, 40), 15); over(ks * np.clip(st * 3 - 1.5, 0, 1), (30, 50, 40), .7); over(ks * np.clip(-st * 3 - 1.4, 0, 1), (104, 142, 108), .4)
over(sel("kerchief") * (quv[:, 1] > 5), (36, 56, 44)); kv = quv[:, 0]; over(sel("kerchief") * line(np.minimum(kv, 1 - kv) * 70, 2.2), INK, .7)
over(sel("kerchief") * np.clip(1 - np.abs(((kv * 4.0 + .08 * np.sin(3 * th)) % 1) - .75) * 5, 0, 1) * np.clip(4 * (1 - kv), 0, 1), (32, 52, 41), .75)
over(sel("ktip") * line(np.minimum(np.minimum(kv, 1 - kv) * 80, (.5 - np.abs(quv[:, 1] - .5)) * 60), 1.4), INK, .6)

# ---- Poncho: franjas paralelas al ruedo, trama y desgaste.
po = sel("poncho", "strip"); dist = quv[:, 1]; an = quv[:, 0]; CREAM = (212, 184, 160)
wob = 1.4 * noise(q, (30, 30, 30), 51); dd = dist + wob
lng = np.where(sel("poncho"), 1.0, .55)
for c_, w_, al_ in ((17, 4.6, .92), (29, 1.9, .85), (82, 1.7, .55), (88, 1.1, .5)): over(po * np.clip((w_ - np.abs(dd - c_)) * 1.2 + .5, 0, 1), CREAM, al_ * 1.0)
cross = np.where(sel("poncho"), an * 8 / np.pi, an / 26); cr = np.abs((cross + .13) % 1 - .5); over(po * np.clip((.06 - cr) * 60, 0, 1) * np.clip((dist - 30) / 10, 0, 1) * np.clip(noise(q, (40, 40, 40), 53) * 2 + .4, 0, 1), CREAM, .42)
over(po * np.clip((.03 - np.abs(cr - .12)) * 60, 0, 1) * np.clip(noise(q, (40, 40, 40), 57) * 2, 0, 1), (88, 30, 38), .55)
over(po * np.clip(noise(q, (9, 9, 46), 16) * 3 - 1.5, 0, 1), (70, 22, 30), .6); over(po * np.clip(noise(q, (24, 24, 24), 58) * 2.4 - 1.2, 0, 1), (170, 92, 90), .45)
over(po * line(dist, 1.8), INK, .6); over(sel("fringe") * np.clip(quv[:, 1] * 1.5 - .3, 0, 1), (206, 160, 142), .8); over(sel("fringe") * line(np.abs(nor[:, 1] * 3) + 1, 1.2), INK, .3)
rgb[sel("strip")] *= .86

# ---- Metal, dientes, garras, vidrio.
me = sel("metal", "spur", "tracker", "monocle", "cyber", "shells"); over(me * np.clip(noise(q, (9, 9, 9), 61) * 2 - .7, 0, 1), (84, 84, 80), .5); over(me * np.clip((nor[:, 2] - .35) * 2, 0, 1), (206, 208, 200), .4); over(me * np.clip((-nor[:, 2] - .2) * 2, 0, 1), (58, 56, 54), .6)
scr = sel("tracker") & (quv[:, 0] > .5); over(scr, (40, 45, 46)); over(scr * np.clip(1 - np.abs(((Y - Z * .55) / 26) % 1 - .5) * 5, 0, 1), (88, 100, 100), .7); over(scr * line(np.abs(np.hypot(Y - (531 - CX), (row - 486)) - 9), .8), (125, 255, 154), .75); over(scr * line(np.abs(np.hypot(Y - (531 - CX), (row - 486)) - 3), 1.2), (125, 255, 154), .75)
bone(sel("tooth_up", "tooth_low"), (160, 134, 92), (238, 228, 200), (250, 244, 224)); bone(sel("claw_hand"), (66, 72, 48), (118, 116, 92), (164, 158, 130)); bone(sel("claw_foot"), (72, 72, 58), (128, 126, 112), (186, 182, 164))
over(sel("crest") * np.clip(1 - quv[:, 1] * 1.6, 0, 1), (66, 88, 44), .8); over(sel("crest") * np.clip(quv[:, 1] * 1.6 - .8, 0, 1), (150, 168, 96), .6); over(sel("crest") * line(quv[:, 1] * 18, 2.0), INK, .8)
over(sel("cords") * np.clip(np.sin(quv[:, 0] * 1.3 + quv[:, 1] * 6.28) * 2 - .6, 0, 1), (74, 50, 34), .8)
wn = sel("glove") * np.clip(-np.maximum(np.abs(Y - (503 - CX) + .10 * (row - 552)) - 13.5, np.abs(row - 553) - 10.5) / 1.2, 0, 1) * (ax > WRIST[0] + 6); over(wn, OLIVE); over(wn * line(cells(pos, 9, 9.0), .8), INK, .5)
say("detalle")
crease({"head": (.10, .20), "arm": (.09, .18), "foot": (.09, .18), "tail": (.07, .15), "belly": (.07, .15), "jacket": (.08, .16), "cuff": (.09, .18), "pants": (.075, .15), "boot": (.08, .16), "crown": (.07, .15), "glove": (.10, .2)},
       {"head": .2, "arm": .2, "tail": .24, "belly": .16}, sel("head") & (np.abs(Z - lipz) < 2))

# ---- Ojos y vidrios que brillan.
s = sel("eye"); g = np.hypot(X + body.EYE[0] - 5 * -1, Z - body.EYE[2]); over(s, (150, 146, 60)); over(s * line(np.abs(X + 41), 1.6), (12, 14, 8))
s = sel("lens"); r_ = np.hypot(quv[:, 0], quv[:, 1]); cr_ = np.minimum(np.abs(quv[:, 0]), np.abs(quv[:, 1])); over(s, (74, 150, 108)); over(s * np.clip((r_ - .55) * 2.4, 0, 1), (36, 84, 62)); over(s * np.clip((.35 - r_) * 2, 0, 1), (125, 255, 154), .6)
over(s * np.clip((.075 - cr_) * 26, 0, 1) * (r_ < .72), (228, 255, 226)); over(s * line(np.abs(r_ - .5) * 13, .7), (200, 255, 210), .8); over(s * np.clip((.16 - np.hypot(quv[:, 0] + .45, quv[:, 1] - .5)) * 14, 0, 1), (240, 255, 240), .9)
s = sel("cybereye"); X_ = unit(np.cross([0, 0, 1.0], body.EYE_N)); Y_ = np.cross(body.EYE_N, X_); rr = pos - body.EYE; eu, ev = rr @ X_, rr @ Y_; er = np.hypot(eu, ev); front_e = rr @ body.EYE_N > 0
over(s, (14, 26, 14)); over(s * front_e * np.clip((7.4 - er) / 1.5, 0, 1), (150, 210, 40)); over(s * front_e * np.clip((4.6 - er) / 2, 0, 1), (222, 255, 96)); over(s * front_e * np.clip((1.5 * np.clip(1 - (ev / 7) ** 2, 0, 1) - np.abs(eu)) * 2 + .3, 0, 1) * (np.abs(ev) < 6.5), (10, 20, 8))
s = sel("bolas"); hi = np.clip(nor @ unit([-.4, -.6, .7]), 0, 1); over(s, (64, 150, 100)); over(s * np.clip(hi * 1.4 - .3, 0, 1), (125, 255, 154), .8); over(s * np.clip((hi - .93) * 16, 0, 1), (236, 255, 238)); over(s * np.clip(.35 - hi, 0, 1) * 2, (30, 84, 58), .8)
grade({"jacket": (.92, .45), "pants": (.92, .1), "boot": (.92, .4), "crown": (.95, .4), "cuff": (.9, .5), "glove": (.92, .4), "foot": (.80, 0), "crest": (.86, 0), "head": (.95, .0), "arm": (.88, 0), "tail": (.95, 0), "belly": (.95, 0)})
warm(sel("cybereye", "lens", "bolas"))
save()
