include("../musical_structure.jl")

# Input is strictly one row of pitches per stream, without annotations.
for line in eachline(stdin)
    state = musical_detector("clusters", 2)
    for pitch in parse.(Int, split(line))
        ingest!(state, pitch)
    end
    PCM.finalize_cluster_storage!(state)
    println(join([join([w; sort(s)], ",") for (w,s) in occurrence_groups(state)], ";"))
end
