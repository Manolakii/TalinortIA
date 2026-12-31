"""Medidas del Capitán Champaka: cómo se alinean sus cuatro dibujos. Los dos de costado vienen dados vuelta respecto del
frente (el brazo de hongos es el derecho), por eso llevan escala -1."""
# vista: (archivo, columna del centro, escala, [(fila en el dibujo, fila común)])
VIEWS = {
    "front": ("front.png", 513.0, 1.0, [(70, 68), (186, 185), (955, 962)]),
    "left": ("left.png", 496.0, -1.0, [(71, 68), (187, 185), (956, 962)]),
    "right": ("right.png", 521.0, -1.0, [(67, 68), (182, 185), (957, 962)]),
    "back": ("back.png", 510.0, 1.0, [(75, 68), (188, 185), (944, 958)]),
}
