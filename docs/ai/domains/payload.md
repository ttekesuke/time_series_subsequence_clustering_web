# 生成グリッドと保存用JSONの往復

同じ画面には初期演奏と未来の目標がある。この二つは長さも値の意味も違うため、保存・読み戻し・サーバー送信の間で明示的に変換する。

| 処理・条件 | コード上の識別子 | 状態・出力 |
|---|---|---|
| 初期音を編集する | `buildInitialContextFromRows` | 音高セルをMIDI音の配列へ変換。音集合からchord_rangeとdensityを求め、音量・音色・タイを契約順に並べる。歌詞は別のinitial_context_voice_planに対応付ける。 |
| 未来を編集する | `buildGenerationParamsFromRows` | 次元・入力行のメタ情報をもとにglobal目標、streamのcenter/span、concordance、値域target/radius等を系列にする。AREAには独自のキー名がある。初期BPMと未来BPMは各区間の長さに合わせる。 |
| グリッドの操作 | `GridContainer / ParamGenDialog` | 行列選択をコピーし、内部の構造付きclipboardとプレーンテキストを扱う。パラメータ生成ダイアログではブロック列を編集、挿入・上書きできる。系列の上下限・整数指定は値の正規化に使う。 |
| 送信と復元 | `buildGeneratePolyphonicPayload` | 初期演奏・将来目標・次元方針をgenerate_polyphonicに包む。読み込み側はgenerationPayloadHydrationとinitialContextHydrationで列と初期歌詞を復元する。params.jsonは再編集用、result.jsonは確定演奏の表示用。 |



## 実装・検証の参照先

- [frontend/src/composables/generationPayloadBuilder.ts](../../../frontend/src/composables/generationPayloadBuilder.ts)
- [frontend/src/composables/generationPayloadHydration.ts](../../../frontend/src/composables/generationPayloadHydration.ts)
- [frontend/src/composables/generationPayloadNormalization.ts](../../../frontend/src/composables/generationPayloadNormalization.ts)
- [frontend/src/composables/initialContext.ts](../../../frontend/src/composables/initialContext.ts)
- [frontend/src/composables/initialContextHydration.ts](../../../frontend/src/composables/initialContextHydration.ts)
- [frontend/src/composables/dimensionPolicy.ts](../../../frontend/src/composables/dimensionPolicy.ts)
- [frontend/src/components/grid/GridCell.vue](../../../frontend/src/components/grid/GridCell.vue)
- [frontend/src/components/grid/GridContainer.vue](../../../frontend/src/components/grid/GridContainer.vue)
- [frontend/src/components/grid/GridRow.vue](../../../frontend/src/components/grid/GridRow.vue)
- [frontend/src/components/grid/ParamGenDialog.vue](../../../frontend/src/components/grid/ParamGenDialog.vue)
- [frontend/src/components/grid/gridClipboard.ts](../../../frontend/src/components/grid/gridClipboard.ts)
- [frontend/src/components/dialog/MusicGenerateDialog.vue](../../../frontend/src/components/dialog/MusicGenerateDialog.vue)
- [frontend/src/components/main/TransferDialog.vue](../../../frontend/src/components/main/TransferDialog.vue)
- [config/polyphonic_dimensions.json](../../../config/polyphonic_dimensions.json)
- [frontend/scripts/check_dimension_contract.mjs](../../../frontend/scripts/check_dimension_contract.mjs)

[frontend](frontend.md) · [composition](composition.md) · [人間向け](../../human/domains/payload.md) · [目次](../README.md)
