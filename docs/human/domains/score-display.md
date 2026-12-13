# 一致点から楽譜表示に戻る

検索結果の点番号だけでは譜面に色を塗れない。DBに保存したフレーズの境界・小節と、ローカルMusicXMLの音符を照合する。

### 通常の画面経路

検索結果のseries_id、part、staff、voiceと一致区間をget_xmlに送る。一つのmatchに複数のdb_startsがあればxmlsの各譜例を描画する。古い非同期要求からの描画を識別する。

### 譜面を切り出す

DB点に対応する小節を残し、選択パート・譜表に合わせてpart-listやstaff表記を整え、creditsを除く。和音中の対象点には最高音の音符順を突き合わせて色を付ける。

### 補助API

パート、小節、音高、開始、音価を返す別経路もある。mapは局所的な四分音符4拍を超える休止によるの簡易分割を使うため、seedで求めたphrase_boundsから譜例を切るget_xmlとは番号の意味が異なる。

## 楽譜の読み込み

譜例が返ってきたときに初めて楽譜描画用ライブラリを読み込む。結果の切り替え後に古いリクエストが失敗しても、新しい結果にエラーを表示しない。

XML宣言がない短い譜例も文書として読み込み、URLと誤認されるのを防ぐ。

## 実装・検証の参照先

- [src/controllers/time_series/musicxml_response.jl](../../../src/controllers/time_series/musicxml_response.jl)
- [frontend/src/components/visualizer/SheetMusicDisplay.vue](../../../frontend/src/components/visualizer/SheetMusicDisplay.vue)
- [test/musicxml_response_paths.jl](../../../test/musicxml_response_paths.jl)
- [scripts/seed_influx.jl](../../../scripts/seed_influx.jl)

[get_xml](../actions/get_xml.md) · [get_note_positions](../actions/get_note_positions.md) · [map_note_positions_to_db_points](../actions/map_note_positions_to_db_points.md) · [search](search.md) · [AI向け](../../ai/domains/score-display.md) · [目次](../README.md)
