# 複数の声部を一歩ずつ作曲する（generate_polyphonic）

## Night Drive

MusicGenerate の SET PARAMS で「Night Drive · 3:00 · 4 parts」を押すと、編集中の設定が4声のインスト曲に置き換わる。残したい設定は先に保存する。冒頭の32ステップも再生時間に含まれ、続く352ステップと合わせて128 BPMで3分になる。低音の反復から始め、中盤で音量と明るさを落とし、後半に山場を作る。設定を調整してから RUN または RUN ON GITHUB ACTIONS で生成する。

## Complexity と Surprise

全クラスタの過去の反復を使う [Z の計算](../domains/metrics.md) で Complexity を求める。

Z は声部ごとの変化と全体の動きを採点する。一定の低音と一定の高音を重ねたとき、音域の差だけで多様と判定しない。音色などの細かい値の扱いは[指標の計算](../domains/metrics.md)を参照。

MusicGenerate ではタブ2で Complexity、タブ3で対応する Surprise を指定する。対象はクラスタ生成する次元だけで、各次元の全体目標、声部の中心、幅を入力する。AREA は音の選択にも使う。固定値、直接入力の BPM、声部数、不協和度、音域制約などには新しい曲線を足さない。

多声部では声部別と全体のクラスタ後続予測を使う。Surprise の不足・超過と Complexity 誤差に、従来の音域、和音、声部間の条件も加味する。直後が Surprise 0 の場合は、各候補からその区間の予測列を仮評価する。仮評価では現在の声部数と Recency を使うため、将来の制約や声部交替によって実際の結果は変わる。profileComparison は全体の確定値から再計算する。

## 従来の処理と共通仕様

`POST /api/web/time_series/generate_polyphonic`

generate_polyphonic 配下に initial_context[step][slot][11項目]、stream_counts、次元別目標、BPM系列を渡す。

1. 検証後、初期音・拍・声部履歴から次元ごとのglobal/stream managerとSTMを構成する。
2. 各ステップで声部の増減、音量・音色、AREA、音集合、タイ、歌詞を決め、採用した履歴を確定する。
3. 確定した行と同順のID、歌声計画、各次元の表示データを組み立てる。

**受け取るもの**　timeSeries、streamIds、voicePlan、streamStrengths、timbreSeries、bpmSeries、stepDurations、compressedClusterSpansなど。

**境界条件**　検証・評価予算エラーは422。途中例外では当該ステップのmanager・配列を復元して再送出する。

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/polyphonic_generation.jl](../../../src/controllers/time_series/polyphonic_generation.jl)
- [frontend/src/composables/generationApi.ts](../../../frontend/src/composables/generationApi.ts)

[composition](../domains/composition.md) · [AI向け](../../ai/actions/generate_polyphonic.md) · [目次](../README.md)
