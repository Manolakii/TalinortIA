"""Pinta a Stewie: python paint.py <modelo.npz> <dibujos alineados> <salida.png> [tamaño]
Los colores salen de sus dibujos; las manchas, cicatrices, musgo y trazos de tinta se pintan siguiendo la forma."""
from base import *
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "comun"))
from pincel import *
import body

SKIN, SKIN_L, SKIN_D, SKIN_G = (96, 88, 56), (142, 124, 78), (48, 50, 34), (74, 82, 50)
STONE, STONE_L, STONE_D, MOSS, SCAR = (80, 74, 50), (130, 108, 70), (42, 42, 32), (62, 84, 30), (132, 44, 36)
EDGE, EDGE_L = (108, 90, 60), (152, 124, 80)
PINK, PINK_L, PINK_D = (106, 76, 64), (146, 110, 90), (58, 38, 36)
HORN, HORN_L, HORN_D = (104, 78, 64), (172, 142, 114), (54, 38, 34)
EMBER, EMBER_L, EMBER_D, HOT = (132, 24, 20), (182, 48, 34), (66, 12, 14), (232, 96, 62)
FLESH, FLESH_L = (112, 38, 38), (164, 72, 66)
BASE = {"head": SKIN, "jaw": SKIN, "tongue": FLESH, "throat": (58, 16, 18), "body": SKIN, "belly": PINK, "tail": SKIN, "ember": SKIN, "arm": SKIN, "leg": SKIN, "shell": STONE, "rim": EDGE, "eyes": (60, 160, 235), "spines": HORN, "crest": HORN, "thorns": HORN,
        "teeth_up": (196, 180, 142), "teeth_low": (196, 180, 142), "claws_ember": (128, 58, 46), "claws_arm": HORN, "claws_leg": HORN}
fill(BASE, {}, {"eyes": 0.0, "shell": .12}); up = np.clip(nor[:, 2], -1, 1); P3 = pos.astype(np.float32)
n1, n2, n3, n4 = noise(q, (16, 16, 16), 31), noise(q, (6, 6, 6), 33), noise(q, (46, 46, 46), 35), noise(q, (3.2, 3.2, 3.2), 37)
sg = lambda a_, b_, u, v: cKDTree(np.linspace(a_, b_, 60)).query(np.stack([u, v], 1))[0]
sm = lambda a_, b_, t: (lambda k: k * k * (3 - 2 * k))(np.clip((t - a_) / (b_ - a_), 0, 1))

# ---- Piel: oliva, más clara arriba y en el hocico, verdosa y oscura abajo; pecas y rayitas de tinta
sk = sel("head", "jaw", "body", "tail", "ember", "arm", "leg")
over(sk * np.clip(n3 * 1.6 - .1, 0, 1), SKIN_G, .6); over(sk * np.clip(n1 * 1.5 - .1, 0, 1), SKIN_L, .42); over(sk * np.clip(-n1 * 1.5 - .25, 0, 1), SKIN_D, .42)
over(sk * np.clip(up * 1.2 - .1, 0, 1), SKIN_L, .55); over(sk * np.clip(-up * 1.3 - .05, 0, 1), SKIN_D, .75); over(sk * np.clip((n4 - .66) * 9, 0, 1), INK, .6)
hatch = noise((X + Y * .6, Y * .2, Z * .16), (3.6, 9, 9), 44); over(sk * np.clip(hatch * 5 - 3.1, 0, 1) * np.clip(n3 * 2 + .8, 0, 1), INK, .6)
WART = {"head": (25, 3.0, .8, sm(-335, -315, Y)), "jaw": (19, 5.0, .5, sm(24, 34, ax)), "tail": (21, 6.0, .7, 1.0), "arm": (30, 11.0, .62, sm(62, 88, Z)), "ember": (32, 11.0, .62, sm(172, 200, Z)), "leg": (30, 14.0, .6, sm(66, 90, Z)), "body": (30, 17.0, .5, sm(40, 10, Y))}
for k_, (sz, sd, kp, wh) in WART.items():                                      # verrugas: anillo de tinta cortado y la punta clara
    s_ = sel(k_); w_ = np.full(len(pos), 9.0, np.float32); mm = [ax if k_ in ("arm", "leg") else X, Y, Z]; w_[s_] = worley([a[s_] for a in mm], sz, sd, kp); arc = np.clip(noise(q, (13, 13, 13), 47) * 3 + 1.0 - .8 * up, 0, 1); wh = wh * (Z > lip([(300, 400), (420, 440), (560, 500)], Y) if k_ == "head" else 1.0)
    over(s_ * wh * np.clip(1.0 - w_ * .9, 0, 1), SKIN_L, .75); over(s_ * wh * np.clip(.62 - np.abs(w_ - .35) * 3, 0, 1) * np.clip(up * 2, 0, 1), (176, 152, 98), .5); over(s_ * wh * np.clip(1 - np.abs(w_ - 1.08) / .16, 0, 1) * 1.4 * arc, INK, .82)
hd = sel("head", "jaw"); face = hd * sm(-318, -372, Y); over(face, (138, 118, 74), .55); over(face * np.clip(n1 * 1.6, 0, 1), (166, 142, 92), .4); over(face * sm(-430, -466, Y), (158, 134, 86), .55)          # pico más claro
over(sel("head") * line(sg(D(0, 56, 330)[1:], D(0, 74, 384)[1:], Y, Z) * .6, 4) * .0, INK)
# Cogote de placas
und = sel("head") * sm(-318, -300, Y) * np.clip((lip([(300, 400), (420, 440), (560, 500)], Y) - Z) / 14, 0, 1); over(und, PINK, .8); over(und * np.clip(n1 * 1.6, 0, 1), PINK_L, .5)
# Cara: contorno del ojo, cicatrices, narinas, borde de los labios, adentro de la boca
ed = np.linalg.norm(np.stack([(ax - EYE[0]) * .5, Y - EYE[1], Z - EYE[2]], 1), axis=1); fr = sel("head") * (ax > 30)
over(fr * np.clip(1.5 - ed / 21, 0, 1), (34, 60, 70), .85); over(fr * line(np.abs(ed - 25), 1.6), INK, .7); over(fr * line(np.abs(ed - 32), 1.2) * (Z < EYE[2]), INK, .6)
for a_, b_ in ((D(0, 214, 238), D(0, 200, 216)), (D(0, 214, 280), D(0, 236, 330))): over(fr * line(sg(a_[1:], b_[1:], Y, Z), 3.4), INK, .8); over(fr * line(sg(a_[1:], b_[1:], Y, Z), 2.3), (150, 54, 46))
for a_, b_ in ((D(0, 96, 262), D(0, 112, 300)), (D(0, 118, 258), D(0, 134, 300)), (D(0, 80, 316), D(0, 92, 348)), (D(0, 140, 300), D(0, 166, 296)), (D(0, 238, 290), D(0, 262, 282)), (D(0, 246, 300), D(0, 274, 296))): over(sel("head") * (ax > 12) * line(sg(a_[1:], b_[1:], Y, Z), 1.7), INK, .75)
for a_, b_ in ((D(0, 150, 446), D(0, 168, 466)), (D(0, 186, 440), D(0, 196, 456)), (D(0, 120, 446), D(0, 126, 470)), (D(0, 226, 420), D(0, 248, 430))): over(sel("jaw") * (ax > 10) * line(sg(a_[1:], b_[1:], Y, Z), 1.6), INK, .7)
over(sel("head") * np.clip(1.3 - np.linalg.norm((np.stack(m_, 1) - np.array(D(17, 66, 284))) / [8, 8, 6], axis=1), 0, 1) * 3, INK)
inside_up = sel("head") * (Y < D(0, 290, 0)[1]) * (up < -.15) * (np.abs(X) < np.interp(Y / .68 + 755, [70, 84, 100, 128, 176, 232, 300], [0, 5, 14, 26, 38, 47, 50])) * (Z < 420); over(inside_up * 1.0, (72, 18, 20), .95)
inside_low = sel("jaw") * (body_in := (np.abs(X) < np.interp(Y / .68 + 755, [100, 130, 180, 240, 300], [4, 16, 30, 40, 46]))) * (up > .05) * (Z > lip(LIP_LOW, Y) - 60) * (Y > D(0, 116, 0)[1]); over(inside_low * 1.0, (78, 20, 22), .92)
for part_, tab in (("head", LIP_UP), ("jaw", LIP_LOW)): over(sel(part_) * (Y < D(0, 284, 0)[1]) * line(np.abs(Z - lip(tab, Y)), 2.6), INK, .8)
tg = sel("tongue"); over(tg * np.clip(up, 0, 1), FLESH_L, .8); over(tg * line(np.abs(X), 1.8) * (up > 0), (70, 18, 22), .8); over(tg * np.clip(sm(-370, -410, Y)), (188, 92, 82), .5); th_ = sel("throat"); over(th_ * np.clip(np.sin(np.hypot(X, Z - 390) / 2.6) * 1.4, 0, 1), (104, 34, 34), .7)

# ---- Caparazón: cada placa con su tono, marco grabado, cicatrices en cruz y musgo en las juntas
sh = sel("shell"); who, e, d1 = plate_edge(P3); a_, r_ = polar(X, Y); k_ = r_ / rim_r(a_); eb = np.minimum(e, (1.02 - k_) * 150); topside = sh * (up > .02)
def eb_at(p_): a__, r__ = polar(p_[:, 0], p_[:, 1]); return np.minimum(plate_edge(p_)[1], (1.02 - r__ / rim_r(a__)) * 150)
t1 = unit_rows(np.cross(nor, [0.1, 1.0, .05])); t2 = np.cross(nor, t1); gr = np.clip(np.hypot(eb_at((P3 + 2 * t1).astype(np.float32)) - eb, eb_at((P3 + 2 * t2).astype(np.float32)) - eb) / 2, .12, 1)
tone = np.array([.0, .35, -.2, .3, -.1, .2, -.25, .3, .1, -.2, .25, .0, -.15, .3, .1])[who % 15]; over(sh * np.clip(tone, 0, 1), STONE_L, .7); over(sh * np.clip(-tone, 0, 1), STONE_D, .7)
over(topside * sm(4, 12, eb) * (1 - sm(14, 26, eb)), STONE_L, .75); over(topside * np.clip(n1 * 1.6 - .1, 0, 1), STONE_L, .42); over(topside * np.clip(-n1 * 1.6 - .2, 0, 1), STONE_D, .5); over(topside * np.clip((up - .55) * 1.8, 0, 1), STONE_L, .35)
over(topside * line(np.abs(eb - 25 - 2.0 * n1 * gr) / gr, 1.9) * np.clip(n3 * 3 + 1.4, 0, 1), INK, .85); cr_ = np.abs(noise(q, (30, 30, 30), 51)); over(topside * line(cr_ * 34, 1.1) * sm(24, 34, eb) * np.clip(noise(q, (50, 50, 50), 53) * 4 - .2, 0, 1), INK, .8)
mo = np.clip(noise(q, (52, 52, 52), 55) * 2.6 + .35, 0, 1) * (1 - sm(4, 17, eb + 5 * n2)); over(topside * mo, MOSS, .7); over(topside * mo * np.clip(n2 * 2.4, 0, 1), (98, 122, 44), .7); over(topside * np.clip((noise(q, (20, 20, 20), 57) - .5) * 5, 0, 1) * np.clip(n2 * 2 + .4, 0, 1), MOSS, .5)
over(topside * line(np.clip(e, 0, 99) / np.clip(gr, .4, 1), 3.4), INK, .95)
for i, spin, big in ((1, .5, .9), (3, .2, 1.1), (4, .6, .8), (5, .5, .95), (6, .7, .95), (7, .75, 1.3), (8, .6, 1.3), (9, .9, 1.35), (10, .55, 1.35), (11, .6, 1.1), (12, .8, 1.1)):
    c = PLATES[i] if i < 5 else on_dome(PLATES[i][0] * 1.10, PLATES[i][1] - 6); n_ = dome_normal(c[0], c[1]); T = unit(np.cross([0, 0, 1.0] if abs(n_[2]) < .95 else [0, 1.0, 0], n_)); B_ = np.cross(n_, T); u, v = (P3 - c) @ T, (P3 - c) @ B_; w = topside * (who == i); wob = 3.0 * noise(q, (22, 22, 22), 60 + i)
    for an, ln, kink in ((spin, 58, 7), (spin + 1.75, 50, -6)):
        dr = np.array([np.cos(an), np.sin(an)]) * big; nm_ = np.array([-dr[1], dr[0]]); path = np.array([-dr * ln + nm_ * kink, -dr * ln * .3 - nm_ * kink * .5, dr * ln * .3 + nm_ * kink * .6, dr * ln]); t = np.linspace(0, 3, 90); pl = np.stack([np.interp(t, range(4), path[:, j]) for j in (0, 1)], 1); dist, j = cKDTree(pl).query(np.stack([u + wob, v + wob], 1)); wide = 1 - np.abs(j / 45 - 1) ** 2 * .75
        over(w * line(dist, 5.4 * wide), INK, .8); over(w * line(dist, 3.8 * wide), (158, 50, 40)); over(w * line(dist, 1.6 * wide), (212, 98, 78), .8)
over(topside * np.clip((n4 - .62) * 9, 0, 1), INK, .75); over(topside * np.clip(noise((X * .3, Y * .3, Z), (3.4, 3.4, 3.4), 58) * 5 - 3.1, 0, 1), INK, .6); over(sh * (up <= .02), (30, 27, 22), .9)
rm = sel("rim"); fr_ = rim_frames(); C_ = np.array([f[0] for f in fr_]); i = cKDTree(C_).query(P3)[1]; T_, Dn_, U_ = (np.array([f[j] for f in fr_])[i] for j in (1, 2, 3)); L_ = P3 - C_[i]; t, w, u = (L_ * T_).sum(1), (L_ * Dn_).sum(1) - 5, (L_ * U_).sum(1); half = fr_[0][4]; ee = np.minimum(half - 2 - np.abs(t), 35 - np.abs(w)); face_ = rm * ((nor * U_).sum(1) > .35)
tn = np.sin(i * 2.4) * .5; over(rm * np.clip(tn, 0, 1), EDGE_L, .5); over(rm * np.clip(-tn, 0, 1), STONE_D, .4); over(rm * np.clip(n1 * 1.6 - .1, 0, 1), EDGE_L, .45); over(rm * np.clip(-n1 * 1.6 - .2, 0, 1), STONE_D, .45); over(face_ * sm(3, 8, ee) * (1 - sm(10, 16, ee)), EDGE_L, .8)
over(face_ * line(np.abs(ee - 16 - 1.5 * n1), 1.5), INK, .8); over(face_ * line(np.abs(noise(q, (18, 18, 18), 71)) * 22, 1.2) * sm(16, 20, ee) * np.clip(noise(q, (34, 34, 34), 72) * 4, 0, 1), INK, .85); over(rm * np.clip((-w - 12) / 24, 0, 1) * np.clip(noise(q, (40, 40, 40), 73) * 2.6 - .2, 0, 1), MOSS, .75); over(rm * np.clip(-up * 1.5 - .1, 0, 1), (38, 33, 26), .8)

# ---- Panza de placas rosadas
bl = sel("belly"); be = body.belly_edge(X, Y); over(bl * np.clip(n1 * 1.6 - .1, 0, 1), PINK_L, .45); over(bl * np.clip(-n1 * 1.6 - .2, 0, 1), PINK_D, .45); over(bl * sm(4, 12, be) * (1 - sm(12, 24, be)), PINK_L, .6); over(bl * line(be, 3.0), INK, .92); over(bl * line(np.abs(be - 17), 1.4), INK, .7); over(bl * np.clip(-up * 1.1 - .2, 0, 1), PINK_D, .55); over(bl * np.clip(hatch * 5 - 3, 0, 1), INK, .5)

# ---- La garra de brasa: la piel se quema hacia abajo, con grietas encendidas
em = sel("ember"); lv = np.clip((186 + 26 * n3 + 16 * n1 - Z + .12 * (Y + 90)) / 46, 0, 1); lv = lv * lv * (3 - 2 * lv); b_ = em * lv; over(em * np.clip(1 - np.abs(lv - .4) * 2.6, 0, 1), (74, 26, 20), .7); over(b_, EMBER); over(b_ * np.clip(n1 * 1.7 - .05, 0, 1), EMBER_L, .65); over(b_ * np.clip(-n1 * 1.7 - .15, 0, 1), EMBER_D, .6); over(b_ * np.clip(up * 1.2 - .1, 0, 1), EMBER_L, .5); over(b_ * np.clip(-up * 1.3, 0, 1), EMBER_D, .7)
wk = worley([X, Y, Z], 40, 21.0, 1.0); vein = np.abs(noise(q, (24, 24, 24), 81)); glow_ = np.clip(noise(q, (36, 36, 36), 82) * 2.4 + .55, 0, 1); over(b_ * line(vein * 26, 2.6) * glow_, INK, .55); over(b_ * line(vein * 26, 1.5) * glow_, HOT, .95); over(b_ * np.clip((n4 - .60) * 9, 0, 1), (252, 150, 100), .7); over(b_ * np.clip(hatch * 5 - 2.6, 0, 1), (58, 10, 12), .7)
over(sel("ember", "arm") * line(np.abs(np.hypot(Y + 92 + (Z - 300) * .2, Z - 262) - 0) * 0 + sg((-112, 246), (-84, 282), Y, Z), 2.4) * (ax > 170), SCAR, .9); over(sel("ember", "arm") * line(sg((-84, 244), (-110, 276), Y, Z), 2.2) * (ax > 170), SCAR, .9)

# ---- Púas, garras y dientes
hn = sel("spines", "crest", "claws_arm", "claws_leg"); L = quv[:, 1]; an_ = noise((X * 1.0, Y * 1.0, Z * .25), (7, 7, 12), 91); over(hn * np.clip(an_ * 1.8, 0, 1), HORN_D, .5); over(hn * sm(.25, .95, L), HORN_L, .75); over(hn * np.clip(1 - L * 4, 0, 1), HORN_D, .85); over(hn * np.clip((-up - .1) * 1.3, 0, 1), HORN_D, .5); over(hn * np.clip(hatch * 5 - 2.8, 0, 1), INK, .7); over(sel("crest") * (1 - sm(.3, .9, L)), SKIN, .6); over(sel("spines") * np.clip(noise(q, (26, 26, 26), 93) * 3 - .8, 0, 1) * (1 - L), MOSS, .5)
tr_ = sel("thorns"); over(tr_ * (1 - sm(.05, .55, L)), EMBER, .85); over(tr_ * sm(.4, 1, L), (176, 120, 96), .7); over(tr_ * np.clip(hatch * 5 - 2.8, 0, 1), INK, .7); ce = sel("claws_ember"); over(ce * (1 - sm(0, .4, L)), EMBER_D, .8); over(ce * sm(.3, 1.0, L), (196, 122, 92), .8); over(ce * np.clip(an_ * 2.4 - .6, 0, 1), EMBER_D, .6); over(ce * line(np.abs(noise(q, (9, 9, 26), 95)) * 12, 1.0), HOT, .7)
te = sel("teeth_up", "teeth_low"); over(te * np.clip(1 - L * 2.4, 0, 1), (118, 84, 62), .85); over(te * sm(.5, 1, L), (222, 208, 172), .7)
ey = sel("eyes"); re_ = np.hypot(Y - EYE[1] + 2, Z - EYE[2] + 1); over(ey, (28, 104, 176)); over(ey * np.clip(1.5 - re_ / 9, 0, 1), (84, 190, 250)); over(ey * np.clip(1.5 - re_ / 5.4, 0, 1), (236, 250, 255))

keep = sel("ember") & (lv > .35); g_ = lambda *c: np.array(c, np.float32)                # el juego aclara y satura: sin esto el caparazón queda dorado
grade({"shell": (g_(.74, .73, .80), .12), "rim": (g_(.74, .72, .76), .12), **{k_: (g_(.86, .86, .92), .08) for k_ in ("head", "jaw", "body", "tail", "ember", "arm", "leg")}, "spines": (g_(.86, .90, .92), 0), "crest": (g_(.80, .86, .88), 0), "belly": (g_(.86, .86, .88), 0)}, keep)
S_ = (.05, .17)
crease({"head": S_, "jaw": S_, "tail": S_, "arm": S_, "leg": S_, "ember": (.05, .18), "body": (.05, .18), "shell": (.045, .15), "rim": (.10, .30), "belly": (.05, .16), "tongue": (.1, .3)}, {"head": .30, "jaw": .28, "arm": .28, "leg": .28, "ember": .30, "shell": .22, "rim": .30, "belly": .2, "tail": .28, "body": .2})
sh_ = shade_near(30, .82); over(sh_ * ~sel("eyes") * np.where(sel("spines", "crest", "thorns", "teeth_up", "teeth_low"), .4, 1), INK, .85)
warm(sel("eyes"), 26); save()
