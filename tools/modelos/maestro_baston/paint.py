"""Pinta el bastón del Maestro: corteza marrón con vetas de tinta y vendas gastadas. python paint.py <modelo.npz> - <salida.png> [tamaño]"""
from base import *
import sys
from pincel import *

WOOD, WOOD_L, WOOD_D, WRAP, WRAP_L, WRAP_D, DIRT = (84, 62, 46), (126, 98, 72), (48, 34, 27), (124, 106, 82), (156, 138, 110), (80, 62, 48), (84, 62, 46)
fill({"wood": WOOD, "wrap_a": WRAP, "wrap_b": WRAP, "strips": WRAP}, {}, {}); up = nor[:, 2]; row, r, an, g = around(X, Y, Z); w = sel("wood"); v = sel("wrap_a", "wrap_b"); s = sel("strips")
n1, n2, n3 = noise(q, (20, 20, 20), 31), noise(q, (7, 7, 7), 33), noise(q, (40, 90, 40), 35)
over(w * np.clip(n3 * 1.7 - .1, 0, 1), WOOD_L, .55); over(w * np.clip(-n3 * 1.7 - .1, 0, 1), WOOD_D, .55); over(w * np.clip((up - .2) * 1.3, 0, 1), WOOD_L, .5); over(w * np.clip((-up - .05) * 1.5, 0, 1), WOOD_D, .7)
gr = noise((an * 15 + row * .06, row * 0, row), (3.4, 9, 62), 41); over(w * np.clip(gr * 5 - 1.9, 0, 1), INK, .85); over(w * np.clip(-gr * 5 - 2.0, 0, 1), WOOD_L, .55)
for c, k in KNOTS:
    o = unit(np.array([c[0], 0, c[2] - CURVE[TREE.query(c)[1]][2]])); e = c + o * k * .95; rel = pos - e; rr = np.sqrt(np.maximum((rel ** 2).sum(1) - (rel @ o) ** 2, 0)); near = w * (rel @ o > -k * .7) * (rr < k * 1.5); over(near * np.clip(1.4 - rr / (k * .8), 0, 1), WOOD_L, .55); over(near * line(rr, k * .28), INK, .95); [over(near * line(np.abs(rr - k * m), 1.3), INK, .85) for m in (.55, .95)]
over(w * np.clip((AXIS[0, 1] + 10 - Y) / 8, 0, 1), WOOD_L, .6); hol = np.linalg.norm((pos - AXIS[0, :3] + [0, 12, 0]) / [15.5, 24.5, 15.5], axis=1); over(w * np.clip((1.12 - hol) * 8, 0, 1), WOOD_D, .9); over(w * np.clip((row - 1130) / 30, 0, 1), WOOD_D, .5)
k_ = np.where(sel("wrap_a"), 0, 1); u = (row + 11 * np.sin(an + k_) + 4 * noise(q, (20, 20, 20), 3)) / 21.0; f = u - np.floor(u); over(v * np.clip(1 - f * 2.4, 0, 1), WRAP_L, .5); over(v * np.clip(f - .6, 0, 1) * 2.4, WRAP_D, .8); over(v * line(np.minimum(f, 1 - f) * 21, 1.5), INK, .92)
m = np.abs(row - 26 * np.sin(an + 2.1 + k_) - np.where(k_ == 0, sum(WRAPS[0]) / 2, sum(WRAPS[1]) / 2)); cr = v * (r > g + 5.5); over(cr * line(m, 12), WRAP_L, .55); over(v * line(np.abs(m - 13), 1.5), INK, .92)
over((v | s) * np.clip(n1 * 1.8 - .5, 0, 1), DIRT, .5); over((v | s) * np.clip(n2 * 3 - 1.7, 0, 1), WRAP_D, .7); ut = quv[:, 1] % 10; over(s * line(np.minimum(ut, 1 - ut) * 20, 1.3), INK, .85); over(s * np.clip(quv[:, 0] * 1.3 - .4, 0, 1), DIRT, .5)
crease({"wood": (.12, .34), "wrap_a": (.10, .3), "wrap_b": (.10, .3)}, {"wood": .3, "wrap_a": .2, "wrap_b": .2}, None)
warm(np.zeros(len(pos), bool), 26); save()
