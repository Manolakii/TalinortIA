"""Piezas de Agucci: (triángulos, 0 = como viene; cuántos puntos de textura recibe)."""
PARTS = {
    "head": (2600, 1.9), "eyes": (0, 2.4), "mask": (1900, 1.35), "hood": (4200, 1.15), "collar": (0, .95), "cowl": (0, 1.0), "cape": (0, .8), "tunic": (3600, 1.0), "sash": (2200, 1.0), "trousers": (5200, .9), "loin": (0, .9), "skirt": (0, .8),
    "arm.L": (4600, 1.15), "arm.R": (4600, 1.15), "bracer.L": (1300, 1.1), "bracer.R": (1300, 1.1), "backhand.L": (500, 1.1), "backhand.R": (500, 1.1), "pad.L": (0, .95), "pad.R": (0, .95),
    "calf.L": (1500, .9), "calf.R": (1500, .9), "greave.L": (1700, 1.05), "greave.R": (1700, 1.05), "boot.L": (2600, 1.0), "boot.R": (2600, 1.0), "kneepad.L": (0, 1.1), "kneepad.R": (0, 1.1), "anklet.L": (0, 1.0), "anklet.R": (0, 1.0), "knee_straps": (0, .8),
    "straps": (0, .95), "belts": (0, .95), "thigh": (0, .9), "buckles": (0, 1.1), "pouches": (0, 1.0), "kunai": (0, 1.0)}
# Radio con que se alisa la luz de cada pieza (el material del juego corta en seco entre luz y sombra).
SHADE = {"head": 3.0, "mask": 4, "hood": 6, "tunic": 6, "sash": 3.5, "trousers": 6, "arm": 4, "bracer": 4, "backhand": 3, "calf": 4, "greave": 4, "boot": 4}
FLAT = {"hood": 3, "tunic": 4, "sash": 3, "trousers": 5, "arm": 3, "bracer": 2, "calf": 3, "greave": 2, "boot": 3, "mask": 2, "head": 1, "backhand": 1}
LEVEL = ("belts", "straps", "thigh", "knee_straps")
LINING = ()
GLOW = ()
DRAPE = {"cape": 34, "cowl": 14}
