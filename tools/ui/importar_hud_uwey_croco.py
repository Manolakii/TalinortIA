"""Recorta las piezas del HUD del Maestro Uwey y del Croco (dibujos del grupo, 2026-12-31).

Uso: python tools/ui/importar_hud_uwey_croco.py <carpeta "piezas Uwey"> <imagen del HUD del Croco>

- Uwey: las piezas vienen sueltas sobre magenta; se saca el fondo y se guardan en assets/ui/hud/maestro.
  Los kanjis van a assets/textures/kanji, a 512 px.
- Croco: vino el panel entero armado. Se recorta cada pieza, se borran los textos y se rellena el cuero
  de atrás con su propia textura. Va a assets/ui/hud/croco.

Necesita numpy, scipy, scikit-image y Pillow. Las imágenes originales no se suben: son del grupo.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi
from scipy.sparse import coo_matrix
from scipy.sparse.linalg import spsolve
from skimage.restoration import inpaint_biharmonic

OUT = "assets/ui/hud/%s/%s.png"
KANJI_OUT = "assets/textures/kanji/%s.png"
SS = 4  # suavizado de los recortes


def save(rgba, state, name, width=None):
    image = rgba if isinstance(rgba, Image.Image) else Image.fromarray(np.clip(rgba, 0, 255).astype(np.uint8), "RGBA")
    if width and image.width > width:
        image = resize(image, (width, round(image.height * width / image.width)))
    path = OUT % (state, name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    image.save(path, optimize=True)
    print(path, image.size)


def resize(image, size):
    """Achica sin que el color de lo transparente ensucie los bordes."""
    a = np.asarray(image, float)
    alpha = a[..., 3:] / 255.0
    pre = Image.fromarray((a * np.concatenate([alpha] * 3 + [np.ones_like(alpha)], -1)).astype(np.uint8), "RGBA")
    b = np.asarray(pre.resize(size, Image.LANCZOS), float)
    out = b.copy()
    out[..., :3] = np.where(b[..., 3:] > 0, b[..., :3] * 255.0 / np.maximum(b[..., 3:], 1), 0)
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA")


def polygon(shape, points):
    """Máscara 0-1 con borde suave."""
    big = Image.new("L", (shape[1] * SS, shape[0] * SS), 0)
    ImageDraw.Draw(big).polygon([(x * SS, y * SS) for x, y in points], fill=255)
    return np.asarray(big.resize((shape[1], shape[0]), Image.BOX), float) / 255.0


def circle(shape, cx, cy, r):
    y, x = np.mgrid[0:shape[0], 0:shape[1]]
    return np.clip(r - np.hypot(x + 0.5 - cx, y + 0.5 - cy) + 0.5, 0, 1)


def rounded(shape, box, r):
    big = Image.new("L", (shape[1] * SS, shape[0] * SS), 0)
    ImageDraw.Draw(big).rounded_rectangle([v * SS for v in box], r * SS, fill=255)
    return np.asarray(big.resize((shape[1], shape[0]), Image.BOX), float) / 255.0


def over(top, bottom):
    ta, ba = top[..., 3:] / 255.0, bottom[..., 3:] / 255.0
    a = ta + ba * (1 - ta)
    rgb = (top[..., :3] * ta + bottom[..., :3] * ba * (1 - ta)) / np.maximum(a, 1e-6)
    return np.concatenate([rgb, a * 255.0], -1)


def flat(shape, color, mask):
    out = np.zeros(shape[:2] + (4,))
    out[..., :3] = color
    out[..., 3] = mask * 255.0
    return out


# --- Uwey ---

def unkey(rgb):
    """Saca el magenta, también el que se mezcla con los brillos."""
    p = rgb.astype(float)
    spill = np.minimum(p[..., 0], p[..., 2]) - p[..., 1]
    alpha = 1.0 - np.clip((spill - 14.0) / 226.0, 0, 1)
    alpha[alpha < 0.06] = 0
    color = (p - (1 - alpha[..., None]) * np.array([255.0, 0, 255.0])) / np.maximum(alpha[..., None], 0.05)
    color = np.clip(color, 0, 255)
    # Lo que quede rosado en los bordes.
    limit = color[..., 1] + 10
    color[..., 0] = np.where(spill > 14, np.minimum(color[..., 0], limit), color[..., 0])
    color[..., 2] = np.where(spill > 14, np.minimum(color[..., 2], limit), color[..., 2])
    return np.concatenate([color, alpha[..., None] * 255.0], -1)


def cut(rgba, box, pad=4):
    x0, y0, x1, y1 = box
    piece = rgba[y0:y1, x0:x1]
    ys, xs = np.where(piece[..., 3] > 20)
    return piece[max(ys.min() - pad, 0):ys.max() + pad, max(xs.min() - pad, 0):xs.max() + pad]


def backed(frame, color, inset):
    """Le pone fondo oscuro a un marco hueco (barras)."""
    h, w = frame.shape[:2]
    mask = rounded((h, w), (inset, inset, w - inset, h - inset), inset)
    y = np.linspace(0.75, 1.25, h)[:, None, None]
    back = flat((h, w), color, mask)
    back[..., :3] *= y
    return over(frame, back)


def lined(frame, edge, opening=0.095, color=(16, 12, 10)):
    """Línea oscura entre el marco y el ícono, que el juego dibuja un 9% más adentro."""
    h, w = frame.shape[:2]
    out = rounded((h, w), (edge, edge, w - edge, h - edge), edge)
    inner = rounded((h, w), (w * opening, h * opening, w * (1 - opening), h * (1 - opening)), 5)
    return over(frame, flat((h, w), color, np.clip(out - inner, 0, 1)))


def uwey(folder):
    sheet = unkey(np.asarray(Image.open(os.path.join(folder, "Gemini_Generated_Image_fe248ea9e9b75894.jpeg")).convert("RGB")))
    boxes = {"panel": (60, 60, 1380, 840), "ring": (1440, 60, 2030, 780), "coin": (2160, 130, 2490, 410),
             "flame": (2270, 480, 2450, 780), "health_bg": (70, 870, 1380, 1030), "health_fill": (90, 1050, 1360, 1155),
             "special_bg": (70, 1190, 1380, 1316), "special_fill": (90, 1336, 1360, 1436),
             "slot": (1470, 930, 1960, 1420), "slot_ready": (1990, 850, 2640, 1450)}
    p = {k: cut(sheet, v) for k, v in boxes.items()}
    ring = p["ring"]
    # Centro y radio del hueco del aro, para HudThemes ("ring_inner").
    hole = ring[..., 3] < 128
    lab, _ = ndi.label(hole)
    core = lab == lab[int(ring.shape[0] * 0.58), ring.shape[1] // 2]
    ys, xs = np.where(core)
    k = 300.0 / ring.shape[1]
    print("ring_inner maestro:", round(xs.mean() * k), round(ys.mean() * k), round(np.sqrt(core.sum() / np.pi) * k))
    save(p["panel"], "maestro", "panel", 640)
    save(ring, "maestro", "ring", 300)
    save(p["coin"], "maestro", "coin", 110)
    save(p["flame"], "maestro", "flame", 64)
    save(backed(p["health_bg"], (10, 34, 38), 12), "maestro", "health_bg", 840)
    save(backed(p["special_bg"], (18, 20, 24), 10), "maestro", "special_bg", 840)
    for name in ("health_fill", "special_fill"):
        fill = p[name][8:-8, 8:-8].copy()
        fill[..., 3] = 255
        if name == "special_fill":
            fill[..., :3] = np.clip(fill[..., :3] * 1.5 + 12, 0, 255)  # las almas juntadas se tienen que ver
        save(fill, "maestro", name, 830)
    save(lined(p["slot"], 14), "maestro", "slot", 240)
    # El brillo del marco "listo" ya lo hace el juego (late): queda solo el marco.
    ready = p["slot_ready"].copy()
    body = ndi.binary_fill_holes((ready[..., :3].mean(-1) < 150) & (ready[..., 3] > 200))
    lab, n = ndi.label(ndi.binary_opening(body, iterations=3))
    ys, xs = np.where(lab == 1 + np.argmax(ndi.sum(body, lab, range(1, n + 1))))
    y0, y1, x0, x1 = ys.min() - 8, ys.max() + 9, xs.min() - 8, xs.max() + 9
    save(lined(ready[y0:y1, x0:x1], 24), "maestro", "slot_ready", 260)
    for i, name in enumerate(["icono_baston", "icono_kanji", "icono_salto", "icono_tortuga"]):
        icon = Image.open(os.path.join(folder, "uwey_%s.png" % name)).convert("RGBA")
        side = min(icon.size)
        x, y = (icon.width - side) // 2, (icon.height - side) // 2
        square = Image.new("RGBA", (side, side), (20, 16, 12, 255))
        square.alpha_composite(icon.crop((x, y, x + side, y + side)))
        save(square, "maestro", "icon_%d" % i, 256)
    save(Image.open(os.path.join(folder, "uwey_retrato.png")).convert("RGBA"), "maestro", "portrait", 256)
    os.makedirs(os.path.dirname(KANJI_OUT), exist_ok=True)
    for name in ["ataque_rojo", "reflejo_verde", "remolino_azul", "alma_negro"]:
        for tone in ["blanco", "tinta"]:
            image = Image.open(os.path.join(folder, "kanji", "kanji_%s_%s.png" % (name, tone))).convert("RGBA")
            # El color de lo transparente, igual al del trazo: sin halos al achicarse.
            a = np.asarray(image).copy()
            a[a[..., 3] == 0, :3] = 255 if tone == "blanco" else 20
            Image.fromarray(a, "RGBA").resize((512, 512), Image.LANCZOS).save(KANJI_OUT % ("%s_%s" % (name, tone)), optimize=True)


# --- Croco ---

CX, CY = 177.5, 317.5  # el retrato
PANEL = (38, 158, 1126, 802)


def leather(rgb, mask):
    """Rellena `mask` con el cuero de alrededor: la sombra se continúa y el grano sale de un pedazo limpio."""
    step = 4
    h, w = [n // step for n in mask.shape]
    small = np.stack([ndi.zoom(ndi.gaussian_filter(rgb[..., c], 3), 1 / step, order=1)[:h, :w] for c in range(3)], -1)
    hole = ndi.maximum_filter(mask, 5)[::step, ::step][:h, :w] > 0.02
    index = -np.ones((h, w), int)
    ys, xs = np.where(hole)
    index[ys, xs] = np.arange(len(ys))
    rows, cols, data = [], [], []
    b = np.zeros((len(ys), 3))
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        ny, nx = np.clip(ys + dy, 0, h - 1), np.clip(xs + dx, 0, w - 1)
        inside = hole[ny, nx]
        rows += list(np.where(inside)[0]); cols += list(index[ny, nx][inside]); data += [-1.0] * int(inside.sum())
        b[~inside] += small[ny, nx][~inside]
    rows += list(range(len(ys))); cols += list(range(len(ys))); data += [4.0] * len(ys)
    matrix = coo_matrix((data, (rows, cols)), shape=(len(ys),) * 2).tocsc()
    solved = small.copy()
    for c in range(3):
        solved[ys, xs, c] = spsolve(matrix, b[:, c])
    smooth = np.stack([ndi.zoom(solved[..., c], step, order=1) for c in range(3)], -1)
    full = np.zeros_like(rgb)
    full[:smooth.shape[0], :smooth.shape[1]] = smooth[:rgb.shape[0], :rgb.shape[1]]
    full[..., 0] = np.minimum(full[..., 0], 100)
    full[..., 1] = np.minimum(full[..., 1], full[..., 0] * 0.64)  # sin el verde del cartel de al lado
    full[..., 2] = np.minimum(full[..., 2], full[..., 0] * 0.44)
    patch = rgb[246:300, 712:892].mean(-1)
    amount = (patch - ndi.gaussian_filter(patch, 14)).std()
    rng = np.random.default_rng(7)
    grain = np.zeros(rgb.shape[:2])
    for size, weight in ((1.0, 0.45), (3.0, 0.7), ((3.0, 16.0), 0.7), (11.0, 0.6)):
        noise = ndi.gaussian_filter(rng.standard_normal(rgb.shape[:2]), size)
        grain += noise / noise.std() * weight
    full += (grain / grain.std() * amount * 0.9)[..., None] * np.array([1.0, 0.8, 0.65])
    return rgb * (1 - mask[..., None]) + full * mask[..., None]


def cutout(rgb, box, keep, grow=2):
    """Recorta un dibujo con contorno negro de adentro de `box`. `keep`: qué píxeles son del dibujo."""
    x0, y0, x1, y1 = box
    part = rgb[y0:y1, x0:x1]
    mask = ndi.binary_closing(np.pad(keep(part), 6), iterations=3)
    mask = ndi.binary_fill_holes(mask)[6:-6, 6:-6]
    lab, n = ndi.label(mask)
    sizes = ndi.sum(mask, lab, range(1, n + 1))
    mask = np.isin(lab, 1 + np.where(sizes > sizes.max() * 0.04)[0])
    mask = ndi.binary_dilation(mask, iterations=grow)
    alpha = np.clip(ndi.gaussian_filter(mask.astype(float), 0.7) * 1.6 - 0.3, 0, 1)
    ys, xs = np.where(alpha > 0.05)
    out = np.concatenate([part, alpha[..., None] * 255.0], -1)
    return out[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def croco(path):
    rgb = np.asarray(Image.open(path).convert("RGB"), float)
    shape = rgb.shape[:2]
    # Silueta del panel: todo lo que no es el gris del fondo.
    bg = np.median(rgb[:90].reshape(-1, 3), 0)
    near = np.abs(rgb - bg).max(-1) < 15
    lab, _ = ndi.label(near)
    outside = np.isin(lab, np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]])))
    outside &= near
    alpha = 1 - np.clip(ndi.gaussian_filter(ndi.binary_dilation(outside).astype(float), 0.7), 0, 1)

    # Aro, con la espuela, el adorno y las etiquetas.
    def at(points):
        return polygon(shape, [(x / 3 + 30, y / 3 + 105) for x, y in points])
    ring = circle(shape, CX, CY, 134.5) - circle(shape, CX, CY, 104.0)
    inside = circle(shape, CX, CY, 104.0)
    # Afuera del aro (entre las sogas) se ve el panel: ahí no va.
    outer = circle(shape, CX, CY, 134.5) - circle(shape, CX, CY, 130.0)
    rope = np.clip((rgb.mean(-1) - 95) / 30, 0, 1)
    y, x = np.mgrid[0:shape[0], 0:shape[1]]
    rope[(x > CX + 100) & (np.abs(y - CY) < 45)] = 0  # ahí ya empieza la barra de vida
    ring -= outer * (1 - np.clip(ndi.gaussian_filter(ndi.maximum_filter(rope, 5), 0.6), 0, 1))
    extras = [at([(455, 28), (594, 156), (618, 154), (618, 262), (292, 262), (294, 154), (322, 156)]),
              at([(36, 92), (214, 92), (214, 178), (258, 224), (258, 248), (226, 290), (170, 252), (128, 276), (36, 220)]),
              at([(246, 912), (298, 922), (300, 1012), (298, 1152), (212, 1140), (224, 1004), (246, 1002)]),
              at([(660, 858), (724, 908), (746, 946), (762, 1074), (698, 1100), (674, 974), (694, 958)])]
    for extra in extras:
        ring = np.maximum(ring, extra)
    ring = np.clip(ring - inside, 0, 1) * alpha
    box = (30, 108, 320, 500)
    piece = np.concatenate([rgb, ring[..., None] * 255.0], -1)[box[1]:box[3], box[0]:box[2]]
    print("ring_inner croco:", CX - box[0], CY - box[1], round(106.0 * 0.96, 1))
    save(piece, "croco", "ring")
    portrait = rgb[round(CY - 106):round(CY + 106), round(CX - 106):round(CX + 106)]
    save(np.concatenate([portrait, np.full(portrait.shape[:2] + (1,), 255.0)], -1), "croco", "portrait")

    # Íconos. La definitiva trae "0%" escrito arriba: se borra.
    icons = [(144, 527, 304, 692), (366, 527, 526, 692), (588, 527, 748, 692), (809, 504, 1011, 692)]
    for i, (x0, y0, x1, y1) in enumerate(icons):
        part = rgb[y0:y1, x0:x1].copy()
        if i == 3:
            tx0, ty0, tx1, ty1 = 884 - x0, 0, 934 - x0, 527 - y0
            zone = part[ty0:ty1, tx0:tx1]
            text = ndi.binary_dilation((zone.min(-1) > 120) | (zone.max(-1) < 26), iterations=3)
            mask = np.zeros(part.shape[:2], bool)
            mask[ty0:ty1, tx0:tx1] = text
            part = inpaint_biharmonic(part / 255.0, mask, channel_axis=-1) * 255.0
        side = min(part.shape[:2])
        ox = (part.shape[1] - side) // 2
        part = part[:side, ox:ox + side]
        save(np.concatenate([part, np.full((side, side, 1), 255.0)], -1), "croco", "icon_%d" % i)

    rgb = rgb.copy()
    rgb[484:504, 884:936] = rgb[484:504, 942:994]  # la punta del "0%" sobre el marco

    def frame(box, hole, r):
        x0, y0, x1, y1 = box
        part = rgb[y0:y1, x0:x1]
        h, w = part.shape[:2]
        mask = rounded((h, w), (0, 0, w, h), 9) - rounded((h, w), [hole[0] - x0, hole[1] - y0, hole[2] - x0, hole[3] - y0], r)
        return np.concatenate([part, np.clip(mask, 0, 1)[..., None] * 255.0], -1)
    save(lined(frame((131, 513, 318, 706), (143, 526, 305, 693), 4), 11), "croco", "slot")
    save(lined(frame((793, 487, 1028, 709), (808, 499, 1012, 693), 4), 13), "croco", "slot_ready")

    # Vida: la punta izquierda está tapada por el aro, así que es la derecha dada vuelta.
    x0, y0, x1, y1 = 670, 306, 1036, 372
    half = np.concatenate([rgb[y0:y1, x0:x1], alpha[y0:y1, x0:x1, None] * 255.0], -1)
    outline = polygon(half.shape[:2], [(0, 2), (356, 2), (364, 10), (364, 56), (356, 64), (0, 64)])
    half[..., 3] *= outline
    hole = polygon(half.shape[:2], [(0, 11), (350, 11), (357, 18), (357, 48), (350, 55), (0, 55)])
    for tone, name in (((12, 34, 22), "health_bg"), ((20, 24, 30), "special_bg")):
        side = over(flat(half.shape, tone, hole), half)
        # El tramo del medio del marco es liso: se repite la punta de cada lado.
        side[:, :200] = side[:, 100:300].mean(1, keepdims=True) * 0.5 + side[:, :200] * 0.5
        side[..., :3] = np.where(hole[..., None] > 0.5, np.array(tone, float), side[..., :3])
        save(np.concatenate([side[:, ::-1], side], 1), "croco", name)
    swirl = rgb[318:361, 474:1022]
    fill = np.concatenate([swirl[:, :160][:, ::-1], swirl], 1)
    solid = np.full(fill.shape[:2] + (1,), 255.0)
    save(np.concatenate([fill, solid], -1), "croco", "health_fill")
    light = fill.mean(-1, keepdims=True)  # la del Contrato y el Riel, del celeste de sus armas
    save(np.concatenate([np.clip(light * np.array([0.62, 1.05, 1.4]) + 10, 0, 255), solid], -1), "croco", "special_fill")

    save(cutout(rgb, (896, 243, 966, 304), lambda p: (p[..., 0] > 150) & (p[..., 0] - p[..., 2] > 60)), "croco", "coin")
    for i, box in enumerate([(362, 391, 470, 437), (610, 391, 695, 437), (820, 391, 992, 437)]):
        def gun(p):
            return (p.max(-1) > 105) & ~((p[..., 1] > p[..., 0] * 1.35) & (p[..., 1] > p[..., 2] * 1.15))
        save(cutout(rgb, box, gun, 1), "croco", "chip_%d" % i)

    # Panel: cuero limpio donde estaban los textos, las barras y los íconos.
    mask = np.maximum.reduce([rounded(shape, (300, 238, 1044, 452), 6), rounded(shape, (122, 448, 1044, 722), 10),
                              circle(shape, CX, CY, 104.0)])
    mask = ndi.gaussian_filter(mask, 2.0)
    clean = leather(rgb, mask)
    # Las cuentas verdes cuelgan afuera del panel: se tapa el cordón con el borde de al lado.
    strip = clean[728:802, 262:316][:, ::-1]
    seam = np.clip(np.minimum(np.arange(54), 53 - np.arange(54)) / 6.0, 0, 1)[None, :, None]
    clean[728:802, 168:222] = clean[728:802, 168:222] * (1 - seam) + strip * seam
    a = alpha.copy()
    a[797:, 160:230] = 0
    x0, y0, x1, y1 = PANEL
    save(np.concatenate([clean, a[..., None] * 255.0], -1)[y0:y1, x0:x1], "croco", "panel", 640)
    print("hole croco (en el panel de 640):", [round(v * 640 / (x1 - x0), 1) for v in (CX - x0, CY - y0, 106.0)])


if __name__ == "__main__":
    uwey(sys.argv[1])
    croco(sys.argv[2])
