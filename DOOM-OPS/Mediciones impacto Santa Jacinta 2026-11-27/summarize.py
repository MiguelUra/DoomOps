import csv
import statistics
import sys
from pathlib import Path

directory = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parent
print("| Variante | Primer impacto | Segundo impacto | Reaparición | Llamada del primer disparo | Mediana previa |")
print("|---|---:|---:|---:|---:|---:|")
for name in ("full1", "full2", "particles1", "particles2", "mark1", "mark2"):
    source = directory / f"{name}.csv"
    if not source.exists():
        continue
    with source.open(newline="") as handle:
        rows = list(csv.DictReader(handle))
    events = {row["event"]: index for index, row in enumerate(rows) if row["event"]}
    peak_values = []
    event_names = ("impact1", "impact2", "respawn")
    for event in event_names:
        index = events[event]
        timestamp = float(rows[index]["elapsed_ms"])
        start = index if event == "respawn" else index + 1
        window = [
            float(row["frame_ms"])
            for previous, row in zip(rows[start - 1 :], rows[start:])
            if float(previous["elapsed_ms"]) <= timestamp + 100
        ]
        peak_values.append(max(window))
    def fmt(value):
        return f"{value:.2f}".replace(".", ",")
    base = statistics.median(float(row["frame_ms"]) for row in rows[1 : events["impact1"]])
    print(f"| {name} | " + " | ".join(map(fmt, (*peak_values, float(rows[events["impact1"]]["fire_call_ms"]), base))) + " |")
