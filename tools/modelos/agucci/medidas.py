"""Medidas de Agucci: cómo se alinean sus cuatro dibujos. El de costado es uno solo, espejado: manda la forma, no los detalles."""
# vista: (archivo, columna del centro, escala, [(fila en el dibujo, fila común)])
VIEWS = {
    "front": ("ref_front.png", 510.0, 1.0, [(74, 89), (945, 960)]),
    "left": ("ref_right.png", 478.0, 1.0, [(75, 89), (945, 960)]),
    "right": ("ref_left.png", 545.0, 1.0, [(75, 89), (945, 960)]),
    "back": ("ref_back.png", 513.5, 1.0, [(76, 89), (944, 960)]),
}
