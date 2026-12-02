# フレーズ内の番号から音符を引く（map_note_positions_to_db_points）

`POST /api/web/time_series/map_note_positions_to_db_points`

map 配下の楽譜識別子、part、staff、voice、phrase_index、db_point_indices。

1. 音符を抽出し指定声部を小節をまたぐ絶対拍の順に並べる。
2. 直前の音の終わりとの間隔が四分音符4拍を超えた所で簡易フレーズ分割する。
3. 指定フレーズの有効な点番号から音高・小節・時刻を引く。

**受け取るもの**　mapped_notes、total_notes_in_phrase、phrase_index、num_phrases。

**境界条件**　このアクションのフレーズ番号・点番号は1始まり。範囲外の点は飛ばし、範囲外のフレーズはerror。

## 要求例

楽譜識別子は対象データの値に置き換える。

```json
{
  "map": {
    "composer": "<composer>",
    "folder": "<folder>",
    "xml_score": "<xml_score>",
    "part": "P1",
    "staff": "1",
    "voice": "1",
    "phrase_index": 1,
    "db_point_indices": [
      1,
      2
    ]
  }
}
```

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/musicxml_response.jl](../../../src/controllers/time_series/musicxml_response.jl)

[score-display](../domains/score-display.md) · [AI向け](../../ai/actions/map_note_positions_to_db_points.md) · [目次](../README.md)
