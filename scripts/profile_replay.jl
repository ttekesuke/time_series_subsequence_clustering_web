# julia --project=. scripts/profile_replay.jl
using TimeseriesClusteringAPI, JSON3, Test
const TC = TimeseriesClusteringAPI.TimeSeriesController
const MA = TimeseriesClusteringAPI.MusicAnalysis
# Make nested JSON3 arrays mutable for the fixture variations.
mutable_json(x::AbstractDict) = Dict{String,Any}(string(k)=>mutable_json(v) for (k,v) in x)
mutable_json(x::AbstractVector) = Any[mutable_json(v) for v in x]
mutable_json(x) = x
fixture() = mutable_json(JSON3.read(read(joinpath(@__DIR__,"..","config","warmup_generate_polyphonic.json"),String))["generate_polyphonic"])

function report(label,axes,seed,c,s)
  for (key,target) in (("combined",c),("surprise",s))
    target === nothing && continue
    actual = axes[key][seed+1:end]
    @test length(actual)==length(target)
    errors = [abs(actual[i]-target[i]) for i in eachindex(target) if actual[i] !== nothing]
    @test all(x->0<=x<=1,errors)
    mae = isempty(errors) ? missing : round(sum(errors)/length(errors);digits=4)
    exact = count(>(0),axes["exactLength"][seed+1:end])
    println("REPLAY $label $key MAE=$mae n=$(length(errors))/$(length(target)) exact=$exact")
  end
end

function scalar(seed,c,s,r)
  n = length(c)
  params = Dict{String,Any}("range_min"=>0,"range_max"=>11,"first_elements"=>join(seed,","),
    "profile_mode"=>"both","recency_center"=>join(fill(r,n),","),"merge_threshold_ratio"=>0.02,
    "complexity_transition"=>join(c,","),"surprise_transition"=>join(s,","))
  out = TC.generate_scalar(params)
  return out["timeSeries"][length(seed)+1:end],out["profile"]
end

@testset "Causal scoring invariants" begin
  for data in ([1,2,1,2,1],[1,2,1,3,1],fill(1,25),[2,3,4])
    xs = reverse(data)
    z = TC.suffix_matches(data)
    for j in 2:length(xs)
      @test z[j] == maximum(k for k in 0:length(xs)-j+1 if xs[1:k]==xs[j:j+k-1])
    end
  end
  rows = [Float64[x] for x in [0,4,6,0,4,7,0,4]]
  ctx = TC.profile_context(rows,11,0.)
  @test sum(values(ctx.votes)) == 2
  @test TC.profile_score(ctx,[6.]).surprise == 0
  recent = TC.profile_context(rows,11,1.)
  @test TC.profile_score(recent,[6.]).surprise > 0
  @test TC.profile_score(recent,[7.]).surprise == 0
  @test TC.profile_series(rows,11,0.)["combined"] ==
    TC.profile_series(vcat(rows,[[10.]]),11,0.)["combined"][1:end-1]
  @test TC.profile_series([[0.],[11.],[0.],[11.]],11,0.)["combined"][4] >
    TC.profile_series([[0.],[1.],[0.],[1.]],11,0.)["combined"][4]
  @test_throws TC.GenerateRequestError TC.generate_scalar(Dict("profile_mode"=>"both",
    "complexity_transition"=>"0,1","surprise_transition"=>"0"))
  @test_throws TC.GeneratePolyphonicRequestError TC.validate_profiles(
    Dict("profiles"=>Dict("vol"=>Dict("mode"=>"surprise"))),1,["vol"])
end

@testset "Causal profile replay" begin
  motif = repeat([0,4,6],4)
  n = 36
  ramp = collect(range(0.,1.;length=n))
  for (name,seed,c,s) in (("repeat",motif,zeros(n),zeros(n)),
      ("ramp",[0,0,0],ramp,ramp),("repeat-ramp",motif,ramp,zeros(n)),
      ("both",motif,ramp,ramp),("conflict",motif,ramp,reverse(ramp)))
    out,axes = scalar(seed,c,s,1.0)
    println("OUTPUT $name ",join(out,","))
    report(name,axes,length(seed),c,s)
    name=="repeat" && @test out == repeat([0,4,6],12)
  end
  for count in (1,2,4)
    gp = fixture()
    k = 12
    c = collect(range(0.,1.;length=k))
    s = copy(c)
    for (key,x) in gp
      x isa AbstractVector && length(x)==3 && (gp[key]=fill(first(x),k))
    end
    gp["stream_counts"] = fill(count,k)
    gp["initial_context"] = Any[Any[deepcopy(row[1]) for _ in 1:count] for row in gp["initial_context"]]
    gp["recency_center"] = ones(k)
    gp["profiles"] = Dict(key=>Dict("mode"=>"both","global"=>s,"center"=>s,"span"=>zeros(k))
      for key in [keys(TC._POLYPHONIC_DIMENSION_CONTRACT)...,"tie"])
    for key in keys(TC._POLYPHONIC_DIMENSION_CONTRACT)
      gp[key=="area" ? "area_global" : key*"_global_complexity_target"]=c
      gp[key=="area" ? "area_center" : key*"_stream_complexity_center"]=c
    end
    gp["tie_global_complexity_target"]=gp["tie_stream_complexity_center"]=c
    result = TC.generate_polyphonic_params(gp)
    data = result["timeSeries"]
    ids = result["streamIds"][1]
    @test length(data)==k+2
    @test all(==(ids),result["streamIds"])
    for (key,col) in (("vol",2),("brightness",3),("noise",4),("harmonicity",5),("attack",6),("decay_sustain",7),("release",8),("chord_range",9),("density",10),("tie",11),("note",1))
      streams = Dict(string(id)=>[col==1 ? sort(row[j][col])[cld(length(row[j][col]),2)] :
        row[j][col] for row in data] for (j,id) in enumerate(ids))
      global_values = [col==1 ? sort([x[i] for x in values(streams)])[cld(count,2)] :
        sum(x[i] for x in values(streams))/count for i in eachindex(data)]
      axes = MA.music_profiles(TC,key,Dict("global"=>global_values,"streams"=>streams),ids,1.0)
      if key != "note"
        @test result["profileComparison"][key] == TC.profile_comparison(axes["global"],2,c,s)
      end
      report("$count/$key/global",axes["global"],2,c,s)
      report("$count/$key/first",axes["streams"][string(first(ids))],2,c,s)
    end
  end
end

# Encode the generated pitches as one quarter-note chord per step. MusicXML
# does not carry the synthesizer envelopes. Keep those in the native replay.
function pitch_xml(data)
  io = IOBuffer()
  print(io,"""<score-partwise version="4.0"><part-list><score-part id="P1"><part-name>Replay</part-name></score-part></part-list><part id="P1"><measure number="1"><attributes><divisions>1</divisions></attributes>""")
  for step in data
    for (i,note) in enumerate(step[1][1])
      pc = mod(note,12)
      pitch = "CCDDEFFGGAAB"[pc+1]
      alter = pc in (1,3,6,8,10) ? 1 : 0
      print(io,"<note>",i>1 ? "<chord/>" : "",
        "<pitch><step>$pitch</step><alter>$alter</alter><octave>$(fld(note,12)-1)</octave></pitch>",
        "<duration>1</duration><voice>1</voice><type>quarter</type></note>")
    end
  end
  print(io,"</measure></part></score-partwise>")
  String(take!(io))
end

@testset "MusicGenerate pitches through MusicAnalyse" begin
  gp = fixture()
  n = 24
  c = collect(range(0.,1.;length=n))
  s = copy(c)
  for (key,x) in gp
    x isa AbstractVector && length(x)==3 && (gp[key]=fill(first(x),n))
  end
  gp["note_register_freedom"] = ones(n)
  gp["area_global"] = gp["area_center"] = c
  gp["profiles"] = Dict(key=>Dict("mode"=>"both","global"=>s,"center"=>s,"span"=>zeros(n))
    for key in [keys(TC._POLYPHONIC_DIMENSION_CONTRACT)...,"tie"])
  gp["tie_value_target"] = zeros(n)
  gp["vol_value_target"] = ones(n)
  gp["vol_value_radius"] = zeros(n)
  generated = TC.generate_polyphonic_params(gp)
  data = generated["timeSeries"]
  analysed = MA.analyse_music_payload(Dict("musicxml_text"=>pitch_xml(data),"profile_recency"=>1.,
    "compact_cluster_view"=>true),TC)
  note = analysed["dimensions"]["note"]
  @test note["values"]["global"] == [MA._median_note(Int.(step[1][1])) for step in data]
  for key in ("note","area")
    axes = analysed["dimensions"][key]["profile"]["global"]
    if key == "area"
      @test generated["profileComparison"][key] == TC.profile_comparison(axes,2,c,s)
    end
    report("MusicXML/$key",axes,2,c,s)
    @test axes["surprise"][1]===nothing
  end
end

@testset "Paired curves and fixed values" begin
  for (c,s) in (("","0"),("0",""),("0,1","0"),("0,,1","0,1"),("0","NaN"))
    @test_throws TC.GenerateRequestError TC.generate_scalar(
      Dict("complexity_transition"=>c,"surprise_transition"=>s))
  end
  for field in ("area_global","vol_stream_complexity_span","tie_stream_complexity_center")
    gp = fixture()
    delete!(gp,field)
    @test_throws TC.GeneratePolyphonicRequestError TC.generation_policy(gp,gp["stream_counts"])
  end
  gp = fixture()
  delete!(gp["profiles"],"vol")
  @test_throws TC.GeneratePolyphonicRequestError TC.generation_policy(gp,gp["stream_counts"])
  gp["dimension_policy"]["vol"]["accept_params"] = false
  delete!(gp,"vol_global_complexity_target")
  @test !haskey(TC.generation_policy(gp,gp["stream_counts"]).profiles,"vol")
  gp["profiles"]["area"]["mode"] = "complexity"
  @test_throws TC.GeneratePolyphonicRequestError TC.generation_policy(gp,gp["stream_counts"])
end

@testset "Surprise zero boundary" begin
  notes,axes = scalar(repeat([0,4,6],4),fill(0.4,144),vcat(ones(72),zeros(72)),0.75)
  @test length(notes)==144
  @test all(==(0.),axes["surprise"][85:end])
  @test sum(abs.(axes["combined"][85:end].-0.4))/72 < 0.02
end

@testset "C4 effective diversity and sparse voices" begin
  @test TC.integer_diversity([[float(x)] for x in 0:11],11,0.) ≈ 1.
  @test TC.integer_diversity([[0.],[11.]],11,0.) ≈ 1/11
  @test TC.representative_distance([0.,2.,4.],[0.,4.],1.,0.,2.) ≈ 1/3
  @test TC.music_diversity([[0.,3.],[0.,3.]],"brightness",0.)[1] == 0
  @test TC.music_diversity([[0.2],[0.2+eps()]],"brightness",0.)[1] == 0
  @test TC.music_diversity([[0.],[1.]],"tie",0.)[1] ≈ .5
  @test TC.music_diversity([[0.,1.],[1.,0.]],"voice_token",0.)[1] ≈ .1
  @test TC.music_diversity([Float64[],Float64[]],"area",.5)[1] == 0
  @test TC.music_diversity([[36.],Float64[],[36.]],"area",.5)[1] > 0
  rows = [[x,2.0 + (1-x)] for x in 0.:.1:1.]
  @test TC.music_diversity(rows,"brightness",0.)[1] ≈ 1.
  data = [[.1,2.5,4.8],[.1,4.8],Float64[],[2.5],[.8,2.1,4.2]]
  replay = TC.profile_series(data,1.,.5;dimension="brightness")
  @test all(x->isfinite(x) && 0<=x<=1,replay["combined"])
  @test replay["combined"][1:4] == TC.profile_series(data[1:4],1.,.5;dimension="brightness")["combined"]
end

@testset "Gradual motif variations and draws with replacement" begin
  for top in (6,7), r in (0.5,1.0)
    seed = repeat([0,4,top],4)
    curve = vcat(zeros(100),collect(1:30)./100)
    notes,axes = scalar(seed,curve,curve,r)
    reference = repeat(seed,11)[1:length(curve)]
    @test notes[1:100]==reference[1:100]
    @test maximum(abs.(notes[101:130].-reference[101:130]))==1
    @test sum(axes["surprise"][113:end])==round(sum(curve))
  end
  # At the top of both curves the same miss may be drawn repeatedly.
  peak = ones(100)
  guesses = [TC.scalar_choice(nothing,0.,0,(0,4,6),i,peak,peak,.5,0,11,11,nothing,0.,0.) for i in eachindex(peak)]
  @test all(v->1<=v<=11,guesses)
  @test any(==(0),diff(guesses))
  @test TC.scalar_choice(nothing,0.,0,(),1,peak,peak,.5,0,0,1,nothing,0.,0.)==0
end
