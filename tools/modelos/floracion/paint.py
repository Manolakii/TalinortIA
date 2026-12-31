"""Pinta el jardín de la Floración: python paint.py <modelo.npz> - <salida.png> [tamaño]. Colores vivos pero suaves: nada de
naranja (avisos enemigos) ni de violeta (sombra); el verde agua es el de la curación."""
import sys, os
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "comun"))
from pincel import *
import parts
Z0 = Z.copy(); up = nor[:, 2]; n1, n2, n3 = noise(q, (16, 16, 16), 31), noise(q, (5, 5, 5), 33), noise(q, (40, 40, 40), 35); code, vv = quv[:, 0], quv[:, 1]
mixc = lambda a, b, t: np.array(a, np.float32) * (1 - t[:, None]) + np.array(b, np.float32) * t[:, None]


def paint(w, c): rgb[w] = np.broadcast_to(c, (w.sum(), 3)) if np.ndim(c) == 1 else c


# ---- Sombrero gigante
w = sel("giant_cap"); r, a, R, u, dr = parts.cap_shape(X, Y); top = (up > .05) | (u > .985); t = np.clip(u, 0, 1)
paint(w, mixc((62, 132, 124), (132, 184, 166), np.clip(t ** 2.2 + .12 * n3, 0, 1))[w]); over(w * np.clip(n1 * 1.8 - .3, 0, 1), (84, 158, 146), .5); over(w * np.clip(-n1 * 1.8 - .4, 0, 1), (44, 104, 104), .45); st_ = noise((a * 60, u * 60, u * 0), (2.0, 26, 9), 5); over(w * np.clip(st_ * 3 - 1.0, 0, 1) * np.clip(t * 1.5 - .4, 0, 1), (48, 108, 106), .55); over(w * np.clip(-st_ * 3 - 1.2, 0, 1) * np.clip(t * 1.5 - .4, 0, 1), (168, 210, 190), .45)
over(w * np.clip((u - .93) / .04, 0, 1), (186, 204, 176), .7); sd = parts.spots(X, Y); over(w * top * np.clip(1 - sd / 1.5, 0, 1), (206, 206, 182)); over(w * top * np.clip(1 - sd / 1.5, 0, 1) * np.clip(-n1 * 2 - .2, 0, 1), (172, 184, 162), .7); over(w * top * line(np.abs(sd - 1.0), 1.5), (30, 62, 62), .85)
lo = w & ~top & (up < .05); g_ = np.abs(((a / (2 * np.pi) * 76) % 1) - .5) * 2; paint(lo, mixc((58, 84, 78), (170, 178, 150), np.clip(g_ * 1.3 - .15, 0, 1))[lo]); over(lo * np.clip(1 - t * 1.6, 0, 1), (48, 70, 66), .8); over(lo * line(np.abs(u - .97) * 150, 2.0), (30, 52, 50), .8)
# ---- Tallo
w = sel("giant_stem"); fib = noise((np.arctan2(X, -Y) * 40, Z * .3, X * 0), (3.4, 22, 9), 7); paint(w, mixc((122, 112, 92), (178, 168, 138), np.clip(Z / 190 + .25 * n3, 0, 1))[w]); over(w * np.clip(fib * 2.6 - .5, 0, 1), (204, 196, 166), .6); over(w * np.clip(-fib * 2.8 - .7, 0, 1), (78, 66, 54), .65); over(w * np.clip((26 - Z) / 26 + n1 * .5, 0, 1), (78, 88, 58), .6); over(w * np.clip((Z - 200) / 30, 0, 1), (84, 92, 80), .7)
# ---- Piecitas por código
bits = ~sel("giant_cap", "giant_stem"); fam = np.floor(code / 10).astype(int)
CAP = {3: ((66, 132, 122), (138, 184, 164)), 4: ((166, 88, 104), (212, 154, 150)), 6: ((96, 112, 88), (158, 164, 126))}
for k, (c0, c1) in CAP.items():
    w = bits & (fam == k); p = code - 10 * k; c = mixc(c1, c0, np.clip((p - 1) * 1.2 + .25 * n2, 0, 1)); un = mixc((82, 92, 82), (182, 176, 150), np.clip(np.abs(((vv / 3.4) % 1) - .5) * 4 - .8, 0, 1)); sm = mixc((150, 146, 122), (192, 186, 158), np.clip(n1 + .5, 0, 1))
    paint(w & (p >= 1) & (p < 2.6), c[w & (p >= 1) & (p < 2.6)]); paint(w & (p < 1), un[w & (p < 1)]); paint(w & (p >= 2.6), sm[w & (p >= 2.6)]); over(w * (p >= 1) * (p < 2.4) * np.clip((noise(q, (5.5, 5.5, 5.5), 83) - .34) * 7, 0, 1), (218, 216, 194), .85 if k != 6 else 0); over(w * line(np.abs(p - .99) * 13, .9) * (p < 2.6), INK, .75)
PETAL = {100: ((168, 78, 104), (222, 164, 176)), 110: ((172, 174, 142), (222, 222, 206)), 120: ((158, 142, 62), (212, 202, 128)), 130: ((72, 116, 168), (152, 190, 212)), 230: ((118, 120, 98), (196, 192, 162))}
for k, (c0, c1) in PETAL.items():
    w = bits & (np.abs(code - k - .45) < .5); p = np.clip((code - k) / .9, 0, 1); paint(w, mixc(c0, c1, np.clip(p * 1.35 - .1 + .12 * n2, 0, 1))[w]); e = np.abs(vv - 10 * (vv > 5)) if k < 130 else np.zeros_like(vv)
    if k < 130: over(w * line(e * 6, .8), c0, .8); over(w * np.clip((e - .8) * 5, 0, 1), c1, .5)
    else: over(w * line(np.abs(((vv / 3) % 1) - .5) * 8, .8), c0, .55)
    over(w * np.clip((p - .93) * 20, 0, 1), (240, 238, 226), .5)
w = bits & (np.abs(code - 200.45) < .5); p = np.clip((code - 200) / .9, 0, 1); e = np.abs(vv - 10 * (vv > 5)); paint(w, mixc((56, 92, 50), (112, 142, 76), np.clip(p + .25 * n1, 0, 1))[w]); over(w * line(e * 7, .9), (152, 176, 112), .8); over(w * np.clip(np.sin((p * 34 - e * 5)) * 2 - 1.2, 0, 1), (46, 78, 44), .5); over(w * np.clip((e - .82) * 6, 0, 1), (136, 160, 96), .6)
w = bits & (np.abs(code - 210) < .3); paint(w, mixc((70, 98, 56), (116, 140, 80), np.clip(n1 * .8 + .4, 0, 1))[w]); w = bits & (np.abs(code - 220) < .3); paint(w, mixc((178, 160, 84), (120, 96, 52), np.clip(n2 * 1.5 + .2, 0, 1))[w])
over(np.clip((-up - .1) * 1.2, 0, 1) * ~lo, INK, .32); over(bits * np.clip((14 - Z) / 20, 0, 1), INK, .35)
crease({"giant_cap": (.12, .4), "giant_stem": (.10, .34)}, {"giant_stem": .2, "giant_cap": .12}); over(shade_near(20, .7), (24, 40, 36), .75); warm(np.zeros(len(pos), bool), 22); save()
