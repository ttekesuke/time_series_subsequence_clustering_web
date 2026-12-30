# Causal profile v1. The prefix contains only committed rows. No candidate-set
# statistics, look-ahead or fixed context window enter either score.
const ProfileRow = Vector{Float64}
const PROFILE_KEYS = ("combined", "surprise", "confidence", "diversity", "shape", "mass", "occurrence")

function profile_offset(key)
  key == "area" && return Config.area_band_low_max()-Config.area_band_low_min()+1.0
  key == "chord_range" && return last(Config.CHORD_RANGE_SEARCH_RANGE)+1.0
  return profile_width(key)+1.0
end

function profile_width(key)
  key in ("note","area") && return Float64(maximum(max(abs(lo),abs(hi)) for (lo,hi) in Config.AREA_MOVE_BINS))
  key == "chord_range" && return Float64(Config.CHORD_RANGE_VALUE_MAX)
  return 1.0
end

# Z on reversed rows gives the length of the matching suffix at every past
# endpoint in linear time. Each historical successor gets at most one vote.
function suffix_matches(data)
  n = length(data)
  z = zeros(Int, n)
  left = right = 0
  for i in 2:n
    i <= right && (z[i] = min(right-i+1, z[i-left+1]))
    while i + z[i] <= n && data[n-z[i]] == data[n-i+1-z[i]]
      z[i] += 1
    end
    if i + z[i] - 1 > right
      left, right = i, i + z[i] - 1
    end
  end
  return z
end

function profile_context(data, width, recency)
  n = length(data)
  z = suffix_matches(data)
  longest = maximum(z; init=0)
  votes = Dict{ProfileRow,Float64}()
  counts = Dict{ProfileRow,Float64}()
  repeats = Dict{ProfileRow,Int}()
  gaps = Dict{ProfileRow,Tuple{Int,Int}}()
  last_vote = 0
  for i in n:-1:1
    row = data[i]
    lag = n-i
    len = lag+2 <= n ? z[lag+2] : 0
    # Weight relative to the newest evidence, including at recency=1.
    counts[row] = get(counts, row, 0.0) + (1-recency)^lag
    repeats[row] = max(get(repeats, row, 0), len+1)
    a,b = get(gaps, row, (0,0))
    b == 0 && (gaps[row] = a == 0 ? (i,0) : (a,i))
    if longest > 0 && len == longest
      last_vote == 0 && (last_vote = i)
      votes[row] = get(votes, row, 0.0) + (1-recency)^(last_vote-i)
    end
  end
  # An unseen last value has no exact suffix. Back off to the nearest
  # previously observed one-step contexts. Never borrow a rest as a pitch.
  nearest = 0.0
  if longest == 0 && n >= 2 && !isempty(data[end])
    nearest = 1.0
    for i in n:-1:2
      isempty(data[i-1]) && continue
      distance = profile_distance(data[i-1],data[end],width)
      distance >= 1.0 && continue
      if distance < nearest
        empty!(votes)
        nearest = distance
        last_vote = i
      end
      if distance == nearest
        votes[data[i]] = get(votes,data[i],0.0) + (1-recency)^(last_vote-i)
      end
    end
  end
  peak = maximum(values(votes); init=0.0)
  confidence = isempty(votes) ? 0.0 : (1-nearest)*peak/sum(values(votes))
  return (; n, longest, width=max(Float64(width),eps()), previous=n==0 ? Float64[] : data[end],
    votes, peak, confidence, counts, total=sum(values(counts)), repeats, gaps)
end

# Equal positions are compared directly. Stable stream offsets preserve lane
# identity. A rest vs a sounding event is a full-scale change.
function profile_distance(a,b,width)
  n = max(length(a),length(b))
  n == 0 && return 0.0
  d = Float64(abs(length(a)-length(b)))
  for i in 1:min(length(a),length(b))
    d += min(abs(a[i]-b[i])/width, 1.0)
  end
  return d/n
end

function profile_score(ctx, row)
  if ctx.n == 0
    return (; combined=nothing, surprise=nothing, confidence=0.0, diversity=nothing,
            shape=nothing, mass=nothing, occurrence=nothing)
  end
  shape = profile_distance(row,ctx.previous,ctx.width)
  diversity = sum(w*profile_distance(row,x,ctx.width) for (x,w) in ctx.counts)/ctx.total
  # Charge once for the longest reusable suffix, not once per nested length.
  mass = get(ctx.repeats,row,0) == ctx.n ? 0.0 : 1.0/(1+get(ctx.repeats,row,0))
  a,b = get(ctx.gaps,row,(0,0))
  occurrence = if b != 0
    current, prior = ctx.n+1-a, a-b
    abs(current-prior)/max(current,prior)
  end
  combined = (shape+diversity+mass+something(occurrence,0.0))/(isnothing(occurrence) ? 3 : 4)
  surprise = if !isempty(ctx.votes)
    minimum(1-(w/ctx.peak)*(1-profile_distance(row,x,ctx.width)) for (x,w) in ctx.votes)
  end
  return (; combined, surprise, confidence=ctx.confidence, diversity, shape, mass, occurrence)
end

function profile_series(data, width, recency; check=()->nothing)
  axes = Dict{String,Any}(key=>Union{Nothing,Float64}[] for key in PROFILE_KEYS)
  matches = Int[]
  for i in eachindex(data)
    check()
    r = recency isa AbstractVector ? recency[i] : recency
    ctx = profile_context(view(data,1:i-1),width,r)
    push!(matches,ctx.longest)
    score = profile_score(ctx,data[i])
    for key in PROFILE_KEYS
      push!(axes[key],getproperty(score,Symbol(key)))
    end
  end
  axes["exactLength"] = matches
  return axes
end

# Lexicographic minimax. An unforecastable step has no surprise error.
function profile_loss(score, complexity, surprise)
  c = isnothing(complexity) || isnothing(score.combined) ? 0.0 : abs(score.combined-complexity)
  s = isnothing(surprise) || isnothing(score.surprise) ? 0.0 : abs(score.surprise-surprise)
  return (max(c,s),min(c,s))
end

function validate_profiles(gp, n)
  profiles = get(gp,"profiles",Dict())
  invalid(msg) = _invalid_generate_polyphonic_request("invalid_profile",msg)
  profiles isa AbstractDict || invalid("profiles must be an object")
  for (key,p) in profiles
    (haskey(_POLYPHONIC_DIMENSION_CONTRACT,key) || key in ("tie","voice_token")) ||
      invalid("Unknown profile dimension: $key")
    p isa AbstractDict || invalid("Invalid profile for $key")
    mode = get(p,"mode",nothing)
    mode in ("both","complexity","surprise") || invalid("Invalid profile mode for $key")
    mode == "complexity" && continue
    for field in ("global","center","span")
      xs = get(p,field,nothing)
      xs isa AbstractVector && length(xs)==n &&
        all(x->x isa Real && !(x isa Bool) && 0<=x<=1, xs) ||
        invalid("profiles.$key.$field must contain $n numbers in [0,1]")
    end
  end
  return profiles
end

function profile_targets(profiles,key,i,n)
  p = get(profiles,key,nothing)
  isnothing(p) && return nothing
  use_c = p["mode"] != "surprise"
  if p["mode"] == "complexity"
    return (;use_c, g=nothing, streams=fill(nothing,n))
  end
  return (;use_c, g=Float64(p["global"][i]),
    streams=generate_centered_targets(n,p["center"][i],p["span"][i]))
end

function profile_cost(ctx,row,target,control,slot)
  s = slot==0 ? control.g : control.streams[slot]
  return first(profile_loss(profile_score(ctx,row),control.use_c ? target : nothing,s))
end

profile_context(manager::PolyphonicClusterManager.Manager, key) =
  profile_context(manager.data, profile_width(key), manager.recency)

# Keep results self-contained even when the user subsequently edits params.
function profile_comparison(axes, seed, c, s)
  output = Dict{String,Any}()
  for (key, target) in (("combined",c),("surprise",s))
    target === nothing && continue
    measured = axes[key][seed+1:end]
    errors = Float64[abs(measured[i]-target[i]) for i in eachindex(target)
                     if measured[i] !== nothing]
    output[key] = Dict("target"=>target,"measured"=>measured,
      "count"=>length(errors),"mae"=>isempty(errors) ? nothing : sum(errors)/length(errors))
  end
  return output
end
