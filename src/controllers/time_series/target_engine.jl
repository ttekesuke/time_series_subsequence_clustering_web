# A separate cache selects the single-series Mix metric while keeping classic compatible.
struct MixCache
  gaps::Dict{Tuple{Vector{Int},Float64,Float64},Float64}
end
# C4. Occurrences share the mass at their end position across all lengths.
# Cache only within a request: the keys include the recency and merge tolerance.
function profile_manager(width, threshold; low=0.)
  PolyphonicClusterManager.Manager(ProfileRow[],threshold,2,false;
    range_min=low,range_max=low+width,enable_occurrence_intervals=false)
end

z_scale(n,r) = n^(1-r) + r*log2(n)

function gap_complexity(js, threshold, r, cache, mix)
  gaps = diff(js)
  all(==(first(gaps)),gaps) && return 0.
  get!(cache isa MixCache ? cache.gaps : cache,(gaps,r,threshold)) do
    m = profile_manager(1.,threshold)
    for g in gaps
      PolyphonicClusterManager.add_data_point_permanently!(m,[g/(g+first(gaps))])
    end
    first(profile_dispersion(m,1.,r,nothing; mix=mix))
  end
end

# Global rows may omit a voice. Match the sorted slots before comparing
# representatives, so that a rest never shifts the remaining voices left.
function representative_distance(a,b,width,lo,offset)
  offset == 0 && return profile_distance(a,b,width)
  i = j = 1
  count = 0
  dist = 0.
  while i<=length(a) && j<=length(b)
    x = floor(Int,(a[i]-lo)/offset)
    y = floor(Int,(b[j]-lo)/offset)
    dist += x==y ? min(abs(a[i]-b[j])/width,1.) : 1.
    i += x<=y
    j += y<=x
    count += 1
  end
  unmatched = length(a)-i+1 + length(b)-j+1
  return (dist+unmatched)/max(count+unmatched,1)
end

function profile_dispersion(m,width,r,cache,key=nothing; mix=(cache isa MixCache || key !== nothing), baseline=nothing)
  lo,offset = key===nothing ? (0.,0.) : music_grid(key)[1:2]
  n = length(m.data)
  levels = PolyphonicClusterManager.collect_clusters_each(m)
  mult = zeros(Int,n)
  for (k,group) in levels, v in values(group), i in PolyphonicClusterManager._cluster_si_view(v)
    mult[i+k] += 1
  end
  decay = mix ? z_scale(n,r) : n^(1-r)
  # Z uses the same per-end mass as dispersion. Cache repeated spans
  # only for this candidate, never across different hypothetical notes.
  units = Dict{Tuple{Int,Int},Float64}()
  correction = 0.
  w = [exp(-(n-j)*r/decay) for j in 1:n]
  z = den = timing = 0.
  for k in sort!(collect(keys(levels)))
    group = levels[k]
    ss = sw = sq = cost = 0.
    # Scalar fast path is the weighted all-pairs identity. With changing
    # polyphony, compare the representative sets explicitly, including rests.
    scalar = all(v -> all(row -> length(row)==1 && (offset==0 || row[1]<lo+offset), PolyphonicClusterManager._cluster_as_view(v)),values(group))
    mu = zeros(k)
    seen = Tuple{Float64,Vector{ProfileRow}}[]
    for id in sort!(collect(keys(group)))
      v = group[id]
      js = PolyphonicClusterManager._cluster_si_view(v)
      q = u = 0.
      for (pos,i) in enumerate(js)
        q += w[i+k]
        t = w[i+k]/mult[i+k]
        cost += t
        if baseline !== nothing && pos > 1 && t > 0
          gap = i-js[pos-1]
          unit = gap == 1 ? 0. : get!(units,(i+k,gap)) do
            rows = @view m.data[i+k-gap+1:i+k]
            key === nothing ? scalar_unit(rows,width) : first(music_diversity(rows,key,0.; unit=true))
          end
          correction += t*(k/(k+gap))*(unit-baseline)
        end
        pos >= 4 && (u += t) # two or more gaps are needed before timing contributes
      end
      q == 0 && continue
      if cache !== nothing && u > 0
        timing += u*gap_complexity(js,m.merge_threshold_ratio,r,cache,mix)
      end
      rep = PolyphonicClusterManager._cluster_as_view(v)
      if scalar
        for j in 1:k
          d = rep[j][1]-mu[j]
          sq += sw*(q/(sw+q))*d*d
          mu[j] += d*(q/(sw+q))
        end
      else
        for (p,other) in seen
          sq += p*q*sum(representative_distance(rep[j],other[j],width,lo,offset)^2 for j in 1:k)
        end
        push!(seen,(q,collect(rep)))
      end
      sw += q
      ss += q*q
    end
    sw == 0 && continue
    d = scalar ? sqrt(2*sq/(sw*k))/width : sqrt(2*sq/(sw^2*k))
    mix || (d *= max(0.,1-ss/sw^2))
    z += cost*d
    den += cost
  end
  scores = den == 0 ? (0.,0.) : (z/den,timing/den)
  baseline === nothing && return scores
  return scores..., den == 0 ? baseline : clamp(baseline+correction/den,0.,1.)
end

function scalar_unit(rows,width)
  counts = Dict{Float64,Int}()
  squares = 0
  for row in rows
    b = get(counts,row[1],0)
    squares += 2*b+1
    counts[row[1]] = b+1
  end
  clamp((length(rows)^2/squares-1)/width,0.,1.)
end

# Effective number of occupied values, normalized to [0,1]. Keep the
# single-series calculation identical to the integer C4 experiment.
function effective_diversity(bins, intervals)
  length(bins) <= 1 && return 0.
  total = sum(values(bins))
  total > 0 || return 0.
  h = sum(-(q/total)*log(q/total) for q in values(bins) if q>0)
  return clamp(expm1(h)/intervals,0.,1.)
end

function integer_diversity(data,width,r)
  n = length(data)
  bins = Dict{Float64,Float64}()
  decay = n^(1-r)
  for (j,row) in enumerate(data)
    isempty(row) && continue
    bins[row[1]] = get(bins,row[1],0.) + exp(-(n-j)*r/decay)
  end
  return effective_diversity(bins,width)
end

# (lowest value, distance between stable stream slots, grid intervals).
# Note and tie global rows are scalar summaries. Embeddings already have
# one coordinate per column. All other global rows carry stable slot offsets.
function music_grid(key)
  if key == "area"
    lo = Config.area_band_low_min()
    return (Float64(lo),profile_offset(key),div(Config.area_band_low_max()-lo,Config.AREA_BAND_SIZE))
  elseif key == "note"
    return (Float64(Config.abs_pitch_min()),0.,Config.abs_pitch_max()-Config.abs_pitch_min())
  elseif key == "chord_range"
    return (0.,profile_offset(key),length(Config.CHORD_RANGE_SEARCH_RANGE)-1)
  elseif key == "tie"
    return (0.,0.,length(Config.TIE_STEPS)-1)
  end
  return (0.,key=="voice_token" ? 0. : profile_offset(key),length(Config.FLOAT_STEPS)-1)
end

# Quantize only the histogram. Clustering, prediction and representative
# distances use the original observations. Pool lane scores by active mass,
# never mix a high constant voice with a low constant voice in one histogram.
function music_diversity(data,key,r; unit=false)
  lo,offset,intervals = music_grid(key)
  scale = key=="area" ? 1/Config.AREA_BAND_SIZE :
          key in ("note","chord_range") ? 1. : Float64(intervals)
  n = length(data)
  decay = z_scale(n,r)
  self = 0.
  lanes = Dict{Int,Vector{Float64}}()
  total = 0.
  for (j,row) in enumerate(data)
    w = exp(-(n-j)*r/decay)
    total += w
    self += w*w
    for (col,x) in enumerate(row)
      slot = offset==0 ? col-1 : max(0,floor(Int,(x-lo)/offset))
      value = x-lo-slot*offset
      bin = clamp(round(Int,value*scale),0,intervals)+1
      counts = get!(lanes,slot) do
        zeros(intervals+2)
      end
      counts[bin] += w
    end
  end
  score = mass = 0.
  for counts in values(lanes)
    active = sum(counts)
    active > 0 || continue
    # A missing slot is a rest, distinct from a sounding zero.
    rest = total-active
    has_rest = rest > eps(total)*n
    has_rest && (counts[end] = rest)
    # Sample distinct positions for the baseline. Inside a repeat unit
    # use its observed distribution without the finite-sample correction.
    same = sum(abs2,counts)/total^2
    if !unit && total^2 > self
      same = (same-self/total^2)/(1-self/total^2)
    end
    span = intervals+has_rest
    score += active*clamp((inv(max(same,1/(1+span)))-1)/span,0.,1.)
    mass += active
  end
  return (mass>0 ? score/mass : 0., intervals)
end

function c4(m,width,r,cache,key=nothing)
  length(m.data)<2 && return 0.
  diversity,intervals = key===nothing ?
    (cache isa MixCache ? mix_diversity(m.data,width,r) : integer_diversity(m.data,width,r),width) : music_diversity(m.data,key,r)
  if cache isa MixCache || key !== nothing
    d,a,diversity = profile_dispersion(m,width,r,cache,key; baseline=diversity)
  else
    d,a = profile_dispersion(m,width,r,cache,key)
  end
  # Twice the standard deviation of a uniform grid on [0,1].
  uniform = sqrt((intervals+2)/(3*intervals))
  spread = min(1.,sqrt(2.)*d/uniform)
  structure = clamp(spread+(1-spread)*sqrt(2.)*a,0.,1.)
  return sqrt(structure*diversity)
end

# One vote per matching historical endpoint and length, latest endpoint wins ties.
function cluster_prediction(m,width)
  n = length(m.data)
  n < 2 && return nothing
  votes = Dict{ProfileRow,Tuple{Int,Int}}()
  for task in m.tasks, start in keys(task.member_squared_distances)
    j = start + task.length
    j < n || continue
    row = m.data[j+1]
    count,lastpos = get(votes,row,(0,0))
    votes[row] = (count+1,max(lastpos,j))
  end
  !isempty(votes) && return argmax(votes)
  isempty(m.data[end]) && return nothing
  best = 1.
  result = nothing
  for j in n-1:-1:1
    isempty(m.data[j]) && continue
    d = profile_distance(m.data[j],m.data[end],width)
    if d < best
      result,best = m.data[j+1],d
    end
  end
  return result
end

# Online scalar experts: cluster successor, repeated intervals, repeated changes.
const ExpertStats = Tuple{Float64,Int,Int}
mutable struct ScalarPrediction
  stats::Vector{ExpertStats}
  path::Vector{Float64}
  changes::Dict{Int,Tuple{ExpertStats,ExpertStats}}
end
ScalarPrediction() = ScalarPrediction(fill((0.,0,0),2),ones(2),Dict())
function advance_expert(state,g,u,count)
  b,k,n = state
  g === nothing && return (b+log2(count),k,n)
  hit = g==u
  p = hit ? (k+0.5)/(n+1) : (n-k+0.5)/(max(count-1,1)*(n+1))
  return (b-log2(p),k+hit,n+1)
end

function scalar_prediction!(state::ScalarPrediction,m,lo,hi,u=nothing)
  x = [a[1] for a in m.data]
  n = length(x)
  count = hi-lo+1
  base = cluster_prediction(m,max(count-1,1))
  delta = diff(x)
  z = suffix_matches(delta)
  interval = nothing
  if length(z)>1
    len,i = findmax(view(z,2:length(z)))
    if len>0
      y = x[end]+delta[end-i+1]
      lo<=y<=hi && (interval=y)
    end
  end
  guesses = (isnothing(base) ? nothing : base[1],interval)
  prior = [min(state.path[i],state.path[3-i]+log2(max(n,1))) for i in 1:2]
  a = guesses[2]!==nothing && (guesses[1]===nothing || prior[2]<prior[1]) ? 2 : 1
  orig = chosen = guesses[a]
  best = 0.
  for p in 2:div(n,3)
    all(j->2*x[n-2p+j]==x[n-3p+j]+x[n-p+j],1:p) || continue
    any(j->x[n-2p+j]!=x[n-p+j],1:p) || continue
    v = 2*x[n-p+1]-x[n-2p+1]
    lo<=v<=hi || continue
    b,c = get(state.changes,p,((0.,0,0),(0.,0,0)))
    saving = b[1]-c[1]-(2*ndigits(p-1;base=2)-1)
    if saving>0 && saving>=best
      chosen,best = v,saving
    end
    if u!==nothing
      state.changes[p] = (advance_expert(b,orig,u,count),advance_expert(c,v,u,count))
    end
  end
  if u!==nothing
    for i in 1:2
      b = state.stats[i]
      c = advance_expert(b,guesses[i],u,count)
      state.path[i] = prior[i]+c[1]-b[1]
      state.stats[i] = c
    end
  end
  return chosen
end

# Trial writes are rolled back even if scoring throws.
function trial_complexity(m,row,width,r,cache,key=nothing)
  if length(m.data)<2
    branch = deepcopy(m)
    PolyphonicClusterManager.add_data_point_permanently!(branch,row)
    return c4(branch,width,r,cache,key)
  end
  oldwidth = m.value_width
  PolyphonicClusterManager.start_transaction!(m)
  try
    PolyphonicClusterManager.reset_updated_ids_for_simulation!(m)
    PolyphonicClusterManager.add_data_point_permanently!(m,row)
    return c4(m,width,r,cache,key)
  finally
    PolyphonicClusterManager.rollback!(m)
    m.value_width = oldwidth
  end
end

# Score one candidate and its predicted continuation without changing committed history.
function prediction_run_loss(m,state,u,i,stop,C,R,lo,hi,cache,reference=nothing)
  branch = deepcopy(m)
  st = deepcopy(state)
  loss = 0.
  for j in i:stop
    if j>i
      u = scalar_prediction!(st,branch,lo,hi)
      (isnothing(u) || !(lo<=u<=hi)) && return Inf
    end
    scalar_prediction!(st,branch,lo,hi,u)
    PolyphonicClusterManager.add_data_point_permanently!(branch,Float64[u])
    error = abs(c4(branch,max(hi-lo,1),R[j],cache)-C[j])
    if reference !== nothing && j-i < length(reference)
      distance = abs(u-reference[j-i+1])/max(hi-lo,1)
      error = C[j]*error + (1-C[j])*distance
    end
    loss += error
  end
  return loss
end

# Accumulate target misses only where a prediction can be followed or rejected.
# Compensated addition avoids drifting past half-integer boundaries on long curves.
struct SurpriseBudget
  total::Float64
  correction::Float64
end
SurpriseBudget() = SurpriseBudget(0.,0.)
miss_count(b::SurpriseBudget) = round(Int,b.total,RoundNearestTiesUp)

function advance_budget(b::SurpriseBudget, s)
  y = s - b.correction
  total = b.total + y
  next = SurpriseBudget(total, (total-b.total)-y)
  return next, miss_count(next)>miss_count(b)
end

# Forecast only until the next scheduled miss. Re-evaluate after each real note.
function prediction_run_end(b, S, i)
  for j in i+1:length(S)
    b, miss = advance_budget(b,S[j])
    miss && return j-1
  end
  return length(S)
end

include("scalar_mix.jl")

# Preserve the continuation that would have played without this miss.
function variation_reference(m,state,g,i,stop,C,R,lo,hi,cache)
  state isa MixPrediction || return nothing
  i>1 && C[i]>C[i-1] && R[i]<1 || return nothing
  C[i]<trial_complexity(m,Float64[g],hi-lo,R[i],cache) || return nothing
  reference = Int[g]
  i==stop && return reference
  branch = deepcopy(m)
  st = deepcopy(state)
  for j in i:stop-1
    C[j+1] > C[j] && R[j+1]<1 || break
    u = last(reference)
    scalar_prediction!(st,branch,lo,hi,u)
    PolyphonicClusterManager.add_data_point_permanently!(branch,[float(u)])
    next = scalar_prediction!(st,branch,lo,hi)
    (isnothing(next) || !(lo<=next<=hi)) && return nothing
    push!(reference,next)
  end
  reference
end

# For a one-note interval, trial_complexity computes that loss by rollback.
function scalar_choice(m,state,g,i,stop,C,R,lo,hi,width,cache)
  support = state isa MixPrediction ? mix_support(m,R[i],lo,hi) : nothing
  reference = variation_reference(m,state,g,i,stop,C,R,lo,hi,cache)
  return argmin((v for v in lo:hi if v!=g)) do v
    loss = stop==i ? abs(trial_complexity(m,Float64[v],width,R[i],cache)-C[i]) :
      prediction_run_loss(m,state,v,i,stop,C,R,lo,hi,cache,reference)
    if stop==i && reference !== nothing
      loss = C[i]*loss + (1-C[i])*abs(v-g)/width
    end
    evidence = isnothing(support) ? 0. : support[v-lo+1]
    (loss,-evidence,abs(v-g),v)
  end
end

function generate_paired!(m,seed,C,S,R,lo,hi; method="classic")
  mixed = method != "classic"
  state = mixed ? MixPrediction(R,length(seed),method) : ScalarPrediction()
  cache = Dict{Tuple{Vector{Int},Float64,Float64},Float64}()
  mixed && (cache = MixCache(cache))
  profile = Dict{String,Any}(key=>Union{Nothing,Float64}[] for key in PROFILE_KEYS)
  profile["exactLength"] = Int[]
  values = copy(seed)
  width = max(hi-lo,1)
  function commit!(u,r)
    pred = scalar_prediction!(state,m,lo,hi,u)
    row = Float64[u]
    ctx = profile_context(m.data,width,r)
    details = profile_score(ctx,row)
    PolyphonicClusterManager.add_data_point_permanently!(m,row)
    for key in PROFILE_KEYS
      val = key=="combined" ? c4(m,width,r,cache) :
            key=="surprise" ? (isnothing(pred) ? nothing : Float64(pred!=u)) :
            getproperty(details,Symbol(key))
      push!(profile[key],val)
    end
    push!(profile["exactLength"],ctx.longest)
  end
  for u in seed
    commit!(u,first(R))
  end
  budget = SurpriseBudget()
  for i in eachindex(C)
    g = scalar_prediction!(state,m,lo,hi)
    available = g!==nothing && lo<=g<=hi
    miss = false
    if available && lo<hi
      budget,miss = advance_budget(budget,S[i])
    end
    if !available
      # No forecast to follow or reject yet.
      u = argmin(v->abs(trial_complexity(m,Float64[v],width,R[i],cache)-C[i]),lo:hi)
    elseif miss
      stop = prediction_run_end(budget,S,i)
      u = scalar_choice(m,state,g,i,stop,C,R,lo,hi,width,cache)
    else
      u = Int(g)
    end
    commit!(u,R[i])
    push!(values,u)
  end
  return values,profile
end
