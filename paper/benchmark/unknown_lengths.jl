include("run.jl")

function challenge(seed, length_theme)
    rng = MersenneTwister(seed)
    series = rand(rng, 0:12, 80)
    theme = vcat([0,7,4,7], rand(rng, 0:12, length_theme-4))
    starts = [rand(rng,1:5),rand(rng,18:23),rand(rng,38:45),rand(rng,59:65)]
    for s in starts
        series[s+1:s+length_theme] .= theme
    end
    series[starts[3]+2] += 2
    series[starts[4]+2] = 12
    a,b,c,d = starts
    probes = [
        ("exact_theme", (length_theme,a,b)), ("shared_suffix_2",(2,a+2,d+2)),
        ("shared_suffix_full",(length_theme-2,a+2,d+2)),
        ("different_four",(4,a,d)), ("shift_two_theme",(length_theme,a,c))]
    return series, probes
end

function unknown(out)
    mkpath(out)
    # Every non-overlapping equal-length pair fits within this exhaustive range.
    widths(x) = 2:div(length(x),2)
    methods = ["clusters_$r" => (x->clustered(x,r,widths(x))) for r in (0.0,0.02,0.05,0.1)]
    runners = Pair{String,Function}[methods...,
        "radius_1" => (x->radius(x,1.0,widths(x))), "profile_1nn" => (x->profile(x,widths(x)))]
    order = MersenneTwister(23)
    open(joinpath(out,"unknown_lengths.csv"),"w") do io
        println(io,"seed,theme_length,method,rep,probe,width,start1,start2,hit,total_pairs,seconds,allocated_bytes")
        for n in (4,7,11), seed in 1:8
            x, probes = challenge(seed,n)
            for (_,f) in runners
                f(x)
            end
            for rep in 1:3, (name,f) in shuffle(order,runners)
                GC.gc()
                sample = @timed f(x)
                for (probe,key) in probes
                    println(io,join((seed,n,name,rep,probe,key...,Int(key in sample.value),
                        length(sample.value),sample.time,sample.bytes),','))
                end
            end
        end
    end
end
unknown(only(ARGS))
