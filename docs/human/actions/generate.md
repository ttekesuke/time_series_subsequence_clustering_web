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

Mix の Memory は 0 で直前の値を予測し、1 で履歴を時間減衰させない。API には `recency_center = 1 − Memory` を送り、不足分の Memory は 0.25。Mix では全クラスタの過去の反復を使う [Z の計算](../domains/metrics.md) で Complexity を求める。 Memory が 0 でも、複雑度の評価には短い履歴が残る。Classic とは複雑度の尺度が異なる。

## Surprise の累積回数（全方式共通）

予測が音域内にあり、別の候補も選べる位置で Surprise の指定値を足す。累計を四捨五入した回数が増える位置だけ予測を外す。0 が途中に入っても端数は持ち越す。初期列は累計に含めない。予測不能、音域外の予測、候補が1つだけの位置では回数を制御できない。

- 100音すべてが対象なら 0、0.000001、0.004 はすべて予測外れ0回。
- 0.005 は100音目、0.01 は50音目で1回外す。
- 0.3、0、0.2 の順なら3音目に累計が0.5となり、1回外す。

## 次の音の選び方（全方式共通）

予測を外す位置では、予測音以外の各候補について、次に外す予定の直前まで続きを仮生成する。次の予定がなければ入力の最後まで評価する。通常は各位置で実測 Complexity と目標値の差の絶対値を足し、合計が最小の候補を採用する。連続して予測を外す場合の評価区間は1音だけになる。

Mix では目標が上昇していても、反復中の 046 の実測 Complexity がまだ目標を上回ると、同じ音を連打して複雑度を下げる候補が有利になる。そこで Memory が正で、予測音を加えた実測値が上昇中の目標を上回るときは、予測を外さず続けた音列も仮に作る。上昇中はこの音列に近い変奏を優先し、目標が高くなるほど複雑度の誤差を重視する。過去の末尾から続きが得られない場合、1音だけ違う音型からも続きを探す。同音の反復は禁止しない。

同点なら Mix は過去の音型の続きとして支持の強い値を優先する。さらに同点なら予測値に近い順、数値の小さい順に選ぶ。Classic は音型の支持による同点判定を省く。予測が得られない場合は全候補の現在の Complexity 誤差を比べる。

曲のどの位置でも同じ手順で1音だけを確定し、クラスタと profile を更新する。確定済みの音は書き換えない。評価区間をまたぐ全体最適化は行わない。

実装は [target_engine.jl](../../../src/controllers/time_series/target_engine.jl) と [scalar_mix.jl](../../../src/controllers/time_series/scalar_mix.jl)。テストは `julia --project=. test/scalar_mix.jl`。

## Classic の Complexity と Surprise

Complexity は C4 で採点する。音域の両端だけを行き来するより、広い範囲の複数の値を使うほど高得点になる。詳しくは[指標の計算](../domains/metrics.md)を参照。

ClusteringGenerate は Complexity と Surprise の2行を同じステップ数で編集する。どちらも必要。0,4,6 を反復させる場合は初期値に反復を入れ、Surprise を0にする。最初から予測を守ると Complexity を変える自由は限られる。

## 従来の処理と共通仕様

`POST /api/web/time_series/generate`

generate.first_elements、complexity_transition、surprise_transition、recency_center はカンマ区切り。range_min/max が候補整数の両端。

1. 初期列を固定レンジで順にクラスタ化する。
2. 各位置で予測し、累積 Surprise と予測区間の Complexity 誤差で次の値を選ぶ。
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
