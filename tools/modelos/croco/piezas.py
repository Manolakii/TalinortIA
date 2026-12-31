"""Piezas del Croco: (triángulos, 0 = como viene; cuántos puntos de textura recibe)."""
PARTS = {
    "head": (11000, 1.75), "gum": (0, .6), "belly": (2200, 1.0), "arm.L": (4200, 1.15), "arm.R": (4200, 1.15), "foot.L": (1700, 1.0), "foot.R": (1700, 1.0), "tail": (6500, .95),
    "crown": (1500, 1.1), "brim": (0, .95), "band": (0, 1.0), "kerchief": (0, 1.0), "knot": (0, 1.0), "ktip": (0, .9), "jacket": (7600, .95), "cuff.L": (1500, 1.0), "cuff.R": (1500, 1.0),
    "poncho": (0, .9), "fringe": (0, .5), "strip": (0, .8), "pants": (6500, .9), "boot.L": (3400, .95), "boot.R": (3400, .95), "glove.L": (2400, 1.1), "glove.R": (2400, 1.1),
    "tooth_up": (0, 1.4), "tooth_low": (0, 1.4), "eye.R": (0, 1.5), "cyber": (0, 1.5), "cybereye": (0, 2.6), "monocle": (0, 1.5), "lens": (0, 2.6), "crest": (0, .9), "claw_hand": (0, 1.1), "claw_foot": (0, 1.1),
    "belt_up": (0, .9), "belt_low": (0, 1.0), "shells": (0, 1.0), "metal": (0, 1.2), "spur.L": (0, 1.0), "spur.R": (0, 1.0), "astrap.L": (0, 1.0), "astrap.R": (0, 1.0), "holster": (0, .95), "cords": (0, .9), "bolas": (0, 1.2),
    "tracker": (0, 1.3), "tstraps": (0, 1.0)}
# Radio con que se alisa la luz de cada pieza (el material del juego corta en seco entre luz y sombra).
SHADE = {"head": 4.5, "arm": 5, "foot": 4, "tail": 5, "belly": 7, "crown": 6, "jacket": 6, "cuff": 5, "pants": 7, "boot": 5, "glove": 3.5}
FLAT = {"jacket": 5, "pants": 5, "boot": 3, "crown": 3, "cuff": 4, "belly": 4, "tail": 3, "arm": 2, "head": 1, "glove": 2}
LEVEL = ("belt_up", "belt_low", "astrap", "band", "tstraps")       # correas: luz pareja
LINING = ()
GLOW = ("cybereye", "lens", "bolas")                                # van en un material aparte, que brilla
