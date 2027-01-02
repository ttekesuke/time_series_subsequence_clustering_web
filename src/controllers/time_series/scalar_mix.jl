function mix_diversity(data,width,r)
  n=length(data)
  bins=Dict{Float64,Float64}()
  squares=0.
  for (j,row) in enumerate(data)
    isempty(row) && continue
    w=memoryweight(n,n-j,r,width)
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

function weighted_successor(x,w,limit,r,width)
  n=length(x)
  votes=Dict{Int,Tuple{Float64,Int}}()
  for j in 1:limit
    w[j]==0 && continue
    v=x[j+1]
    mass=get(votes,v,(0.,0))[1]
    votes[v]=(mass+w[j]*memoryweight(n,n-j-1,r,width),j)
  end
  !isempty(votes) && return argmax(votes)
  best=0.;guess=nothing
  for j in limit:-1:1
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
 stack=copy(m.cluster_spans)
 while !isempty(stack)
  span=pop!(stack);append!(stack,span.children)
  for o in reverse(eachindex(span.cluster_ids))
   k=span.window_min+o-1
   k<=log(max(1,n*(n-1)/2))/log(count) && break
   js=PCt._cluster_si_view(PCt.SpanClusterRef(span,o))
   length(js)<2 && continue
   age=n-last(js)
   age<k && continue
   first(js)>0 && all(j->x[j]==x[first(js)],js) && continue
   d=mode=="Last" ? js[end]-js[end-1] : gapnext(js)
   age==d || continue
   support=k*(length(js)-1)*exp(-r*(age-k)/(n^(1-r)*d^r))
   support>log(max(1,n*(n-1)/2))/log(count) || continue
   key=(support,k,last(js))
   if key>best;best=key;g=x[first(js)+1];end
   break
  end
 end
 g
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
 base=isempty(votes) ? weighted_successor(x,zeros(Int,n),n-1,r,hi-lo) : argmax(votes)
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


include("scalar_mix_plan.jl")

# Score against the rising target and the evidence for a continuation.
function mix_generate(m,st,seed,C,S,R,lo,hi,cache)
  n=length(C)
  lo==hi && return fill(lo,n)
  width=hi-lo
  for v in seed
    scalar_prediction!(st,m,lo,hi,v)
    PCt.add_data_point_permanently!(m,[float(v)])
  end
  k=something(findlast(>(0),S),0)
  l=something(findprev(==(0),S,k),0)+1
  goal=floor(Int,sum(S[l:end])+.5+1e-10)
  planning=0<k<n
  initial=planning ? deepcopy((m,st)) : nothing
  x=Int[]
  errors=zeros(n)
  misses=falses(n)
  paid=0.
  spent=0
  for t in 1:n
    g=scalar_prediction!(st,m,lo,hi)
    r,s,c=R[t],S[t],C[t]
    available=!isnothing(g) && lo<=g<=hi
    if !available
      # Empty histories and out-of-range seeds have no usable continuation.
      planning=false
      u=argmin(v->abs(trial_complexity(m,[float(v)],width,r,cache)-c),lo:hi)
      paid=0.
      spent=0
    elseif s==0
      paid=0.
      spent=0
      u=g
    else
      paid+=s
      canhit=canmiss=true
      stop=t
      if planning && l<=t<=k
        left=goal-spent
        canhit=left<k-t+1
        canmiss=left>0
        if left==1
          canmiss=paid+.5+1e-10>=goal || t==k
          canhit=!canmiss
          canmiss && (stop=n)
        end
      elseif t<n && S[t+1]==0
        while stop<n && S[stop+1]==0
          stop+=1
        end
      end
      support=mix_support(m,r,lo,hi)
      j=t
      while j<n && C[j+1]>=C[j]
        j+=1
      end
      predicted=j>t && C[j]>c && stop==t ? trial_complexity(m,[float(g)],width,r,cache) : -Inf
      best=weighted=nothing
      u=choice=g
      for v in lo:hi
        miss=v!=g
        (miss ? canmiss : canhit) || continue
        b=abs(paid-spent-miss)
        canhit && canmiss && b>=1 && continue
        e=stop>t ? boundary_loss(m,st,v,t,stop,C,R,lo,hi,cache)/(stop-t+1) :
          abs(trial_complexity(m,[float(v)],width,r,cache)-c)
        d=abs(v-g)/width
        f=support[v-lo+1]
        key=(e,b,-f,d,v)
        if best===nothing || key<best
          best=key
          u=v
        end
        if c<=predicted<=C[j]
          score=(1-e)*(1-(1-c)*d)*(s+(1-s)*f)*max(0.,1-b)
          rank=(-score,b,e,-f,d,v)
          if score>0 && (weighted===nothing || rank<weighted)
            weighted=rank
            choice=v
          end
        end
      end
      weighted!==nothing && (u=choice)
      spent+=u!=g
    end
    misses[t]=available && u!=g
    push!(x,u)
    scalar_prediction!(st,m,lo,hi,u)
    PCt.add_data_point_permanently!(m,[float(u)])
    errors[t]=abs(c4(m,width,r,cache)-c)
  end
  planning || return x
  mix_plan(initial[1],initial[2],x,C,S,R,cache,lo,hi,misses,errors,k,l,goal)
end
