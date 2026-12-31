"""Puntos del esqueleto de la torreta: python bones.py <modelo.npz> <salida.npz>"""
import sys
from base import *
np.savez(sys.argv[2], turn=TURN, head=HEAD, barrel=BARREL, gear_a=GEAR_A, gear_b=GEAR_B, gear_top=GEAR_TOP, gear_low=GEAR_LOW, mast=A(0, 0, 742), leg=np.array([[leg_at(i, *k) for k in (KNUCKLE, KNEE, FOOT)] for i in range(3)]), dirs=np.array([leg_dir(i) for i in range(3)]))
print("huesos listos")
