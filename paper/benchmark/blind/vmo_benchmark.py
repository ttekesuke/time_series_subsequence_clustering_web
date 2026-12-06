"""Compare the authors' VMO extractor with incremental clustering on MIDI pitches."""
import csv
import json
import statistics
import sys
import time
from collections import defaultdict
from pathlib import Path

import numpy as np
import vmo
from vmo.analysis import find_repeated_patterns

from benchmark import score_case
from boundaries import organize


def discover(notes, mode):
    threshold = 2.5  # strict comparison on integer pitches: allow differences up to 2
    if mode == "vmo_ir":
        (_, threshold), _ = vmo.find_threshold(notes, r=(0.5, 7, 1), dfunc="euclidean")
    oracle = vmo.build_oracle(notes, threshold=threshold, dfunc="euclidean")
    groups = []
    for ends, width in find_repeated_patterns(oracle, lower=3):
        group = tuple(sorted({(int(end - width), int(end)) for end in ends}))
        if width >= 4 and group[-1][0] - group[0][0] >= width:
            assert all(0 <= a < b <= len(notes) for a, b in group)
            groups.append(group)
    return groups, threshold


def write_rows(path, rows):
    with path.open("w", newline="") as f:
        writer = csv.DictWriter(f, rows[0])
        writer.writeheader()
        writer.writerows(rows)


def run(root):
    probe = np.array([12, 60, 63, 67, 72, 19, 60, 63, 67, 72, 34])[:, None]
    assert ((1, 5), (6, 10)) in discover(probe, "vmo_fixed")[0]
    truth = json.loads((root / "truth.json").read_text())
    times = defaultdict(list)
    with (root / "times.csv").open() as f:
        for row in csv.DictReader(f):
            times[row["case"]].append(int(row["ns"]) / 1e6)
    rows, timings = [], []
    for case, labels in truth.items():
        notes = list(map(int, (root / "notes" / f"{case}.txt").read_text().split()))
        features = np.asarray(notes, dtype=float)[:, None]
        for method in ("clusters", "vmo_fixed", "vmo_ir"):
            threshold = ""
            if method == "clusters":
                grouped = defaultdict(list)
                with (root / f"clusters-{case}.csv").open() as f:
                    for row in csv.DictReader(f):
                        grouped[row["group"]].append((int(row["start"]), int(row["end"])))
                raw = [tuple(sorted(g)) for g in grouped.values()]
                samples = times[case]
            else:
                if case == next(iter(truth)):
                    discover(features, method)
                samples = []
                for _ in range(3):
                    start = time.perf_counter_ns()
                    raw, threshold = discover(features, method)
                    samples.append((time.perf_counter_ns() - start) / 1e6)
                (root / f"{method}-{case}.json").write_text(json.dumps(raw))
            assert len(samples) == 3
            timings.extend(dict(case=case, method=method, trial=i, ms=s)
                           for i, s in enumerate(samples, 1))
            start = time.perf_counter_ns()
            edge = [item[1] for item in organize(notes, raw)]
            edge_ms = (time.perf_counter_ns() - start) / 1e6
            for mode, groups in (("raw", raw), ("edge", edge)):
                metrics = score_case(groups, labels)
                for kind in labels:
                    target = set(map(tuple, labels[kind]))
                    metrics["exact_" + kind] = int(any(target.issubset(g) for g in groups))
                rows.append(dict(case=case, method=method, output=mode, threshold=threshold,
                                 discovery_ms=statistics.median(samples),
                                 post_ms=edge_ms if mode == "edge" else 0, **metrics))
    write_rows(root / "vmo-scores.csv", rows)
    write_rows(root / "discovery-times.csv", timings)
    summary = []
    for method in ("clusters", "vmo_fixed", "vmo_ir"):
        for mode in ("raw", "edge"):
            cases = [r for r in rows if r["method"] == method and r["output"] == mode]
            sums = {k: sum(r[k] for r in cases) for k in
                    ("groups", "predictions", "short", "long", "exact_short", "exact_long")}
            averages = {k: round(statistics.mean(r[k] for r in cases), 4)
                        for k in ("precision", "recall", "f1", "discovery_ms", "post_ms")}
            summary.append(dict(method=method, output=mode, cases=len(cases), **sums, **averages))
    write_rows(root / "vmo-summary.csv", summary)
    print((root / "vmo-summary.csv").read_text())


if __name__ == "__main__":
    run(Path(sys.argv[1]))
