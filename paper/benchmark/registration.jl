include("musical_structure.jl")

function registration(out)
    mkpath(out)
    open(joinpath(out,"registration.csv"),"w") do io
        println(io,"theme_width,seed,method,target,width,left,right,rms,longest,delay,bass_expected_found,bass_other")
        for width in (23,51,83), seed in 1:12
            bass, melody, probes, runs = musical_fixture(seed,true; width=width)
            for method in ("all_lengths_grouped","longest_only","clusters")
                m = measure_music(method,bass,melody,probes,runs)
                for ((label,(w,a,b)), delay) in zip(probes,m.delays_melody)
                    n, lag = b+w, b-a
                    distances = cumsum([abs2(melody[n-j]-melody[n-lag-j]) for j in 0:min(lag,n-lag)-1])
                    longest = findlast(k -> distances[k] <= 4k, eachindex(distances))
                    println(io,join((width,seed,method,label,w,a,b,sqrt(distances[w]/w),longest,delay,
                        length(intersect(m.runs,runs)),length(setdiff(m.runs,runs))),','))
                end
            end
        end
    end
end

function trace_head(out)
    notes, probes = long_variant_fixture(257,2,(3,:head))
    w,a,b = last(first(probes))
    mgr = musical_detector("clusters",4)
    open(joinpath(out,"head_trace.csv"),"w") do io
        println(io,"width,left,right,direct_rms,same_group,root_id,root_has_left,root_rms_before_update")
        for (n,v) in enumerate(notes[1:b+w])
            if n == b+2
                window = [Float64[z] for z in notes[n-1:n]]
                for root in PCM._root_cluster_refs(mgr)
                    rms = PCM.euclidean_distance(mgr,PCM._cluster_as(root),window)*64/sqrt(2)
                    println(io,join((2,a,b,3/sqrt(2),"",PCM._cluster_id(root),a in PCM._cluster_si(root),rms),','))
                end
            end
            ingest!(mgr,v)
            k = n-b
            if 2 <= k <= w
                println(io,join((k,a,b,3/sqrt(k),detected(mgr,(k,a,b)),"","",""),','))
            end
        end
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    registration(only(ARGS))
    trace_head(only(ARGS))
end
