include("run.jl")
using Statistics

const DENSE_WIDTHS = collect(2:64)
const SPARSE_WIDTHS = [2, 3, 5, 8, 13, 21, 34, 55, 64]
const OBSERVATION_DELAY = 16
const STREAM_REPS = 3

# For lag d, update the squared distance to the window d samples earlier
# by adding the new point's difference and subtracting the departing one.
mutable struct RollingRadius
    data::Vector{Int}
    widths::Vector{Int}
    radius_squared::Float64
    distances::Matrix{Int}
    matches::Int
end

RollingRadius(widths, radius) =
    RollingRadius(Int[], widths, radius^2, zeros(Int, 0, length(widths)), 0)

function ingest!(state::RollingRadius, value)
    push!(state.data, value)
    n = length(state.data)
    if n > size(state.distances, 1)
        capacity = max(32, 2 * size(state.distances, 1))
        extended = zeros(Int, capacity, length(state.widths))
        extended[axes(state.distances, 1), :] .= state.distances
        state.distances = extended
    end
    for (column, width) in enumerate(state.widths)
        cutoff = width * state.radius_squared
        for lag in width:n-width
            distance = state.distances[lag, column]
            distance += abs2(value - state.data[n-lag])
            if n > lag + width
                distance -= abs2(state.data[n-width] - state.data[n-width-lag])
            else
                # This lag has just become usable for a full non-overlapping window.
                for i in n-width+1:n-1
                    distance += abs2(state.data[i] - state.data[i-lag])
                end
            end
            state.distances[lag, column] = distance
            state.matches += distance <= cutoff
        end
    end
    return nothing
end

function ingest!(state::PCM.Manager, value)
    PCM.add_data_point_permanently!(state, Float64[value])
end

# The rolling distance belongs to the latest window. The outcome for a
# completed pair under a fixed raw RMS radius cannot change in later updates.
function detected(state::RollingRadius, (width, left, right))
    right + width == length(state.data) || return false
    column = searchsortedfirst(state.widths, width)
    column <= length(state.widths) && state.widths[column] == width || return false
    return state.distances[right-left, column] <= width * state.radius_squared
end

function detected(state::PCM.Manager, (width, left, right))
    return detected_in_spans(state.cluster_spans, width, left, right)
end

function detected_in_spans(spans, width, left, right)
    for span in spans
        if span.window_min <= width <= span.window_max
            starts = PCM._span_starts_at(span, width - span.window_min + 1)
            left in starts && right in starts && return true
        elseif span.window_max < width
            detected_in_spans(span.children, width, left, right) && return true
        end
    end
    return false
end

function stream_fixture(n, seed, periodic)
    rng = MersenneTwister(seed)
    period = [2, 9, 4, 7, 0, 12, 3]
    series = periodic ? [period[mod1(i, length(period))] for i in 1:n] : rand(rng, 0:12, n)
    short_length, long_length = seed == 1 ? (3, 34) : (6, 47)
    short = rand(rng, 0:12, short_length)
    theme = vcat(short, rand(rng, 0:12, long_length - short_length))
    early, short_return, late = 8, n ÷ 2, n - long_length - div(n, 16)
    series[early+1:early+long_length] .= theme
    series[short_return+1:short_return+short_length] .= short
    series[late+1:late+long_length] .= theme
    return series, ["short" => (short_length,early,short_return), "long" => (long_length,early,late)]
end

function measure_stream!(state, series, targets)
    elapsed = Vector{UInt64}(undef, length(series))
    first_seen = fill(-1, length(targets))
    for (index, value) in enumerate(series)
        started = time_ns()
        ingest!(state, value)
        elapsed[index] = time_ns() - started
        for (target_index, (_, key)) in enumerate(targets)
            due = key[1] + key[3]
            if first_seen[target_index] < 0 && due <= index <= due + OBSERVATION_DELAY &&
                detected(state, key)
                first_seen[target_index] = index - due
            end
        end
    end
    return elapsed, first_seen
end

function stream_benchmark(out; stress=false)
    periodic_sizes = stress ? (256,384,512,1024) : (256,384,512)
    mkpath(out)
    methods = [
        "clusters_0" => () -> PCM.Manager(Vector{Float64}[], 0.0, 2, true;
            scale_mode=:contextual_global_halves, contextual_min_width=1.0),
        "clusters_01" => () -> PCM.Manager(Vector{Float64}[], 0.1, 2, true;
            scale_mode=:contextual_global_halves, contextual_min_width=1.0),
        "radius_sparse_0" => () -> RollingRadius(SPARSE_WIDTHS, 0.0),
        "radius_dense_0" => () -> RollingRadius(DENSE_WIDTHS, 0.0),
    ]
    order = MersenneTwister(18)
    open(joinpath(out, "stream_updates.csv"), "w") do updates
        open(joinpath(out, "stream_detection.csv"), "w") do detection
            println(updates, "background,n,seed,method,rep,median_ns,p95_ns,max_ns,final_state_bytes")
            println(detection, "background,n,seed,method,rep,target,width,left,right,delay_points")
            for (background, sizes) in [("random", (256,1024,4096)), ("periodic", periodic_sizes)]
                for n in sizes, seed in 1:2
                    println("stream benchmark: ", background, ", n=", n, ", seed=", seed)
                    series, targets = stream_fixture(n, seed, background == "periodic")
                    for rep in 1:STREAM_REPS, (name, factory) in shuffle(order, methods)
                        state = factory()
                        GC.gc()
                        elapsed, delays = measure_stream!(state, series, targets)
                        println(updates, join((background,n,seed,name,rep,median(elapsed),
                            quantile(elapsed,0.95),maximum(elapsed),Base.summarysize(state)), ','))
                        for ((target, key), delay) in zip(targets, delays)
                            println(detection, join((background,n,seed,name,rep,target,key...,delay), ','))
                        end
                    end
                end
            end
        end
    end
end

# Compile the complete timed and detection paths before taking any samples.
function warm_stream!()
    for periodic in (false, true)
        series, targets = stream_fixture(192, 1, periodic)
        measure_stream!(PCM.Manager(Vector{Float64}[], 0.0, 2, true;
            scale_mode=:contextual_global_halves, contextual_min_width=1.0), series, targets)
        for widths in (SPARSE_WIDTHS, DENSE_WIDTHS)
            measure_stream!(RollingRadius(widths, 0.0), series, targets)
        end
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    warm_stream!()
    length(ARGS) in (1, 2) && (length(ARGS) == 1 || ARGS[2] == "--stress") ||
        error("usage: streaming.jl OUTPUT_DIR [--stress]")
    stream_benchmark(ARGS[1]; stress=length(ARGS) == 2)
end
