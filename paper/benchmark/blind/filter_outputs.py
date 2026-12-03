"""Rescore raw and maximal aligned motif groups from a discovery run."""
import csv
import json
import sys
from collections import defaultdict
from pathlib import Path

from benchmark import score_case


def maximal_groups(groups):
    buckets = defaultdict(list)
    for group in set(groups):
        offsets = tuple(a - group[0][0] for a, b in group)
        buckets[offsets].append(group)

    def contains(outer, inner):
        return all(c <= a and b <= d for (a, b), (c, d) in zip(inner, outer))

    return [group for bucket in buckets.values() for group in sorted(bucket)
            if not any(other != group and contains(other, group) for other in bucket)]


def main(root):
    truth = json.loads((root / "truth.json").read_text())
    writer = csv.writer(sys.stdout)
    writer.writerow(("case", "method", "output", "groups", "memberships", "short", "long",
                     "precision", "recall", "f1", "exact_short", "exact_long"))
    for case, labels in truth.items():
        for method in ("clusters", "locomotif"):
            intervals = defaultdict(list)
            with (root / f"{method}-{case}.csv").open() as stream:
                for row in csv.DictReader(stream):
                    intervals[row["group"]].append((int(row["start"]), int(row["end"])))
            raw = [tuple(sorted(group)) for group in intervals.values()]
            for mode, groups in (("raw", raw), ("filtered", maximal_groups(raw))):
                scores = score_case(groups, labels)
                exact = [any(set(map(tuple, labels[k])).issubset(g) for g in groups)
                         for k in ("short", "long")]
                writer.writerow([case, method, mode] + [scores[k] for k in
                                ("groups", "predictions", "short", "long", "precision", "recall", "f1")] + exact)


if __name__ == "__main__":
    main(Path(sys.argv[1]))
