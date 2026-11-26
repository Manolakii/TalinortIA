"""Resumen de los registros de balance de TalinortIA.

Junta todas las partidas guardadas en la carpeta de registros del juego y muestra:
  - por personaje: partidas, daño promedio por partida, de qué fuente sale el daño,
    daño recibido y caídas;
  - los objetos y reliquias que más daño hacen;
  - los enemigos que más pegan y los que más tiran gente;
  - las salas donde más se cae y cuánto duran en promedio.

Uso (desde la carpeta del proyecto):
    python tools/resumen_registros.py               # la carpeta de siempre
    python tools/resumen_registros.py otra/carpeta  # otra carpeta (por ejemplo, registros de un amigo)
    python tools/resumen_registros.py --ultimas 5   # solo las 5 partidas más nuevas
"""
import json
import os
import sys
from collections import defaultdict

DEFAULT_FOLDER = os.path.join(os.environ.get("APPDATA", ""), "Godot", "app_userdata", "TalinortIA", "registros")


def load(folder, last):
    files = sorted(f for f in os.listdir(folder) if f.endswith(".json"))
    if last:
        files = files[-last:]
    runs = []
    for name in files:
        with open(os.path.join(folder, name), encoding="utf-8") as handle:
            runs.append(json.load(handle))
    return runs


def table(title, rows, headers):
    print("\n" + title)
    print("-" * len(title))
    if not rows:
        print("(nada todavía)")
        return
    widths = [max(len(str(h)), *(len(str(r[i])) for r in rows)) for i, h in enumerate(headers)]
    print("  ".join(str(h).ljust(w) for h, w in zip(headers, widths)))
    for row in rows:
        print("  ".join(str(c).ljust(w) for c, w in zip(row, widths)))


def room_kind(title):
    """'1-2 · Ruinas · Sala 2 de 3 · Élite · Premio: Oro' -> '1-2 · Élite'."""
    parts = title.split(" · ")
    if len(parts) < 3:
        return title
    kind = [p for p in parts[2:] if not p.startswith("Premio") and not p.startswith("Sala ")]
    return parts[0] + " · " + (kind[-1] if kind else parts[-1])


def main():
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    args = sys.argv[1:]
    last = 0
    if "--ultimas" in args:
        i = args.index("--ultimas")
        last = int(args[i + 1])
        del args[i:i + 2]
    folder = args[0] if args else DEFAULT_FOLDER
    if not os.path.isdir(folder):
        print("No encuentro la carpeta de registros: %s" % folder)
        print("Se crea sola cuando terminás la primera partida.")
        return
    runs = load(folder, last)
    if not runs:
        print("No hay registros en %s" % folder)
        return
    results = defaultdict(int)
    for run in runs:
        results[run.get("resultado", "?")] += 1
    print("Partidas: %d  (%s)" % (len(runs), ", ".join("%s: %d" % kv for kv in sorted(results.items()))))

    # Por personaje.
    per_char = defaultdict(lambda: {"runs": 0, "damage": 0.0, "taken": 0.0, "downs": 0, "sources": defaultdict(float)})
    item_damage = defaultdict(float)
    enemy_damage = defaultdict(float)
    enemy_downs = defaultdict(int)
    for run in runs:
        for player in run.get("jugadores", {}).values():
            char = per_char[player.get("personaje") or "?"]
            char["runs"] += 1
            char["taken"] += player.get("taken", 0.0)
            char["downs"] += len(player.get("caidas", []))
            for source, amount in player.get("danio_por_fuente", {}).items():
                char["damage"] += amount
                char["sources"][source] += amount
                if ":" in source:
                    item_damage[source] += amount
            for enemy, amount in player.get("recibido_por_enemigo", {}).items():
                enemy_damage[enemy] += amount
            for down in player.get("caidas", []):
                enemy_downs[down.get("quien", "?")] += 1
    rows = []
    for name, c in sorted(per_char.items(), key=lambda kv: -kv[1]["damage"] / max(kv[1]["runs"], 1)):
        n = max(c["runs"], 1)
        top = sorted(c["sources"].items(), key=lambda kv: -kv[1])[:3]
        split = ", ".join("%s %d%%" % (s, round(100 * a / c["damage"])) for s, a in top) if c["damage"] else ""
        rows.append((name, c["runs"], round(c["damage"] / n), round(c["taken"] / n), "%.1f" % (c["downs"] / n), split))
    table("Por personaje (promedios por partida)", rows,
          ["Personaje", "Partidas", "Daño", "Recibido", "Caídas", "De dónde sale el daño"])

    rows = [(s, round(a), round(a / len(runs))) for s, a in sorted(item_damage.items(), key=lambda kv: -kv[1])[:15]]
    table("Objetos y reliquias que más daño hicieron", rows, ["Fuente", "Total", "Por partida"])

    rows = [(e, round(a), enemy_downs.get(e, 0)) for e, a in sorted(enemy_damage.items(), key=lambda kv: -kv[1])[:12]]
    table("Enemigos que más pegan", rows, ["Enemigo", "Daño hecho", "Gente que tiró"])

    rooms = defaultdict(lambda: {"n": 0, "secs": 0.0, "taken": 0.0, "downs": 0})
    for run in runs:
        for room in run.get("salas", []):
            r = rooms[room_kind(room.get("sala", "?"))]
            r["n"] += 1
            r["secs"] += room.get("segundos", 0.0)
            r["taken"] += room.get("danio_recibido", 0.0)
            r["downs"] += room.get("caidas", 0)
    rows = [(k, r["n"], round(r["secs"] / r["n"]), round(r["taken"] / r["n"]), r["downs"])
            for k, r in sorted(rooms.items(), key=lambda kv: (-kv[1]["downs"], -kv[1]["taken"] / kv[1]["n"]))[:15]]
    table("Salas (donde más se cae primero)", rows, ["Sala", "Veces", "Segundos", "Daño recibido", "Caídas"])


if __name__ == "__main__":
    main()
