using Test
using Main.TimeseriesClusteringAPI

const VTG = Main.TimeseriesClusteringAPI.VoiceTokenGeneration

const VOICE_TEST_INVENTORY = VTG.load_inventory(normpath(joinpath(@__DIR__, "..", "config", "voice_inventories", "ja_voicevox_all.json")))

@testset "voice token inventory and clustered generation" begin
  inventory = VOICE_TEST_INVENTORY

  @test inventory.id == "ja_voicevox_all"
  @test inventory.dimensions == 12
  @test length(inventory.tokens) == 107
  @test all(length(token.embedding) == inventory.dimensions for token in inventory.tokens)

  token_a = only(filter(token -> token.id == "a", VOICE_TEST_INVENTORY.tokens))
  token_ka = only(filter(token -> token.id == "ka", VOICE_TEST_INVENTORY.tokens))
  @test VTG.embedding_distance(token_a.embedding, token_a.embedding) == 0.0
  @test VTG.embedding_distance(token_a.embedding, token_ka.embedding) > 0.0

  state = VTG.VoiceTokenState(inventory, [1, 2, 3], 0.02, 2)
  first_ids = VTG.select_voice_ids!(state, [1, 2, 3], 1, [1, 2, 3])
  second_ids = VTG.select_voice_ids!(state, [1, 2, 3], 2, [3, 2, 1])
  no_ids = VTG.select_voice_ids!(state, [1, 2, 3], 0, [1, 2, 3])
  @test first_ids == [1]
  @test length(second_ids) == 2
  @test 1 in second_ids
  @test isempty(no_ids)

  selected = VTG.generate_tokens!(
    state,
    [1, 2];
    global_target=0.5,
    stream_targets=Dict(1 => 0.25, 2 => 0.75),
    concordance=0.0,
    transition_weight=0.1,
    recency=0.5,
  )
  @test Set(keys(selected)) == Set([1, 2])
  valid_ids = Set(item.id for item in inventory.tokens)
  @test all(token.id in valid_ids for token in values(selected))
  @test length(state.global_manager.data) == 4
  @test length(state.stream_managers[1].data) == 4

  discordant = VTG.generate_tokens!(
    state,
    [1, 2];
    global_target=0.0,
    stream_targets=Dict(1 => 0.0, 2 => 0.0),
    concordance=-1.0,
  )
  @test discordant[1].text != discordant[2].text

  target_state = VTG.VoiceTokenState(VOICE_TEST_INVENTORY, [1], 0.02, 2)
  candidates = Vector{Float64}[token.embedding for token in inventory.tokens]
  scores = VTG._candidate_complexity_scores(target_state.stream_managers[1], candidates)
  target = 0.37
  expected_index = argmin(abs(score - target) for score in scores)
  closest = VTG.generate_tokens!(
    target_state,
    [1];
    global_target=1.0,
    stream_targets=Dict(1 => target),
    concordance=0.0,
    transition_weight=0.0,
  )
  @test closest[1].id == inventory.tokens[expected_index].id
end

@testset "full tie forces the previous token vowel" begin
  state = VTG.VoiceTokenState(VOICE_TEST_INVENTORY, [1], 0.02, 2)
  token_ha = only(filter(token -> token.text == "は", VOICE_TEST_INVENTORY.tokens))
  token_a = only(filter(token -> token.text == "あ", VOICE_TEST_INVENTORY.tokens))
  state.last_token_by_stream[1] = token_ha

  continuation = VTG.continuation_token(state, 1)
  @test continuation !== nothing
  @test continuation.text == "あ"

  selected = VTG.generate_tokens!(
    state,
    [1];
    global_target=0.0,
    stream_targets=Dict(1 => 1.0),
    forced_tokens=Dict(1 => token_a),
  )
  @test selected[1].text == "あ"
  @test state.last_token_by_stream[1].text == "あ"
end

@testset "candidate averages preserve stream order and inventory" begin
  inventory = VOICE_TEST_INVENTORY
  candidates = [t.embedding for t in inventory.tokens]
  original = deepcopy(candidates)
  for n in (0, 1, 5)
    chosen = candidates[1:n]
    @test VTG._candidate_means(chosen, candidates, inventory.dimensions) ==
      [VTG._mean_embedding(vcat(chosen, [c]), inventory.dimensions) for c in candidates]
  end
  @test candidates == original
  state = VTG.VoiceTokenState(inventory, [1], 0.02, 2)
  VTG.generate_tokens!(state, [1]; forced_tokens=Dict(1=>first(inventory.tokens)), recency=0.7)
  @test state.stream_managers[1].recency == 0.7
end
