include("musical_structure.jl")

# One cumulative sum for each lag. Subtract two entries to obtain any
# same-lag interval distance without reading its samples again.
struct LagSums
    notes::Vector{Int}
    sums::Vector{Vector{Int}}
    radius::Int
end
LagSums(r) = LagSums(Int[], Vector{Int}[], r)
function ingest!(s::LagSums, x)
    push!(s.notes,x)
    n = length(s.notes)
    n > 1 && push!(s.sums,[0])
    for lag in 1:n-1
        col = s.sums[lag]
        push!(col,last(col) + abs2(x-s.notes[n-lag]))
    end
end

const LINKS = [(i,j) for i in 1:4 for j in i+1:4]
function history(s::LagSums, starts, depth)
    together = trues(depth,6)
    for w in 2:depth
        parents = Dict(i=>i for i in 1:4)
        for (k,(i,j)) in enumerate(LINKS)
            together[w-1,k] || continue
            a,b = minmax(starts[i],starts[j])
            col = s.sums[b-a]
            if col[a+w+1]-col[a+1] <= w*s.radius^2
                parents[group_root(parents,i)] = group_root(parents,j)
            end
        end
        for (k,(i,j)) in enumerate(LINKS)
            together[w,k] = group_root(parents,i)==group_root(parents,j)
        end
    end
    return together
end
function history(s::PCM.Manager, starts, depth)
    together = falses(depth,6)
    together[1,:] .= true # bookkeeping before the two-note root
    pending = copy(s.cluster_spans)
    while !isempty(pending)
        span = pop!(pending)
        relevant = false
        for w in span.window_min:min(depth,span.window_max)
            si = PCM._span_starts_at(span,w-span.window_min+1)
            present = [a in si for a in starts]
            count(present) < 2 && break
            relevant = true
            for (k,(i,j)) in enumerate(LINKS)
                together[w,k] |= present[i] && present[j]
            end
        end
        relevant && span.window_max < depth && append!(pending,span.children)
    end
    return together
end

function branch_fixture(seed, condition, order)
    rng = MersenneTwister(seed)
    common = rand(rng,55:74,32)
    themes = [copy(common) for i in 1:4]
    for i in 3:4
        themes[i][5:32] .+= 14
    end
    themes[4][13:32] .-= 30
    if condition == "near"
        themes[2][2:4:end] .+= 1
        themes[4][3:5:end] .-= 1
    elseif condition == "ambiguous"
        for i in 1:4
            themes[i][1] += 2*(i-1)
        end
    end
    slots = [9,58,107,156]
    notes = rand(rng,32:96,last(slots)+32)
    starts = zeros(Int,4)
    for (slot,id) in zip(slots,order)
        starts[id] = slot
        notes[slot+1:slot+32] .= themes[id]
    end
    return notes, starts
end

function measure_branch(factory, notes, starts)
    s = factory()
    elapsed = UInt64[]
    depth = length(notes)-maximum(starts)
    live = trues(depth,6)
    for (n,note) in enumerate(notes)
        t = time_ns()
        ingest!(s,note)
        push!(elapsed,time_ns()-t)
        w = n-maximum(starts)
        if w >= 2
            live[w,:] .= history(s,starts,w)[end,:]
        end
    end
    t = time_ns()
    h = history(s,starts,depth)
    query_ns = time_ns()-t
    return h,live,quantile(elapsed,.95),query_ns,Base.summarysize(s)
end

function branches(out)
    mkpath(out)
    order_rng = MersenneTwister(31)
    open(joinpath(out,"prefix_branches.csv"),"w") do io
        println(io,"seed,condition,order,method,first_split,correct_partition_at_5,cd_split,ab_through_32,full_history,live_history,p95_update_ns,query_ns,state_bytes")
        for seed in 1:3, condition in ("exact","near","ambiguous")
            for a in 1:4,b in 1:4,c in 1:4,d in 1:4
                order = [a,b,c,d]
                allunique(order) || continue
                notes,starts = branch_fixture(seed,condition,order)
                r = condition=="exact" ? 0 : 2
                for method in shuffle(order_rng,["clusters","lag_sums"])
                    factory = method=="clusters" ? ()->musical_detector("clusters",r) : ()->LagSums(r)
                    if seed==1 && order==[1,2,3,4]
                        measure_branch(factory,notes,starts)
                    end
                    h,live,p95,q,bytes = measure_branch(factory,notes,starts)
                    truth = [w<=4 || (i==1 && j==2) || (i==3 && j==4 && w<=12)
                        for w in axes(h,1),(i,j) in LINKS]
                    firstsplit = findfirst(w->!all(h[w,:]),2:size(h,1))
                    cdsplit = findfirst(!,h[:,end])
                    println(io,join((seed,condition,join(order),method,isnothing(firstsplit) ? -1 : firstsplit+1,
                        h[5,:]==truth[5,:],something(cdsplit,-1),all(h[:,1]),h==truth,live==truth,p95,q,bytes),','))
                end
            end
        end
    end
end
abspath(PROGRAM_FILE)==(@__FILE__) && branches(only(ARGS))
