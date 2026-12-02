# MusicXMLを同期解析する（analyse_music）

`POST /api/web/time_series/analyse_music`

analyse_music.source_type は upload または asap。前者は musicxml_text、後者は composer・folder・xml_score を使う。

1. 入力元を解決しXML本文を揃える。
2. analyse_music_payload で正確な時間格子を作り、音・強弱・速度と声部別指標を抽出する。
3. 経過秒を付け同じHTTP要求で返す。

**受け取るもの**　metadata、timing、streams、pianoRoll、dimensionOrder、dimensions、streamCountSeries、soundingNoteCountSeries、processingTime。

**境界条件**　圧縮.mxlは対象外。入力・格子のRequestErrorは422。画面の通常操作は非同期ジョブを経由する。

## 実装・検証の参照先

- [routes.jl](../../../routes.jl)
- [src/controllers/time_series/analyse_music_action.jl](../../../src/controllers/time_series/analyse_music_action.jl)

[musicxml](../domains/musicxml.md) · [AI向け](../../ai/actions/analyse_music.md) · [目次](../README.md)
