"""Pinta el arma del Croco: chapas marfil con filo dorado y volutas, metal oscuro. python paint.py <modelo.npz> - <salida.png> [tamaño]"""
from base import *
import sys
from pincel import *

IVORY, SHADE_I, GOLD, GOLD_D, GOLD_L, DARK, HOLE = (236, 229, 214), (176, 170, 168), (206, 158, 80), (128, 84, 40), (246, 216, 146), (84, 78, 78), (34, 26, 24)
C, R = GX - Y, GY - (Z - ZH)                      # columna y fila en el dibujo
up_n = nor[:, 2]


def seg_dist(c, r, a, b):
    a, b = np.array(a, float), np.array(b, float); e = b - a; t = np.clip(((c - a[0]) * e[0] + (r - a[1]) * e[1]) / (e @ e), 0, 1); return np.hypot(c - a[0] - e[0] * t, r - a[1] - e[1] * t)


def edges(name, c, r):
    """Distancia al borde del contorno (sin contar el lomo de las medias cañas)."""
    poly, sec = PLATES[name]; q = np.array(poly, float); area = np.sum(q[:, 0] * np.roll(q[:, 1], -1) - np.roll(q[:, 0], -1) * q[:, 1]); d = np.full(len(c), 99.0)
    for a, b in zip(q, np.roll(q, -1, 0)):
        n = np.array([b[1] - a[1], a[0] - b[0]]) * np.sign(area); n /= np.linalg.norm(n) + 1e-9      # hacia afuera (fila crece hacia abajo)
        if (sec[0] == "up" and n[1] < -.72) or (sec[0] == "low" and n[1] > .72): continue
        d = np.minimum(d, seg_dist(c, r, a, b))
    return d


def d_end(name, c):
    q = np.array(PLATES[name][0], float); return np.minimum(c - q[:, 0].min(), q[:, 0].max() - c)


def scrolls(c, v, spots):
    """Volutas: distancia a espirales (columna, desarrollo de la media caña, radio, sentido, giro)."""
    d = np.full(len(c), 99.0)
    for sc, sv, rad, s, a0 in spots:
        x, y = c - sc, (v - sv) * s; ro = np.hypot(x, y); m = ro < rad * 2.2; th = np.arctan2(y[m], x[m]) + a0; best = np.full(m.sum(), 99.0)
        for k in range(-1, 3):
            t = (th % (2 * np.pi)) + 2 * np.pi * k; rr = rad * np.clip(t / (3.4 * np.pi), 0, 1.5) ** .9; ok = (t > .5) & (t < 3.6 * np.pi); best = np.where(ok, np.minimum(best, np.abs(ro[m] - rr)), best)
        d[m] = np.minimum(d[m], best)
    return d


ink = lambda mask, a=.92: over(mask, INK, a)
flat_ = np.zeros(len(pos), bool)


def gold(mask):
    """Dorado con brillo arriba y sombra abajo."""
    t = np.clip(up_n * .5 + .5, 0, 1); n = noise(q, (30, 14, 14), 3) * .5
    over(mask, GOLD); over(mask * np.clip((t + n * .3 - .62) * 3, 0, 1), GOLD_L, .75); over(mask * np.clip((.38 - t + n * .3) * 2.6, 0, 1), GOLD_D, .65)


# ---- Base: marfil con pinceladas, más frío abajo.
rgb[:] = IVORY
over(np.clip((.15 - up_n) * 1.1, 0, 1), SHADE_I, .75)
rgb *= (1 + noise(q, (18, 70, 18), 5) * .05 + noise(q, (6, 30, 6), 6) * .035)[:, None]
over(np.clip((up_n - .80) * 6, 0, 1) * (noise(q, (12, 90, 12), 9) > -.1), (252, 249, 240), .6)

for i, name in enumerate(names):
    s = part == i
    if name in PLATES:
        c, r = C[s], R[s]; d = edges(name, c, r); kind_, c0, ry, rz = PLATES[name][1] if PLATES[name][1][0] != "flat" else ("flat", 0, 0, 0); big = name in ("can_up", "can_low", "esc_up1", "esc_up2", "esc_low1", "esc_low2"); w = 9.5 if big else 7.5
        m = np.zeros(len(pos)); full = np.zeros(len(pos)); full[s] = 1
        band = np.zeros(len(pos)); band[s] = line(d, w); L = np.zeros(len(pos)); L[s] = line(np.abs(d - w - .8), 1.5)
        rim = np.zeros(len(pos)); rim[s] = line(np.abs(d - w * .45), .55)
        if kind_ != "flat":
            hw = flare(name, c); ang = np.arctan2(X[s] / hw, np.maximum((c0 - r) if kind_ == "up" else (r - c0), 0) / ry); v = ang * (hw + ry) / 2
            zone = np.zeros(len(pos)); bound = zone.copy(); sc = zone.copy()
            if name in ("esc_up2", "esc_low2", "rev_up", "rev_low", "can_up", "can_low"):                   # boca dorada con volutas
                f0, f1, R_ = {"esc": (858, 952, 17), "rev": (775, 846, 12), "can": (905, 1070, 24)}[name[:3]]; av = np.abs(v); lim = f0 + 34 * np.cos(av / 26.0 * (1 if name[:3] != "can" else .6)) * .5 + av * .22
                zone[s] = np.clip((c - lim) * 1.2, 0, 1); bound[s] = line(np.abs(c - lim), 1.7)
                k = R_ * 1.35; pts = [(f1 - R_ * 1.5, sv * k * 1.25, R_, sg, a) for sv, sg, a in ((1, 1, 0), (-1, -1, 0), (3.1, -1, 1.2), (-3.1, 1, 1.2), (4.9, 1, 0), (-4.9, -1, 0))] + [(f1 - R_ * 3.3, sv * k * 1.6, R_ * .72, sg, 2.2) for sv, sg in ((1.45, -1), (-1.45, 1), (3.3, 1), (-3.3, -1))]
                sc[s] = line(scrolls(c, v, pts), 1.15 if R_ < 15 else 1.5)
            elif name in ("esc_up1", "esc_low1", "sleeve", "rif_up1", "rif_low1"):                          # volutas sueltas junto al borde
                lo, hi = min(a for a, _ in PLATES[name][0]), max(a for a, _ in PLATES[name][0]); R_ = 11 if big else 7; ve = np.pi / 2 * (rz + ry) / 2 - 26 * (1 if big else .75)
                sc[s] = line(scrolls(c, v, [(lo + (hi - lo) * t, sg * ve, R_, sg * o, a) for sg in (1, -1) for t, o, a in ((.24, 1, 0), (.62, -1, 1.5))]), 1.5); gold(np.clip(sc, 0, 1)); sc *= 0
            gold(zone); ink(bound); over(sc, GOLD_D, .95)
        gold(band); ink(L); over(rim, GOLD_D, .45)
        if kind_ != "flat":                                                                                    # la cara plana, contra el rayo: metal oscuro con filo dorado
            sg = 1 if kind_ == "low" else -1; flat_f = np.zeros(len(pos)); lim = flare(name, c) - w; flat_f[s] = (up_n[s] * sg > .75) * np.clip((lim - np.abs(X[s])) * 1.2, 0, 1) * np.clip((d_end(name, c) - w) * 1.2, 0, 1)
            over(flat_f, DARK); ink(flat_f * (np.abs(np.abs(X) - np.interp(C, c[np.argsort(c)][::50], lim[np.argsort(c)][::50])) < 1.6) if len(c) > 100 else flat_f * 0)
        if name.startswith("esc") or name.startswith("can"):                                                   # el hueco de la boca
            c0_, ry_, sg = PLATES[name][1][1], PLATES[name][1][2], 1 if name.split("_")[1].startswith("up") else -1
            u_ = (c0_ - R) * sg; inn = full * (((X / np.maximum(flare(name, C), 1)) ** 2 + (np.maximum(u_, 0) / ry_) ** 2) < (.80 if name[:3] == "esc" else .84) ** 2) * (nor[:, 0] * X + nor[:, 2] * u_ * sg < 0) * (C > (895 if name[:3] == "esc" else 855))
            over(inn, DARK if name[:3] == "esc" else (92, 118, 132)); 
            if name[:3] == "esc": over(inn * np.clip((952 - C) / 30, 0, 1), HOLE, .9)
    elif name in ("grip", "esc_grip", "can_grip"):
        poly = np.array(SOLIDS[name][0], float); lo, hi = poly[:, 1].min(), poly[:, 1].max(); t = np.clip((R - lo) / (hi - lo), 0, 1); h = lambda f: f * s
        # Marco del largo del mango: t va de arriba a abajo siguiendo su inclinación.
        cen = np.array([[poly[np.argsort(np.abs(poly[:, 1] - y_))[:4], 0].mean(), y_] for y_ in np.linspace(lo, hi, 7)]); cc = np.polyval(np.polyfit(cen[:, 1], cen[:, 0], 2), R); u = C - cc; k = 1 if name != "can_grip" else 1.0
        cap = np.clip((R + (C - cc) * .55 - (hi - 38)) * .8, 0, 1); top = np.clip(((lo + 30) - R + np.maximum(u, 0) * .5) * .8, 0, 1)
        gold(h(np.maximum(cap, top))); ink(h(line(np.abs(R + (C - cc) * .55 - (hi - 38)), 1.6)) + h(line(np.abs((lo + 30) - R + np.maximum(u, 0) * .5), 1.6)))
        for y0, b in ((.36, .30), (.55, .34), (.73, .36)):                                                    # costillas doradas
            dd = np.abs((t - y0) * (hi - lo) + np.abs(u) * b * np.sign(u) * -1); gold(h(line(dd, 3.2) * (1 - cap) * (1 - top))); ink(h(line(np.abs(dd - 4.6), 1.1) * (1 - cap) * (1 - top)), .85)
        sw = np.abs(u - (np.sin(t * 3.1) * 22 - 14)); gold(h(line(sw, 4.0) * (1 - top) * (1 - cap))); ink(h(line(np.abs(sw - 5.4), 1.1) * (1 - top) * (1 - cap)), .85)
    elif name.endswith("stock"):
        c, r = C, R; p_ = np.array(SOLIDS[name][0], float); back = {"esc_stock": 71, "rif_stock": -20, "can_stock": 20}[name]; butt = c - np.interp(r, [420, 500, 560, 650], [back + 40, back + 38, back + 42, back + 48])
        gold(s * line(butt, 0)); ink(s * line(np.abs(butt), 1.7)); over(s * line(np.abs(butt + 9), .7), GOLD_D, .6)
        sp = {"esc_stock": [(133, 503, 15, 1, 0), (150, 590, 12, -1, 1)], "rif_stock": [(48, 540, 15, 1, 0)], "can_stock": [(82, 505, 14, 1, 0)]}[name]; ss = line(scrolls(C, R, sp), 2.0) * (np.abs(X) > 8) * s; gold(ss)
        sw = np.abs(R - np.interp(C, [back + 40, back + 80, back + 160, back + 220], [560, 505, 500, 455] if name == "esc_stock" else [600, 530, 505, 500])); gold(s * line(sw, 3.2) * (butt > 2) * (C < back + 215)); ink(s * line(np.abs(sw - 4.6), 1.0) * (butt > 2) * (C < back + 215), .85)
    elif "cheek" in name or "sight" in name or name in ("bits", "knob_top", "scope_gold", "rings"): gold(s)
    elif "dark" in name or "neck" in name:
        over(s, DARK); over(s * np.clip(up_n * 1.4 - .5, 0, 1), (128, 122, 120), .7); over(s * np.clip(-up_n, 0, 1), (48, 42, 42), .8)
        front = s * (nor[:, 1] < -.7); over(front, (62, 56, 56))
        for r_ in ({"rev_dark": (412, 515), "rif_dark": (398, 496), "fra_dark": (420, 516), "can_dark": (460,)}.get(name, ())): over(s * (np.hypot(X, R - r_) < 13.5) * (nor[:, 1] < .2) * (np.abs(nor[:, 1]) > -1), HOLE, .95 if name != "can_dark" else 0)
    elif name == "drum":
        a = np.arctan2(X, AXIS - R); ro = np.hypot(X, AXIS - R); sec = (a / (2 * np.pi) * 6) % 1 - .5; arc = sec * 45; tt = (C - 499) / 46
        over(s, (112, 104, 102)); body = s * (ro > 40)
        over(body, IVORY); edge = 1 - np.sqrt(np.clip(1 - np.abs(tt) ** 3.2, 0, 1)); dd = 19.5 - np.abs(arc) - edge * 24
        g_ = body * np.clip(5.5 - dd, 0, 1); gold(g_); ink(body * line(np.abs(dd - 6.5), 1.3)); gold(body * (np.abs(C - 499) > 44)); ink(body * line(np.abs(np.abs(C - 499) - 44), 1.0))
        fr = s * (nor[:, 1] < -.6); gold(fr * (ro > 34)); hol = np.min([np.hypot(X - 25 * np.sin(k), AXIS - R - 25 * np.cos(k)) for k in np.arange(6) * np.pi / 3], 0); over(fr * line(hol, 8), HOLE); over(s * (ro < 23) * (C > 540), HOLE, .8)
    elif name == "guard": over(s * np.clip((-nor[:, 2] - .2) * 2, 0, 1), SHADE_I, .6)
    elif name == "can_side":
        cc = C; e = np.minimum(np.abs(np.abs(X) - 0), 99); gold(s * np.maximum(np.clip((cc - 925) * .5, 0, 1), np.clip((652 - cc) * .5, 0, 1))); ink(s * (line(np.abs(cc - 922), 1.8) + line(np.abs(cc - 655), 1.8)))
        inn = s * ((nor[:, 0] * X) < -.35 * np.abs(X)); over(inn, (92, 118, 132))
    elif name == "can_tip": gold(s * np.clip((C - 392) * .5, 0, 1)); ink(s * line(np.abs(C - 390), 1.6))
    elif name == "scope":
        ink(s * line(np.abs(C - (1145 * .769 - 211)), 1.4), .7); over(s * (nor[:, 1] > .6) * (C < 340), (46, 64, 78))
    elif name == "knob": pass
say("chapas")
crease({k: (.10, .24) for k in ("rec_up", "rec_low", "sleeve", "grip", "esc_grip", "can_grip", "guard", "esc_stock", "rif_stock", "can_stock", *[n for n in PLATES])}, {}, None)
glass = sel("scope_gold") & (nor[:, 1] < -.6) & (np.hypot(X, R - (363 * .769 + 29)) < 33)
over(glass, (60, 120, 150)); over(glass & (np.hypot(X - 8, R - 300) < 9), (190, 232, 240), .8)
rgb[:] = rgb * .94
warm(np.zeros(len(pos), bool), 34)
save()
