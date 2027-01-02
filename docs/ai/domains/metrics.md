# 候補の仮追加と複雑度の採点

## Complexity と Surprise

target_engine.jl の c4 は MixCache または音楽の dimension があるとき Z を使う。構造 D=clamp(L+(1−L)√2 a,0,1)、L=min(1,√2 d/√((N+1)/(3(N−1))))。d は全組距離、a は間隔の評価、N は段階数。w(t)=exp(−(n−t)r/(n^(1−r)+r log₂n))。重み付き割合 p の二乗和から同一位置の寄与 s=Σw²/(Σw)² を除いた q=(Σp²−s)/(1−s) を使い、E=clamp((1/q−1)/(N−1),0,1)。単一値は0。profile_dispersion は長さ k の各出現について直前の同クラスタとの間隔 g を取得。末尾 t までの g 行の無補正の多様性 V を (t,g) ごとに呼び出し内だけ再利用し、E+k/(k+g)×(V−E) を評価する。初出は E。同一終端で平均し、w で集約して E′ とする。出現なしは E。combined=√(D E′)。間隔列には反復補正を再帰適用しない。

music_grid は NOTE に MIDI 範囲、AREA に音域バンド、chord_range に探索範囲、tie に TIE_STEPS、単位区間に FLOAT_STEPS を使う。music_diversity は各声部または埋め込みの各座標で E を計算し、有効な重みの合計で加重平均する。休符がある列のみ追加の1カテゴリを持つ。集計用の丸めは元データを変更しない。representative_distance は疎な行をスロットで照合する。

Z は全クラスタ間の距離と出現間隔を使う。単系列の classic は従来の出現頻度補正とエントロピーによる多様性を維持する。Surprise は予測の正誤から求める。

多声部では声部別と全体のクラスタ後続予測を使う。Surprise の不足・超過と Complexity 誤差に、従来の音域、和音、声部間の条件も加味する。直後が Surprise 0 の場合は、各候補からその区間の予測列を仮評価する。仮評価では現在の声部数と Recency を使うため、将来の制約や声部交替によって実際の結果は変わる。profileComparison は全体の確定値から再計算する。

単一数列では予測外れの過不足を繰り越し、指定0では予測を優先する。直後に0が続き、今回予測を外す場合は、各候補から0の区間末まで予測を仮に続ける。指定 Complexity との絶対差の合計が最小になる現在の1音だけを確定する。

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
