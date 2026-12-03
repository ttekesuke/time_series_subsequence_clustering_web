"""Select a boundary per maximal fixed-width cluster and retain its alternatives."""
import csv
import json
import sys
from collections import defaultdict
from itertools import combinations
from pathlib import Path
from statistics import mean

from benchmark import score_case
from filter_outputs import maximal_groups


def organize(notes, groups):
    buckets = defaultdict(list)
    for g in sorted(set(groups)):
        buckets[tuple(a - g[0][0] for a, b in g)].append(g)
    items = []
    for outer in sorted(maximal_groups(groups)):
        offsets = tuple(a - outer[0][0] for a, b in outer)
        start, end = outer[0]
        alternatives = [g for g in buckets[offsets] if start <= g[0][0] and g[0][1] <= end]
        # The same offset bucket and uniform widths imply containment at every copy.
        spread = []
        prefix = [0.]
        for i in range(start, end):
            pitches = [notes[i + d] for d in offsets]
            mse = mean((a-b)**2 for a, b in combinations(pitches, 2))
            spread.append(mse)
            prefix.append(prefix[-1] + 4 - mse)

        def priority(g):
            a, b = g[0]
            return (round(prefix[b-start] - prefix[a-start], 9), b-a, -a)

        chosen = max(alternatives, key=priority)
        items.append((outer, chosen, alternatives, spread))
    return items


def main(root):
    annotations = json.loads((root / "truth.json").read_text())
    rows = []
    traces = []
    for case, labels in annotations.items():
        notes = list(map(int, (root / "notes" / f"{case}.txt").read_text().split()))
        groups = defaultdict(list)
        with (root / f"clusters-{case}.csv").open() as stream:
            for row in csv.DictReader(stream):
                groups[row["group"]].append((int(row["start"]), int(row["end"])))
        raw = [tuple(sorted(g)) for g in groups.values()]
        items = organize(notes, raw)
        payload = []
        for outer, chosen, alternatives, spread in items:
            payload.append(dict(maximal=outer, representative=chosen, alternatives=alternatives))
            target = tuple(sorted(map(tuple, labels["long"])))
            if target in alternatives and target != outer:
                left = target[0][0] - outer[0][0]
                right = outer[0][1] - target[0][1]
                traces.append(dict(case=case, left=left, right=right,
                                   left_rms=[round(x**0.5, 3) for x in spread[:left]],
                                   right_rms=[round(x**0.5, 3) for x in spread[len(spread)-right:]],
                                   selected_exact=chosen == target))
        (root / f"boundary-{case}.json").write_text(json.dumps(payload))
        accessible = {g for _, _, alternatives, _ in items for g in alternatives}
        assert accessible == set(raw)
        for mode, output in (("longest", [i[0] for i in items]), ("edge", [i[1] for i in items]),
                             ("expand", sorted(accessible))):
            metrics = score_case(output, labels)
            for k in ("short", "long"):
                metrics["exact_"+k] = int(any(set(map(tuple, labels[k])).issubset(g) for g in output))
            rows.append(dict(case=case, split="original" if int(case.split("-")[1])<=12 else "fresh",
                             mode=mode, items=len(items), **metrics))
    with (root / "boundary-scores.csv").open("w") as f:
        writer = csv.DictWriter(f, rows[0])
        writer.writeheader()
        writer.writerows(rows)
    (root / "boundary-trace.json").write_text(json.dumps(traces, indent=2))
    for split in ("original", "fresh"):
        for mode in ("longest", "edge", "expand"):
            r = [v for v in rows if v["mode"] == mode and v["split"] == split]
            if r:
                print(split, mode, "pieces", len(r), "mean items", round(mean(v["items"] for v in r),2),
                      "exact short/long", sum(v["exact_short"] for v in r), sum(v["exact_long"] for v in r),
                      "overlap short/long", sum(v["short"] for v in r), sum(v["long"] for v in r))


if __name__ == "__main__":
    main(Path(sys.argv[1]))
