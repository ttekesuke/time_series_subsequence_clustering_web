# 数列の中から繰り返しを見つける（analyse）

反復の位置を確認するための処理。Complexity と Surprise の目標を受け取らず、実測 profile も返さない。数列を生成して目標と比較する場合は [generate](generate.md) を使う。

`POST /api/web/time_series/analyse`

analyse.time_series と任意の merge_threshold_ratio、contextual_min_width、compact_cluster_view。

1. 値を整数化し、各時点を要素1個のFloat64配列にする。
2. contextual_global_halves のManagerを作り、process_data!で入力を順に取り込む。

**受け取るもの**　timeSeries、compressedClusterSpans、processingTime。通常は clusters と clusteredSubsequences も含む。

**境界条件**　窓長2に届かなければクラスタは空。compact_cluster_view=true で従来形式を省く。

## 要求の形

```json
{
  "analyse": {
    "time_series": [
      0,
      1,
      3,
      2,
      4,
      5,
      3,
      1
    ],
    "merge_threshold_ratio": 0.02,
    "contextual_min_width": 1.0,
    "job_id": "warmup-analyse"
  }
}
```

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/scalar_actions.jl](../../../src/controllers/time_series/scalar_actions.jl)
- [frontend/src/components/dialog/ClusteringAnalyseDialog.vue](../../../frontend/src/components/dialog/ClusteringAnalyseDialog.vue)

[clusters](../domains/clusters.md) · [AI向け](../../ai/actions/analyse.md) · [目次](../README.md)
