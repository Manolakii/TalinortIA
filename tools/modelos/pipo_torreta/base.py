"""Medidas de la torreta de Pipo: el mástil en el origen, X a su izquierda, Y hacia atrás; filas del dibujo (piso en la 950).
Cada pieza lleva en q[0] su material (ver MAT), que después usa la pintura."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "comun"))
from forma import *

MAT = dict(iron=0, steel=1, rust=2, belt=3, brass=4, red=5, blue=6, black=7, yellow=8, orange=9, green=10, glow=11, olive=12, violet=13, patch=14, gray=15, hole=16, cream=17, glass=18, redlamp=19)
A = lambda x, y, r: np.array([x, y, 960.0 - r - 10.0], float)      # el dibujo tiene el piso en 950 y el taller en 960
X_, Y_, Z_ = np.eye(3)
TURN = A(0, 0, 402); HEAD = A(28, 20, 390); BARREL = A(-112, 0, 265); GEAR_TOP = A(-97, 24, 186); GEAR_A, GEAR_B = A(118, 52, 282), A(121, -14, 322); LENS = A(33, -92, 215); GEAR_LOW = A(-52, 98, 766)
LEG_A = [np.radians(a) for a in (58, -58, 180)]                     # adelante a los dos lados y atrás
def leg_dir(i): return np.array([np.sin(LEG_A[i]), -np.cos(LEG_A[i]), 0.0])
def leg_at(i, d, r): return A(0, 0, r) + leg_dir(i) * d
KNUCKLE, KNEE, FOOT = (86, 766), (140, 852), (208, 928)
