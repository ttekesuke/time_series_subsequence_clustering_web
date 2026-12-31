# Four queries over unknown-length repeats

Run from the repository root with Julia 1.11.6 and Python 3.12 or manually dispatch **Motif hierarchy queries**.

    python -m pip install vmo==0.30.5 numpy==2.3.5 scipy==1.17.0
    python paper/benchmark/hierarchy/compare.py output
    python paper/benchmark/hierarchy/check.py output
    diff -u paper/results/hierarchy/summary.csv output/summary.csv

The reference CSVs come from local runs. The workflow checks all three CSVs and includes the full trace. Python loads the installed analysis module directly to avoid importing unused audio segmentation dependencies. Inputs to clusters.jl are pitch-only rows, one per stream. The production manager uses fixed range 32–96, threshold ratio 2/64 and minimum width 2. VMO uses scalar Euclidean distance with strict cutoff 2.5. Native uses lower=1. Links is our connected-component readout across all supported suffix lengths, not an upstream option. No labelling information is used in any of these paths.

Each trace.jsonl record contains notes, targets and all retained groups as [width, sorted zero-based starts]. At least one disjoint pair is required. In cases.csv, hits are ordered as follows.

- branch — parent, low child, high child. k is parent width.
- inside — inner triple, outer pair. k is inner width.
- variation — changed pair. k is total width. Membership is a response, not correctness.
- frequency — widths 3, 6 and 12. k is the number of 3-note copies.

joint requires all exact sets, first checks only the first. covered and first_covered allow additional starts. groups counts all distinct output groups. Summary reports totals and mean group counts per condition. The paired check reuses the same 24 length-16 variation streams for each suffix width. check.py verifies the memberships independently of the scoring code but uses the same extracted groups.

The two noise levels share placement and background. The generator uses Python random.Random(1000*seed + 100*ord(task[0]) + k) for seeds 0 through 23. This workflow checks the fixed-threshold hierarchy experiment in Sections 6–7. For the separate threshold and timing studies in Sections 8–9, see the [supplement](../../results/hierarchy/supplement.zip). Build both PDFs with XeLaTeX as described in the [paper README](../../README.md).
