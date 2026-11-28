import csv
import statistics
from math import dist
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).parent

def read(mode, key):
    with (ROOT / f"{mode}-{key}.csv").open() as inp:
        return list(csv.DictReader(inp))

def actor_pos(row):
    return tuple(float(row[key]) for key in ("x", "z"))

def sector(row):
    x, _ = actor_pos(row)
    return 0 if x < -13 else (2 if x > 13 else 1)

def coordinates(row):
    return (row["x"], row["z"])

def spawn_stats(rows):
    counts = Counter(coordinates(row) for row in rows)
    return len(rows), sum(int(r["visible"]) > 0 for r in rows), counts.most_common(8)

for mode in ("tdm", "zone"):
    if not (ROOT / f"{mode}-actors.csv").exists():
        continue
    print("\n===", mode)
    actors = read(mode, "actors")
    bots = [row for row in actors if row["slot"] != "0"]
    print("bot samples", len(bots), "central band", sum(abs(actor_pos(r)[1]) <= 18 for r in bots))
    for faction in ("0", "1", "all"):
        samples = [r for r in bots if faction in ("all", r["team"])]
        for area, rows in (("all", samples), ("central band", [r for r in samples if abs(actor_pos(r)[1]) <= 18])):
            totals = [sum(sector(r) == i for r in rows) for i in range(3)]
            if rows:
                print(faction, area, totals, [round(value / len(rows) * 100, 1) for value in totals])
    episodes = []
    previous = {}
    active = {}
    spans = {}
    for row in bots:
        slot = row["slot"]
        time = float(row["time"])
        last_row = previous.get(slot)
        dt = time - float(last_row["time"]) if last_row else 0
        candidate = (last_row and row["life"] == last_row["life"] and 0 < dt < 0.4
                     and dist(actor_pos(row), actor_pos(last_row)) < 0.6 * dt
                     and float(row["goal_dist"]) > 3 and (row["intent"] != "0" or row["los"] == "0"))
        spans[slot] = spans.get(slot, 0.0) + dt if candidate else 0.0
        if spans[slot] < 3.0 - 0.001:
            active.pop(slot, None)
        else:
            if slot not in active:
                active[slot] = []
                episodes.append(active[slot])
            active[slot].append((row, spans[slot]))
        previous[slot] = row
    print("episodes >=3 s:", len(episodes), ">=5 s:", sum(e[-1][1] >= 5 for e in episodes))
    for group in sorted(episodes, key=lambda e: e[-1][1], reverse=True)[:12]:
        first, last = group[0][0], group[-1][0]
        print("stall", first["label"], first["life"], round(float(last["time"]) - group[-1][1], 2),
              last["time"], round(group[-1][1], 2), coordinates(first), coordinates(last),
              "intent", Counter(row["intent"] for row, _ in group).most_common(),
              "path gap", round(statistics.median(float(r["route_end_gap"]) for r, _ in group), 2))
    print("all respawns", spawn_stats(read(mode, "spawns")))
    exposed = [r for r in read(mode, "spawns") if int(r["visible"])]
    print("exposed", [(r["time"], r["label"], coordinates(r), r["closest_visible"], r["enemies"]) for r in exposed])
    pspawns = [r for r in read(mode, "spawns") if r["slot"] == "0"]
    print("player respawns", spawn_stats(pspawns))
    pdamage = [float(r["delay"]) for r in read(mode, "damage") if int(r["life"]) > 0]
    print("player damage", len(pdamage), "min/median", (min(pdamage), statistics.median(pdamage)) if pdamage else None,
          "<=3 s", sum(delay <= 3 for delay in pdamage))
    zones = read(mode, "zones")
    cycles = []
    for row in zones:
        if not cycles or row["index"] != cycles[-1][0]["index"]:
            cycles.append([])
        cycles[-1].append(row)
    for idx in ("0", "1", "2"):
        windows = [g for g in cycles if g[0]["index"] == idx and len(g) >= 20]
        if windows:
            rates = Counter("contested" if r["contested"] == "1" else ("empty" if r["owner"] == "-1" else r["owner"])
                            for group in windows for r in group)
            first_arrival = [next((pos / 4 for pos, r in enumerate(group) if r["owner"] != "-1" or r["contested"] == "1"), None)
                             for group in windows]
            print("zone", idx, "windows", len(windows), "samples", rates, "first arrival", first_arrival)

            points = [(float(g[0]["time"]), tuple(int(g[-1][k]) - int(g[0][k]) for k in ("alfa", "bravo")))
                      for g in windows]
            print("zone scoring", points)

    if zones:
        centers = {"0": (-27, -7), "1": (0, 7), "2": (26, -9)}
        zone_at_time = {row["time"]: row["index"] for row in zones}
        presence = Counter((index, row["team"], row["slot"] == "0") for row in actors
                           if (index := zone_at_time.get(row["time"])) is not None
                           and dist(actor_pos(row), centers[index]) <= 6 and abs(float(row["y"]) - .19) < 2.6)
        print("zone actor-samples", dict(presence))
