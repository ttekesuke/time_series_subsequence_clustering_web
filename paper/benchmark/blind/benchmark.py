"""Generate paired fixtures, discover motif sets with LoCoMotif, and score both detectors."""
import argparse
import csv
import json
import random
import statistics
import time
from collections import defaultdict
from pathlib import Path


def generate(root, seeds, long_range=(23, 41)):
    (root / "notes").mkdir(parents=True)  # require a fresh output directory
    truth = {}
    for seed in range(1, seeds + 1):
        rng = random.Random(seed)
        lengths = {"short": rng.randint(6, 10), "long": rng.randint(*long_range)}
        templates = {k: rng.choices(range(45, 83), k=w) for k, w in lengths.items()}
        order = list(lengths) * 3
        rng.shuffle(order)
        notes = []
        labels = defaultdict(list)
        for kind in order:
            notes.extend(rng.choices(range(45, 83), k=rng.randint(10, 21)))
            start = len(notes)
            motif = templates[kind].copy()
            # Give the three occurrences distinct perturbed positions.
            occurrence = len(labels[kind])
            for pos in range(occurrence, len(motif), 5):
                motif[pos] += rng.choice((-1, 1))
            notes.extend(motif)
            labels[kind].append((start, len(notes)))
        notes.extend(rng.choices(range(45, 83), k=16))
        key = f"seed-{seed:02d}"
        truth[key] = labels
        (root / "notes" / f"{key}.txt").write_text("".join(f"{n}\n" for n in notes))
    (root / "truth.json").write_text(json.dumps(truth, indent=2))
    (root / "times.csv").write_text("method,case,trial,ns\n")


def locomotif(root):
    import numpy as np
    from locomotif.locomotif import apply_locomotif

    def discover(notes):
        x = (notes - notes.mean()) / notes.std()
        sets = apply_locomotif(x[:, None], l_min=4, l_max=48, rho=0.7, warping=True)
        return [[(int(a), int(b)) for a, b in intervals] for _, intervals in sets]

    inputs = sorted((root / "notes").glob("*.txt"))
    discover(np.loadtxt(inputs[0]))
    for path in inputs:
        notes = np.loadtxt(path)
        for trial in range(1, 4):
            start = time.perf_counter_ns()
            groups = discover(notes)
            elapsed = time.perf_counter_ns() - start
            with (root / "times.csv").open("a") as f:
                csv.writer(f).writerow(("locomotif", path.stem, trial, elapsed))
            if trial == 1:
                with (root / f"locomotif-{path.stem}.csv").open("w") as f:
                    writer = csv.writer(f)
                    writer.writerow(("group", "start", "end"))
                    for g, intervals in enumerate(groups):
                        writer.writerows((g, a, b) for a, b in intervals)


def match_count(pred, truth):
    from scipy.optimize import linear_sum_assignment

    # Each occurrence can receive credit once. IoU >= 1/2.
    edges = [[int(2 * max(0, min(b, d) - max(a, c)) >= max(b, d) - min(a, c))
              for c, d in truth] for a, b in pred]
    rows, cols = linear_sum_assignment(edges, maximize=True)
    hits = sum(edges[r][c] for r, c in zip(rows, cols))
    return hits if hits >= 2 else 0


def score_case(groups, truth):
    from scipy.optimize import linear_sum_assignment

    kinds = list(truth)
    hits = dict.fromkeys(kinds, 0)
    if groups:
        weights = [[match_count(group, truth[k]) for k in kinds] for group in groups]
        rows, cols = linear_sum_assignment(weights, maximize=True)
        for r, c in zip(rows, cols):
            hits[kinds[c]] = weights[r][c]
    tp = sum(hits.values())
    predictions = sum(map(len, groups))
    targets = sum(map(len, truth.values()))
    return dict(groups=len(groups), predictions=predictions, **hits,
                precision=tp / predictions if predictions else 0,
                recall=tp / targets, f1=2 * tp / (predictions + targets))


def score(root):
    truth = json.loads((root / "truth.json").read_text())
    times = defaultdict(list)
    with (root / "times.csv").open() as f:
        for row in csv.DictReader(f):
            times[row["method"], row["case"]].append(int(row["ns"]) / 1e6)
    rows = []
    for key, labels in truth.items():
        for method in ("clusters", "locomotif"):
            groups = defaultdict(list)
            with (root / f"{method}-{key}.csv").open() as f:
                for row in csv.DictReader(f):
                    groups[row["group"]].append((int(row["start"]), int(row["end"])))
            metrics = score_case(list(groups.values()), labels)
            samples = times[method, key]
            assert len(samples) == 3
            rows.append(dict(method=method, case=key, **metrics, median_ms=statistics.median(samples)))
    with (root / "scores.csv").open("w") as f:
        writer = csv.DictWriter(f, fieldnames=rows[0])
        writer.writeheader()
        writer.writerows(rows)
    for method in ("clusters", "locomotif"):
        subset = [row for row in rows if row["method"] == method]
        print(method, "mean across pieces")
        for field in ("short", "long", "precision", "recall", "f1", "median_ms"):
            print(f"  {field}: {statistics.mean(row[field] for row in subset):.4f}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("step", choices=("generate", "locomotif", "score"))
    parser.add_argument("root", type=Path)
    parser.add_argument("--seeds", type=int, default=12)
    args = parser.parse_args()
    if args.step == "generate":
        generate(args.root, args.seeds)
    elif args.step == "locomotif":
        locomotif(args.root)
    else:
        score(args.root)
