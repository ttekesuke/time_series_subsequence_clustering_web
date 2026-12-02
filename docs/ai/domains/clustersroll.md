# ClustersRollの一行と一つの長方形の読み方

縦の一行は圧縮span、横は曲のステップである。ラベルが「2–4×2」なら長さ2から4までをまとめたspanで、最長の長さ4が2回現れたという意味になる。

| 処理・条件 | コード上の識別子 | 状態・出力 |
|---|---|---|
| 入力の選択 | `compressedData` | スカラー応答はcompressedClusterSpans直下。多声生成はその下の次元・globalまたはstreams[id]、MusicAnalyseはdimensions.note.compressedClustersの同じスコープを選ぶ。 |
| 親子の表示順 | `dfsOrder` | parent_indexから子リストを作り、最長窓の最初の出現を主にして兄弟を並べる。根から深さ優先で表示し、ラベル側のCanvasに階層と接続線を描く。 |
| 一本の矩形 | `makeOccurrenceItems` | window_maxを採用しfit_limitsで有効な開始だけ残す。通常は左端=start×stepWidth、幅=window_max×stepWidth。clusterIdにはspan末尾の論理IDを使う。 |
| 間引かれた履歴 | `stepMap` | 開始と最後の論理位置を元のステップに写し、幅をactualEnd−actualStart+1にする。例えばstepMap=[2,4,5]で長さ2・開始0なら曲のステップ2から4までを覆う。欠けた端点は描かない。 |
| 操作と負荷 | `visibleOrder / scheduleDraw` | ホバーで同じ幅の出現位置と窓長を親に通知して他のロールと連動する。クリックで祖先と子孫に絞り、全体表示で解除する。スクロール中は見える行・横範囲を探索し、描画をアニメーションフレームへまとめる。 |



## 隣のピアノロールとの連動

`hover-cluster` → 親のhighlightIndices/highlightWindowSize → StreamsRoll可視範囲のUint8Array → 連続区間を塗る。playheadStepは別描画。useScrollSyncはscrollWrapperまたはDOM要素のscrollLeftを同期する。

## 実装・検証の参照先

- [frontend/src/components/visualizer/ClustersRoll.vue](../../../frontend/src/components/visualizer/ClustersRoll.vue)
- [frontend/src/components/visualizer/StreamsRoll.vue](../../../frontend/src/components/visualizer/StreamsRoll.vue)
- [frontend/src/composables/useScrollSync.ts](../../../frontend/src/composables/useScrollSync.ts)
- [frontend/src/composables/useRollViewportWidth.ts](../../../frontend/src/composables/useRollViewportWidth.ts)
- [frontend/public/benchmark-visualizers.js](../../../frontend/public/benchmark-visualizers.js)
- [src/polyphonic/polyphonic_cluster_manager.jl](../../../src/polyphonic/polyphonic_cluster_manager.jl)

[clusters](clusters.md) · [frontend](frontend.md) · [人間向け](../../human/domains/clustersroll.md) · [目次](../README.md)
