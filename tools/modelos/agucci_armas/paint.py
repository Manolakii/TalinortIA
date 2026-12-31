"""Pinta las armas de Agucci: python paint.py <modelo.npz> - <salida.png> [tamaño]. Todo se pinta sobre el modelo, con los colores de la hoja."""
from base import *
import sys
from pincel import *

STEEL, EDGE, STAIN, IRON, BRAID, RED, LACQ, METAL, TAPE = (126, 123, 122), (196, 193, 188), (112, 38, 42), (86, 78, 70), (50, 43, 42), (108, 34, 45), (60, 53, 53), (88, 83, 78), (160, 151, 124)
BASE = {"blade": STEEL, "iron": IRON, "tang": RED, "braid": BRAID, "case": LACQ, "fittings": IRON, "cords": (74, 66, 62), "receiver": METAL, "lower": (80, 75, 71), "ribs": (104, 98, 92), "barrel": (72, 68, 66), "grip": (72, 67, 63), "tape": TAPE}
arm = np.select([sel("blade", "iron", "tang", "braid"), sel("case", "fittings", "cords")], [AT["k"], AT["v"]], AT["s"]); x, y, z = X - arm, Y, Z - ZH; up = nor[:, 2]
for i in range(len(names)): rgb[part == i] = BASE[kind[i]]
u, v = quv.T
n1, n2, n3 = noise(q, (9, 9, 9), 3), noise(q, (26, 26, 26), 5), noise(q, (4, 4, 4), 7)

# ---- El metal: luz arriba, sombra abajo, manchas gastadas y rayones.
me = sel("receiver", "lower", "ribs", "barrel", "grip", "iron", "fittings"); over(me * np.clip(-up * .9 - .1, 0, 1), (52, 46, 46), .7); over(me * np.clip(up * 1.2 - .5, 0, 1), (128, 121, 112), .55); over(me * np.clip(n2 * 2.2 - .55, 0, 1), (104, 94, 82), .5); over(me * np.clip(-n2 * 2.2 - .6, 0, 1), (58, 52, 50), .5)
side_ = np.abs(nor[:, 0]) > .8; rng = rnd(4); sg = sel("receiver", "lower")
for _ in range(16):
    c0, r0, an, L = rng.uniform(-170, 90), rng.uniform(40, 145), rng.uniform(-.5, .5), rng.uniform(10, 30); s_ = rng.choice([-1, 1]); a_, b_ = (y - c0) * np.cos(an) + (z - r0) * np.sin(an), -(y - c0) * np.sin(an) + (z - r0) * np.cos(an); over(sg * side_ * (x * s_ > 0) * line(np.abs(b_), .35) * (np.abs(a_) < L / 2), (150, 142, 132), .8)
mouth = sel("barrel") * (np.hypot(x, z - (KY - 176) * KS) < 2.9) * (y < -200); over(mouth, (20, 14, 14))

# ---- Cantos de las chapas: filo claro arriba, tinta abajo (la malla ya trae los cantos separados).
import collections
fc = V[FC]; fn = np.cross(fc[:, 1] - fc[:, 0], fc[:, 2] - fc[:, 0]); fn /= np.linalg.norm(fn, axis=1, keepdims=True) + 1e-9; _, idv = np.unique(np.round(V, 2), axis=0, return_inverse=True); idv = idv.reshape(-1); E_ = np.sort(np.concatenate([idv[FC[:, [0, 1]]], idv[FC[:, [1, 2]]], idv[FC[:, [2, 0]]]]), 1); own = np.tile(np.arange(len(FC)), 3)
o_ = np.lexsort((E_[:, 1], E_[:, 0])); same = (E_[o_][1:] == E_[o_][:-1]).all(1); A_, B_ = own[o_][:-1][same], own[o_][1:][same]; ed = E_[o_][:-1][same]; first = np.zeros(idv.max() + 1, int); first[idv] = np.arange(len(V)); p0, p1 = V[first[ed[:, 0]]], V[first[ed[:, 1]]]
bendy = 1 - (fn[A_] * fn[B_]).sum(1); out_ = ((fc[B_].mean(1) - fc[A_].mean(1)) * fn[A_]).sum(1) < 0; hard = bendy > .16; pk = PT[FC[A_, 0]]
def near_edges(pick, who):
    """Distancia a los cantos elegidos."""
    i = np.where(pick)[0]; d = np.full(len(pos), 99.0); w = np.where(who)[0]
    if not len(i): return d
    ln = np.linalg.norm(p1[i] - p0[i], axis=1); k = np.maximum(np.ceil(ln / .7).astype(int), 1) + 1; a = np.repeat(i, k); t = np.concatenate([np.linspace(0, 1, c) for c in k])[:, None]; d[w] = cKDTree(p0[a] * (1 - t) + p1[a] * t).query(pos[w], workers=4)[0]; return d
plates = np.isin(kind[pk], ["receiver", "lower", "ribs", "grip", "fittings"]); ps = sel("receiver", "lower", "ribs", "grip", "fittings")
dc = near_edges(hard & out_ & plates & (bendy > .2), ps); over(ps * line(dc, .55) * np.clip(.65 + n1 * 1.4, 0, 1), (176, 168, 154), .75)
dp = np.full(len(pos), 99.0)
tree = cKDTree(pos[ps][::3]); 
say("cantos")

# Tinta donde una chapa apoya sobre otra: cerca de otra pieza que la tapa.
def contact(a, bs, w=1.6):
    s = np.where(sel(a))[0]; o = np.where(sel(*bs))[0]
    if len(s) and len(o): d, _ = cKDTree(pos[o][::2]).query(pos[s], workers=4, distance_upper_bound=6); m = np.zeros(len(pos)); m[s] = line(d, w); over(m, INK, .92)
contact("receiver", ["ribs"]); contact("lower", ["ribs"]); contact("receiver", ["lower"], 1.3); contact("grip", ["tape", "lower"], 1.7); contact("tape", ["grip"], .5); contact("barrel", ["receiver"], 1.4); contact("tang", ["braid"], 1.5); contact("case", ["cords", "fittings"], 1.7); contact("blade", ["iron"], 1.8)

# ---- Tornillos y ranuras.
for c, r in ((776, 60), (388, 238), (662, 238), (198, 120), (862, 184), (206, 238)):
    d = np.hypot(y - (c - KX) * KS, z - (KY - r) * KS); s = sel("receiver", "lower") * side_; over(s * line(np.abs(d - 5.2), .7), INK, .9); over(s * line(np.abs((y - (c - KX) * KS) * .7 + (z - (KY - r) * KS) * .7), .5) * (d < 3), INK, .9)
rb = sel("lower") * (y > (218 - KX) * KS) * (y < (322 - KX) * KS) * (z < (KY - 172) * KS) * side_; pr = ((y / KS + KX - 222) % 17); over(rb * line(np.minimum(np.abs(pr - 10.6), np.abs(pr - 15.6)) * KS, .55), INK, .9)
over(sel("receiver") * side_ * line(np.abs(z - (KY - 104) * KS), .6) * (y > (246 - KX) * KS) * (y < (698 - KX) * KS), INK, .9)
rb = sel("ribs"); over(rb * (np.abs(x) > 24) * line(np.abs(dc - 1.5), .3), INK, .5)

# ---- Cinta: hebras, manchas y bordes entintados.
tp = sel("tape"); th = noise(q, (14, 14, 1.6), 11); over(tp * np.clip(th * 2.4 - .5, 0, 1), (112, 102, 80), .7); over(tp * np.clip(-th * 2.4 - .6, 0, 1), (194, 185, 156), .6); over(tp * np.clip(n2 * 2.4 - .5, 0, 1), (104, 88, 66), .65); over(tp * line(1 - np.abs(v), .13), INK, .9); over(tp * np.clip(n3 * 3 - 1.7, 0, 1), INK, .7)

# ---- Katana: acero oscuro, filo claro ondulado, manchas de sangre vieja.
bl = sel("blade"); up_b = bl * np.clip((v - .55) * 40, 0, 1); ham = .27 + .035 * np.sin(u * 60) + .025 * np.sin(u * 143 + 1); over(up_b, (96, 92, 92), .85); over(bl * np.clip((ham - v) * 18, 0, 1), EDGE, .9); over(bl * line(np.abs(v - ham) * 34, .5), (226, 223, 216), .7); over(bl * line(np.abs(v - .55) * 34, .7), INK, .85); over(bl * line(np.abs(v - .57) * 34, .5) * 0, EDGE)
st = noise(q, (14, 14, 70), 15) + .35 * noise(q, (6, 6, 22), 16); over(bl * np.clip(st * 3.4 - .55, 0, 1) * np.clip(1.15 - v * .55, 0, 1), STAIN, .88); over(bl * line(np.abs(st - .17), .035) * 1, (74, 24, 28), .7); rf = noise(q, (30, 30, 24), 17); over(up_b * np.clip(rf * 3 - 1.0, 0, 1), (146, 142, 140), .55)
over(bl * line(np.abs(u - .915 - (v - .5) * .02) * BLADE, .8) * (v < .6), INK, .7); over(bl * (v > .93), (150, 146, 142), .6)
# Guarda: relieve entintado y cantos claros.
ro = np.hypot(x, y / .94); ts = sel("iron") * (z > 133) * (z < 146); over(ts * line(np.abs(ro - 37.4), 1.0) * (np.abs(up) > .5), INK, .9); fl = ts * (np.abs(up) > .85) * (ro < 36) * (np.abs(z - np.where(up > 0, 142.6, 136.4)) < .35); over(fl, (50, 43, 40), .85); over(ts * (ro > 39) * np.clip(up, 0, 1), (130, 118, 102), .5); over(ts * (ro < 36) * (np.abs(z - np.where(up > 0, 144.2, 134.8)) < .7), (140, 126, 106), .8)
over(sel("iron") * np.clip(n1 * 2.4 - .8, 0, 1), (112, 74, 50), .55); hb = sel("iron") * (z > 146.5) * (np.abs(x) < 12) * (np.abs(y) < 23); over(hb, (122, 108, 88), .8); over(hb * line(np.abs(z - 163), .8), INK, .7); over(sel("iron") * line(np.minimum(np.abs(z - 122), np.abs(z + 127)), .9) * (ro < 26), INK, .85)
# Trenzado: hebras a lo largo de la tira, bordes en tinta.
br = sel("braid"); over(br * line(np.abs((np.abs(v) * 3 + .5) % 1 - .5) * 2, .28) * (nor[:, 0] ** 2 + nor[:, 1] ** 2 > .5), (24, 16, 16), .85); over(br * np.clip(n1 * 2.4 - .5, 0, 1), (92, 80, 74), .6); over(br * line(1 - np.abs(v), .16), INK, .95); tg = sel("tang"); over(tg * np.clip(n3 * 2.5 - .4, 0, 1), (84, 22, 34), .7); over(tg * np.clip(-n3 * 2.5 - .7, 0, 1), (168, 74, 78), .6)

# ---- Vaina: laca gastada con brillo largo y raspones.
cs = sel("case"); a = v * 2 * np.pi; over(cs * np.clip(np.abs(np.cos(a - .9)) * 5 - 4.35, 0, 1) * np.clip(.7 + n2, 0, 1), (122, 112, 112), .6); over(cs * np.clip(n2 * 2 - .5, 0, 1), (76, 64, 60), .6); rng = rnd(9)
for _ in range(20):
    t0, a0, L, an = rng.uniform(.2, .92), rng.uniform(0, 6.28), rng.uniform(12, 46), rng.uniform(-.35, .35); da = (a - a0 + np.pi) % (2 * np.pi) - np.pi; p_, q_ = (u - t0) * 780, da * 20; b_ = -p_ * np.sin(an) + q_ * np.cos(an); a_ = p_ * np.cos(an) + q_ * np.sin(an); over(cs * line(np.abs(b_), .5) * (np.abs(a_) < L / 2), (148, 134, 122), .75)
ft = sel("fittings"); over(ft * (u == 5), (24, 18, 18)); over(ft * line(np.minimum(np.abs(z - 350.5), np.abs(z + 339)), 1.0), INK, .7)
co = sel("cords"); over(co * np.clip(noise(q, (3, 3, 12), 21) * 2.4 - .5, 0, 1), (40, 32, 32), .8); over(co * np.clip(-n1 * 2.4 - .6, 0, 1), (116, 104, 94), .7); over(co * line(1 - np.abs(v), .15), INK, .95)
rgb *= (1 + n1 * .06)[:, None]
warm(np.zeros(len(pos), bool), 30); save()
