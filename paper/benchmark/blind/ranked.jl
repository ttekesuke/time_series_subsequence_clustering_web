include("clusters.jl")

root = only(ARGS)
for seed in 1:12
    for width in (23, 51, 83)
        _, melody, _, _ = musical_fixture(seed, false; width=width)
        id = "nested-$seed-$width"
        open(joinpath(root, "notes", "$id.txt"), "w") do io
            foreach(n -> println(io, n), melody)
        end
        open(joinpath(root, "nested.csv"), "a") do io
            for start in (13, 125)
                println(io, "$id,long,$start,$(start+width)")
            end
            for start in (17, 129, 223)
                println(io, "$id,short,$start,$(start+6)")
            end
        end
    end
end
for method in ("clusters", "all_lengths")
    run(root, method, 128)
end
