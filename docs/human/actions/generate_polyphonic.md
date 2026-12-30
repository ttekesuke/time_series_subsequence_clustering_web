# 複数の声部を一歩ずつ作曲する（generate_polyphonic）

## Complexity と Surprise の個別指定

MusicGenerate の「3. Surprise & scoring」で次元ごとに選ぶ。既存の保存データでは全次元が Legacy。Surprise only ではタブ2の複雑度目標を使わない。両方を使うときはタブ2で複雑度、タブ3で意外性を設定する。Global は全体、Center は声部の中心、Span は声部間の幅。固定値、音域制限、タイの継続は引き続き有効。AREA は音域の選択と実音の選択に作用する。

[共通の計算方法](../domains/metrics.md)

新方式の結果は profileComparison に全体の目標、出力から再計算した値、平均絶対誤差（MAE）、有効件数を保存する。声部別の曲線と voice_token はこの集計には含めない。AREA は最終音の帯域で測り直す。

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
