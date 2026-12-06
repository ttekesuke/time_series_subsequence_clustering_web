# Exploratory VMO comparison

The manual **VMO discovery benchmark** workflow reproduces both suites and archives the pitches, annotations, raw calls, trial times, individual scores and means. The CSVs here are from a local Python 3.12 / Julia 1.11.6 run. The original suite uses the existing 36 seeds with planted lengths 6–10 and 23–41. The long suite reuses seed IDs 1–12 with the long length drawn from 81–129. Each motif has three disjoint copies with staggered semitone perturbations. Neither detector receives the annotations, number of families or a maximum length. Both report widths of at least four with at least one non-overlapping pair.

## VMO adapter

We use the authors' Python VMO 0.30.5, with incremental suffix construction on a one-dimensional MIDI pitch stream. As a note arrives the oracle follows suffix links to find a compatible transition, compares pitches by Euclidean distance, and records a suffix link and repeated-suffix length. At the end the authors' find_repeated_patterns walks backward through the states and uses suffix and reverse suffix links to group occurrences. Its strict lower bound is set to 3. An end state e and length w map to the zero-based half-open interval [e-w,e). An exact-repeat probe checks the coordinates before scoring.

The fixed setting allows integer pitch differences up to 2 (strict threshold 2.5). This is a note-level criterion. The cluster detector uses its existing representative-window RMS tolerance of 2. The adaptive setting invokes the authors' cumulative information-rate threshold selector on each completed piece, searching thresholds 0.5 through 6.5 by 1, then builds the oracle at the chosen threshold. No labels enter this selection. The candidate grid is an experimental choice. MIDI-only input and this extractor are a particular application of VMO, not a reproduction of the full published audio pipeline.

## Evaluation

Raw results are scored directly. Edge results apply the existing aligned-containment grouping and pitch-based boundary representative selector to both outputs. The shared scorer requires at least two occurrences from a family to match at IoU ≥ 0.5, with one-to-one assignment of intervals and families. Exact counts require all three annotated intervals in one group, allowing extra occurrences. Short/long hit columns count occurrences, exact columns count pieces. Precision, recall and F1 are macro averages by piece.

Discovery time is the mean across pieces of each piece's median of three warmed trials, including structure construction and group extraction. For adaptive VMO it includes the threshold search. Postprocessing time is a separate single measurement per piece. I/O and scoring are excluded. These are completed-piece measurements for specific Python and Julia implementations, not update latency or asymptotic complexity.

- [Wang and Dubnov, ICASSP 2015](https://doi.org/10.1109/ICASSP.2015.7178056)
- [Wang, Hsu and Dubnov, ISMIR 2015](https://ismir2015.uma.es/articles/78_Paper.pdf)
- [Authors' implementation](https://github.com/wangsix/vmo)
