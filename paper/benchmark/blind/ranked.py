"""Rank unlabeled fixed-width groups and score full planted families."""
import csv
import json
import sys
from collections import defaultdict
from pathlib import Path


def rank(groups):
    # Equal relative offsets imply the same alignment of every occurrence.
    shapes = defaultdict(list)
    for width, starts in set(groups):
        offsets = tuple(s - starts[0] for s in starts)
        shapes[offsets].append((width, starts))
    retained = []
    for aligned in shapes.values():
        prior = []
        for width, starts in sorted(aligned, key=lambda g: (-g[0], g[1])):
            left = starts[0]
            if any(a <= left and left + width <= b for a, b in prior):
                continue
            retained.append((width, starts))
            prior.append((left, left + width))
    return sorted(retained, key=lambda g: (-g[0] * (len(g[1])-1), -len(g[1]), -g[0], g[1]))


def covers(group, target, exact):
    width, starts = group
    # Disjoint planted intervals and equal-width predictions admit ordered matching.
    i = 0
    for a, b in sorted(target):
        while i < len(starts):
            s = starts[i]
            i += 1
            e = s + width
            overlap = min(b, e) - max(a, s)
            if (s == a and e == b) if exact else (2 * overlap >= max(b, e) - min(a, s)):
                break
        else:
            return False
    return True


def main(root):
    truth = json.loads((root / "truth.json").read_text())
    with (root / "nested.csv").open() as f:
        for case, kind, a, b in csv.reader(f):
            truth.setdefault(case, {}).setdefault(kind, []).append((int(a), int(b)))
    counts = defaultdict(list)
    with (root / "rank-scores.csv").open("w") as f:
        writer = csv.writer(f)
        writer.writerow(("case", "method", "criterion", "budget", "raw", "retained", "short", "long", "both"))
        for case, families in truth.items():
            for method in ("clusters", "all_lengths"):
                by_id = defaultdict(list)
                with (root / f"{method}-{case}.csv").open() as source:
                    for row in csv.DictReader(source):
                        by_id[row["group"]].append((int(row["start"]), int(row["end"])))
                raw = [(g[0][1]-g[0][0], tuple(sorted({a for a, b in g}))) for g in by_id.values()]
                ordered = rank(raw)
                for criterion in ("iou", "exact"):
                    for budget in (1, 5, 10, "all"):
                        listed = raw if budget == "all" else ordered[:budget]
                        hits = [{i for i, g in enumerate(listed) if covers(g, families[k], criterion == "exact")}
                                for k in ("short", "long")]
                        both = all(hits) and len(hits[0] | hits[1]) >= 2
                        writer.writerow((case, method, criterion, budget, len(raw), len(ordered),
                                         bool(hits[0]), bool(hits[1]), both))
                        condition = "independent" if case.startswith("seed") else "nested-" + case.split("-")[-1]
                        counts[condition, method, criterion, budget].append(both)
    for key, values in counts.items():
        print(*key, f"{sum(values)}/{len(values)}")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
