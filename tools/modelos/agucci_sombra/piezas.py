"""Piezas de la Sombra consumida: (triángulos, 0 = como viene; cuántos puntos de textura recibe)."""
PARTS = {
    "head": (2600, 1.9), "eyes": (0, 2.4), "mask": (1900, 1.35), "hair.cap": (900, 1.0), "hair.locks": (0, 1.05), "collar": (0, .95), "cowl": (0, 1.0), "cape": (0, .8), "tunic": (3400, 1.0), "sash": (2200, 1.0), "trousers": (3600, .9), "loin": (0, .9), "skirt": (0, .8),
    "arm.L": (6400, 1.1), "arm.R": (5600, 1.1), "claw_hand.L": (0, 1.1), "claw_hand.R": (0, 1.1), "arm_spikes.L": (0, .8), "arm_spikes.R": (0, .8), "backspikes": (0, .8), "boot.L": (6000, .95), "boot.R": (6000, .95), "claw_foot.L": (0, 1.0), "claw_foot.R": (0, 1.0), "leg_spikes.L": (0, .75), "leg_spikes.R": (0, .75),
    "pad.R": (0, .95), "straps": (0, .95), "belts": (0, .95), "thigh": (0, .9), "buckles": (0, 1.1), "pouches": (0, 1.0), "kunai": (0, 1.0)}
SHADE = {"head": 3.0, "mask": 4, "hair": 5, "tunic": 6, "sash": 3.5, "trousers": 6, "arm": 3.0, "boot": 3.0}
FLAT = {"tunic": 4, "sash": 3, "trousers": 5, "arm": 3, "boot": 3, "mask": 2, "head": 1, "hair": 2}
LEVEL = ("belts", "straps", "thigh")
LINING = ()
GLOW = ("eyes",)
DRAPE = {"cape": 34, "cowl": 14}
