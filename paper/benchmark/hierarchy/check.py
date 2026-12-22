"""Independent checks of group membership, including a paired variation probe."""
import csv
import json
from pathlib import Path
import sys
from collections import Counter

out = Path(sys.argv[1])
counts = Counter()
paired = Counter()
with (out/'cases.csv').open() as f, (out/'trace.jsonl').open() as trace:
    rows = iter(csv.DictReader(f))
    for line in trace:
        d = json.loads(line)
        for m, groups in d['groups'].items():
            r = next(rows)
            assert all(str(d[key]) == r[key] for key in ['seed','task','k','noise'])
            assert r['method'] == m and int(r['groups']) == len(groups)
            assert all(x == sorted(set(x)) and x[0]+w <= x[-1] for w,x in groups)
            targets = d['targets']
            assert int(r['joint']) == all(t in groups for t in targets)
            assert int(r['covered']) == all(any(w == l and set(s) <= set(x)
                for l,x in groups) for w,s in targets)
            counts[d['task'],m] += 1
            if d['task'] == 'variation' and d['k'] == 16:
                starts = targets[0][1]
                assert abs(d['notes'][starts[0]+15]-d['notes'][starts[1]+15]) == 4
                for w in [2,3,4,8,16]:
                    s = [i+16-w for i in starts]
                    paired[m,w] += int([w,s] in groups)
    assert next(rows, None) is None
assert len(counts) == 12 and all(n == (120 if t=='variation' else 144)
                                 for (t,m),n in counts.items())
with (out/'paired.csv').open('w') as f:
    print('method,width,exact,streams', file=f)
    for (m,w),n in paired.items():
        print(m,w,n,24,sep=',',file=f)
