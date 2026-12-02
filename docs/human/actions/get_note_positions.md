# 音符の譜面内位置を読む（get_note_positions）

`POST /api/web/time_series/get_note_positions`

note_positions 配下に composer、folder、xml_score。

1. 楽譜のローカルパスと読み取りを確認する。
2. XMLをパート・小節単位にたどり音高、譜表、声部、開始時刻、長さ、和音フラグを集める。

**受け取るもの**　note_positions と元楽譜の識別情報。時刻は楽譜上の位置。

**境界条件**　ファイル不在などはerror辞書。パーサが空辞書を返す場合もある。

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

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/musicxml_response.jl](../../../src/controllers/time_series/musicxml_response.jl)

[score-display](../domains/score-display.md) · [AI向け](../../ai/actions/get_note_positions.md) · [目次](../README.md)
