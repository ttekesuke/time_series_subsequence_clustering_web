# MusicXMLを同期解析する（analyse_music）

## Complexity と Surprise

全クラスタの過去の反復を使う [Z の計算](../domains/metrics.md) で Complexity を求める。

Complexity は生成と同じ Z で計算する。MusicXML から得る音高、音域、音量、和音幅、密度、タイが対象。音色や合成用のエンベロープは復元できない。

MusicAnalyse は入力された音を順に採点する。生成用の目標入力は不要。Surprise は予測が当たれば0、外れれば1、予測がなければ空欄。

## 従来の処理と共通仕様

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
