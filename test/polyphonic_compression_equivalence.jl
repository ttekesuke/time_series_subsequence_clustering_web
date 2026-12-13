using Test
using Random

const _ProdPCM = Main.TimeseriesClusteringAPI.PolyphonicClusterManager
if !isdefined(Main.TimeseriesClusteringAPI, :LegacyPolyphonicClusterManager)
  Base.include(
    Main.TimeseriesClusteringAPI,
    joinpath(@__DIR__, "reference", "polyphonic_cluster_manager_legacy.jl"),
  )
end
const _LegacyPCM = Main.TimeseriesClusteringAPI.LegacyPolyphonicClusterManager

_round12(x::Real) = round(Float64(x); digits=12)

function _norm_polyseq(seq)
  [[_round12(x) for x in row] for row in seq]
end

function _norm_metrics(metrics)
  temporal = metrics.occurrence_intervals
  return (
    distance=_round12(metrics.distance),
    quantity=_round12(metrics.quantity),
    complexity=_round12(metrics.complexity),
    occurrence=(
      distance=_round12(temporal.distance),
      quantity=_round12(temporal.quantity),
      complexity=_round12(temporal.complexity),
      ready=temporal.ready,
    ),
  )
end

function _norm_cache(cache)
  rows = Any[]
  for ws in sort!(collect(keys(cache)))
    inner = cache[ws]
    vals = Any[]
    for key in sort!(collect(keys(inner)); by=string)
      push!(vals, (key=string(key), value=_round12(inner[key])))
    end
    push!(rows, (window=ws, values=vals))
  end
  return rows
end

function _norm_transform_payload(M, mgr)
  payload =
    M === _ProdPCM ?
      M.transform_clusters(mgr) :
      M.transform_clusters(mgr.clusters, mgr.min_window_size)
  rows = Any[]
  for ws in sort!(collect(keys(payload)))
    same_ws = payload[ws]
    for cid in sort!(collect(keys(same_ws)))
      cluster = same_ws[cid]
      push!(rows, (
        window=ws,
        id=cid,
        starts=sort([Tuple(Int[x for x in bounds]) for bounds in cluster["si"]]),
        representative=_norm_polyseq(cluster["as"]),
      ))
    end
  end
  return rows
end

function _norm_cluster_dict_payload(M, mgr)
  payload =
    M === _ProdPCM ?
      M.clusters_to_dict(mgr) :
      M.clusters_to_dict(mgr.clusters)

  function walk(node)
    children = node["cc"]
    normalized_children = [
      (
        id=String(cid),
        node=walk(children[cid]),
      )
      for cid in sort!(collect(keys(children)); by=x -> parse(Int, String(x)))
    ]
    return (
      starts=sort(Int[x for x in node["si"]]),
      representative=_norm_polyseq(node["as"]),
      children=normalized_children,
    )
  end

  return [
    (
      id=String(cid),
      node=walk(payload[cid]),
    )
    for cid in sort!(collect(keys(payload)); by=x -> parse(Int, String(x)))
  ]
end

function _logical_snapshot(M, mgr)
  clusters_each = M.collect_clusters_each(mgr)
  nodes = Any[]
  for ws in sort!(collect(keys(clusters_each)))
    same_ws = clusters_each[ws]
    for cid in sort!(collect(keys(same_ws)))
      node = same_ws[cid]
      push!(nodes, (
        window=ws,
        id=cid,
        starts=sort(copy(node.si)),
        representative=_norm_polyseq(node.as),
      ))
    end
  end

  timeline_payload =
    M === _ProdPCM ?
      M.clusters_to_timeline(mgr) :
      M.clusters_to_timeline(mgr.clusters, mgr.min_window_size)
  timeline = [
    (
      window=Int(item["window_size"]),
      id=String(item["cluster_id"]),
      starts=Int[x for x in item["indices"]],
    )
    for item in timeline_payload
  ]
  sort!(timeline; by=item -> (item.window, parse(Int, item.id), Tuple(item.starts)))

  return (
    data=_norm_polyseq(mgr.data),
    cluster_id_counter=mgr.cluster_id_counter,
    tasks=sort([
      hasproperty(task, :keys) ?
        (Tuple(getproperty(task, :keys)), getproperty(task, :length)) :
        (Tuple(task[1]), task[2])
      for task in mgr.tasks
    ]; by=string),
    nodes=nodes,
    timeline=timeline,
    transformed=_norm_transform_payload(M, mgr),
    cluster_dict=_norm_cluster_dict_payload(M, mgr),
    distance_cache=_norm_cache(mgr.cluster_distance_cache),
    quantity_cache=_norm_cache(mgr.cluster_quantity_cache),
    complexity_cache=_norm_cache(mgr.cluster_complexity_cache),
    metrics=_norm_metrics(M.calculate_all_extended_current_state(mgr)),
  )
end

function _assert_lossless_compression(prod)
  spans = _ProdPCM.compress_cluster_tree(prod)
  @test spans === prod.cluster_spans
  @test _ProdPCM.compressed_virtual_nodes(spans) == _ProdPCM.logical_virtual_nodes(prod)

  # Every physical span must be internally consistent and reconstruct all
  # logical ids/windows without duplicates.
  rows = _ProdPCM.logical_virtual_nodes(prod)
  ids = [row.cluster_id for row in rows]
  @test length(ids) == length(unique(ids))
  @test all(span -> length(span.cluster_ids) == length(span.versions) == length(span.fit_limits), spans)
end

function _physical_span_signature(mgr)
  function signature(span)
    return (
      window_min=span.window_min,
      window_max=span.window_max,
      cluster_ids=copy(span.cluster_ids),
      si_min=copy(span.si_min),
      representative=_norm_polyseq(span.as_max),
      versions=copy(span.versions),
      fit_limits=copy(span.fit_limits),
      children=[signature(child) for child in span.children],
    )
  end
  return [signature(span) for span in mgr.cluster_spans]
end

function _task_signature(mgr)
  return [(
    keys=copy(task.keys),
    length=task.length,
    distances=sort!(collect(task.member_squared_distances); by=first),
    representative_distance=task.representative_squared_distance,
    representative_version=task.representative_version,
  ) for task in mgr.tasks]
end

function _assert_equivalent(prod, legacy)
  @test _logical_snapshot(_ProdPCM, prod) == _logical_snapshot(_LegacyPCM, legacy)
  _assert_lossless_compression(prod)
end

function _make_managers(scenario; initial_count=nothing)
  data = deepcopy(scenario.data)
  if initial_count !== nothing
    data = deepcopy(data[1:initial_count])
  end
  prod = _ProdPCM.Manager(
    data,
    scenario.threshold,
    2,
    false;
    scenario.kwargs...,
  )
  legacy = _LegacyPCM.Manager(
    deepcopy(data),
    scenario.threshold,
    2,
    false;
    scenario.kwargs...,
  )
  return prod, legacy
end

function _run_bulk_case(scenario)
  prod, legacy = _make_managers(scenario)
  _ProdPCM.process_data!(prod)
  _LegacyPCM.process_data!(legacy)
  _ProdPCM.update_caches_permanently!(prod)
  _LegacyPCM.update_caches_permanently!(legacy)
  _assert_equivalent(prod, legacy)

  before_prod = _logical_snapshot(_ProdPCM, prod)
  before_physical = _physical_span_signature(prod)
  before_roots = copy(prod.cluster_spans)
  before_tasks = _task_signature(prod)
  before_legacy = _logical_snapshot(_LegacyPCM, legacy)
  for candidate in scenario.candidates
    pm = _ProdPCM.simulate_add_and_calculate_all_extended(prod, copy(candidate))
    lm = _LegacyPCM.simulate_add_and_calculate_all_extended(legacy, copy(candidate))
    @test _norm_metrics(pm) == _norm_metrics(lm)
    @test _logical_snapshot(_ProdPCM, prod) == before_prod
    @test _physical_span_signature(prod) == before_physical
    @test all(prod.cluster_spans[i] === before_roots[i] for i in eachindex(before_roots))
    @test _task_signature(prod) == before_tasks
    @test _logical_snapshot(_LegacyPCM, legacy) == before_legacy
  end
end

function _run_incremental_case(scenario)
  @test length(scenario.data) >= 2
  prod, legacy = _make_managers(scenario; initial_count=2)
  _ProdPCM.process_data!(prod)
  _LegacyPCM.process_data!(legacy)
  _ProdPCM.update_caches_permanently!(prod)
  _LegacyPCM.update_caches_permanently!(legacy)
  _assert_equivalent(prod, legacy)

  for value in scenario.data[3:end]
    before_physical = _physical_span_signature(prod)
    before_roots = copy(prod.cluster_spans)
    before_tasks = _task_signature(prod)
    simulated_prod = _ProdPCM.simulate_add_and_calculate_all_extended(prod, copy(value))
    simulated_legacy = _LegacyPCM.simulate_add_and_calculate_all_extended(legacy, copy(value))
    @test _norm_metrics(simulated_prod) == _norm_metrics(simulated_legacy)
    @test _physical_span_signature(prod) == before_physical
    @test all(prod.cluster_spans[i] === before_roots[i] for i in eachindex(before_roots))
    @test _task_signature(prod) == before_tasks

    _ProdPCM.add_data_point_permanently!(prod, copy(value))
    _LegacyPCM.add_data_point_permanently!(legacy, copy(value))
    _ProdPCM.update_caches_permanently!(prod)
    _LegacyPCM.update_caches_permanently!(legacy)

    # Keep the exact legacy two-phase behavior: candidate simulation and
    # committed-state aggregation are intentionally not assumed equivalent.
    _assert_equivalent(prod, legacy)
  end
end

Random.seed!(0x51A7)
random_scalar = [Float64[float(rand(0:4))] for _ in 1:18]
random_poly = [
  sort!(unique(Float64[rand(58:66) for _ in 1:rand(0:3)]))
  for _ in 1:18
]

const _compression_equivalence_scenarios = [
  (
    name="constant",
    data=[Float64[1.0] for _ in 1:16],
    threshold=0.0,
    kwargs=(range_min=0.0, range_max=4.0, max_set_size=1),
    candidates=[Float64[1.0], Float64[2.0]],
  ),
  (
    name="alternating",
    data=[Float64[isodd(i) ? 0.0 : 1.0] for i in 1:18],
    threshold=0.0,
    kwargs=(range_min=0.0, range_max=1.0, max_set_size=1),
    candidates=[Float64[0.0], Float64[1.0]],
  ),
  (
    name="periodic-3",
    data=[Float64[mod(i - 1, 3)] for i in 1:18],
    threshold=0.0,
    kwargs=(range_min=0.0, range_max=2.0, max_set_size=1),
    candidates=[Float64[0.0], Float64[2.0]],
  ),
  (
    name="branching-extensions",
    data=[Float64[0],Float64[1],Float64[0],Float64[2],Float64[0],Float64[1],Float64[0],Float64[3],Float64[0],Float64[1],Float64[0],Float64[2],Float64[0],Float64[1]],
    threshold=0.0,
    kwargs=(range_min=0.0, range_max=3.0, max_set_size=1),
    candidates=[Float64[0.0], Float64[3.0]],
  ),
  (
    name="embedded-long-repeat",
    data=[Float64[1],Float64[2],Float64[3],Float64[4],Float64[5],Float64[9],Float64[1],Float64[2],Float64[3],Float64[4],Float64[5],Float64[8],Float64[1],Float64[2],Float64[3],Float64[4],Float64[5]],
    threshold=0.0,
    kwargs=(range_min=0.0, range_max=9.0, max_set_size=1),
    candidates=[Float64[6.0], Float64[1.0]],
  ),
  (
    name="rests-and-notes",
    data=[Float64[], Float64[60], Float64[], Float64[60], Float64[], Float64[60],
          Float64[], Float64[62], Float64[], Float64[60], Float64[], Float64[60]],
    threshold=0.0,
    kwargs=(range_min=36.0, range_max=120.0, max_set_size=1),
    candidates=[Float64[], Float64[60]],
  ),
  (
    name="polyphonic-chords",
    data=[
      Float64[60,64], Float64[62,65], Float64[60,64], Float64[62,65],
      Float64[60,64], Float64[67,71], Float64[60,64], Float64[62,65],
      Float64[60,64], Float64[62,65], Float64[60,64], Float64[67,71],
    ],
    threshold=0.0,
    kwargs=(range_min=36.0, range_max=120.0, max_set_size=4),
    candidates=[Float64[60,64], Float64[62,65]],
  ),
  (
    name="varying-cardinality",
    data=[
      Float64[60], Float64[60,64], Float64[60], Float64[60,64],
      Float64[60], Float64[60,64,67], Float64[60], Float64[60,64],
      Float64[60], Float64[60,64],
    ],
    threshold=0.0,
    kwargs=(range_min=36.0, range_max=120.0, max_set_size=4),
    candidates=[Float64[60], Float64[60,64]],
  ),
  (
    name="approximate-merge",
    data=[Float64[0.00],Float64[0.10],Float64[0.01],Float64[0.11],Float64[0.02],Float64[0.12],Float64[0.03],Float64[0.13],Float64[0.04],Float64[0.14]],
    threshold=0.08,
    kwargs=(range_min=0.0, range_max=1.0, max_set_size=1),
    candidates=[Float64[0.05], Float64[0.15]],
  ),
  (
    name="contextual-global-halves",
    data=[Float64[x] for x in [0,1,0,2,0,1,0,3,0,1,0,2,0,1,0,4,0,1]],
    threshold=0.12,
    kwargs=(
      max_set_size=1,
      scale_mode=:contextual_global_halves,
      contextual_min_width=1.0,
    ),
    candidates=[Float64[0.0], Float64[2.0]],
  ),
  (
    name="ordered-vector",
    data=[
      Float64[60,0.5],Float64[62,0.8],Float64[60,0.5],Float64[62,0.8],Float64[60,0.5],Float64[64,0.3],
      Float64[60,0.5],Float64[62,0.8],Float64[60,0.5],Float64[62,0.8],
    ],
    threshold=0.03,
    kwargs=(
      range_min=0.0,
      range_max=127.0,
      max_set_size=2,
      point_distance_mode=:ordered_vector,
      point_axis_ranges=Float64[127.0,1.0],
    ),
    candidates=[Float64[60,0.5], Float64[64,0.3]],
  ),
  (
    name="streamwise-surface",
    data=[
      Float64[60.0, 129.0 + 67.0],
      Float64[62.0, 129.0 + 69.0],
      Float64[60.0, 129.0 + 67.0],
      Float64[62.0, 129.0 + 69.0],
      Float64[60.0, 129.0 + 67.0],
      Float64[64.0, 129.0 + 71.0],
      Float64[60.0, 129.0 + 67.0],
      Float64[62.0, 129.0 + 69.0],
    ],
    threshold=0.02,
    kwargs=(
      range_min=0.0,
      range_max=400.0,
      max_set_size=2,
      use_streamwise_surface_average=true,
      stream_axis_offset=129.0,
      stream_axis_capacity=2,
    ),
    candidates=[Float64[60.0,196.0], Float64[64.0,200.0]],
  ),
  (
    name="recency",
    data=[Float64[mod(i - 1, 4)] for i in 1:18],
    threshold=0.0,
    kwargs=(range_min=0.0, range_max=3.0, max_set_size=1, recency=0.7),
    candidates=[Float64[0.0], Float64[3.0]],
  ),
  (
    name="repeated-continuation",
    data=[Float64[x] for x in [0,7,4,7,0,7,4,7,0,7,4,7]],
    threshold=0.02,
    kwargs=(range_min=0.0, range_max=11.0, max_set_size=1),
    candidates=[Float64[x] for x in 0:11],
  ),
  (
    name="seeded-random-scalar",
    data=random_scalar,
    threshold=0.12,
    kwargs=(range_min=0.0, range_max=4.0, max_set_size=1),
    candidates=[Float64[0.0], Float64[4.0]],
  ),
  (
    name="seeded-random-polyphonic",
    data=random_poly,
    threshold=0.08,
    kwargs=(range_min=36.0, range_max=120.0, max_set_size=4),
    candidates=[Float64[], Float64[60,64]],
  ),
]

@testset "polyphonic compression preserves legacy behavior" begin
  for scenario in _compression_equivalence_scenarios
    @testset "$(scenario.name) bulk" begin
      _run_bulk_case(scenario)
    end
    @testset "$(scenario.name) incremental" begin
      _run_incremental_case(scenario)
    end
  end
end


@testset "long child clusters retain a repeated immediate parent" begin
  # Two exact length-5 prefixes followed by different sixth values. The
  # length-5 cluster must first contain both starts; extending to length 6 then
  # legitimately branches into singleton children because the continuations
  # differ. This is the shape that can look like "6 ·1, 6 ·1" in the
  # compressed UI even though the logical window-5 parent has two occurrences.
  data = [Float64[x] for x in [
    1,2,3,4,5,9,
    1,2,3,4,5,8,
    7,7,
  ]]
  mgr = _ProdPCM.Manager(
    data,
    0.0,
    2,
    true;
    max_set_size=1,
    scale_mode=:contextual_global_halves,
    contextual_min_width=1.0,
  )
  _ProdPCM.process_data!(mgr)

  rows = _ProdPCM.logical_virtual_nodes(mgr)
  by_id = Dict(row.cluster_id => row for row in rows)
  length6 = [row for row in rows if row.window_size == 6]
  @test !isempty(length6)

  singleton_length6 = [row for row in length6 if length(row.si) == 1]
  @test length(singleton_length6) >= 2
  for child in singleton_length6
    @test child.parent_id !== nothing
    parent = by_id[child.parent_id]
    @test parent.window_size == 5
    @test length(parent.si) >= 2
  end

  # The physical compressed representation must reconstruct exactly the same
  # logical ancestry and occurrence sets.
  @test _ProdPCM.compressed_virtual_nodes(mgr.cluster_spans) == rows
end

function _count_compressed_spans(spans)
  total = length(spans)
  for span in spans
    total += _count_compressed_spans(span.children)
  end
  return total
end

@testset "lossless view actually compresses repeated chains" begin
  data = [Float64[mod(i - 1, 2)] for i in 1:24]
  mgr = _ProdPCM.Manager(data, 0.0, 2; range_min=0.0, range_max=1.0, max_set_size=1)
  _ProdPCM.process_data!(mgr)
  spans = _ProdPCM.compress_cluster_tree(mgr)
  logical_count = length(_ProdPCM.logical_virtual_nodes(mgr))
  compressed_count = _count_compressed_spans(spans)
  @test compressed_count <= logical_count
  @test any(span -> span.window_max > span.window_min, spans) ||
        compressed_count < logical_count
  @test _ProdPCM.compressed_virtual_nodes(spans) ==
        _ProdPCM.logical_virtual_nodes(mgr)
end


@testset "physical compressed storage survives append and simulation rollback" begin
  data = [Float64[mod(i - 1, 3)] for i in 1:18]
  mgr = _ProdPCM.Manager(data, 0.0, 2; range_min=0.0, range_max=2.0, max_set_size=1)
  _ProdPCM.process_data!(mgr)

  committed_rows = deepcopy(_ProdPCM.logical_virtual_nodes(mgr))
  committed_physical = deepcopy(mgr.cluster_spans)

  _ProdPCM.simulate_add_and_calculate_all_extended(mgr, Float64[1.0])
  @test _ProdPCM.logical_virtual_nodes(mgr) == committed_rows
  @test _ProdPCM.compressed_virtual_nodes(mgr.cluster_spans) ==
        _ProdPCM.compressed_virtual_nodes(committed_physical)

  _ProdPCM.add_data_point_permanently!(mgr, Float64[0.0])
  @test !isempty(mgr.cluster_spans)
  @test _ProdPCM.compressed_virtual_nodes(mgr.cluster_spans) ==
        _ProdPCM.logical_virtual_nodes(mgr)
end


@testset "production code does not depend on physical cluster storage" begin
  repo_root = normpath(joinpath(@__DIR__, ".."))
  source_roots = [
    joinpath(repo_root, "src", "controllers"),
    joinpath(repo_root, "src", "music"),
    joinpath(repo_root, "src", "polyphonic", "multi_stream_manager.jl"),
    joinpath(repo_root, "src", "voice"),
  ]

  offenders = String[]
  for root in source_roots
    paths = if isfile(root)
      String[root]
    elseif isdir(root)
      String[
        joinpath(dir, file)
        for (dir, _, files) in walkdir(root)
        for file in files
        if endswith(file, ".jl")
      ]
    else
      String[]
    end

    for path in paths
      text = read(path, String)
      if occursin("working_clusters", text) || occursin("cluster_spans", text)
        push!(offenders, relpath(path, repo_root))
      end
    end
  end

  @test isempty(offenders)
end


@testset "compressed cluster public accessor contract" begin
  data = [Float64[mod(i - 1, 3)] for i in 1:18]
  mgr = _ProdPCM.Manager(
    deepcopy(data),
    0.0,
    2,
    false;
    range_min=0.0,
    range_max=2.0,
    max_set_size=1,
  )
  _ProdPCM.process_data!(mgr)
  _ProdPCM.update_caches_permanently!(mgr)

  by_window = _ProdPCM.collect_clusters_each(mgr)
  @test !isempty(by_window)
  for (_, same_window) in by_window
    for (_, ref) in same_window
      @test _ProdPCM.cluster_starts(ref) == sort(copy(ref.si))
      @test _ProdPCM.cluster_representative(ref) == ref.as
      @test _ProdPCM.cluster_version(ref) == ref.version
    end
  end

  # The JSON/UI-facing shape intentionally stays legacy-compatible even
  # though the physical store is compressed.
  timeline = _ProdPCM.clusters_to_timeline(mgr)
  @test all(haskey(row, "window_size") && haskey(row, "cluster_id") && haskey(row, "indices") for row in timeline)
  transformed = _ProdPCM.transform_clusters(mgr)
  @test all(
    haskey(cluster, "si") && haskey(cluster, "as")
    for same_window in values(transformed)
    for cluster in values(same_window)
  )
end

@testset "Representative prefix reuse and invalidation" begin
  pcm = _ProdPCM
  mgr = pcm.Manager([[0.0], [1.0]], 0.0, 2)
  parent = pcm.TreeClusterRef(1, pcm._new_cluster_node([0], [[0.0], [1.0]]))
  child = pcm.TreeClusterRef(2, pcm._new_cluster_node([0], [[0.0], [1.0], [2.0]]))
  task(v) = pcm.ClusterTask([1], 2, Dict{Int,Float64}(), 0.0, v)
  check(v) = pcm._can_extend_representative_distance(mgr, task(v), parent, child)
  @test check(0)
  @test mgr.prefix_matches[2] == (0, 0, true)
  child.node.as[1] = [4.0]
  child.node.version += 1
  @test !check(0)
  @test mgr.prefix_matches[2] == (0, 1, false)
  parent.node.as[1] = [4.0]
  parent.node.version += 1
  @test !check(0)
  @test check(1)
  pcm.start_transaction!(mgr)
  @test check(1)
  pcm.rollback!(mgr)
  @test mgr.prefix_matches[2] == (1, 1, true)
end

@testset "Aligned suffixes share rows until an independent return" begin
  pcm = _ProdPCM
  mgr = pcm.Manager(Vector{Float64}[], 2/64, 2; max_set_size=1,
    scale_mode=:range_fixed, range_min=32, range_max=96)
  for pitch in (40, 50, 60, 70, 80, 95, 41, 51, 61, 71, 81)
    pcm.add_data_point_permanently!(mgr, [Float64(pitch)])
  end
  pcm.finalize_cluster_storage!(mgr)
  function ending_at(starts, width)
    pending = copy(mgr.cluster_spans)
    while !isempty(pending)
      span = pop!(pending)
      append!(pending, span.children)
      if span.window_min <= width <= span.window_max
        ref = pcm.SpanClusterRef(span, width - span.window_min + 1)
        pcm.cluster_starts(ref) == starts && return ref
      end
    end
    error("missing cluster of width $width at $starts")
  end
  theme = ending_at([0, 6], 5)
  suffix = ending_at([2, 8], 3)
  expected = [[40.5], [50.5], [60.5], [70.5], [80.5]]
  @test pcm.cluster_representative(theme) == expected
  @test all(pcm._cluster_as_view(theme)[i+2] === pcm._cluster_as_view(suffix)[i] for i in 1:3)
  pcm.cluster_representative(suffix)[1][1] = -1
  @test pcm.cluster_representative(theme) == expected
  for pitch in (34, 62, 72, 82)
    pcm.add_data_point_permanently!(mgr, [Float64(pitch)])
  end
  @test pcm.cluster_representative(ending_at([2, 8, 12], 3)) == [[61.0], [71.0], [81.0]]
  @test pcm.cluster_representative(ending_at([0, 6], 5)) == expected
end
