"""Esqueleto, pesos y animaciones de Agucci. Sin abrir Blender:
blender -b --factory-startup -P rig.py -- <modelo.npz> <huesos.npz> <textura.png> <salida.glb> [copia.blend]"""
import os
HERE = os.path.dirname(os.path.abspath(__file__)); COMUN = os.path.join(HERE, "..", "comun")
S, TITLE = 2.0 / 871.0, "Agucci"
exec(open(os.path.join(COMUN, "rig.py"), encoding="utf-8").read())
exec(open(os.path.join(HERE, "esqueleto.py"), encoding="utf-8").read())
finish((), (os.path.join(HERE, "anims.py"),))
exec(open(os.path.join(HERE, "armas.py"), encoding="utf-8").read())
