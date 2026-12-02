# 画面、パラメータ編集、結果の受け渡し

Mainが選択中の機能を表示し、ヘッダの入力・再生・保存操作をその機能へ渡す。サーバーの機能フラグとビルド時の設定が表示や送信先に影響する。

| 処理・条件 | コード上の識別子 | 状態・出力 |
|---|---|---|
| 数列の解析・生成・検索 | `ClusteringAnalyse / ClusteringGenerate / ClusteringQuery` | ダイアログで入力した列や目標を各APIに送り、結果の系列とクラスタを表示する。検索のMIDI入力は選択トラックをステップ化し、代表音高と発音1・休止0の列にする。検索一致を譜面表示へ渡せる。 |
| 曲を設計する | `MusicGenerateDialog` | グリッドの各行は次元、列は時点。範囲・整数化・固定値・初期コンテキストを整え、builderがgenerate_polyphonicを作る。保存済みparamsはhydrationで編集行に戻す。編集上の音高から初期レコードのchord_rangeとdensityも組み立てる。 |
| 送信と再ロード | `generationApi / TransferDialog` | ローカルなら結果をMusicGenerateが受け、IDごとに可視化して音声を要求する。GitHub送信ならrunの情報を表示し、取得したresult.json・result.wav・params.jsonを別々に読み込める。プリセットからも編集状態を作れる。 |
| 楽譜を読む | `MusicAnalyse` | アップロードまたはASAP選択→ジョブ開始→状態ポーリング→完了時に結果取得。pianoRollから各声部のノートと強さを描き、global/streamのスコープで観測値・複雑度・クラスタを切り替える。 |
| 共通の表示部品 | `StreamsRoll / Heatmap / ClustersRoll` | 時系列値・和音とクラスタ出現を別コンポーネントで描く。useScrollSyncで横位置をそろえ、hover範囲・再生ヘッドを同じステップ座標へ投影する。グリッドの範囲編集・クリップボードはgrid配下にある。 |



## 実装・検証の参照先

- [frontend/src/entrypoints/application.js](../../../frontend/src/entrypoints/application.js)
- [frontend/src/entrypoints/main/main.ts](../../../frontend/src/entrypoints/main/main.ts)
- [frontend/src/plugins/vuetify.ts](../../../frontend/src/plugins/vuetify.ts)
- [frontend/src/components/main/InfoDialog.vue](../../../frontend/src/components/main/InfoDialog.vue)
- [frontend/src/components/main/Main.vue](../../../frontend/src/components/main/Main.vue)
- [frontend/src/components/main/TransferDialog.vue](../../../frontend/src/components/main/TransferDialog.vue)
- [frontend/src/components/features/ClusteringAnalyse.vue](../../../frontend/src/components/features/ClusteringAnalyse.vue)
- [frontend/src/components/features/ClusteringGenerate.vue](../../../frontend/src/components/features/ClusteringGenerate.vue)
- [frontend/src/components/features/ClusteringQuery.vue](../../../frontend/src/components/features/ClusteringQuery.vue)
- [frontend/src/components/features/MusicAnalyse.vue](../../../frontend/src/components/features/MusicAnalyse.vue)
- [frontend/src/components/features/MusicGenerate.vue](../../../frontend/src/components/features/MusicGenerate.vue)
- [frontend/src/components/dialog/ClusteringAnalyseDialog.vue](../../../frontend/src/components/dialog/ClusteringAnalyseDialog.vue)
- [frontend/src/components/dialog/ClusteringGenerateDialog.vue](../../../frontend/src/components/dialog/ClusteringGenerateDialog.vue)
- [frontend/src/components/dialog/ClusteringQueryDialog.vue](../../../frontend/src/components/dialog/ClusteringQueryDialog.vue)
- [frontend/src/components/dialog/MidiQueryPanel.vue](../../../frontend/src/components/dialog/MidiQueryPanel.vue)
- [frontend/src/components/dialog/MusicGenerateDialog.vue](../../../frontend/src/components/dialog/MusicGenerateDialog.vue)
- [frontend/src/components/dialog/VoiceEmbeddingDialog.vue](../../../frontend/src/components/dialog/VoiceEmbeddingDialog.vue)
- [frontend/src/components/grid/GridCell.vue](../../../frontend/src/components/grid/GridCell.vue)
- [frontend/src/components/grid/GridContainer.vue](../../../frontend/src/components/grid/GridContainer.vue)
- [frontend/src/components/grid/GridRow.vue](../../../frontend/src/components/grid/GridRow.vue)
- [frontend/src/components/grid/ParamGenDialog.vue](../../../frontend/src/components/grid/ParamGenDialog.vue)
- [frontend/src/components/grid/gridClipboard.ts](../../../frontend/src/components/grid/gridClipboard.ts)
- [frontend/src/components/Heatmap.vue](../../../frontend/src/components/Heatmap.vue)
- [frontend/src/composables/dimensionPolicy.ts](../../../frontend/src/composables/dimensionPolicy.ts)
- [frontend/src/composables/generationApi.ts](../../../frontend/src/composables/generationApi.ts)
- [frontend/src/composables/generationPayloadBuilder.ts](../../../frontend/src/composables/generationPayloadBuilder.ts)
- [frontend/src/composables/generationPayloadHydration.ts](../../../frontend/src/composables/generationPayloadHydration.ts)
- [frontend/src/composables/generationPayloadNormalization.ts](../../../frontend/src/composables/generationPayloadNormalization.ts)
- [frontend/src/composables/initialContext.ts](../../../frontend/src/composables/initialContext.ts)
- [frontend/src/composables/initialContextHydration.ts](../../../frontend/src/composables/initialContextHydration.ts)
- [frontend/src/composables/seriesBounds.ts](../../../frontend/src/composables/seriesBounds.ts)
- [frontend/src/composables/useRollViewportWidth.ts](../../../frontend/src/composables/useRollViewportWidth.ts)
- [frontend/src/composables/useScrollSync.ts](../../../frontend/src/composables/useScrollSync.ts)
- [frontend/src/composables/visualizerBenchmarkFixture.ts](../../../frontend/src/composables/visualizerBenchmarkFixture.ts)
- [frontend/src/constants/musicDefaults.ts](../../../frontend/src/constants/musicDefaults.ts)
- [frontend/vite.config.ts](../../../frontend/vite.config.ts)

[features](../actions/features.md) · [clustersroll](clustersroll.md) · [score-display](score-display.md) · [composition](composition.md) · [人間向け](../../human/domains/frontend.md) · [目次](../README.md)
