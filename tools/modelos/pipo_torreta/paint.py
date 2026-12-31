"""Pinta la torreta: cada material con su óxido, sus cantos gastados y su tinta. python paint.py <modelo.npz> - <salida.png> [tamaño]"""
from base import *
import sys
from pincel import *
TONE = dict(iron=(112, 104, 100), steel=(168, 160, 150), rust=(134, 88, 66), belt=(138, 124, 108), brass=(170, 132, 78), red=(168, 54, 46), blue=(62, 94, 156), black=(40, 36, 38), yellow=(166, 134, 66), orange=(140, 98, 56), green=(82, 112, 66), glow=(90, 176, 240), olive=(128, 122, 72), violet=(112, 80, 104), patch=(150, 98, 72), gray=(132, 126, 126), hole=(32, 25, 25), cream=(170, 160, 140), glass=(255, 255, 255), redlamp=(214, 52, 42))
code = np.round(quv[:, 0]).astype(int); is_ = lambda *k: np.isin(code, [MAT[m] for m in k]); R = 950 - Z; up = nor[:, 2]
for k, c in TONE.items(): rgb[is_(k)] = c
n1, n2, n3 = noise(q, (18, 18, 18), 31), noise(q, (6, 6, 6), 33), noise(q, (42, 42, 42), 35); streak = noise((X + .6 * Z, Y + .7 * Z, Z * .8 - .5 * X), (2.6, 2.6, 28), 47); drip = noise(q, (5, 5, 44), 49)
live = is_("glow", "glass"); cab = is_("red", "blue", "black", "yellow", "green"); metal = ~live & ~cab & ~is_("hole", "redlamp")
c0 = rgb.copy()


def mul(mask, k, a): w = np.flatnonzero(mask > 0); t = (np.clip(mask[w], 0, 1) * a)[:, None]; rgb[w] = rgb[w] * (1 - t) + np.minimum(c0[w] * k + (8 if k > 1 else 0), 255) * t


mul(metal * np.clip(n3 * 1.8 - .1, 0, 1), .70, .65); mul(metal * np.clip(-n3 * 1.8 - .1, 0, 1), 1.26, .5); mul(~live * np.clip((up - .5) * 2, 0, 1), 1.42, .55); mul(~live * np.clip((-up - .1) * 1.5, 0, 1), .46, .7); rgb *= (1 + n2 * .06)[:, None]
r_ = n1 + .55 * n2 + .35 * n3; am = np.select([is_("rust", "patch"), is_("iron"), is_("steel", "gray", "brass", "belt"), is_("olive", "violet")], [.52, .36, .22, .16], 0.0); am = am + .10 * sel("exhaust", "barrel", "plates", "disc")
over(metal * np.clip((r_ - (1.2 - 1.5 * am)) * 3.2, 0, 1), (126, 72, 46), .7); over(metal * np.clip((r_ - (1.55 - 1.5 * am)) * 4, 0, 1), (78, 40, 30), .8); mul(metal * np.clip(drip * 3 - 1.6, 0, 1), .62, .5)
cold = sel("plates") & is_("steel") | sel("head") & is_("steel"); over(cold * np.clip(-n3 * 2.2 - .15 + n2 * .4, 0, 1), (96, 124, 128), .6)                      # restos de pintura celeste
# ---- Sombras de contacto, cantos y rincones
sh = shade_near(); over(sh * ~live, (52, 34, 36), .8)
o_, i_ = edges(); small = sel("cables", "cables_low", "lens", "glow"); m = metal & ~small
mul(m * np.clip(1 - np.abs(o_ - 2.6) / 1.8, 0, 1) * np.clip(.65 + n1, 0, 1), 1.62, .65); over(m * line(o_, .9), INK, .62); over(m * line(i_, 1.5), INK, .85); over(is_("hole") * 1.0, (30, 23, 24), .6)
over(metal * np.clip(streak * 6 - 4.7, 0, 1), INK, .75); mul(metal * np.clip(-streak * 6 - 4.8, 0, 1), 1.7, .5)
# ---- Dibujos propios
s = sel("battery") & is_("olive", "violet", "patch"); over(s * np.clip(streak * 4 - 2.4, 0, 1), (196, 186, 120), .4)
s = sel("loops") & is_("belt"); over(s * np.clip(n1 * 2, 0, 1), (74, 60, 54), .5)
s = sel("cables", "cables_low") & is_("belt", "black"); ph = (Z + X * .6) % 7; over(s * line(np.minimum(ph, 7 - ph), .8), INK, .6)
s = sel("smallbat") & is_("gray"); mul(s * line(np.abs(X + 78), 6), 1.7, .5)
# ---- Lente: vidrio con brillo (el juego le pone el color) y lucecitas
s = sel("lens"); d = np.hypot(X - LENS[0], Z - LENS[2]); rgb[s] = 235; over(s * np.clip((d - 24) / 18, 0, 1), (120, 120, 130), .8); over(s * line(np.abs(d - 27), 1.4), (255, 255, 255), .5); g = np.hypot((X - LENS[0] + 13) / 9, (Z - LENS[2] - 14) / 7); over(s * np.clip((1.1 - g) * 4, 0, 1), (255, 255, 255)); over(s * np.clip((-(Z - LENS[2]) - 8) / 26, 0, 1), (96, 96, 110), .5)
s = is_("glow"); over(s * (nor[:, 1] < -.6), (190, 230, 255), .8); s = is_("redlamp", "green") & sel("panel"); over(s * np.clip(up * 2, 0, 1), (255, 210, 190), .5)
rgb[~live] *= .96
warm(live, 32)
save()
