# 複雑度の目標に沿って数列を伸ばす（generate）

## Complexity と Surprise の個別指定

ClusteringGenerate の Target で Surprise only を選び、初期列を 0,4,6,0,4,6、Surprise を全て 0 にすると、続きの 0,4,6 を維持できる。Complexity + Surprise は二つの目標の両立を試みる。C / S の target と actual を比較する。Legacy complexity は従来の相対評価を再現する。

[共通の計算方法](../domains/metrics.md)

## 従来の処理と共通仕様

`POST /api/web/time_series/generate`

generate.first_elements、complexity_transition、recency_center はカンマ区切り。range_min/max が候補整数の両端。

1. 初期列を固定レンジでクラスタ化しキャッシュを作る。
2. 目標ごとに全候補を仮追加し、距離・量・形・出現間隔の指標を採点する。
3. 目標に近い候補だけを永久追加しキャッシュを更新する。

**受け取るもの**　timeSeries、complexityTransition、compressedClusterSpans、processingTime。初期区間の目標はnull。

**境界条件**　範囲の逆転は422 invalid_range。recencyの不足分は0、compact指定で木とtimelineを省く。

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

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/scalar_actions.jl](../../../src/controllers/time_series/scalar_actions.jl)
- [frontend/src/components/dialog/ClusteringGenerateDialog.vue](../../../frontend/src/components/dialog/ClusteringGenerateDialog.vue)

[metrics](../domains/metrics.md) · [AI向け](../../ai/actions/generate.md) · [目次](../README.md)
