function mix_diversity(data,width,r)
  n=length(data)
  decay=z_scale(n,r)
  bins=Dict{Float64,Float64}()
  squares=0.
  for (j,row) in enumerate(data)
    isempty(row) && continue
    w=exp(-(n-j)*r/decay)
    bins[row[1]]=get(bins,row[1],0.)+w
    squares+=w^2
  end
  length(bins)<2 && return 0.
  qs=sort(collect(values(bins)),rev=true)
  total=sum(qs)
  total>0 || return 0.
  qs ./= total
  same=sum(abs2,qs)
  if total^2 > squares
    self=squares/total^2
    same=max(1/(1+width),(same-self)/(1-self))
  end
  return clamp((1/same-1)/width,0.,1.)
end


memoryweight(n,age,r,width) = exp(-age*r/n^(1-r))

function nearest_successor(x,r,width)
  n=length(x)
  best=0.;guess=nothing
  for j in n-1:-1:1
    score=(1-abs(x[j]-x[end])/width)*memoryweight(n,n-j-1,r,width)
    if score>best
      best=score;guess=x[j+1]
    end
  end
  guess
end

const MixStats = NTuple{3,Float64}
mutable struct MixPrediction
  stats::Vector{MixStats}
  path::Vector{Float64}
  changes::Dict{Int,Tuple{MixStats,MixStats}}
  recency::Vector{Float64}
  lead::Float64
  seedsize::Int
  method::String
end
function MixPrediction(r,seedsize,method)
  curve=r isa Real ? [Float64(r)] : Float64.(collect(r))
  !isempty(curve) && all(t->0<=t<=1,curve) || throw(ArgumentError("Recency must be in [0,1]"))
  MixPrediction(fill((0.,0.,0.),2),ones(2),Dict(),curve,0.,seedsize,method)
end
current_r(st::MixPrediction,n)=st.recency[clamp(n-st.seedsize+1,1,length(st.recency))]
fade(s,q)=(s[1]*q,s[2]*q,s[3]*q)
function scalar_experts!(state,x,base,lo,hi,u)
  n=length(x);count=hi-lo+1
  r=current_r(state,n);width=max(count-1,1)
  q=memoryweight(n+1,1,r,width)
  delta = diff(x)
  z = suffix_matches(delta)
  interval = nothing
  if length(z)>1
    len,i = findmax([z[lag+1]*memoryweight(n,lag-1,r,width) for lag in 1:length(z)-1])
    if len>0
      y = x[end]+delta[end-i+1]
      lo<=y<=hi && (interval=y)
    end
  end
  guesses = (base,interval)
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
    saving = memoryweight(n,3p-1,r,width)*(b[1]-c[1])-(2*ndigits(p-1;base=2)-1)
    if saving>0 && saving>=best
      chosen,best = v,saving
    end
    if u!==nothing
      state.changes[p] = (advance_expert(b,orig,u,count),advance_expert(c,v,u,count))
    end
  end
  if u!==nothing
    # Discount once per committed note, including periods not matched today.
    for (period,(left,right)) in state.changes
      state.changes[period]=(fade(left,q),fade(right,q))
    end
    for i in 1:2
      b = state.stats[i]
      c = advance_expert(b,guesses[i],u,count)
      state.path[i] = q*(prior[i]+c[1]-b[1])
      state.stats[i] = fade(c,q)
    end
  end
  return chosen
end


const PCt=PolyphonicClusterManager
function gapnext(js)
 d=diff(js);z=last(d);all(==(z),d) && return z;best=0
 for i=1:length(d)-1
  k=0
  while k<i && d[i-k]==d[end-k];k+=1;end
  if k>0 && k>=best;z=d[i+1];best=k;end
 end
 if best==0 && length(d)>=2 && d[end]>d[end-1];z=2*d[end]-d[end-1];end
 z
end
function due(m,x,r,mode,count)
 n=length(x);best=(0.,0,0);g=nothing
 threshold=log(max(1,n*(n-1)/2))/log(count)
 PCt.visit_longest_matches(m,threshold) do k,js
   length(js)<2 && return false
   age=n-last(js)
   age<k && return false
   first(js)>0 && all(j->x[j]==x[first(js)],js) && return false
   d=mode=="Last" ? js[end]-js[end-1] : gapnext(js)
   age==d || return false
   support=k*(length(js)-1)*exp(-r*(age-k)/(n^(1-r)*d^r))
   support>threshold || return false
   key=(support,k,last(js))
   if key>best;best=key;g=x[first(js)+1];end
   return true
 end
 g
end
# A novel ending may be a one-note variation. Keep the continuation
# supported by the remaining aligned notes before falling back to one pitch.
function variation_successor(x,r,width)
  n = length(x)
  best = 0.
  guess = nothing
  n >= 4 || return nearest_successor(x,r,width)
  # No matching two-note suffix voted. The substitution must be in
  # the final pair. Two suffix tables keep this fallback linear.
  before_last = suffix_matches(@view x[1:n-1])
  before_pair = suffix_matches(@view x[1:n-2])
  for lag in 1:n-3
    hits = x[n] == x[n-lag] ? 1 + before_pair[lag+1] : before_last[lag+1]
    hits >= 2 || continue
    score = hits*memoryweight(n,lag-1,r,width)
    if score > best
      guess = x[n-lag+1]
      best = score
    end
  end
  isnothing(guess) ? nearest_successor(x,r,width) : guess
end

function mix_content(state,m,x,r,lo,hi,u)
 n=length(x);votes=Dict{Int,Tuple{Float64,Int}}()
 for task in m.tasks
  k=task.length
  js=sort!([i for i in keys(task.member_squared_distances) if i+k<n])
  isempty(js) && continue
  mid=length(js)<2 ? 1. : mix_median(diff(js))
  rate=(r/n^(1-r))/mid^r
  for i in js
   j=i+k;note=x[j+1];mass,b=get(votes,note,(0.,0))
   votes[note]=(mass+exp(-(n-j-1)*rate),max(j,b))
  end
 end
 base=isempty(votes) ? variation_successor(x,r,hi-lo) : argmax(votes)
 scalar_experts!(state,x,base,lo,hi,u)
end
function scalar_prediction!(state::MixPrediction,m,lo,hi,u=nothing)
 x=Int[a[1] for a in m.data];n=length(x);r=current_r(state,n)
 lo==hi && return isempty(x) ? nothing : lo
 r==1 && return isempty(x) ? nothing : last(x)
 h=mix_content(state,m,x,r,lo,hi,u)
 mode=state.method
 mode=="H" && return h
 g=due(m,x,r,mode,hi-lo+1)
 a=g!==nothing && (mode!="Learn" || state.lead>=0) ? g : h
 if u!==nothing
  delta=g===nothing ? 0 : Int(g==u)-Int(h==u)
  state.lead=memoryweight(n+1,1,r,hi-lo)*(state.lead+delta)
 end
 a
end

function mix_median(d)
  sort!(d)
  n=length(d)
  (d[(n+1)÷2]+d[n÷2+1])/2
end
# Evidence for actual child continuations only. Max avoids stacking nested lengths.
function mix_support(m,r,lo,hi)
 h=zeros(hi-lo+1); n=length(m.data)
 for task in m.tasks
  p=PCt._find_cluster_ref(m,task.keys)
  p===nothing && continue
  length(PCt._cluster_si_view(p))>=2 || continue
  for child in PCt._cluster_children(p)
   v=round(Int,PCt._cluster_as_view(child)[end][1])
   lo<=v<=hi || continue
   age=n-maximum(PCt._cluster_si_view(child))-task.length-1
   h[v-lo+1]=max(h[v-lo+1],task.length*memoryweight(n,age,r,hi-lo))
  end
 end
 maximum(h)>0 && (h./=maximum(h))
 h
end
