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

generate_paired! は候補、次に予測を外すまでの仮評価、確定後の profile.combined を同じ c4 で採点する。整数の候補数は range_max − range_min + 1。入力形式は変わらない。

generate.complexity_transition と surprise_transition は同数・非空の CSV で各値は0〜1。profile_mode は省略または both。欠落、空セル、範囲外、片方だけのモードは invalid_profile。scalar_actions.jl から target_engine.jl の generate_paired! を呼ぶ。

target_engine.jl の scalar_choice は F=Complexity×Surprise を使う。有効な予測があり両目標が前回から上昇するステップでは、累積の予測外れ不足が今回分を含め0.5以上なら予測を外す。予測値からの半径は max(1, round(音域幅×F))。半径1なら直前から予測値への動きを同じ向きに1段延長できる場合に優先する。F=1 では予測値以外の全域から選ぶ。どちらの経路も候補別の音高頻度を参照しない。

通常経路で予測を外す場合、最小 C4 誤差から誤差幅×F² 以内を許す。variation_pick は初期列と位置の hash で復元抽出する。同一 Julia 環境で再現可能。確定時は全経路で C4 と Surprise を再計算する。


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

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/scalar_actions.jl](../../../src/controllers/time_series/scalar_actions.jl)
- [frontend/src/components/dialog/ClusteringGenerateDialog.vue](../../../frontend/src/components/dialog/ClusteringGenerateDialog.vue)

[metrics](../domains/metrics.md) · [人間向け](../../human/actions/generate.md) · [目次](../README.md)
