"""Medidas del Mercenario Croco: cómo se alinean sus cuatro dibujos (el Croco es asimétrico: no se espeja ninguno)."""
# vista: (archivo, columna del centro, escala, [(fila en el dibujo, fila común)])
VIEWS = {
    "front": ("ref_front.png", 525.0, 1.0, [(63, 63), (152, 152), (468, 468), (770, 770), (890, 890), (950, 958)]),
    "left": ("ref_left.png", 470.0, .968, [(52, 63), (137, 152), (215, 222), (300, 308), (400, 402), (470, 468), (528, 530), (650, 642), (790, 772), (912, 892), (968, 960)]),
    "right": ("ref_right.png", 599.0, 1.0, [(62, 63), (150, 152), (474, 468), (776, 768), (900, 890), (962, 960)]),
    "back": ("ref_back.png", 504.5, 1.0, [(62, 63), (150, 148), (474, 468), (772, 768), (900, 890), (961, 960)]),
}
