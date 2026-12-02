using Test, Dates, UUIDs, JSON3

@testset "Follow-up issues #133–#138" begin
  api = Main.TimeseriesClusteringAPI
  tc = api.TimeSeriesController
  pcm = api.PolyphonicClusterManager

  @testset "Score order survives measure boundaries, divisions and chords" begin
    xml = """
    <score-partwise><part id="P1">
    <measure number="1"><attributes><divisions>2</divisions></attributes>
      <note><pitch><step>C</step><octave>4</octave></pitch><duration>2</duration></note>
      <note><chord/><pitch><step>E</step><octave>4</octave></pitch><duration>2</duration></note>
    </measure>
    <measure number="2"><attributes><divisions>4</divisions></attributes>
      <note><pitch><step>G</step><octave>4</octave></pitch><duration>4</duration></note>
    </measure></part></score-partwise>
    """
    measures = tc._parse_note_positions_from_xml(xml; include_score_time=true)["part_P1"]
    @test [n["score_start"] for n in measures["measure_1"]] == [0, 0]
    @test measures["measure_2"][1]["score_start"] == 1
    @test measures["measure_2"][1]["start_time"] == 0
    mapped = tc._map_notes_to_db_points(xml, "P1", "1", "1", 1, [3])["mapped_notes"]
    @test only(mapped)["measure"] == "2"
    @test only(mapped)["step"] == "G"
    @test !haskey(tc._parse_note_positions_from_xml(xml)["part_P1"]["measure_1"][1], "score_start")
  end

  @testset "Workflow lookup requires the specific request ID" begin
    target = Dict("display_title"=>"polyphonic-request-a", "created_at"=>"2026-12-02T14:00:00Z")
    other = merge(target, Dict("display_title"=>"polyphonic-request-b"))
    at = DateTime(2026, 12, 2, 14)
    @test tc._find_new_run_after(Dict("workflow_runs"=>[other,target]), at, "request-a") === target
    @test tc._find_new_run_after(Dict("workflow_runs"=>[target,other]), at, "request-b") === other
    @test tc._find_new_run_after(Dict("workflow_runs"=>[other]), at, "request-a") === nothing
  end

  @testset "Terminal jobs expire, active jobs stay available" begin
    mktempdir() do root
      withenv("ANALYSE_MUSIC_JOB_DIR"=>root, "ANALYSE_MUSIC_JOB_RETENTION_SECONDS"=>"10") do
        expired, fresh, active = [string(uuid4()) for _ in 1:3]
        tc._persist_analyse_music_job!(Dict("jobId"=>expired, "status"=>"completed",
          "completedAt"=>string(now(UTC)-Second(30))))
        tc._persist_analyse_music_job!(Dict("jobId"=>fresh, "status"=>"completed",
          "completedAt"=>string(now(UTC))))
        tc._persist_analyse_music_job!(Dict("jobId"=>active, "status"=>"running"))
        tc._ANALYSE_MUSIC_JOBS[active] = Dict{String,Any}("jobId"=>active, "status"=>"running")
        try
          @test tc._analyse_music_job_status(fresh)["status"] == "completed"
          @test tc._analyse_music_job_status(active)["status"] == "running"
          @test !isdir(tc._analyse_music_job_dir(expired))
          @test_throws tc.AnalyseMusicRequestError tc._analyse_music_job_status(expired)
        finally
          delete!(tc._ANALYSE_MUSIC_JOBS, active)
        end
      end
    end
  end

  @testset "Bounded scalar scale matches the original scan" begin
    rows = [Float64[x] for x in [-128, -1, 0, 127, 0, -1, 0, 1, 0, 0]]
    fast = pcm.Manager(copy(rows), 0.02, 2; scale_mode=:contextual_global_halves)
    slow = deepcopy(fast)
    slow.integer_scale_prefix = -1
    for i in eachindex(rows)
      pcm.update_value_width!(fast, i-1)
      pcm.update_value_width!(slow, i-1)
      @test fast.value_width == slow.value_width
    end
    pcm.process_data!(fast)
    pcm.process_data!(slow)
    @test pcm.clusters_to_dict(fast) == pcm.clusters_to_dict(slow)
    width = fast.value_width
    pcm.simulate_add_and_calculate_all_extended(fast, Float64[0.25])
    @test fast.value_width == width
  end

  @testset "Query rollbacks match independent copies in either order" begin
    for rows in ([Float64[1]], [Float64[mod(i,3)] for i in 1:18])
      manager = pcm.Manager(copy(rows), 0.02, 2, true)
      pcm.process_data!(manager)
      series = [[mod(i,3) for i in 1:22], [mod(i,4) for i in 1:21]]
      baseline = pcm.clusters_to_dict(manager)
      for values in vcat(series, reverse(series))
        oracle = deepcopy(manager)
        for x in values
          pcm.add_data_point_permanently!(oracle, Float64[x])
        end
        result = tc._with_query_series(pcm.clusters_to_dict, manager, values, x -> Float64[x])
        @test result == pcm.clusters_to_dict(oracle)
        @test pcm.clusters_to_dict(manager) == baseline
        @test manager.data == rows
      end
    end
  end

  @testset "BPM policies preserve generation and render behavior" begin
    cfg = api.Config
    @test cfg.normalize_bpm_series([60, 90, 120], 2) == [60, 90]
    @test cfg.normalize_bpm_series([60, 90, 120], 2; align_tail=true, render_input=true) == [90, 120]
    @test cfg.normalize_bpm_series(["90"], 3) == [90, 90, 90]
    @test cfg.normalize_bpm_series(nothing, 2; fallback=120) == [120, 120]
    @test cfg.normalize_bpm_series(["invalid"], 1; fallback=90, render_input=true) == [90]
    @test_throws ArgumentError cfg.normalize_bpm_series(["invalid"], 1)
    @test cfg.step_durations_from_bpm_series([60, 120]) == [1.0, 0.5]
  end
end
