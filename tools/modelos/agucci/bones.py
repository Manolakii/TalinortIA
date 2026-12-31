"""Puntos del esqueleto que salen de la escultura (Blender no trae scipy): python bones.py <modelo.npz> <salida.npz>"""
import sys
from base import *
import garb
cape = np.array([[garb.cape_at(np.array(u), np.array(float(r)), 0.0) for r in (252, 372, 480, 590, 720)] for u in (.86, .5, .14)])
np.savez(sys.argv[2], fing=np.array([[q for q, _ in f] for f in HAND["fingers"]]), thumb=np.array([q for q, _ in THUMB]), cape=cape, SHOULDER=SHOULDER, ELBOW=ELBOW, WRIST=WRIST, HIP=HIP, KNEE=KNEE, ANKLE=ANKLE, BALL=BALL)
print("huesos listos")
