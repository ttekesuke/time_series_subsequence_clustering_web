# 演奏データからWAVを作る（render_polyphonic）

| 項目 | 契約 |
|---|---|
| HTTP | `POST /api/web/supercolliders/render_polyphonic` |
| 実装 | `SupercollidersController.render_polyphonic` |
| 入力 | 直下の time_series、任意の stream_ids、voice_plan、bpm系列、return_audio_base64。 |
| 出力 | render_job_id、BPM・拍長・歌声計測値。既定はaudio_dataのdata URI、falseならaudio_bytes。 |
| 分岐・失敗 | 失敗やタイムアウトでジョブを消しerror辞書を返す経路がある。呼び手はJSON内のerrorも調べる。 |

## 実行順

1. 音とIDを対応させて検査し、拍長とイベント時刻を計算する。
2. 歌声があればworkerからWAVを得て、楽器イベントと合わせたScoreをsclangで非実時間レンダーする。
3. 生成ファイルの長さを確認しジョブを完了状態にする。

## 要求の形

```json
{
  "time_series": [
    [
      [
        [
          60
        ],
        0.5,
        0.5,
        0.5,
        0.5,
        0.5,
        0.5,
        0.5,
        0,
        1.0,
        0.0
      ]
    ]
  ],
  "future_bpm": [
    120
  ],
  "return_audio_base64": false
}
```

## 関連する回帰仕様

[tie_rendering.jl](../../../test/tie_rendering.jl) のテストセット例。

- tie target distribution is deterministic
- SuperCollider tie joins only identical consecutive notes

## ソース上の入口と呼び出し先

[入口の定義](../../../src/controllers/supercolliders_controller.jl#L632)。本体中で参照する関数（初出順の抜粋）

[voicevox_enabled](../../../src/config.jl#L183) → [_sanitize_time_series](../../../src/controllers/supercolliders_controller.jl#L642) → [_combine_bpm_series](../../../src/controllers/supercolliders_controller.jl#L417) → [_new_render_job](../../../src/controllers/supercolliders_controller.jl#L444) → [build_stem_requests](../../../src/voice/voicevox_client.jl#L51) → [render_stems](../../../src/voice/voicevox_client.jl#L160) → [build_score_events_scd](../../../src/controllers/supercolliders_controller.jl#L22) → [_render_timeout_seconds](../../../src/controllers/supercolliders_controller.jl#L583) → [_run_sclang_with_timeout](../../../src/controllers/supercolliders_controller.jl#L596) → [_voice_stem_metrics](../../../src/controllers/supercolliders_controller.jl#L557) → [cleanup_stems!](../../../src/voice/voicevox_client.jl#L221)

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/supercolliders_controller.jl](../../../src/controllers/supercolliders_controller.jl)
- [frontend/src/composables/generationApi.ts](../../../frontend/src/composables/generationApi.ts)
- [frontend/src/components/features/MusicGenerate.vue](../../../frontend/src/components/features/MusicGenerate.vue)

[audio](../domains/audio.md) · [人間向け](../../human/actions/render_polyphonic.md) · [目次](../README.md)
