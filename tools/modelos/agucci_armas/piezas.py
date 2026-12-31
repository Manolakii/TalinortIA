"""Piezas de las armas de Agucci: (triángulos, puntos de textura). Con 0 van tal cual están modeladas."""
PARTS = {"blade": (0, 1.5), "iron": (0, 1.7), "tang": (0, 1.2), "braid": (0, 1.3), "case": (0, 1.1), "fittings": (0, 1.3), "cords": (0, 1.2), "receiver": (0, 1.4), "lower": (0, 1.4), "ribs": (0, 1.3), "barrel": (0, 1.2), "grip": (0, 1.3), "tape": (0, 1.6)}
SHADE = FLAT = {}
LEVEL = LINING = ()
GLOW = ()
NODES = {"Katana": ["blade", "iron", "tang", "braid"], "Vaina": ["case", "fittings", "cords"], "Subfusil": ["receiver", "lower", "ribs", "barrel", "grip", "tape"]}
OFFSET = {"Katana": -260.0, "Vaina": 0.0, "Subfusil": 260.0}      # el mismo corrimiento que base.AT
