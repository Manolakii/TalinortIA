"""Esqueleto, pesos y animaciones de la Sombra consumida: los mismos del Agucci normal, con las garras abiertas. Sin abrir Blender:
blender -b --factory-startup -P rig.py -- <modelo.npz> <huesos.npz> <textura.png> <salida.glb> [copia.blend]"""
import os
HERE = os.path.dirname(os.path.abspath(__file__)); COMUN, AG = os.path.join(HERE, "..", "comun"), os.path.join(HERE, "..", "agucci")
S, TITLE = 2.0 / 871.0, "AgucciSombra"
exec(open(os.path.join(COMUN, "rig.py"), encoding="utf-8").read())
exec(open(os.path.join(AG, "esqueleto.py"), encoding="utf-8").read())
finish(("eyes",), (os.path.join(AG, "anims.py"),), energy=2.2)
exec(open(os.path.join(AG, "armas.py"), encoding="utf-8").read())
