# julia --project=. scripts/benchmark_octave_search.jl
using Random, Statistics
using TimeseriesClusteringAPI
const TC = TimeseriesClusteringAPI.TimeSeriesController

function exhaustive(q, db, threshold, minimum)
  matches = Any[]
  for i in 0:(length(q)-minimum), j in 0:(length(db)-minimum)
    for w in min(length(q)-i, length(db)-j):-1:minimum
      if TC._octave_invariant_note_vol_window_distance01(q, db, i, j, w) <= threshold
        push!(matches, Dict("q_start"=>i, "start"=>j, "windowSize"=>w))
        break
      end
    end
  end
  return TC._filter_contained_matches(matches)
end

function measure(search, q, db, threshold)
  result = search(q, db, threshold, 3)
  seconds = median([@elapsed search(q, db, threshold, 3) for _ in 1:7])
  bytes = @allocated search(q, db, threshold, 3)
  println((threshold=threshold, method=nameof(search), matches=length(result),
           median_ms=1000 * seconds, allocated_bytes=bytes))
  return result
end

function run_benchmark()
  rng = MersenneTwister(42)
  points(n) = [[Float64(rand(rng, 40:80)), rand(rng)] for _ in 1:n]
  q, db = points(96), points(192)
  for threshold in (0.05, 0.3)
    expected = measure(exhaustive, q, db, threshold)
    actual = measure(TC._find_octave_invariant_note_vol_matches, q, db, threshold)
    @assert expected == actual
  end
end

run_benchmark()
