"""Puntos del esqueleto de Stewie: python bones.py <modelo.npz> <salida.npz>"""
import sys
from base import *
np.savez(sys.argv[2], SHO=SHO, ELB=ELB, WRI=WRI, PAW=PAW, HIP=HIP, KNEE=KNEE, ANK=ANK, SOLE=SOLE, NECK=np.array([D(0, 534, 366), D(0, 409, 324), D(0, 300, 306), D(0, 90, 300)]), HINGE=HINGE, CHIN=D(0, 130, 450), TAIL=np.array(TAIL), TOP=float(np.load(sys.argv[1])["v"][:, 2].max()))
print("huesos listos")
