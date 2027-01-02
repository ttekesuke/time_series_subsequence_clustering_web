function mix_units(m,limit,r,lo,hi)
  candidates=Dict{Vector{Int},Float64}()
  for (k,group) in PCt.collect_clusters_each(m)
    for c in values(group)
      pos=PCt._cluster_si_view(c)
      isempty(pos) && continue
      rep=Int[round(Int,v[1]) for v in PCt._cluster_as_view(c)]
      # Do not turn the incomplete last copy of a shorter unit into a new period.
      p=k
      for d in 1:div(k,2)
       if all(rep[j]==rep[j-d] for j in d+1:k)
        p=d;break
       end
      end
      p<=limit || continue
      repeated=length(pos)>1
      (repeated || p<k) || continue
      phrase=rep[1:p]
      all(v->lo<=v<=hi,phrase) || continue
      evidence=memoryweight(length(m.data),length(m.data)-maximum(pos)-k,r,hi-lo)
      candidates[phrase]=max(evidence,get(candidates,phrase,0.))
    end
  end
  candidates
end
# Aggregate all active parent lengths by the historical end position of
# each member. A child continuation follows position j at j+1.
function mix_context(m,st)
 x=Int[z[1] for z in m.data]; w=zeros(Int,length(x))
 for task in m.tasks, start in keys(task.member_squared_distances)
  j=start+task.length
  if j<length(x);w[j]+=1;end
 end
 (x,w,st)
end
function mix_estimate(ctx,pat,b,win,horizon,lo,hi)
 a,d,st=ctx
 x=copy(a);w=copy(d);state=deepcopy(st)
 miss=0;lastmiss=0
 for z in 1:horizon
  endpos=length(x)-1
  u=pat[mod1(z,length(pat))]
  g=weighted_successor(x,w,endpos,current_r(st,length(x)),max(hi-lo,1))
  v=scalar_experts!(state,x,g,lo,hi,u)
  if v!=u
   miss+=1;lastmiss=z
  end
  if (miss>b || lastmiss>win || miss+max(0,win-z)<b)
   return false
  end
  push!(w,0)
  for j in endpos:-1:1
   w[j+1]=x[j+1]==u ? w[j]+(x[j]==x[end]) : 0
  end
  w[1]=0;push!(x,u)
 end
 miss==b && lastmiss<=win
end
function mix_trial(m,st,t,k,C,R,cache,pat,budget,cap,tailcap,lo,hi)
 n=length(C);state=deepcopy(st);old=m.value_width
 PCt.start_transaction!(m);PCt.reset_updated_ids_for_simulation!(m)
 cnt=0;loss=0.;tail=0.
 y=Int[]
 try
  for j in t:n
   if budget==cnt
    # After the last miss every note must be predicted.
    u=scalar_prediction!(state,m,lo,hi)
    (isnothing(u) || !(lo<=u<=hi)) && return nothing
    if budget>1 && u!=pat[mod1(j-t+1,length(pat))];return nothing;end
   else
    u=pat[mod1(j-t+1,length(pat))]
   end
   pred=scalar_prediction!(state,m,lo,hi,u)
   isnothing(pred) && return nothing
   if pred!=u
    cnt+=1
   end
   if cnt>budget || cnt+max(k-j,0)<budget || (j>=k && cnt!=budget);return nothing;end
   push!(y,u)
   PCt.add_data_point_permanently!(m,[float(u)])
   e=abs(c4(m,max(hi-lo,1),R[j],cache)-C[j]);loss+=e;j>k && (tail+=e)
   (loss>=cap || tail>tailcap) && return nothing
  end
  return (;loss,tail,y)
 finally
  PCt.rollback!(m);m.value_width=old
 end
end
# Search the falling edge before the final zero-Surprise run. A candidate
# must improve both total error and tail error and meet the miss quota.
function mix_plan(m,st,x,C,S,R,cache,lo,hi,h,errors,k,l,goal)
  n=length(x)
  0<k<n || return x
  tail=sum(@view errors[k+1:end])
  tail>0 || return x
  target=cumsum(S)
  target .-= l==1 ? 0. : target[l-1]
  best=sum(errors)
  result=x
  start=k
  while start>l && C[start-1]>=C[start] && S[start-1]>=S[start]
    start-=1
  end
  paid=0
  for t in 1:k
    budget=goal-paid
    event=h[t] || t==k || floor(target[t]+.5+1e-10)>floor((t==l ? 0. : target[max(1,t-1)])+.5+1e-10)
    if t>=start && event && 0<budget<=k-t+1
      if budget==1
        g=scalar_prediction!(st,m,lo,hi)
        patterns=[[v] for v in lo:hi if v!=g]
      else
        dict=n-k>=4 ? mix_units(m,(n-k)÷2,R[t],lo,hi) : Dict()
        patterns=sort([p for p in keys(dict) if budget<=2length(p)],by=p->(-dict[p],length(p),p))
      end
      pre=sum(@view errors[1:t-1])
      ctx=budget>1 ? mix_context(m,st) : nothing
      for pat in patterns
        # E3 only filters candidates. Recheck them with the actual predictor.
        budget>1 && !mix_estimate(ctx,pat,budget,k-t+1,n-t+1,lo,hi) && continue
        z=mix_trial(m,st,t,k,C,R,cache,pat,budget,best-pre,tail,lo,hi)
        isnothing(z) && continue
        if pre+z.loss<best-1e-10 && z.tail<tail-1e-10
          best=pre+z.loss
          result=vcat(x[1:t-1],z.y)
        end
      end
    end
    t>=l && (paid+=h[t])
    scalar_prediction!(st,m,lo,hi,x[t])
    PCt.add_data_point_permanently!(m,[float(x[t])])
  end
  result
end
