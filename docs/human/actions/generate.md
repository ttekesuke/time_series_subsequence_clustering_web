# 複雑度の目標に沿って数列を伸ばす（generate）

## Complexity と Surprise

Complexity は C4 で採点する。音域の両端だけを行き来するより、広い範囲の複数の値を使うほど高得点になる。詳しくは[指標の計算](../domains/metrics.md)を参照。

ClusteringGenerate は Complexity と Surprise の2行を同じステップ数で編集する。どちらも必要。0,4,6 を反復させる場合は初期値に反復を入れ、Surprise を0にする。最初から予測を守ると Complexity を変える自由は限られる。

Complexity と Surprise が前のステップから両方上がる間は、予測を外す回数を累計の目標に合わせる。外すときは予測値の近くから始め、両方の目標が上がるにつれて変化の幅を広げる。両方が1なら、予測値以外の音を何度でも選べる。曲の全音を使い切る必要はない。初期列とステップが同じなら抽選位置も再現できる。

それ以外では C4 の誤差と Surprise の過不足を使う。予測を外すときは目標が高いほど近い得点の候補も許す。実測 C4 はすべての区間で Recency を含めて計算する。

単一数列では予測外れの過不足を繰り越し、指定0では予測を優先する。直後に0が続き、今回予測を外す場合は、各候補から0の区間末まで予測を仮に続ける。指定 Complexity との絶対差の合計が最小になる現在の1音だけを確定する。

## 従来の処理と共通仕様

`POST /api/web/time_series/generate`

generate.first_elements、complexity_transition、surprise_transition、recency_center はカンマ区切り。range_min/max が候補整数の両端。

1. 初期列を固定レンジで順にクラスタ化する。
2. 各位置で予測し、上昇中と最大値の規則、または候補の仮追加による採点で次の値を選ぶ。
3. 選んだ1音だけを確定し、予測履歴を更新する。

**受け取るもの**　timeSeries、complexityTransition、surpriseTransition、profile、compressedClusterSpans、processingTime。初期区間の目標はnull。

**境界条件**　範囲の逆転は422 invalid_range。recencyの不足分は0.75、compact指定で木とtimelineを省く。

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

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/scalar_actions.jl](../../../src/controllers/time_series/scalar_actions.jl)
- [frontend/src/components/dialog/ClusteringGenerateDialog.vue](../../../frontend/src/components/dialog/ClusteringGenerateDialog.vue)

[metrics](../domains/metrics.md) · [AI向け](../../ai/actions/generate.md) · [目次](../README.md)
