# Run with julia --project=. test/scalar_mix.jl
using Test, TimeseriesClusteringAPI
let tc=TimeseriesClusteringAPI.TimeSeriesController
  function generate(seed,lo,hi,method,s,r)
    params=Dict{String,Any}("first_elements"=>join(seed,","),"range_min"=>lo,"range_max"=>hi,
      "merge_threshold_ratio"=>0.02,"recency_center"=>join(r,","),
      "complexity_transition"=>join(fill(.2,length(s)),","),"surprise_transition"=>join(s,","))
    method===nothing || (params["prediction_method"]=method)
    tc.generate_scalar(params)
  end
  @testset "Scalar Mix" begin
    @test tc.gapnext([0,10,25,35,50])==10
    @test tc.gapnext([0,5,12])==9
    seed=repeat([0,4,6],4)
    @test generate(seed,0,11,nothing,zeros(6),ones(6))["timeSeries"] ==
      generate(seed,0,11,"classic",zeros(6),ones(6))["timeSeries"]
    for mode in ("H","Last","Gap","Learn")
      result=generate(seed,0,11,mode,zeros(6),fill(.75,6))
      @test result["timeSeries"]==repeat([0,4,6],6)
      @test result["profile"]["combined"][13]≈0.4761981114309169
      @test generate(seed,0,11,mode,zeros(6),ones(6))["timeSeries"][13:end]==fill(6,6)
      for (initial,lo,hi) in ((Int[],-4,1),([12],12,12),([100,101],2,9),(seed .- 6,-6,5))
        out=generate(initial,lo,hi,mode,[.5,1.,.5,0.,0.,0.],[0.,.5,.25,1.,0.,.5])
        @test length(out["timeSeries"])==length(initial)+6
        @test all(v->lo<=v<=hi,out["timeSeries"][length(initial)+1:end])
        @test all(v->0<=v<=1,out["profile"]["combined"])
      end
    end
    @test_throws tc.GenerateRequestError generate(seed,0,11,"invalid",[0.],[0.])
  end
end
