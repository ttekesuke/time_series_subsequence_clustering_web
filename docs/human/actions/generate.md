# 複雑度の目標に沿って数列を伸ばす（generate）

## Web の標準方式 Mix · Gap

Clustering Generate の Prediction method で方式を選ぶ。API の `generate.prediction_method` は省略時に `classic`。画面は初期値 `Gap` を明示して送る。どの方式でも Complexity と Surprise は同じ長さで両方必要。

| 方式 | 予測方法 |
|---|---|
| H | 過去の音型の続き、音程差、規則的な変形を使う |
| Last | モチーフが直前と同じ間隔で戻ると仮定し、該当しなければ H を使う |
| Gap | 間隔の繰り返しから次の開始を予測する。例として開始位置が 10,20,35,45,60 なら次は 70。該当しなければ H を使う |
| Learn | Gap と H の的中実績を比較し、Gap が劣る間は H を使う |
| classic | 従来の予測と採点を使う |

Mix の Memory は 0 で直前の値を予測し、1 で履歴を時間減衰させない。API には `recency_center = 1 − Memory` を送り、不足分の Memory は 0.25。Mix ではクラスタの散らばりと出現間隔、同じ値を引く確率から求めた多様性を使う。Classic とは複雑度の尺度が異なる。

## Surprise の累積回数（全方式共通）

予測が音域内にあり、別の候補も選べる位置で Surprise の指定値を足す。累計を四捨五入した回数が増える位置だけ予測を外す。0 が途中に入っても端数は持ち越す。初期列は累計に含めない。予測不能、音域外の予測、候補が1つだけの位置では回数を制御できない。

- 100音すべてが対象なら 0、0.000001、0.004 はすべて予測外れ0回。
- 0.005 は100音目、0.01 は50音目で1回外す。
- 0.3、0、0.2 の順なら3音目に累計が0.5となり、1回外す。

外す音を選ぶ際は、次に外す予定の直前まで予測を続けた場合の Complexity 誤差を比較する。最後の予定以降は曲末まで評価する。Mix では終盤の下降区間で E3 による候補絞り込みも使い、外す位置を保ちつつ曲全体と末尾の両方で誤差が小さくなる音型を探す。選んだ列を再評価して profile とクラスタを返す。長い予測区間や広い音域では処理時間が増える。

実装は [scalar_mix.jl](../../../src/controllers/time_series/scalar_mix.jl) と [scalar_mix_plan.jl](../../../src/controllers/time_series/scalar_mix_plan.jl)。テストは `julia --project=. test/scalar_mix.jl`。

## Classic の Complexity と Surprise

Complexity は C4 で採点する。音域の両端だけを行き来するより、広い範囲の複数の値を使うほど高得点になる。詳しくは[指標の計算](../domains/metrics.md)を参照。

ClusteringGenerate は Complexity と Surprise の2行を同じステップ数で編集する。どちらも必要。0,4,6 を反復させる場合は初期値に反復を入れ、Surprise を0にする。最初から予測を守ると Complexity を変える自由は限られる。

Complexity と Surprise が前のステップから両方上がる間は、予測を外す回数を累計の目標に合わせる。外すときは予測値の近くから始め、両方の目標が上がるにつれて変化の幅を広げる。両方が1なら、予測値以外の音を何度でも選べる。曲の全音を使い切る必要はない。初期列とステップが同じなら抽選位置も再現できる。

それ以外では C4 の誤差を使う。予測を外すときは目標が高いほど近い得点の候補も許す。実測 C4 はすべての区間で Recency を含めて計算する。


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
