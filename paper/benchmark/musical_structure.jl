include("long_variants.jl")

# All lengths are discovered online. Each width has a union-find of starts:
# a qualifying direct pair can link two previously separate occurrence groups.
struct GroupedRadius
    data::Vector{Int}
    parents::Dict{Int,Dict{Int,Int}}
    radius_squared::Int
    longest_only::Bool
end

GroupedRadius(radius, longest_only) =
    GroupedRadius(Int[], Dict{Int,Dict{Int,Int}}(), abs2(radius), longest_only)

function group_root(parents, start)
    while parents[start] != start
        start = parents[start]
    end
    return start
end

function link!(state, width, left, right)
    parents = get!(() -> Dict{Int,Int}(), state.parents, width)
    get!(parents, left, left)
    get!(parents, right, right)
    left_root, right_root = group_root(parents, left), group_root(parents, right)
    parents[max(left_root, right_root)] = min(left_root, right_root)
    parents[left] = parents[right] = min(left_root, right_root)
    return nothing
end

function ingest!(state::GroupedRadius, value)
    data = state.data
    push!(data, value)
    n = length(data)
    @inbounds for lag in 2:n-2
        distance = abs2(value - data[n-lag])
        longest = 0
        for width in 2:min(lag, n-lag)
            i = n - width + 1
            distance += abs2(data[i] - data[i-lag])
            distance <= width * state.radius_squared || continue
            if state.longest_only
                longest = width
            else
                link!(state, width, n-width-lag, n-width)
            end
        end
        longest > 0 && link!(state, longest, n-longest-lag, n-longest)
    end
    return nothing
end

function detected(state::GroupedRadius, (width, left, right))
    parents = get(state.parents, width, nothing)
    return parents !== nothing && haskey(parents, left) && haskey(parents, right) &&
        group_root(parents, left) == group_root(parents, right)
end

function occurrence_groups(state::GroupedRadius)
    groups = Tuple{Int,Vector{Int}}[]
    for (width, parents) in state.parents
        by_root = Dict{Int,Vector{Int}}()
        for start in keys(parents)
            push!(get!(() -> Int[], by_root, group_root(parents, start)), start)
        end
        append!(groups, ((width, starts) for starts in values(by_root)))
    end
    return groups
end

function occurrence_groups(state::PCM.Manager)
    groups = Tuple{Int,Vector{Int}}[]
    pending = copy(state.cluster_spans)
    while !isempty(pending)
        span = pop!(pending)
        for width in span.window_min:span.window_max
            starts = PCM._span_starts_at(span, width - span.window_min + 1)
            if !isempty(starts) && maximum(starts) - minimum(starts) >= width
                push!(groups, (width, starts))
            end
        end
        append!(pending, span.children)
    end
    return groups
end

function periodic_runs(groups)
    runs = Set{Tuple{Int,Int,Int}}()
    for (width, starts) in groups
        positions = Set(starts)
        for first in starts
            (first - width in positions || !(first + width in positions)) && continue
            last = first + width
            while last + width in positions
                last += width
            end
            push!(runs, (width, first, last + width)) # end is exclusive
        end
    end
    return runs
end

function musical_fixture(seed, with_bass)
    rng = MersenneTwister(seed)
    width = (23, 51, 83)[seed]
    bass = rand(rng, 32:59, 256)
    melody = rand(rng, 60:96, length(bass))
    theme = rand(rng, 62:93, width)
    left, right, isolated = 13, 125, 223
    motif_offset, motif_width = 4, 6
    melody[left+1:left+width] .= theme
    melody[right+1:right+width] .= theme
    melody[right+cld(width, 2)] += 3
    melody[isolated+1:isolated+motif_width] .= theme[motif_offset+1:motif_offset+motif_width]
    runs = [(4, 8, 96), (4, 112, 240)]
    if with_bass
        for (period, first, stop) in runs
            bass[first+1:stop] .= repeat([48, 55, 52, 55], (stop-first) ÷ period)
        end
    end
    probes = [
        "theme" => (width, left, right),
        "motif_inside" => (motif_width, left+motif_offset, right+motif_offset),
        "motif_outside_first" => (motif_width, left+motif_offset, isolated),
        "motif_outside_return" => (motif_width, right+motif_offset, isolated),
    ]
    return bass, melody, probes, runs
end

function musical_detector(method, radius)
    if method == "clusters"
        return PCM.Manager(Vector{Float64}[], radius/64, 2, true; max_set_size=1,
            scale_mode=:range_fixed, range_min=32, range_max=96)
    end
    return GroupedRadius(radius, method == "longest_only")
end

function note_hits!(delays, state, probes, index)
    for (i, (_, key)) in enumerate(probes)
        due = key[1] + key[3]
        if delays[i] < 0 && due <= index <= due + OBSERVATION_DELAY && detected(state, key)
            delays[i] = index - due
        end
    end
end

function measure_music(method, bass, melody, melody_probes, expected_runs)
    lower, upper = musical_detector(method, 0), musical_detector(method, 2)
    bass_probes = [
        "bass_entry_$i" => (width, start, start + width)
        for (i, (width, start, _)) in enumerate(expected_runs)
    ]
    delays_bass = fill(-1, length(bass_probes))
    delays_melody = fill(-1, length(melody_probes))
    elapsed = Vector{UInt64}(undef, length(bass))
    GC.gc()
    for i in eachindex(bass, melody)
        started = time_ns()
        ingest!(lower, bass[i])
        ingest!(upper, melody[i])
        elapsed[i] = time_ns() - started
        note_hits!(delays_bass, lower, bass_probes, i)
        note_hits!(delays_melody, upper, melody_probes, i)
    end
    lower_groups, upper_groups = occurrence_groups(lower), occurrence_groups(upper)
    found_runs = periodic_runs(lower_groups)
    return (
        elapsed=elapsed, bass_probes=bass_probes, delays_bass=delays_bass,
        delays_melody=delays_melody, runs=found_runs,
        bass_groups=length(lower_groups), melody_groups=length(upper_groups),
        final_state_bytes=Base.summarysize(lower) + Base.summarysize(upper),
    )
end

# Mozart, K. 545/I, mm. 1–4 and 42–45. The score gives the latter
# passage as the same material transposed from C to F.
# Note values from Alejandro Sierra's Mutopia edition (CC BY-SA 3.0);
# this pitch/rhythm transcription is shared under the same license.
function mozart_fixture(key_aligned)
    rest = 32
    bass = repeat([
        60, 67, 64, 67, 60, 67, 64, 67,
        62, 67, 65, 67, 60, 67, 64, 67,
        60, 69, 65, 69, 60, 67, 64, 67,
        59, 67, 62, 67, 60, 67, 64, 67,
    ]; inner=2)
    phrase = [
        (72,8), (76,4), (79,4),
        (71,6), (72,1), (74,1), (72,4), (rest,4),
        (81,8), (79,4), (84,4),
        (79,4), (77,2), (76,1), (77,1), (76,4), (rest,4),
    ]
    melody = vcat((fill(pitch, duration) for (pitch, duration) in phrase)...)
    shift = key_aligned ? 0 : 5
    padding = fill(rest, 16)
    width, right = length(melody), length(melody) + length(padding)
    melody_return = [pitch == rest ? rest : pitch + shift for pitch in melody]
    probes = ["theme" => (width, 0, right)]
    runs = [(8, 0, 16), (8, right, right+16)]
    return vcat(bass, padding, bass .+ shift), vcat(melody, padding, melody_return), probes, runs
end

function musical_benchmark(out)
    mkpath(out)
    methods = ["clusters", "all_lengths_grouped", "longest_only"]
    warm = musical_fixture(1, false)
    for method in methods
        measure_music(method, warm[1][1:40], warm[2][1:40], warm[3], warm[4])
    end
    order = MersenneTwister(73)
    cases = [("synthetic_$(with_bass ? "alberti" : "control")", seed,
        musical_fixture(seed, with_bass)) for with_bass in (false, true) for seed in 1:3]
    push!(cases, ("mozart_k545_absolute", 0, mozart_fixture(false)))
    push!(cases, ("mozart_k545_key_aligned", 0, mozart_fixture(true)))
    open(joinpath(out, "musical_structure_updates.csv"), "w") do updates
        open(joinpath(out, "musical_structure_detection.csv"), "w") do detection
            println(updates, "case,seed,method,rep,n,bass_groups,melody_groups,bass_runs,median_ns,p95_ns,max_ns,final_state_bytes")
            println(detection, "case,seed,method,rep,target,width,start,second_start,end_exclusive,hit,delay_points")
            for (name, seed, (bass, melody, probes, runs)) in cases
                println("musical structure: ", name, ", seed=", seed)
                for rep in 1:STREAM_REPS, method in shuffle(order, methods)
                    m = measure_music(method, bass, melody, probes, runs)
                    elapsed = m.elapsed
                    println(updates, join((name,seed,method,rep,length(bass),m.bass_groups,m.melody_groups,
                        length(m.runs),median(elapsed),quantile(elapsed,.95),maximum(elapsed),m.final_state_bytes), ','))
                    for ((label, (width, left, right)), delay) in
                        zip(vcat(m.bass_probes, probes), vcat(m.delays_bass, m.delays_melody))
                        println(detection, join((name,seed,method,rep,label,width,left,right,right+width,
                            delay >= 0,delay), ','))
                    end
                    for (i, (width, first, stop)) in enumerate(runs)
                        println(detection, join((name,seed,method,rep,"bass_run_$i",width,first,"",stop,
                            (width, first, stop) in m.runs,""), ','))
                    end
                end
            end
        end
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) == 1 || error("usage: musical_structure.jl OUTPUT_DIR")
    musical_benchmark(only(ARGS))
end
