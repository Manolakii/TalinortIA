"""Piezas del arma de Pipo: (triángulos, puntos de textura)."""
from base import SOLIDS
PARTS = {n: (650, 1.0) for n in SOLIDS}
PARTS.update({"collar": (900, 1.15), "core": (1500, 1.0), "blue_up": (600, 1.15), "blue_low": (600, 1.15), "rail_up": (800, .9), "rail_low": (900, .9), "grip": (500, 1.0), "frame": (700, .9), "handle": (0, .9), "handle_grip": (0, .8), "drum": (0, 1.0), "drum_glow": (0, .15), "box_side": (0, 1.0), "gold_bits": (0, 1.0), "silver": (0, 1.0), "muzzle": (0, 1.0), "hose": (0, .7),
              "sling": (0, .8), "coils": (0, .9), "coil_glow": (0, .15), "beads": (0, .15), "bolt_a": (0, .1), "bolt_b": (0, .1)})
SHADE = {n: 4 for n in PARTS if PARTS[n][0]}
FLAT = {}
TOL = 4.5
LEVEL = LINING = ()
GLOW = ()
# Materiales aparte que maneja pipo_gun_glow.gd: se prenden con la Racha de Cuartel.
EXTRA = {"Pipo_Energia": ("drum_glow", "coil_glow", "beads"), "Pipo_RayosA": ("bolt_a",), "Pipo_RayosB": ("bolt_b",)}
