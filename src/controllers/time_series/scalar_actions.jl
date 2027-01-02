function analyse()
  t0 = time()

  payload = _payload()
  p = _subhash(payload, "analyse")

  raw_series = get(p, "time_series", Any[])
  data = Int[]
  for v in raw_series
    push!(data, _parse_int(v))
  end

  merge_threshold_ratio = _parse_float(get(p, "merge_threshold_ratio", Config.DEFAULT_MERGE_THRESHOLD_RATIO))
  contextual_min_width = _parse_float(get(p, "contextual_min_width", Config.DEFAULT_CONTEXTUAL_MIN_WIDTH))
  min_window_size = Config.SUBSEQUENCE_MIN_WINDOW_SIZE
  calculate_distance_when_added_subsequence_to_cluster = true

  manager = PolyphonicClusterManager.Manager(
    Vector{Float64}[[float(v)] for v in data],
    merge_threshold_ratio,
    min_window_size,
    calculate_distance_when_added_subsequence_to_cluster;
    scale_mode = :contextual_global_halves,
    contextual_min_width = contextual_min_width
  )

  PolyphonicClusterManager.process_data!(manager)

  processing_time_s = round(time() - t0; digits=Config.PROCESSING_TIME_DIGITS)
  println("analyse processing time (s): ", processing_time_s)

  response = Dict(
    "compressedClusterSpans" => PolyphonicClusterManager.compressed_clusters_payload(manager),
    "timeSeries" => data,
    "processingTime" => processing_time_s
  )
  if get(p, "compact_cluster_view", false) != true
    response["clusteredSubsequences"] = PolyphonicClusterManager.clusters_to_timeline(manager)
    response["clusters"] = PolyphonicClusterManager.clusters_to_dict(manager)
  end
  return response
end

generate() = generate_scalar(_subhash(_payload(), "generate"))

function generate_scalar(p)
  t0 = time()


  first_elements = _parse_csv_ints(string(get(p, "first_elements", "")))
  function target_curve(name)
    raw = get(p,name,"")
    raw isa AbstractString || _invalid_generate_request("invalid_profile","$name must be CSV")
    result = Float64[]
    for token in split(raw,',';keepempty=true)
      v = tryparse(Float64,strip(token))
      v !== nothing && 0<=v<=1 ||
        _invalid_generate_request("invalid_profile","$name requires a value in [0,1] at each step")
      push!(result,v)
    end
    return result
  end
  get(p,"profile_mode","both")=="both" ||
    _invalid_generate_request("invalid_profile","Both Complexity and Surprise are required")
  complexity_targets = target_curve("complexity_transition")
  surprise = target_curve("surprise_transition")
  steps = length(complexity_targets)
  steps>0 && length(surprise)==steps ||
    _invalid_generate_request("invalid_profile","Target curves must be nonempty and have equal length")
  recency_centers = _parse_csv_floats(string(get(p, "recency_center", "")))
  merge_threshold_ratio = _parse_float(get(p, "merge_threshold_ratio", Config.DEFAULT_MERGE_THRESHOLD_RATIO))
  contextual_min_width = _parse_float(get(p, "contextual_min_width", Config.DEFAULT_CONTEXTUAL_MIN_WIDTH))

  candidate_min_master = _parse_int(get(p, "range_min", Config.DEFAULT_RANGE_MIN))
  candidate_max_master = _parse_int(get(p, "range_max", Config.DEFAULT_RANGE_MAX))
  candidate_min_master <= candidate_max_master || _invalid_generate_request(
    "invalid_range",
    "generate.range_min must be less than or equal to generate.range_max.",
  )

  min_window_size = Config.SUBSEQUENCE_MIN_WINDOW_SIZE
  calculate_distance_when_added_subsequence_to_cluster = false

  all(v->0<=v<=1,recency_centers) || _invalid_generate_request("invalid_profile","Recency outside [0,1]")
  recencies = [i<=length(recency_centers) ? recency_centers[i] : 0.75 for i in 1:steps]
  manager = PolyphonicClusterManager.Manager(
    ProfileRow[],
    merge_threshold_ratio,
    min_window_size,
    calculate_distance_when_added_subsequence_to_cluster;
    scale_mode = :range_fixed,
    range_min = candidate_min_master,
    range_max = candidate_max_master,
    contextual_min_width = contextual_min_width,
    enable_occurrence_intervals = false
  )

  method=get(p,"prediction_method","classic")
  method in ("classic","H","Last","Gap","Learn") || _invalid_generate_request("invalid_profile","Unknown prediction_method")
  results,profile = generate_paired!(manager,first_elements,complexity_targets,surprise,
    recencies,candidate_min_master,candidate_max_master; method=method)
  processing_time_s = round(time() - t0; digits=Config.PROCESSING_TIME_DIGITS)

  complexity_transition_stream = Any[missing for _ in first_elements]
  append!(complexity_transition_stream, complexity_targets)

  response = Dict(
    "compressedClusterSpans" => PolyphonicClusterManager.compressed_clusters_payload(manager),
    "timeSeries" => results,
    "complexityTransition" => complexity_transition_stream,
    "processingTime" => processing_time_s
  )
  response["surpriseTransition"] = vcat(fill(nothing,length(first_elements)),surprise)
  response["profile"] = profile
  if get(p, "compact_cluster_view", false) != true
    response["clusteredSubsequences"] = PolyphonicClusterManager.clusters_to_timeline(manager)
    response["clusters"] = PolyphonicClusterManager.clusters_to_dict(manager)
  end
  return response
end
