"""Piezas del Capitán Champaka: (triángulos, 0 = como viene; cuántos puntos de textura recibe)."""
PARTS = {"head": (8500, 2.0), "sweater": (6500, .9), "vest": (6500, 1.0), "shorts": (4600, .9), "hat": (6500, 1.15), "sleeve.L": (4400, 1.0), "hand.L": (4200, 1.25), "arm.R": (15000, 1.15), "leg.L": (7000, 1.1), "leg.R": (8500, 1.1), "hem.L": (1300, .9), "hem.R": (1300, .9), "pad.R": (900, 1.1),
         "eyes": (0, 2.2), "collar": (0, 1.0), "belt": (0, .9), "loops": (0, .9), "buckle": (0, 1.2), "sling": (0, .9), "necklace": (0, 1.3), "band.L": (0, .9), "armhole.L": (0, .9), "armhole.R": (0, .7), "hat_caps": (0, 1.1), "hat_vines": (0, .8), "threads.R": (0, .8), "caps_up.R": (0, 1.15), "caps_chest": (0, 1.2), "caps_fore.R": (0, 1.1), "caps_sleeve.L": (0, 1.1), "caps_leg.L": (0, 1.0), "caps_leg.R": (0, 1.0)}
# Radio con que se alisa la luz de cada pieza (el material del juego corta en seco entre luz y sombra).
SHADE = {"head": 4.0, "sweater": 7, "vest": 6, "shorts": 7, "hat": 6, "sleeve": 6, "hand": 3.5, "arm": 5, "leg": 5, "hem": 5, "pad": 4}
FLAT = {"sweater": 5, "vest": 3, "shorts": 5, "hat": 4, "sleeve": 5, "arm": 4, "leg": 3, "hand": 2}
LEVEL = ("belt", "sling", "band", "armhole", "hem")                   # correas: luz pareja
LINING = ()
TOL = 7.0
