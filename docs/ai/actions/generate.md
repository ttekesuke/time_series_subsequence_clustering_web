# Complexity と Surprise に沿って数列を伸ばす（generate）

## Web の標準方式 Mix · Gap

Clustering Generate の Prediction method で方式を選ぶ。API の `generate.prediction_method` は省略時に `classic`。画面は初期値 `Gap` を明示して送る。どの方式でも Complexity と Surprise は同じ長さで両方必要。

| 方式 | 予測方法 |
|---|---|
| H | 過去の音型の続き、音程差、規則的な変形を使う |
| Last | モチーフが直前と同じ間隔で戻ると仮定し、該当しなければ H を使う |
| Gap | 間隔の繰り返しから次の開始を予測する。例として開始位置が 10,20,35,45,60 なら次は 70。該当しなければ H を使う |
| Learn | Gap と H の的中実績を比較し、Gap が劣る間は H を使う |
| classic | 従来の予測と採点を使う |

Mix の Memory は 0 で直前の値を予測し、1 で履歴を時間減衰させない。API には `recency_center = 1 − Memory` を送り、不足分の Memory は 0.25。Mix では全クラスタの過去の反復を使う [Z の計算](../domains/metrics.md) で Complexity を求める。 target_engine.jl の c4 で採点し、反復区間の集計は候補間で共有しない。Memory が 0 でも、複雑度の評価には短い履歴が残る。Classic とは複雑度の尺度が異なる。

## Surprise の累積回数（全方式共通）

予測が音域内にあり、別の候補も選べる位置で Surprise の指定値を足す。累計を四捨五入した回数が増える位置だけ予測を外す。0 が途中に入っても端数は持ち越す。初期列は累計に含めない。予測不能、音域外の予測、候補が1つだけの位置では回数を制御できない。

- 100音すべてが対象なら 0、0.000001、0.004 はすべて予測外れ0回。
- 0.005 は100音目、0.01 は50音目で1回外す。
- 0.3、0、0.2 の順なら3音目に累計が0.5となり、1回外す。

## 次の音の選び方

予測を外す位置では、予測音以外の各候補について、次に外す予定の直前まで続きを仮生成する。次の予定がなければ入力の最後まで評価する。通常は各位置で実測 Complexity と目標値の差の絶対値を足し、合計が最小の候補を採用する。連続して予測を外す場合の評価区間は1音だけになる。

MixPrediction の scalar_choice で i>1、C[i]>C[i−1]、R[i]<1 かつ予測音の試行 Complexity が C[i] を上回るとき、variation_reference が予測通りの続きを別の状態で仮生成する。次の予測外れの直前までのうち、上昇が続き Memory が正の位置では C[j]×絶対誤差＋(1−C[j])×参照音との絶対差/音域幅を合算する。残りは通常の絶対誤差。参照列が予測不能なら通常の評価に戻す。mix_content のクラスタ票が空なら variation_successor が末尾またはその1音前の置換を許し、他に2音以上一致する候補を一致数×時間重みで選ぶ。該当なしは nearest_successor。classic、Z の採点、予測外れの累積管理は維持する。

同点なら Mix は過去の音型の続きとして支持の強い値を優先する。さらに同点なら予測値に近い順、数値の小さい順に選ぶ。Classic は音型の支持による同点判定を省く。予測が得られない場合は全候補の現在の Complexity 誤差を比べる。

曲のどの位置でも同じ手順で1音だけを確定し、クラスタと profile を更新する。確定済みの音は書き換えない。評価区間をまたぐ全体最適化は行わない。

実装は [target_engine.jl](../../../src/controllers/time_series/target_engine.jl) と [scalar_mix.jl](../../../src/controllers/time_series/scalar_mix.jl)。テストは `julia --project=. test/scalar_mix.jl`。

## Classic と Mix の違い

generate_paired! は候補、次に予測を外すまでの仮評価、確定後の profile.combined を同じ c4 で採点する。整数の候補数は range_max − range_min + 1。入力形式は変わらない。

generate.complexity_transition と surprise_transition は同数・非空の CSV で各値は0〜1。profile_mode は省略または both。欠落、空セル、範囲外、片方だけのモードは invalid_profile。scalar_actions.jl から target_engine.jl の generate_paired! を呼ぶ。

## 入出力

| 項目 | 契約 |
|---|---|
| HTTP | `POST /api/web/time_series/generate` |
| 実装 | `TimeSeriesController.generate` |
| 入力 | generate.first_elements、complexity_transition、surprise_transition、recency_center はカンマ区切り。range_min/max が候補整数の両端。 |
| 出力 | timeSeries、complexityTransition、surpriseTransition、profile、compressedClusterSpans、processingTime。初期区間の目標はnull。 |
| 分岐・失敗 | 範囲の逆転は422 invalid_range。recency_center の不足分は 0.75。`compact_cluster_view: true` は clusters と clusteredSubsequences を省き、compressedClusterSpans は残す。 |

## 実行順

1. 初期列を固定レンジで順にクラスタ化する。
2. 累積 Surprise で予測を外す位置を決め、候補の先読みと変奏時の参照列を使って次の値を選ぶ。
3. 選んだ1音だけを確定し、予測履歴を更新する。

## 046 の変奏を試す

First Elements は 046 を4回。生成する32音のうち最初の12音は両目標を0にし、続く20音は0.01ずつ上げる。画面の Memory 0.25 は API の recency_center 0.75 に対応する。

初期12音を含む33音目までは 046 が続く。生成22音目で Surprise の累計が0.55となり、初めて予測を外す。全体の34音目から `246 046 036` と変化する。これは下記の設定での一例。音型を固定したり、同音連打を禁止したりする処理はない。

`complexityTransition` と `surpriseTransition` は目標。`profile.combined` と `profile.surprise` は初期列も含む実測値。Surprise の0.2は外れの目標割合で、各音の実測は的中0、外れ1、予測不能は null。目標との比較では初期列を除く。

```json
{
  "generate": {
    "first_elements": "0,4,6,0,4,6,0,4,6,0,4,6",
    "prediction_method": "Gap",
    "profile_mode": "both",
    "complexity_transition": "0,0,0,0,0,0,0,0,0,0,0,0,0.01,0.02,0.03,0.04,0.05,0.06,0.07,0.08,0.09,0.1,0.11,0.12,0.13,0.14,0.15,0.16,0.17,0.18,0.19,0.2",
    "surprise_transition": "0,0,0,0,0,0,0,0,0,0,0,0,0.01,0.02,0.03,0.04,0.05,0.06,0.07,0.08,0.09,0.1,0.11,0.12,0.13,0.14,0.15,0.16,0.17,0.18,0.19,0.2",
    "merge_threshold_ratio": 0.02,
    "range_min": 0,
    "range_max": 11,
    "recency_center": "0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75,0.75",
    "compact_cluster_view": true
  }
}
```

## 関連する回帰仕様

[scalar_mix.jl](../../../test/scalar_mix.jl) は 046 と 047 で上昇開始を1音ずつずらし、最初の置換後に音型が続くこと、連打に崩れないこと、累積外れ回数を確認する。

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/scalar_actions.jl](../../../src/controllers/time_series/scalar_actions.jl)
- [frontend/src/components/dialog/ClusteringGenerateDialog.vue](../../../frontend/src/components/dialog/ClusteringGenerateDialog.vue)

[metrics](../domains/metrics.md) · [人間向け](../../human/actions/generate.md) · [目次](../README.md)
