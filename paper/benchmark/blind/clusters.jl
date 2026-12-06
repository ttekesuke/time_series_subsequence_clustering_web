include("../musical_structure.jl")

function discover(notes, method="clusters", max_width=48)
    state = musical_detector(method, 2)
    for note in notes
        ingest!(state, note)
    end
    return [[(s, s + width) for s in starts]
            for (width, starts) in occurrence_groups(state) if 4 <= width <= max_width]
end

function run(root, method="clusters", max_width=48; independent_max_width=48)
    inputs = sort(readdir(joinpath(root, "notes"); join=true))
    discover(parse.(Int, readlines(first(inputs))), method, max_width) # warm-up
    for file in inputs
        notes = parse.(Int, readlines(file))
        id = splitext(basename(file))[1]
        for trial in 1:3
            start = time_ns()
            groups = discover(notes, method, startswith(id, "nested-") ? max_width : independent_max_width)
            elapsed = time_ns() - start
            open(joinpath(root, "times.csv"), "a") do io
                println(io, "$method,$id,$trial,$elapsed")
            end
            if trial == 1
                open(joinpath(root, "$method-$id.csv"), "w") do io
                    println(io, "group,start,end")
                    for (g, intervals) in enumerate(groups), (a,b) in intervals
                        println(io, "$g,$a,$b")
                    end
                end
            end
        end
    end
end

abspath(PROGRAM_FILE) == (@__FILE__) && run(ARGS...)
