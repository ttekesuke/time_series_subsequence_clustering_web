# 入力に似た区間をDBから探す（query_db）

`POST /api/web/time_series/query_db`

query.query_series または音高・音量の query_points、query_mode、min_match_window、max_series など。

1. 系列ごとの件数を取得し、利用可能メモリでチャンクを切る。
2. クエリを先に入れたmanagerへDB系列を一時追加し、両側に収まる一致だけを残したあと追加を巻き戻す。音高・音量のオクターブ不変モードは窓距離を直接計算する。
3. 包含候補を整理しスコア順に返す。

**受け取るもの**　dbSeries、clustersPerSeries、dbStatus、dbDiagnostics、processingTime等。

**境界条件**　db_empty、no_match、influx_errorを区別する。検索結果の開始位置は0始まり。

最小一致長に0以下を指定した場合は1音として扱う。SQLでの取得対象は現在処理する系列IDに限る。

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/similarity_search.jl](../../../src/controllers/time_series/similarity_search.jl)
- [frontend/src/components/dialog/ClusteringQueryDialog.vue](../../../frontend/src/components/dialog/ClusteringQueryDialog.vue)

[search](../domains/search.md) · [AI向け](../../ai/actions/query_db.md) · [目次](../README.md)
