"""Armas de Agucci: katana, vaina y subfusil, sobre la hoja de referencia del grupo. 1 unidad = 1 mm.
Cada arma va en su propio marco: X = costado, Z = hacia la punta (katana) o hacia arriba (subfusil), y el filo o el caño a -Y.
Para trabajar van una al lado de la otra (AT); el origen de cada una es la mano (en la vaina, el medio)."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "comun"))
from forma import *

ZH = 480.0
AT = {"k": -260.0, "v": 0.0, "s": 260.0}                       # corrimiento en X de cada arma
SAG, BLADE, B0 = 52.0, 735.0, 158.0                            # curva, largo de la hoja y dónde arranca
bend = lambda z: SAG * (np.clip(z - B0, 0, None) / BLADE) ** 2
KX, KY, KS = 615.0, 400.0, .42                                 # el subfusil se mide sobre su dibujo (columna, fila) x 0,42 mm
