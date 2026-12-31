"""Puntos del esqueleto que salen de la escultura: python bones.py <modelo.npz> <salida.npz>"""
import sys
from base import *
np.savez(sys.argv[2], fing=np.array([[q for q, _ in f] for f in HAND["fingers"]]), thumb=np.array([q for q, _ in THUMB]), fing_r=np.array([[q for q, _ in f] for f in HAND_R]), thumb_r=np.array([q for q, _ in THUMB_R]), SHOULDER=SHOULDER, ELBOW=ELBOW, WRIST=WRIST, HIP=HIP, KNEE=KNEE, ANKLE=ANKLE, BALL=BALL)
print("huesos listos")
