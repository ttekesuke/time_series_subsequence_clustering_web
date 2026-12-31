# 歌詞トークン、音響埋め込み、VOICEVOX

## Complexity と Surprise

VOICEVOX が有効で voice_stream_counts に正の値があれば profiles.voice_token と既存の Complexity 3配列を検証する。forced_tokens の優先順位は維持。埋め込みは timeSeries の列にないため profileComparison の対象外。

## 従来の処理と共通仕様

歌詞を決める段階と、決めた歌詞を音にする段階は別々に動く。生成済みJSONのvoicePlanが両者の受け渡しになる。

| 処理・条件 | コード上の識別子 | 状態・出力 |
|---|---|---|
| 語彙を計測 | `load_inventory` | トークン一覧、VOICEVOXの実測WAV、生成スクリプトからinventoryを構成する。同梱のja_voicevox_allはspeaker-2、12次元。画面にはテキスト・phones・同じembeddingを公開する。 |
| 音節を決める | `generate_tokens!` | 初期歌詞を履歴に入れ、声部の増減を反映。各候補embeddingを仮追加し声部複雑度の目標距離を第一に選ぶ。同点では全体目標、他声部との一致度、前トークンからの距離を使う。採用した声部値と全体の平均を確定する。 |
| 持続音と担当 | `continuation_token` | 前トークンのかなから継続用の母音候補を探す。voicePlanにstreamId、mode、token、text、phones、carrierNote、notes等を記録し、レンダー時の担当声部を特定する。 |
| 声を音にする | `build_stem_requests / _render_stem` | JuliaがIDと拍長を照合し、テキスト・音高・時刻を歌声用の区間にする。Python workerのsingはsing_frame_audio_query→frame_synthesis。talkはaudio_queryと発話合成。WAVを元の時間軸に合わせて切詰め／補填しJuliaへ返す。 |
| ミックス | `render_stems` | 声部のWAVを一時stemに保存し、SuperColliderで楽器音と混合。無効時は古いvoicePlanが入力されても通常の楽器でレンダーする。 |



## 実測WAVから画面の点まで

サンプル → acoustic_features → token内median → 全語彙median/IQR → SVD → 軸別min–max → tokens[].embedding。VoiceEmbeddingDialogの投影入力はembedding[0:3]相当。Juliaの声部managerはpoint_distance_mode=:ordered_vector、各軸幅1。

## 声部候補の平均

_candidate_means は既決定の埋め込みを順番に合算し、候補ごとに独立した配列を返す。generate_tokens! は forced_tokens の分岐前に recency を同期する。重みゼロの協和・遷移距離計算を省略する。

## 実装・検証の参照先

- [src/voice/voice_token_generation.jl](../../../src/voice/voice_token_generation.jl)
- [src/voice/voicevox_client.jl](../../../src/voice/voicevox_client.jl)
- [voicevox_worker/worker.py](../../../voicevox_worker/worker.py)
- [scripts/build_voice_inventory.py](../../../scripts/build_voice_inventory.py)
- [scripts/generate_voicevox_inventory.py](../../../scripts/generate_voicevox_inventory.py)
- [config/voice_inventories/ja_voicevox_all.json](../../../config/voice_inventories/ja_voicevox_all.json)
- [test/voice_token_generation.jl](../../../test/voice_token_generation.jl)
- [test/voicevox_client.jl](../../../test/voicevox_client.jl)
- [voicevox_worker/test_worker.py](../../../voicevox_worker/test_worker.py)

[voice_inventory](../actions/voice_inventory.md) · [composition](composition.md) · [audio](audio.md) · [人間向け](../../human/domains/voice.md) · [目次](../README.md)
