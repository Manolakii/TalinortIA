"""Medidas del General Pipo: cómo se alinean sus cuatro dibujos. El de costado es uno solo, espejado: la forma vale para
los dos lados, pero la hombrera de cuero es la derecha y la cara sin lente, la izquierda."""
# vista: (archivo, columna del centro, escala, [(fila en el dibujo, fila común)])
VIEWS = {
    "front": ("ref_front.png", 509.0, 1.0, [(54, 64), (950, 960)]),
    "left": ("ref_A.png", 490.0, 1.0, [(54, 64), (950, 960)]),
    "right": ("ref_B.png", 533.0, 1.0, [(54, 64), (950, 960)]),
    "back": ("ref_back.png", 508.0, 1.0, [(54, 64), (951, 960)]),
}
