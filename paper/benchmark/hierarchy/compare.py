"""Reproduce four final-state queries. No target positions enter discovery."""
import csv
import json
import random
import runpy
import statistics
import subprocess
import sys
from collections import defaultdict
from pathlib import Path

import numpy as np
import vmo

# Avoid importing the optional audio segmentation stack.
patterns = runpy.run_path(str(Path(vmo.__file__).parent / "analysis/analysis.py"))["find_repeated_patterns"]


def encode(width, starts):
    return (int(width), tuple(sorted(set(map(int, starts)))))


def admissible(groups):
    return {(w, s) for w, s in groups if w >= 2 and s[-1] - s[0] >= w}


def suffix_groups(v):
    """For each width, join the two suffix occurrences of every eligible link."""
    parents = defaultdict(dict)

    def root(p, x):
        p.setdefault(x, x)
        while x != p[x]:
            p[x] = p[p[x]]
            x = p[x]
        return x

    for i in range(1, v.n_states):
        j = v.sfx[i]
        for w in range(2, min(j, v.lrs[i]) + 1):
            p = parents[w]
            a, b = root(p, i-w), root(p, j-w)
            p[a] = b
    for w, p in parents.items():
        components = defaultdict(list)
        for x in p:
            components[root(p, x)].append(x)
        for s in components.values():
            yield encode(w, s)


def oracle(notes):
    v = vmo.build_oracle(np.array(notes, dtype=float)[:, None], threshold=2.5, dfunc="euclidean")
    links = admissible(suffix_groups(v))
    native = admissible(encode(w, [i-w for i in ends]) for ends, w in patterns(v, lower=1))
    return {"native": native, "links": links}


def streams():
    for seed in range(24):
        for task, values in [('branch', (3, 8, 16)), ('inside', (2, 4, 8)),
                             ('variation', (2, 3, 4, 8, 16)), ('frequency', (3, 5, 8))]:
            for k in values:
                for noise in ([0] if task == 'variation' else [0, 1]):
                    rng = random.Random(1000*seed + 100*ord(task[0]) + k)
                    def phrase(n):
                        return [rng.randint(45, 82) for _ in range(n)]
                    if task == 'branch':
                        a = phrase(k)
                        parts = [a+[48], a+[48], a+[78], a+[78]]
                    elif task == 'inside':
                        a = phrase(24)
                        parts = [a, a, a[7:7+k]]
                    elif task == 'variation':
                        a = phrase(k-1)
                        parts = [a+[60], a+[64]]
                    else:
                        a = phrase(12)
                        parts = [a if i < 2 else a[:6] if i == 2 else a[:3] for i in range(k)]
                    order = list(range(len(parts)))
                    rng.shuffle(order)
                    x, starts = [], {}
                    for i in order:
                        x.extend(phrase(10))
                        starts[i] = len(x)
                        x.extend(p + (noise if j % 5 == i % 5 else 0) for j, p in enumerate(parts[i]))
                    x.extend(phrase(10))
                    def group(w, ids, offset=0):
                        return encode(w, [starts[i]+offset for i in ids])
                    if task == 'branch':
                        targets = [group(k, range(4)), group(k+1, [0,1]), group(k+1, [2,3])]
                    elif task == 'inside':
                        targets = [group(k, [0,1], 7), group(24, [0,1])]
                        targets[0] = encode(k, [*targets[0][1], starts[2]])
                    elif task == 'variation':
                        targets = [group(k, [0,1])]
                    else:
                        targets = [group(3, range(k)), group(6, range(3)), group(12, range(2))]
                    yield dict(task=task, k=k, noise=noise, seed=seed, notes=x, targets=targets)


def run(out):
    out.mkdir(parents=True, exist_ok=True)
    data = list(streams())
    lines = subprocess.check_output(['julia', '--startup-file=no', '--threads=1',
                                     str(Path(__file__).with_name('clusters.jl'))],
                                    input=''.join(' '.join(map(str, d['notes']))+'\n' for d in data),
                                    text=True).splitlines()
    rows = []
    with (out/'trace.jsonl').open('w') as log:
        for d, line in zip(data, lines, strict=True):
            raw = [list(map(int, g.split(','))) for g in line.split(';') if g]
            groups = {'clusters': admissible(encode(w, s) for w, *s in raw), **oracle(d['notes'])}
            print(json.dumps(dict(**d, groups={m: sorted(gs) for m,gs in groups.items()})), file=log)
            for method, gs in groups.items():
                assert all(0 <= min(s) and max(s)+w <= len(d['notes']) for w,s in gs)
                hits = [int(t in gs) for t in d['targets']]
                cover = [int(any(w == width and set(starts).issubset(s) for w,s in gs))
                         for width, starts in d["targets"]]
                rows.append(dict(task=d['task'], k=d['k'], noise=d['noise'], seed=d['seed'],
                                 method=method, groups=len(gs), hits=''.join(map(str,hits)),
                                 joint=min(hits), first=hits[0], covered=min(cover), first_covered=cover[0]))
    summary = []
    by = defaultdict(list)
    for row in rows:
        by[row['task'],row['k'],row['noise'],row['method']].append(row)
    for (task,k,n,m), cases in by.items():
        summary.append(dict(task=task,k=k,noise=n,method=m,streams=len(cases),
                            joint=sum(c['joint'] for c in cases),first=sum(c['first'] for c in cases),
                            covered=sum(c['covered'] for c in cases),first_covered=sum(c['first_covered'] for c in cases),
                            mean_groups=round(statistics.mean(c['groups'] for c in cases),2)))
    for name, records in [('cases',rows), ('summary',summary)]:
        with (out/(name+'.csv')).open('w', newline='') as f:
            writer = csv.DictWriter(f, records[0], lineterminator='\n')
            writer.writeheader()
            writer.writerows(records)


if __name__ == '__main__':
    run(Path(sys.argv[1]))
