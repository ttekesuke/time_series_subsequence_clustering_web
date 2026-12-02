include("streaming.jl")

const PITCH_MIN = 32
const PITCH_MAX = 96
const PITCH_WIDTH = PITCH_MAX - PITCH_MIN
const LONG_THEME_WIDTHS = (129, 257)
const VARIANTS = (
    "exact" => (0, :none),
    "head_3" => (3, :head), "middle_3" => (3, :middle), "tail_3" => (3, :tail),
    "head_12" => (12, :head), "middle_12" => (12, :middle), "tail_12" => (12, :tail),
    "shift_all_12" => (12, :all),
)

mutable struct AllLengthRadius
    data::Vector{Int}
    radius_squared::Int
    latest_matches::Int
end

AllLengthRadius(radius) = AllLengthRadius(Int[], abs2(radius), 0)

function ingest!(state::AllLengthRadius, value)
    data = state.data
    push!(data, value)
    n = length(data)
    matches = 0
    # For each separation, accumulate squared differences backward from the
    # latest sample. Every step after the first tests one non-overlapping pair.
    @inbounds for lag in 2:n-2
        distance = abs2(value - data[n-lag])
        for width in 2:min(lag, n-lag)
            i = n - width + 1
            distance += abs2(data[i] - data[i-lag])
            matches += distance <= width * state.radius_squared
        end
    end
    state.latest_matches = matches
    return nothing
end

function detected(state::AllLengthRadius, (width, left, right))
    # The timed update counts all hits. Read back the probe's individual
    # decision from the retained data, outside the timed region.
    right + width == length(state.data) && right - left >= width || return false
    distance = sum(k -> abs2(state.data[left+k] - state.data[right+k]), 1:width)
    return distance <= width * state.radius_squared
end

function long_variant_fixture(width, seed, change)
    magnitude, position = change
    rng = MersenneTwister(seed)
    n = 3 * width + 64
    left, right = 8, 2 * width + 24
    series = rand(rng, PITCH_MIN:PITCH_MAX, n)
    theme = rand(rng, PITCH_MIN:PITCH_MAX-12, width)
    series[left+1:left+width] .= theme
    series[right+1:right+width] .= theme
    targets = ["full" => (width, left, right)]
    if position == :all
        series[right+1:right+width] .+= magnitude
    elseif position != :none
        index = position == :head ? 1 : position == :middle ? cld(width, 2) : width
        series[right+index] += magnitude
        prefix, suffix = index - 1, width - index
        prefix >= 2 && push!(targets, "exact_prefix" => (prefix, left, right))
        suffix >= 2 && push!(targets, "exact_suffix" => (suffix, left + index, right + index))
    end
    return series, targets
end

function variant_methods()
    methods = Pair{String,Function}[]
    for radius in (0, 2, 4)
        ratio = radius / PITCH_WIDTH
        push!(methods, "clusters_$radius" => () -> PCM.Manager(Vector{Float64}[], ratio, 2, true;
            max_set_size=1, scale_mode=:range_fixed, range_min=PITCH_MIN, range_max=PITCH_MAX))
        push!(methods, "all_lengths_$radius" => () -> AllLengthRadius(radius))
    end
    return methods
end

function long_variant_benchmark(out; stress=false)
    widths = stress ? (513,) : LONG_THEME_WIDTHS
    mkpath(out)
    methods = variant_methods()
    warm_series, warm_targets = long_variant_fixture(32, 1, (3, :middle))
    for (_, factory) in methods
        measure_stream!(factory(), warm_series, warm_targets)
    end
    order = MersenneTwister(29)
    open(joinpath(out, "long_variant_updates.csv"), "w") do updates
        open(joinpath(out, "long_variant_detection.csv"), "w") do detection
            println(updates, "theme_width,n,seed,variant,method,rep,median_ns,p95_ns,max_ns,final_state_bytes")
            println(detection, "theme_width,n,seed,variant,method,rep,target,width,left,right,delay_points")
            for width in widths, seed in 1:2, (variant, change) in VARIANTS
                series, targets = long_variant_fixture(width, seed, change)
                println("long variant benchmark: ", width, " points, seed=", seed, ", ", variant)
                for rep in 1:STREAM_REPS, (name, factory) in shuffle(order, methods)
                    state = factory()
                    GC.gc()
                    elapsed, delays = measure_stream!(state, series, targets)
                    println(updates, join((width,length(series),seed,variant,name,rep,median(elapsed),
                        quantile(elapsed,0.95),maximum(elapsed),Base.summarysize(state)), ','))
                    for ((target, key), delay) in zip(targets, delays)
                        println(detection, join((width,length(series),seed,variant,name,rep,target,key...,delay), ','))
                    end
                end
                flush(updates)
                flush(detection)
            end
        end
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    length(ARGS) in (1, 2) && (length(ARGS) == 1 || ARGS[2] == "--stress") ||
        error("usage: long_variants.jl OUTPUT_DIR [--stress]")
    long_variant_benchmark(ARGS[1]; stress=length(ARGS) == 2)
end
