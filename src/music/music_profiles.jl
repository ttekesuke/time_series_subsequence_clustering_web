# Replay actual observations. This function never sees the generation targets.
function music_profiles(scoring, key, values, ids, recency; threshold=Config.DEFAULT_POLYPHONIC_MERGE_THRESHOLD_RATIO,check=()->nothing)
  width = scoring.profile_width(key)
  streams = values["streams"]
  by_id = Dict(string(id)=>scoring.profile_series(
    _make_poly_series(streams[string(id)]),width,recency;dimension=key,threshold=threshold,check=check) for id in ids)
  if key in ("note","tie")
    rows = _make_poly_series(values["global"])
  else
    # Match the stable stream encoding used by generate_polyphonic. Missing
    # voices keep their slot. Do not turn rests into a pitch of zero.
    offset = scoring.profile_offset(key)
    rows = Vector{Float64}[
      Float64[float(streams[string(id)][i])+(slot-1)*offset
        for (slot,id) in enumerate(ids) if streams[string(id)][i] !== nothing]
      for i in eachindex(values["global"])]
  end
  return Dict("streams"=>by_id,
    "global"=>scoring.profile_series(rows,width,recency;dimension=key,threshold=threshold,check=check))
end
