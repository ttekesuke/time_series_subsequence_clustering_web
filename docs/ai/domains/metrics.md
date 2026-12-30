# 候補の仮追加と複雑度の採点

## Complexity と Surprise の個別指定

[causal_profile.jl](../../../src/controllers/time_series/causal_profile.jl) の profile_context / profile_score / profile_series を共有。確定履歴の逆順に Z 法を適用し、完全一致する最長の末尾に続いた値を1位置1票とする。完全一致がなければ距離1未満の最近傍1時点へ戻す。exactLength が 0 で surprise が有効ならこの補完。根拠がなければ null。距離 d は値域幅で割り 1 で飽和。票は最新の対象からの経過 t で (1−recency)^t 倍。Surprise は 1−max(票数/最大票数 × (1−d))。confidence は最大票の割合×文脈類似度。

combined は shape（直前との差）、diversity（過去の行との時間加重平均距離）、mass（最長再利用長 L に対して 1/(1+L)、履歴全長の一致は0）、occurrence（同じ行の直近2間隔の絶対差÷大きい間隔）の有効項の平均。新方式は近似クラスタ木の総和や候補間の再正規化を使わない。Merge threshold はクラスタ表示と従来方式に作用する。両軸指定なら大きい方の絶対誤差を最小化。単系列では次に小さい方を比較。多声では各スコープの最大誤差に既存の制約コストも合わせる。全履歴の再分析は系列ごとに二次時間、各時点の作業領域は線形。検証は [profile_replay.jl](../../../scripts/profile_replay.jl) を参照。

音高と AREA の距離は AREA_MOVE_BINS で許される最大移動量（現在は12半音）を基準にする。Exact context length は完全一致した直前の長さ。0 の場合は近い値からの補完、または予測材料不足を表す。

## 従来の処理と共通仕様

「この値を次に置いたら、これまでの繰り返し方がどう変わるか」を候補ごとに試す。目標値は候補選択に使う尺度で、画面にある観測済みの音量や音高とは別の量である。

| 処理・条件 | コード上の識別子 | 状態・出力 |
|---|---|---|
| 距離の単位 | `min_avg_distance` | 通常の集合は双方から最近傍値へのずれを調べる。順序付き音高・音量では軸ごとの幅、複数声部を符号化した面ではslot対応を使う。窓では各時点の距離の二乗を積算する。 |
| 量と形 | `cluster_quantity_score / calculate_cluster_complexity` | 量の基礎値は出現数×窓長。形は代表列の隣接時点の距離の平均。距離キャッシュは同じ窓長のクラスタ対、量・形は窓長とクラスタIDで引く。recencyが高いほど古い出現の重みが減る。 |
| 繰り返す間隔 | `OccurrenceIntervalState` | 各クラスタの開始位置の差を二次系列として追跡する。例えば開始位置0,3,7,10なら間隔列は3,4,3。十分な履歴がある間隔系列から距離・量・形を得る。 |
| 仮追加の巻き戻し | `simulate_add_and_calculate_all_extended` | 試行中のspan、データ、タスク、キャッシュ変更を記録し、評価後に戻す。採用値だけが本体の永久追加とキャッシュ更新に進む。 |
| 目標への照合 | `combine_structural_scores` | 較正したdistance→diversity、quantity→mass、complexity→shapeと間隔指標を重み付きで合成。候補間で差を出せる軸を使い、有効重みがなければ既定値を返す。 |
| 観測済みの曲 | `ObservedQuantityTotals` | MusicAnalyseは決まった値を順番に取り込む。確定キャッシュ外で量の増分を追跡し、定期的に再集計して丸め誤差を抑える。候補比較の状態には混ぜない。 |



## 距離と採点の具体例

`update_value_width!` は現在までの全値を対象に ≤mean と ≥mean の平均差を計算。contextual_global_halves は contextual_min_width を下限とし、range_fixed は更新をスキップ。多声のglobal/streamのD/Q/C乗数はともに (0.2,2.0,2.0)。単声の同点処理は `select_candidate_by_complexity_score` の厳密な < に従う。

contextualスケールでは、各点が空または -128〜127 の整数1個の間は出現数を蓄積する。小数・集合や候補の仮追加では元の走査で計算し、仮追加前の幅に戻す。

## 実装・検証の参照先

- [src/controllers/time_series/generation_scoring.jl](../../../src/controllers/time_series/generation_scoring.jl)
- [src/polyphonic/polyphonic_cluster_manager.jl](../../../src/polyphonic/polyphonic_cluster_manager.jl)
- [test/observed_quantity_totals.jl](../../../test/observed_quantity_totals.jl)
- [test/structural_complexity.jl](../../../test/structural_complexity.jl)
- [test/occurrence_interval_complexity.jl](../../../test/occurrence_interval_complexity.jl)
- [test/transaction_safety.jl](../../../test/transaction_safety.jl)

[generate](../actions/generate.md) · [clusters](clusters.md) · [composition](composition.md) · [人間向け](../../human/domains/metrics.md) · [目次](../README.md)
