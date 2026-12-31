"""Piezas del General Pipo: (triángulos, 0 = como viene; cuántos puntos de textura recibe)."""
PARTS = {"head": (10500, 2.0), "locks": (0, .9), "suit": (5000, .8), "pants": (3600, .8), "collar": (2600, .8), "chest": (3000, 1.15), "belly": (2000, 1.2), "bands": (2200, 1.0), "back": (900, .5), "gorget": (1800, 1.2),
         "shoulder_r": (2600, 1.1), "patch": (1000, 1.2), "shoulder_l": (2600, 1.05), "brim_l": (1800, 1.1), "drape": (2200, 1.05), "hem": (1500, .9)}
SIDES = {"calf": (1300, .7), "boot": (2000, .95), "fore": (1300, .9), "glove": (3400, 1.1), "thigh": (1900, 1.0), "knee": (1500, 1.15), "shin": (2000, 1.05), "ankle": (700, .9), "cuffs": (1500, 1.0), "guard": (1100, 1.1), "backhand": (500, 1.1), "front_plate": (600, 1.2), "fin": (1000, 1.0),
         "cannon": (0, 1.0), "knuckles": (0, 1.0), "joints": (0, 1.0), "sole": (0, .7), "boot_straps": (0, .9)}
PARTS.update({f"{n}.{s}": v for n, v in SIDES.items() for s in "LR"})
PARTS.update({"eyes": (0, 2.2), "cyber": (0, 1.9), "lens": (0, 2.6), "cigar": (0, 1.8), "cup": (0, 1.0), "bars": (0, 1.0), "neckguard": (0, .8), "belt": (0, .95), "buckle": (0, 1.2), "pouches": (0, .95), "sling": (0, .8), "clasp": (0, 1.0), "sash": (0, .8), "gadget": (0, 1.3),
              "arm_strap": (0, .8), "studs": (0, 1.0), "wires": (0, .9), "pack": (0, .95), "fan": (0, 1.0), "hoses": (0, .8), "lamps": (0, 1.4)})
# Radio con que se alisa la luz de cada pieza (el material del juego corta en seco entre luz y sombra).
SHADE = {"head": 4.5, "suit": 8, "pants": 7, "collar": 6, "chest": 4, "belly": 4, "bands": 3.5, "back": 5, "gorget": 4, "shoulder_r": 5, "patch": 3.5, "shoulder_l": 5, "brim_l": 4, "drape": 5, "hem": 4, "calf": 6, "boot": 5, "fore": 5, "glove": 3.5, "thigh": 5, "knee": 4, "shin": 5, "ankle": 4, "cuffs": 2.5, "guard": 4, "backhand": 3, "front_plate": 3, "fin": 4}
FLAT = {"suit": 5, "pants": 5, "collar": 4, "chest": 2, "back": 3, "calf": 4, "boot": 3, "fore": 3, "glove": 2, "drape": 3, "thigh": 3, "shin": 3, "shoulder_r": 2, "shoulder_l": 2}
LEVEL = ("belt", "sling", "arm_strap", "hem")                         # correas: luz pareja
LINING = ()
TOL = 7.0
GLOW = ("lens", "lamps")                                              # van en un material aparte, que brilla
