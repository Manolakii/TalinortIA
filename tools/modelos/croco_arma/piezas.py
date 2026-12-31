"""Piezas del arma del Croco: (triángulos, puntos de textura)."""
from base import PLATES, SOLIDS, CHEEK
PARTS = {n: (1100 if n.startswith("esc") or n.startswith("can") else 800, 1.0) for n in PLATES}
PARTS.update({"rec_up": (700, 1.25), "rec_low": (700, 1.25), "sleeve": (700, 1.25), "can_up": (1500, .9), "can_low": (1500, .9), "esc_up2": (1500, 1.0), "esc_low2": (1500, 1.0)})
PARTS.update({n: (900 if "grip" in n else 600, 1.2 if n == "grip" else 1.0) for n in SOLIDS}); PARTS.update({n: (160, .9) for n in CHEEK})
PARTS.update({"guard": (700, 1.1), "drum": (0, 1.4), "knob": (0, 1.1), "knob_top": (0, 1.2), "dark": (1100, .7), "bits": (0, 1.1), "rev_dark": (0, .6), "esc_dark": (0, .5), "rif_dark": (0, .45), "fra_dark": (0, .4), "can_dark": (0, .7), "esc_neck": (0, .7), "can_neck": (0, .7),
              "esc_sight": (0, 1.0), "rif_sight": (0, 1.0), "fra_sight": (0, 1.0), "rev_sight": (0, 1.0), "scope_gold": (0, .9), "scope": (0, .9), "can_side": (1600, .9), "rings": (0, .6), "can_tip": (0, 1.0)})
SHADE = {n: 4 for n in PARTS if PARTS[n][0]}
FLAT = {}
TOL = 4.5
LEVEL = LINING = ()
GLOW = ()
# Qué piezas forman cada nudo del .glb. El juego muestra el Nucleo y los del modo.
NODES = {
    "Nucleo": ["rec_up", "rec_low", "sleeve", "grip", "guard", "knob", "knob_top", "dark", "bits"], "Tambor": ["drum"],
    "Revolver_arriba": ["rev_up", "rev_sight"], "Revolver_abajo": ["rev_low", "rev_dark"],
    "Escopeta_arriba": ["esc_up1", "esc_up2", "esc_sight"], "Escopeta_abajo": ["esc_low1", "esc_low2", "esc_grip", "esc_dark"], "Escopeta_culata": ["esc_stock", "esc_neck"],
    "Rifle_arriba": ["rif_up1", "rif_up2", "rif_sight"], "Rifle_abajo": ["rif_low1", "rif_low2", "rif_dark"], "Rifle_culata": ["rif_stock", "rif_cheek"],
    "Franco_arriba": ["fra_a", "fra_up1", "fra_up2", "fra_up3", "fra_sight", "scope", "scope_gold"], "Franco_abajo": ["fra_b", "fra_low1", "fra_low2", "fra_low3", "fra_dark"],
    "Canon_arriba": ["can_top", "can_tip", "can_up"], "Canon_abajo": ["can_low", "can_grip", "can_dark"], "Canon_lados": ["can_side"], "Canon_culata": ["can_stock", "can_cheek", "can_neck"], "Canon_aros": ["rings"]}
