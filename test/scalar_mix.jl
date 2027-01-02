# Run with julia --project=. test/scalar_mix.jl
using Test, TimeseriesClusteringAPI
let tc=TimeseriesClusteringAPI.TimeSeriesController
  @testset "Z music trial and causal replay" begin
    for (key,rows) in (("vol",repeat([[0.12,2.75],[2.80],[0.0,2.75]],4)),
                       ("voice_token",repeat([[0.1,0.5],[0.9,0.5]],5)))
      width=tc.profile_width(key)
      m=tc.profile_manager(width,.02)
      cache=Dict{Tuple{Vector{Int},Float64,Float64},Float64}()
      r=collect(range(0.,1.,length=length(rows)))
      replay=tc.profile_series(rows,width,r;dimension=key,threshold=.02)
      for (j,row) in enumerate(rows)
        trial=tc.trial_complexity(m,row,width,r[j],cache,key)
        @test length(m.data)==j-1
        @test 0<=trial<=1
        @test trial≈replay["combined"][j]
        TimeseriesClusteringAPI.PolyphonicClusterManager.add_data_point_permanently!(m,row)
      end
    end
    @test tc.scalar_unit([[-1.],[2.],[-1.]],4)≈0.2
    @test first(tc.music_diversity([[0.,2.5],[0.,2.5]],"vol",.5))==0
  end
  function generate(seed,lo,hi,method,s,r; c=fill(.2,length(s)))
    params=Dict{String,Any}("first_elements"=>join(seed,","),"range_min"=>lo,"range_max"=>hi,
      "merge_threshold_ratio"=>0.02,"recency_center"=>join(r,","),
      "complexity_transition"=>join(c,","),"surprise_transition"=>join(s,","))
    method===nothing || (params["prediction_method"]=method)
    tc.generate_scalar(params)
  end
  @testset "Scalar Mix" begin
    @testset "Rising targets vary a motif without flattening its first phrase" begin
      for lastnote in (6,7), intro in (11,12,13)
        motif=[0,4,lastnote]
        targets=clamp.(((1:48).-intro)./100,0.,1.)
        out=generate(repeat(motif,4),0,11,"Gap",targets,fill(.75,48);c=targets)
        notes=out["timeSeries"][13:end]
        firstmiss=intro+10
        expected=repeat(motif,16)
        @test notes[1:firstmiss-1]==expected[1:firstmiss-1]
        @test notes[firstmiss]!=expected[firstmiss]
        @test notes[firstmiss+1:firstmiss+2]==expected[firstmiss+1:firstmiss+2]
        @test all(j->!allequal(notes[j:j+3]),firstmiss-1:firstmiss+12)
        @test cumsum(out["profile"]["surprise"][13:end])==floor.(cumsum(targets) .+ .5 .+ 1e-12)
      end
      @test tc.variation_successor([0,4,6,0,4,7],.75,11)==0
      @test tc.variation_successor([0,4,6,0,4,7,0],.75,11)==4
    end
    @test tc.gapnext([0,10,25,35,50])==10
    @test tc.gapnext([0,5,12])==9
    seed=repeat([0,4,6],4)
    @test generate(seed,0,11,nothing,zeros(6),ones(6))["timeSeries"] ==
      generate(seed,0,11,"classic",zeros(6),ones(6))["timeSeries"]
    for mode in ("H","Last","Gap","Learn")
      result=generate(seed,0,11,mode,zeros(6),fill(.75,6))
      @test result["timeSeries"]==repeat([0,4,6],6)
      @test result["profile"]["combined"][13]≈0.39306084817023484
      @test generate(seed,0,11,mode,zeros(6),ones(6))["timeSeries"][13:end]==fill(6,6)
      for (initial,lo,hi) in ((Int[],-4,1),([12],12,12),([100,101],2,9),(seed .- 6,-6,5))
        out=generate(initial,lo,hi,mode,[.5,1.,.5,0.,0.,0.],[0.,.5,.25,1.,0.,.5])
        @test length(out["timeSeries"])==length(initial)+6
        @test all(v->lo<=v<=hi,out["timeSeries"][length(initial)+1:end])
        @test all(v->0<=v<=1,out["profile"]["combined"])
      end
    end
    @testset "Cumulative Surprise across plateaus" begin
      for method in ("classic","Gap","H","Learn","Last")
        function run_curve(s)
          out=generate(seed,0,11,method,s,fill(.75,length(s)))
          return out["timeSeries"][13:end],out["profile"]["surprise"][13:end]
        end
        silent=run_curve(zeros(100))
        @test all(iszero,silent[2])
        @test run_curve(fill(.000001,100))==silent
        @test run_curve(fill(.004,100))==silent
        @test findall(==(1),run_curve(fill(.005,100))[2])==[100]
        @test findall(==(1),run_curve(fill(.01,100))[2])==[50]
        @test findall(==(1),run_curve([.3,0.,0.,.2,0.,.99,.01])[2])==[4,7]
        @test run_curve([1.,.8,.6,.4,.2,zeros(10)...]) ==
              run_curve([1.,.8,.6,.4,.2,fill(.000001,10)...])
        s=[.7,.6,.5,.4,.3,.2,.1,fill(.01,10)...]
        @test cumsum(run_curve(s)[2])==floor.(cumsum(s) .+ 0.5 .+ 1e-12)
      end
    end
    @testset "Same rule for interior and final runs" begin
      for method in ("classic","Gap","H","Learn","Last")
        # Two plateaus, opposite C/S slopes, then an increasing target.
        s=[1.,1.,0.,0.,0.,0.,1.,1.,0.,0.,0.,0.,0.,0.]
        c=[.2,.4,.5,.6,.7,.8,.8,.6,.4,.2,.2,.2,.3,.4]
        curve(c,s)=generate(seed,0,11,method,s,fill(.75,length(s)); c=c)
        full=curve(c,s)
        @test full["profile"]["surprise"][13:end]==s
        # A new miss after a completed interval cannot change that interval.
        for k in (6,14)
          short=curve(c[1:k],s[1:k])
          longer=curve([c[1:k];.9;1.],[s[1:k];1.;1.])
          @test longer["timeSeries"][1:12+k]==short["timeSeries"]
          @test longer["profile"]["combined"][1:12+k]==short["profile"]["combined"]
        end
        # Changing slopes without changing the miss schedule never switches policies.
        @test curve(c,fill(.6,14))["timeSeries"] ==
              curve(c,diff([0.;floor.(collect(1:14).*0.6 .+ 0.5)]))["timeSeries"]
        # Check the uniform objective against all alternatives for a scheduled miss.
        for k in (1,5)
          targets=c[1:k]
          out=curve(targets,[1.;zeros(k-1)])
          actual=sum(abs.(out["profile"]["combined"][13:end].-targets))
          alternatives=map(1:11) do v
            alt=generate([seed;v],0,11,method,zeros(max(1,k-1)),fill(.75,max(1,k-1)))
            sum(abs.(alt["profile"]["combined"][13:12+k].-targets))
          end
          @test actual≈minimum(alternatives)
        end
      end
    end
    @test_throws tc.GenerateRequestError generate(seed,0,11,"invalid",[0.],[0.])
  end
end
