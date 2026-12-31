# 候補の仮追加と複雑度の採点

## Complexity と Surprise

Complexity は同じ長さのクラスタの代表列間の距離に出現頻度の偏りと出現間隔の規則性を反映する。Surprise は次の音の予測が外れる割合。予測できない位置は分母に入れない。

多声部では声部別と全体のクラスタ後続予測を使う。Surprise の不足・超過と Complexity 誤差に、従来の音域、和音、声部間の条件も加味する。直後が Surprise 0 の場合は、各候補からその区間の予測列を仮評価する。仮評価では現在の声部数と Recency を使うため、将来の制約や声部交替によって実際の結果は変わる。profileComparison は全体の確定値から再計算する。

単一数列では予測外れの過不足を繰り越し、指定0では予測を優先する。直後に0が続き、今回予測を外す場合は、各候補から0の区間末まで予測を仮に続ける。指定 Complexity との絶対差の合計が最小になる現在の1音だけを確定する。

## 従来の処理と共通仕様

「この値を次に置いたら、これまでの繰り返し方がどう変わるか」を候補ごとに試す。目標値は候補選択に使う尺度で、画面にある観測済みの音量や音高とは別の量である。

### 距離の単位

通常の集合は双方から最近傍値へのずれを調べる。順序付き音高・音量では軸ごとの幅、複数声部を符号化した面ではslot対応を使う。窓では各時点の距離の二乗を積算する。

### 量と形

量の基礎値は出現数×窓長。形は代表列の隣接時点の距離の平均。距離キャッシュは同じ窓長のクラスタ対、量・形は窓長とクラスタIDで引く。recencyが高いほど古い出現の重みが減る。

### 繰り返す間隔

各クラスタの開始位置の差を二次系列として追跡する。例えば開始位置0,3,7,10なら間隔列は3,4,3。十分な履歴がある間隔系列から距離・量・形を得る。

### 仮追加の巻き戻し

試行中のspan、データ、タスク、キャッシュ変更を記録し、評価後に戻す。採用値だけが本体の永久追加とキャッシュ更新に進む。

### 目標への照合

較正したdistance→diversity、quantity→mass、complexity→shapeと間隔指標を重み付きで合成。候補間で差を出せる軸を使い、有効重みがなければ既定値を返す。

### 観測済みの曲

MusicAnalyseは決まった値を順番に取り込む。確定キャッシュ外で量の増分を追跡し、定期的に再集計して丸め誤差を抑える。候補比較の状態には混ぜない。



## 距離と採点の具体例

数列解析では、そこまでに見た値の平均を境に上下のグループを作り、それぞれの平均の差を距離の幅にする。例えば [0,2,4] では全体平均2、下側平均1、上側平均3なので幅は2（最小幅指定を適用する前）。生成では候補の範囲を固定し、同じ履歴に各候補を試す。候補が等距離なら先に調べた候補が残る。

contextualスケールでは、各点が空または -128〜127 の整数1個の間は出現数を蓄積する。小数・集合や候補の仮追加では元の走査で計算し、仮追加前の幅に戻す。

## 実装・検証の参照先

- [src/controllers/time_series/generation_scoring.jl](../../../src/controllers/time_series/generation_scoring.jl)
- [src/polyphonic/polyphonic_cluster_manager.jl](../../../src/polyphonic/polyphonic_cluster_manager.jl)
- [test/observed_quantity_totals.jl](../../../test/observed_quantity_totals.jl)
- [test/structural_complexity.jl](../../../test/structural_complexity.jl)
- [test/occurrence_interval_complexity.jl](../../../test/occurrence_interval_complexity.jl)
- [test/transaction_safety.jl](../../../test/transaction_safety.jl)

[generate](../actions/generate.md) · [clusters](clusters.md) · [composition](composition.md) · [AI向け](../../ai/domains/metrics.md) · [目次](../README.md)
