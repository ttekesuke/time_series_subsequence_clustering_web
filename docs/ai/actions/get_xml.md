# 検索の一致を楽譜の色で示す（get_xml）

| 項目 | 契約 |
|---|---|
| HTTP | `POST /api/web/time_series/get_xml` |
| 実装 | `TimeSeriesController.get_xml` |
| 入力 | xml 配下または直下の composer、folder、xml_score、series_id、match または matches。part/staff/voice で絞る。 |
| 出力 | xmls[] に xml、db_start、window_size、matched_point_indices。先頭を互換用 xml にも返す。 |
| 分岐・失敗 | ローカルファイル欠落、series_idや対応点の欠落はerrorを含むJSON。 |

## 実行順

1. ローカルの楽譜を読み、DBのphrase境界から一致点と該当小節を引く。
2. matches配列は先頭のmatchだけを使う。そのmatchのdb_startsが複数なら開始位置ごとにパート・小節を切り出し、該当音符に色を付ける。

## 要求例

楽譜識別子は対象データの値に置き換える。

```json
{
  "xml": {
    "composer": "<composer>",
    "folder": "<folder>",
    "xml_score": "<xml_score>",
    "series_id": "<series_id>",
    "match": {
      "start": 0,
      "windowSize": 2
    }
  }
}
```

## 関連する回帰仕様

[musicxml_response_paths.jl](../../../test/musicxml_response_paths.jl) のテストセット例。

- MusicXML response dataset paths

## ソース上の入口と呼び出し先

[入口の定義](../../../src/controllers/time_series/musicxml_response.jl#L1)。本体中で参照する関数（初出順の抜粋）

[Dict](../../../src/polyphonic/polyphonic_cluster_manager.jl#L3770) → [_xml_file_path](../../../src/controllers/time_series/musicxml_response.jl#L78) → [_safe_read_file](../../../src/controllers/time_series/musicxml_response.jl#L96) → [_phrase_bounds_for_series](../../../src/controllers/time_series/musicxml_response.jl#L131) → [_matched_point_index_ranges](../../../src/controllers/time_series/musicxml_response.jl#L197) → [_measures_for_point_indices](../../../src/controllers/time_series/musicxml_response.jl#L230) → [_musicxml_for_phrase](../../../src/controllers/time_series/musicxml_response.jl#L241)

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/musicxml_response.jl](../../../src/controllers/time_series/musicxml_response.jl)
- [frontend/src/components/visualizer/SheetMusicDisplay.vue](../../../frontend/src/components/visualizer/SheetMusicDisplay.vue)

[score-display](../domains/score-display.md) · [人間向け](../../human/actions/get_xml.md) · [目次](../README.md)
