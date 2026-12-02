# 検索の一致を楽譜の色で示す（get_xml）

`POST /api/web/time_series/get_xml`

xml 配下または直下の composer、folder、xml_score、series_id、match または matches。part/staff/voice で絞る。

1. ローカルの楽譜を読み、DBのphrase境界から一致点と該当小節を引く。
2. matches配列は先頭のmatchを使う。そのmatchに複数のdb_startsがあれば開始位置ごとにパート・小節を切り出し、該当音符に色を付ける。

**受け取るもの**　xmls[] に xml、db_start、window_size、matched_point_indices。先頭を互換用 xml にも返す。

**境界条件**　ローカルファイル欠落、series_idや対応点の欠落はerrorを含むJSON。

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

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/musicxml_response.jl](../../../src/controllers/time_series/musicxml_response.jl)
- [frontend/src/components/visualizer/SheetMusicDisplay.vue](../../../frontend/src/components/visualizer/SheetMusicDisplay.vue)

[score-display](../domains/score-display.md) · [AI向け](../../ai/actions/get_xml.md) · [目次](../README.md)
