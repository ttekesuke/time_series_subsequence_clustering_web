using Random, TOML
include("../../src/config.jl")
include("../../src/polyphonic/polyphonic_cluster_manager.jl")
const PCM = PolyphonicClusterManager
const PairHit = Tuple{Int,Int,Int} # window length, two zero-based starts
const WIDTHS = (4, 8)
function clustered(x, ratio, widths=WIDTHS)
    m = PCM.Manager([Float64[v] for v in x], ratio, 2, true;
        scale_mode=:contextual_global_halves, contextual_min_width=1.0)
    PCM.process_data!(m)
    hits = Set{PairHit}()
    for row in PCM.clusters_to_timeline(m)
        w = row["window_size"]
        w in widths || continue
        starts = sort(row["indices"])
        for i in eachindex(starts), j in i+1:length(starts)
            starts[j]-starts[i] >= w && push!(hits,(w,starts[i],starts[j]))
        end
    end
    hits
end

# Exhaustive fixed-window radius search on raw RMS distance.
function radius(x, tolerance, widths=WIDTHS)
    hits = Set{PairHit}()
    for w in widths, i in 1:length(x)-w+1, j in i+w:length(x)-w+1
        d2 = sum(k -> abs2(x[i+k]-x[j+k]), 0:w-1)
        d2 <= w*tolerance^2 && push!(hits,(w,i-1,j-1))
    end
    hits
end

# Exact fixed-window self-join, brute-force z-normalized matrix profile.
# Return nearest non-overlapping neighbor per window; earliest start breaks ties.
function profile(x, widths=WIDTHS)
    hits = Set{PairHit}()
    for w in widths
        windows = [Float64.(x[i:i+w-1]) for i in 1:length(x)-w+1]
        for v in windows
            v .-= sum(v)/w
            scale = sqrt(sum(abs2,v)/w)
            scale > 0 && (v ./= scale)
        end
        for (i,v) in enumerate(windows)
            best, index = Inf, 0
            for (j,u) in enumerate(windows)
                abs(i-j) < w && continue
                d = sum(k -> abs2(v[k]-u[k]), eachindex(v))
                if d < best
                    best, index = d, j
                end
            end
            index > 0 && push!(hits,(w,min(i,index)-1,max(i,index)-1))
        end
    end
    hits
end

function fixture(n, seed, noise)
    rng = MersenneTwister(seed)
    x = rand(rng, 32:96, n)
    starts = [3,n÷2,n-12] # zero-based
    theme = [50,57,53,61,55,60,51,58]
    truth = Set{PairHit}()
    # Score every aligned pair of windows wholly inside homologous planted spans.
    for (a,s) in enumerate(starts)
        len = a == 3 ? 4 : 8
        x[s+1:s+len] .= theme[1:len]
        a > 1 && (x[s+3] += noise)
        for t in starts[1:a-1], w in WIDTHS, k in 0:len-w
            push!(truth,(w,t+k,s+k))
        end
    end
    x, truth
end

function run(out)
    mkpath(out)
    methods = ["clusters_0" => x->clustered(x,0.0),
               "clusters_002" => x->clustered(x,0.02),
               "clusters_01" => x->clustered(x,0.1),
               "radius_1" => x->radius(x,1.0), "profile_1nn" => profile]
    # Validate flat windows, exclusion zone, endpoints and nested planted labels.
    @assert profile(fill(1,8)) == Set([(4,0,4)])
    @assert radius(fill(1,8),0.0) == Set([(4,0,4)])
    probe, labels = fixture(64,1,0)
    @assert length(labels)==8 && issubset(labels,radius(probe,0.0))
    @assert (8,3,32) in clustered(probe,0.0)
    order = MersenneTwister(101)
    open(joinpath(out,"measurements.csv"),"w") do io
        println(io,"n,seed,mutation,rep,method,width,tp,fp,fn,seconds,allocated_bytes")
        for n in (64,128,256), seed in 1:3, noise in (0,2)
            x, truth = fixture(n,seed,noise)
            for (_,f) in methods
                f(x)
            end
            for rep in 1:3, (name,f) in shuffle(order,methods)
                GC.gc()
                sample = @timed f(x)
                for w in WIDTHS
                    predicted = filter(p->first(p)==w,sample.value)
                    target = filter(p->first(p)==w,truth)
                    tp = length(intersect(predicted,target))
                    println(io,join((n,seed,noise,rep,name,w,tp,length(predicted)-tp,
                        length(target)-tp,sample.time,sample.bytes),','))
                end
            end
        end
    end
    open(joinpath(out,"environment.toml"),"w") do io
        TOML.print(io,Dict("julia"=>string(VERSION),"threads"=>Threads.nthreads(),
            "cpu"=>Sys.CPU_NAME,"kernel"=>string(Sys.KERNEL),"commit"=>readchomp(`git rev-parse HEAD`),
            "run_id"=>get(ENV,"GITHUB_RUN_ID","local"),"attempt"=>get(ENV,"GITHUB_RUN_ATTEMPT","local")))
    end
end
abspath(PROGRAM_FILE) == (@__FILE__) && run(only(ARGS))
