# 複雑度の目標に沿って数列を伸ばす（generate）

## Complexity と Surprise の個別指定

generate.profile_mode は legacy / complexity / surprise / both。surprise_transition は complexity_transition と同じ CSV。both では同じ長さが必要。無効な軸の目標は null。surprise_transition も mode も省略した場合は legacy。新方式は response.profile と surpriseTransition を返す。例は {"generate":{"first_elements":"0,4,6,0,4,6","range_min":0,"range_max":11,"profile_mode":"surprise","surprise_transition":"0,0,0"}}。

[共通の計算方法](../domains/metrics.md)

## 従来の処理と共通仕様

| 項目 | 契約 |
|---|---|
| HTTP | `POST /api/web/time_series/generate` |
| 実装 | `TimeSeriesController.generate` |
| 入力 | generate.first_elements、complexity_transition、recency_center はカンマ区切り。range_min/max が候補整数の両端。 |
| 出力 | timeSeries、complexityTransition、compressedClusterSpans、processingTime。初期区間の目標はnull。 |
| 分岐・失敗 | 範囲の逆転は422 invalid_range。recencyの不足分は0、compact指定で木とtimelineを省く。 |

## 実行順

1. 初期列を固定レンジでクラスタ化しキャッシュを作る。
2. 目標ごとに全候補を仮追加し、距離・量・形・出現間隔の指標を採点する。
3. 目標に近い候補だけを永久追加しキャッシュを更新する。

## 要求の形

```json
{
  "generate": {
    "first_elements": "0,1,3",
    "complexity_transition": "0.2,0.5",
    "merge_threshold_ratio": 0.02,
    "range_min": 0,
    "range_max": 11,
    "recency_center": "0.0,0.0",
    "contextual_min_width": 1.0,
    "job_id": "warmup-generate"
  }
}
```

## 関連する回帰仕様

[metric_calibration_and_chord_greedy.jl](../../../test/metric_calibration_and_chord_greedy.jl) のテストセット例。

- metric calibrator is fixed before candidate evaluation
- calibrator snapshot reads only committed manager state
- chord selection adds one note at a time

## ソース上の入口と呼び出し先

[入口の定義](../../../src/controllers/time_series/scalar_actions.jl#L44)。本体中で参照する関数（初出順の抜粋）

[_parse_csv_ints](../../../src/controllers/time_series_controller.jl#L238) → [_parse_csv_floats](../../../src/controllers/time_series_controller.jl#L243) → [_invalid_generate_request](../../../src/controllers/time_series_controller.jl#L55) → [process_data!](../../../src/polyphonic/polyphonic_cluster_manager.jl#L1334) → [transform_clusters](../../../src/polyphonic/polyphonic_cluster_manager.jl#L1989) → [initial_calc_values!](../../../src/controllers/time_series/generation_scoring.jl#L322) → [build_extended_metric_calibrator](../../../src/controllers/time_series/generation_scoring.jl#L70) → [simulate_add_and_calculate_all_extended](../../../src/polyphonic/polyphonic_cluster_manager.jl#L2804) → [combine_structural_scores](../../../src/controllers/time_series/generation_scoring.jl#L252) → [select_candidate_by_complexity_score](../../../src/controllers/time_series/generation_scoring.jl#L305) → [add_data_point_permanently!](../../../src/polyphonic/polyphonic_cluster_manager.jl#L1355)

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/scalar_actions.jl](../../../src/controllers/time_series/scalar_actions.jl)
- [frontend/src/components/dialog/ClusteringGenerateDialog.vue](../../../frontend/src/components/dialog/ClusteringGenerateDialog.vue)

[metrics](../domains/metrics.md) · [人間向け](../../human/actions/generate.md) · [目次](../README.md)
