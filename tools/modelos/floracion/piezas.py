"""Piezas del jardín de la Floración: (triángulos, 0 = como viene; cuántos puntos de textura recibe)."""
PARTS = {"giant_cap": (6000, .75), "giant_stem": (4500, .75), "giant_bits": (0, .9), **{k: (0, 1.0) for k in ("FlorRosa", "FlorBlanca", "FlorAmarilla", "Campanitas", "HongosTurquesa", "HongosRosa", "Brote")}}
SHADE = {"giant_cap": 12, "giant_stem": 7}
FLAT = {"giant_cap": 4, "giant_stem": 4}
LEVEL = LINING = ()
TOL = 5.0
