# 複数の声部を一歩ずつ作曲する（generate_polyphonic）

| 項目 | 契約 |
|---|---|
| HTTP | `POST /api/web/time_series/generate_polyphonic` |
| 実装 | `TimeSeriesController.generate_polyphonic` |
| 入力 | generate_polyphonic 配下に initial_context[step][slot][11項目]、stream_counts、次元別目標、BPM系列を渡す。 |
| 出力 | timeSeries、streamIds、voicePlan、streamStrengths、timbreSeries、bpmSeries、stepDurations、compressedClusterSpansなど。 |
| 分岐・失敗 | 検証・評価予算エラーは422。途中例外では当該ステップのmanager・配列を復元して再送出する。 |

## 実行順

1. 検証後、初期音・拍・声部履歴から次元ごとのglobal/stream managerとSTMを構成する。
2. 各ステップで声部の増減、音量・音色、AREA、音集合、タイ、歌詞を決め、採用した履歴を確定する。
3. 確定した行と同順のID、歌声計画、各次元の表示データを組み立てる。

## 要求の形

```json
{
  "generate_polyphonic": {
    "bpm": 480,
    "future_bpm": [
      480
    ],
    "initial_context_bpm": [
      480
    ],
    "initial_context": [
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
    "stream_counts": [
      1
    ],
    "stream_strength_target": [
      0.5
    ],
    "stream_strength_spread": [
      0.2
    ],
    "dissonance_target": [
      0.3
    ],
    "vol_global_complexity_target": [
      0.5
    ],
    "vol_stream_complexity_center": [
      0.5
    ],
    "vol_stream_complexity_span": [
      0.2
    ],
    "vol_concordance": [
      0.5
    ],
    "vol_value_target": [
      0.5
    ],
    "vol_value_radius": [
      1.0
    ],
    "area_global": [
      0.5
    ],
    "area_center": [
      0.5
    ],
    "area_spread": [
      0.2
    ],
    "area_conc": [
      0.5
    ],
    "note_register_freedom": [
      1.0
    ],
    "merge_threshold_ratio": 0.02,
    "job_id": "warmup-generate-polyphonic"
  }
}
```

## 関連する回帰仕様

[polyphonic_generation_paths.jl](../../../test/polyphonic_generation_paths.jl) のテストセット例。

- polyphonic generation resource paths

## ソース上の入口と呼び出し先

[入口の定義](../../../src/controllers/time_series/polyphonic_generation.jl#L744)。本体中で参照する関数（初出順の抜粋）

[_validate_generate_polyphonic_request!](../../../src/controllers/time_series/generate_polyphonic_validation.jl#L126) → [voicevox_enabled](../../../src/config.jl#L183) → [_normalize_unit_series](../../../src/controllers/time_series/polyphonic_generation.jl#L845) → [_normalize_signed_unit_series](../../../src/controllers/time_series/polyphonic_generation.jl#L864) → [_step_onsets_from_durations](../../../src/controllers/time_series/polyphonic_generation.jl#L79) → [area_band_low_min](../../../src/config.jl#L221) → [area_band_low_max](../../../src/config.jl#L226) → [_canonical_dim_key](../../../src/controllers/time_series/polyphonic_generation.jl#L943) → [_normalize_fixed_value_for_dim](../../../src/controllers/time_series/polyphonic_generation.jl#L948) → [_normalize_fixed_value_source](../../../src/controllers/time_series/polyphonic_generation.jl#L964) → [Dict](../../../src/polyphonic/polyphonic_cluster_manager.jl#L3770)

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/polyphonic_generation.jl](../../../src/controllers/time_series/polyphonic_generation.jl)
- [frontend/src/composables/generationApi.ts](../../../frontend/src/composables/generationApi.ts)

[composition](../domains/composition.md) · [人間向け](../../human/actions/generate_polyphonic.md) · [目次](../README.md)
