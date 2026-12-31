"""Esqueleto y animaciones de la torreta. Cada pieza va entera a un hueso. Sin abrir Blender:
blender -b --factory-startup -P rig.py -- <modelo.npz> <huesos.npz> <textura.png> <salida.glb> [copia.blend]
El hueso "turn" no se anima: lo gira el juego para apuntar. Su material Torreta_Lente toma el color del jugador."""
import os
HERE = os.path.dirname(os.path.abspath(__file__)); COMUN = os.path.join(HERE, "..", "comun")
S, TITLE = 1.4 / 868.0, "Torreta"
exec(open(os.path.join(COMUN, "rig.py"), encoding="utf-8").read())
V[:, 2] -= 10; z = V[:, 2]                           # el dibujo tiene el piso en la fila 950
# Los cantos vivos separan los puntos y el contorno del juego se abriría ahí: la luz se acerca un poco a la normal promedio.
_, same = np.unique(np.round(V, 2), axis=0, return_inverse=True); same = same.reshape(-1); av = np.stack([np.bincount(same, L[:, i]) for i in range(3)], 1)[same]; av /= np.linalg.norm(av, axis=1, keepdims=True) + 1e-9; L = L * .5 + av * .5; L /= np.linalg.norm(L, axis=1, keepdims=True) + 1e-9
pt = lambda k, o=(0, 0, 0): tuple(np.array(h[k], float) - [0, 0, 10] + np.array(o, float))
BONES.update({"root": (None, (0, 0, 0), (0, 0, 60)), "mast": ("root", pt("mast"), pt("mast", (0, 0, 80))), "turn": ("mast", pt("turn"), pt("turn", (0, 0, 50))), "head": ("turn", pt("head"), pt("head", (0, 0, 60))),
              "barrel": ("head", pt("barrel"), pt("barrel", (0, -80, 0))), "gear": ("head", pt("gear_a"), pt("gear_a", (30, 0, 0))), "gear_b": ("head", pt("gear_b"), pt("gear_b", (30, 0, 0))), "gear_top": ("head", pt("gear_top"), pt("gear_top", (30, 0, 0))), "gear_low": ("mast", pt("gear_low"), pt("gear_low", (-13.5, 26.7, 0))), "loops": ("head", (0, 60, 610), (0, 90, 610))})
LEGS = h["leg"].astype(float) - [0, 0, 10]; DIRS = h["dirs"].astype(float)
for i in range(3): BONES[f"leg.{i + 1}"] = ("mast", tuple(LEGS[i, 0]), tuple(LEGS[i, 1])); BONES[f"leg_low.{i + 1}"] = (f"leg.{i + 1}", tuple(LEGS[i, 1]), tuple(LEGS[i, 2]))
start_weights()
for b, ks in {"mast": ("disc", "mast", "battery", "smallbat", "cables_low"), "gear_low": ("gear_low",), "turn": ("plate_ring",), "head": ("head", "lens_ring", "lens", "glow", "grille", "plates", "exhaust", "mount", "panel", "gears", "cables"), "barrel": ("barrel",), "gear": ("gear_a",), "gear_b": ("gear_b",), "gear_top": ("gear_top",), "loops": ("loops",),
              **{f"leg.{i}": (f"leg{i}",) for i in (1, 2, 3)}, **{f"leg_low.{i}": (f"leglow{i}",) for i in (1, 2, 3)}}.items(): put(isin(*ks), b, 1.0)
finish(("lens", "glow"), (os.path.join(HERE, "anims.py"),), energy=1.0, poses=False, glow_name="Torreta_Lente")
