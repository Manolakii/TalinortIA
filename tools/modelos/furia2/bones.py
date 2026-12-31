"""Puntos del esqueleto que salen de la escultura (Blender no trae scipy, así que se guardan aparte):
python bones.py <modelo.npz> <salida.npz>"""
import sys
from base import *
import body, garb

MODEL, OUT = sys.argv[1:3]
V = np.load(MODEL)["v"].astype(float)
# Faldones del chaleco: 9 tiras de 3 tramos. Ángulo 0 = atrás, crece hacia la izquierda de Tali.
ANG = np.array([-2.52, -2.02, -1.5, -.85, 0, .85, 1.5, 2.02, 2.52])
LEVELS = [zz(436), zz(484), zz(532), zz(588)]
chain = np.array([[garb.ring_point(a, float(z), -4.0) for z in LEVELS] for a in ANG])
w, yf, yb = garb.section(V[:, 2])
nx, ny = np.abs(V[:, 0]) / w, np.abs(V[:, 1] - (yf + yb) / 2) / ((yb - yf) / 2)
ang = np.arctan2(np.sign(V[:, 0]) * nx ** (1 / garb.POW), np.sign(V[:, 1] - (yf + yb) / 2) * ny ** (1 / garb.POW))
q, u = tail_curve(10)
tail = np.array([[np.interp(k * u[-1], u, q[:, i]) for i in range(4)] for k in (.03, .16, .31, .46, .61, .75, .88, 1.0)])
fing = np.array([[a for a, _ in pts] for pts in body.fingers()])
np.savez(OUT, ang=ang, chain=chain, chain_ang=ANG, levels=np.array(LEVELS, float), tail=tail, fing=fing, DOWN=DOWN, FWD=FWD, PALM=PALM,
         SHOULDER=SHOULDER, ELBOW=ELBOW, WRIST=WRIST, HIP=HIP, KNEE=KNEE, ANKLE=ANKLE, BALL=BALL)
