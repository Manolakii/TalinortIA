"""Puntos del esqueleto que salen de la escultura: python bones.py <modelo.npz> <salida.npz>"""
import sys
from base import *
ANG, ROWS = np.array([-2.62, -2.0, -1.35, -.68, 0, .68, 1.35, 2.0, 2.62]), (480, 590, 700, 815)       # tiras del faldón (0 = atrás, + = su izquierda) y sus niveles
sk = np.zeros((9, 4, 3))
for j, r in enumerate(ROWS):
    w, f, b = (float(v) for v in section(np.asarray(zz(r)), CW, CF, CB))
    for i, a in enumerate(ANG):
        s, c = np.sin(a), np.cos(a); t = np.linspace(20, 260, 2000); d = shell((t * s, 2 + t * c, 0 * t), w, f, b, 2.15); k = t[np.argmin(np.abs(d))] - 4; sk[i, j] = (k * s, 2 + k * c, float(zz(r)))
np.savez(sys.argv[2], fing=np.array([[q for q, _ in f] for f in HAND]), thumb=np.array([q for q, _ in THUMB]), SHOULDER=SHOULDER, ELBOW=ELBOW, WRIST=WRIST, HIP=HIP, KNEE=KNEE, ANKLE=ANKLE, BALL=BALL, coat=sk, coat_ang=ANG, sleeve=SL_AX, sleeve_s=SL_S)
print("huesos listos")
