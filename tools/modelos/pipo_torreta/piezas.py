"""Piezas de la torreta: (triángulos, puntos de textura)."""
PARTS = {n: (0, 1.0) for n in ("disc", "mast", "battery", "smallbat", "gear_low", "plate_ring", "head", "lens_ring", "plates", "exhaust", "mount", "barrel", "panel", "gears", "gear_a", "gear_b", "gear_top", "leg1", "leg2", "leg3", "leglow1", "leglow2", "leglow3")}
PARTS.update({"lens": (0, 1.2), "glow": (0, .4), "grille": (0, .8), "loops": (0, .8), "cables": (0, .5), "cables_low": (0, .5)})
SHADE, FLAT, TOL = {}, {}, 4.5
LEVEL = LINING = GLOW = ()
