"""Pinta el arma de Pipo: hierro oscuro, chapa azulada, dorado, óxido y cuero. python paint.py <modelo.npz> - <salida.png> [tamaño]"""
from base import *
import sys
from pincel import *

IRON, IRON_L, IRON_D, BLUE, RUST, RUST_D, GOLD, SILVER, CAP, LEATHER, COPPER, HOLE = (82, 78, 80), (128, 122, 118), (46, 40, 44), (88, 97, 114), (128, 66, 40), (78, 40, 30), (178, 138, 72), (168, 170, 176), (112, 110, 110), (110, 74, 50), (176, 100, 56), (30, 24, 24)
C, R = GX - Y, GY - (Z - ZH); up = nor[:, 2]; side = np.abs(nor[:, 0]) > .6
BASE = {"butt": (70, 67, 70), "stock": (84, 78, 78), "grip": (62, 54, 52), "frame": (98, 80, 68), "receiver": (90, 74, 70), "top": (74, 68, 70), "collar": GOLD, "rail_up": (92, 88, 90), "rail_low": (90, 84, 86), "core": (74, 72, 78), "blue_up": BLUE, "blue_low": BLUE, "handle": (98, 98, 106), "handle_grip": (96, 98, 90), "drum": (94, 92, 94),
        "box_side": (108, 122, 142), "gold_bits": GOLD, "silver": SILVER, "muzzle": (112, 108, 108), "hose": (58, 54, 58), "sling": LEATHER, "coils": (96, 94, 100), "drum_glow": (120, 214, 236), "coil_glow": (130, 220, 240), "beads": (130, 220, 240), "bolt_a": (190, 240, 250), "bolt_b": (190, 240, 250)}
n1, n2, n3 = noise(q, (20, 20, 20), 31), noise(q, (7, 7, 7), 33), noise(q, (44, 44, 44), 35); streak = noise((X + .7 * Z, Y + .8 * Z, Z * .7 - .5 * Y), (3, 3, 34), 47)
for k, c in BASE.items(): rgb[sel(k)] = c
glow = sel("drum_glow", "coil_glow", "beads", "bolt_a", "bolt_b"); metal = ~glow & ~sel("sling", "grip", "hose")


def seg(poly):
    """Distancia al contorno de una pieza de perfil."""
    p = np.array(poly, float); d = np.full(len(C), 99.0)
    for a, b in zip(p, np.roll(p, -1, 0)): e = b - a; t = np.clip(((C - a[0]) * e[0] + (R - a[1]) * e[1]) / (e @ e + 1e-9), 0, 1); d = np.minimum(d, np.hypot(C - a[0] - e[0] * t, R - a[1] - e[1] * t))
    return d


def ink(mask, a=.88): over(mask, INK, a)
def seam(mask, c0, r0, c1, r1, w=1.8): e = np.array([c1 - c0, r1 - r0], float); t = np.clip(((C - c0) * e[0] + (R - r0) * e[1]) / (e @ e), 0, 1); d = np.hypot(C - c0 - e[0] * t, R - r0 - e[1] * t); ink(mask * line(d, w)); over(mask * line(np.abs((R - r0) - (C - c0) * (r1 - r0) / (c1 - c0 + 1e-6) - 2.6) if abs(c1 - c0) > abs(r1 - r0) else np.abs(C - c0 - 2.6), .7) * line(d, 5), (200, 190, 180), .35)


# ---- Luz pintada y manchas grandes
for k, c in BASE.items():
    s = sel(k) * metal; c = np.array(c, float); over(s * np.clip(n3 * 1.8 - .2, 0, 1), c * .72, .6); over(s * np.clip(-n3 * 1.8 - .2, 0, 1), np.minimum(c * 1.25 + 6, 255), .5); over(s * np.clip((up - .55) * 2.2, 0, 1), np.minimum(c * 1.45 + 14, 255), .55); over(s * np.clip((-up - .1) * 1.5, 0, 1), c * .45, .7)
rgb *= (1 + n2 * .06)[:, None]
# ---- Óxido: mucho en el cajón y la culata, poco en lo azul
amount = np.zeros(len(pos))
for k, v in {"receiver": .62, "top": .34, "stock": .42, "frame": .5, "butt": .16, "rail_up": .14, "rail_low": .20, "blue_up": .06, "blue_low": .14, "drum": .22, "handle": .1, "muzzle": .16, "core": .1, "collar": .08, "gold_bits": .1, "box_side": .1, "coils": .1}.items(): amount[sel(k)] = v
r_ = n1 + .55 * n2 + .35 * n3; over(np.clip((r_ - (1.15 - 1.5 * amount)) * 3.2, 0, 1) * (amount > 0), RUST, .78); over(np.clip((r_ - (1.5 - 1.5 * amount)) * 4, 0, 1) * (amount > 0), RUST_D, .8); over(np.clip((r_ - (1.42 - 1.5 * amount)) * 6, 0, 1) * np.clip(1 - (r_ - (1.42 - 1.5 * amount)) * 9, 0, 1) * (amount > 0), (182, 106, 62), .6)
# ---- Marcos: filo claro y línea de tinta que siguen el contorno
for k, w in (("butt", 13), ("stock", 11), ("receiver", 10), ("collar", 8), ("blue_up", 7), ("blue_low", 7), ("rail_up", 7), ("rail_low", 7), ("top", 7)):
    s = sel(k) * side; d = seg(SOLIDS[k][0]); c = np.array(BASE[k], float); over(s * line(d, w - 1.5), np.minimum(c * 1.28 + 8, 255), .45); ink(s * line(np.abs(d - w), 1.9), .85); over(s * line(np.abs(d - w - 3.0), 1.0), np.minimum(c * 1.6 + 12, 255), .45)
# ---- Uniones y detalles de cada parte
s = sel("receiver"); seam(s, 288, 398, 400, 398); seam(s, 300, 440, 400, 440, 1.0)
s = sel("stock") * side; seam(s, 170, 392, 238, 392); seam(s, 168, 352, 180, 392); ink(s * line(np.abs(R - 370), 7) * line(np.abs(C - 214), 30) * 0)
s = sel("butt"); [seam(s, 66, r, 166, r, 1.0) for r in (344, 470)]
s = sel("rail_low")
for c in (512, 540, 566, 700, 780): seam(s, c, 478, c + 12, 512, 1.2)
for c in range(612, 650, 10): ink(s * line(np.abs(C - c), 1.0) * (R > 514), .7)
s = sel("rail_up"); [seam(s * (R < 352), c, 322, c - 8, 352, 1.2) for c in (620, 742, 860)]
hollow = sel("rail_up", "rail_low") * (np.abs(X) < 16.6) * (C > 888) * (nor[:, 1] > -2) * (seg(SOLIDS["rail_up"][0]) > 1.0); over(sel("rail_up", "rail_low") * (np.abs(X) < 17.6) * (C > 891) * ((np.abs(R - 350) < 17.6) | (np.abs(R - 474) < 19.6)), HOLE, .92)
s = sel("core") * side
for h in (543, 592, 644, 698, 752): d = np.hypot(C - h, R - 409); over(s * line(d, 9.6), HOLE, .95); ink(s * line(np.abs(d - 11), 1.1)); over(s * line(np.abs(d - 13.4), .8) * (R > 409), IRON_L, .6)
over(sel("core") * (np.abs(X) < 42) * np.any([np.hypot(C - h, R - 409) < 11 for h in (543, 592, 644, 698, 752)], 0), HOLE)
seam(sel("core"), 470, 392, 872, 392, 1.0); seam(sel("core"), 470, 427, 872, 427, 1.0)
s = sel("collar"); go = sel("collar", "gold_bits"); over(go * np.clip((up - .3) * 2, 0, 1), (236, 200, 120), .5); seam(s * side, 440, 352, 484, 352); seam(s * side, 440, 432, 484, 432); over(s * (up > .6) * line(np.abs(X), 30) * line(np.abs(C - 474), 26), (56, 42, 34), .9); ink(s * (up > .6) * np.clip(line(np.abs(X), 33) * line(np.abs(C - 474), 29) - line(np.abs(X), 30.5) * line(np.abs(C - 474), 26.5), 0, 1))
over(sel("top") * (up > .6) * line(np.abs(X), 17) * line(np.abs(C - 372), 44), HOLE, .85); over(sel("top") * (up > .6) * np.clip(line(np.abs(X), 20.5) * line(np.abs(C - 372), 47.5) - line(np.abs(X), 17.5) * line(np.abs(C - 372), 44.5), 0, 1), IRON_L, .8)
# ---- Tambor: tapa con ventanas y nervios
s = sel("drum"); cap = np.abs(quv[:, 0] - 2) < .5; dc, dr = DRUM[1], DRUM[2]; ro = np.hypot(X - DRUM[0], R - dr); face = s * (np.abs(nor[:, 1]) > .7)
over(face, CAP, .6); over(face * line(np.abs(ro - 77), 1.3), INK, .9); over(face * line(np.abs(ro - 28), 1.4), INK, .9); over(face * line(np.abs(ro - 83), 3), IRON_L, .5); over(s * cap, (52, 46, 50), .9); over(s * cap * np.clip(n1 * 2, 0, 1), RUST, .5); over(face * (ro < 14), RUST_D, .9); ink(face * line(np.abs(ro - 15), 1.4))
wall = s * (np.abs(nor[:, 1]) < .5); [ink(wall * line(np.abs(np.abs(C - dc) - k), 1.1)) for k in (59, 82)]; over(wall * (np.abs(C - dc) < 58) * (ro < 90), (62, 58, 62), .7); over(wall * line(np.abs(np.abs(C - dc) - 73), 4) * np.clip(up + .4, 0, 1), IRON_L, .5)
# ---- Resto
s = sel("box_side"); ink(s * line(np.abs(C - 338), 9) * line(np.abs(R - 438), 1.6) * side); over(s & (quv[:, 0] > .5), (150, 146, 142)); 
s = sel("silver"); over(s * np.clip((up - .1) * 2, 0, 1), (226, 228, 232), .6); seam(s * side, 510, 366, 502, 390, 1.0); seam(s * side, 506, 420, 512, 446, 1.0)
s = sel("muzzle"); rr = np.hypot(X, R - AXIS); over(s * (rr < 19.6) * (C > 903), HOLE); [ink(s * line(np.abs(C - c), 1.2) * (rr > 24)) for c in (908, 938)]; over(s * (nor[:, 1] < -.6) * (rr > 21), IRON_L, .5)
s = sel("handle_grip"); ph = (C - HANDLE[0] + 43) % 10; ink(s * line(np.minimum(ph, 10 - ph) - .4, .9), .8)
s = sel("grip"); over(s * np.clip(n1 * 1.6, 0, 1), (40, 34, 34), .5); [seam(s * side, 170 + .0 * k, 550 - 16 * k, 258, 530 - 16 * k, 1.1) for k in range(5)]
s = sel("sling"); lea = s & (quv[:, 0] < .5); e = np.minimum(quv[:, 1], 1 - quv[:, 1]) if quv[lea][:, 1].max() <= 1.01 else 13 - np.abs(X); over(lea * np.clip(n1 * 1.6, 0, 1), (74, 46, 34), .6); over(lea * np.clip(-n1 * 1.6 - .1, 0, 1), (146, 104, 70), .5); wd = np.abs(X - np.interp(C, [176, 268, 380, 520, 648, 756], [0, 10, 14, 14, 8, 0])); ink(lea * line(np.abs(wd - 9.5), .9), .75); over(lea * np.clip(streak * 5 - 3.4, 0, 1), INK, .7)
[ink(lea * line(np.abs(C - c), 1.4)) for c in (232, 700)]; over(s & ~lea, (132, 128, 126))
s = sel("coils") & (quv[:, 0] > .5); over(s, COPPER); over(s * np.clip(up * 1.5, 0, 1), (232, 160, 104), .6); over(s * np.clip(-up * 1.5, 0, 1), (96, 48, 32), .7)
s = sel("hose"); ph = (Y % 7); ink(s * line(np.minimum(ph, 7 - ph), .8), .7)
# ---- Rayones, tornillos y cantos
over(metal * np.clip(streak * 6 - 4.6, 0, 1), INK, .8); over(metal * np.clip(-streak * 6 - 4.7, 0, 1), (196, 190, 184), .55)
for k, pts in {"receiver": [(302, 336), (302, 456), (390, 456)], "stock": [(140, 356), (140, 412)], "butt": [(80, 340)], "rail_low": [(480, 494), (596, 494), (672, 494), (850, 494)], "rail_up": [(560, 338), (680, 338), (800, 338)], "collar": [(500, 462), (500, 318)], "frame": [(130, 566), (238, 566)]}.items():
    s = sel(k) * side
    for c, r in pts: d = np.hypot(C - c, R - r); over(s * line(d, 4), IRON_L, .8); ink(s * line(np.abs(d - 4.6), 1.0)); ink(s * line(np.abs((C - c) + (R - r)), .8) * line(d, 3))
crease({k: (.10, .24) for k in SOLIDS}, {"blue_up": .3, "blue_low": .3, "collar": .3}, None)
over(sel("beads", "coil_glow") * np.clip((up - .3) * 1.6, 0, 1), (236, 252, 255), .8)
rgb[~glow] *= .92
warm(glow, 34)
save()
