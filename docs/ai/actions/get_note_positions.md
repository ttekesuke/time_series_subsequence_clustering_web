# 音符の譜面内位置を読む（get_note_positions）

| 項目 | 契約 |
|---|---|
| HTTP | `POST /api/web/time_series/get_note_positions` |
| 実装 | `TimeSeriesController.get_note_positions` |
| 入力 | note_positions 配下に composer、folder、xml_score。 |
| 出力 | note_positions と元楽譜の識別情報。時刻は楽譜上の位置。 |
| 分岐・失敗 | ファイル不在などはerror辞書。パーサが空辞書を返す場合もある。 |

## 実行順

1. 楽譜のローカルパスと読み取りを確認する。
2. XMLをパート・小節単位にたどり音高、譜表、声部、開始時刻、長さ、和音フラグを集める。

## 要求例

楽譜識別子は対象データの値に置き換える。

```json
{
  "note_positions": {
    "composer": "<composer>",
    "folder": "<folder>",
    "xml_score": "<xml_score>"
  }
}
```

## ソース上の入口と呼び出し先

[入口の定義](../../../src/controllers/time_series/musicxml_response.jl#L702)。本体中で参照する関数（初出順の抜粋）

[Dict](../../../src/polyphonic/polyphonic_cluster_manager.jl#L3770) → [_xml_file_path](../../../src/controllers/time_series/musicxml_response.jl#L78) → [_safe_read_file](../../../src/controllers/time_series/musicxml_response.jl#L96) → [_parse_note_positions_from_xml](../../../src/controllers/time_series/musicxml_response.jl#L608)

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/musicxml_response.jl](../../../src/controllers/time_series/musicxml_response.jl)

[score-display](../domains/score-display.md) · [人間向け](../../human/actions/get_note_positions.md) · [目次](../README.md)
