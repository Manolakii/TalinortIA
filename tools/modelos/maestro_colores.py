"""Pinta el modelo del Maestro Uwey (2026-12-29): se veía lavado de blanco porque la túnica, la barba
y las vendas eran de un crema casi blanco y liso. Baja esos tonos y agrega, como color por vértice,
los pliegues de la túnica, el ruedo sucio y las vetas de la barba. No toca la forma, los huesos ni
las animaciones.

Trabaja sobre el .glb ya exportado (no hace falta Blender) y se puede correr de nuevo sin problema:
    python tools/modelos/maestro_colores.py
Si se vuelve a exportar el modelo desde Blender, hay que correrlo otra vez.
"""
import json
import math
import os
import struct

PATH = os.path.join(os.path.dirname(__file__), "../../assets/models/characters/maestro/maestro_prueba.glb")
# Colores de base, en lineal (como los guarda el .glb).
BASE = {
    "Maestro_Tunica": (0.40, 0.365, 0.28),
    "Maestro_TunicaSucia": (0.17, 0.10, 0.055),
    "Maestro_Vendas": (0.36, 0.27, 0.17),
    "Maestro_Faja": (0.50, 0.27, 0.05),
    "Maestro_Barba": (0.66, 0.68, 0.66),
    "Maestro_Piel": (0.13, 0.40, 0.35),
    "Maestro_PielOscura": (0.07, 0.23, 0.21),
    "Maestro_Pantalon": (0.10, 0.085, 0.10),
    "Maestro_Madera": (0.30, 0.15, 0.065),
    "Maestro_MaderaOscura": (0.13, 0.065, 0.035),
}


def smooth(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3.0 - 2.0 * t)


def mix(a, b, t):
    return tuple(p + (q - p) * t for p, q in zip(a, b))


def robe(x, y, z):
    """Pliegues que se marcan hacia abajo; cuello, puños y ruedo oscuros. y = alto; +z = adelante."""
    angle = math.atan2(x, z)
    fold = 0.5 + 0.5 * math.sin(angle * 8.0 + 1.3 * math.sin(y * 5.0))
    depth = 0.35 + 0.5 * smooth(1.35, 0.7, y)
    color = mix((1.0, 1.0, 1.0), (0.30, 0.31, 0.40), depth * (1.0 - fold))
    trim = max(smooth(0.60, 0.52, y + 0.03 * math.sin(angle * 6.0)), smooth(1.40, 1.46, y),
               smooth(0.98, 0.93, y) * smooth(0.27, 0.30, abs(x)))
    return mix(color, (0.24, 0.17, 0.15), trim)


def beard(x, y, z):
    strand = 0.5 + 0.5 * math.sin(math.atan2(x, z) * 16.0 + y * 7.0)
    return mix((0.62, 0.68, 0.72), (1.0, 1.0, 1.0), strand)


def wraps(x, y, z):
    band = 0.5 + 0.5 * math.sin(y * 95.0)
    return mix((0.6, 0.55, 0.5), (1.0, 1.0, 1.0), band)


PAINT = {"Maestro_Tunica": robe, "Maestro_Barba": beard, "Maestro_Vendas": wraps}


def main():
    data = open(PATH, "rb").read()
    size = struct.unpack("<I", data[12:16])[0]
    doc = json.loads(data[20:20 + size])
    start = 20 + size + 8
    binary = bytearray(data[start:start + struct.unpack("<I", data[20 + size:24 + size])[0]])
    for material in doc["materials"]:
        if material["name"] in BASE:
            material["pbrMetallicRoughness"]["baseColorFactor"] = [*BASE[material["name"]], 1.0]
    for mesh in doc["meshes"]:
        for part in mesh["primitives"]:
            paint = PAINT.get(doc["materials"][part["material"]]["name"])
            if paint is None:
                continue
            where = doc["accessors"][part["attributes"]["POSITION"]]
            view = doc["bufferViews"][where["bufferView"]]
            offset = view.get("byteOffset", 0) + where.get("byteOffset", 0)
            stride = view.get("byteStride", 12)
            colors = bytearray()
            for i in range(where["count"]):
                r, g, b = paint(*struct.unpack_from("<3f", binary, offset + i * stride))
                colors += bytes([round(r * 255), round(g * 255), round(b * 255), 255])
            if "COLOR_0" in part["attributes"]:
                old = doc["bufferViews"][doc["accessors"][part["attributes"]["COLOR_0"]]["bufferView"]]
                binary[old["byteOffset"]:old["byteOffset"] + len(colors)] = colors
                continue
            while len(binary) % 4:
                binary.append(0)
            doc["bufferViews"].append({"buffer": 0, "byteOffset": len(binary), "byteLength": len(colors), "target": 34962})
            binary += colors
            doc["accessors"].append({"bufferView": len(doc["bufferViews"]) - 1, "componentType": 5121, "normalized": True,
                                     "count": where["count"], "type": "VEC4"})
            part["attributes"]["COLOR_0"] = len(doc["accessors"]) - 1
    while len(binary) % 4:
        binary.append(0)
    doc["buffers"][0]["byteLength"] = len(binary)
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    total = 12 + 8 + len(text) + 8 + len(binary)
    with open(PATH, "wb") as out:
        out.write(struct.pack("<4sII", b"glTF", 2, total))
        out.write(struct.pack("<I4s", len(text), b"JSON") + text)
        out.write(struct.pack("<I4s", len(binary), b"BIN\0") + binary)


main()
