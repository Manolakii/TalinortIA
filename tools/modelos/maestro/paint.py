"""Pinta al Maestro Uwey: python paint.py <modelo.npz> <dibujos alineados> <salida.png> [tamaño]
Los dibujos lo muestran con los brazos levantados y la ropa volando, así que acá no se proyectan: los colores salen de
ellos y las manchas, vivos y trazos de tinta se pintan siguiendo la forma."""
from base import *
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "comun"))
from pincel import *
import body, hard

CREAM, CREAM_L, CREAM_D, DIRT, RUSTY = (134, 121, 97), (164, 151, 124), (92, 80, 64), (84, 65, 50), (88, 54, 40)
GOLD, GOLD_L, GOLD_D = (120, 86, 36), (156, 116, 54), (74, 50, 24)
SKIN, SKIN_L, SKIN_D, FLESH = (52, 92, 88), (84, 128, 120), (28, 54, 56), (110, 84, 78)
HAIR, HAIR_L, HAIR_D = (132, 129, 124), (172, 170, 164), (74, 73, 74)
CLOTH, CLOTH_L, WRAP, DARK = (60, 53, 45), (84, 75, 64), (118, 96, 74), (36, 28, 25)
BASE = {"head": SKIN, "hand": SKIN, "foot": SKIN, "eyes": (236, 140, 52), "nails": (52, 48, 46), "toenails": (58, 66, 62), "tunic": (124, 112, 92), "coat": CREAM, "collar": CREAM, "sleeve": CREAM, "trousers": CLOTH, "sash": GOLD, "knot": GOLD, "tails": GOLD, "ribbon": GOLD, "panel": (126, 113, 91),
        "beard": HAIR_D, "beard_locks": HAIR, "brows": HAIR_L, "mane": HAIR_D, "hair_locks": HAIR}
fill(BASE, {}, {"coat": .09, "trousers": .12, "eyes": 0.0}); up = np.clip(nor[:, 2], -1, 1); an = around(X, Y); fa = np.abs(an)
n1, n2, n3 = noise(q, (15, 15, 15), 31), noise(q, (5, 5, 5), 33), noise(q, (40, 40, 40), 35)
sg = lambda a_, b_, u, v: cKDTree(np.linspace(a_, b_, 40)).query(np.stack([u, v], 1))[0]
gold = lambda m_: (over(m_, GOLD), over(m_ * np.clip(n1 * 1.7 - .2, 0, 1), GOLD_L, .6), over(m_ * np.clip(-n1 * 1.7 - .2, 0, 1), GOLD_D, .55), over(m_ * np.clip(n2 * 3 - 1.5, 0, 1), DIRT, .6))

# ---- Telas claras: manchas grandes de luz, mugre que sube desde el ruedo, salpicaduras y rayitas de tinta
cl = sel("coat", "collar", "sleeve", "tunic", "panel"); s_, sa = sleeve_st(np.stack(m_, 1)); low = np.where(sel("coat"), np.clip((row - 610) / 190, 0, 1), np.where(sel("sleeve"), np.clip((s_ - 190) / 90, 0, 1) * .8, np.where(sel("panel"), np.clip((row - 570) / 170, 0, 1), .10)))
over(cl * np.clip(n3 * 1.7 - .15, 0, 1), CREAM_L, .5); over(cl * np.clip(-n3 * 1.7 - .25, 0, 1), CREAM_D, .5); over(cl * np.clip((up - .35) * 1.4, 0, 1), CREAM_L, .45); over(cl * np.clip((-up - .05) * 1.5, 0, 1), CREAM_D, .7)
g1 = n1 * .7 + n2 * .35 + n3 * .5; over(cl * np.clip((g1 - (1.0 - 1.35 * low)) * 2.6, 0, 1), DIRT, .72); over(cl * np.clip((g1 - (1.35 - 1.35 * low)) * 3.4, 0, 1), RUSTY, .62); over(cl * np.clip((noise(q, (4.2, 4.2, 4.2), 41) - .62 + .16 * low) * 9, 0, 1), DIRT, .85)
cn = np.where(sel("sleeve"), sa * 52, an * np.hypot(X, Y)); st_ = noise((cn, cn * 0, np.where(sel("sleeve"), s_, row)), (4.5, 9, 74), 44); over(sel("coat", "sleeve", "panel") * np.clip(st_ * 5.5 - 3.2, 0, 1) * np.clip(noise(q, (30, 30, 30), 45) * 2 + .7, 0, 1), INK, .72)

# ---- Bata: vivos dorados, bordes, forro
co = sel("coat"); e, arm, h = coat_marks(X, Y, Z); fl = np.sin(an * 9 + .9 * np.sin(an * 2 + .7) + .5 * np.sin(row / 80 + an * 3)) * 10.0 + 4.0 * np.sin(an * 16 + 1.1 + .8 * np.sin(an * 3)); lo = np.clip((row - 492) / 150, 0, 1) * np.interp(fa, [.4, .8, 1.3], [.35, .6, 1.0])
outn = np.stack([np.sin(an), -np.cos(an), 0 * an], 1); inner = co & ((nor * outn).sum(1) < -.12) & (row > 262); co_ = co & ~inner
over(co_ * np.clip(-fl * lo / 9 - .15, 0, 1), CREAM_D, .55); over(co_ * np.clip(fl * lo / 11 - .35, 0, 1), CREAM_L, .5); over(co_ * line(np.clip(fl + 8.5, 0, 99) * 1.1, 1.6) * np.clip((lo - .25) * 3, 0, 1) * np.clip(n3 * 2 + 1.0, 0, 1), INK, .8)
gold(co_ * np.clip(np.maximum(TRIM - e, np.where(row < 372, ATRIM - arm, -99)) + .5, 0, 1))
for d_, w_ in ((np.abs(e - TRIM), 1.5), (np.abs(arm - ATRIM) + 99 * (row > 372), 1.5), (e, 1.8), (np.abs(h), 2.0), (np.abs(arm) + 99 * (row > 372), 2.0)): over(co_ * line(d_, w_), INK, .9)
over(co_ * line(np.abs(e - TRIM * .5 + 2.5 * n1), .8) * np.clip(n3 * 3, 0, 1), INK, .6); over(inner, DARK, .92); over(inner * np.clip(n1 * 1.5, 0, 1), (54, 42, 36), .5)
for a_, b_, w_ in (((62, 330), (88, 352), 1.3), ((84, 330), (66, 350), 1.3), ((-60, 700), (-76, 726), 1.2), ((-78, 702), (-58, 722), 1.2)): over(co_ * (Y > 0) * line(sg(a_, b_, X, row), w_), INK, .85)         # costurones
co2 = sel("collar"); lin = quv[:, 1] > 5; uu = quv[:, 0]; vv = quv[:, 1] - 10 * lin; over(co2 & lin, DARK, .9); tc = co2 * ~lin * np.clip(np.maximum(uu - .62, np.abs(vv - .5) - .47) * 40, 0, 1); gold(tc); over(co2 * line(np.abs(uu - .62) * 44, 1.3) * ~lin, INK, .9); gold(co2 * np.clip((uu - .9) * 30, 0, 1) * lin)

# ---- Mangas
sl = sel("sleeve"); end = CUFF + 13 * np.clip(-np.cos(sa), 0, 1) - 6 * np.clip(np.cos(sa), 0, 1) - s_; mq = [ax, Y, Z]; ins = sl & (sleeve_d(mq) < -9.5) & (s_ > 146); so = sl & ~ins; gold(so * np.clip(CTRIM - end + .5, 0, 1)); over(so * line(np.abs(end - CTRIM), 1.5), INK, .9); over(so * line(np.abs(end - CTRIM * .5 + 2 * n1), .8) * np.clip(n3 * 3 + .3, 0, 1), INK, .6); over(ins, DARK, .92)

# ---- Túnica, paño, faja y tiras
tn = sel("tunic"); t_ = np.where(row < 352, row * .80 - X * .62, row + .10 * X); k = (t_ + 5 * noise(q, (40, 40, 40), 3)) / 15.0; f_ = k - np.floor(k); fr = Y < -8; over(tn * fr * line(np.minimum(f_, 1 - f_) * 15, 1.1), INK, .8); over(tn * fr * np.clip(1 - f_ * 2.6, 0, 1), CREAM_D, .55); over(tn * line(np.abs((row - 236) * .80 + X * .62 - 26) , 1.3) * (row < 334) * fr, INK, .85); over(tn * np.clip((-Y * 0 + 14 - np.abs(X) * 0 - np.abs(row - 300) / 8) / 14, 0, 1) * 0, INK)
pn = sel("panel"); ln_ = quv[:, 1] > 5; pa = quv[:, 0]; wv = np.sin(pa * 11 + 1 + .6 * np.sin(row / 70)); over(pn * np.clip(-wv - .2, 0, 1), CREAM_D, .6); over(pn * line(np.abs(wv + 1) * 6, 1.0), INK, .55); over(pn & ln_, DARK, .85); over(pn * line(hard.panel_low(pa) - row, 1.8), INK, .8); over(pn * np.clip((520 - row) / 24, 0, 1), INK, .55)
so_ = sel("sash"); bk = np.clip((fa - FLAP + .10) / .30, 0, 1); r2 = row + 3 * np.sin(X / 24 + .6) * (Y < 0) + 2.4 * noise(q, (34, 34, 34), 4); k = (r2 - 431) / 17.2; f_ = k - np.floor(k); gold(so_ * 1.0); over(so_ * np.clip(.42 - f_, 0, 1) * 2, GOLD_L, .5); over(so_ * np.clip(f_ - .62, 0, 1) * 2.4, GOLD_D, .8); over(so_ * line(np.minimum(f_, 1 - f_) * 17, 1.5), INK, .95); over(so_ * np.clip(noise((an * 90, X * 0, r2), (46, 9, 2.6), 51) * 4 - 1.9, 0, 1), INK, .65)
kn = sel("knot"); gold(kn * 1.0); over(kn * np.clip(up * 1.2, 0, 1), GOLD_L, .6); over(kn * np.clip(-up * 1.4, 0, 1), GOLD_D, .7)
rb = sel("tails", "ribbon"); lr = quv[:, 1] > 5; vt, ut = quv[:, 0] % 1, quv[:, 1] - 10 * lr; gold(rb * 1.0); over(rb * np.clip(np.sin((ut * 2 - 1) * 4.2 + 1 + vt * 5) * -1.3 - .2, 0, 1), GOLD_D, .65); over(rb * line(np.minimum(ut, 1 - ut) * 28, 1.4), INK, .9); over(rb * np.clip(noise((ut * 26, ut * 0, vt * 280), (2.6, 9, 60), 53) * 5 - 2.6, 0, 1), INK, .75); over(rb * np.clip((g1 - (1.2 - 1.2 * vt)) * 2.4, 0, 1), DIRT, .6); over(rb & lr, GOLD_D, .55)

# ---- Bombacho
tr = sel("trousers"); over(tr * np.clip(n3 * 1.7 - .2, 0, 1), CLOTH_L, .5); over(tr * np.clip((g1 - .75 + .5 * np.clip((row - 700) / 110, 0, 1)) * 2.6, 0, 1), (86, 62, 46), .62); over(tr * np.clip((-up - .1) * 1.4, 0, 1), (32, 27, 25), .7); over(tr * np.clip(noise((np.arctan2(ax - 76, -(Y - 2)) * 62, ax * 0, row), (4, 9, 52), 55) * 5 - 2.7, 0, 1), INK, .75); over(tr * line(np.abs(row - 845), 1.7), INK, .95)

# ---- Piel: cabeza y manos
hd, hn, ft = sel("head"), sel("hand"), sel("foot"); u_, v_, w_ = foot_loc(m_); wk = body.foot_wrap(u_, v_, w_, row) + 1.5 * noise(m_, 12, 4); skin = hd | hn | (ft & (wk < 0)); over(skin * np.clip(n1 * 1.5 - .1, 0, 1), SKIN_L, .40); over(skin * np.clip(-n1 * 1.5 - .3, 0, 1), SKIN_D, .40); over(skin * np.clip((up - .2) * 1.3, 0, 1), SKIN_L, .5); over(skin * np.clip((-up - .05) * 1.5, 0, 1), SKIN_D, .7)
front_ = col < 432; f2 = hd * front_; blob = lambda cx, r0, rx, ry: np.clip(1.25 - np.hypot((ax - cx) / rx, (row - r0) / ry), 0, 1)
over(f2 * blob(0, 153, 9, 9) * (col < 392), SKIN_L, .8); over(f2 * blob(31, 157, 13, 6), SKIN_L, .7); over(f2 * blob(0, 88, 34, 14), (98, 142, 132), .55); over(f2 * blob(0, 176, 20, 7), (72, 112, 104), .6)
eye_d = np.hypot((ax - body.EYE[0]) / 1.35, row - 140) + 99 * ~front_; over(hd * np.clip((13.5 - eye_d) / 4, 0, 1), (30, 48, 50), .85); over(hd * line(np.abs(np.hypot((ax - 27) / 1.9, row - 141) - 7.4), 1.3) * front_, INK, .85); over(f2 * line(np.abs(np.hypot((ax - 29) / 1.7, row - 143) - 11.5), 1.0) * (row > 146), INK, .75)
over(f2 * line(np.hypot((ax - 8) / 1.5, row - 160.5), 2.7) * (col < 392), (20, 30, 32)); over(f2 * line(np.abs(np.hypot((ax - 10) / 1.05, row - 155.5) - 8.2), 1.0) * (ax > 12) * (row > 148), INK, .8)
over(f2 * line(np.abs(row - body.MOUTH(X)), 1.6) * (ax < 27), (26, 18, 18)); over(f2 * np.clip(1.2 - np.hypot(ax / 24, (row - 190) / 4), 0, 1), (88, 118, 108), .6); over(f2 * line(np.abs(X), .9) * (row > 166) * (row < 180), INK, .55)
for a_, b_ in (((13, 163), (29, 180)), ((38, 146), (50, 150)), ((38, 142), (50, 138)), ((36, 151), (45, 158)), ((4, 131), (5, 121))): over(f2 * line(sg(a_, b_, ax, row), 1.0), INK, .7)
for r0, k_ in ((101, 31), (109, 35), (116.5, 27)): over(f2 * line(np.abs(row - r0 - 3.0 * np.cos(X / 11) * (ax < 34) + .004 * X * X), 1.1) * np.clip((k_ - ax) / 5, 0, 1), INK, .8)
for a_, b_ in (((-22, 80), (-8, 84)), ((14, 76), (26, 82)), ((-46, 100), (-40, 116)), ((-49, 106), (-44, 122)), ((46, 98), (41, 113))): over(f2 * line(sg(a_, b_, X, row), .9), INK, .6)
spots = np.clip((noise(q, (6.5, 6.5, 6.5), 61) - .56) * 9, 0, 1); over(hd * spots * (row < 128) * (ax > 14), (38, 72, 72), .65)
ear = hd * (body.ear_d(m_) < 1.6) * (ax > 50); en = np.clip(-body.ear_d([ax, Y - 6, Z]) / 3 , 0, 1); over(ear * np.clip(-nor[:, 1] * 1.6 - .35, 0, 1) * (ax < 94), FLESH, .85); over(ear * np.clip(1.2 - np.hypot((ax - 58) / 8, (row - 148) / 9), 0, 1) * (nor[:, 1] < 0), (44, 34, 36), .9)
ey = sel("eyes"); re_ = np.hypot((ax - body.EYE[0]) / 1.2, row - 140); over(ey, (206, 92, 34)); over(ey * np.clip(1.25 - re_ / 7.5, 0, 1), (246, 158, 66)); over(ey * np.clip(1.2 - re_ / 3.6, 0, 1), (255, 214, 140)); over(ey * np.clip((re_ - 8.4) / 2, 0, 1), (112, 44, 22))
kd_ = np.min([np.linalg.norm((np.stack(m_, 1) - np.array(p0) - [3, 0, 0]) / (r_ * np.array([1.0, .95, .95])), axis=1) for f in HAND for p0, r_ in f[:3]] + [np.linalg.norm((np.stack(m_, 1) - np.array(p0)) / r_, axis=1) for p0, r_ in THUMB[:3]], 0); over(hn * np.clip((1.15 - kd_) * 2.2, 0, 1) * np.clip(.5 + nor[:, 0] * np.sign(X), 0, 1), SKIN_L, .45); over(hn * line(np.abs(kd_ - 1.05) * 8, .8) * np.clip(nor[:, 0] * np.sign(X) * 2, 0, 1), INK, .4)
over(hn * np.clip(noise(m_, (2.6, 2.6, 9), 63) * 4 - 1.9, 0, 1) * (row < 560), INK, .55)
nl = sel("nails", "toenails"); over(nl * np.clip(quv[:, 1] * 1.3 - .2, 0, 1), (96, 88, 78), .8)

# ---- Vendas de los pies
wr = ft * np.clip(wk / 1.5, 0, 1); t_ = np.where(row < 905, row * 1.0, 905 + (v_ + 8) * .9) + .42 * u_; k = t_ / 12.5 + .5 * noise(m_, 40, 6); f_ = k - np.floor(k); over(wr, WRAP); over(wr * np.clip(1 - f_ * 2.2, 0, 1), (74, 56, 44), .7); over(wr * np.clip(f_ - .55, 0, 1) * 2, (150, 126, 100), .5); over(wr * line(np.minimum(f_, 1 - f_) * 12.5, 1.4), INK, .95); over(ft * line(np.abs(wk), 1.4), INK, .9); over(wr * np.clip(n2 * 2.4 - .9, 0, 1), DIRT, .55)
for a_, b_ in zip(body.TOES[:-1], body.TOES[1:]): over(ft * line(np.abs(u_ - (a_[0] * 1.05 + a_[2] * .52 + b_[0] * 1.05 - b_[2] * .52) / 2), 1.5) * np.clip((v_ - 74) / 8, 0, 1), INK, .85)
for s_o, v0, r0, v1, r1 in body.TOES: over(ft * np.clip(1.2 - np.hypot((u_ - s_o) / (r0 * .8), (v_ - v0 - 17) / 7), 0, 1) * (up > .2), SKIN_L, .6)

# ---- Pelo y barba: tono por mechón, raíz oscura y punta clara
hr = sel("beard_locks", "hair_locks", "brows"); tn_, L_ = quv[:, 0], np.clip(quv[:, 1], 0, 1); br = sel("brows"); over(hr * np.clip(tn_, 0, 1) * ~br, HAIR_L, .55); over(hr * np.clip(-tn_, 0, 1) * ~br, HAIR_D, .40); over(hr * np.clip(1 - L_ * 3.0, 0, 1) * ~br, HAIR_D, .7); over(hr * np.clip((L_ - .4) * 1.4, 0, 1), HAIR_L, .5)
fz = noise((X * 1.0, Y * .8, Z * .07), (1.8, 2.8, 5), 71); over(hr * np.clip(fz * 3.4 - 1.5, 0, 1), HAIR_D, .7); over(hr * np.clip(-fz * 3 - 1.4, 0, 1), (186, 184, 178), .3); over(hr * np.clip((-up - .2) * 1.2, 0, 1), HAIR_D, .45)
cr = sel("beard", "mane"); fz = noise((X, Y * .6, Z * .08), (2.4, 3.8, 6), 73); over(cr, HAIR, .45); over(cr * np.clip(fz * 3 - 1.1, 0, 1), INK, .42); over(cr * np.clip(-fz * 3 - .2, 0, 1), HAIR, .8)

# El material del juego aclara y satura: acá se compensa.
keep = np.zeros(len(pos), bool)
grade({"coat": (np.array((.84, .86, .88), np.float32), 0.0), "sleeve": (np.array((.84, .86, .88), np.float32), 0.0), "collar": (np.array((.86, .87, .88), np.float32), 0.0), "panel": (np.array((.78, .80, .82), np.float32), 0.0), "tunic": (np.array((.78, .80, .82), np.float32), 0.0)}, keep)
crease({"head": (.09, .30), "hand": (.11, .34), "foot": (.12, .36), "coat": (.055, .18), "sleeve": (.07, .22), "tunic": (.10, .30), "trousers": (.09, .28), "sash": (.12, .36), "knot": (.16, .45), "beard": (.14, .4), "mane": (.14, .4)}, {"coat": .22, "sleeve": .20, "trousers": .18, "head": .12, "tunic": .12, "beard": .0, "mane": .0}, sel("eyes") | inner | ins)
sh_ = shade_near(26, .80); over(sh_ * ~sel("eyes") * np.where(sel("hair_locks", "beard_locks", "brows"), .30, 1), INK, .85)
warm(sel("eyes"), 26); save()
