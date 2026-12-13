# 入力に似た区間をDBから探す（query_db）

| 項目 | 契約 |
|---|---|
| HTTP | `POST /api/web/time_series/query_db` |
| 実装 | `TimeSeriesController.query_db` |
| 入力 | query.query_series または音高・音量の query_points、query_mode、min_match_window、max_series など。 |
| 出力 | dbSeries、clustersPerSeries、dbStatus、dbDiagnostics、processingTime等。 |
| 分岐・失敗 | db_empty、no_match、influx_errorを区別する。検索結果の開始位置は0始まり。 |

## 実行順

1. 系列ごとの件数を取得し、利用可能メモリでチャンクを切る。
2. クエリを先に入れたmanagerへDB系列を一時追加し、両側に収まる一致だけを残したあと追加を巻き戻す。音高・音量のオクターブ不変モードは窓距離を直接計算する。
3. 包含候補を整理しスコア順に返す。

## 要求の形

```json
{
  "query": {
    "query_series": [
      0,
      1,
      3,
      2,
      4,
      5,
      3,
      1
    ],
    "measurement": "timeseries",
    "merge_threshold_ratio": 0.02,
    "range_min": 0,
    "range_max": 11,
    "min_match_window": 3,
    "max_series": 1
  }
}
```

## 関連する回帰仕様

[query_match_filter.jl](../../../test/query_match_filter.jl) のテストセット例。

- query match dominance preserves exact legacy containment
- query match dominance matches quadratic oracle on randomized sets
- cross-entry products dedupe before payload materialization

## ソース上の入口と呼び出し先

[入口の定義](../../../src/controllers/time_series/similarity_search.jl#L1)。本体中で参照する関数（初出順の抜粋）

[_parse_note_vol_query_points](../../../src/controllers/time_series/similarity_search.jl#L232) → [_query_db_note_vol](../../../src/controllers/time_series/similarity_search.jl#L384) → [_influx_log](../../../src/controllers/time_series/influx_repository.jl#L356) → [Dict](../../../src/polyphonic/polyphonic_cluster_manager.jl#L3770) → [_influx_cloud_enabled](../../../src/controllers/time_series/influx_config.jl#L5) → [_influx_query_mode](../../../src/controllers/time_series/influx_config.jl#L17) → [_influx_field](../../../src/controllers/time_series/influx_repository.jl#L295) → [_influx_query_database](../../../src/controllers/time_series/influx_config.jl#L46) → [_fetch_series_stats](../../../src/controllers/time_series/influx_repository.jl#L1) → [_query_db_diagnostics](../../../src/controllers/time_series/influx_repository.jl#L320) → [_chunk_series_by_memory_budget](../../../src/controllers/time_series/query_memory_budget.jl#L1)

min_match_window は max(1, 入力値) で補正する。SQLの両取得関数は空の分割なら問い合わせず、系列IDを IN 句で制限する。

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/similarity_search.jl](../../../src/controllers/time_series/similarity_search.jl)
- [frontend/src/components/dialog/ClusteringQueryDialog.vue](../../../frontend/src/components/dialog/ClusteringQueryDialog.vue)

[search](../domains/search.md) · [人間向け](../../human/actions/query_db.md) · [目次](../README.md)
