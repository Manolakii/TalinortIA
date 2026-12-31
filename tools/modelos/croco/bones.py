"""Puntos del esqueleto que salen de la escultura (Blender no trae scipy): python bones.py <modelo.npz> <salida.npz>"""
import sys
from base import *
import body, garb
V = np.load(sys.argv[1])["v"].astype(float)
i = np.interp(np.linspace(0, 1, 8), np.linspace(0, 1, 8), [2, 18, 36, 54, 72, 89, 105, 119]).astype(int)
a, g, dist = garb.poncho_grid()
np.savez(sys.argv[2], tail=TAIL_C[i], fing=np.array([[q for q, _ in f] for f in HAND["fingers"]]), thumb=np.array([q for q, _ in THUMB]), lip=np.array(sorted(body.LIP), float),
         SHOULDER=SHOULDER, ELBOW=ELBOW, WRIST=WRIST, HIP=HIP, KNEE=KNEE, ANKLE=ANKLE, BALL=BALL)
print("huesos listos")
