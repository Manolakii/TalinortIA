"""Pinta a Agucci: python paint.py <modelo.npz> <dibujos alineados> <salida.png> [tamaño]"""
from base import *
import sys, os
from pincel import *
import pincel, body, garb

NAVY, DARK, OLIVE, CREAM, SKIN, WRAP, BROWN, PLATE = (61, 64, 94), (66, 65, 55), (90, 84, 63), (170, 152, 122), (214, 168, 143), (170, 148, 122), (100, 71, 52), (106, 99, 78)
# Los dibujos son muy oscuros y llenos de tinta: se proyectan solo donde aportan; las telas y las vendas se pintan sobre el modelo.
FAMILY = {"loin": "cream", "greave": "plate", "kneepad": "plate"}
BASE = {"head": SKIN, "eyes": (226, 218, 206), "mask": (58, 57, 50), "hood": DARK, "collar": (58, 57, 50), "cowl": NAVY, "cape": NAVY, "tunic": OLIVE, "sash": CREAM, "trousers": OLIVE, "loin": CREAM, "skirt": OLIVE, "arm": WRAP, "bracer": (82, 78, 64), "backhand": (78, 74, 62), "pad": (80, 76, 61),
        "calf": (112, 104, 86), "greave": PLATE, "boot": (76, 73, 60), "kneepad": PLATE, "anklet": PLATE, "knee_straps": NAVY, "straps": NAVY, "belts": NAVY, "thigh": NAVY, "buckles": (164, 160, 148), "pouches": BROWN, "kunai": (150, 150, 148)}


def masks(im, hsv, back):
    h, s, v = hsv[..., 0] * 360, hsv[..., 1], hsv[..., 2]
    navy = (h > 215) & (h < 265) & (s > .20) & (v > .14); warm_ = (h > 8) & (h < 80) & (s > .08) & (v > .12); skin = (h < 32) & (s > .16) & (v > .42); light = (h > 8) & (h < 50) & (v > .34) & (s > .10)
    return {"dark": clean(warm_ & ~skin & ~navy, back, 6, 2.5, 6), "plate": clean(warm_ | navy, back, 6, 2.5, 6), "cream": clean(light, back, 6, 2, 6), "wrap": clean(light | skin, back, 7, 2, 6), "cape": clean(navy | ((v > .12) & (s > .06)), back, 7, 2, 6), "mask": clean((v > .11) & (v < .42), back, 7, 2, 6), "skin": clean(skin | light, back, 5, 1, 3)}


soft = soft_normals({"tunic": 18, "trousers": 18, "hood": 14, "arm": 14, "boot": 12, "calf": 12, "greave": 12, "cape": 10, "cowl": 10})


def tweak(view, w):
    if view in ("left", "right"): w = w * np.where(sel("arm", "bracer", "backhand", "cape", "loin", "head", "pad"), 0, 1) * np.where(sel("trousers") & (row < 640), 0, 1) * np.where(sel("boot"), .5, 1)     # de costado los brazos cuelgan distinto
    if view == "back": w = w * np.where(sel("cape", "cowl"), quv[:, 1] < 5, 1)
    if view == "front": w = w * np.where(sel("cape"), 0, 1) * np.where(sel("cowl") & (quv[:, 1] > 5), 0, 1)
    return w


project(FAMILY, masks, {"dark": (4, 10), "plate": (2, 6), "cream": (3, 8), "wrap": (3, 8), "cape": (4, 10), "mask": (3, 8), "skin": (1, 4)}, tweak, soft)
# Lo que cae debajo de las correas o se confunde con ellas lo completa el modelo.
lum = color @ LUM; 
E1, W1 = np.array(ELBOW), np.array(WRIST); t1, t2 = body.arm_axis([ax, Y, Z]); L1, L2 = t1 * 139.3, t2 * 123.1
fill(BASE, FAMILY, {"cape": .16, "cowl": .14, "collar": .12, "pad": .14, "skirt": .14, "loin": .10, "greave": .10})
free = 1 - known

# ---- Capucha: ribete azul, adentro negro azulado.
e_h = Y - garb.hood_edge(row); hd = sel("hood"); inside = hd * np.clip(2 * (garb.hood_vol(q, -3.2) < 0), 0, 1); trim = hd * (1 - inside) * np.clip((11.5 - e_h) / 1.2, 0, 1)
over(trim, NAVY); over(trim * np.clip(noise(q, (12, 12, 20), 5) * 2 - .4, 0, 1), (84, 88, 128), .6); over(hd * (1 - inside) * line(np.abs(e_h - 12.2), 1.7), INK, .95); over(hd * line(np.abs(e_h - 1), 1.5), INK, .8); over(inside, (30, 28, 34), .92)
over(sel("head") * np.clip((np.maximum(142 - row, (np.abs(X) - 31) * 1.0)) / 7, 0, 1), (34, 26, 28), .85)                 # sombra que tira la capucha
# ---- Cara
over(sel("head") * free, SKIN); el = np.hypot((ax - EYE[0]) / 12.5, (Z - EYE[2]) / 7.5); face = sel("head") * (Y < EYE[1] + 12)
over(face * np.clip(1.5 - el, 0, 1), (150, 98, 84), .8); br = np.abs((row - 155) - .36 * (15 - ax) - .012 * (ax - 16) ** 2); over(face * line(br - 1.4, 1.4) * (ax > 5) * (ax < 30), (32, 20, 18))
over(face * line(np.abs(ax - 4 - .1 * (row - 150)), .7) * (row > 143) * (row < 156), (140, 90, 76), .8); over(face * np.clip((row - 166 - .2 * np.abs(ax - 17)) / 5, 0, 1), (166, 116, 98), .45)
ey = sel("eyes"); r_e = np.hypot(ax - EYE[0] + 1.0, Z - EYE[2] - .2); fr_e = Y < EYE[1]; over(ey, (228, 220, 208)); over(ey * np.clip((Z - EYE[2] - 1.2) / 2, 0, 1), (120, 100, 96), .6); over(ey * fr_e * line(r_e, 3.5), (34, 20, 16)); over(ey * fr_e * line(r_e, 2.6), (92, 56, 34)); over(ey * fr_e * line(r_e, 1.4), (12, 8, 8)); over(ey * fr_e * line(np.hypot(X - np.sign(X) * EYE[0] + 1.6 * 1, Z - EYE[2] - 1.6), 1.0), (255, 250, 240))
u_, w_ = ax - EYE[0], Z - EYE[2]; slit = np.abs(w_ + .5 - .10 * u_) - 3.5 * np.sqrt(np.clip(1 - (u_ / 9.2) ** 2, 0, 1)); over(face * line(np.abs(slit), 1.5) * (np.abs(u_) < 10.5), (30, 16, 16), .95)

# ---- Pañuelo y capa
cl = sel("cape", "cowl"); lin = cl * (quv[:, 1] > 5); st = noise(q, (9, 9, 70), 12)
over(sel("cape") * lin, (38, 38, 58), .95); over(sel("cape") * lin * np.clip(st * 3 - 1.2, 0, 1), INK, .6); over(sel("cowl") * lin, (36, 37, 58), .9)
cu, cv = quv[:, 0], quv[:, 1] % 10; cr = garb.CAPE_TOP + cv * 640; edge_c = garb.cape_mask(garb.CAPE_RAGS, [], 676.0)(cu, cv); hole = np.min([(np.hypot((cu - c - .0004 * (cr - r)) / a, (cr - r) / b) - 1) * a * 420 for c, r, a, b in garb.CAPE_HOLES], 0)
out_c = sel("cape") * (1 - lin); over(out_c * np.clip(st * 3 - 1.4, 0, 1), (32, 32, 52), .6); over(out_c * np.clip(-st * 3 - 1.5, 0, 1), (88, 92, 132), .4); ol = noise(q, (34, 34, 110), 21); over(out_c * np.clip(ol * 2.2 - .5, 0, 1), (78, 77, 70), .55)
over(sel("cape") * np.clip((74 - edge_c) / 60, 0, 1) * np.clip(.55 + noise(q, (16, 16, 50), 22) * 1.6, 0, 1), (84, 82, 72), .8); ph = cu * 6.0 * 2 * np.pi + 1.5 * np.sin(cu * 9 + .6) + .55 * np.sin(cr / 95 + cu * 5); wd = np.pi * 180 / 38.0                        # valle y lomo de cada pliegue
val = np.abs((ph + np.pi / 2 + np.pi) % (2 * np.pi) - np.pi) * 14; rid = np.abs((ph - np.pi / 2 + np.pi) % (2 * np.pi) - np.pi) * 14; brk = noise(q, (40, 40, 90), 25)
over(out_c * np.clip((15 - val) / 12, 0, 1), (34, 34, 50), .75); over(out_c * line(val, 1.4 + 1.8 * brk) * (cr > 300), INK, .9); over(out_c * np.clip((12 - np.abs(rid - 4)) / 8, 0, 1) * np.clip(.7 + brk, 0, 1), (92, 96, 134), .5)
over(sel("cape") * line(np.minimum(edge_c, hole * 1.4), 2.6), INK, .75)
kv = quv[:, 0]; co = sel("cowl") * (1 - lin); over(co * np.clip(st * 3 - 1.5, 0, 1), (36, 38, 60), .6); over(co * np.clip(-st * 3 - 1.4, 0, 1), (88, 92, 132), .4); over(co * line((1 - kv) * 90, 2.2), INK, .8); over(co * np.clip((.24 - kv) / .1, 0, 1), DARK, .75)
co = sel("collar"); over(co * np.clip(st * 3 - 1.4, 0, 1), INK, .5); over(co * np.clip(-st * 3 - 1.3, 0, 1), (104, 102, 86), .4); over(co * (np.abs(kv - .60) < .09), NAVY, .85); over(co * line(np.abs(np.abs(kv - .60) - .09) * 60, 1.0), INK, .8); over(co * line((.5 - np.abs(kv - .5)) * 60, 1.8), INK, .8); over(co * (quv[:, 1] > 5), (30, 28, 34), .9)

# ---- Trazos: rayado de tinta a lo largo de la tela, manchas gastadas y pinceladas claras.
def strokes(who, dark=.5, light=(150, 142, 116), size=(6, 6, 34), seed=8, amt=1.7, la=.25):
    n = noise(q, size, seed); up_ = 1 - np.clip(nor[:, 2] * 1.6 - .5, 0, 1); over(who * np.clip(n * 3 - amt, 0, 1) * up_, INK, dark); over(who * np.clip(-n * 3 - amt, 0, 1), light, la); over(who * np.clip(noise(q, (24, 24, 24), seed + 36) * 2 - .8, 0, 1), light, la * .8)


strokes(hd * (1 - inside) * (1 - trim), .5, (108, 106, 90), (7, 7, 40), 3); strokes(sel("mask"), .45, (96, 95, 84), (6, 6, 20), 4, 1.8); strokes(sel("tunic"), .55, (134, 126, 96), (6, 6, 36), 5); strokes(sel("trousers"), .5, (134, 126, 96), (7, 7, 30), 6); strokes(sel("boot"), .5, (118, 114, 94), (9, 9, 9), 7, 1.8)
strokes(sel("sash"), .35, (206, 190, 158), (30, 30, 4), 9, 1.8)
over(sel("sash") * line(np.abs(((row + .06 * X + 2.5 * np.sin(X / 19 + 1) + 2 * noise(q, (26, 26, 26), 4) - 383) / 11.0) % 1 - .0) * 11, 1.0), INK, .75)
for sg_, k_ in ((1, 1.0), (-1, .8)): e = (row - 262) * .62 - (X * sg_ + 44); over(sel("tunic") * line(np.abs(e), 1.5) * (Y < -20) * (row < 382), INK, .85 * k_); over(sel("tunic") * line(np.abs(e - 7), 1.0) * (Y < -20) * (row < 382), (132, 124, 96), .5)
bd = np.minimum(np.abs(row - np.interp(ax, [0, 4, 9, 16, 26, 36, 46], [166, 167.5, 172.5, 176, 174, 168, 164]) - 5), 9); over(sel("mask") * line(bd, 1.0), INK, .8); over(sel("mask") * line(ax, .9) * (row > 186), INK, .55)


def wrap_lines(who, t, size, seed, slant):
    """El canto de cada vuelta de venda, con las mismas cuentas que la escultura."""
    k = (t + slant * (ax * .6 + Y * .8) + 2.2 * noise([ax, Y, Z], (26, 26, 26), seed)) / size; f_ = k - np.floor(k); over(who * np.clip((f_ - .45) * 1.6, 0, 1), (212, 194, 166), .35); over(who * line(np.minimum(f_, 1 - f_) * size, 1.15), INK, .85)


# ---- Vendas y piel de los brazos
ar = sel("arm"); skin_a = ar * np.maximum(np.clip((L1 - 92 - 5 * noise([ax, Y, Z], 14, 4)) / 2, 0, 1) * np.clip((-L2 - 4) / 2, 0, 1), np.clip((row - 556 - 2 * noise([ax, Y, Z], 9, 8)) / 1.5, 0, 1)); over(skin_a * free, SKIN); over(skin_a * known * np.clip((color[:, 0] - color[:, 2] * 1.25) < 0, 0, 1), SKIN, .8)
over((ar - skin_a) * free * np.clip(noise(q, (12, 12, 12), 6) * 2 - .5, 0, 1), (120, 100, 84), .5); nv = (ar - skin_a) * ((np.abs(L2 - 30) < 8) | (np.abs(L2 - 86) < 6)) * (L2 > 0) * (nor[:, 0] * np.sign(X) < .35); over(nv, NAVY, .85)
wup, wlo, whd = (ar - skin_a) * (L2 < -4), (ar - skin_a) * (L2 >= -4) * (row < 509), (ar - skin_a) * (row >= 509); wrap_lines(wup, L1, 12.5, 2, .25); wrap_lines(wlo, L2, 11.5, 6, -.3); wrap_lines(whd, row, 10.5, 9, .5)
wrap_lines(sel("calf") * (row > 775), row, 13.0, 11, .35)
over(skin_a * np.clip(noise(q, (8, 8, 26), 14) * 3 - 1.9, 0, 1), (150, 92, 78), .5); over(ar * np.clip((26 - L1) / 6, 0, 1), INK, .6)
for tip in [f[-1][0] for f in HAND["fingers"]] + [THUMB[-1][0]]: d = np.linalg.norm(np.stack([ax, Y, Z], 1) - (tip + np.array([3.5, 0, -1.5])), axis=1); over(ar * line(d, 4.2) * (nor[:, 0] * np.sign(X) > .2), (232, 200, 180), .8)
# ---- Cueros
for k_ in ("bracer", "backhand", "greave"):
    s = sel(k_); over(s * np.clip(noise(q, (7, 7, 36), 8) * 3 - 1.8, 0, 1), INK, .5); over(s * free * np.clip(noise(q, (20, 20, 20), 44) * 2 - .9, 0, 1), (140, 130, 104), .35)
aa, rr = garb.leg_frame(m_); aa = np.abs(aa); top = 741 + 10 * np.clip(aa / .9, 0, 1) ** 2 + 8 * np.clip((aa - 1.0) / .5, 0, 1); bot = 875 - 15 * np.clip(1 - np.abs(aa - .62) / .62, 0, 1) - 4 * (aa > 1.2); ed = np.minimum(np.minimum(rr - top, bot - rr), (1.62 - aa) * 30)
g_ = sel("greave"); over(g_ * np.clip((8.6 - ed) / 1.0, 0, 1), (72, 75, 108)); over(g_ * line(np.abs(ed - 9.4), 1.6), INK, .95); over(g_ * line(np.abs(aa) * 36, 1.6) * (ed > 10), (176, 168, 138), .7)
for a_, b_ in (((74, 800), (96, 768)), ((86, 846), (98, 824)), ((66, 772), (78, 760))): sp = np.linspace(a_, b_, 20); d = cKDTree(sp).query(np.stack([ax, row], 1))[0]; over(g_ * line(d, 1.3) * (nor[:, 1] < 0), INK, .7)
T_ = unit(W1 - E1); U_ = unit(np.array([1.0, .10, 0]) - T_ * (T_ @ np.array([1.0, .10, 0]))); V2 = np.cross(T_, U_); rp = np.stack([ax, Y, Z], 1) - (E1 + (W1 - E1) * t2[:, None]); an = np.abs(np.arctan2(rp @ V2, rp @ U_)); eb = np.minimum(np.minimum(L2 - (-6 + 9 * np.clip(an / 1.2, 0, 1) ** 2), 109 + 4 * np.cos(an) - L2), (1.36 - an) * 26)
b_ = sel("bracer"); over(b_ * line(np.abs(eb - 7.0), 1.5), INK, .95); over(b_ * np.clip((6.2 - eb) / 1, 0, 1), (112, 106, 86), .5); over(b_ * line(an * 24, 1.4) * (eb > 8), INK, .55); over(b_ * (np.abs(L2 - 18) < 7) * (eb > 8), NAVY, .7)
bh = sel("backhand"); c_ = np.interp(row, [505, 548], [517, 494]) - CX; w2 = np.interp(row, [505, 520, 548], [15, 17, 26]); e2 = np.minimum(np.minimum(row - 506, 545 + .10 * (Y - c_) - row), w2 - np.abs(Y - c_)); over(bh * line(np.abs(e2 - 4.8), 1.2), INK, .9)
for k_ in ("kneepad", "anklet"):
    s = sel(k_); over(s * (quv[:, 0] < .5), (74, 77, 110)); over(s * line(np.abs(quv[:, 1] - .82) * 24, 1.3), INK, .9); over(s * (quv[:, 0] > .5) * np.clip((nor[:, 2] - .15) * 2, 0, 1), (182, 172, 144), .6); over(s * (quv[:, 0] > .5) * np.clip((-nor[:, 2] - .05) * 2, 0, 1), (62, 56, 44), .6)
p_ = sel("pad"); lay = np.floor(quv[:, 1]).astype(int); hh = quv[:, 0]; over(p_ * (quv[:, 1] > 5), INK, .75); over(p_ * line((1 - hh) * 40, 2.4), INK, .8); over(p_ * np.clip(1 - hh * 3, 0, 1), INK, .55); over(p_ * np.clip(noise(q, (5, 5, 20), 31) * 3 - 1.3, 0, 1), INK, .5); over(p_ * np.clip(hh * 2 - 1.1, 0, 1) * (hh < .92), (134, 126, 100), .5); over(p_ * (lay >= 2) * (quv[:, 1] < 5), (112, 104, 82), .35)
# ---- Correas: canto, costura y desgaste.
for k_ in ("straps", "belts", "thigh", "knee_straps"):
    s = sel(k_) & (np.abs(quv[:, 1]) <= 1.01); over(s * line((1 - np.abs(quv[:, 1])) * 10, 1.5), INK, .8); over(s * line(np.abs(np.abs(quv[:, 1]) - .66) * 10, .6), (100, 106, 150), .7); over(s * np.clip(noise(q, (12, 12, 12), 33) * 2.2 - .8, 0, 1), (40, 42, 66), .6); over(s * (np.abs(quv[:, 1]) < .5) * line(np.abs((quv[:, 0] / 17) % 1 - .5) * 17, 1.3) * line(np.abs(quv[:, 1]) * 10, 1.3), INK, .8)
po = sel("pouches"); over(po * np.clip(noise(q, (6, 6, 24), 9) * 3 - 1.6, 0, 1), INK, .5); over(po * np.clip(noise(q, (18, 18, 18), 45) * 2 - .8, 0, 1), (146, 106, 76), .45); over(po * (quv[:, 0] > .5), (176, 160, 120)); over(po * np.clip((nor[:, 2] - .5) * 2, 0, 1), (148, 110, 80), .5)
bu = sel("buckles"); over(bu * np.clip((-nor[:, 2] - .2) * 2, 0, 1), (78, 76, 78), .6); over(bu * np.clip((nor[:, 2] - .3) * 2, 0, 1), (214, 210, 196), .5)
ku = sel("kunai"); kd = quv[:, 0]; over(ku * (np.abs(kd - 1) < .5), (52, 44, 40)); over(ku * (np.abs(kd - 1) < .5) * np.clip(np.sin(row * 1.26 + 2 * np.arctan2(nor[:, 1], nor[:, 0])) * 2 - .6, 0, 1), (148, 132, 104), .7); over(ku * (kd > 1.5), (92, 68, 50)); over(ku * (kd > 1.5) * np.clip(noise(q, (5, 5, 18), 9) * 3 - 1.4, 0, 1), INK, .5)
sk = sel("skirt"); over(sk * np.clip(st * 3 - 1.4, 0, 1), INK, .5); over(sk * (quv[:, 1] > 5), INK, .7); lo_ = sel("loin"); over(lo_ * np.clip(noise(q, (6, 6, 60), 41) * 3 - 1.3, 0, 1), (92, 76, 58), .6); over(lo_ * (quv[:, 1] < 0), INK, 0); over(lo_ * line(np.abs(X - 6), 1.6) * (row > 486), INK, .8)
# ---- Botas: suela, dedos, vendas cruzadas y talón.
A_ = np.array(ANKLE) * [1, 1, 0]; u, v, w = local([ax, Y, Z], A_, FOOT_SIDE, FOOT_DIR, np.array([0, 0, 1.0])); bo = sel("boot"); b1 = np.abs(v + .55 * u + 1.0 * (w - 20) - 30); b2 = np.abs(v - .7 * u + 1.1 * (w - 20) - 14); bb = np.minimum(b1, b2)
over(bo * np.clip((6.6 - bb) / 1, 0, 1) * (w > 9), (128, 116, 92), .9); over(bo * line(np.abs(bb - 7.0), 1.2) * (w > 9), INK, .9); over(bo * np.clip((8.6 - w) / 1, 0, 1), (44, 38, 34)); over(bo * line(np.abs(w - 8.8), 1.1), INK, .9); over(bo * line(np.abs(u + 1.5 - .02 * v), 1.6) * (v > 52), INK, .9)
hl = np.abs(v + 6 + .35 * (w - 10)); over(bo * line(hl, 1.1) * (w > 9) * (w < 52), INK, .85); over(bo * (row < 902) * line(np.abs(((row + .3 * v + 3 * noise([ax, Y, Z], 26, 3)) / 12) % 1 - .75) * 12, .9), INK, .7)
say("detalle")
crease({"hood": (.055, .13), "tunic": (.05, .12), "sash": (.09, .2), "trousers": (.05, .115), "arm": (.09, .18), "bracer": (.09, .18), "calf": (.09, .18), "greave": (.10, .2), "boot": (.08, .16), "mask": (.09, .19), "backhand": (.1, .2), "head": (.16, .32)}, {"arm": .3, "sash": .3, "calf": .3, "hood": .2, "tunic": .2, "greave": .25, "bracer": .25, "head": .1}, inside > .5)
grade({"hood": (.86, .5), "tunic": (.90, .4), "trousers": (.86, .3), "mask": (1.05, .7), "cape": (.92, .0), "cowl": (.88, .1), "boot": (1.12, .4), "calf": (1.05, .4), "greave": (1.05, .1), "sash": (1.0, .2), "loin": (1.0, .1), "arm": (1.0, .1)}, trim > .5)
# El material del juego aclara y satura: el azul marino se iba al violeta (que es de la sombra) y las telas, al beige.
nv = np.clip((rgb[:, 2] - rgb[:, 0]) / 14, 0, 1) * (1 - sel("eyes")); rgb *= 1 - nv[:, None] * np.array([.30, .20, .24], np.float32)
fb = sel("hood", "tunic", "trousers", "pad", "skirt", "mask", "collar") * (1 - nv); rgb *= 1 - fb[:, None] * np.array([.12, .05, .0], np.float32)
warm(sel("eyes"), 27)
save()
