# フレーズ内の番号から音符を引く（map_note_positions_to_db_points）

| 項目 | 契約 |
|---|---|
| HTTP | `POST /api/web/time_series/map_note_positions_to_db_points` |
| 実装 | `TimeSeriesController.map_note_positions_to_db_points` |
| 入力 | map 配下の楽譜識別子、part、staff、voice、phrase_index、db_point_indices。 |
| 出力 | mapped_notes、total_notes_in_phrase、phrase_index、num_phrases。 |
| 分岐・失敗 | このアクションのフレーズ番号・点番号は1始まり。範囲外の点は飛ばし、範囲外のフレーズはerror。 |

## 実行順

1. 音符を抽出し指定声部を小節をまたぐ絶対拍の順に並べる。
2. 直前の音の終わりとの間隔が四分音符4拍を超えた所で簡易フレーズ分割する。
3. 指定フレーズの有効な点番号から音高・小節・時刻を引く。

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

## ソース上の入口と呼び出し先

[入口の定義](../../../src/controllers/time_series/musicxml_response.jl#L742)。本体中で参照する関数（初出順の抜粋）

[Dict](../../../src/polyphonic/polyphonic_cluster_manager.jl#L3770) → [_xml_file_path](../../../src/controllers/time_series/musicxml_response.jl#L78) → [_safe_read_file](../../../src/controllers/time_series/musicxml_response.jl#L96) → [_parse_note_positions_from_xml](../../../src/controllers/time_series/musicxml_response.jl#L608)

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/musicxml_response.jl](../../../src/controllers/time_series/musicxml_response.jl)

[score-display](../domains/score-display.md) · [人間向け](../../human/actions/map_note_positions_to_db_points.md) · [目次](../README.md)
