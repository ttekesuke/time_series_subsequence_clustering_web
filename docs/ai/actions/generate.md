# 複雑度の目標に沿って数列を伸ばす（generate）

## Complexity と Surprise

generate_paired! は候補、Surprise 0 への移行時の仮評価、確定後の profile.combined を同じ c4 で採点する。整数の候補数は range_max − range_min + 1。入力形式は変わらない。

generate.complexity_transition と surprise_transition は同数・非空の CSV で各値は0〜1。profile_mode は省略または both。欠落、空セル、範囲外、片方だけのモードは invalid_profile。scalar_actions.jl から target_engine.jl の generate_paired! を呼ぶ。

target_engine.jl の scalar_choice は F=Complexity×Surprise を使う。有効な予測があり両目標が前回から上昇するステップでは、累積の予測外れ不足が今回分を含め0.5以上なら予測を外す。予測値からの半径は max(1, round(音域幅×F))。半径1なら直前から予測値への動きを同じ向きに1段延長できる場合に優先する。F=1 では予測値以外の全域から選ぶ。どちらの経路も候補別の音高頻度を参照しない。

通常経路では従来の採点で外すことが決まった場合、Surprise 予算の超過量が同じ外れ候補のうち、最小 C4 誤差から誤差幅×F² 以内を許す。variation_pick は初期列と位置の hash で復元抽出する。同一 Julia 環境で再現可能。確定時は全経路で C4 と Surprise を再計算する。

単一数列では予測外れの過不足を繰り越し、指定0では予測を優先する。直後に0が続き、今回予測を外す場合は、各候補から0の区間末まで予測を仮に続ける。指定 Complexity との絶対差の合計が最小になる現在の1音だけを確定する。

## 従来の処理と共通仕様

| 項目 | 契約 |
|---|---|
| HTTP | `POST /api/web/time_series/generate` |
| 実装 | `TimeSeriesController.generate` |
| 入力 | generate.first_elements、complexity_transition、surprise_transition、recency_center はカンマ区切り。range_min/max が候補整数の両端。 |
| 出力 | timeSeries、complexityTransition、surpriseTransition、profile、compressedClusterSpans、processingTime。初期区間の目標はnull。 |
| 分岐・失敗 | 範囲の逆転は422 invalid_range。recencyの不足分は0.75、compact指定で木とtimelineを省く。 |

## 実行順

1. 初期列を固定レンジで順にクラスタ化する。
2. 各位置で予測し、上昇中と最大値の規則、または候補の仮追加による採点で次の値を選ぶ。
3. 選んだ1音だけを確定し、予測履歴を更新する。

## 要求の形

```json
{
  "generate": {
    "first_elements": "0,1,3",
    "complexity_transition": "0.2,0.5",
    "surprise_transition": "0,0.25",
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
