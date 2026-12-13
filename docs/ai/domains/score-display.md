# 一致点から楽譜表示に戻る

検索結果の点番号だけでは譜面に色を塗れない。DBに保存したフレーズの境界・小節と、ローカルMusicXMLの音符を照合する。

| 処理・条件 | コード上の識別子 | 状態・出力 |
|---|---|---|
| 通常の画面経路 | `SheetMusicDisplay` | 検索結果のseries_id、part、staff、voiceと一致区間をget_xmlに送る。一つのmatchに複数のdb_startsがあればxmlsの各譜例を描画する。古い非同期要求からの描画を識別する。 |
| 譜面を切り出す | `_musicxml_for_phrase_text` | DB点に対応する小節を残し、選択パート・譜表に合わせてpart-listやstaff表記を整え、creditsを除く。和音中の対象点には最高音の音符順を突き合わせて色を付ける。 |
| 補助API | `_parse_note_positions_from_xml` | パート、小節、音高、開始、音価を返す別経路もある。mapは局所的な四分音符4拍を超える休止によるの簡易分割を使うため、seedで求めたphrase_boundsから譜例を切るget_xmlとは番号の意味が異なる。 |

## 楽譜の読み込み

SheetMusicDisplay.vue は entries が空なら動的 import を省く。再描画の予約時に renderRequestId を更新し、待機中の旧リクエストの応答と例外を無視する。描画インスタンスはリアクティブ化しない。

entry.xml は DOMParser で XMLDocument に変換し、構文エラーを確認してから instance.load に渡す。

## 実装・検証の参照先

- [src/controllers/time_series/musicxml_response.jl](../../../src/controllers/time_series/musicxml_response.jl)
- [frontend/src/components/visualizer/SheetMusicDisplay.vue](../../../frontend/src/components/visualizer/SheetMusicDisplay.vue)
- [test/musicxml_response_paths.jl](../../../test/musicxml_response_paths.jl)
- [scripts/seed_influx.jl](../../../scripts/seed_influx.jl)

[get_xml](../actions/get_xml.md) · [get_note_positions](../actions/get_note_positions.md) · [map_note_positions_to_db_points](../actions/map_note_positions_to_db_points.md) · [search](search.md) · [人間向け](../../human/domains/score-display.md) · [目次](../README.md)
