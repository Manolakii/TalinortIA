"""Compara los registros de los bots de tools/net_bot.gd: python tools/net_compare.py a.jsonl b.jsonl
Dice si armaron las mismas salas, si ven los mismos enemigos y cuánto se separan las posiciones."""
import json, sys
from statistics import median

def load(path):
    return [json.loads(line) for line in open(path, encoding="utf-8")]

runs = [load(p) for p in sys.argv[1:]]
a = runs[0]
for name, r in zip(sys.argv[1:], runs):
    states = [x for x in r if "players" in x]
    print(name.split("/")[-1], "| estados", len(states), "| salas", sorted({x["serial"] for x in states}),
          "| ping", median([x["ping"] for x in states]) if states else "-",
          "| avisos", [x.get("notice") or x.get("failed") for x in r if "notice" in x or "failed" in x])
for name, b in zip(sys.argv[2:], runs[1:]):
    la = {x["serial"]: x for x in a if "layout" in x}
    lb = {x["serial"]: x for x in b if "layout" in x}
    for s in sorted(set(la) | set(lb)):
        if s not in la or s not in lb:
            print("  sala", s, "solo en una:", (la.get(s) or lb.get(s))["title"]); continue
        x, y = la[s], lb[s]
        same = x["layout"] == y["layout"]
        print("  sala", s, x["title"][:70], "| igual" if same and x["title"] == y["title"] else "| DISTINTA " + y["title"][:70])
        if not same:
            print("    solo anfitrión:", [i for i in x["layout"] if i not in y["layout"]][:8])
            print("    solo", name.split("/")[-1], [i for i in y["layout"] if i not in x["layout"]][:8])
    sa = [x for x in a if "players" in x]; sb = [x for x in b if "players" in x]
    foes = {}; people = {}; miss = {}; hp = {}; diff = 0; n = 0; j = 0; done = 0; gold = 0
    for x in sb:
        while j + 1 < len(sa) and abs(sa[j + 1]["t"] - x["t"]) < abs(sa[j]["t"] - x["t"]): j += 1
        y = sa[j]
        if abs(y["t"] - x["t"]) > 0.3: continue
        if y["serial"] != x["serial"] or y["scene"] != x["scene"]:
            diff += 1; continue
        n += 1
        s = x["serial"]
        done += x["done"] != y["done"]
        only = set(x["enemies"]) ^ set(y["enemies"])
        miss.setdefault(s, []).append(len(only))
        for i in set(x["enemies"]) & set(y["enemies"]):
            p, q = x["enemies"][i], y["enemies"][i]
            foes.setdefault(s, []).append(((p[1]-q[1])**2 + (p[2]-q[2])**2) ** .5)
            hp.setdefault(s, []).append(abs(p[3]-q[3]))
            if p[0] != q[0]: print("    enemigo", i, "de otro tipo", p[0], q[0])
        for i in set(x["players"]) & set(y["players"]):
            p, q = x["players"][i], y["players"][i]
            people.setdefault(s, []).append(((p[0]-q[0])**2 + (p[1]-q[1])**2) ** .5)
            gold += p[5:] != q[5:]
    print("  comparados", n, "| en otra sala", diff, "| 'terminada' distinto", done, "| oro/objetos distinto", gold)
    for s in sorted(miss):
        f = sorted(foes.get(s, [0])); p = sorted(people.get(s, [0])); h = sorted(hp.get(s, [0]))
        q = lambda v, k: round(v[min(len(v)-1, int(len(v)*k))], 2)
        print(f"    sala {s}: enemigos de más o de menos {sum(1 for m in miss[s] if m)}/{len(miss[s])} (máx {max(miss[s])})"
              f" | separación enemigos {q(f,.5)} m, 95%: {q(f,.95)}, máx {f[-1]:.1f} | jugadores {q(p,.5)}, 95%: {q(p,.95)}, máx {p[-1]:.1f} | vida ±{q(h,.5)}, máx {h[-1]:.0f}")
