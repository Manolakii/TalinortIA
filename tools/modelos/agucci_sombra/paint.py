"""Pinta la Sombra consumida: python paint.py <modelo.npz> <dibujos alineados del Agucci normal> <salida.png> [tamaño].
Lo que comparte con el Agucci normal lo pinta el paint.py de él; acá se agrega la sombra, el pelo, los ojos y las grietas."""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, "..", "agucci"))
src = open(os.path.join(HERE, "..", "agucci", "paint.py"), encoding="utf-8").read()
src = src.replace("BASE = {", 'BASE = {"hair": (58, 44, 38), "claw_hand": (50, 46, 50), "arm_spikes": (50, 46, 50), "backspikes": (50, 46, 50), "claw_foot": (50, 46, 50), "leg_spikes": (50, 46, 50), ')
a, b = src.index("# ---- Capucha"), src.index("# ---- Cara"); src = src[:a] + "hd = trim = inside = np.zeros(len(pos))\n" + src[b:]                       # no hay capucha
src = src.replace("noise(q, (6, 6, 34)", "noise(q, (6, 6, 34)").replace("\ncrease({", "\nshadow_()\ncrease({"); src = src[:src.rindex("save()")]
SHADOW, DEEP, LIT, EDGE_, GROOVE = (43, 38, 42), (33, 28, 32), (68, 62, 68), (98, 90, 97), (30, 25, 28)


def shadow_():
    """Carne de sombra: negro cálido con vetas claras y surcos de tinta. Nunca del todo negra, para que se lea en el juego."""
    s = sel("claw_hand", "arm_spikes", "backspikes", "boot", "claw_foot", "leg_spikes").astype(np.float32); al = sel("arm") & (X > 0); ar_ = sel("arm") & (X < 0); f_ = np.arctan2(Y - E1[1], ax - E1[0]); lim = L2 + 10 + 12 * np.sin(f_ * 5) + 3 * noise(q, (9, 9, 9), 71); s = np.maximum(s, al); s = np.maximum(s, ar_ * np.clip(lim / 1.5, 0, 1) * (t1 > .8)); m3 = [ax, Y, Z]
    over(s, SHADOW); big = noise(q, (16, 16, 50), 61); fine = noise(q, (5, 5, 30), 62); over(s * np.clip(big * 2.4 - .3, 0, 1), DEEP, .75); over(s * np.clip(-big * 2.4 - .4, 0, 1), LIT, .55); over(s * np.clip(fine * 3 - 1.4, 0, 1), GROOVE, .85); over(s * np.clip(-fine * 3 - 1.5, 0, 1), EDGE_, .6)
    for who, sd, sz in ((sel("arm"), 21, (11, 11, 40)), (sel("boot"), 33, (12, 12, 44))):                    # la tinta en los mismos surcos que la escultura
        v1 = np.abs(noise(m3, sz, sd)); v2 = np.abs(noise(m3, tuple(k * .55 for k in sz), sd + 9)); over(who * s * np.clip(1.5 - v1 * 16, 0, 1), GROOVE, .95); over(who * s * np.clip(1.2 - v2 * 16, 0, 1), GROOVE, .7); over(who * s * np.clip(1 - np.abs(v1 - .16) * 16, 0, 1), EDGE_, .45)
    sp = sel("claw_hand", "arm_spikes", "backspikes", "claw_foot", "leg_spikes"); t_ = quv[:, 1]; over(sp * np.clip(1 - t_ * 3.2, 0, 1), DEEP, .8); over(sp * np.clip(t_ * 1.6 - .5, 0, 1), LIT, .55); over(sel("claw_hand", "claw_foot") * np.clip(t_ * 2 - .7, 0, 1), (146, 134, 134), .6)
    over(ar_ * line(np.abs(lim), 1.6) * (t1 > .8), INK, .9); over(ar_ * np.clip(1 + lim / 9, 0, 1) * (lim < 0) * (t1 > .8), (112, 66, 66), .6)
    over(sel("collar") * (quv[:, 1] < 5), NAVY); over(sel("collar") * (quv[:, 1] < 5) * np.clip(st * 3 - 1.4, 0, 1), INK, .5); over(sel("collar") * (quv[:, 1] < 5) * line((.5 - np.abs(quv[:, 0] - .5)) * 60, 1.8), INK, .8)
    over(sel("mask"), (52, 46, 48), .75); over(sel("mask") * np.clip(noise(q, (8, 8, 20), 73) * 3 - 1.3, 0, 1), INK, .7); over(sel("mask") * np.clip(-noise(q, (12, 12, 24), 74) * 3 - 1.2, 0, 1), (98, 90, 94), .5)
    cp = sel("cape") * (quv[:, 1] < 5); over(cp * np.clip((cr - 520) / 170, 0, 1) * np.clip(.75 + noise(q, (20, 20, 60), 75), 0, 1), (50, 46, 50), .8)
    # Pelo: mechones oscuros con puntas y brillo castaño.
    h_ = sel("hair"); lk = h_ * (quv[:, 0] > 8); over(h_, (56, 42, 36)); over(sel("hair") * (quv[:, 0] < 8), (34, 23, 20)); over(lk * np.clip(1 - t_ * 2.4, 0, 1), (32, 21, 18), .85); hs = noise(q, (4, 4, 18), 76); over(lk * np.clip(hs * 3 - .9, 0, 1), INK, .75); over(lk * np.clip(-hs * 3 - 1.0, 0, 1) * np.clip(nor[:, 2] + .4, 0, 1), (122, 94, 78), .7); over(lk * np.clip(1 - np.abs(t_ - .5) * 5, 0, 1) * np.clip(nor[:, 2] * 1.5 - .2, 0, 1), (112, 86, 72), .5)
    # Cara: sin la sombra de la capucha, con ceño, ojeras, grietas de sombra y cicatrices.
    fa = sel("head"); over(fa, SKIN); over(fa * np.clip((ax - 30) / 12, 0, 1) * (Y < 0), (178, 126, 106), .5); over(fa * np.clip((row - 192) / 5, 0, 1), (46, 40, 42)); over(fa * np.clip((118 + .10 * ax - row) / 6, 0, 1), (70, 46, 40), .75)
    ear = fa * (ax > 37) * (Y > -24); over(ear * np.clip(1 - np.hypot((Y + 9) / 5, (row - 168) / 9), 0, 1) * 2, (150, 92, 78), .8)
    el_ = np.hypot((ax - EYE[0]) / 14, (Z - EYE[2]) / 10); front = fa * (Y < EYE[1] + 12); over(front * np.clip(1.7 - el_, 0, 1), (120, 48, 44), .85); over(front * np.clip(1.25 - el_, 0, 1) * 2, (62, 22, 24), .8)
    br_ = np.abs((row - 153.5) + .27 * (ax - 16)); over(front * line(br_ - 2.0 + .06 * np.abs(ax - 18), 1.6) * (ax > 4.5) * (ax < 32), (26, 16, 15)); over(front * line(np.abs(ax - 3.2 - .12 * (row - 148)), .8) * (row > 138) * (row < 157), (112, 62, 54), .9)
    g_ = rnd(17); src_ = np.array([27.0, 152.0]); xy = np.stack([X, row], 1); cd = np.full(len(pos), 99.0, np.float32)
    for a_ in np.linspace(-2.5, .75, 8):                                                                                      # grietas alrededor del ojo izquierdo
        p_ = src_ + np.array([np.cos(a_), np.sin(a_)]) * 7; an_ = a_
        for k_ in range(5):
            n_ = p_ + np.array([np.cos(an_), np.sin(an_)]) * g_.uniform(4, 7); e_ = n_ - p_; tt = np.clip(((xy - p_) @ e_) / (e_ @ e_), 0, 1); cd = np.minimum(cd, np.linalg.norm(xy - p_ - tt[:, None] * e_, axis=1) + k_ * .24); p_ = n_; an_ += g_.uniform(-.75, .75)
    over(front * line(cd, 1.35), (30, 18, 22), .95); over(front * line(np.abs(cd - 1.7), .6), (146, 84, 78), .6)
    for x0, r0, x1, r1 in ((-22, 176, -12, 171), (-9, 128, -3, 140)): a_, e_ = np.array([x0, r0], float), np.array([x1 - x0, r1 - r0], float); tt = np.clip(((xy - a_) @ e_) / (e_ @ e_), 0, 1); over(front * line(np.linalg.norm(xy - a_ - tt[:, None] * e_, axis=1), .8), (150, 78, 68), .9)
    u2, w2_ = ax - EYE[0], Z - EYE[2]; sl = np.abs(w2_ + .5 - .10 * u2) - 3.5 * np.sqrt(np.clip(1 - (u2 / 9.2) ** 2, 0, 1)); over(front * line(np.abs(sl), 1.5) * (np.abs(u2) < 10.5), (24, 8, 10), .95)
    ey = sel("eyes"); re = np.hypot(ax - EYE[0] + .5, (Z - EYE[2] - .2) * 1.5); over(ey, (228, 26, 30)); over(ey * np.clip((5.2 - re) / 2.4, 0, 1), (255, 96, 70)); over(ey * np.clip((3.0 - re) / 1.2, 0, 1), (255, 236, 214))
    say("sombra")


src = src.replace('"arm": (.09, .18)', '"arm": (.10, .30), "hair": (.10, .22)').replace("warm(sel(\"eyes\"), 27)", "warm(sel(\"eyes\"), 27)")
sys.argv[0] = os.path.join(HERE, "..", "agucci", "paint.py"); exec(compile(src, "agucci/paint.py", "exec"), globals()); save()
